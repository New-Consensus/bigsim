#!/usr/bin/env julia
"""
Evaluate anchor realism gate against simulation outputs across a seed batch.

Usage:
  julia --project=. scripts/realism_scorecard/evaluate_anchor_gate.jl
  julia --project=. scripts/realism_scorecard/evaluate_anchor_gate.jl --strict
  julia --project=. scripts/realism_scorecard/evaluate_anchor_gate.jl --tier calibration --output-dir PATH
"""

module AnchorGateEvaluator

using Dates
using JSON3
using Printf
using Random
using Statistics
using YAML

const ROOT_DIR = normpath(joinpath(@__DIR__, "..", ".."))

include(joinpath(ROOT_DIR, "src", "econsim", "EconSim.jl"))
using .EconSim
include(joinpath(@__DIR__, "hard_invariant_contract.jl"))
using .HardInvariantContract

const DEFAULT_ANCHOR_METRICS = joinpath(ROOT_DIR, "docs", "realism_scorecard", "data", "anchor_metrics.yaml")
const DEFAULT_SEED_POLICY = joinpath(ROOT_DIR, "docs", "realism_scorecard", "data", "seed_batch_policy.yaml")
const DEFAULT_OUTPUT_DIR = joinpath(ROOT_DIR, "docs", "realism_scorecard", "artifacts", "anchor_gate")
const DEFAULT_TIER = "calibration"

# 1986 scaling anchors for proxy conversion of aggregate totals to US-level units.
const US_POPULATION_1986 = 240_132_887.0
const REAL_TO_NOMINAL_1986_RATIO = 8832.6113 / 4579.6325
const HOURS_PER_MONTH = 173.33333333333334

const FIRM_SCALE_BASE_HOUSEHOLDS = 20_000
const FIRM_SCALE_BASE_FIRMS = 920

Base.@kwdef struct GateConfig
    anchor_metrics::String = DEFAULT_ANCHOR_METRICS
    seed_policy::String = DEFAULT_SEED_POLICY
    output_dir::String = DEFAULT_OUTPUT_DIR
    tier::String = DEFAULT_TIER
    strict::Bool = false
    help::Bool = false

    # Anchor contract windows assume 1985 lookback for 1986 YoY inflation metrics.
    reference_year::Int = 1986
    lookback_years::Int = 1

    # Phase-2 anchor policy: critical >= 80% (seed tier), non-critical >= 60%.
    noncritical_pass_fraction_min::Float64 = 0.60
end

scaled_default_firms(n_households::Int) = max(1, round(Int, n_households * FIRM_SCALE_BASE_FIRMS / FIRM_SCALE_BASE_HOUSEHOLDS))

function _print_usage()
    println("Evaluate anchor realism gate for calibration seed batch")
    println()
    println("Usage:")
    println("  julia --project=. scripts/realism_scorecard/evaluate_anchor_gate.jl")
    println("  julia --project=. scripts/realism_scorecard/evaluate_anchor_gate.jl --strict")
    println("  julia --project=. scripts/realism_scorecard/evaluate_anchor_gate.jl --tier calibration --output-dir PATH")
    println()
    println("Options:")
    println("  --anchor-metrics PATH          Anchor metrics YAML (default: docs/realism_scorecard/data/anchor_metrics.yaml)")
    println("  --seed-policy PATH             Seed policy YAML (default: docs/realism_scorecard/data/seed_batch_policy.yaml)")
    println("  --output-dir PATH              Output directory for gate artifacts")
    println("  --tier ID                      Seed policy tier id (default: calibration)")
    println("  --reference-year YYYY          Anchor reference year (default: 1986)")
    println("  --lookback-years N             Pre-anchor years retained for transforms (default: 1)")
    println("  --noncritical-pass-fraction X  Minimum pass fraction for P1/P2 metrics (default: 0.60)")
    println("  --strict                       Fail on unsupported mapping / missing required data")
    println("  --help, -h                     Show this message")
end

