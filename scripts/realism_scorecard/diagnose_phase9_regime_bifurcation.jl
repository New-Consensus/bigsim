#!/usr/bin/env julia
"""
Phase 9 Step 1: Cross-seed regime map and bifurcation diagnostics.

Diagnostic-only artifact generator (no simulator logic changes).

Outputs in `docs/realism_scorecard/artifacts/phase9/`:
- `seed_regime_monthly_profile_<timestamp>.csv`
- `seed_regime_snapshots_<timestamp>.csv`
- `seed_regime_divergence_<timestamp>.csv`
- `seed_regime_tipping_trace_<timestamp>.csv`
- `seed_regime_tipping_summary_<timestamp>.csv`
- `seed_regime_deflation_trace_<timestamp>.csv`
- `seed_regime_deflation_summary_<timestamp>.csv`
- `seed_regime_homeownership_trace_<timestamp>.csv`
- `seed_regime_homeownership_summary_<timestamp>.csv`
- `seed_regime_early_coupling_trace_<timestamp>.csv`
- `seed_regime_early_coupling_summary_<timestamp>.csv`
- `phase9_regime_map.md`
- `phase9_deflation_trace.md`
- `phase9_homeownership_trace.md`
- `phase9_early_coupling_trace.md`
- `phase9_handoff.md`
"""

module Phase9RegimeBifurcation

using Dates
using DelimitedFiles
using Printf
using Random
using Statistics

const ROOT_DIR = normpath(joinpath(@__DIR__, "..", ".."))
include(joinpath(ROOT_DIR, "src", "econsim", "EconSim.jl"))
using .EconSim

const OUTPUT_DIR = joinpath(ROOT_DIR, "docs", "realism_scorecard", "artifacts", "phase9")
const ANCHOR_RESULTS_CSV = joinpath(ROOT_DIR, "docs", "realism_scorecard", "artifacts", "anchor_gate", "anchor_gate_results.csv")
const DEFAULT_SEEDS = [42, 123, 456, 789, 101112]
const N_STEPS = parse(Int, get(ENV, "N_STEPS", string(40 * 12)))
const WARMUP_MONTHS = parse(Int, get(ENV, "WARMUP_MONTHS", "240"))
const SNAPSHOT_INTERVAL = parse(Int, get(ENV, "SNAPSHOT_INTERVAL", "60"))

const U3_RANGE_THRESHOLD_PP = 5.0
const LFPR_RANGE_THRESHOLD_PP = 8.0
const FIRM_RANGE_THRESHOLD = 500
const GDP_RATIO_THRESHOLD = 1.50
const DEBT_GDP_RANGE_THRESHOLD = 0.35
const DIVERGENCE_WINDOW = 12

const REGIME_TIGHT_U3_MAX = 4.0
const REGIME_TIGHT_LFPR_MIN = 67.0
const REGIME_SLACK_U3_MIN = 9.0
const REGIME_SLACK_LFPR_MAX = 58.0
const REGIME_SLACK_DEBT_GDP_MIN = 0.90
const EARLY_CLASS_WINDOW_MONTHS = 120
const TIPPING_WINDOW_SHORT = 24
const TIPPING_WINDOW_LONG = 120
const EARLY_COUPLING_WINDOW = 24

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

function _resolve_runtime()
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

function _active_firm_ids(firms)
    out = Set{Int}()
    for f in firms
        if f.is_active
            push!(out, f.id)
        end
    end
    return out
end

function _labor_transition_counts(pre_status::Vector{Symbol}, post_status::Vector{Symbol})
    transitions = Dict{Tuple{Symbol, Symbol}, Int}()
    for i in eachindex(pre_status)
        from = pre_status[i]
        to = post_status[i]
        if from != to
            key = (from, to)
            transitions[key] = get(transitions, key, 0) + 1
        end
    end
    return transitions
end

function _transition_get(transitions, from::Symbol, to::Symbol)
    return get(transitions, (from, to), 0)
end

function _run_single_seed(runtime, seed::Int)
    # Keep deterministic even if any path touches global RNG.
    Random.seed!(seed)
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

    rows = NamedTuple[]
    snapshot_rows = NamedTuple[]

    for month in 1:N_STEPS
        pre_status = Symbol[h.labor_status for h in economy.households]
        pre_active_firm_ids = _active_firm_ids(economy.firms)

        metrics = step!(
            economy,
            runtime.params;
            step_kwargs...,
            rng = rng,
            last_metrics = last_metrics,
        )
        last_metrics = metrics

        post_status = Symbol[h.labor_status for h in economy.households]
        post_active_firm_ids = _active_firm_ids(economy.firms)
        transitions = _labor_transition_counts(pre_status, post_status)

        firm_entries = length(setdiff(post_active_firm_ids, pre_active_firm_ids))
        firm_exits = length(setdiff(pre_active_firm_ids, post_active_firm_ids))
        net_firm_change = firm_entries - firm_exits
        entry_exit_ratio = firm_exits > 0 ? firm_entries / firm_exits : (firm_entries > 0 ? 99.0 : 0.0)

        annual_nominal_gdp = metrics.gdp * 12.0
        debt_to_gdp = annual_nominal_gdp > 0 ? metrics.government_debt / annual_nominal_gdp : 0.0
        sim_year = 1986 + ((month - 1) ÷ 12)

        row = (
            seed = seed,
            month = month,
            sim_year = sim_year,
            unemployment_u3 = metrics.unemployment_rate_u3 * 100.0,
            labor_force_participation = metrics.labor_force_participation * 100.0,
            active_firm_count = metrics.active_firm_count,
            annual_nominal_gdp = annual_nominal_gdp,
            debt_to_gdp = debt_to_gdp,
            avg_price = metrics.avg_price,
            monthly_inflation = metrics.inflation * 100.0,
            avg_wage = metrics.avg_wage,
            total_consumption = metrics.total_consumption,
            total_production = metrics.total_production,
            avg_markup = metrics.avg_markup,
            total_inventory = metrics.total_inventory,
            inventory_months = metrics.inventory_months,
            homeownership_rate = metrics.homeownership_rate * 100.0,
            home_price_to_income = metrics.home_price_to_income,
            home_price_index = metrics.home_price_index,
            avg_ltv = metrics.avg_ltv,
            total_mortgage_debt = metrics.total_mortgage_debt,
            foreclosures_this_month = metrics.foreclosures_this_month,
            total_foreclosures = metrics.total_foreclosures,
            mortgage_rate = metrics.mortgage_rate * 100.0,
            labor_emp_to_unemp = _transition_get(transitions, :employed, :unemployed),
            labor_unemp_to_emp = _transition_get(transitions, :unemployed, :employed),
            labor_emp_to_discouraged = _transition_get(transitions, :employed, :discouraged),
            labor_discouraged_to_unemp = _transition_get(transitions, :discouraged, :unemployed),
            labor_unemp_to_discouraged = _transition_get(transitions, :unemployed, :discouraged),
            labor_caregiver_to_unemp = _transition_get(transitions, :caregiver, :unemployed),
            labor_unemp_to_caregiver = _transition_get(transitions, :unemployed, :caregiver),
            firm_entries = firm_entries,
            firm_exits = firm_exits,
            firm_net_change = net_firm_change,
            firm_entry_exit_ratio = entry_exit_ratio,
        )

        push!(rows, row)
        if month == 1 || month == N_STEPS || (month % SNAPSHOT_INTERVAL == 0)
            push!(snapshot_rows, row)
        end
    end

    return rows, snapshot_rows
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
                if val isa Float64
                    push!(vals, @sprintf("%.8f", val))
                elseif val isa Bool
                    push!(vals, val ? "true" : "false")
                else
                    push!(vals, string(val))
                end
            end
            println(io, join(vals, ","))
        end
    end
end

function _month_rows(rows, month::Int)
    return [r for r in rows if r.month == month]
end

function _range(xs)
    return maximum(xs) - minimum(xs)
end

function _first_sustained_month(rows, cond::Function)
    for month in 1:(N_STEPS - DIVERGENCE_WINDOW + 1)
        ok = true
        for m in month:(month + DIVERGENCE_WINDOW - 1)
            if !cond(_month_rows(rows, m))
                ok = false
                break
            end
        end
        if ok
            return month
        end
    end
    return 0
end

function _timing_bucket(month::Int)
    if month == 0
        return "not_detected"
    elseif month <= 120
        return "early_0_10y"
    elseif month <= 300
        return "mid_10_25y"
    else
        return "late_25_40y"
    end
end

function _build_divergence_rows(rows)
    out = NamedTuple[]
    for month in 1:N_STEPS
        mrows = _month_rows(rows, month)
        u3 = [r.unemployment_u3 for r in mrows]
        lfpr = [r.labor_force_participation for r in mrows]
        firms = [Float64(r.active_firm_count) for r in mrows]
        ngdp = [r.annual_nominal_gdp for r in mrows]
        debt = [r.debt_to_gdp for r in mrows]
        push!(out, (
            month = month,
            sim_year = 1986 + ((month - 1) ÷ 12),
            seed_count = length(mrows),
            u3_range_pp = _range(u3),
            lfpr_range_pp = _range(lfpr),
            active_firm_range = _range(firms),
            nominal_gdp_ratio = minimum(ngdp) > 0 ? maximum(ngdp) / minimum(ngdp) : 0.0,
            debt_to_gdp_range = _range(debt),
        ))
    end
    return out
end

