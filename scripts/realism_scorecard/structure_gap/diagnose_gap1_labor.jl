#!/usr/bin/env julia
"""
Gap 1 (Phase 5): Labor participation/unemployment structure-gap diagnostics.

Produces:
- labor_transition_trace_matrix_<timestamp>.csv
- labor_transition_trace_states_<timestamp>.csv
- labor_impossible_state_incidents.md

Contract:
- Diagnostic only (no retained tuning changes).
- Calibration tier scale: 20,000 households, 920 firms.
- Seeds: 42, 123, 456, 789, 101112.
- Bounded perturbation matrix on labor-transition controls only.
"""

module StructureGapLaborDiagnosis

using Dates
using Printf
using Random

const ROOT_DIR = normpath(joinpath(@__DIR__, "..", "..", ".."))
include(joinpath(ROOT_DIR, "src", "econsim", "EconSim.jl"))
using .EconSim

const OUTPUT_DIR = joinpath(ROOT_DIR, "docs", "realism_scorecard", "artifacts", "structure_gap")
const DEFAULT_SEEDS = [42, 123, 456, 789, 101112]
const N_STEPS = parse(Int, get(ENV, "N_STEPS", string(40 * 12)))
const WARMUP_MONTHS = parse(Int, get(ENV, "WARMUP_MONTHS", "240"))
const STATUS_ORDER = (:employed, :unemployed, :caregiver, :discouraged)
const STATUS_INDEX = Dict{Symbol, Int}(s => i for (i, s) in enumerate(STATUS_ORDER))

Base.@kwdef struct ScenarioSpec
    id::String
    description::String
    labor_overrides::Dict{String, Float64}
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