function _parse_args(args::Vector{String})::GateConfig
    anchor_metrics = DEFAULT_ANCHOR_METRICS
    seed_policy = DEFAULT_SEED_POLICY
    output_dir = DEFAULT_OUTPUT_DIR
    tier = DEFAULT_TIER
    strict = false
    help = false
    reference_year = 1986
    lookback_years = 1
    noncritical_pass_fraction_min = 0.60
    i = 1

    while i <= length(args)
        arg = args[i]
        if arg == "--anchor-metrics"
            i += 1
            i > length(args) && error("--anchor-metrics requires a path")
            anchor_metrics = abspath(args[i])
        elseif arg == "--seed-policy"
            i += 1
            i > length(args) && error("--seed-policy requires a path")
            seed_policy = abspath(args[i])
        elseif arg == "--output-dir"
            i += 1
            i > length(args) && error("--output-dir requires a path")
            output_dir = abspath(args[i])
        elseif arg == "--tier"
            i += 1
            i > length(args) && error("--tier requires a value")
            tier = lowercase(strip(args[i]))
        elseif arg == "--reference-year"
            i += 1
            i > length(args) && error("--reference-year requires a value")
            reference_year = parse(Int, args[i])
        elseif arg == "--lookback-years"
            i += 1
            i > length(args) && error("--lookback-years requires a value")
            lookback_years = parse(Int, args[i])
        elseif arg == "--noncritical-pass-fraction"
            i += 1
            i > length(args) && error("--noncritical-pass-fraction requires a value")
            noncritical_pass_fraction_min = parse(Float64, args[i])
        elseif arg == "--strict"
            strict = true
        elseif arg == "--help" || arg == "-h"
            help = true
        else
            error("Unknown argument: $arg")
        end
        i += 1
    end

    0.0 <= noncritical_pass_fraction_min <= 1.0 || error("--noncritical-pass-fraction must be in [0, 1]")
    lookback_years >= 0 || error("--lookback-years must be >= 0")

    return GateConfig(
        anchor_metrics = anchor_metrics,
        seed_policy = seed_policy,
        output_dir = output_dir,
        tier = tier,
        strict = strict,
        help = help,
        reference_year = reference_year,
        lookback_years = lookback_years,
        noncritical_pass_fraction_min = noncritical_pass_fraction_min,
    )
end

function _to_plain(value)
    if value isa AbstractDict
        return Dict{String, Any}(string(k) => _to_plain(v) for (k, v) in pairs(value))
    elseif value isa AbstractVector
        return [_to_plain(v) for v in value]
    else
        return value
    end
end

function _load_yaml(path::String)::Dict{String, Any}
    isfile(path) || error("File not found: $path")
    payload = YAML.load_file(path)
    payload isa AbstractDict || error("Expected dictionary YAML at $path")
    return _to_plain(payload)
end

function _load_anchor_metrics(path::String)::Vector{Dict{String, Any}}
    root = _load_yaml(path)
    items = get(root, "metrics", Any[])
    items isa AbstractVector || error("`metrics` must be an array in $path")

    metrics = Dict{String, Any}[]
    for raw in items
        raw isa AbstractDict || continue
        metric = Dict{String, Any}(string(k) => v for (k, v) in pairs(raw))
        metric_id = String(get(metric, "id", ""))
        isempty(metric_id) && error("Metric row missing `id` in $path")
        push!(metrics, metric)
    end

    isempty(metrics) && error("No anchor metrics found in $path")
    return metrics
end

function _normalize_seed_tier(raw::Dict{String, Any})
    tier_id = lowercase(String(get(raw, "id", "")))
    isempty(tier_id) && error("Seed policy tier is missing `id`")

    seeds_raw = get(raw, "seeds", Any[])
    seeds_raw isa AbstractVector || error("Tier `$tier_id` must provide array `seeds`")
    seeds = Int[parse(Int, string(v)) for v in seeds_raw]
    isempty(seeds) && error("Tier `$tier_id` has empty seed list")

    households = Int(get(raw, "households", 0))
    households > 0 || error("Tier `$tier_id` has invalid households value: $households")

    firms_raw = get(raw, "firms", "auto")
    firms = if firms_raw isa AbstractString
        lowercase(strip(String(firms_raw))) == "auto" ? nothing : parse(Int, String(firms_raw))
    elseif firms_raw isa Integer
        Int(firms_raw)
    else
        error("Tier `$tier_id` has unsupported firms value type $(typeof(firms_raw))")
    end

    years = Int(get(raw, "years", 40))
    years > 0 || error("Tier `$tier_id` has invalid years value: $years")

    warmup_months = Int(get(raw, "warmup_months", 0))
    warmup_months >= 0 || error("Tier `$tier_id` has invalid warmup_months value: $warmup_months")

    pass_fraction_min = Float64(get(raw, "pass_fraction_min", 0.8))
    0.0 <= pass_fraction_min <= 1.0 || error("Tier `$tier_id` has invalid pass_fraction_min: $pass_fraction_min")

    critical_metric_failures_allowed = Int(get(raw, "critical_metric_failures_allowed", 0))
    critical_metric_failures_allowed >= 0 || error("Tier `$tier_id` has invalid critical_metric_failures_allowed")

    return (
        id = tier_id,
        households = households,
        firms = firms,
        years = years,
        warmup_months = warmup_months,
        seeds = seeds,
        pass_fraction_min = pass_fraction_min,
        critical_metric_failures_allowed = critical_metric_failures_allowed,
    )
