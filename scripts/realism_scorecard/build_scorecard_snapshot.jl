#!/usr/bin/env julia
"""
Build historical scorecard snapshots from fetched source artifacts.

Usage:
  julia --project=. scripts/realism_scorecard/build_scorecard_snapshot.jl
  julia --project=. scripts/realism_scorecard/build_scorecard_snapshot.jl --strict
  julia --project=. scripts/realism_scorecard/build_scorecard_snapshot.jl --input-dir PATH --output-dir PATH
"""

module ScorecardSnapshotBuilder

using Dates
using JSON3
using Statistics
using YAML

include(joinpath(@__DIR__, "hard_invariant_contract.jl"))
using .HardInvariantContract

const ROOT_DIR = normpath(joinpath(@__DIR__, "..", ".."))
const DEFAULT_SOURCE_MAP = joinpath(ROOT_DIR, "docs", "realism_scorecard", "data", "source_map.yaml")
const DEFAULT_ANCHOR_METRICS = joinpath(ROOT_DIR, "docs", "realism_scorecard", "data", "anchor_metrics.yaml")
const DEFAULT_PATH_METRICS = joinpath(ROOT_DIR, "docs", "realism_scorecard", "data", "path_metrics.yaml")
const DEFAULT_INPUT_DIR = joinpath(ROOT_DIR, "docs", "realism_scorecard", "artifacts", "historical_sources", "normalized")
const DEFAULT_OUTPUT_DIR = joinpath(ROOT_DIR, "docs", "realism_scorecard", "artifacts", "scorecard_snapshots")

Base.@kwdef struct SnapshotConfig
    source_map::String = DEFAULT_SOURCE_MAP
    anchor_metrics::String = DEFAULT_ANCHOR_METRICS
    path_metrics::String = DEFAULT_PATH_METRICS
    input_dir::String = DEFAULT_INPUT_DIR
    output_dir::String = DEFAULT_OUTPUT_DIR
    strict::Bool = false
    help::Bool = false
end

function _print_usage()
    println("Build realism scorecard snapshots from source artifacts")
    println()
    println("Usage:")
    println("  julia --project=. scripts/realism_scorecard/build_scorecard_snapshot.jl")
    println("  julia --project=. scripts/realism_scorecard/build_scorecard_snapshot.jl --strict")
    println("  julia --project=. scripts/realism_scorecard/build_scorecard_snapshot.jl --input-dir PATH --output-dir PATH")
end

