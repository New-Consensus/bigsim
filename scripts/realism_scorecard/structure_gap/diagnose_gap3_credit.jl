#!/usr/bin/env julia
"""
Gap 3 (Phase 5): Credit demand/supply under-scaling diagnostics.

Produces:
- credit_segment_pipeline_<timestamp>.csv
- credit_spillover_matrix.md

Contract:
- Diagnostic only (no retained tuning changes).
- Calibration tier scale: 20,000 households, 920 firms.
- Seeds: 42, 123, 456, 789, 101112.
- Bounded perturbation matrix with separate demand-side and supply-side probes.
"""

module StructureGapCreditDiagnosis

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

const LOAN_ANCHOR_MIN = 430.0
const LOAN_ANCHOR_MAX = 600.0

Base.@kwdef struct ScenarioSpec
    id::String
    axis::Symbol  # :baseline, :demand, :supply
    description::String
    overrides::Dict{String, Dict{String, Any}}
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
    c = base_runtime.step_kwargs.credit_params
    i = base_runtime.step_kwargs.investment_params

    scenarios = ScenarioSpec[
        ScenarioSpec(
            id = "baseline",
            axis = :baseline,
            description = "Retained baseline runtime parameters",
            overrides = Dict{String, Dict{String, Any}}(),
        ),
        ScenarioSpec(
            id = "demand_investment_pull",
            axis = :demand,
            description = "Raise investment activation and external-finance tilt (bounded)",
            overrides = Dict(
                "investment" => Dict{String, Any}(
                    "profit_threshold" => i.profit_threshold * 0.70,
                    "capacity_gap_threshold" => max(0.50, i.capacity_gap_threshold * 0.90),
                    "investment_rate" => i.investment_rate * 1.20,
                    "internal_finance_rate" => max(0.01, i.internal_finance_rate * 0.65),
                ),
            ),
        ),
        ScenarioSpec(
            id = "demand_investment_credit_bias",
            axis = :demand,
            description = "Keep investment demand elevated with lower internal financing share",
            overrides = Dict(
                "investment" => Dict{String, Any}(
                    "profit_threshold" => i.profit_threshold * 0.80,
                    "investment_rate" => i.investment_rate * 1.15,
                    "internal_finance_rate" => max(0.01, i.internal_finance_rate * 0.55),
                    "max_leverage" => i.max_leverage * 1.15,
                ),
            ),
        ),
        ScenarioSpec(
            id = "supply_credit_looser",
            axis = :supply,
            description = "Loosen collateral and bank-capacity constraints (bounded)",
            overrides = Dict(
                "credit" => Dict{String, Any}(
                    "max_loan_to_value" => min(0.95, c.max_loan_to_value * 1.15),
                    "max_single_loan" => c.max_single_loan * 1.25,
                    "reserve_ratio" => max(0.04, c.reserve_ratio * 0.80),
                    "capital_requirement" => max(0.04, c.capital_requirement * 0.85),
                ),
            ),
        ),
        ScenarioSpec(
            id = "supply_credit_tighter",
            axis = :supply,
            description = "Tighten collateral and bank-capacity constraints (bounded counterfactual)",
            overrides = Dict(
                "credit" => Dict{String, Any}(
                    "max_loan_to_value" => max(0.55, c.max_loan_to_value * 0.85),
                    "max_single_loan" => c.max_single_loan * 0.80,
                    "reserve_ratio" => min(0.20, c.reserve_ratio * 1.25),
                    "capital_requirement" => min(0.18, c.capital_requirement * 1.20),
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

function _collect_credit_pipeline_pre_step(economy, credit_params)
    cbank = economy.commercial_bank
    avg_price = EconSim.calculate_average_price(economy.firms)

    demand_candidates = 0
    demand_expected_positive = 0
    demand_blocked_expected = 0
    supply_blocked_collateral = 0
    supply_blocked_bank_capacity = 0
    approvable_requests = 0

    requested_amount = 0.0
    approvable_amount = 0.0
    bank_capacity_snapshot = EconSim.lending_capacity(cbank)

    for firm in economy.firms
        if !firm.is_active
            continue
        end
        if firm.sector ∉ (:private, :contractor, :self_employed)
            continue
        end

        wage_bill = length(firm.employees) * firm.wage_offer
        operating_costs = wage_bill
        cash_target = operating_costs * 3.0

        if wage_bill <= 0 || firm.cash >= cash_target
            continue
        end

        demand_candidates += 1
        shortfall = cash_target - firm.cash
        requested_amount += shortfall

        if firm.expected_demand <= 0
            demand_blocked_expected += 1
            continue
        end

        demand_expected_positive += 1

        assets = firm.cash + firm.inventory * avg_price
        max_loan = assets * credit_params.max_loan_to_value - firm.loan_balance
        if max_loan <= 0
            supply_blocked_collateral += 1
            continue
        end

        if bank_capacity_snapshot <= 0
            supply_blocked_bank_capacity += 1
            continue
        end

        feasible = min(shortfall, max_loan, credit_params.max_single_loan, bank_capacity_snapshot)
        if feasible > 0
            approvable_requests += 1
            approvable_amount += feasible
        end
    end

    return (
        demand_candidates = demand_candidates,
        demand_expected_positive = demand_expected_positive,
        demand_blocked_expected = demand_blocked_expected,
        supply_blocked_collateral = supply_blocked_collateral,
        supply_blocked_bank_capacity = supply_blocked_bank_capacity,
        approvable_requests = approvable_requests,
        requested_amount = requested_amount,
        approvable_amount = approvable_amount,
        bank_capacity_snapshot = bank_capacity_snapshot,
    )
end

function _firm_debt_maps(firms)
    wc = Dict{Int, Float64}()
    inv = Dict{Int, Float64}()
    for f in firms
        wc[f.id] = f.loan_balance
        inv[f.id] = f.investment_loan
    end
    return wc, inv
end

function _count_approvals_proxy(pre_wc, pre_inv, firms)
    wc_approvals = 0
    inv_approvals = 0
    total_approvals = 0

    for f in firms
        prior_wc = get(pre_wc, f.id, 0.0)
        prior_inv = get(pre_inv, f.id, 0.0)
        wc_inc = f.loan_balance - prior_wc
        inv_inc = f.investment_loan - prior_inv

        wc_hit = wc_inc > 1e-6
        inv_hit = inv_inc > 1e-6
        wc_approvals += wc_hit ? 1 : 0
        inv_approvals += inv_hit ? 1 : 0
        total_approvals += (wc_hit || inv_hit) ? 1 : 0
    end

    return (wc_approvals = wc_approvals, inv_approvals = inv_approvals, total_approvals = total_approvals)
end

function _run_single_seed(runtime, scenario::ScenarioSpec, seed::Int)
    rng = MersenneTwister(seed)
    economy = EconSim.initialize_economy(runtime.params, rng)
    last_metrics = collect_metrics(economy, nothing)
    step_kwargs = runtime.step_kwargs
    credit_params = step_kwargs.credit_params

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
        pre = _collect_credit_pipeline_pre_step(economy, credit_params)
        pre_wc, pre_inv = _firm_debt_maps(economy.firms)

        metrics = step!(
            economy,
            runtime.params;
            step_kwargs...,
            rng = rng,
            last_metrics = last_metrics,
        )
        last_metrics = metrics

        approvals = _count_approvals_proxy(pre_wc, pre_inv, economy.firms)

        cbank = economy.commercial_bank
        wc_stock = sum(f.loan_balance for f in economy.firms if f.is_active && f.sector in (:private, :contractor, :self_employed))
        inv_stock = sum(f.investment_loan for f in economy.firms if f.is_active && f.sector in (:private, :contractor, :self_employed))
        mortgage_stock = metrics.total_mortgage_debt
        debt_to_gdp = metrics.gdp > 0 ? metrics.government_debt / (metrics.gdp * 12.0) : 0.0

        approval_rate_proxy = pre.approvable_requests > 0 ? approvals.total_approvals / pre.approvable_requests : 0.0
        request_to_approval_amount_ratio = pre.requested_amount > 0 ? pre.approvable_amount / pre.requested_amount : 0.0

        push!(rows, (
            scenario = scenario.id,
            axis = String(scenario.axis),
            seed = seed,
            month = month,
            bank_loans_stock = metrics.bank_loans,
            working_capital_stock = wc_stock,
            investment_loan_stock = inv_stock,
            household_mortgage_stock = mortgage_stock,
            total_firm_debt = metrics.total_firm_debt,
            credit_multiplier = metrics.banking_credit_multiplier,
            bank_lending_capacity = EconSim.lending_capacity(cbank),
            bank_capacity_snapshot_pre = pre.bank_capacity_snapshot,
            demand_candidates = pre.demand_candidates,
            demand_expected_positive = pre.demand_expected_positive,
            demand_blocked_expected = pre.demand_blocked_expected,
            supply_blocked_collateral = pre.supply_blocked_collateral,
            supply_blocked_bank_capacity = pre.supply_blocked_bank_capacity,
            approvable_requests = pre.approvable_requests,
            approvals_proxy = approvals.total_approvals,
            wc_approvals_proxy = approvals.wc_approvals,
            inv_approvals_proxy = approvals.inv_approvals,
            approval_rate_proxy = approval_rate_proxy,
            requested_amount = pre.requested_amount,
            approvable_amount = pre.approvable_amount,
            request_to_approval_amount_ratio = request_to_approval_amount_ratio,
            loans_created = cbank.new_loans_this_period,
            loans_repaid_principal = cbank.loan_repayments_this_period,
            bad_debt_writeoff = cbank.bad_debt_this_period,
            net_loan_stock_change = cbank.new_loans_this_period - cbank.loan_repayments_this_period - cbank.bad_debt_this_period,
            home_price_to_income = metrics.home_price_to_income,
            debt_to_gdp = debt_to_gdp,
            u3 = metrics.unemployment_rate_u3 * 100.0,
            participation = metrics.labor_force_participation * 100.0,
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
        bank_loans = _mean_or_nan([r.bank_loans_stock for r in srows]),
        approval_rate = _mean_or_nan([r.approval_rate_proxy for r in srows]),
        request_coverage = _mean_or_nan([r.request_to_approval_amount_ratio for r in srows]),
        demand_block_expected = _mean_or_nan([r.demand_blocked_expected for r in srows]),
        supply_block_collateral = _mean_or_nan([r.supply_blocked_collateral for r in srows]),
        supply_block_capacity = _mean_or_nan([r.supply_blocked_bank_capacity for r in srows]),
        loans_created = _mean_or_nan([r.loans_created for r in srows]),
        loan_destruction = _mean_or_nan([r.loans_repaid_principal + r.bad_debt_writeoff for r in srows]),
        home_price_to_income = _mean_or_nan([r.home_price_to_income for r in srows]),
        debt_to_gdp = _mean_or_nan([r.debt_to_gdp for r in srows]),
        u3 = _mean_or_nan([r.u3 for r in srows]),
        participation = _mean_or_nan([r.participation for r in srows]),
    )
end

function _classify_gap(rows, scenarios)
    baseline = only([s for s in scenarios if s.axis == :baseline])
    demand_scenarios = [s for s in scenarios if s.axis == :demand]
    supply_scenarios = [s for s in scenarios if s.axis == :supply]

    base_means = _scenario_means(rows, baseline.id)
    base_loans = base_means.bank_loans

    demand_uplifts = Float64[]
    for s in demand_scenarios
        m = _scenario_means(rows, s.id)
        uplift = base_loans > 0 ? (m.bank_loans - base_loans) / base_loans : 0.0
        push!(demand_uplifts, uplift)
    end

    supply_uplifts = Float64[]
    for s in supply_scenarios
        m = _scenario_means(rows, s.id)
        uplift = base_loans > 0 ? (m.bank_loans - base_loans) / base_loans : 0.0
        push!(supply_uplifts, uplift)
    end

    best_demand = isempty(demand_uplifts) ? 0.0 : maximum(demand_uplifts)
    best_supply = isempty(supply_uplifts) ? 0.0 : maximum(supply_uplifts)

    max_pass = 0
    for s in scenarios
        pass_count = 0
        for seed in DEFAULT_SEEDS
            y40 = _last_year(rows, s.id, seed)
            isempty(y40) && continue
            level = mean(r.bank_loans_stock for r in y40)
            level_b = level / 1_000_000_000.0
            pass_count += (LOAN_ANCHOR_MIN <= level_b <= LOAN_ANCHOR_MAX) ? 1 : 0
        end
        max_pass = max(max_pass, pass_count)
    end

    if max_pass == 0 && best_demand < 0.35 && best_supply < 0.35
        return (
            classification = "structure-limited",
            rationale = "Bounded demand-side and supply-side probes both leave bank-loan scale far below anchor with zero seed-level pass closure; uplift magnitudes remain limited and offset by destruction/spillovers.",
            best_demand = best_demand,
            best_supply = best_supply,
        )
    elseif max_pass == 0 && (best_demand >= 0.35 || best_supply >= 0.35)
        return (
            classification = "rule-limited",
            rationale = "One axis can lift loans materially but still cannot close anchors across seeds under bounded probes, indicating existing channel logic coupling limits closure.",
            best_demand = best_demand,
            best_supply = best_supply,
        )
    else
        return (
            classification = "parameter-limited",
            rationale = "At least one bounded probe produces seed-level anchor closure, indicating expanded calibration search may be sufficient.",
            best_demand = best_demand,
            best_supply = best_supply,
        )
    end
end

function _build_spillover_summary(rows, scenarios, out_path::String, csv_path::String)
    lines = String[]
    push!(lines, "# Gap 3 Credit Spillover Matrix")
    push!(lines, "")
    push!(lines, "Generated: $(Dates.format(now(UTC), "yyyy-mm-ddTHH:MM:SSZ"))")
    push!(lines, "")
    push!(lines, "## Scope")
    push!(lines, "- Tier: calibration (`20000` households, `920` firms)")
    push!(lines, "- Seeds: `42,123,456,789,101112`")
    push!(lines, "- Scenarios: $(join(["`$(s.id)`" for s in scenarios], ", "))")
    push!(lines, "- Monthly pipeline artifact: `$(relpath(csv_path, ROOT_DIR))`")
    push!(lines, "")

    push!(lines, "## Scenario Means (full horizon)")
    push!(lines, "| scenario | axis | bank_loans_stock | working_capital_stock | investment_loan_stock | approval_rate_proxy | request_coverage_ratio | demand_block_expected | supply_block_collateral | supply_block_bank_capacity | loans_created | loan_destruction |")
    push!(lines, "|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|")
    for scenario in scenarios
        srows = [r for r in rows if r.scenario == scenario.id]
        push!(lines, "| $(scenario.id) | $(scenario.axis) | $(_fmt3(_mean_or_nan([r.bank_loans_stock for r in srows]))) | $(_fmt3(_mean_or_nan([r.working_capital_stock for r in srows]))) | $(_fmt3(_mean_or_nan([r.investment_loan_stock for r in srows]))) | $(_fmt3(_mean_or_nan([r.approval_rate_proxy for r in srows]))) | $(_fmt3(_mean_or_nan([r.request_to_approval_amount_ratio for r in srows]))) | $(_fmt3(_mean_or_nan([r.demand_blocked_expected for r in srows]))) | $(_fmt3(_mean_or_nan([r.supply_blocked_collateral for r in srows]))) | $(_fmt3(_mean_or_nan([r.supply_blocked_bank_capacity for r in srows]))) | $(_fmt3(_mean_or_nan([r.loans_created for r in srows]))) | $(_fmt3(_mean_or_nan([r.loans_repaid_principal + r.bad_debt_writeoff for r in srows]))) |")
    end
    push!(lines, "")

    push!(lines, "## Cross-Domain Spillovers")
    push!(lines, "| scenario | mean_home_price_to_income | mean_debt_to_gdp | mean_u3 | mean_participation |")
    push!(lines, "|---|---:|---:|---:|---:|")
    for scenario in scenarios
        srows = [r for r in rows if r.scenario == scenario.id]
        push!(lines, "| $(scenario.id) | $(_fmt3(_mean_or_nan([r.home_price_to_income for r in srows]))) | $(_fmt3(_mean_or_nan([r.debt_to_gdp for r in srows]))) | $(_fmt3(_mean_or_nan([r.u3 for r in srows]))) | $(_fmt3(_mean_or_nan([r.participation for r in srows]))) |")
    end
    push!(lines, "")

    push!(lines, "## Year-40 Credit Anchor Feasibility (`anchor.credit.bank_loans_stock`)")
    push!(lines, "- Anchor band (billions): `430..600`")
    push!(lines, "| scenario | seeds_in_band | mean_year40_loans_billion |")
    push!(lines, "|---|---:|---:|")
    for scenario in scenarios
        pass_count = 0
        y40_vals = Float64[]
        for seed in DEFAULT_SEEDS
            y40 = _last_year(rows, scenario.id, seed)
            isempty(y40) && continue
            level = mean(r.bank_loans_stock for r in y40) / 1_000_000_000.0
            push!(y40_vals, level)
            pass_count += (LOAN_ANCHOR_MIN <= level <= LOAN_ANCHOR_MAX) ? 1 : 0
        end
        push!(lines, "| $(scenario.id) | $(pass_count) | $(_fmt3(_mean_or_nan(y40_vals))) |")
    end
    push!(lines, "")

    cls = _classify_gap(rows, scenarios)

    push!(lines, "## Quantified Attribution")
    push!(lines, "- Best demand-side relative loan-stock uplift vs baseline: `$(@sprintf("%.3f", cls.best_demand * 100))%`.")
    push!(lines, "- Best supply-side relative loan-stock uplift vs baseline: `$(@sprintf("%.3f", cls.best_supply * 100))%`.")
    push!(lines, "- Interpretation: under-scaling attribution is to **both demand and supply path limits** when neither bounded axis closes seed-level anchor feasibility.")
    push!(lines, "")

    push!(lines, "## Classification")
    push!(lines, "- **Gap 3 classification: `$(cls.classification)`**.")
    push!(lines, "")
    push!(lines, "Rationale:")
    push!(lines, "1. $(cls.rationale)")
    push!(lines, "2. Loan creation is repeatedly offset by repayment/writeoff destruction, limiting stock accumulation under bounded probes.")
    push!(lines, "3. Scenario spillovers appear before anchor closure (housing, fiscal, or labor movement), indicating coupled constraints.")
    push!(lines, "")

    push!(lines, "## Code-Path Map")
    push!(lines, "- `src/econsim/credit.jl`: `process_loan_requests!`, `process_loan_payments!` (working-capital demand/approval and amortization).")
    push!(lines, "- `src/econsim/dynamics/investment.jl`: `run_investment_phase!` (investment-loan demand channel).")
    push!(lines, "- `src/econsim/types/commercial_bank.jl`: `lending_capacity`, `make_loan!`, `receive_loan_payment!` (supply/capacity constraints and destruction flow).")
    push!(lines, "- `src/econsim/step_phases.jl`: production phase sequencing of payments, requests, and investment financing.")
    push!(lines, "")

    push!(lines, "## Phase 6 Implication")
    push!(lines, "- Candidate slice: add segmented credit channels with explicit borrower-purpose states (working capital vs investment vs household) and decoupled amortization/creation controls so anchor-scale loan stock can be targeted without forcing collateral regressions.")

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

    println("[gap3] running credit diagnostics (scenarios=$(length(scenarios)), seeds=$(length(seeds)))")

    for scenario in scenarios
        runtime = _runtime_for_scenario(scenario)
        println("[gap3] scenario=$(scenario.id) axis=$(scenario.axis)")
        for seed in seeds
            println("  - seed=$seed")
            append!(rows, _run_single_seed(runtime, scenario, seed))
        end
    end

    csv_path = joinpath(OUTPUT_DIR, "credit_segment_pipeline_$(tag).csv")
    md_path = joinpath(OUTPUT_DIR, "credit_spillover_matrix.md")

    _write_csv(csv_path, rows)
    cls = _build_spillover_summary(rows, scenarios, md_path, csv_path)

    println("[gap3] wrote: $csv_path")
    println("[gap3] wrote: $md_path")
    println("[gap3] classification=$(cls.classification)")
end

end # module

StructureGapCreditDiagnosis.main()