end

function _load_seed_policy(path::String, tier::String)
    root = _load_yaml(path)
    tiers_raw = get(root, "tiers", Any[])
    tiers_raw isa AbstractVector || error("`tiers` must be an array in $path")

    normalized = NamedTuple[]
    selected = nothing
    for raw in tiers_raw
        raw isa AbstractDict || continue
        tier_data = _normalize_seed_tier(Dict{String, Any}(string(k) => v for (k, v) in pairs(raw)))
        push!(normalized, tier_data)
        if tier_data.id == tier
            selected = tier_data
        end
    end

    isnothing(selected) && error("Tier `$tier` not found in $path")

    critical_metric_ids = Set{String}(String(v) for v in get(root, "critical_metric_ids", Any[]))
    hard_fail_conditions = Any[get(root, "hard_fail_conditions", Any[])...]

    return (
        tier = selected,
        critical_metric_ids = critical_metric_ids,
        hard_fail_conditions = hard_fail_conditions,
    )
end

function _build_runtime(households::Int, firms::Union{Nothing, Int})
    resolved_firms = isnothing(firms) ? scaled_default_firms(households) : firms

    return resolve_runtime_parameter_set(
        preset = active_baseline_preset(),
        parameters_path = default_parameters_yaml_path(),
        explicit_overrides = Dict(
            "economy" => Dict(
                "n_households" => households,
                "n_firms" => resolved_firms,
            ),
        ),
    )
end

function _month_rows(history::Vector{StepMetrics}, start_date::Date)
    rows = NamedTuple{(:date, :metrics), Tuple{Date, StepMetrics}}[]
    for (idx, metrics) in enumerate(history)
        push!(rows, (date = start_date + Month(idx - 1), metrics = metrics))
    end
    return rows
end

function _population_scale(params::EconomyParams)::Float64
    n = max(params.n_households, 1)
    return US_POPULATION_1986 / Float64(n)
end

function _history_series(simulator_metric::String, rows, params::EconomyParams)
    pop_scale = _population_scale(params)
    baseline_price = rows[1].metrics.avg_price
    baseline_price = baseline_price > 0 ? baseline_price : 1.0

    if simulator_metric == "history.unemployment_rate_u3"
        return [(date = row.date, value = row.metrics.unemployment_rate_u3 * 100.0) for row in rows]
    elseif simulator_metric == "history.unemployment_rate_u6"
        return [(date = row.date, value = row.metrics.unemployment_rate_u6 * 100.0) for row in rows]
    elseif simulator_metric == "history.labor_force_participation"
        return [(date = row.date, value = row.metrics.labor_force_participation * 100.0) for row in rows]
    elseif simulator_metric == "history.avg_wage"
        return [(date = row.date, value = row.metrics.avg_wage / HOURS_PER_MONTH) for row in rows]
    elseif simulator_metric == "history.government_debt_to_gdp"
        out = NamedTuple{(:date, :value), Tuple{Date, Float64}}[]
        for row in rows
            m = row.metrics
            m.gdp > 0 || continue
            push!(out, (date = row.date, value = m.government_debt / (m.gdp * 12.0)))
        end
        return out
    elseif simulator_metric == "history.active_firm_count"
        return [(date = row.date, value = row.metrics.active_firm_count * pop_scale / 1000.0) for row in rows]
    elseif simulator_metric == "history.homeownership_rate"
        return [(date = row.date, value = row.metrics.homeownership_rate * 100.0) for row in rows]
    elseif simulator_metric == "history.home_price_to_income"
        return [(date = row.date, value = row.metrics.home_price_to_income) for row in rows]
    elseif simulator_metric == "history.bank_loans"
        return [(date = row.date, value = row.metrics.bank_loans * pop_scale / 1_000_000_000.0) for row in rows]
    elseif simulator_metric == "history.gdp_nominal_proxy"
        return [(date = row.date, value = row.metrics.gdp * 12.0 * pop_scale / 1_000_000_000.0) for row in rows]
    elseif simulator_metric == "history.gdp_real_proxy"
        out = NamedTuple{(:date, :value), Tuple{Date, Float64}}[]
        for row in rows
            m = row.metrics
            nominal = m.gdp * 12.0 * pop_scale / 1_000_000_000.0
            price_ratio = m.avg_price / baseline_price
            price_ratio > 0 || continue
            real_proxy = nominal * REAL_TO_NOMINAL_1986_RATIO / price_ratio
            push!(out, (date = row.date, value = real_proxy))
        end
        return out
    elseif simulator_metric == "history.avg_price"
        return [(date = row.date, value = row.metrics.avg_price) for row in rows]
    end

    return nothing
end