function _parse_args(args::Vector{String})::SnapshotConfig
    source_map = DEFAULT_SOURCE_MAP
    anchor_metrics = DEFAULT_ANCHOR_METRICS
    path_metrics = DEFAULT_PATH_METRICS
    input_dir = DEFAULT_INPUT_DIR
    output_dir = DEFAULT_OUTPUT_DIR
    strict = false
    help = false
    i = 1
    while i <= length(args)
        arg = args[i]
        if arg == "--source-map"
            i += 1
            i > length(args) && error("--source-map requires a path")
            source_map = abspath(args[i])
        elseif arg == "--anchor-metrics"
            i += 1
            i > length(args) && error("--anchor-metrics requires a path")
            anchor_metrics = abspath(args[i])
        elseif arg == "--path-metrics"
            i += 1
            i > length(args) && error("--path-metrics requires a path")
            path_metrics = abspath(args[i])
        elseif arg == "--input-dir"
            i += 1
            i > length(args) && error("--input-dir requires a path")
            input_dir = abspath(args[i])
        elseif arg == "--output-dir"
            i += 1
            i > length(args) && error("--output-dir requires a path")
            output_dir = abspath(args[i])
        elseif arg == "--strict"
            strict = true
        elseif arg == "--help" || arg == "-h"
            help = true
        else
            error("Unknown argument: $arg")
        end
        i += 1
    end
    return SnapshotConfig(;
        source_map = source_map,
        anchor_metrics = anchor_metrics,
        path_metrics = path_metrics,
        input_dir = input_dir,
        output_dir = output_dir,
        strict = strict,
        help = help,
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

function _sanitize_id(id::String)::String
    return replace(id, "." => "__")
end

function _load_yaml(path::String)::Dict{String, Any}
    isfile(path) || error("File not found: $path")
    return _to_plain(YAML.load_file(path))
end

function _load_source_map(path::String)::Dict{String, Dict{String, Any}}
    root = _load_yaml(path)
    items = get(root, "sources", Any[])
    out = Dict{String, Dict{String, Any}}()
    for item in items
        item isa AbstractDict || continue
        row = Dict{String, Any}(string(k) => v for (k, v) in pairs(item))
        id = String(get(row, "id", ""))
        isempty(id) && continue
        out[id] = row
    end
    return out
end

function _load_series(source_id::String, input_dir::String)::Vector{NamedTuple{(:date, :value), Tuple{Date, Float64}}}
    path = joinpath(input_dir, "$(_sanitize_id(source_id)).json")
    isfile(path) || error("Missing normalized source artifact for `$source_id` at $path")
    payload = _to_plain(JSON3.read(read(path, String)))
    observations = get(payload, "observations", Any[])
    rows = NamedTuple{(:date, :value), Tuple{Date, Float64}}[]
    for obs in observations
        obs isa AbstractDict || continue
        try
            date_val = Date(String(obs["date"]))
            value_val = Float64(obs["value"])
            push!(rows, (date = date_val, value = value_val))
        catch
            # Skip malformed observations.
        end
    end
    sort!(rows, by = row -> row.date)
    return rows
end

function _windowed(series, metric::Dict{String, Any})
    window = get(metric, "window", Dict{String, Any}())
    start_date = haskey(window, "start") ? Date(String(window["start"])) : first(series).date
    end_date = haskey(window, "end") ? Date(String(window["end"])) : last(series).date
    return [row for row in series if start_date <= row.date <= end_date]
end

function _source_frequency(source_meta::Dict{String, Any})::String
    return lowercase(String(get(source_meta, "frequency", "monthly")))
end

function _periods_per_year(freq::String)::Int
    freq == "monthly" && return 12
    freq == "quarterly" && return 4
    freq == "weekly" && return 52
    freq == "annual" && return 1
    return 1
end

function _annualized_growth_values(values::Vector{Float64}, freq::String)::Vector{Float64}
    length(values) > 1 || return Float64[]
    raw_growth = Float64[]
    for i in 2:length(values)
        prev = values[i - 1]
        prev == 0.0 && continue
        push!(raw_growth, (values[i] / prev) - 1.0)
    end
    isempty(raw_growth) && return Float64[]
    ppy = _periods_per_year(freq)
    return [(((1.0 + g)^ppy) - 1.0) * 100.0 for g in raw_growth]
end

function _compute_slope_annualized(values::Vector{Float64}, freq::String)::Union{Nothing, Float64}
    n = length(values)
    n > 1 || return nothing
    ppy = _periods_per_year(freq)
    t = [Float64(i - 1) / ppy for i in 1:n]
    mean_t = mean(t)
    mean_v = mean(values)
    var_t = sum((ti - mean_t)^2 for ti in t)
    var_t > 0.0 || return nothing
    cov_tv = sum((t[i] - mean_t) * (values[i] - mean_v) for i in 1:n)
    return cov_tv / var_t
end

function _compute_drawdown_max_pct(values::Vector{Float64})::Union{Nothing, Float64}
    isempty(values) && return nothing
    peak = values[1]
    max_drawdown = 0.0
    for v in values
        peak = max(peak, v)
        peak <= 0.0 && continue
        drawdown = ((peak - v) / peak) * 100.0
        max_drawdown = max(max_drawdown, drawdown)
    end
    return max_drawdown
end

function _compute_stat(values::Vector{Float64}, stat::String; freq::String = "monthly")::Union{Nothing, Float64}
    isempty(values) && return nothing
    stat == "mean" && return mean(values)
    stat == "max" && return maximum(values)
    stat == "min" && return minimum(values)
    stat == "last" && return last(values)
    stat == "std" && return length(values) > 1 ? std(values) : 0.0
    if startswith(stat, "percentile_")
        pct_str = replace(stat, "percentile_" => "")
        p = try
            parse(Float64, pct_str)
        catch
            return nothing
        end
        (0.0 <= p <= 100.0) || return nothing
        return quantile(values, p / 100.0)
    end
    stat == "slope_annualized" && return _compute_slope_annualized(values, freq)
    stat == "drawdown_max_pct" && return _compute_drawdown_max_pct(values)
    if stat == "growth_annualized_mean"
        annualized = _annualized_growth_values(values, freq)
        isempty(annualized) && return nothing
        return mean(annualized)
    end
    if stat == "growth_annualized_std"
        annualized = _annualized_growth_values(values, freq)
        isempty(annualized) && return nothing
        return length(annualized) > 1 ? std(annualized) : 0.0
    end
    return nothing
end

function _compute_yoy_values(series)::Vector{Float64}
    length(series) > 12 || return Float64[]
    index_by_date = Dict(row.date => row.value for row in series)
    yoy_values = Float64[]
    for row in series
        prev_date = row.date - Year(1)
        haskey(index_by_date, prev_date) || continue
        prev = index_by_date[prev_date]
        prev == 0.0 && continue
        push!(yoy_values, ((row.value / prev) - 1.0) * 100.0)
    end
    return yoy_values
end

function _compute_yoy_stat(series, stat::String)::Union{Nothing, Float64}
    yoy_values = _compute_yoy_values(series)
    (yoy_values isa Vector{Float64} && !isempty(yoy_values)) || return nothing
    stat == "yoy_mean" && return mean(yoy_values)
    stat == "yoy_std" && return (length(yoy_values) > 1 ? std(yoy_values) : 0.0)
    return nothing
end

function _build_derived_ratio(metric::Dict{String, Any}, input_dir::String)
    components = get(metric, "components", Dict{String, Any}())
    formula_type = lowercase(String(get(components, "formula_type", "ratio")))
    if formula_type == "base_plus_ratio"
        base_id = String(get(components, "base_source_id", ""))
        num_id = String(get(components, "numerator_source_id", ""))
        den_id = String(get(components, "denominator_source_id", ""))
        isempty(base_id) && error("Derived metric missing base source")
        isempty(num_id) && error("Derived metric missing numerator source")
        isempty(den_id) && error("Derived metric missing denominator source")

        base_scale = Float64(get(components, "base_scale", 1.0))
        numerator_scale = Float64(get(components, "numerator_scale", 1.0))
        denominator_scale = Float64(get(components, "denominator_scale", 1.0))
        ratio_scale = Float64(get(components, "ratio_scale", 1.0))
        denominator_scale == 0.0 && error("Derived metric denominator_scale cannot be zero")

        base = _load_series(base_id, input_dir)
        numerator = _load_series(num_id, input_dir)
        denominator = _load_series(den_id, input_dir)
        base_by_date = Dict(row.date => row.value for row in base)
        den_by_date = Dict(row.date => row.value for row in denominator)

        out = NamedTuple{(:date, :value), Tuple{Date, Float64}}[]
        for row in numerator
            haskey(base_by_date, row.date) || continue
            haskey(den_by_date, row.date) || continue
            den_val = den_by_date[row.date]
            den_val == 0.0 && continue

            base_term = base_by_date[row.date] * base_scale
            ratio_term = ((row.value * numerator_scale) / (den_val * denominator_scale)) * ratio_scale
            push!(out, (date = row.date, value = base_term + ratio_term))
        end
        return out
    end

    formula_type == "ratio" || error("Unsupported derived formula_type `$formula_type`")
    num_id = String(get(components, "numerator_source_id", ""))
    den_id = String(get(components, "denominator_source_id", ""))
    isempty(num_id) && error("Derived metric missing numerator source")
    isempty(den_id) && error("Derived metric missing denominator source")
    numerator_scale = Float64(get(components, "numerator_scale", 1.0))
    denominator_scale = Float64(get(components, "denominator_scale", 1.0))
    denominator_scale == 0.0 && error("Derived metric denominator_scale cannot be zero")

    numerator = _load_series(num_id, input_dir)
    denominator = _load_series(den_id, input_dir)
    den_by_date = Dict(row.date => row.value for row in denominator)

    out = NamedTuple{(:date, :value), Tuple{Date, Float64}}[]
    for row in numerator
        haskey(den_by_date, row.date) || continue
        den_val = den_by_date[row.date]
        den_val == 0.0 && continue
        scaled_num = row.value * numerator_scale
        scaled_den = den_val * denominator_scale
        scaled_den == 0.0 && continue
        push!(out, (date = row.date, value = scaled_num / scaled_den))
    end
    return out
end

function _infer_frequency_from_series(series)::String
    length(series) <= 1 && return "annual"
    day_diffs = Int[]
    for i in 2:length(series)
        push!(day_diffs, Dates.value(series[i].date - series[i - 1].date))
    end
    isempty(day_diffs) && return "annual"
    med = median(day_diffs)
    med <= 10 && return "weekly"
    med <= 45 && return "monthly"
    med <= 120 && return "quarterly"
    return "annual"
end

function _expected_observation_count(start_date::Date, end_date::Date, freq::String)::Int
    end_date < start_date && return 0
    if freq == "monthly"
        return (year(end_date) - year(start_date)) * 12 + (month(end_date) - month(start_date)) + 1
    elseif freq == "quarterly"
        q_start = (month(start_date) - 1) ÷ 3
        q_end = (month(end_date) - 1) ÷ 3
        return (year(end_date) - year(start_date)) * 4 + (q_end - q_start) + 1
    elseif freq == "weekly"
        return max(1, Int(floor((Dates.value(end_date - start_date) + 1) / 7)))
    elseif freq == "annual"
        return year(end_date) - year(start_date) + 1
    end
    return 0
end

function _coverage_ratio(windowed, metric::Dict{String, Any}, freq::String)::Union{Nothing, Float64}
    window = get(metric, "window", nothing)
    window isa AbstractDict || return nothing
    start_raw = get(window, "start", nothing)
    end_raw = get(window, "end", nothing)
    (start_raw === nothing || end_raw === nothing) && return nothing
    start_date = Date(String(start_raw))
    end_date = Date(String(end_raw))
    expected = _expected_observation_count(start_date, end_date, freq)
    expected > 0 || return nothing
    return min(1.0, length(windowed) / expected)
end

function _resolve_metric_series(metric::Dict{String, Any}, input_dir::String)
    source_id = String(get(metric, "source_id", ""))
    isempty(source_id) && error("Metric missing source_id: $(get(metric, "id", "unknown"))")
    base_series = if startswith(source_id, "derived.")
        _build_derived_ratio(metric, input_dir)
    else
        _load_series(source_id, input_dir)
    end

    transform = get(metric, "transform", nothing)
    if transform isa AbstractDict
        tdict = Dict{String, Any}(string(k) => v for (k, v) in pairs(transform))
        ttype = lowercase(String(get(tdict, "type", "")))
        if ttype == "affine"
            scale = Float64(get(tdict, "scale", 1.0))
            offset = Float64(get(tdict, "offset", 0.0))
            return [(date = row.date, value = row.value * scale + offset) for row in base_series]
        else
            error("Unsupported transform type `$ttype` for metric `$(get(metric, "id", "unknown"))`")
        end
    end
    return base_series
end

function _evaluate_metric(metric::Dict{String, Any}, source_meta::Dict{String, Dict{String, Any}}, input_dir::String)
    metric_id = String(get(metric, "id", "unknown"))
    series = _resolve_metric_series(metric, input_dir)
    isempty(series) && return Dict("id" => metric_id, "observed_value" => nothing, "status" => "no_data")

    windowed = _windowed(series, metric)
    isempty(windowed) && return Dict("id" => metric_id, "observed_value" => nothing, "status" => "window_empty")

    source_id = String(get(metric, "source_id", ""))
    freq = if startswith(source_id, "derived.")
        _infer_frequency_from_series(windowed)
    else
        _source_frequency(get(source_meta, source_id, Dict{String, Any}()))
    end

    coverage_ratio = _coverage_ratio(windowed, metric, freq)
    if coverage_ratio !== nothing && coverage_ratio < 0.8
        return Dict(
            "id" => metric_id,
            "label" => get(metric, "label", metric_id),
            "source_id" => source_id,
            "observed_value" => nothing,
            "status" => "insufficient_coverage",
            "coverage_ratio" => coverage_ratio,
        )
    end
    observed = nothing

    if haskey(metric, "aggregation")
        aggregation = String(metric["aggregation"])
        if aggregation == "annual_mean" || aggregation == "mean"
            observed = mean(row.value for row in windowed)
        elseif aggregation == "last"
            observed = last(windowed).value
        elseif aggregation == "max"
            observed = maximum(row.value for row in windowed)
        elseif aggregation == "min"
            observed = minimum(row.value for row in windowed)
        end
    elseif haskey(metric, "statistic")
        statistic = String(metric["statistic"])
        if startswith(statistic, "yoy_")
            observed = _compute_yoy_stat(windowed, statistic)
        else
            values = [row.value for row in windowed]
            observed = _compute_stat(values, statistic; freq = freq)
        end
    end

    observed === nothing && return Dict("id" => metric_id, "observed_value" => nothing, "status" => "unsupported_statistic")

    target = get(metric, "target_value", nothing)
    min_val = get(metric, "acceptable_min", nothing)
    max_val = get(metric, "acceptable_max", nothing)
    pass = if min_val !== nothing && max_val !== nothing
        min_val <= observed <= max_val
    else
        nothing
    end

    return Dict(
        "id" => metric_id,
        "label" => get(metric, "label", metric_id),
        "source_id" => source_id,
        "observed_value" => observed,
        "target_value" => target,
        "acceptable_min" => min_val,
        "acceptable_max" => max_val,
        "pass" => pass,
        "units" => get(metric, "units", nothing),
        "status" => "ok",
        "coverage_ratio" => coverage_ratio,
    )
end

function _evaluate_set(metric_root::Dict{String, Any}, source_meta::Dict{String, Dict{String, Any}}, input_dir::String)
    items = get(metric_root, "metrics", Any[])
    out = Dict{String, Any}[]
    for item in items
        item isa AbstractDict || continue
        metric = Dict{String, Any}(string(k) => v for (k, v) in pairs(item))
        try
            push!(out, _evaluate_metric(metric, source_meta, input_dir))
        catch err
            push!(out, Dict(
                "id" => get(metric, "id", "unknown"),
                "status" => "error",
                "error" => sprint(showerror, err),
            ))
        end
    end
    return out
end

function _build_hard_invariant_surface()::Tuple{Dict{String, Any}, Vector{String}}
    hard_fail_conditions = load_seed_policy_hard_fail_conditions()
    validation_errors = validate_hard_invariant_contract(hard_fail_conditions)

    rows_by_invariant = Dict{String, Dict{String, Any}}()
    for condition_raw in hard_fail_conditions
        condition_raw isa AbstractDict || continue
        condition = Dict{String, Any}(string(k) => v for (k, v) in pairs(condition_raw))
        invariant_id = resolve_condition_to_invariant_id(condition)
        isnothing(invariant_id) && continue
        spec = get(HARD_INVARIANT_SPECS, invariant_id, nothing)
        rows_by_invariant[invariant_id] = Dict(
            "invariant_id" => invariant_id,
            "condition_id" => String(get(condition, "id", get(spec, :condition_id, ""))),
            "label" => String(get(condition, "label", "")),
            "severity" => String(get(condition, "severity", "")),
            "status" => "not_evaluated_in_snapshot",
            "triggered" => nothing,
            "pass" => nothing,
        )
    end

    contract_rows = sort!(collect(values(rows_by_invariant)); by = row -> String(get(row, "invariant_id", "")))

    surface = Dict(
        "status" => "not_evaluated_in_snapshot",
        "contract_source" => "docs/realism_scorecard/data/seed_batch_policy.yaml",
        "registry_source" => "docs/registry/data/invariants.yaml",
        "invariant_count" => length(contract_rows),
        "invariant_ids" => [String(get(row, "invariant_id", "")) for row in contract_rows],
        "validation_error_count" => length(validation_errors),
        "validation_errors" => validation_errors,
        "results" => contract_rows,
    )
    return surface, validation_errors
end

function run_snapshot(cfg::SnapshotConfig)
    source_meta = _load_source_map(cfg.source_map)
    anchor_root = _load_yaml(cfg.anchor_metrics)
    path_root = _load_yaml(cfg.path_metrics)
    hard_invariants, hard_invariant_contract_errors = _build_hard_invariant_surface()

    anchor_results = _evaluate_set(anchor_root, source_meta, cfg.input_dir)
    path_results = _evaluate_set(path_root, source_meta, cfg.input_dir)

    mkpath(cfg.output_dir)
    anchor_path = joinpath(cfg.output_dir, "anchor_snapshot.json")
    path_path = joinpath(cfg.output_dir, "path_snapshot.json")
    summary_path = joinpath(cfg.output_dir, "scorecard_snapshot_summary.json")

    write(anchor_path, JSON3.write(Dict(
        "generated_at" => string(now(UTC)),
        "contract" => get(anchor_root, "contract_name", "anchor_contract"),
        "hard_invariants" => hard_invariants,
        "results" => anchor_results,
    )))

    write(path_path, JSON3.write(Dict(
        "generated_at" => string(now(UTC)),
        "contract" => get(path_root, "contract_name", "path_contract"),
        "hard_invariants" => hard_invariants,
        "results" => path_results,
    )))

    failures = count(row -> get(row, "status", "") != "ok", vcat(anchor_results, path_results))
    summary = Dict(
        "generated_at" => string(now(UTC)),
        "anchor_result_count" => length(anchor_results),
        "path_result_count" => length(path_results),
        "failure_count" => failures,
        "hard_invariant_count" => get(hard_invariants, "invariant_count", 0),
        "hard_invariant_status" => get(hard_invariants, "status", "unknown"),
        "anchor_snapshot_path" => anchor_path,
        "path_snapshot_path" => path_path,
    )
    write(summary_path, JSON3.write(summary))

    @info "Wrote anchor snapshot: $anchor_path"
    @info "Wrote path snapshot: $path_path"
    @info "Wrote summary: $summary_path"

    if cfg.strict && !isempty(hard_invariant_contract_errors)
        error("Strict snapshot build failed: $(length(hard_invariant_contract_errors)) hard invariant contract error(s)")
    end
    if cfg.strict && failures > 0
        error("Strict snapshot build failed: $failures metric(s) produced non-ok status")
    end

    println("Scorecard snapshot build complete: $(length(anchor_results)) anchor metrics, $(length(path_results)) path metrics.")
end

function main(args::Vector{String} = ARGS)
    cfg = _parse_args(args)
    if cfg.help
        _print_usage()
        return
    end
    run_snapshot(cfg)
end

if abspath(PROGRAM_FILE) == @__FILE__
    main()
end

end # module ScorecardSnapshotBuilder