function _build_scenarios(base::LaborForceParams)
    scenarios = ScenarioSpec[
        ScenarioSpec(
            id = "baseline",
            description = "Retained baseline runtime parameters",
            labor_overrides = Dict{String, Float64}(),
        ),
        ScenarioSpec(
            id = "discouragement_softened",
            description = "Reduce unemployed->discouraged transition rates by 30%",
            labor_overrides = Dict(
                "unemployed_to_discouraged_base" => base.unemployed_to_discouraged_base * 0.70,
                "unemployed_to_discouraged_6mo" => base.unemployed_to_discouraged_6mo * 0.70,
                "unemployed_to_discouraged_12mo" => base.unemployed_to_discouraged_12mo * 0.70,
            ),
        ),
        ScenarioSpec(
            id = "reentry_accelerated",
            description = "Increase discouraged->unemployed transition rates by 60% (bounded)",
            labor_overrides = Dict(
                "discouraged_to_unemployed_base" => min(1.0, base.discouraged_to_unemployed_base * 1.60),
                "discouraged_to_unemployed_boom" => min(1.0, base.discouraged_to_unemployed_boom * 1.60),
                "discouraged_to_unemployed_random" => min(1.0, base.discouraged_to_unemployed_random * 1.60),
            ),
        ),
        ScenarioSpec(
            id = "caregiver_outflow_stress",
            description = "Raise employed->caregiver and lower caregiver re-entry",
            labor_overrides = Dict(
                "employed_to_caregiver" => min(1.0, base.employed_to_caregiver * 1.75),
                "caregiver_to_unemployed" => max(0.0, base.caregiver_to_unemployed * 0.70),
            ),
        ),
        ScenarioSpec(
            id = "caregiver_reentry_boost",
            description = "Lower employed->caregiver and raise caregiver re-entry",
            labor_overrides = Dict(
                "employed_to_caregiver" => max(0.0, base.employed_to_caregiver * 0.65),
                "caregiver_to_unemployed" => min(1.0, base.caregiver_to_unemployed * 1.60),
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
    if isempty(scenario.labor_overrides)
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
            "labor_force" => Dict{String, Any}(k => v for (k, v) in pairs(scenario.labor_overrides)),
        ),
    )
end

function _count_statuses(households)
    counts = Dict{Symbol, Int}(s => 0 for s in STATUS_ORDER)
    for h in households
        s = h.labor_status
        if haskey(counts, s)
            counts[s] += 1
        end
    end
    return counts
end

function _capture_status_vector(households)
    return [h.labor_status for h in households]
end

function _transition_matrix(pre::Vector{Symbol}, post::Vector{Symbol})
    mat = zeros(Int, length(STATUS_ORDER), length(STATUS_ORDER))
    @inbounds for i in eachindex(pre)
        s0 = pre[i]
        s1 = post[i]
        haskey(STATUS_INDEX, s0) || continue
        haskey(STATUS_INDEX, s1) || continue
        mat[STATUS_INDEX[s0], STATUS_INDEX[s1]] += 1
    end
    return mat
end

function _state_consistency_counts(households)
    employed_mismatch = 0
    caregiver_employer_missing = 0
    for h in households
        if h.employed && !(h.labor_status in (:employed, :caregiver))
            employed_mismatch += 1
        elseif !h.employed && (h.labor_status in (:employed, :caregiver))
            employed_mismatch += 1
        end
        if h.labor_status == :caregiver && h.employer_id === nothing
            caregiver_employer_missing += 1
        end
    end
    return employed_mismatch, caregiver_employer_missing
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

function _run_single_seed(runtime, scenario::ScenarioSpec, seed::Int)
    rng = MersenneTwister(seed)
    economy = EconSim.initialize_economy(runtime.params, rng)
    last_metrics = collect_metrics(economy, nothing)

    step_kwargs = runtime.step_kwargs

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

    matrix_rows = NamedTuple[]
    state_rows = NamedTuple[]

    hard_fail_month = 0
    hard_fail_lfpr = 0.0
    hard_fail_reason = ""

    for month in 1:N_STEPS
        pre_status = _capture_status_vector(economy.households)
        pre_counts = _count_statuses(economy.households)

        metrics = step!(
            economy,
            runtime.params;
            step_kwargs...,
            rng = rng,
            last_metrics = last_metrics,
        )
        last_metrics = metrics

        post_status = _capture_status_vector(economy.households)
        post_counts = _count_statuses(economy.households)
        mat = _transition_matrix(pre_status, post_status)

        employed_mismatch, caregiver_employer_missing = _state_consistency_counts(economy.households)
        lfpr = metrics.labor_force_participation * 100.0
        u3 = metrics.unemployment_rate_u3 * 100.0
        u6 = metrics.unemployment_rate_u6 * 100.0
        hard_fail = (lfpr < 40.0 || lfpr > 85.0)

        if hard_fail && hard_fail_month == 0
            hard_fail_month = month
            hard_fail_lfpr = lfpr
            hard_fail_reason = lfpr < 40.0 ? "lfpr_below_40" : "lfpr_above_85"
        end

        for (from_idx, from_state) in enumerate(STATUS_ORDER)
            row_total = pre_counts[from_state]
            row_sum = 0
            for (to_idx, _) in enumerate(STATUS_ORDER)
                row_sum += mat[from_idx, to_idx]
            end
            row_feasible = row_total == row_sum

            for (to_idx, to_state) in enumerate(STATUS_ORDER)
                count = mat[from_idx, to_idx]
                prob = row_total > 0 ? count / row_total : 0.0
                push!(matrix_rows, (
                    scenario = scenario.id,
                    seed = seed,
                    month = month,
                    from_state = String(from_state),
                    to_state = String(to_state),
                    transition_count = count,
                    transition_probability = prob,
                    from_population = row_total,
                    row_sum = row_sum,
                    row_feasible = row_feasible,
                    lfpr = lfpr,
                    u3 = u3,
                    u6 = u6,
                    hard_fail_participation = hard_fail,
                ))
            end
        end

        push!(state_rows, (
            scenario = scenario.id,
            seed = seed,
            month = month,
            employed = post_counts[:employed],
            unemployed = post_counts[:unemployed],
            caregiver = post_counts[:caregiver],
            discouraged = post_counts[:discouraged],
            lfpr = lfpr,
            u3 = u3,
            u6 = u6,
            active_firms = metrics.active_firm_count,
            employed_mismatch = employed_mismatch,
            caregiver_employer_missing = caregiver_employer_missing,
            hard_fail_participation = hard_fail,
        ))
    end

    return (
        matrix_rows = matrix_rows,
        state_rows = state_rows,
        incident = (
            scenario = scenario.id,
            seed = seed,
            hard_fail_month = hard_fail_month,
            hard_fail_reason = hard_fail_reason,
            hard_fail_lfpr = hard_fail_lfpr,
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

function _incident_summary(state_rows, incidents, scenarios, out_path::String)
    lines = String[]
    push!(lines, "# Gap 1 Labor Impossible-State Incidents")
    push!(lines, "")
    push!(lines, "Generated: $(Dates.format(now(UTC), "yyyy-mm-ddTHH:MM:SSZ"))")
    push!(lines, "")
    push!(lines, "## Scope")
    push!(lines, "- Tier: calibration (`20000` households, `920` firms)")
    push!(lines, "- Seeds: `42,123,456,789,101112`")
    push!(lines, "- Scenarios: $(join(["`$(s.id)`" for s in scenarios], ", "))")
    push!(lines, "")

    push!(lines, "## Hard-Fail Onset by Scenario/Seed")
    push!(lines, "| scenario | seed | first_hard_fail_month | reason | lfpr_at_onset |")
    push!(lines, "|---|---:|---:|---|---:|")
    for row in incidents
        month_text = row.hard_fail_month == 0 ? "none" : string(row.hard_fail_month)
        reason = isempty(row.hard_fail_reason) ? "-" : row.hard_fail_reason
        lfpr_text = row.hard_fail_month == 0 ? "-" : @sprintf("%.3f", row.hard_fail_lfpr)
        push!(lines, "| $(row.scenario) | $(row.seed) | $month_text | $reason | $lfpr_text |")
    end
    push!(lines, "")

    push!(lines, "## Divergence Window (12 months preceding first hard-fail)")
    push!(lines, "| scenario | seed | pre_fail_months_used | mean_lfpr | mean_u3 | mean_u6 | mean_discouraged_share |")
    push!(lines, "|---|---:|---:|---:|---:|---:|---:|")

    for incident in incidents
        if incident.hard_fail_month == 0
            push!(lines, "| $(incident.scenario) | $(incident.seed) | 0 | - | - | - | - |")
            continue
        end
        start_month = max(1, incident.hard_fail_month - 12)
        prior = [
            r for r in state_rows
            if r.scenario == incident.scenario && r.seed == incident.seed && start_month <= r.month < incident.hard_fail_month
        ]
        n = length(prior)
        if n == 0
            push!(lines, "| $(incident.scenario) | $(incident.seed) | 0 | - | - | - | - |")
            continue
        end

        lfpr_mean = sum(r.lfpr for r in prior) / n
        u3_mean = sum(r.u3 for r in prior) / n
        u6_mean = sum(r.u6 for r in prior) / n
        discouraged_share = sum(r.discouraged / max(1, r.employed + r.unemployed + r.caregiver + r.discouraged) for r in prior) / n

        push!(lines, "| $(incident.scenario) | $(incident.seed) | $n | $(@sprintf("%.3f", lfpr_mean)) | $(@sprintf("%.3f", u3_mean)) | $(@sprintf("%.3f", u6_mean)) | $(@sprintf("%.5f", discouraged_share)) |")
    end
    push!(lines, "")

    push!(lines, "## Transition Feasibility Checks")
    push!(lines, "- Note: transition row feasibility is stored in matrix CSV. Any non-feasible row indicates accounting inconsistency in tracked transitions.")
    push!(lines, "- State-level employed/status mismatch count is exported per month in `labor_transition_trace_states_*.csv`.")
    push!(lines, "")

    push!(lines, "## Code-Path Map")
    push!(lines, "- `src/econsim/step_phases.jl`: `wage_and_labor_phase!` (Phase 7 + 7b ordering and post-transition sync)")
    push!(lines, "- `src/econsim/step.jl`: `process_labor_transitions!` (status transition rules)")
    push!(lines, "- `src/econsim/markets/labor_market.jl`: `run_labor_market!`, `process_layoffs!`, hiring path transitions")
    push!(lines, "- `src/econsim/metrics.jl`: `collect_metrics` (U3/U6/LFPR formulas and labor-state aggregation)")
    push!(lines, "- `scripts/realism_scorecard/evaluate_anchor_gate.jl`: `_hard_fail_participation_state_impossible` (LFPR hard-fail contract)")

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
    base_labor = base_runtime.step_kwargs.labor_force_params
    scenarios = _build_scenarios(base_labor)
    isempty(scenarios) && error("No scenarios selected. Check SCENARIO_ID.")

    matrix_rows = NamedTuple[]
    state_rows = NamedTuple[]
    incidents = NamedTuple[]

    println("[gap1] running labor diagnostics (scenarios=$(length(scenarios)), seeds=$(length(seeds)))")

    for scenario in scenarios
        runtime = _runtime_for_scenario(base_runtime, scenario)
        println("[gap1] scenario=$(scenario.id)")
        for seed in seeds
            println("  - seed=$seed")
            run = _run_single_seed(runtime, scenario, seed)
            append!(matrix_rows, run.matrix_rows)
            append!(state_rows, run.state_rows)
            push!(incidents, run.incident)
        end
    end

    matrix_path = joinpath(OUTPUT_DIR, "labor_transition_trace_matrix_$(tag).csv")
    states_path = joinpath(OUTPUT_DIR, "labor_transition_trace_states_$(tag).csv")
    incidents_path = joinpath(OUTPUT_DIR, "labor_impossible_state_incidents.md")

    _write_csv(matrix_path, matrix_rows)
    _write_csv(states_path, state_rows)
    _incident_summary(state_rows, incidents, scenarios, incidents_path)

    println("[gap1] wrote: $matrix_path")
    println("[gap1] wrote: $states_path")
    println("[gap1] wrote: $incidents_path")
end

end # module

StructureGapLaborDiagnosis.main()
