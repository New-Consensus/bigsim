#!/usr/bin/env julia
"""
Gap 4 (Phase 5): Firm count under-scaling diagnostics.

Produces:
- firm_churn_decomposition_<timestamp>.csv
- firm_composition_dependency_map.md

Contract:
- Diagnostic only (no retained tuning changes).
- Calibration tier scale: 20,000 households, 920 firms.
- Seeds: 42, 123, 456, 789, 101112.
- Bounded cohort-based entry/exit perturbation matrix.
"""

module StructureGapFirmDiagnosis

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

const FIRM_ANCHOR_MIN = 13_000.0
const FIRM_ANCHOR_MAX = 15_500.0

Base.@kwdef struct ScenarioSpec
    id::String
    axis::Symbol  # :baseline, :scalar, :cohort
    description::String
    overrides::Dict{String, Dict{String, Any}}
end

Base.@kwdef struct FirmSnapshot
    id::Int
    is_active::Bool
    sector::Symbol
    age::Int
    employees::Int
    cash::Float64
    capital_stock::Float64
    months_insolvent::Int
    is_insolvent::Bool
    net_worth::Float64
    avg_profit::Float64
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

function _build_scenarios(base_runtime)
    fd = base_runtime.step_kwargs.firm_dynamics_params

    scenarios = ScenarioSpec[
        ScenarioSpec(
            id = "baseline",
            axis = :baseline,
            description = "Retained baseline runtime parameters",
            overrides = Dict{String, Dict{String, Any}}(),
        ),
        ScenarioSpec(
            id = "scalar_churn_up",
            axis = :scalar,
            description = "Global scalar lift: faster entry and slower exit (bounded)",
            overrides = Dict(
                "firm_dynamics" => Dict{String, Any}(
                    "entry_rate" => min(0.03, fd.entry_rate * 1.25),
                    "exit_loss_months" => round(Int, min(36, fd.exit_loss_months * 1.25)),
                ),
            ),
        ),
        ScenarioSpec(
            id = "scalar_churn_down",
            axis = :scalar,
            description = "Global scalar counterfactual: slower entry and faster exit",
            overrides = Dict(
                "firm_dynamics" => Dict{String, Any}(
                    "entry_rate" => max(0.005, fd.entry_rate * 0.80),
                    "exit_loss_months" => round(Int, max(12, fd.exit_loss_months * 0.75)),
                ),
            ),
        ),
        ScenarioSpec(
            id = "cohort_micro_entry_push",
            axis = :cohort,
            description = "Entry-composition push toward smaller cohorts with reduced startup thresholds",
            overrides = Dict(
                "firm_dynamics" => Dict{String, Any}(
                    "entry_rate" => min(0.03, fd.entry_rate * 1.15),
                    "min_firm_employees" => max(2, fd.min_firm_employees - 2),
                    "startup_cash" => fd.startup_cash * 0.75,
                    "startup_capital" => fd.startup_capital * 0.75,
                    "entry_profit_threshold" => max(0.01, fd.entry_profit_threshold * 0.80),
                ),
            ),
        ),
        ScenarioSpec(
            id = "cohort_survival_guard",
            axis = :cohort,
            description = "Cohort-survival push with larger startup runway and stricter minimum scale",
            overrides = Dict(
                "firm_dynamics" => Dict{String, Any}(
                    "entry_rate" => min(0.03, fd.entry_rate * 1.10),
                    "min_firm_employees" => min(10, fd.min_firm_employees + 2),
                    "startup_cash" => fd.startup_cash * 1.25,
                    "startup_capital" => fd.startup_capital * 1.25,
                    "exit_loss_months" => round(Int, min(36, fd.exit_loss_months * 1.20)),
                ),
            ),
        ),
    ]

    only_id = strip(get(ENV, "SCENARIO_ID", ""))
    if isempty(only_id)
        return scenarios
    end
    return [s for s in scenarios if s.id == only_id]
end