function _compute_yoy_series(series)
    length(series) > 12 || return NamedTuple{(:date, :value), Tuple{Date, Float64}}[]
    by_date = Dict(row.date => row.value for row in series)
    out = NamedTuple{(:date, :value), Tuple{Date, Float64}}[]

    for row in series
        prev_date = row.date - Year(1)
        haskey(by_date, prev_date) || continue
        prev_val = by_date[prev_date]
        prev_val == 0.0 && continue
        push!(out, (date = row.date, value = ((row.value / prev_val) - 1.0) * 100.0))
    end

    return out
end

function _validate_transform_support(metric::Dict{String, Any})
    transform = get(metric, "transform", nothing)
    isnothing(transform) && return nothing

    transform isa AbstractDict || return "unsupported_transform_payload"
    transform_dict = Dict{String, Any}(string(k) => v for (k, v) in pairs(transform))
    ttype = lowercase(String(get(transform_dict, "type", "")))
    ttype == "affine" || return "unsupported_transform_type:$ttype"

    # Anchor contract currently uses affine transforms for source-side backcasts.
    return nothing
end

function _validate_ratio_components(metric::Dict{String, Any})
    source_id = String(get(metric, "source_id", ""))
    startswith(source_id, "derived.") || return nothing

    components = get(metric, "components", nothing)
    if isnothing(components)
        return nothing
    end

    components isa AbstractDict || return "invalid_components_payload"
    component_dict = Dict{String, Any}(string(k) => v for (k, v) in pairs(components))
    haskey(component_dict, "numerator_source_id") || return "missing_ratio_numerator_source_id"
    haskey(component_dict, "denominator_source_id") || return "missing_ratio_denominator_source_id"

    return nothing
end

function _resolve_series(metric::Dict{String, Any}, rows, params::EconomyParams)
    simulator_metric = String(get(metric, "simulator_metric", ""))
    isempty(simulator_metric) && return nothing, "missing_simulator_metric"

    if startswith(simulator_metric, "history.")
        series = _history_series(simulator_metric, rows, params)
        isnothing(series) && return nothing, "unsupported_simulator_mapping:$simulator_metric"
        return series, nothing
    end

    if simulator_metric == "derived.inflation_yoy_from_history_avg_price"
        price_series = _history_series("history.avg_price", rows, params)
        price_series isa AbstractVector || return nothing, "missing_price_series_for_inflation_transform"
        yoy = _compute_yoy_series(price_series)
        return yoy, nothing
    end

    return nothing, "unsupported_simulator_mapping:$simulator_metric"
end

function _windowed(series, metric::Dict{String, Any})
    if isempty(series)
        return series
    end

    window = get(metric, "window", nothing)
    if !(window isa AbstractDict)
        return series
    end

    window_dict = Dict{String, Any}(string(k) => v for (k, v) in pairs(window))
    start_date = haskey(window_dict, "start") ? Date(String(window_dict["start"])) : first(series).date
    end_date = haskey(window_dict, "end") ? Date(String(window_dict["end"])) : last(series).date
    return [row for row in series if start_date <= row.date <= end_date]
end

function _compute_observed(windowed, metric::Dict{String, Any})
    if haskey(metric, "aggregation")
        aggregation = lowercase(String(metric["aggregation"]))
        values = [row.value for row in windowed]
        aggregation in ("annual_mean", "mean") && return mean(values), nothing
        aggregation == "last" && return last(values), nothing
        aggregation == "max" && return maximum(values), nothing
        aggregation == "min" && return minimum(values), nothing
        return nothing, "unsupported_aggregation:$aggregation"
    end

    if haskey(metric, "statistic")
        statistic = lowercase(String(metric["statistic"]))
        values = [row.value for row in windowed]
        statistic == "yoy_mean" && return mean(values), nothing
        statistic == "yoy_std" && return (length(values) > 1 ? std(values) : 0.0), nothing
        return nothing, "unsupported_statistic:$statistic"
    end

    return nothing, "missing_aggregation_or_statistic"
end

function _distance_to_band(observed::Float64, min_val, max_val)
    if min_val === nothing || max_val === nothing
        return nothing
    end
    observed < min_val && return observed - min_val
    observed > max_val && return observed - max_val
    return 0.0
end

