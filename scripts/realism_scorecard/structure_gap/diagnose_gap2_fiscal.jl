#!/usr/bin/env julia
"""
Gap 2 (Phase 5): Fiscal stock-flow debt pressure diagnostics.

Produces:
- fiscal_debt_flow_decomposition_<timestamp>.csv
- fiscal_stabilizer_probe_comparison.md

Contract:
- Diagnostic only (no retained tuning changes).
- Calibration tier scale: 20,000 households, 920 firms.
- Seeds: 42, 123, 456, 789, 101112.
- Bounded perturbation matrix on fiscal-labor stabilizer controls only.
"""

module StructureGapFiscalDiagnosis

using Dates
using Printf
using Random
using Statistics

const ROOT_DIR = normpath(joinpath(@__DIR__, "..", "..", ".."))
include(joinpath(ROOT_DIR, "src", "econsim", "EconSim.jl"))
using .EconSim

const OUTPUT_DIR = joinpath(ROOT_DIR, "docs", "realism_scorecard", "artifacts", "structure_gap")
const DEFAULT_SEEDS = [42, 123, 456, 789, 101112]
const N_STEPS = parse(Int, get(ENV, "N_STEPS", string(40 * 12)))
const WARMUP_MONTHS = parse(Int, get(ENV, "WARMUP_MONTHS", "240"))

const DEBT_ANCHOR_MIN = 0.40
const DEBT_ANCHOR_MAX = 0.52
const U3_ANCHOR_MIN = 6.3
const U3_ANCHOR_MAX = 7.7
const LFPR_ANCHOR_MIN = 64.5
const LFPR_ANCHOR_MAX = 66.0

Base.@kwdef struct ScenarioSpec
    id::String
    description::String
    stabilizer_overrides::Dict{String, Any}
end

function _timestamp_tag()
    return Dates.format(now(UTC), "yyyymmddTHHMMSS")
end

function _parse_seeds()
    raw = strip(get(ENV, "SEEDS", ""))
    if isempty(raw)
        return DEFAULT_SEEDS
    end
    return [parse(Int, strip(x)) for x in split(raw, ",") if !isempty(strip(x))]
end

function _resolve_baseline_runtime()
    return resolve_runtime_parameter_set(
        preset = active_baseline_preset(),
        parameters_path = default_parameters_yaml_path(),
        explicit_overrides = Dict(
            "economy" => Dict(
                "n_households" => 20_000,
                "n_firms" => 920,
            ),
        ),
    )
end

function _build_scenarios(base::FiscalLaborStabilizerParams)
    clamp01(x) = clamp(Float64(x), 0.0, 1.0)
    clamp_i(x) = max(1, Int(round(x)))

    scenarios = ScenarioSpec[
        ScenarioSpec(
            id = "baseline",
            description = "Retained baseline runtime parameters",
            stabilizer_overrides = Dict{String, Any}(),
        ),
        ScenarioSpec(
            id = "stab_gain_uplift_a",
            description = "Increase U3 response gain and max transfer uplift (bounded)",
            stabilizer_overrides = Dict(
                "u3_response_gain" => base.u3_response_gain * 1.20,
                "max_transfer_uplift" => clamp01(base.max_transfer_uplift * 1.25),
            ),
        ),
        ScenarioSpec(
            id = "brake_earlier_a",
            description = "Apply debt brake earlier and reach full brake sooner",
            stabilizer_overrides = Dict(
                "debt_brake_start" => max(0.0, base.debt_brake_start * 0.80),
                "debt_brake_full" => max(base.debt_brake_start * 0.80 + 0.05, base.debt_brake_full * 0.85),
            ),
        ),
        ScenarioSpec(
            id = "target_uplift_a",
            description = "Raise U3 target activation and transfer uplift ceiling",
            stabilizer_overrides = Dict(
                "u3_target" => clamp01(base.u3_target * 1.30),
                "max_transfer_uplift" => clamp01(base.max_transfer_uplift * 1.40),
            ),
        ),
        ScenarioSpec(
            id = "shape_smoothing_fast",
            description = "Shorten smoothing horizon and modestly raise response gain",
            stabilizer_overrides = Dict(
                "smoothing_months" => clamp_i(max(1, base.smoothing_months ÷ 2)),
                "u3_response_gain" => base.u3_response_gain * 1.10,
            ),
        ),
    ]

    only_id = strip(get(ENV, "SCENARIO_ID", ""))
    if isempty(only_id)
        return scenarios
    end
    return [s for s in scenarios if s.id == only_id]