function _hiring_cap_rate(unemp_rate_now::Float64)
    if unemp_rate_now > 0.09
        return 0.100
    elseif unemp_rate_now > 0.07
        return 0.075 + (unemp_rate_now - 0.07) / 0.02 * 0.025
    elseif unemp_rate_now > 0.06
        return 0.062
    elseif unemp_rate_now > 0.05
        return 0.052
    elseif unemp_rate_now > 0.04
        return 0.033
    elseif unemp_rate_now > 0.03
        return 0.022
    elseif unemp_rate_now > 0.02
        return 0.016
    end
    return 0.011
end

function _match_prob(unemp_rate_now::Float64)
    if unemp_rate_now > 0.18
        return 0.95
    elseif unemp_rate_now > 0.12
        return 0.85
    elseif unemp_rate_now > 0.08
        return 0.75
    end
    return 0.60
end

function _nonemployment_rate(u3_pct::Float64, lfpr_pct::Float64)
    u3 = u3_pct / 100.0
    lfpr = lfpr_pct / 100.0
    employed_share = lfpr * (1.0 - u3)
    return clamp(1.0 - employed_share, 0.0, 1.0)
end

function _build_tipping_rows(rows, runtime)
    labor_params = runtime.step_kwargs.labor_force_params
    firm_params = runtime.step_kwargs.firm_dynamics_params
    seeds = sort(unique(r.seed for r in rows))
    out = NamedTuple[]

    for seed in seeds
        srows = sort([r for r in rows if r.seed == seed], by = r -> r.month)
        isempty(srows) && continue
        prev = srows[1]

        for row in srows
            nonemployment_rate = _nonemployment_rate(row.unemployment_u3, row.labor_force_participation)
            cap_rate = _hiring_cap_rate(nonemployment_rate)
            match_prob = _match_prob(nonemployment_rate)

            u3 = row.unemployment_u3 / 100.0
            lfpr = row.labor_force_participation / 100.0
            u3_gap = max(0.0, u3 - labor_params.feasible_u3_ceiling)
            u3_emergency_pressure = clamp(
                u3_gap / max(0.35 - labor_params.feasible_u3_ceiling, 1.0e-9),
                0.0,
                1.0,
            )
            lfpr_near_floor = lfpr < (labor_params.feasible_lfpr_floor_emergency + 0.03)
            exit_smoothing_zone = u3_emergency_pressure > 0.0 && lfpr_near_floor

            debt_stock = row.debt_to_gdp * row.annual_nominal_gdp
            prev_debt_stock = prev.debt_to_gdp * prev.annual_nominal_gdp
            debt_delta = debt_stock - prev_debt_stock
            gdp_delta = row.annual_nominal_gdp - prev.annual_nominal_gdp
            debt_ratio_delta = row.debt_to_gdp - prev.debt_to_gdp
            debt_side = prev.annual_nominal_gdp > 0 ? debt_delta / prev.annual_nominal_gdp : 0.0
            gdp_side = if prev.annual_nominal_gdp > 0 && row.annual_nominal_gdp > 0
                -prev_debt_stock * gdp_delta / (prev.annual_nominal_gdp * row.annual_nominal_gdp)
            else
                0.0
            end

            net_unemp_flow =
                (row.labor_emp_to_unemp + row.labor_discouraged_to_unemp + row.labor_caregiver_to_unemp) -
                (row.labor_unemp_to_emp + row.labor_unemp_to_discouraged + row.labor_unemp_to_caregiver)
            entry_exit_inversion = row.firm_exits > 0 && row.firm_entries < row.firm_exits
            entry_gate_unemployment_block = nonemployment_rate < firm_params.min_unemployment_for_entry

            push!(out, (
                seed = row.seed,
                month = row.month,
                sim_year = row.sim_year,
                unemployment_u3 = row.unemployment_u3,
                labor_force_participation = row.labor_force_participation,
                nonemployment_rate = nonemployment_rate,
                active_firm_count = row.active_firm_count,
                annual_nominal_gdp = row.annual_nominal_gdp,
                debt_to_gdp = row.debt_to_gdp,
                debt_ratio_delta = debt_ratio_delta,
                debt_ratio_debt_side = debt_side,
                debt_ratio_gdp_side = gdp_side,
                debt_ratio_decomp_residual = debt_ratio_delta - (debt_side + gdp_side),
                debt_delta = debt_delta,
                gdp_delta = gdp_delta,
                net_unemp_flow = net_unemp_flow,
                entry_exit_ratio = row.firm_entry_exit_ratio,
                entry_exit_inversion = entry_exit_inversion,
                hiring_cap_rate = cap_rate,
                hiring_match_prob = match_prob,
                hiring_emergency_cap_active = nonemployment_rate > 0.10,
                entry_gate_unemployment_block = entry_gate_unemployment_block,
                high_unemployment_entry_signal = nonemployment_rate > 0.12,
                moderate_unemployment_entry_signal = nonemployment_rate > 0.05,
                u3_emergency_pressure = u3_emergency_pressure,
                lfpr_near_emergency_floor = lfpr_near_floor,
                exit_smoothing_zone = exit_smoothing_zone,
            ))

            prev = row
        end
    end

    return out
end

function _share(window_rows, pred::Function)
    isempty(window_rows) && return 0.0
    return count(pred, window_rows) / length(window_rows)
end

function _sum_pos(xs)
    s = 0.0
    for x in xs
        if x > 0
            s += x
        end
    end
    return s
end

function _seed_regime_lookup(monthly_rows)
    seeds = sort(unique(r.seed for r in monthly_rows))
    m = Dict{Int, String}()
    for seed in seeds
        c = _classify_seed_regime(monthly_rows, seed)
        m[seed] = c.regime
    end
    return m
end

function _build_tipping_summary_rows(tipping_rows, monthly_rows)
    seeds = sort(unique(r.seed for r in tipping_rows))
    regime_by_seed = _seed_regime_lookup(monthly_rows)
    out = NamedTuple[]

    for seed in seeds
        srows = sort([r for r in tipping_rows if r.seed == seed], by = r -> r.month)
        early24 = [r for r in srows if 1 <= r.month <= min(TIPPING_WINDOW_SHORT, N_STEPS)]
        early120 = [r for r in srows if 1 <= r.month <= min(TIPPING_WINDOW_LONG, N_STEPS)]

        debt_ratio_rise = _sum_pos(r.debt_ratio_delta for r in early120)
        debt_side_rise = _sum_pos(r.debt_ratio_debt_side for r in early120)
        gdp_side_rise = _sum_pos(r.debt_ratio_gdp_side for r in early120)
        debt_driver = gdp_side_rise > debt_side_rise ? "gdp_denominator" : "debt_stock"

        push!(out, (
            seed = seed,
            regime = get(regime_by_seed, seed, "unknown"),
            early24_high_u3_share = _share(early24, r -> r.unemployment_u3 >= REGIME_SLACK_U3_MIN),
            early24_low_lfpr_share = _share(early24, r -> r.labor_force_participation <= REGIME_SLACK_LFPR_MAX),
            early24_positive_unemp_flow_share = _share(early24, r -> r.net_unemp_flow > 0),
            early24_hiring_floor_share = _share(early24, r -> r.hiring_cap_rate <= 0.022),
            early24_entry_gate_block_share = _share(early24, r -> r.entry_gate_unemployment_block),
            early24_entry_exit_inversion_share = _share(early24, r -> r.entry_exit_inversion),
            early24_exit_smoothing_zone_share = _share(early24, r -> r.exit_smoothing_zone),
            early120_debt_ratio_rise_pp = debt_ratio_rise * 100.0,
            early120_debt_ratio_debt_side_pp = debt_side_rise * 100.0,
            early120_debt_ratio_gdp_side_pp = gdp_side_rise * 100.0,
            early120_dominant_debt_driver = debt_driver,
            early120_avg_annual_nominal_gdp = _mean_or_nan([r.annual_nominal_gdp for r in early120]),
            y35_40_avg_annual_nominal_gdp = _mean_or_nan([r.annual_nominal_gdp for r in srows[max(1, end - 59):end]]),
        ))
    end

    return out
end

function _ranked_driver_rows(summary_rows)
    n = max(length(summary_rows), 1)
    d1 = _share(summary_rows, r -> r.early24_high_u3_share > 0.50 || r.early24_low_lfpr_share > 0.50)
    d2 = _share(summary_rows, r -> r.early24_hiring_floor_share > 0.50)
    d3 = _share(summary_rows, r -> r.early24_entry_gate_block_share > 0.50)
    d4 = _share(summary_rows, r -> r.early24_entry_exit_inversion_share > 0.50)
    d5 = _share(summary_rows, r -> r.early120_dominant_debt_driver == "gdp_denominator")

    rows = [
        (
            rank = 1,
            driver = "Early labor-state split (U3/LFPR corridor)",
            affected_seed_share = d1,
            score = d1,
            code_locus = "src/econsim/markets/labor_market.jl:560; src/econsim/markets/labor_market.jl:700",
            trigger_proxy = "early24_high_u3_share or early24_low_lfpr_share > 0.50",
        ),
        (
            rank = 2,
            driver = "Tight hiring-cap floor activation",
            affected_seed_share = d2,
            score = d2,
            code_locus = "src/econsim/markets/labor_market.jl:560",
            trigger_proxy = "early24_hiring_floor_share > 0.50",
        ),
        (
            rank = 3,
            driver = "Firm-entry unemployment gate blocked",
            affected_seed_share = d3,
            score = d3,
            code_locus = "src/econsim/dynamics/firm_dynamics.jl:690",
            trigger_proxy = "early24_entry_gate_block_share > 0.50",
        ),
        (
            rank = 4,
            driver = "Entry/exit inversion (churn pressure)",
            affected_seed_share = d4,
            score = d4,
            code_locus = "src/econsim/dynamics/firm_dynamics.jl:878",
            trigger_proxy = "early24_entry_exit_inversion_share > 0.50",
        ),
        (
            rank = 5,
            driver = "Debt/GDP rise dominated by GDP denominator collapse",
            affected_seed_share = d5,
            score = d5,
            code_locus = "src/econsim/step_phases.jl:1189; src/econsim/metrics.jl:405",
            trigger_proxy = "early120_dominant_debt_driver == gdp_denominator",
        ),
    ]

    sort!(rows, by = r -> (-r.score, r.rank))
    out = NamedTuple[]
    for (i, r) in enumerate(rows)
        push!(out, (
            rank = i,
            driver = r.driver,
            affected_seed_share = r.affected_seed_share,
            score = r.score,
            code_locus = r.code_locus,
            trigger_proxy = r.trigger_proxy,
        ))
    end
    return out