function _evaluate_metric(metric::Dict{String, Any}, rows, params::EconomyParams)
    metric_id = String(get(metric, "id", "unknown"))

    transform_issue = _validate_transform_support(metric)
    transform_issue !== nothing && return Dict(
        "id" => metric_id,
        "status" => "error",
        "error" => transform_issue,
    )

    ratio_issue = _validate_ratio_components(metric)
    ratio_issue !== nothing && return Dict(
        "id" => metric_id,
        "status" => "error",
        "error" => ratio_issue,
    )

    series, series_error = _resolve_series(metric, rows, params)
    series_error !== nothing && return Dict(
        "id" => metric_id,
        "status" => "error",
        "error" => series_error,
    )

    series isa AbstractVector || return Dict(
        "id" => metric_id,
        "status" => "error",
        "error" => "series_resolution_failed",
    )

    isempty(series) && return Dict(
        "id" => metric_id,
        "status" => "window_empty",
        "observed_value" => nothing,
    )

    windowed = _windowed(series, metric)
    isempty(windowed) && return Dict(
        "id" => metric_id,
        "status" => "window_empty",
        "observed_value" => nothing,
    )

    observed, observed_error = _compute_observed(windowed, metric)
    observed_error !== nothing && return Dict(
        "id" => metric_id,
        "status" => "error",
        "error" => observed_error,
    )

    target = get(metric, "target_value", nothing)
    min_val = get(metric, "acceptable_min", nothing)
    max_val = get(metric, "acceptable_max", nothing)

    pass = if min_val !== nothing && max_val !== nothing
        min_val <= observed <= max_val
    else
        nothing
    end

    deviation = _distance_to_band(observed, min_val, max_val)

    return Dict(
        "id" => metric_id,
        "label" => get(metric, "label", metric_id),
        "severity" => get(metric, "severity", "P2"),
        "simulator_metric" => get(metric, "simulator_metric", nothing),
        "source_id" => get(metric, "source_id", nothing),
        "units" => get(metric, "units", nothing),
        "target_value" => target,
        "acceptable_min" => min_val,
        "acceptable_max" => max_val,
        "observed_value" => observed,
        "deviation_from_band" => deviation,
        "pass" => pass,
        "status" => "ok",
    )
end

function _collect_strict_errors!(strict_errors::Vector{String}, seed::Int, row::Dict{String, Any})
    status = String(get(row, "status", ""))
    if status == "ok"
        return
    end

    metric_id = String(get(row, "id", "unknown"))
    detail = haskey(row, "error") ? String(row["error"]) : status
    push!(strict_errors, "seed=$seed metric=$metric_id: $detail")
end

function _seed_metric_summary(metric_rows::Vector{Dict{String, Any}})
    ok_rows = [row for row in metric_rows if get(row, "status", "") == "ok"]
    pass_count = count(row -> get(row, "pass", false) == true, ok_rows)

    return Dict(
        "pass_count" => pass_count,
        "metric_count" => length(metric_rows),
        "evaluated_metric_count" => length(ok_rows),
    )
end

function _run_seed(seed::Int, runtime, metrics::Vector{Dict{String, Any}}, tier, cfg::GateConfig, hard_fail_conditions, strict_errors::Vector{String})
    Random.seed!(seed)

    n_steps = tier.years * 12
    history, _economy = run_simulation_with_economy(
        runtime.params,
        n_steps;
        init_mode = :scratch,
        seed = seed,
        warmup_months = tier.warmup_months,
        runtime.step_kwargs...,
    )

    start_date = Date(cfg.reference_year - cfg.lookback_years, 1, 1)
    rows = _month_rows(history, start_date)

    metric_rows = Dict{String, Any}[]
    for metric in metrics
        result = _evaluate_metric(metric, rows, runtime.params)
        push!(metric_rows, result)
        cfg.strict && _collect_strict_errors!(strict_errors, seed, result)
    end

    hard_invariant_results = evaluate_hard_invariants(
        rows,
        hard_fail_conditions,
        strict_errors = strict_errors,
        strict = cfg.strict,
        seed = seed,
    )
    triggered_hard_fails = String[
        String(get(result, "condition_id", ""))
        for result in hard_invariant_results
        if get(result, "triggered", false) == true
    ]
    triggered_hard_invariants = String[
        String(get(result, "invariant_id", ""))
        for result in hard_invariant_results
        if get(result, "triggered", false) == true
    ]

    seed_summary = _seed_metric_summary(metric_rows)

    return Dict(
        "seed" => seed,
        "n_steps" => n_steps,
        "start_date" => string(start_date),
        "end_date" => string(start_date + Month(n_steps - 1)),
        "hard_fail_triggered" => !isempty(triggered_hard_fails),
        "hard_fail_ids" => triggered_hard_fails,
        "hard_invariant_triggered" => !isempty(triggered_hard_invariants),
        "hard_invariant_ids" => triggered_hard_invariants,
        "hard_invariant_results" => hard_invariant_results,
        "metrics" => metric_rows,
        "summary" => seed_summary,
    )
end