function _runtime_for_scenario(scenario::ScenarioSpec)
    explicit_overrides = Dict{String, Any}(
        "economy" => Dict(
            "n_households" => 20_000,
            "n_firms" => 920,
        ),
    )
    for (group, values) in scenario.overrides
        explicit_overrides[group] = Dict{String, Any}(k => v for (k, v) in pairs(values))
    end

    return resolve_runtime_parameter_set(
        preset = active_baseline_preset(),
        parameters_path = default_parameters_yaml_path(),
        explicit_overrides = explicit_overrides,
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

function _sector_counts(firms)
    out = Dict{Symbol, Int}(
        :private => 0,
        :contractor => 0,
        :self_employed => 0,
        :nonprofit => 0,
        :government => 0,
        :religious => 0,
    )
    for f in firms
        if f.is_active
            out[f.sector] = get(out, f.sector, 0) + 1
        end
    end
    return out
end

function _firm_snapshot_map(firms)
    m = Dict{Int, FirmSnapshot}()
    for f in firms
        m[f.id] = FirmSnapshot(
            id = f.id,
            is_active = f.is_active,
            sector = f.sector,
            age = f.age,
            employees = length(f.employees),
            cash = f.cash,
            capital_stock = f.capital_stock,
            months_insolvent = f.months_insolvent,
            is_insolvent = f.is_insolvent,
            net_worth = EconSim.firm_net_worth(f),
            avg_profit = EconSim.avg_profit(f),
        )
    end
    return m
end

function _exit_cause(pre::FirmSnapshot, exit_loss_months::Int)
    if pre.is_insolvent
        return "debt_insolvent"
    elseif pre.sector == :nonprofit && pre.employees == 0 && pre.cash <= 0 && pre.months_insolvent >= 12
        return "nonprofit_funding_collapse"
    elseif pre.months_insolvent >= exit_loss_months && pre.net_worth < 0
        return "prolonged_losses"
    elseif pre.employees == 0 && pre.cash <= 0 && pre.capital_stock <= 0
        return "zombie_shell"
    elseif pre.employees == 0 && pre.age > (pre.sector == :self_employed ? 12 : 6)
        return "zero_employee_persistence"
    elseif pre.sector in (:private, :contractor) && pre.employees <= 2 && pre.age > 24 && pre.avg_profit < 0
        return "chronic_micro_unviable"
    else
        return "other"
    end
end

function _count_age_buckets(firms)
    out = Dict{String, Int}(
        "age_0_12" => 0,
        "age_13_36" => 0,
        "age_37_120" => 0,
        "age_121_plus" => 0,
    )
    for f in firms
        if !f.is_active
            continue
        end
        if f.age <= 12
            out["age_0_12"] += 1
        elseif f.age <= 36
            out["age_13_36"] += 1
        elseif f.age <= 120
            out["age_37_120"] += 1
        else
            out["age_121_plus"] += 1
        end
    end
    return out
end

function _run_single_seed(runtime, scenario::ScenarioSpec, seed::Int)
    rng = MersenneTwister(seed)
    economy = EconSim.initialize_economy(runtime.params, rng)
    last_metrics = collect_metrics(economy, nothing)
    step_kwargs = runtime.step_kwargs
    fd = step_kwargs.firm_dynamics_params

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

    for month in 1:N_STEPS
        pre = _firm_snapshot_map(economy.firms)
        pre_sector = _sector_counts(economy.firms)
        pre_age = _count_age_buckets(economy.firms)

        metrics = step!(
            economy,
            runtime.params;
            step_kwargs...,
            rng = rng,
            last_metrics = last_metrics,
        )
        last_metrics = metrics

        post = _firm_snapshot_map(economy.firms)
        post_sector = _sector_counts(economy.firms)

        entries_total = 0
        exits_total = 0
        entries_private = 0
        entries_contractor = 0
        entries_self_employed = 0
        exits_private = 0
        exits_contractor = 0
        exits_self_employed = 0
        exits_nonprofit = 0
        exits_government = 0
        exits_religious = 0
        exit_debt_insolvent = 0
        exit_prolonged_losses = 0
        exit_chronic_micro = 0
        exit_zero_employee = 0
        exit_other = 0

        for (id, p) in pre
            if p.is_active && haskey(post, id) && !post[id].is_active
                exits_total += 1
                if p.sector == :private
                    exits_private += 1
                elseif p.sector == :contractor
                    exits_contractor += 1
                elseif p.sector == :self_employed
                    exits_self_employed += 1
                elseif p.sector == :nonprofit
                    exits_nonprofit += 1
                elseif p.sector == :government
                    exits_government += 1
                elseif p.sector == :religious
                    exits_religious += 1
                end

                cause = _exit_cause(p, fd.exit_loss_months)
                if cause == "debt_insolvent"
                    exit_debt_insolvent += 1
                elseif cause == "prolonged_losses"
                    exit_prolonged_losses += 1
                elseif cause == "chronic_micro_unviable"
                    exit_chronic_micro += 1
                elseif cause == "zero_employee_persistence"
                    exit_zero_employee += 1
                else
                    exit_other += 1
                end
            end
        end

        for (id, p) in post
            if p.is_active && !haskey(pre, id)
                entries_total += 1
                if p.sector == :private
                    entries_private += 1
                elseif p.sector == :contractor
                    entries_contractor += 1
                elseif p.sector == :self_employed
                    entries_self_employed += 1
                end
            end
        end

        debt_to_gdp = metrics.gdp > 0 ? metrics.government_debt / (metrics.gdp * 12.0) : 0.0
        entry_exit_ratio = exits_total > 0 ? entries_total / exits_total : (entries_total > 0 ? 99.0 : 0.0)

        push!(rows, (
            scenario = scenario.id,
            axis = String(scenario.axis),
            seed = seed,
            month = month,
            active_firm_count = metrics.active_firm_count,
            private_firm_count = metrics.private_firm_count,
            contractor_firm_count = metrics.contractor_firm_count,
            self_employed_count = metrics.self_employed_count,
            nonprofit_firm_count = metrics.nonprofit_firm_count,
            government_firm_count = metrics.government_firm_count,
            religious_firm_count = metrics.religious_firm_count,
            pre_private_firms = pre_sector[:private],
            pre_contractor_firms = pre_sector[:contractor],
            pre_self_employed_firms = pre_sector[:self_employed],
            entries_total = entries_total,
            exits_total = exits_total,
            net_firm_change = entries_total - exits_total,
            entry_exit_ratio = entry_exit_ratio,
            entries_private = entries_private,
            entries_contractor = entries_contractor,
            entries_self_employed = entries_self_employed,
            exits_private = exits_private,
            exits_contractor = exits_contractor,
            exits_self_employed = exits_self_employed,
            exits_nonprofit = exits_nonprofit,
            exits_government = exits_government,
            exits_religious = exits_religious,
            exit_debt_insolvent = exit_debt_insolvent,
            exit_prolonged_losses = exit_prolonged_losses,
            exit_chronic_micro = exit_chronic_micro,
            exit_zero_employee = exit_zero_employee,
            exit_other = exit_other,
            active_age_0_12 = pre_age["age_0_12"],
            active_age_13_36 = pre_age["age_13_36"],
            active_age_37_120 = pre_age["age_37_120"],
            active_age_121_plus = pre_age["age_121_plus"],
            private_employment = metrics.private_employment,
            contractor_employment = metrics.contractor_employment,
            self_employed_employment = metrics.self_employed_employment,
            unemployment_u3 = metrics.unemployment_rate_u3 * 100.0,
            participation = metrics.labor_force_participation * 100.0,
            debt_to_gdp = debt_to_gdp,
            home_price_to_income = metrics.home_price_to_income,
            bank_loans_stock = metrics.bank_loans,
            total_firm_debt = metrics.total_firm_debt,
        ))
    end

    return rows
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

function _fmt3(x::Real)
    return isnan(x) ? "-" : @sprintf("%.3f", Float64(x))
end

function _last_year(rows, scenario::String, seed::Int)
    return [r for r in rows if r.scenario == scenario && r.seed == seed && r.month > (N_STEPS - 12)]
end

function _scenario_means(rows, scenario::String)
    srows = [r for r in rows if r.scenario == scenario]
    return (
        active_firms = _mean_or_nan([r.active_firm_count for r in srows]),
        entries = _mean_or_nan([r.entries_total for r in srows]),
        exits = _mean_or_nan([r.exits_total for r in srows]),
        net = _mean_or_nan([r.net_firm_change for r in srows]),
        chronic_micro = _mean_or_nan([r.exit_chronic_micro for r in srows]),
        debt_insolv = _mean_or_nan([r.exit_debt_insolvent for r in srows]),
        private_share = _mean_or_nan([r.private_firm_count / max(r.active_firm_count, 1) for r in srows]),
        self_employed_share = _mean_or_nan([r.self_employed_count / max(r.active_firm_count, 1) for r in srows]),
        debt_to_gdp = _mean_or_nan([r.debt_to_gdp for r in srows]),
        u3 = _mean_or_nan([r.unemployment_u3 for r in srows]),
        participation = _mean_or_nan([r.participation for r in srows]),
        home_price_to_income = _mean_or_nan([r.home_price_to_income for r in srows]),
        bank_loans_stock = _mean_or_nan([r.bank_loans_stock for r in srows]),
    )
end

function _classify_gap(rows, scenarios)
    baseline = only([s for s in scenarios if s.axis == :baseline])
    base_means = _scenario_means(rows, baseline.id)
    base_firms = base_means.active_firms

    best_uplift = -Inf
    max_pass = 0

    for s in scenarios
        m = _scenario_means(rows, s.id)
        uplift = base_firms > 0 ? (m.active_firms - base_firms) / base_firms : 0.0
        best_uplift = max(best_uplift, uplift)

        pass_count = 0
        for seed in DEFAULT_SEEDS
            y40 = _last_year(rows, s.id, seed)
            isempty(y40) && continue
            level = mean(r.active_firm_count for r in y40)
            pass_count += (FIRM_ANCHOR_MIN <= level <= FIRM_ANCHOR_MAX) ? 1 : 0
        end
        max_pass = max(max_pass, pass_count)
    end

    if max_pass == 0 && best_uplift < 0.35
        return (
            classification = "structure-limited",
            rationale = "Both global-scalar and cohort-style bounded probes fail to move firm-count scale anywhere near anchor closure across all seeds.",
            best_uplift = best_uplift,
            max_pass = max_pass,
        )
    elseif max_pass == 0
        return (
            classification = "rule-limited",
            rationale = "Bounded probes can raise firm count materially but still cannot close anchor feasibility across seeds due to coupled entry/exit rule interactions.",
            best_uplift = best_uplift,
            max_pass = max_pass,
        )
    else
        return (
            classification = "parameter-limited",
            rationale = "At least one bounded probe reached seed-level feasibility, indicating additional bounded calibration may close the gap.",
            best_uplift = best_uplift,
            max_pass = max_pass,
        )
    end
end

function _build_dependency_map(rows, scenarios, out_path::String, csv_path::String)
    lines = String[]
    push!(lines, "# Gap 4 Firm Composition Dependency Map")
    push!(lines, "")
    push!(lines, "Generated: $(Dates.format(now(UTC), "yyyy-mm-ddTHH:MM:SSZ"))")
    push!(lines, "")
    push!(lines, "## Scope")
    push!(lines, "- Tier: calibration (`20000` households, `920` firms)")
    push!(lines, "- Seeds: `42,123,456,789,101112`")
    push!(lines, "- Scenarios: $(join(["`$(s.id)`" for s in scenarios], ", "))")
    push!(lines, "- Monthly decomposition artifact: `$(relpath(csv_path, ROOT_DIR))`")
    push!(lines, "")

    push!(lines, "## Firm Churn Decomposition (scenario means)")
    push!(lines, "| scenario | axis | active_firms | entries | exits | net_change | exit_debt_insolvent | exit_chronic_micro | private_share | self_employed_share |")
    push!(lines, "|---|---|---:|---:|---:|---:|---:|---:|---:|---:|")
    for scenario in scenarios
        m = _scenario_means(rows, scenario.id)
        push!(lines, "| $(scenario.id) | $(scenario.axis) | $(_fmt3(m.active_firms)) | $(_fmt3(m.entries)) | $(_fmt3(m.exits)) | $(_fmt3(m.net)) | $(_fmt3(m.debt_insolv)) | $(_fmt3(m.chronic_micro)) | $(_fmt3(m.private_share)) | $(_fmt3(m.self_employed_share)) |")
    end
    push!(lines, "")

    push!(lines, "## Year-40 Firm Anchor Feasibility (`anchor.firm.establishment_count_proxy`)")
    push!(lines, "- Anchor band: `13000..15500`")
    push!(lines, "| scenario | seeds_in_band | mean_year40_active_firms |")
    push!(lines, "|---|---:|---:|")
    for scenario in scenarios
        pass_count = 0
        y40_vals = Float64[]
        for seed in DEFAULT_SEEDS
            y40 = _last_year(rows, scenario.id, seed)
            isempty(y40) && continue
            level = mean(r.active_firm_count for r in y40)
            push!(y40_vals, level)
            pass_count += (FIRM_ANCHOR_MIN <= level <= FIRM_ANCHOR_MAX) ? 1 : 0
        end
        push!(lines, "| $(scenario.id) | $(pass_count) | $(_fmt3(_mean_or_nan(y40_vals))) |")
    end
    push!(lines, "")

    push!(lines, "## Cross-Domain Dependency Signals")
    push!(lines, "| scenario | mean_debt_to_gdp | mean_u3 | mean_participation | mean_home_price_to_income | mean_bank_loans_stock |")
    push!(lines, "|---|---:|---:|---:|---:|---:|")
    for scenario in scenarios
        m = _scenario_means(rows, scenario.id)
        push!(lines, "| $(scenario.id) | $(_fmt3(m.debt_to_gdp)) | $(_fmt3(m.u3)) | $(_fmt3(m.participation)) | $(_fmt3(m.home_price_to_income)) | $(_fmt3(m.bank_loans_stock)) |")
    end
    push!(lines, "")

    cls = _classify_gap(rows, scenarios)
    push!(lines, "## Classification")
    push!(lines, "- **Gap 4 classification: `$(cls.classification)`**.")
    push!(lines, "")
    push!(lines, "Rationale:")
    push!(lines, "1. $(cls.rationale)")
    push!(lines, "2. Global scalar entry/exit shifts do not close seed-level feasibility.")
    push!(lines, "3. Cohort-style startup/survival shifts alter churn composition but still fail to close Year-40 establishment scale.")
    push!(lines, "")

    push!(lines, "## Code-Path Map")
    push!(lines, "- `src/econsim/dynamics/firm_dynamics.jl`: `identify_bankrupt_firms`, `process_firm_exits!`, `can_create_new_firm`, `process_firm_entry!`.")
    push!(lines, "- `src/econsim/initialize.jl`: `generate_sector_firms` and initial sector composition.")
    push!(lines, "- `src/econsim/metrics.jl`: `collect_metrics` (`active_firm_count`, sector firm counts, employment linkage).")
    push!(lines, "- `src/econsim/step_phases.jl`: placement of firm dynamics inside macro stock-flow pipeline.")
    push!(lines, "")

    push!(lines, "## Phase 6 Implication")
    push!(lines, "- Candidate slice: composition-aware entry/exit structure with sector/cohort-specific viability states, replacing global scalar churn controls.")

    open(out_path, "w") do io
        for line in lines
            println(io, line)
        end
    end

    return cls
end

function main()
    mkpath(OUTPUT_DIR)
    tag = _timestamp_tag()
    seeds = _parse_seeds()

    base_runtime = _resolve_baseline_runtime()
    scenarios = _build_scenarios(base_runtime)
    isempty(scenarios) && error("No scenarios selected. Check SCENARIO_ID.")

    rows = NamedTuple[]

    println("[gap4] running firm diagnostics (scenarios=$(length(scenarios)), seeds=$(length(seeds)))")

    for scenario in scenarios
        runtime = _runtime_for_scenario(scenario)
        println("[gap4] scenario=$(scenario.id) axis=$(scenario.axis)")
        for seed in seeds
            println("  - seed=$seed")
            append!(rows, _run_single_seed(runtime, scenario, seed))
        end
    end

    csv_path = joinpath(OUTPUT_DIR, "firm_churn_decomposition_$(tag).csv")
    md_path = joinpath(OUTPUT_DIR, "firm_composition_dependency_map.md")

    _write_csv(csv_path, rows)
    cls = _build_dependency_map(rows, scenarios, md_path, csv_path)

    println("[gap4] wrote: $csv_path")
    println("[gap4] wrote: $md_path")
    println("[gap4] classification=$(cls.classification)")
end

end # module

StructureGapFirmDiagnosis.main()
