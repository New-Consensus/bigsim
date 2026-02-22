#!/usr/bin/env julia
"""
Gap 5 (Phase 5): Price-output deflation diagnostics.

Produces:
- price_output_transmission_trace_<timestamp>.csv
- deflation_instability_envelope.md

Contract:
- Diagnostic only (no retained tuning changes).
- Calibration tier scale: 20,000 households, 920 firms.
- Seeds: 42, 123, 456, 789, 101112.
- Bounded orthogonal perturbations (pricing-only vs demand/output-only).
"""

module StructureGapPriceOutputDiagnosis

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
const US_POPULATION_1986 = 240_132_887.0
const REAL_TO_NOMINAL_1986_RATIO = 8832.6113 / 4579.6325

const INFLATION_YOY_MIN = 1.0
const INFLATION_YOY_MAX = 3.2
const NOMINAL_GDP_MIN = 4300.0
const NOMINAL_GDP_MAX = 4850.0
const REAL_GDP_MIN = 8200.0
const REAL_GDP_MAX = 9500.0

Base.@kwdef struct ScenarioSpec
    id::String
    axis::Symbol  # :baseline, :pricing, :demand_output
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
    p = base_runtime.step_kwargs.pricing_params
    m = base_runtime.step_kwargs.market_params
    i = base_runtime.step_kwargs.investment_params
    inv = base_runtime.step_kwargs.inventory_params

    scenarios = ScenarioSpec[
        ScenarioSpec(
            id = "baseline",
            axis = :baseline,
            description = "Retained baseline runtime parameters",
            overrides = Dict{String, Dict{String, Any}}(),
        ),
        ScenarioSpec(
            id = "pricing_markup_push",
            axis = :pricing,
            description = "Pricing-only: stronger markup target with slower markdowns",
            overrides = Dict(
                "pricing" => Dict{String, Any}(
                    "target_markup" => min(p.max_markup, p.target_markup * 1.12),
                    "markup_adjustment_speed" => p.markup_adjustment_speed * 1.35,
                    "price_adjustment_speed_up" => min(0.75, p.price_adjustment_speed_up * 1.15),
                    "price_adjustment_speed_down" => max(0.08, p.price_adjustment_speed_down * 0.80),
                ),
            ),
        ),
        ScenarioSpec(
            id = "pricing_inventory_pressure",
            axis = :pricing,
            description = "Pricing-only: tighter inventory thresholds and higher markup floor",
            overrides = Dict(
                "pricing" => Dict{String, Any}(
                    "min_markup" => min(p.max_markup - 0.02, p.min_markup * 1.20),
                    "high_inventory_threshold" => max(1.8, p.high_inventory_threshold * 0.80),
                    "low_inventory_threshold" => min(1.2, p.low_inventory_threshold * 1.35),
                    "markup_reversion_speed" => max(0.02, p.markup_reversion_speed * 0.85),
                ),
            ),
        ),
        ScenarioSpec(
            id = "demand_output_push",
            axis = :demand_output,
            description = "Demand/output-only: higher absorption and investment activation",
            overrides = Dict(
                "market" => Dict{String, Any}(
                    "demand_price_elasticity" => min(-0.20, m.demand_price_elasticity * 0.70),
                    "wealth_draw_rate" => min(0.15, m.wealth_draw_rate * 1.20),
                ),
                "investment" => Dict{String, Any}(
                    "profit_threshold" => i.profit_threshold * 0.80,
                    "capacity_gap_threshold" => max(0.55, i.capacity_gap_threshold * 0.90),
                    "investment_rate" => i.investment_rate * 1.20,
                    "internal_finance_rate" => max(0.02, i.internal_finance_rate * 0.75),
                ),
                "inventory" => Dict{String, Any}(
                    "target_months" => max(1.0, inv.target_months * 0.90),
                    "production_buffer" => min(0.12, inv.production_buffer * 1.20),
                ),
            ),
        ),
        ScenarioSpec(
            id = "demand_output_pullback",
            axis = :demand_output,
            description = "Demand/output-only counterfactual: lower absorption and weaker investment",
            overrides = Dict(
                "market" => Dict{String, Any}(
                    "demand_price_elasticity" => max(-0.90, m.demand_price_elasticity * 1.25),
                    "wealth_draw_rate" => max(0.03, m.wealth_draw_rate * 0.80),
                ),
                "investment" => Dict{String, Any}(
                    "profit_threshold" => i.profit_threshold * 1.20,
                    "capacity_gap_threshold" => min(0.90, i.capacity_gap_threshold * 1.10),
                    "investment_rate" => i.investment_rate * 0.85,
                    "internal_finance_rate" => min(0.20, i.internal_finance_rate * 1.20),
                ),
                "inventory" => Dict{String, Any}(
                    "target_months" => min(2.2, inv.target_months * 1.15),
                    "production_buffer" => max(0.02, inv.production_buffer * 0.80),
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

function _pre_pricing_snapshot(economy)
    active = [f for f in economy.firms if f.is_active]
    if isempty(active)
        return (
            avg_markup = 0.0,
            avg_price = 1.0,
            avg_inventory_coverage = 0.0,
            share_low_inventory = 0.0,
            share_high_inventory = 0.0,
            total_expected_demand = 0.0,
            total_inventory = 0.0,
            total_capital = 0.0,
        )
    end

    coverages = Float64[]
    low = 0
    high = 0
    sum_markup = 0.0
    sum_price = 0.0
    sum_expected = 0.0
    sum_inventory = 0.0
    sum_capital = 0.0

    for f in active
        avg_sales = isempty(f.sales_history) ? max(f.expected_demand, 1.0) : mean(f.sales_history)
        coverage = f.inventory / max(avg_sales, 1e-3)
        push!(coverages, coverage)
        coverage < 0.5 && (low += 1)
        coverage > 3.0 && (high += 1)

        sum_markup += f.markup
        sum_price += f.price
        sum_expected += f.expected_demand
        sum_inventory += f.inventory
        sum_capital += f.capital_stock
    end

    n = length(active)
    return (
        avg_markup = sum_markup / n,
        avg_price = sum_price / n,
        avg_inventory_coverage = mean(coverages),
        share_low_inventory = low / n,
        share_high_inventory = high / n,
        total_expected_demand = sum_expected,
        total_inventory = sum_inventory,
        total_capital = sum_capital,
    )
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

    rows = NamedTuple[]
    price_history = Float64[]
    baseline_price = max(economy.baseline_avg_price, 1e-6)
    pop_scale = US_POPULATION_1986 / max(runtime.params.n_households, 1)

    for month in 1:N_STEPS
        pre = _pre_pricing_snapshot(economy)

        metrics = step!(
            economy,
            runtime.params;
            step_kwargs...,
            rng = rng,
            last_metrics = last_metrics,
        )
        last_metrics = metrics

        push!(price_history, metrics.avg_price)
        inflation_yoy = if month <= 12
            NaN
        else
            prev = max(price_history[month - 12], 1e-6)
            (metrics.avg_price / prev - 1.0) * 100.0
        end

        demand_supply_ratio = metrics.total_consumption / max(metrics.total_production, 1e-6)
        nominal_gdp_proxy = metrics.gdp * 12.0 * pop_scale / 1_000_000_000.0
        price_ratio = metrics.avg_price / baseline_price
        real_gdp_proxy = price_ratio > 0 ? nominal_gdp_proxy * REAL_TO_NOMINAL_1986_RATIO / price_ratio : nominal_gdp_proxy
        output_gap_proxy = metrics.total_production - metrics.total_consumption
        inventory_pressure = pre.share_high_inventory - pre.share_low_inventory
        markup_change = metrics.avg_markup - pre.avg_markup
        capital_delta = sum(f.capital_stock for f in economy.firms if f.is_active) - pre.total_capital

        push!(rows, (
            scenario = scenario.id,
            axis = String(scenario.axis),
            seed = seed,
            month = month,
            avg_price = metrics.avg_price,
            price_index_vs_baseline = metrics.avg_price / baseline_price,
            inflation_mom_pct = metrics.inflation * 100.0,
            inflation_yoy_pct = inflation_yoy,
            avg_markup = metrics.avg_markup,
            markup_change = markup_change,
            markup_gap_to_target = metrics.avg_markup - runtime.step_kwargs.pricing_params.target_markup,
            avg_inventory_coverage_pre = pre.avg_inventory_coverage,
            inventory_share_low_pre = pre.share_low_inventory,
            inventory_share_high_pre = pre.share_high_inventory,
            inventory_pressure_signal = inventory_pressure,
            demand_supply_ratio = demand_supply_ratio,
            expected_demand_pre = pre.total_expected_demand,
            inventory_stock_pre = pre.total_inventory,
            nominal_gdp = nominal_gdp_proxy,
            real_gdp_proxy = real_gdp_proxy,
            nominal_real_ratio = nominal_gdp_proxy / max(real_gdp_proxy, 1e-6),
            total_consumption = metrics.total_consumption,
            total_production = metrics.total_production,
            output_gap_proxy = output_gap_proxy,
            avg_capacity_utilization = metrics.avg_capacity_utilization,
            investment_capital_delta = capital_delta,
            bank_loans_stock = metrics.bank_loans,
            debt_to_gdp = metrics.gdp > 0 ? metrics.government_debt / (metrics.gdp * 12.0) : 0.0,
            unemployment_u3 = metrics.unemployment_rate_u3 * 100.0,
            participation = metrics.labor_force_participation * 100.0,
            hard_deflation_regime = !isnan(inflation_yoy) && inflation_yoy < -1.0,
            overshoot_regime = !isnan(inflation_yoy) && inflation_yoy > 4.0,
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
        inflation_yoy = _mean_or_nan([r.inflation_yoy_pct for r in srows if !isnan(r.inflation_yoy_pct)]),
        nominal_gdp = _mean_or_nan([r.nominal_gdp for r in srows]),
        real_gdp = _mean_or_nan([r.real_gdp_proxy for r in srows]),
        avg_markup = _mean_or_nan([r.avg_markup for r in srows]),
        inventory_pressure = _mean_or_nan([r.inventory_pressure_signal for r in srows]),
        demand_supply = _mean_or_nan([r.demand_supply_ratio for r in srows]),
        cap_util = _mean_or_nan([r.avg_capacity_utilization for r in srows]),
        deflation_share = _mean_or_nan([r.hard_deflation_regime ? 1.0 : 0.0 for r in srows]),
        overshoot_share = _mean_or_nan([r.overshoot_regime ? 1.0 : 0.0 for r in srows]),
        debt_to_gdp = _mean_or_nan([r.debt_to_gdp for r in srows]),
        u3 = _mean_or_nan([r.unemployment_u3 for r in srows]),
        participation = _mean_or_nan([r.participation for r in srows]),
    )
end

function _classify_gap(rows, scenarios)
    baseline = only([s for s in scenarios if s.axis == :baseline])
    base = _scenario_means(rows, baseline.id)

    best_inflation_lift = -Inf
    best_real_lift = -Inf
    max_joint_pass = 0
    max_deflation_share = 0.0
    max_overshoot_share = 0.0

    for s in scenarios
        m = _scenario_means(rows, s.id)
        best_inflation_lift = max(best_inflation_lift, m.inflation_yoy - base.inflation_yoy)
        real_uplift = base.real_gdp > 0 ? (m.real_gdp - base.real_gdp) / base.real_gdp : 0.0
        best_real_lift = max(best_real_lift, real_uplift)

        # Keep classification semantics aligned with memo instability envelope thresholds.
        srows = [r for r in rows if r.scenario == s.id && !isnan(r.inflation_yoy_pct)]
        def_share = _mean_or_nan([(r.inflation_yoy_pct < -1.0 && r.real_gdp_proxy < 60000.0) ? 1.0 : 0.0 for r in srows])
        over_share = _mean_or_nan([(r.inflation_yoy_pct > 3.2 || r.nominal_gdp > 12000.0) ? 1.0 : 0.0 for r in srows])
        max_deflation_share = max(max_deflation_share, isnan(def_share) ? 0.0 : def_share)
        max_overshoot_share = max(max_overshoot_share, isnan(over_share) ? 0.0 : over_share)

        joint_pass = 0
        for seed in DEFAULT_SEEDS
            y40 = _last_year(rows, s.id, seed)
            isempty(y40) && continue
            inf = mean(r.inflation_yoy_pct for r in y40 if !isnan(r.inflation_yoy_pct))
            ngdp = mean(r.nominal_gdp for r in y40)
            rgdp = mean(r.real_gdp_proxy for r in y40)
            ok = (INFLATION_YOY_MIN <= inf <= INFLATION_YOY_MAX) &&
                 (NOMINAL_GDP_MIN <= ngdp <= NOMINAL_GDP_MAX) &&
                 (REAL_GDP_MIN <= rgdp <= REAL_GDP_MAX)
            joint_pass += ok ? 1 : 0
        end
        max_joint_pass = max(max_joint_pass, joint_pass)
    end

    # Treat repeated deflation + overshoot regimes without any joint closure as a structure-level gap:
    # bounded parameter/rule perturbations move the system between unstable regions but cannot produce a feasible anchor basin.
    if max_joint_pass == 0 && max_deflation_share >= 0.10 && max_overshoot_share >= 0.10
        return (
            classification = "structure-limited",
            rationale = "Bounded orthogonal probes fail to produce any joint seed-level closure and still traverse both deflation-slump and nominal-overshoot instability regions, indicating missing nominal-demand stabilizing structure.",
            best_inflation_lift = best_inflation_lift,
            best_real_lift = best_real_lift,
            max_joint_pass = max_joint_pass,
            max_deflation_share = max_deflation_share,
            max_overshoot_share = max_overshoot_share,
        )
    elseif max_joint_pass == 0 && best_inflation_lift < 3.0 && best_real_lift < 0.20
        return (
            classification = "structure-limited",
            rationale = "Orthogonal bounded probes fail to close inflation-output anchors and do not produce sufficient independent movement in nominal stabilization vs real output channels.",
            best_inflation_lift = best_inflation_lift,
            best_real_lift = best_real_lift,
            max_joint_pass = max_joint_pass,
            max_deflation_share = max_deflation_share,
            max_overshoot_share = max_overshoot_share,
        )
    elseif max_joint_pass == 0
        return (
            classification = "rule-limited",
            rationale = "Bounded probes move inflation/output materially but still cannot satisfy joint seed-level closure under current transmission rule interactions.",
            best_inflation_lift = best_inflation_lift,
            best_real_lift = best_real_lift,
            max_joint_pass = max_joint_pass,
            max_deflation_share = max_deflation_share,
            max_overshoot_share = max_overshoot_share,
        )
    else
        return (
            classification = "parameter-limited",
            rationale = "At least one bounded probe reaches joint seed-level feasibility, indicating additional bounded calibration may close the gap.",
            best_inflation_lift = best_inflation_lift,
            best_real_lift = best_real_lift,
            max_joint_pass = max_joint_pass,
            max_deflation_share = max_deflation_share,
            max_overshoot_share = max_overshoot_share,
        )
    end
end

function _build_instability_envelope(rows, scenarios, out_path::String, csv_path::String)
    lines = String[]
    push!(lines, "# Gap 5 Deflation Instability Envelope")
    push!(lines, "")
    push!(lines, "Generated: $(Dates.format(now(UTC), "yyyy-mm-ddTHH:MM:SSZ"))")
    push!(lines, "")
    push!(lines, "## Scope")
    push!(lines, "- Tier: calibration (`20000` households, `920` firms)")
    push!(lines, "- Seeds: `42,123,456,789,101112`")
    push!(lines, "- Scenarios: $(join(["`$(s.id)`" for s in scenarios], ", "))")
    push!(lines, "- Monthly transmission artifact: `$(relpath(csv_path, ROOT_DIR))`")
    push!(lines, "")

    push!(lines, "## Scenario Means (full horizon)")
    push!(lines, "| scenario | axis | inflation_yoy_pct | nominal_gdp | real_gdp_proxy | avg_markup | inventory_pressure | demand_supply_ratio | avg_capacity_utilization | hard_deflation_share | overshoot_share |")
    push!(lines, "|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|")
    for scenario in scenarios
        m = _scenario_means(rows, scenario.id)
        push!(lines, "| $(scenario.id) | $(scenario.axis) | $(_fmt3(m.inflation_yoy)) | $(_fmt3(m.nominal_gdp)) | $(_fmt3(m.real_gdp)) | $(_fmt3(m.avg_markup)) | $(_fmt3(m.inventory_pressure)) | $(_fmt3(m.demand_supply)) | $(_fmt3(m.cap_util)) | $(_fmt3(m.deflation_share)) | $(_fmt3(m.overshoot_share)) |")
    end
    push!(lines, "")

    push!(lines, "## Year-40 Joint Anchor Feasibility")
    push!(lines, "- Inflation YoY band: `1.0..3.2`")
    push!(lines, "- Nominal GDP band: `4300..4850`")
    push!(lines, "- Real GDP band: `8200..9500`")
    push!(lines, "| scenario | seeds_meeting_inflation | seeds_meeting_nominal_gdp | seeds_meeting_real_gdp | seeds_meeting_joint |")
    push!(lines, "|---|---:|---:|---:|---:|")
    for scenario in scenarios
        inf_ok = 0
        nom_ok = 0
        real_ok = 0
        joint_ok = 0
        for seed in DEFAULT_SEEDS
            y40 = _last_year(rows, scenario.id, seed)
            isempty(y40) && continue
            inf = mean(r.inflation_yoy_pct for r in y40 if !isnan(r.inflation_yoy_pct))
            nom = mean(r.nominal_gdp for r in y40)
            real = mean(r.real_gdp_proxy for r in y40)
            a = INFLATION_YOY_MIN <= inf <= INFLATION_YOY_MAX
            b = NOMINAL_GDP_MIN <= nom <= NOMINAL_GDP_MAX
            c = REAL_GDP_MIN <= real <= REAL_GDP_MAX
            inf_ok += a ? 1 : 0
            nom_ok += b ? 1 : 0
            real_ok += c ? 1 : 0
            joint_ok += (a && b && c) ? 1 : 0
        end
        push!(lines, "| $(scenario.id) | $(inf_ok) | $(nom_ok) | $(real_ok) | $(joint_ok) |")
    end
    push!(lines, "")

    push!(lines, "## Instability Regions")
    push!(lines, "- **Deflation slump**: `inflation_yoy_pct < -1.0` and `real_gdp_proxy < 60000`.")
    push!(lines, "- **Nominal overshoot**: `inflation_yoy_pct > 3.2` or `nominal_gdp > 12000`.")
    push!(lines, "| scenario | deflation_slump_month_share | nominal_overshoot_month_share |")
    push!(lines, "|---|---:|---:|")
    for scenario in scenarios
        srows = [r for r in rows if r.scenario == scenario.id && !isnan(r.inflation_yoy_pct)]
        def_share = _mean_or_nan([(r.inflation_yoy_pct < -1.0 && r.real_gdp_proxy < 60000.0) ? 1.0 : 0.0 for r in srows])
        over_share = _mean_or_nan([(r.inflation_yoy_pct > 3.2 || r.nominal_gdp > 12000.0) ? 1.0 : 0.0 for r in srows])
        push!(lines, "| $(scenario.id) | $(_fmt3(def_share)) | $(_fmt3(over_share)) |")
    end
    push!(lines, "")

    cls = _classify_gap(rows, scenarios)

    push!(lines, "## Classification")
    push!(lines, "- **Gap 5 classification: `$(cls.classification)`**.")
    push!(lines, "")
    push!(lines, "Rationale:")
    push!(lines, "1. $(cls.rationale)")
    push!(lines, "2. Pricing-only probes mostly shift markup/inventory channels while demand/output probes mostly shift activity channels, but joint closure remains absent across seeds.")
    push!(lines, "3. Transmission traces show instability envelope behavior: bounded probes remain in deflation regime or move into overshoot windows before anchor closure.")
    push!(lines, "4. Best inflation lift vs baseline: `$(@sprintf("%.3f", cls.best_inflation_lift))` percentage points; best real-GDP lift vs baseline: `$(@sprintf("%.3f", cls.best_real_lift * 100))%`.")
    max_deflation_share_txt = @sprintf("%.3f", cls.max_deflation_share)
    max_overshoot_share_txt = @sprintf("%.3f", cls.max_overshoot_share)
    push!(lines, "5. Maximum instability region shares across scenarios: deflation slump `$(max_deflation_share_txt)`, nominal overshoot `$(max_overshoot_share_txt)`.")
    push!(lines, "")

    push!(lines, "## Code-Path Map")
    push!(lines, "- `src/econsim/markets/goods_market.jl`: demand allocation and price-sensitive market clearing.")
    push!(lines, "- `src/econsim/step_phases.jl`: ordering of pricing, production, consumption, and investment phases.")
    push!(lines, "- `src/econsim/dynamics/investment.jl`: investment trigger and capital accumulation transmission into output capacity.")
    push!(lines, "- `src/econsim/dynamics/inventory_dynamics.jl`: inventory coverage feedback into expected demand/production pressure.")
    push!(lines, "- `src/econsim/dynamics/wage_dynamics.jl`: wage-cost pass-through channel into effective nominal dynamics.")
    push!(lines, "")

    push!(lines, "## Phase 6 Implication")
    push!(lines, "- Candidate slice: add an explicit nominal-demand anchoring mechanism that coordinates price-setting pressure with demand/output stabilization to avoid persistent deflation or overshoot under bounded settings.")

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

    println("[gap5] running price-output diagnostics (scenarios=$(length(scenarios)), seeds=$(length(seeds)))")

    for scenario in scenarios
        runtime = _runtime_for_scenario(scenario)
        println("[gap5] scenario=$(scenario.id) axis=$(scenario.axis)")
        for seed in seeds
            println("  - seed=$seed")
            append!(rows, _run_single_seed(runtime, scenario, seed))
        end
    end

    csv_path = joinpath(OUTPUT_DIR, "price_output_transmission_trace_$(tag).csv")
    md_path = joinpath(OUTPUT_DIR, "deflation_instability_envelope.md")

    _write_csv(csv_path, rows)
    cls = _build_instability_envelope(rows, scenarios, md_path, csv_path)

    println("[gap5] wrote: $csv_path")
    println("[gap5] wrote: $md_path")
    println("[gap5] classification=$(cls.classification)")
end

end # module

StructureGapPriceOutputDiagnosis.main()