function _metric_threshold(metric_row::Dict{String, Any}, policy, cfg::GateConfig)
    metric_id = String(get(metric_row, "id", "unknown"))
    severity = uppercase(String(get(metric_row, "severity", "P2")))
    critical = severity == "P0" || (metric_id in policy.critical_metric_ids)
    threshold = critical ? policy.tier.pass_fraction_min : cfg.noncritical_pass_fraction_min
    return critical, threshold
end

function _aggregate_metrics(seed_results::Vector{Dict{String, Any}}, policy, cfg::GateConfig)
    template_rows = Dict{String, Any}[]
    for seed_row in seed_results
        metrics = get(seed_row, "metrics", Any[])
        for metric in metrics
            metric isa AbstractDict || continue
            push!(template_rows, Dict{String, Any}(string(k) => v for (k, v) in pairs(metric)))
        end
        !isempty(template_rows) && break
    end

    by_metric = Dict{String, Dict{String, Any}}()
    for template in template_rows
        metric_id = String(get(template, "id", "unknown"))
        haskey(by_metric, metric_id) && continue
        by_metric[metric_id] = template
    end

    aggregate_rows = Dict{String, Any}[]

    for metric_id in sort!(collect(keys(by_metric)))
        pass_count = 0
        fail_count = 0
        error_count = 0
        evaluated_seeds = 0

        for seed_row in seed_results
            metric_rows = get(seed_row, "metrics", Any[])
            match = nothing
            for row in metric_rows
                if String(get(row, "id", "")) == metric_id
                    match = row
                    break
                end
            end

            if isnothing(match)
                continue
            end

            status = String(get(match, "status", ""))
            if status == "ok"
                evaluated_seeds += 1
                if get(match, "pass", false) == true
                    pass_count += 1
                else
                    fail_count += 1
                end
            else
                error_count += 1
            end
        end

        pass_fraction = evaluated_seeds > 0 ? pass_count / evaluated_seeds : 0.0
        template = by_metric[metric_id]
        critical, threshold = _metric_threshold(template, policy, cfg)

        push!(aggregate_rows, Dict(
            "id" => metric_id,
            "label" => get(template, "label", metric_id),
            "severity" => get(template, "severity", "P2"),
            "critical" => critical,
            "required_pass_fraction" => threshold,
            "pass_fraction" => pass_fraction,
            "pass_count" => pass_count,
            "fail_count" => fail_count,
            "error_count" => error_count,
            "evaluated_seed_count" => evaluated_seeds,
            "seed_count" => length(seed_results),
            "threshold_passed" => pass_fraction >= threshold,
        ))
    end

    return aggregate_rows
end

function _overall_verdict(seed_results::Vector{Dict{String, Any}}, metric_summary::Vector{Dict{String, Any}}, policy, strict_errors::Vector{String})
    hard_fail_seed_count = count(row -> get(row, "hard_fail_triggered", false) == true, seed_results)

    critical_failures = count(row -> get(row, "critical", false) == true && get(row, "threshold_passed", false) == false, metric_summary)
    noncritical_failures = count(row -> get(row, "critical", false) == false && get(row, "threshold_passed", false) == false, metric_summary)

    critical_ok = critical_failures <= policy.tier.critical_metric_failures_allowed
    noncritical_ok = noncritical_failures == 0
    hard_ok = hard_fail_seed_count == 0
    strict_ok = isempty(strict_errors)

    verdict = if strict_ok && hard_ok && critical_ok && noncritical_ok
        "PASS"
    elseif strict_ok && hard_ok && critical_ok
        "PASS_WITH_WARNINGS"
    else
        "FAIL"
    end

    return Dict(
        "verdict" => verdict,
        "hard_fail_seed_count" => hard_fail_seed_count,
        "critical_metric_failures" => critical_failures,
        "noncritical_metric_failures" => noncritical_failures,
        "strict_error_count" => length(strict_errors),
        "strict_ok" => strict_ok,
        "critical_ok" => critical_ok,
        "noncritical_ok" => noncritical_ok,
        "hard_fail_ok" => hard_ok,
    )
end

function _csv_escape(value)::String
    if value === nothing
        return ""
    end

    text = string(value)
    if occursin(',', text) || occursin('"', text) || occursin('\n', text)
        text = replace(text, '"' => "\"\"")
        return '"' * text * '"'
    end
    return text
end