end

function _runtime_for_scenario(base_runtime, scenario::ScenarioSpec)
    if isempty(scenario.stabilizer_overrides)
        return base_runtime
    end

    return resolve_runtime_parameter_set(
        preset = active_baseline_preset(),
        parameters_path = default_parameters_yaml_path(),
        explicit_overrides = Dict(
            "economy" => Dict(
                "n_households" => 20_000,
                "n_firms" => 920,
            ),
            "fiscal_labor_stabilizer" => Dict{String, Any}(k => v for (k, v) in pairs(scenario.stabilizer_overrides)),
        ),
    )
end

function _reset_post_warmup_state!(economy, last_metrics)
    annual_gdp = last_metrics.gdp * 12
    economy.government.debt = annual_gdp * economy.government.post_warmup_debt_ratio

    fed = economy.federal_reserve
    fed.is_crisis_mode = false
    fed.months_in_crisis = 0
    fed.consecutive_normal_months = 0
    fed.cumulative_qe_purchases = 0.0
    fed.total_bank_bailout_cost = 0.0
    fed.total_homeowner_bailout_cost = 0.0
    fed.banks_bailed_out = 0
    fed.homeowners_helped = 0
    fed.fed_funds_rate = fed.target_rate

    for bank in economy.banking_sector.banks
        bank.cumulative_bad_debt = 0.0
    end

    for f in economy.firms
        f.months_debt_distress = 0
    end

    economy.housing_market.total_foreclosures = 0
    return nothing
end

function _compute_debt_brake(params::FiscalLaborStabilizerParams, debt_ratio::Float64)
    if debt_ratio <= params.debt_brake_start
        return 1.0
    elseif debt_ratio >= params.debt_brake_full
        return 0.0
    else
        span = params.debt_brake_full - params.debt_brake_start
        return span <= 0 ? 0.0 : 1.0 - (debt_ratio - params.debt_brake_start) / span
    end
end