end

function _seed_window(rows, seed::Int, start_month::Int, end_month::Int)
    return [r for r in rows if r.seed == seed && start_month <= r.month <= end_month]
end

function _mean_or_nan(xs)
    isempty(xs) && return NaN
    return mean(xs)
end

function _classify_monthly_state(u3::Float64, lfpr::Float64, debt_to_gdp::Float64)
    if u3 <= REGIME_TIGHT_U3_MAX && lfpr >= REGIME_TIGHT_LFPR_MIN
        return :tight_labor
    elseif u3 >= REGIME_SLACK_U3_MIN || lfpr <= REGIME_SLACK_LFPR_MAX || debt_to_gdp >= REGIME_SLACK_DEBT_GDP_MIN
        return :slack_labor
    end
    return :mixed_transition
end

function _classify_regime_from_averages(u3::Float64, lfpr::Float64, debt_to_gdp::Float64)
    cls = _classify_monthly_state(u3, lfpr, debt_to_gdp)
    return cls == :tight_labor ? "tight_labor" : (cls == :slack_labor ? "slack_labor" : "mixed_transition")
end

function _classify_seed_regime(rows, seed::Int)
    srows = [r for r in rows if r.seed == seed]
    n = length(srows)

    tight = 0
    slack = 0
    mixed = 0
    for r in srows
        cls = _classify_monthly_state(r.unemployment_u3, r.labor_force_participation, r.debt_to_gdp)
        if cls == :tight_labor
            tight += 1
        elseif cls == :slack_labor
            slack += 1
        else
            mixed += 1
        end
    end

    tight_share = n > 0 ? tight / n : 0.0
    slack_share = n > 0 ? slack / n : 0.0
    mixed_share = n > 0 ? mixed / n : 0.0

    dominant = if tight_share >= 0.60
        "tight_labor"
    elseif slack_share >= 0.60
        "slack_labor"
    else
        "mixed_transition"
    end

    early = _seed_window(rows, seed, 1, min(EARLY_CLASS_WINDOW_MONTHS, N_STEPS))
    late = _seed_window(rows, seed, max(1, N_STEPS - 59), N_STEPS)
    early_u3 = _mean_or_nan([r.unemployment_u3 for r in early])
    early_lfpr = _mean_or_nan([r.labor_force_participation for r in early])
    early_debt = _mean_or_nan([r.debt_to_gdp for r in early])
    early_regime = _classify_regime_from_averages(early_u3, early_lfpr, early_debt)

    return (
        seed = seed,
        regime = early_regime,
        dominant_regime = dominant,
        tight_share = tight_share,
        slack_share = slack_share,
        mixed_share = mixed_share,
        early_u3 = early_u3,
        early_lfpr = early_lfpr,
        early_debt_to_gdp = early_debt,
        y35_40_u3 = _mean_or_nan([r.unemployment_u3 for r in late]),
        y35_40_lfpr = _mean_or_nan([r.labor_force_participation for r in late]),
        y35_40_debt_to_gdp = _mean_or_nan([r.debt_to_gdp for r in late]),
        y35_40_annual_nominal_gdp = _mean_or_nan([r.annual_nominal_gdp for r in late]),
    )
end

function _summarize_transition_pressure(rows, seed::Int)
    srows = [r for r in rows if r.seed == seed]
    max_horizon = min(length(srows), 120)
    early = srows[1:max_horizon]
    late_start = max(1, length(srows) - max_horizon + 1)
    late = srows[late_start:end]

    function sums(window_rows)
        return (
            emp_to_unemp = sum(r.labor_emp_to_unemp for r in window_rows),
            unemp_to_emp = sum(r.labor_unemp_to_emp for r in window_rows),
            net_unemp_flow = sum((r.labor_emp_to_unemp + r.labor_discouraged_to_unemp + r.labor_caregiver_to_unemp) -
                                 (r.labor_unemp_to_emp + r.labor_unemp_to_discouraged + r.labor_unemp_to_caregiver) for r in window_rows),
            firm_entries = sum(r.firm_entries for r in window_rows),
            firm_exits = sum(r.firm_exits for r in window_rows),
            firm_net = sum(r.firm_net_change for r in window_rows),
        )
    end

    early_sum = sums(early)
    late_sum = sums(late)
    return (
        seed = seed,
        early_emp_to_unemp = early_sum.emp_to_unemp,
        early_unemp_to_emp = early_sum.unemp_to_emp,
        early_net_unemp_flow = early_sum.net_unemp_flow,
        early_firm_entries = early_sum.firm_entries,
        early_firm_exits = early_sum.firm_exits,
        early_firm_net = early_sum.firm_net,
        late_emp_to_unemp = late_sum.emp_to_unemp,
        late_unemp_to_emp = late_sum.unemp_to_emp,
        late_net_unemp_flow = late_sum.net_unemp_flow,
        late_firm_entries = late_sum.firm_entries,
        late_firm_exits = late_sum.firm_exits,
        late_firm_net = late_sum.firm_net,
    )
end

function _build_regime_map_markdown(path::String, monthly_rows, snapshot_rows, divergence_rows, seeds, csv_monthly::String, csv_snapshots::String, csv_divergence::String)
    divergence_u3 = _first_sustained_month(monthly_rows, mrows -> _range([r.unemployment_u3 for r in mrows]) >= U3_RANGE_THRESHOLD_PP)
    divergence_lfpr = _first_sustained_month(monthly_rows, mrows -> _range([r.labor_force_participation for r in mrows]) >= LFPR_RANGE_THRESHOLD_PP)
    divergence_firms = _first_sustained_month(monthly_rows, mrows -> _range([Float64(r.active_firm_count) for r in mrows]) >= FIRM_RANGE_THRESHOLD)
    divergence_gdp = _first_sustained_month(monthly_rows, mrows -> (minimum([r.annual_nominal_gdp for r in mrows]) > 0) &&
                                                                     (maximum([r.annual_nominal_gdp for r in mrows]) / minimum([r.annual_nominal_gdp for r in mrows]) >= GDP_RATIO_THRESHOLD))
    divergence_debt = _first_sustained_month(monthly_rows, mrows -> _range([r.debt_to_gdp for r in mrows]) >= DEBT_GDP_RANGE_THRESHOLD)

    regimes = [_classify_seed_regime(monthly_rows, seed) for seed in seeds]
    pressures = [_summarize_transition_pressure(monthly_rows, seed) for seed in seeds]

    lines = String[]
    push!(lines, "# Phase 9 Step 1: Seed Regime Map and Bifurcation Diagnostics")
    push!(lines, "")
    push!(lines, "Generated: $(Dates.format(now(UTC), "yyyy-mm-ddTHH:MM:SSZ"))")
    push!(lines, "")
    push!(lines, "## Scope")
    push!(lines, "- Tier: calibration (`20000` households, `920` firms)")
    push!(lines, "- Horizon: `$(N_STEPS)` months after warmup (`$(WARMUP_MONTHS)` months)")
    push!(lines, "- Seeds: `$(join(seeds, ","))`")
    push!(lines, "- Snapshot interval: `$(SNAPSHOT_INTERVAL)` months")
    push!(lines, "- Monthly profile CSV: `$(relpath(csv_monthly, ROOT_DIR))`")
    push!(lines, "- Snapshot CSV: `$(relpath(csv_snapshots, ROOT_DIR))`")
    push!(lines, "- Divergence CSV: `$(relpath(csv_divergence, ROOT_DIR))`")
    push!(lines, "")
    push!(lines, "## Bifurcation Timing (First Sustained 12-Month Crossing)")
    push!(lines, "| indicator | threshold | first_month | sim_year | timing_bucket |")
    push!(lines, "|---|---:|---:|---:|---|")
    timing_rows = [
        ("U3 range (pp)", U3_RANGE_THRESHOLD_PP, divergence_u3),
        ("LFPR range (pp)", LFPR_RANGE_THRESHOLD_PP, divergence_lfpr),
        ("Active firm count range", Float64(FIRM_RANGE_THRESHOLD), divergence_firms),
        ("Nominal GDP max/min ratio", GDP_RATIO_THRESHOLD, divergence_gdp),
        ("Debt/GDP range", DEBT_GDP_RANGE_THRESHOLD, divergence_debt),
    ]
    for (label, threshold, month) in timing_rows
        year = month > 0 ? (1986 + ((month - 1) ÷ 12)) : 0
        th = threshold isa Float64 ? @sprintf("%.2f", threshold) : string(threshold)
        push!(lines, "| $(label) | $(th) | $(month) | $(year) | $(_timing_bucket(month)) |")
    end
    push!(lines, "")

    push!(lines, "## Seed Regime Classification")
    push!(lines, "Classification rules:")
    push!(lines, "- `tight_labor`: `u3 <= $(REGIME_TIGHT_U3_MAX)%` and `lfpr >= $(REGIME_TIGHT_LFPR_MIN)%`")
    push!(lines, "- `slack_labor`: `u3 >= $(REGIME_SLACK_U3_MIN)%` or `lfpr <= $(REGIME_SLACK_LFPR_MAX)%` or `debt/gdp >= $(REGIME_SLACK_DEBT_GDP_MIN)`")
    push!(lines, "- Reported `regime` = early-window class over months `1..$(min(EARLY_CLASS_WINDOW_MONTHS, N_STEPS))` (bifurcation phase).")
    push!(lines, "- `dominant_regime` = occupancy-share class over full `$(N_STEPS)` post-warmup months (`>=60%` threshold).")
    push!(lines, "")
    push!(lines, "| seed | regime | dominant_regime | early_u3 | early_lfpr | early_debt_to_gdp | tight_share | slack_share | mixed_share |")
    push!(lines, "|---:|---|---|---:|---:|---:|---:|---:|---:|")
    for r in regimes
        push!(lines, "| $(r.seed) | $(r.regime) | $(r.dominant_regime) | $(@sprintf("%.3f", r.early_u3)) | $(@sprintf("%.3f", r.early_lfpr)) | $(@sprintf("%.3f", r.early_debt_to_gdp)) | $(@sprintf("%.3f", r.tight_share)) | $(@sprintf("%.3f", r.slack_share)) | $(@sprintf("%.3f", r.mixed_share)) |")
    end
    push!(lines, "")

    push!(lines, "## Labor and Firm Transition Signals (first 10y vs last 10y)")
    push!(lines, "| seed | early_net_unemp_flow | late_net_unemp_flow | early_firm_net | late_firm_net |")
    push!(lines, "|---:|---:|---:|---:|---:|")
    for p in pressures
        push!(lines, "| $(p.seed) | $(p.early_net_unemp_flow) | $(p.late_net_unemp_flow) | $(p.early_firm_net) | $(p.late_firm_net) |")
    end
    push!(lines, "")
    push!(lines, "Interpretation note:")
    push!(lines, "- Positive `net_unemp_flow` means transitions are adding to unemployment states faster than they are draining.")
    push!(lines, "- Positive `firm_net` means active establishments are expanding on net (`entries - exits`).")
    push!(lines, "")

    push!(lines, "## Mechanism Search Focus")
    push!(lines, "- Primary labor code path: `src/econsim/markets/labor_market.jl`, `src/econsim/markets/job_search.jl`, and labor-status handling in `src/econsim/step_phases.jl`.")
    push!(lines, "- Primary firm churn code path: `src/econsim/dynamics/firm_dynamics.jl` and related churn metrics in `src/econsim/metrics.jl`.")
    push!(lines, "- Next Step 2 objective: localize discontinuities around the first sustained divergence windows above.")

    open(path, "w") do io
        for line in lines
            println(io, line)
        end
    end

    return nothing