function _write_results_csv(path::String, seed_results::Vector{Dict{String, Any}})
    headers = [
        "seed",
        "hard_fail_triggered",
        "hard_invariant_triggered",
        "hard_invariant_ids",
        "metric_id",
        "label",
        "severity",
        "simulator_metric",
        "status",
        "pass",
        "observed_value",
        "target_value",
        "acceptable_min",
        "acceptable_max",
        "deviation_from_band",
    ]

    open(path, "w") do io
        println(io, join(headers, ","))

        for seed_row in seed_results
            seed = get(seed_row, "seed", "")
            hard_fail = get(seed_row, "hard_fail_triggered", false)
            hard_invariant = get(seed_row, "hard_invariant_triggered", false)
            hard_invariant_ids = join((String(v) for v in get(seed_row, "hard_invariant_ids", Any[])), ",")
            metric_rows = get(seed_row, "metrics", Any[])
            for metric in metric_rows
                row = [
                    _csv_escape(seed),
                    _csv_escape(hard_fail),
                    _csv_escape(hard_invariant),
                    _csv_escape(hard_invariant_ids),
                    _csv_escape(get(metric, "id", "")),
                    _csv_escape(get(metric, "label", "")),
                    _csv_escape(get(metric, "severity", "")),
                    _csv_escape(get(metric, "simulator_metric", "")),
                    _csv_escape(get(metric, "status", "")),
                    _csv_escape(get(metric, "pass", "")),
                    _csv_escape(get(metric, "observed_value", "")),
                    _csv_escape(get(metric, "target_value", "")),
                    _csv_escape(get(metric, "acceptable_min", "")),
                    _csv_escape(get(metric, "acceptable_max", "")),
                    _csv_escape(get(metric, "deviation_from_band", "")),
                ]
                println(io, join(row, ","))
            end
        end
    end
end

function _write_summary_md(
    path::String,
    cfg::GateConfig,
    policy,
    seed_results::Vector{Dict{String, Any}},
    metric_summary::Vector{Dict{String, Any}},
    verdict::Dict{String, Any},
    strict_errors::Vector{String},
)
    lines = String[]

    push!(lines, "# Anchor Gate Summary")
    push!(lines, "")
    push!(lines, "Generated: $(Dates.format(now(UTC), dateformat"yyyy-mm-ddTHH:MM:SS"))Z")
    push!(lines, "")

    push!(lines, "## Configuration")
    push!(lines, "- Tier: `$(policy.tier.id)`")
    push!(lines, "- Scale: `$(policy.tier.households)` households, `$(isnothing(policy.tier.firms) ? "auto" : string(policy.tier.firms))` firms")
    push!(lines, "- Seeds: `$(join(policy.tier.seeds, ", "))`")
    push!(lines, "- Horizon: `$(policy.tier.years)` years (`$(policy.tier.years * 12)` months), warmup `$(policy.tier.warmup_months)` months")
    push!(lines, "- Reference year: `$(cfg.reference_year)` (lookback years: `$(cfg.lookback_years)`)")
    push!(lines, "- Strict mode: `$(cfg.strict)`")
    push!(lines, "")

    push!(lines, "## Verdict")
    push!(lines, "- Gate verdict: **$(verdict["verdict"])**")
    push!(lines, "- Hard-fail seeds: `$(verdict["hard_fail_seed_count"])`")
    push!(lines, "- Critical metrics below threshold: `$(verdict["critical_metric_failures"])`")
    push!(lines, "- Non-critical metrics below threshold: `$(verdict["noncritical_metric_failures"])`")
    push!(lines, "- Strict errors: `$(verdict["strict_error_count"])`")
    push!(lines, "")

    push!(lines, "## Per-Seed Results")
    push!(lines, "| seed | metric_pass | metric_total | hard_fail | hard_fail_ids | hard_invariant_ids |")
    push!(lines, "|---:|---:|---:|---|---|---|")
    for seed_row in seed_results
        seed = get(seed_row, "seed", "")
        summary = get(seed_row, "summary", Dict{String, Any}())
        pass_count = get(summary, "pass_count", 0)
        total_metrics = get(summary, "metric_count", 0)
        hard_fail = get(seed_row, "hard_fail_triggered", false)
        hard_ids = join((String(v) for v in get(seed_row, "hard_fail_ids", Any[])), ", ")
        hard_invariant_ids = join((String(v) for v in get(seed_row, "hard_invariant_ids", Any[])), ", ")
        push!(lines, "| $seed | $pass_count | $total_metrics | $(hard_fail ? "YES" : "NO") | $(isempty(hard_ids) ? "-" : hard_ids) | $(isempty(hard_invariant_ids) ? "-" : hard_invariant_ids) |")
    end
    push!(lines, "")

    push!(lines, "## Metric Pass Fractions")
    push!(lines, "| metric_id | severity | critical | pass_count | seed_count | pass_fraction | required | threshold_passed |")
    push!(lines, "|---|---|---|---:|---:|---:|---:|---|")
    for row in sort(metric_summary; by = r -> String(get(r, "id", "")))
        push!(lines,
            "| $(row["id"]) | $(row["severity"]) | $(row["critical"] ? "YES" : "NO") | " *
            "$(row["pass_count"]) | $(row["seed_count"]) | $(@sprintf("%.3f", row["pass_fraction"])) | " *
            "$(@sprintf("%.3f", row["required_pass_fraction"])) | $(row["threshold_passed"] ? "PASS" : "FAIL") |"
        )
    end
    push!(lines, "")

    if !isempty(strict_errors)
        push!(lines, "## Strict Errors")
        for err in strict_errors
            push!(lines, "- $err")
        end
        push!(lines, "")
    end

    write(path, join(lines, "\n"))