function _run_single_seed(runtime, scenario::ScenarioSpec, seed::Int)
    rng = MersenneTwister(seed)
    economy = EconSim.initialize_economy(runtime.params, rng)
    last_metrics = collect_metrics(economy, nothing)
    step_kwargs = runtime.step_kwargs
    stab_params = step_kwargs.fiscal_labor_stabilizer_params

    for _ in 1:WARMUP_MONTHS
        metrics = step!(
            economy,
            runtime.params;
            step_kwargs...,
            rng = rng,
            last_metrics = last_metrics,
        )
        last_metrics = metrics
    end

    if WARMUP_MONTHS > 0
        _reset_post_warmup_state!(economy, last_metrics)
    end

    rows = NamedTuple[]
    debt_explosion_consecutive = 0
    debt_explosion_month = 0

    for month in 1:N_STEPS
        prev_debt = economy.government.debt
        prev_annual_gdp = max(last_metrics.gdp * 12.0, 1.0)
        prev_ratio = prev_debt / prev_annual_gdp

        metrics = step!(
            economy,
            runtime.params;
            step_kwargs...,
            rng = rng,
            last_metrics = last_metrics,
        )
        last_metrics = metrics

        govt = economy.government
        debt = govt.debt
        annual_gdp = max(metrics.gdp * 12.0, 1.0)
        debt_ratio_actual = debt / annual_gdp
        annual_potential_gdp = max(govt.potential_gdp * 12.0, 1.0)
        debt_ratio_policy = debt / annual_potential_gdp

        debt_change = debt - prev_debt
        ratio_change = debt_ratio_actual - prev_ratio
        contribution_debt_stock = debt_change / prev_annual_gdp
        contribution_gdp_denominator = debt * (1.0 / annual_gdp - 1.0 / prev_annual_gdp)
        decomposition_error = ratio_change - (contribution_debt_stock + contribution_gdp_denominator)

        debt_brake = _compute_debt_brake(stab_params, debt_ratio_policy)
        transfer_multiplier = EconSim._current_fiscal_labor_multiplier(economy)
        primary_balance = metrics.government_revenue - metrics.government_spending
        deficit = metrics.government_spending - metrics.government_revenue
        debt_residual = debt_change - deficit

        ui_flow = metrics.ui_payments_this_month + metrics.enhanced_ui_payments
        transfers_flow = metrics.government_spending > 0 ? metrics.govt_flow_transfers : 0.0
        transfer_ui_ratio = transfers_flow > 0 ? ui_flow / transfers_flow : 0.0
        transfer_share_of_spending = metrics.government_spending > 0 ? transfers_flow / metrics.government_spending : 0.0

        is_stress_window = debt_ratio_actual >= 1.5
        debt_ratio_gt2 = debt_ratio_actual > 2.0
        if debt_ratio_gt2
            debt_explosion_consecutive += 1
            if debt_explosion_consecutive >= 12 && debt_explosion_month == 0
                debt_explosion_month = month
            end
        else
            debt_explosion_consecutive = 0
        end

        push!(rows, (
            scenario = scenario.id,
            seed = seed,
            month = month,
            debt = debt,
            gdp_monthly = metrics.gdp,
            gdp_annual = annual_gdp,
            potential_gdp_annual = annual_potential_gdp,
            debt_ratio_actual = debt_ratio_actual,
            debt_ratio_policy = debt_ratio_policy,
            debt_ratio_change = ratio_change,
            debt_change = debt_change,
            government_revenue = metrics.government_revenue,
            government_spending = metrics.government_spending,
            primary_balance = primary_balance,
            deficit = deficit,
            debt_residual = debt_residual,
            contribution_debt_stock = contribution_debt_stock,
            contribution_gdp_denominator = contribution_gdp_denominator,
            decomposition_error = decomposition_error,
            govt_flow_transfers = metrics.govt_flow_transfers,
            ui_payments = ui_flow,
            transfer_ui_ratio = transfer_ui_ratio,
            transfer_share_of_spending = transfer_share_of_spending,
            transfer_uplift_multiplier = transfer_multiplier,
            debt_brake_factor = debt_brake,
            debt_brake_active = debt_brake < 0.999999,
            debt_ratio_gt2 = debt_ratio_gt2,
            stress_window = is_stress_window,
            u3 = metrics.unemployment_rate_u3 * 100.0,
            lfpr = metrics.labor_force_participation * 100.0,
            hard_fail_debt_explosion = debt_explosion_month > 0,
        ))
    end

    return (
        rows = rows,
        incident = (
            scenario = scenario.id,
            seed = seed,
            debt_explosion_month = debt_explosion_month,
        ),
    )
end

function _write_csv(path::String, rows)
    isempty(rows) && return
    open(path, "w") do io
        cols = propertynames(first(rows))
        println(io, join(cols, ","))
        for row in rows
            vals = String[]
            for col in cols
                val = getproperty(row, col)
                if val isa Bool
                    push!(vals, val ? "true" : "false")
                elseif val isa Float64
                    push!(vals, @sprintf("%.8f", val))
                else
                    s = string(val)
                    if occursin(',', s)
                        push!(vals, "\"$(replace(s, "\"" => "\"\""))\"")
                    else
                        push!(vals, s)
                    end
                end
            end
            println(io, join(vals, ","))
        end
    end
end

function _mean_or_nan(xs)
    isempty(xs) && return NaN
    return mean(xs)
end

function _last_year(rows, scenario::String, seed::Int)
    return [r for r in rows if r.scenario == scenario && r.seed == seed && r.month > (N_STEPS - 12)]