end

function _build_tipping_markdown(path::String, seeds, csv_tipping::String, csv_summary::String, summary_rows, ranked_rows)
    lines = String[]
    push!(lines, "# Phase 9 Step 2: Tipping-Point Mechanism Trace")
    push!(lines, "")
    push!(lines, "Generated: $(Dates.format(now(UTC), "yyyy-mm-ddTHH:MM:SSZ"))")
    push!(lines, "")
    push!(lines, "## Scope")
    push!(lines, "- Seeds: `$(join(seeds, ","))`")
    push!(lines, "- Tipping trace CSV: `$(relpath(csv_tipping, ROOT_DIR))`")
    push!(lines, "- Tipping summary CSV: `$(relpath(csv_summary, ROOT_DIR))`")
    push!(lines, "- Short window: months `1..$(min(TIPPING_WINDOW_SHORT, N_STEPS))`")
    push!(lines, "- Long window: months `1..$(min(TIPPING_WINDOW_LONG, N_STEPS))`")
    push!(lines, "")

    push!(lines, "## Ranked Bifurcation Drivers")
    push!(lines, "| rank | driver | affected_seed_share | code_locus | trigger_proxy |")
    push!(lines, "|---:|---|---:|---|---|")
    for r in ranked_rows
        push!(lines, "| $(r.rank) | $(r.driver) | $(@sprintf("%.3f", r.affected_seed_share)) | $(r.code_locus) | `$(r.trigger_proxy)` |")
    end
    push!(lines, "")

    push!(lines, "## Seed-Level Tipping Summary")
    push!(lines, "| seed | regime | high_u3_share_1_24 | low_lfpr_share_1_24 | entry_block_share_1_24 | entry_exit_inversion_share_1_24 | debt_driver_1_120 | debt_rise_pp_1_120 | debt_side_pp | gdp_side_pp |")
    push!(lines, "|---:|---|---:|---:|---:|---:|---|---:|---:|---:|")
    for r in summary_rows
        push!(lines, "| $(r.seed) | $(r.regime) | $(@sprintf("%.3f", r.early24_high_u3_share)) | $(@sprintf("%.3f", r.early24_low_lfpr_share)) | $(@sprintf("%.3f", r.early24_entry_gate_block_share)) | $(@sprintf("%.3f", r.early24_entry_exit_inversion_share)) | $(r.early120_dominant_debt_driver) | $(@sprintf("%.3f", r.early120_debt_ratio_rise_pp)) | $(@sprintf("%.3f", r.early120_debt_ratio_debt_side_pp)) | $(@sprintf("%.3f", r.early120_debt_ratio_gdp_side_pp)) |")
    end
    push!(lines, "")
    push!(lines, "Interpretation note:")
    push!(lines, "- `debt_side_pp` and `gdp_side_pp` are decomposition components of positive debt-ratio drift over months `1..120`; larger `gdp_side_pp` implies denominator-driven deterioration.")

    open(path, "w") do io
        for line in lines
            println(io, line)
        end
    end

    return nothing
end

function _pct_change(curr::Float64, prev::Float64)
    if prev <= 0
        return 0.0
    end
    return (curr - prev) / prev * 100.0
end

function _build_deflation_rows(monthly_rows)
    seeds = sort(unique(r.seed for r in monthly_rows))
    out = NamedTuple[]
    for seed in seeds
        srows = sort([r for r in monthly_rows if r.seed == seed], by = r -> r.month)
        isempty(srows) && continue
        prev = srows[1]
        for row in srows
            price_inflation = row.monthly_inflation
            wage_growth = _pct_change(row.avg_wage, prev.avg_wage)
            demand_growth = _pct_change(row.total_consumption, prev.total_consumption)
            production_growth = _pct_change(row.total_production, prev.total_production)
            markup_delta = row.avg_markup - prev.avg_markup
            inventory_growth = _pct_change(row.total_inventory, prev.total_inventory)
            supply_demand_gap_ratio = row.total_production > 0 ?
                                      (row.total_production - row.total_consumption) / row.total_production : 0.0

            is_deflation = price_inflation < 0.0
            demand_weak = demand_growth < -0.25
            wage_slack = wage_growth < 0.0
            markup_compression = markup_delta < 0.0
            inventory_overhang = row.inventory_months > 3.0 || (inventory_growth > 1.0 && supply_demand_gap_ratio > 0.0)

            push!(out, (
                seed = row.seed,
                month = row.month,
                sim_year = row.sim_year,
                regime = _classify_monthly_state(row.unemployment_u3, row.labor_force_participation, row.debt_to_gdp),
                unemployment_u3 = row.unemployment_u3,
                labor_force_participation = row.labor_force_participation,
                debt_to_gdp = row.debt_to_gdp,
                monthly_inflation = price_inflation,
                wage_growth_mom = wage_growth,
                demand_growth_mom = demand_growth,
                production_growth_mom = production_growth,
                markup_delta = markup_delta,
                inventory_growth_mom = inventory_growth,
                inventory_months = row.inventory_months,
                supply_demand_gap_ratio = supply_demand_gap_ratio,
                is_deflation = is_deflation,
                demand_weak_signal = demand_weak,
                wage_slack_signal = wage_slack,
                markup_compression_signal = markup_compression,
                inventory_overhang_signal = inventory_overhang,
            ))

            prev = row
        end
    end
    return out
end

function _build_deflation_summary_rows(deflation_rows)
    seeds = sort(unique(r.seed for r in deflation_rows))
    out = NamedTuple[]
    for seed in seeds
        srows = sort([r for r in deflation_rows if r.seed == seed], by = r -> r.month)
        early120 = [r for r in srows if 1 <= r.month <= min(120, N_STEPS)]
        late = srows[max(1, end - 59):end]

        push!(out, (
            seed = seed,
            early120_deflation_share = _share(early120, r -> r.is_deflation),
            full_deflation_share = _share(srows, r -> r.is_deflation),
            early120_demand_weak_share = _share(early120, r -> r.demand_weak_signal),
            early120_wage_slack_share = _share(early120, r -> r.wage_slack_signal),
            early120_markup_compression_share = _share(early120, r -> r.markup_compression_signal),
            early120_inventory_overhang_share = _share(early120, r -> r.inventory_overhang_signal),
            early120_avg_monthly_inflation = _mean_or_nan([r.monthly_inflation for r in early120]),
            y35_40_avg_monthly_inflation = _mean_or_nan([r.monthly_inflation for r in late]),
            y35_40_avg_demand_growth = _mean_or_nan([r.demand_growth_mom for r in late]),
            y35_40_avg_wage_growth = _mean_or_nan([r.wage_growth_mom for r in late]),
        ))
    end
    return out
end