end

function run_gate(cfg::GateConfig)
    metrics = _load_anchor_metrics(cfg.anchor_metrics)
    policy = _load_seed_policy(cfg.seed_policy, cfg.tier)
    contract_validation_errors = validate_hard_invariant_contract(policy.hard_fail_conditions)

    runtime = _build_runtime(policy.tier.households, policy.tier.firms)

    strict_errors = String[]
    append!(strict_errors, contract_validation_errors)
    seed_results = Dict{String, Any}[]

    for seed in policy.tier.seeds
        @info "Evaluating anchor gate seed $seed"
        push!(seed_results, _run_seed(
            seed,
            runtime,
            metrics,
            policy.tier,
            cfg,
            policy.hard_fail_conditions,
            strict_errors,
        ))
    end

    metric_summary = _aggregate_metrics(seed_results, policy, cfg)
    verdict = _overall_verdict(seed_results, metric_summary, policy, strict_errors)

    mkpath(cfg.output_dir)
    json_path = joinpath(cfg.output_dir, "anchor_gate_results.json")
    csv_path = joinpath(cfg.output_dir, "anchor_gate_results.csv")
    summary_path = joinpath(cfg.output_dir, "anchor_gate_summary.md")

    payload = Dict(
        "generated_at" => string(now(UTC)),
        "schema_version" => "anchor-gate-v1",
        "config" => Dict(
            "anchor_metrics" => cfg.anchor_metrics,
            "seed_policy" => cfg.seed_policy,
            "tier" => cfg.tier,
            "strict" => cfg.strict,
            "reference_year" => cfg.reference_year,
            "lookback_years" => cfg.lookback_years,
            "noncritical_pass_fraction_min" => cfg.noncritical_pass_fraction_min,
            "runtime_preset" => runtime.applied_preset,
            "runtime_parameters_path" => runtime.parameters_path,
            "n_households" => runtime.params.n_households,
            "n_firms" => runtime.params.n_firms,
        ),
        "policy" => Dict(
            "tier" => Dict(
                "id" => policy.tier.id,
                "households" => policy.tier.households,
                "firms" => policy.tier.firms,
                "years" => policy.tier.years,
                "warmup_months" => policy.tier.warmup_months,
                "seeds" => policy.tier.seeds,
                "pass_fraction_min" => policy.tier.pass_fraction_min,
                "critical_metric_failures_allowed" => policy.tier.critical_metric_failures_allowed,
            ),
            "critical_metric_ids" => collect(policy.critical_metric_ids),
            "hard_fail_condition_count" => length(policy.hard_fail_conditions),
            "hard_invariant_ids" => unique(filter(x -> !isnothing(x), [
                resolve_condition_to_invariant_id(Dict{String, Any}(string(k) => v for (k, v) in pairs(condition_raw)))
                for condition_raw in policy.hard_fail_conditions
                if condition_raw isa AbstractDict
            ])),
            "hard_invariant_validation_error_count" => length(contract_validation_errors),
            "hard_invariant_validation_errors" => contract_validation_errors,
        ),
        "verdict" => verdict,
        "strict_errors" => strict_errors,
        "metric_summary" => metric_summary,
        "seed_results" => seed_results,
    )

    write(json_path, JSON3.write(payload))
    _write_results_csv(csv_path, seed_results)
    _write_summary_md(summary_path, cfg, policy, seed_results, metric_summary, verdict, strict_errors)

    @info "Wrote JSON results: $json_path"
    @info "Wrote CSV results: $csv_path"
    @info "Wrote markdown summary: $summary_path"

    println("Anchor gate evaluation complete: $(verdict["verdict"]).")

    if cfg.strict && !isempty(strict_errors)
        error("Strict mode failed: $(length(strict_errors)) unsupported mapping/data issue(s) detected")
    end

    return payload
end

function main(args::Vector{String} = ARGS)
    cfg = _parse_args(args)
    if cfg.help
        _print_usage()
        return
    end

    run_gate(cfg)
end

if abspath(PROGRAM_FILE) == @__FILE__
    main()
end

end # module AnchorGateEvaluator