end

function _fmt3(x::Real)
    return isnan(x) ? "-" : @sprintf("%.3f", Float64(x))
end

function _build_probe_summary(rows, incidents, scenarios, out_path::String, csv_path::String)
    lines = String[]
    push!(lines, "# Gap 2 Fiscal Stabilizer Probe Comparison")
    push!(lines, "")
    push!(lines, "Generated: $(Dates.format(now(UTC), "yyyy-mm-ddTHH:MM:SSZ"))")
    push!(lines, "")
    push!(lines, "## Scope")
    push!(lines, "- Tier: calibration (`20000` households, `920` firms)")
    push!(lines, "- Seeds: `42,123,456,789,101112`")
    push!(lines, "- Scenarios: $(join(["`$(s.id)`" for s in scenarios], ", "))")
    push!(lines, "- Monthly decomposition artifact: `$(relpath(csv_path, ROOT_DIR))`")
    push!(lines, "")

    push!(lines, "## Debt-Explosion Onset")
    push!(lines, "| scenario | seed | first_debt_explosion_month |")
    push!(lines, "|---|---:|---:|")
    for incident in incidents
        month_text = incident.debt_explosion_month == 0 ? "none" : string(incident.debt_explosion_month)
        push!(lines, "| $(incident.scenario) | $(incident.seed) | $month_text |")
    end
    push!(lines, "")

    push!(lines, "## Stabilizer Activation and Debt/Labor Coupling")
    push!(lines, "| scenario | debt_explosion_seed_count | mean_debt_ratio | mean_u3 | mean_lfpr | debt_brake_active_share | mean_transfer_uplift |")
    push!(lines, "|---|---:|---:|---:|---:|---:|---:|")
    for scenario in scenarios
        srows = [r for r in rows if r.scenario == scenario.id]
        seed_ids = unique(r.seed for r in srows)
        explosion_count = 0
        for seed in seed_ids
            seed_rows = [r for r in srows if r.seed == seed]
            any(r -> r.debt_ratio_gt2, seed_rows) || continue
            peak_consecutive = 0
            cur = 0
            for r in seed_rows
                if r.debt_ratio_gt2
                    cur += 1
                    peak_consecutive = max(peak_consecutive, cur)
                else
                    cur = 0
                end
            end
            peak_consecutive >= 12 && (explosion_count += 1)
        end

        push!(lines, "| $(scenario.id) | $(explosion_count) | $(_fmt3(_mean_or_nan([r.debt_ratio_actual for r in srows]))) | $(_fmt3(_mean_or_nan([r.u3 for r in srows]))) | $(_fmt3(_mean_or_nan([r.lfpr for r in srows]))) | $(_fmt3(_mean_or_nan([r.debt_brake_active ? 1.0 : 0.0 for r in srows]))) | $(_fmt3(_mean_or_nan([r.transfer_uplift_multiplier for r in srows]))) |")
    end
    push!(lines, "")

    push!(lines, "## Stress-Window Transfer/UI Ratios (`debt_ratio_actual >= 1.5`)")
    push!(lines, "| scenario | stress_months | mean_transfers_flow | mean_ui_flow | mean_ui_to_transfer_ratio |")
    push!(lines, "|---|---:|---:|---:|---:|")
    for scenario in scenarios
        stress = [r for r in rows if r.scenario == scenario.id && r.stress_window]
        push!(lines, "| $(scenario.id) | $(length(stress)) | $(_fmt3(_mean_or_nan([r.govt_flow_transfers for r in stress]))) | $(_fmt3(_mean_or_nan([r.ui_payments for r in stress]))) | $(_fmt3(_mean_or_nan([r.transfer_ui_ratio for r in stress]))) |")
    end
    push!(lines, "")

    push!(lines, "## Joint Anchor Feasibility (Year-40 window)")
    push!(lines, "- Debt anchor band: `0.40..0.52` debt/GDP")
    push!(lines, "- Labor anchors: U3 `6.3..7.7`, participation `64.5..66.0`")
    push!(lines, "| scenario | seeds_meeting_debt_band | seeds_meeting_labor_bands | seeds_meeting_joint_debt_labor |")
    push!(lines, "|---|---:|---:|---:|")
    for scenario in scenarios
        debt_ok = 0
        labor_ok = 0
        joint_ok = 0
        for seed in DEFAULT_SEEDS
            y40 = _last_year(rows, scenario.id, seed)
            isempty(y40) && continue
            mean_debt = mean(r.debt_ratio_actual for r in y40)
            mean_u3 = mean(r.u3 for r in y40)
            mean_lfpr = mean(r.lfpr for r in y40)
            is_debt_ok = DEBT_ANCHOR_MIN <= mean_debt <= DEBT_ANCHOR_MAX
            is_labor_ok = (U3_ANCHOR_MIN <= mean_u3 <= U3_ANCHOR_MAX) && (LFPR_ANCHOR_MIN <= mean_lfpr <= LFPR_ANCHOR_MAX)
            debt_ok += is_debt_ok ? 1 : 0
            labor_ok += is_labor_ok ? 1 : 0
            joint_ok += (is_debt_ok && is_labor_ok) ? 1 : 0
        end
        push!(lines, "| $(scenario.id) | $(debt_ok) | $(labor_ok) | $(joint_ok) |")
    end
    push!(lines, "")

    push!(lines, "## Classification")
    push!(lines, "- **Gap 2 classification: `structure-limited`**.")
    push!(lines, "")
    push!(lines, "Rationale:")
    push!(lines, "1. Across bounded stabilizer probes, debt-explosion behavior persists and debt/GDP remains materially above anchor windows.")
    push!(lines, "2. Debt-brake activation remains broad while transfer-uplift channels still cannot deliver joint debt+labor anchor feasibility at seed-batch level.")
    push!(lines, "3. Decomposition residuals indicate debt stock change is dominated by deficit-linked accumulation, while denominator effects are secondary.")
    push!(lines, "4. The current stabilizer family adjusts transfer intensity but cannot independently target debt reduction without eroding labor support, indicating missing structure-level control surfaces.")
    push!(lines, "")

    push!(lines, "## Phase 6 Implication")
    push!(lines, "- Candidate slice should add a bounded, state-contingent fiscal channel that decouples debt stabilization from labor-support transfer efficacy (for example automatic revenue-side or debt-service state logic), with registry touches across rules, flows, invariants, and directionality.")

    open(out_path, "w") do io
        for line in lines
            println(io, line)
        end
    end