function _ranked_deflation_driver_rows(deflation_summary_rows)
    rows = [
        (
            driver = "Weak nominal demand growth",
            affected_seed_share = _share(deflation_summary_rows, r -> r.early120_demand_weak_share > 0.40),
            code_locus = "src/econsim/markets/goods_market.jl; src/econsim/step_phases.jl",
            trigger_proxy = "early120_demand_weak_share > 0.40",
        ),
        (
            driver = "Wage drift below price stabilization floor",
            affected_seed_share = _share(deflation_summary_rows, r -> r.early120_wage_slack_share > 0.40),
            code_locus = "src/econsim/dynamics/wage_dynamics.jl",
            trigger_proxy = "early120_wage_slack_share > 0.40",
        ),
        (
            driver = "Markup compression under persistent slack",
            affected_seed_share = _share(deflation_summary_rows, r -> r.early120_markup_compression_share > 0.40),
            code_locus = "src/econsim/markets/goods_market.jl",
            trigger_proxy = "early120_markup_compression_share > 0.40",
        ),
        (
            driver = "Inventory overhang and supply-demand gap",
            affected_seed_share = _share(deflation_summary_rows, r -> r.early120_inventory_overhang_share > 0.40),
            code_locus = "src/econsim/dynamics/inventory_dynamics.jl; src/econsim/markets/goods_market.jl",
            trigger_proxy = "early120_inventory_overhang_share > 0.40",
        ),
    ]
    sort!(rows, by = r -> -r.affected_seed_share)
    out = NamedTuple[]
    for (i, r) in enumerate(rows)
        push!(out, (
            rank = i,
            driver = r.driver,
            affected_seed_share = r.affected_seed_share,
            code_locus = r.code_locus,
            trigger_proxy = r.trigger_proxy,
        ))
    end
    return out
end

function _build_deflation_markdown(path::String, seeds, csv_deflation::String, csv_summary::String, summary_rows, ranked_rows)
    lines = String[]
    push!(lines, "# Phase 9 Step 3: Universal Deflation Bias Diagnostics")
    push!(lines, "")
    push!(lines, "Generated: $(Dates.format(now(UTC), "yyyy-mm-ddTHH:MM:SSZ"))")
    push!(lines, "")
    push!(lines, "## Scope")
    push!(lines, "- Seeds: `$(join(seeds, ","))`")
    push!(lines, "- Deflation trace CSV: `$(relpath(csv_deflation, ROOT_DIR))`")
    push!(lines, "- Deflation summary CSV: `$(relpath(csv_summary, ROOT_DIR))`")
    push!(lines, "- Early diagnostic window: months `1..$(min(120, N_STEPS))`")
    push!(lines, "")

    push!(lines, "## Ranked Deflation Pressure Drivers")
    push!(lines, "| rank | driver | affected_seed_share | code_locus | trigger_proxy |")
    push!(lines, "|---:|---|---:|---|---|")
    for r in ranked_rows
        push!(lines, "| $(r.rank) | $(r.driver) | $(@sprintf("%.3f", r.affected_seed_share)) | $(r.code_locus) | `$(r.trigger_proxy)` |")
    end
    push!(lines, "")

    push!(lines, "## Seed-Level Deflation Summary")
    push!(lines, "| seed | deflation_share_1_120 | deflation_share_full | demand_weak_share_1_120 | wage_slack_share_1_120 | markup_compression_share_1_120 | inventory_overhang_share_1_120 | avg_monthly_inflation_1_120 | avg_monthly_inflation_y35_40 |")
    push!(lines, "|---:|---:|---:|---:|---:|---:|---:|---:|---:|")
    for r in summary_rows
        push!(lines, "| $(r.seed) | $(@sprintf("%.3f", r.early120_deflation_share)) | $(@sprintf("%.3f", r.full_deflation_share)) | $(@sprintf("%.3f", r.early120_demand_weak_share)) | $(@sprintf("%.3f", r.early120_wage_slack_share)) | $(@sprintf("%.3f", r.early120_markup_compression_share)) | $(@sprintf("%.3f", r.early120_inventory_overhang_share)) | $(@sprintf("%.3f", r.early120_avg_monthly_inflation)) | $(@sprintf("%.3f", r.y35_40_avg_monthly_inflation)) |")
    end
    push!(lines, "")
    push!(lines, "## Step 3 Hypothesis Toggles (Design Only)")
    push!(lines, "- `goods_market`: damp weak-demand markdown feedback and add markup reversion floor under multi-month inventory overhang.")
    push!(lines, "- `wage_dynamics`: add recession-state wage floor guard that prevents wage declines when inflation is already negative and margins are above survivability threshold.")
    push!(lines, "- `inventory_dynamics`: tighten positive-inventory target adjustments when demand growth is negative for multiple months.")
    push!(lines, "- These are mechanism-level hypotheses only; no structural change is retained in this diagnostic step.")

    open(path, "w") do io
        for line in lines
            println(io, line)
        end
    end

    return nothing
end

function _build_homeownership_rows(monthly_rows, runtime)
    seeds = sort(unique(r.seed for r in monthly_rows))
    housing_params = runtime.step_kwargs.housing_market_params
    target_homeownership_pp = housing_params.homeownership_rate * 100.0
    price_to_income_stretch_threshold = max(4.0, housing_params.base_price_to_income * 1.25)
    n_households = max(runtime.params.n_households, 1)

    out = NamedTuple[]
    for seed in seeds
        srows = sort([r for r in monthly_rows if r.seed == seed], by = r -> r.month)
        isempty(srows) && continue
        prev = srows[1]

        for row in srows
            ownership_gap_pp = row.homeownership_rate - target_homeownership_pp
            owner_stock_delta_pp = row.homeownership_rate - prev.homeownership_rate
            homeowner_count = max((row.homeownership_rate / 100.0) * n_households, 1.0)
            foreclosures_per_1k_homeowners = row.foreclosures_this_month / homeowner_count * 1000.0
            mortgage_debt_to_gdp = row.annual_nominal_gdp > 0 ? row.total_mortgage_debt / row.annual_nominal_gdp : 0.0

            overshoot_signal = ownership_gap_pp > 5.0
            owner_growth_signal = owner_stock_delta_pp > 0.02
            overshoot_growth_signal = overshoot_signal && owner_growth_signal
            price_to_income_stretch_signal = row.home_price_to_income > price_to_income_stretch_threshold
            high_ltv_signal = row.avg_ltv > 0.72
            low_foreclosure_signal = foreclosures_per_1k_homeowners < 1.0

            push!(out, (
                seed = row.seed,
                month = row.month,
                sim_year = row.sim_year,
                regime = _classify_monthly_state(row.unemployment_u3, row.labor_force_participation, row.debt_to_gdp),
                homeownership_rate = row.homeownership_rate,
                target_homeownership_rate = target_homeownership_pp,
                homeownership_gap_pp = ownership_gap_pp,
                owner_stock_delta_pp = owner_stock_delta_pp,
                owner_growth_signal = owner_growth_signal,
                overshoot_signal = overshoot_signal,
                overshoot_growth_signal = overshoot_growth_signal,
                home_price_to_income = row.home_price_to_income,
                price_to_income_stretch_signal = price_to_income_stretch_signal,
                home_price_index = row.home_price_index,
                avg_ltv = row.avg_ltv,
                high_ltv_signal = high_ltv_signal,
                total_mortgage_debt = row.total_mortgage_debt,
                mortgage_debt_to_gdp = mortgage_debt_to_gdp,
                foreclosures_this_month = row.foreclosures_this_month,
                foreclosures_per_1k_homeowners = foreclosures_per_1k_homeowners,
                low_foreclosure_signal = low_foreclosure_signal,
                mortgage_rate = row.mortgage_rate,
            ))

            prev = row
        end
    end

    return out
end

function _build_homeownership_summary_rows(homeownership_rows)
    seeds = sort(unique(r.seed for r in homeownership_rows))
    out = NamedTuple[]
    for seed in seeds
        srows = sort([r for r in homeownership_rows if r.seed == seed], by = r -> r.month)
        early120 = [r for r in srows if 1 <= r.month <= min(120, N_STEPS)]
        late = srows[max(1, end - 59):end]

        push!(out, (
            seed = seed,
            early120_avg_homeownership = _mean_or_nan([r.homeownership_rate for r in early120]),
            y35_40_avg_homeownership = _mean_or_nan([r.homeownership_rate for r in late]),
            early120_avg_ownership_gap_pp = _mean_or_nan([r.homeownership_gap_pp for r in early120]),
            y35_40_avg_ownership_gap_pp = _mean_or_nan([r.homeownership_gap_pp for r in late]),
            early120_overshoot_share = _share(early120, r -> r.overshoot_signal),
            full_overshoot_share = _share(srows, r -> r.overshoot_signal),
            early120_owner_growth_share = _share(early120, r -> r.owner_growth_signal),
            early120_overshoot_growth_share = _share(early120, r -> r.overshoot_growth_signal),
            early120_price_income_stretch_share = _share(early120, r -> r.price_to_income_stretch_signal),
            early120_high_ltv_share = _share(early120, r -> r.high_ltv_signal),
            early120_low_foreclosure_share = _share(early120, r -> r.low_foreclosure_signal),
            early120_avg_price_to_income = _mean_or_nan([r.home_price_to_income for r in early120]),
            y35_40_avg_price_to_income = _mean_or_nan([r.home_price_to_income for r in late]),
            early120_avg_foreclosures_per_1k = _mean_or_nan([r.foreclosures_per_1k_homeowners for r in early120]),
            y35_40_avg_foreclosures_per_1k = _mean_or_nan([r.foreclosures_per_1k_homeowners for r in late]),
            y35_40_avg_mortgage_debt_to_gdp = _mean_or_nan([r.mortgage_debt_to_gdp for r in late]),
        ))
    end
    return out
end

function _ranked_homeownership_driver_rows(homeownership_summary_rows)
    rows = [
        (
            driver = "Target-feedback overshoot persistence",
            affected_seed_share = _share(homeownership_summary_rows, r -> r.early120_overshoot_share > 0.40),
            code_locus = "src/econsim/types/housing_market.jl:592",
            trigger_proxy = "early120_overshoot_share > 0.40",
        ),
        (
            driver = "Net owner additions while already overshot",
            affected_seed_share = _share(homeownership_summary_rows, r -> r.early120_overshoot_growth_share > 0.20),
            code_locus = "src/econsim/types/housing_market.jl:614; src/econsim/types/housing_market.jl:634",
            trigger_proxy = "early120_overshoot_growth_share > 0.20",
        ),
        (
            driver = "Price-to-income stretch during overshoot",
            affected_seed_share = _share(homeownership_summary_rows, r -> r.early120_price_income_stretch_share > 0.40),
            code_locus = "src/econsim/types/housing_market.jl:636; src/econsim/types/housing_market.jl:667",
            trigger_proxy = "early120_price_income_stretch_share > 0.40",
        ),
        (
            driver = "High homeowner leverage (LTV channel)",
            affected_seed_share = _share(homeownership_summary_rows, r -> r.early120_high_ltv_share > 0.40),
            code_locus = "src/econsim/types/housing_market.jl:700; src/econsim/step_phases.jl:1906",
            trigger_proxy = "early120_high_ltv_share > 0.40",
        ),
        (
            driver = "Foreclosure correction too weak during overshoot",
            affected_seed_share = _share(homeownership_summary_rows, r -> r.early120_low_foreclosure_share > 0.60 && r.early120_overshoot_share > 0.40),
            code_locus = "src/econsim/types/housing_market.jl:514; src/econsim/step_phases.jl:1791",
            trigger_proxy = "early120_low_foreclosure_share > 0.60 AND early120_overshoot_share > 0.40",
        ),
    ]
    sort!(rows, by = r -> -r.affected_seed_share)
    out = NamedTuple[]
    for (i, r) in enumerate(rows)
        push!(out, (
            rank = i,
            driver = r.driver,
            affected_seed_share = r.affected_seed_share,
            code_locus = r.code_locus,
            trigger_proxy = r.trigger_proxy,
        ))
    end
    return out
end

function _build_homeownership_markdown(path::String, seeds, csv_homeownership::String, csv_summary::String, summary_rows, ranked_rows)
    lines = String[]
    push!(lines, "# Phase 9 Step 4: Homeownership Overshoot Diagnostics")
    push!(lines, "")
    push!(lines, "Generated: $(Dates.format(now(UTC), "yyyy-mm-ddTHH:MM:SSZ"))")
    push!(lines, "")
    push!(lines, "## Scope")
    push!(lines, "- Seeds: `$(join(seeds, ","))`")
    push!(lines, "- Homeownership trace CSV: `$(relpath(csv_homeownership, ROOT_DIR))`")
    push!(lines, "- Homeownership summary CSV: `$(relpath(csv_summary, ROOT_DIR))`")
    push!(lines, "- Early diagnostic window: months `1..$(min(120, N_STEPS))`")
    push!(lines, "- Overshoot flag: `homeownership_gap_pp > 5.0`")
    push!(lines, "")

    push!(lines, "## Ranked Overshoot Drivers")
    push!(lines, "| rank | driver | affected_seed_share | code_locus | trigger_proxy |")
    push!(lines, "|---:|---|---:|---|---|")
    for r in ranked_rows
        push!(lines, "| $(r.rank) | $(r.driver) | $(@sprintf("%.3f", r.affected_seed_share)) | $(r.code_locus) | `$(r.trigger_proxy)` |")
    end
    push!(lines, "")

    push!(lines, "## Seed-Level Homeownership Summary")
    push!(lines, "| seed | avg_homeownership_1_120 | avg_homeownership_y35_40 | avg_gap_pp_1_120 | avg_gap_pp_y35_40 | overshoot_share_1_120 | overshoot_share_full | overshoot_growth_share_1_120 | price_income_stretch_share_1_120 | high_ltv_share_1_120 | low_foreclosure_share_1_120 |")
    push!(lines, "|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|")
    for r in summary_rows
        push!(lines, "| $(r.seed) | $(@sprintf("%.3f", r.early120_avg_homeownership)) | $(@sprintf("%.3f", r.y35_40_avg_homeownership)) | $(@sprintf("%.3f", r.early120_avg_ownership_gap_pp)) | $(@sprintf("%.3f", r.y35_40_avg_ownership_gap_pp)) | $(@sprintf("%.3f", r.early120_overshoot_share)) | $(@sprintf("%.3f", r.full_overshoot_share)) | $(@sprintf("%.3f", r.early120_overshoot_growth_share)) | $(@sprintf("%.3f", r.early120_price_income_stretch_share)) | $(@sprintf("%.3f", r.early120_high_ltv_share)) | $(@sprintf("%.3f", r.early120_low_foreclosure_share)) |")
    end
    push!(lines, "")
    push!(lines, "## Step 4 Hypothesis Toggles (Design Only)")
    push!(lines, "- `housing_market`: reduce ownership-gap feedback gain above target (asymmetric taper) to prevent persistent overshoot while preserving recovery below target.")
    push!(lines, "- `housing_market`: tighten purchase-flow ceiling under overshoot when affordability stretch (`price_to_income`) is elevated.")
    push!(lines, "- `housing_market`: add overshoot-state frictions on renter-to-owner transitions (eligibility or pacing), rather than direct target forcing.")
    push!(lines, "- These are mechanism-level hypotheses only; no structural change is retained in this diagnostic step.")

    open(path, "w") do io
        for line in lines
            println(io, line)
        end
    end

    return nothing
end

function _build_early_coupling_rows(tipping_rows, monthly_rows)
    regime_by_seed = _seed_regime_lookup(monthly_rows)
    out = NamedTuple[]
    for row in tipping_rows
        if row.month > min(EARLY_COUPLING_WINDOW, N_STEPS)
            continue
        end
        positive_unemp_flow = row.net_unemp_flow > 0
        debt_rising = row.debt_ratio_delta > 0.0
        hiring_floor_binding = row.hiring_cap_rate <= 0.022
        slack_state = row.unemployment_u3 >= REGIME_SLACK_U3_MIN || row.labor_force_participation <= REGIME_SLACK_LFPR_MAX
        coupling_score = (positive_unemp_flow ? 1 : 0) +
                         (row.entry_exit_inversion ? 1 : 0) +
                         (debt_rising ? 1 : 0)
        coupled_stress_signal = coupling_score >= 2 && (slack_state || hiring_floor_binding)

        push!(out, (
            seed = row.seed,
            regime = get(regime_by_seed, row.seed, "unknown"),
            month = row.month,
            sim_year = row.sim_year,
            unemployment_u3 = row.unemployment_u3,
            labor_force_participation = row.labor_force_participation,
            debt_to_gdp = row.debt_to_gdp,
            active_firm_count = row.active_firm_count,
            firm_entry_exit_ratio = row.entry_exit_ratio,
            net_unemp_flow = row.net_unemp_flow,
            debt_ratio_delta = row.debt_ratio_delta,
            positive_unemp_flow = positive_unemp_flow,
            entry_exit_inversion = row.entry_exit_inversion,
            debt_rising = debt_rising,
            hiring_floor_binding = hiring_floor_binding,
            slack_state = slack_state,
            coupling_score = coupling_score,
            coupled_stress_signal = coupled_stress_signal,
        ))
    end
    return out
end

function _build_early_coupling_summary_rows(early_coupling_rows)
    seeds = sort(unique(r.seed for r in early_coupling_rows))
    out = NamedTuple[]
    for seed in seeds
        srows = sort([r for r in early_coupling_rows if r.seed == seed], by = r -> r.month)
        isempty(srows) && continue
        first_coupled_month = 0
        for r in srows
            if r.coupled_stress_signal
                first_coupled_month = r.month
                break
            end
        end
        push!(out, (
            seed = seed,
            regime = srows[1].regime,
            first_coupled_stress_month = first_coupled_month,
            coupled_stress_share_1_24 = _share(srows, r -> r.coupled_stress_signal),
            avg_coupling_score_1_24 = _mean_or_nan([Float64(r.coupling_score) for r in srows]),
            peak_coupling_score_1_24 = maximum(r.coupling_score for r in srows),
            inversion_share_1_24 = _share(srows, r -> r.entry_exit_inversion),
            positive_unemp_flow_share_1_24 = _share(srows, r -> r.positive_unemp_flow),
            debt_rising_share_1_24 = _share(srows, r -> r.debt_rising),
            avg_u3_1_24 = _mean_or_nan([r.unemployment_u3 for r in srows]),
            avg_lfpr_1_24 = _mean_or_nan([r.labor_force_participation for r in srows]),
            avg_debt_to_gdp_1_24 = _mean_or_nan([r.debt_to_gdp for r in srows]),
        ))
    end
    return out
end