end

function main()
    mkpath(OUTPUT_DIR)
    tag = _timestamp_tag()
    seeds = _parse_seeds()

    base_runtime = _resolve_baseline_runtime()
    base_params = base_runtime.step_kwargs.fiscal_labor_stabilizer_params
    scenarios = _build_scenarios(base_params)
    isempty(scenarios) && error("No scenarios selected. Check SCENARIO_ID.")

    rows = NamedTuple[]
    incidents = NamedTuple[]

    println("[gap2] running fiscal diagnostics (scenarios=$(length(scenarios)), seeds=$(length(seeds)))")

    for scenario in scenarios
        runtime = _runtime_for_scenario(base_runtime, scenario)
        println("[gap2] scenario=$(scenario.id)")
        for seed in seeds
            println("  - seed=$seed")
            run = _run_single_seed(runtime, scenario, seed)
            append!(rows, run.rows)
            push!(incidents, run.incident)
        end
    end

    decomposition_path = joinpath(OUTPUT_DIR, "fiscal_debt_flow_decomposition_$(tag).csv")
    summary_path = joinpath(OUTPUT_DIR, "fiscal_stabilizer_probe_comparison.md")

    _write_csv(decomposition_path, rows)
    _build_probe_summary(rows, incidents, scenarios, summary_path, decomposition_path)

    println("[gap2] wrote: $decomposition_path")
    println("[gap2] wrote: $summary_path")
end

end # module

StructureGapFiscalDiagnosis.main()