function _build_early_coupling_markdown(path::String, seeds, csv_trace::String, csv_summary::String, summary_rows)
    lines = String[]
    push!(lines, "# Phase 9 Step 5 Follow-up: Early Labor/Firm Coupling Trace")
    push!(lines, "")
    push!(lines, "Generated: $(Dates.format(now(UTC), "yyyy-mm-ddTHH:MM:SSZ"))")
    push!(lines, "")
    push!(lines, "## Scope")
    push!(lines, "- Seeds: `$(join(seeds, ","))`")
    push!(lines, "- Early coupling window: months `1..$(min(EARLY_COUPLING_WINDOW, N_STEPS))`")
    push!(lines, "- Trace CSV: `$(relpath(csv_trace, ROOT_DIR))`")
    push!(lines, "- Summary CSV: `$(relpath(csv_summary, ROOT_DIR))`")
    push!(lines, "")
    push!(lines, "## Coupled Stress Definition")
    push!(lines, "- `coupling_score = positive_unemp_flow + entry_exit_inversion + debt_rising` (range `0..3`).")
    push!(lines, "- `coupled_stress_signal = (coupling_score >= 2) AND (slack_state OR hiring_floor_binding)`.")
    push!(lines, "")

    push!(lines, "## Seed-Level Early Coupling Summary")
    push!(lines, "| seed | regime | first_coupled_month | coupled_stress_share_1_24 | avg_coupling_score_1_24 | peak_coupling_score_1_24 | inversion_share_1_24 | positive_unemp_flow_share_1_24 | debt_rising_share_1_24 | avg_u3_1_24 | avg_lfpr_1_24 | avg_debt_to_gdp_1_24 |")
    push!(lines, "|---:|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|")
    for r in summary_rows
        push!(lines, "| $(r.seed) | $(r.regime) | $(r.first_coupled_stress_month) | $(@sprintf("%.3f", r.coupled_stress_share_1_24)) | $(@sprintf("%.3f", r.avg_coupling_score_1_24)) | $(r.peak_coupling_score_1_24) | $(@sprintf("%.3f", r.inversion_share_1_24)) | $(@sprintf("%.3f", r.positive_unemp_flow_share_1_24)) | $(@sprintf("%.3f", r.debt_rising_share_1_24)) | $(@sprintf("%.3f", r.avg_u3_1_24)) | $(@sprintf("%.3f", r.avg_lfpr_1_24)) | $(@sprintf("%.3f", r.avg_debt_to_gdp_1_24)) |")
    end
    push!(lines, "")
    push!(lines, "Interpretation note:")
    push!(lines, "- Earlier `first_coupled_month` and larger `coupled_stress_share_1_24` indicate tighter labor/fiscal/churn coupling during the bifurcation window.")

    open(path, "w") do io
        for line in lines
            println(io, line)
        end
    end

    return nothing
end

function _anchor_gate_snapshot(path::String)
    if !isfile(path)
        return (
            ok = false,
            seed_count = 0,
            hard_fail_seed_count = 0,
            pass_fraction = Dict{String, Float64}(),
        )
    end

    data, header = readdlm(path, ',', String, '\n'; header = true, quotes = true)
    headers = vec(header)
    idx = Dict(name => i for (i, name) in enumerate(headers))
    seed_idx = get(idx, "seed", 0)
    hard_fail_idx = get(idx, "hard_fail_triggered", 0)
    metric_idx = get(idx, "metric_id", 0)
    pass_idx = get(idx, "pass", 0)

    if seed_idx == 0 || hard_fail_idx == 0 || metric_idx == 0 || pass_idx == 0
        return (
            ok = false,
            seed_count = 0,
            hard_fail_seed_count = 0,
            pass_fraction = Dict{String, Float64}(),
        )
    end

    seed_set = Set{Int}()
    hard_fail_seeds = Set{Int}()
    metric_pass = Dict{String, Int}()
    for i in 1:size(data, 1)
        seed = parse(Int, data[i, seed_idx])
        push!(seed_set, seed)
        hard_fail = lowercase(strip(data[i, hard_fail_idx])) == "true"
        hard_fail && push!(hard_fail_seeds, seed)

        metric_id = strip(data[i, metric_idx])
        passed = lowercase(strip(data[i, pass_idx])) == "true"
        if passed
            metric_pass[metric_id] = get(metric_pass, metric_id, 0) + 1
        end
    end

    nseeds = max(length(seed_set), 1)
    pass_fraction = Dict{String, Float64}()
    for (metric_id, pass_count) in metric_pass
        pass_fraction[metric_id] = pass_count / nseeds
    end

    return (
        ok = true,
        seed_count = length(seed_set),
        hard_fail_seed_count = length(hard_fail_seeds),
        pass_fraction = pass_fraction,
    )
end

function _window_dispersion(monthly_rows, month_start::Int, month_end::Int)
    rows = [r for r in monthly_rows if month_start <= r.month <= month_end]
    isempty(rows) && return (u3_range_pp_mean = NaN, debt_gdp_range_mean = NaN, nominal_gdp_ratio_mean = NaN)

    by_month = Dict{Int, Vector{typeof(rows[1])}}()
    for r in rows
        push!(get!(by_month, r.month, typeof(rows[1])[]), r)
    end

    u3_ranges = Float64[]
    debt_ranges = Float64[]
    gdp_ratios = Float64[]
    for m in sort(collect(keys(by_month)))
        mrows = by_month[m]
        u3 = [x.unemployment_u3 for x in mrows]
        debt = [x.debt_to_gdp for x in mrows]
        ngdp = [x.annual_nominal_gdp for x in mrows]
        push!(u3_ranges, _range(u3))
        push!(debt_ranges, _range(debt))
        if minimum(ngdp) > 0
            push!(gdp_ratios, maximum(ngdp) / minimum(ngdp))
        end
    end

    return (
        u3_range_pp_mean = _mean_or_nan(u3_ranges),
        debt_gdp_range_mean = _mean_or_nan(debt_ranges),
        nominal_gdp_ratio_mean = _mean_or_nan(gdp_ratios),
    )
end

function _metric_fraction(snapshot, metric_id::String)
    return get(snapshot.pass_fraction, metric_id, 0.0)
end

function _build_handoff_markdown(path::String, seeds, runtime, monthly_rows, tipping_summary_rows, deflation_summary_rows, homeownership_summary_rows)
    anchor = _anchor_gate_snapshot(ANCHOR_RESULTS_CSV)
    early_disp = _window_dispersion(monthly_rows, 1, min(24, N_STEPS))
    late_disp = _window_dispersion(monthly_rows, max(1, N_STEPS - 59), N_STEPS)

    u3_pass = _metric_fraction(anchor, "anchor.labor.unemployment_u3")
    lfpr_pass = _metric_fraction(anchor, "anchor.labor.participation")
    debt_pass = _metric_fraction(anchor, "anchor.fiscal.debt_to_gdp")
    inflation_pass = _metric_fraction(anchor, "anchor.prices.inflation_yoy")
    home_pass = _metric_fraction(anchor, "anchor.housing.homeownership_rate")

    universal_deflation = !isempty(deflation_summary_rows) && all(r.full_deflation_share > 0.50 for r in deflation_summary_rows)
    universal_home_overshoot = !isempty(homeownership_summary_rows) && all(r.full_overshoot_share > 0.95 for r in homeownership_summary_rows)
    labor_split_share = _share(tipping_summary_rows, r -> r.early24_high_u3_share > 0.50 || r.early24_low_lfpr_share > 0.50)
    entry_exit_inversion_share = _share(tipping_summary_rows, r -> r.early24_entry_exit_inversion_share > 0.50)

    no_go_reasons = String[]
    if !anchor.ok
        push!(no_go_reasons, "anchor results CSV unavailable for decision")
    else
        if anchor.hard_fail_seed_count > 0
            push!(no_go_reasons, "hard-fail seeds present ($(anchor.hard_fail_seed_count)/$(anchor.seed_count))")
        end
        if u3_pass < 0.80 || lfpr_pass < 0.80 || debt_pass < 0.80
            push!(no_go_reasons, "critical anchor pass fractions below threshold (u3=$(round(u3_pass, digits=3)), lfpr=$(round(lfpr_pass, digits=3)), debt=$(round(debt_pass, digits=3)))")
        end
    end
    universal_deflation && push!(no_go_reasons, "universal deflation persists across all seeds")
    universal_home_overshoot && push!(no_go_reasons, "universal homeownership overshoot persists across all seeds")

    status = isempty(no_go_reasons) ? "GO" : "NO_GO"

    pricing_params = runtime.step_kwargs.pricing_params
    labor_force_params = runtime.step_kwargs.labor_force_params
    housing_params = runtime.step_kwargs.housing_market_params

    lines = String[]
    push!(lines, "# Phase 9 Step 6: Convergence Handoff Baseline")
    push!(lines, "")
    push!(lines, "Generated: $(Dates.format(now(UTC), "yyyy-mm-ddTHH:MM:SSZ"))")
    push!(lines, "")
    push!(lines, "## Decision")
    push!(lines, "- Handoff status: **$(status)**")
    if isempty(no_go_reasons)
        push!(lines, "- Criteria met for re-entering Phase 9.5 calibration.")
    else
        push!(lines, "- Blocking reasons:")
        for reason in no_go_reasons
            push!(lines, "  - $(reason)")
        end
    end
    push!(lines, "")

    push!(lines, "## Convergence Baseline Snapshot")
    push!(lines, "- Seed tier: `$(join(seeds, ","))` at `20000` households / `920` firms.")
    if anchor.ok
        push!(lines, "- Anchor hard-fail seeds: `$(anchor.hard_fail_seed_count)/$(anchor.seed_count)`")
        push!(lines, "- Critical pass fractions: `u3=$(round(u3_pass, digits=3))`, `lfpr=$(round(lfpr_pass, digits=3))`, `debt_to_gdp=$(round(debt_pass, digits=3))`")
        push!(lines, "- Universal-bias pass fractions: `inflation=$(round(inflation_pass, digits=3))`, `homeownership=$(round(home_pass, digits=3))`")
    else
        push!(lines, "- Anchor snapshot: unavailable (`$(relpath(ANCHOR_RESULTS_CSV, ROOT_DIR))` missing or invalid).")
    end
    push!(lines, "- Early-window mean dispersion (months 1..24): `u3_range=$(round(early_disp.u3_range_pp_mean, digits=3))pp`, `debt_to_gdp_range=$(round(early_disp.debt_gdp_range_mean, digits=3))`, `nominal_gdp_ratio=$(round(early_disp.nominal_gdp_ratio_mean, digits=3))x`")
    push!(lines, "- Late-window mean dispersion (months $(max(1, N_STEPS - 59))..$(N_STEPS)): `u3_range=$(round(late_disp.u3_range_pp_mean, digits=3))pp`, `debt_to_gdp_range=$(round(late_disp.debt_gdp_range_mean, digits=3))`, `nominal_gdp_ratio=$(round(late_disp.nominal_gdp_ratio_mean, digits=3))x`")
    push!(lines, "- Early bifurcation pressure shares: `labor_split=$(round(labor_split_share, digits=3))`, `entry_exit_inversion=$(round(entry_exit_inversion_share, digits=3))`")
    push!(lines, "- Universal mechanism flags: `deflation=$(universal_deflation)`, `homeownership_overshoot=$(universal_home_overshoot)`")
    push!(lines, "")

    push!(lines, "## Phase 9.5 Safe Calibration Corridors (bounded)")
    push!(lines, "- `pricing.target_markup`: keep within `[base, base + 0.01]` where `base=$(round(pricing_params.target_markup, digits=4))`; avoid larger global shifts until labor/debt critical fractions are >= 0.60.")
    push!(lines, "- `pricing.markup_reversion_speed`: keep within `[base, base + 0.02]` where `base=$(round(pricing_params.markup_reversion_speed, digits=4))`; do not pair with labor-force corridor edits in the same run.")
    push!(lines, "- `labor_force.feasible_u3_ceiling`, `labor_force.feasible_lfpr_floor`, `labor_force.feasible_lfpr_ceiling`: freeze at baseline (`$(round(labor_force_params.feasible_u3_ceiling, digits=4))`, `$(round(labor_force_params.feasible_lfpr_floor, digits=4))`, `$(round(labor_force_params.feasible_lfpr_ceiling, digits=4))`) until hard-fail seeds are zero.")
    push!(lines, "- `housing_market.homeownership_rate`: freeze baseline target (`$(round(housing_params.homeownership_rate, digits=4))`) and prioritize structural transition-friction edits before any target-level retuning.")
    push!(lines, "- Debt-state fiscal switches (`debt_stock_levy_*`, `debt_revenue_*`): no new sweeps in Phase 9.5 while debt driver remains debt-stock-dominant in early window.")
    push!(lines, "")

    push!(lines, "## Go/No-Go Criteria For Re-entry")
    push!(lines, "- Required GO conditions:")
    push!(lines, "  - hard-fail seeds = 0")
    push!(lines, "  - critical pass fractions (`u3`, `lfpr`, `debt_to_gdp`) each >= 0.80")
    push!(lines, "  - non-universal deflation (`deflation_share_full` < 0.50 in at least one seed)")
    push!(lines, "  - non-universal homeownership overshoot (`overshoot_share_full` < 0.95 in at least one seed)")
    push!(lines, "- Current status: **$(status)**")

    open(path, "w") do io
        for line in lines
            println(io, line)
        end
    end

    return nothing
end

function main()
    mkpath(OUTPUT_DIR)
    tag = _timestamp_tag()
    seeds = _parse_seeds()
    runtime = _resolve_runtime()

    monthly_rows = NamedTuple[]
    snapshot_rows = NamedTuple[]

    println("[phase9] running seed regime profile diagnostics for seeds=$(join(seeds, ","))")
    for seed in seeds
        println("[phase9] seed=$seed")
        s_monthly, s_snapshots = _run_single_seed(runtime, seed)
        append!(monthly_rows, s_monthly)
        append!(snapshot_rows, s_snapshots)
    end

    divergence_rows = _build_divergence_rows(monthly_rows)
    tipping_rows = _build_tipping_rows(monthly_rows, runtime)
    tipping_summary_rows = _build_tipping_summary_rows(tipping_rows, monthly_rows)
    ranked_driver_rows = _ranked_driver_rows(tipping_summary_rows)
    deflation_rows = _build_deflation_rows(monthly_rows)
    deflation_summary_rows = _build_deflation_summary_rows(deflation_rows)
    ranked_deflation_rows = _ranked_deflation_driver_rows(deflation_summary_rows)
    homeownership_rows = _build_homeownership_rows(monthly_rows, runtime)
    homeownership_summary_rows = _build_homeownership_summary_rows(homeownership_rows)
    ranked_homeownership_rows = _ranked_homeownership_driver_rows(homeownership_summary_rows)
    early_coupling_rows = _build_early_coupling_rows(tipping_rows, monthly_rows)
    early_coupling_summary_rows = _build_early_coupling_summary_rows(early_coupling_rows)

    monthly_csv = joinpath(OUTPUT_DIR, "seed_regime_monthly_profile_$(tag).csv")
    snapshots_csv = joinpath(OUTPUT_DIR, "seed_regime_snapshots_$(tag).csv")
    divergence_csv = joinpath(OUTPUT_DIR, "seed_regime_divergence_$(tag).csv")
    tipping_csv = joinpath(OUTPUT_DIR, "seed_regime_tipping_trace_$(tag).csv")
    tipping_summary_csv = joinpath(OUTPUT_DIR, "seed_regime_tipping_summary_$(tag).csv")
    deflation_csv = joinpath(OUTPUT_DIR, "seed_regime_deflation_trace_$(tag).csv")
    deflation_summary_csv = joinpath(OUTPUT_DIR, "seed_regime_deflation_summary_$(tag).csv")
    homeownership_csv = joinpath(OUTPUT_DIR, "seed_regime_homeownership_trace_$(tag).csv")
    homeownership_summary_csv = joinpath(OUTPUT_DIR, "seed_regime_homeownership_summary_$(tag).csv")
    early_coupling_csv = joinpath(OUTPUT_DIR, "seed_regime_early_coupling_trace_$(tag).csv")
    early_coupling_summary_csv = joinpath(OUTPUT_DIR, "seed_regime_early_coupling_summary_$(tag).csv")
    map_md = joinpath(OUTPUT_DIR, "phase9_regime_map.md")
    tipping_md = joinpath(OUTPUT_DIR, "phase9_tipping_trace.md")
    deflation_md = joinpath(OUTPUT_DIR, "phase9_deflation_trace.md")
    homeownership_md = joinpath(OUTPUT_DIR, "phase9_homeownership_trace.md")
    early_coupling_md = joinpath(OUTPUT_DIR, "phase9_early_coupling_trace.md")
    handoff_md = joinpath(OUTPUT_DIR, "phase9_handoff.md")

    _write_csv(monthly_csv, monthly_rows)
    _write_csv(snapshots_csv, snapshot_rows)
    _write_csv(divergence_csv, divergence_rows)
    _write_csv(tipping_csv, tipping_rows)
    _write_csv(tipping_summary_csv, tipping_summary_rows)
    _write_csv(deflation_csv, deflation_rows)
    _write_csv(deflation_summary_csv, deflation_summary_rows)
    _write_csv(homeownership_csv, homeownership_rows)
    _write_csv(homeownership_summary_csv, homeownership_summary_rows)
    _write_csv(early_coupling_csv, early_coupling_rows)
    _write_csv(early_coupling_summary_csv, early_coupling_summary_rows)
    _build_regime_map_markdown(map_md, monthly_rows, snapshot_rows, divergence_rows, seeds, monthly_csv, snapshots_csv, divergence_csv)
    _build_tipping_markdown(tipping_md, seeds, tipping_csv, tipping_summary_csv, tipping_summary_rows, ranked_driver_rows)
    _build_deflation_markdown(deflation_md, seeds, deflation_csv, deflation_summary_csv, deflation_summary_rows, ranked_deflation_rows)
    _build_homeownership_markdown(homeownership_md, seeds, homeownership_csv, homeownership_summary_csv, homeownership_summary_rows, ranked_homeownership_rows)
    _build_early_coupling_markdown(early_coupling_md, seeds, early_coupling_csv, early_coupling_summary_csv, early_coupling_summary_rows)
    _build_handoff_markdown(handoff_md, seeds, runtime, monthly_rows, tipping_summary_rows, deflation_summary_rows, homeownership_summary_rows)

    println("[phase9] wrote: $monthly_csv")
    println("[phase9] wrote: $snapshots_csv")
    println("[phase9] wrote: $divergence_csv")
    println("[phase9] wrote: $tipping_csv")
    println("[phase9] wrote: $tipping_summary_csv")
    println("[phase9] wrote: $deflation_csv")
    println("[phase9] wrote: $deflation_summary_csv")
    println("[phase9] wrote: $homeownership_csv")
    println("[phase9] wrote: $homeownership_summary_csv")
    println("[phase9] wrote: $early_coupling_csv")
    println("[phase9] wrote: $early_coupling_summary_csv")
    println("[phase9] wrote: $map_md")
    println("[phase9] wrote: $tipping_md")
    println("[phase9] wrote: $deflation_md")
    println("[phase9] wrote: $homeownership_md")
    println("[phase9] wrote: $early_coupling_md")
    println("[phase9] wrote: $handoff_md")
end

end # module

Phase9RegimeBifurcation.main()
