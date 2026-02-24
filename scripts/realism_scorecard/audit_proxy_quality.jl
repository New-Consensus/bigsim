#!/usr/bin/env julia
"""
Audit realism scorecard metric mappings and rank proxy weakness risk.

Usage:
  julia --project=. scripts/realism_scorecard/audit_proxy_quality.jl
  julia --project=. scripts/realism_scorecard/audit_proxy_quality.jl --strict
  julia --project=. scripts/realism_scorecard/audit_proxy_quality.jl --output-dir PATH
"""

module ProxyQualityAudit

using Dates
using JSON3
using Statistics
using YAML

const ROOT_DIR = normpath(joinpath(@__DIR__, "..", ".."))
const DEFAULT_ANCHOR_METRICS = joinpath(ROOT_DIR, "docs", "realism_scorecard", "data", "anchor_metrics.yaml")
const DEFAULT_PATH_METRICS = joinpath(ROOT_DIR, "docs", "realism_scorecard", "data", "path_metrics.yaml")
const DEFAULT_SOURCE_MAP = joinpath(ROOT_DIR, "docs", "realism_scorecard", "data", "source_map.yaml")
const DEFAULT_ANCHOR_RESULTS = joinpath(ROOT_DIR, "docs", "realism_scorecard", "artifacts", "anchor_gate", "anchor_gate_results.json")
const DEFAULT_OUTPUT_DIR = joinpath(ROOT_DIR, "docs", "realism_scorecard", "artifacts", "proxy_quality")

Base.@kwdef struct AuditConfig
    anchor_metrics::String = DEFAULT_ANCHOR_METRICS
    path_metrics::String = DEFAULT_PATH_METRICS
    source_map::String = DEFAULT_SOURCE_MAP
    anchor_results::String = DEFAULT_ANCHOR_RESULTS
    output_dir::String = DEFAULT_OUTPUT_DIR
    strict::Bool = false
    help::Bool = false
end

function _print_usage()
    println("Audit scorecard proxy quality and mapping weakness risk")
    println()
    println("Usage:")
    println("  julia --project=. scripts/realism_scorecard/audit_proxy_quality.jl")
    println("  julia --project=. scripts/realism_scorecard/audit_proxy_quality.jl --strict")
    println("  julia --project=. scripts/realism_scorecard/audit_proxy_quality.jl --output-dir PATH")
end

function _parse_args(args::Vector{String})::AuditConfig
    anchor_metrics = DEFAULT_ANCHOR_METRICS
    path_metrics = DEFAULT_PATH_METRICS
    source_map = DEFAULT_SOURCE_MAP
    anchor_results = DEFAULT_ANCHOR_RESULTS
    output_dir = DEFAULT_OUTPUT_DIR
    strict = false
    help = false

    i = 1
    while i <= length(args)
        arg = args[i]
        if arg == "--anchor-metrics"
            i += 1
            i > length(args) && error("--anchor-metrics requires a path")
            anchor_metrics = abspath(args[i])
        elseif arg == "--path-metrics"
            i += 1
            i > length(args) && error("--path-metrics requires a path")
            path_metrics = abspath(args[i])
        elseif arg == "--source-map"
            i += 1
            i > length(args) && error("--source-map requires a path")
            source_map = abspath(args[i])
        elseif arg == "--anchor-results"
            i += 1
            i > length(args) && error("--anchor-results requires a path")
            anchor_results = abspath(args[i])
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

    return AuditConfig(
        anchor_metrics = anchor_metrics,
        path_metrics = path_metrics,
        source_map = source_map,
        anchor_results = anchor_results,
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

function _load_yaml(path::String)::Dict{String, Any}
    isfile(path) || error("File not found: $path")
    payload = YAML.load_file(path)
    payload isa AbstractDict || error("Expected dictionary YAML at $path")
    return _to_plain(payload)
end

function _load_metrics(path::String, metric_set::String)::Vector{Dict{String, Any}}
    root = _load_yaml(path)
    items = get(root, "metrics", Any[])
    rows = Dict{String, Any}[]
    for item in items
        item isa AbstractDict || continue
        row = Dict{String, Any}(string(k) => v for (k, v) in pairs(item))
        row["metric_set"] = metric_set
        push!(rows, row)
    end
    return rows
end

function _load_source_map(path::String)::Dict{String, Dict{String, Any}}
    root = _load_yaml(path)
    rows = Dict{String, Dict{String, Any}}()
    for source_raw in get(root, "sources", Any[])
        source_raw isa AbstractDict || continue
        source = Dict{String, Any}(string(k) => v for (k, v) in pairs(source_raw))
        sid = String(get(source, "id", ""))
        isempty(sid) && continue
        rows[sid] = source
    end
    return rows
end

function _try_date(value)::Union{Nothing, Date}
    value === nothing && return nothing
    try
        return Date(String(value))
    catch
        return nothing
    end
end

function _window_span_years(metric::Dict{String, Any})::Union{Nothing, Float64}
    window = get(metric, "window", nothing)
    window isa AbstractDict || return nothing
    window_dict = Dict{String, Any}(string(k) => v for (k, v) in pairs(window))
    start_date = _try_date(get(window_dict, "start", nothing))
    end_date = _try_date(get(window_dict, "end", nothing))
    (isnothing(start_date) || isnothing(end_date) || end_date < start_date) && return nothing
    return (Dates.value(end_date - start_date) + 1) / 365.25
end

function _metric_text(metric::Dict{String, Any})::String
    parts = String[
        String(get(metric, "id", "")),
        lowercase(String(get(metric, "label", ""))),
        lowercase(String(get(metric, "source_id", ""))),
        lowercase(String(get(metric, "notes", ""))),
        lowercase(String(get(metric, "simulator_metric", ""))),
    ]
    return join(parts, " ")
end

function _load_anchor_context(path::String)
    if !isfile(path)
        return Dict{String, Any}("available" => false)
    end

    payload = _to_plain(JSON3.read(read(path, String)))
    metric_summary = Dict{String, Dict{String, Any}}()
    for row_raw in get(payload, "metric_summary", Any[])
        row_raw isa AbstractDict || continue
        row = Dict{String, Any}(string(k) => v for (k, v) in pairs(row_raw))
        metric_summary[String(get(row, "id", ""))] = row
    end

    seed_metric_values = Dict{String, Vector{Float64}}()
    for seed_raw in get(payload, "seed_results", Any[])
        seed_raw isa AbstractDict || continue
        seed = Dict{String, Any}(string(k) => v for (k, v) in pairs(seed_raw))
        for metric_raw in get(seed, "metrics", Any[])
            metric_raw isa AbstractDict || continue
            metric = Dict{String, Any}(string(k) => v for (k, v) in pairs(metric_raw))
            if String(get(metric, "status", "")) != "ok"
                continue
            end
            observed = get(metric, "observed_value", nothing)
            observed isa Number || continue
            metric_id = String(get(metric, "id", ""))
            values = get!(seed_metric_values, metric_id, Float64[])
            push!(values, Float64(observed))
        end
    end

    seed_cv = Dict{String, Float64}()
    for (metric_id, values) in seed_metric_values
        length(values) > 1 || continue
        μ = mean(values)
        if abs(μ) < 1e-12
            continue
        end
        seed_cv[metric_id] = std(values) / abs(μ)
    end

    return Dict{String, Any}(
        "available" => true,
        "generated_at" => get(payload, "generated_at", nothing),
        "metric_summary" => metric_summary,
        "seed_cv" => seed_cv,
    )
end

function _append_reason!(reasons::Vector{String}, score_ref::Base.RefValue{Float64}, reason::String, points::Real)
    push!(reasons, reason)
    score_ref[] += Float64(points)
end

function _assess_metric(metric::Dict{String, Any}, source_map::Dict{String, Dict{String, Any}}, anchor_context::Dict{String, Any})
    metric_id = String(get(metric, "id", ""))
    source_id = String(get(metric, "source_id", ""))
    metric_set = String(get(metric, "metric_set", "unknown"))
    confidence = lowercase(String(get(metric, "confidence", "unknown")))

    source_meta = get(source_map, source_id, Dict{String, Any}())
    source_frequency = lowercase(String(get(source_meta, "frequency", "unknown")))

    score_ref = Ref(0.0)
    reasons = String[]

    if confidence == "low"
        _append_reason!(reasons, score_ref, "confidence_low", 6)
    elseif confidence == "medium"
        _append_reason!(reasons, score_ref, "confidence_medium", 2)
    elseif confidence != "high"
        _append_reason!(reasons, score_ref, "confidence_unknown", 3)
    end

    text = _metric_text(metric)
    if startswith(source_id, "derived.")
        _append_reason!(reasons, score_ref, "derived_source_mapping", 2)
    end
    if occursin("proxy", text)
        _append_reason!(reasons, score_ref, "proxy_mapping", 2)
    end
    if occursin("backcast", text)
        _append_reason!(reasons, score_ref, "backcast_mapping", 3)
    end

    if source_frequency == "annual"
        _append_reason!(reasons, score_ref, "annual_source_frequency", 1)
    elseif source_frequency == "weekly"
        _append_reason!(reasons, score_ref, "weekly_source_resample", 1)
    elseif source_frequency == "unknown" && !startswith(source_id, "derived.")
        _append_reason!(reasons, score_ref, "missing_source_metadata", 3)
    end

    window_span_years = _window_span_years(metric)
    if !isnothing(window_span_years)
        if window_span_years < 10.0
            _append_reason!(reasons, score_ref, "short_window_lt_10y", 2)
        elseif window_span_years < 20.0
            _append_reason!(reasons, score_ref, "short_window_lt_20y", 1)
        end
    end

    if metric_set == "path"
        window = get(metric, "window", nothing)
        if window isa AbstractDict
            window_dict = Dict{String, Any}(string(k) => v for (k, v) in pairs(window))
            start_date = _try_date(get(window_dict, "start", nothing))
            if !isnothing(start_date) && year(start_date) >= 2000
                _append_reason!(reasons, score_ref, "late_start_window", 1)
            end
        end
    end

    window = get(metric, "window", nothing)
    if window isa AbstractDict && !isempty(source_meta)
        window_dict = Dict{String, Any}(string(k) => v for (k, v) in pairs(window))
        source_start = _try_date(get(source_meta, "default_start", nothing))
        metric_start = _try_date(get(window_dict, "start", nothing))
        if !isnothing(source_start) && !isnothing(metric_start) && source_start > metric_start
            _append_reason!(reasons, score_ref, "source_coverage_starts_after_window", 4)
        end
    end

    anchor_metric_summary = nothing
    anchor_pass_fraction = nothing
    seed_cv = nothing
    if Bool(get(anchor_context, "available", false))
        metric_summary = get(anchor_context, "metric_summary", Dict{String, Dict{String, Any}}())
        anchor_metric_summary = get(metric_summary, metric_id, nothing)
        if anchor_metric_summary isa AbstractDict
            anchor_pass_fraction = Float64(get(anchor_metric_summary, "pass_fraction", 0.0))
            if anchor_pass_fraction == 0.0
                _append_reason!(reasons, score_ref, "anchor_zero_pass_fraction", 2)
            elseif anchor_pass_fraction < 0.4
                _append_reason!(reasons, score_ref, "anchor_low_pass_fraction", 1)
            end
        end

        seed_cv_map = get(anchor_context, "seed_cv", Dict{String, Float64}())
        if haskey(seed_cv_map, metric_id)
            seed_cv = Float64(seed_cv_map[metric_id])
            if seed_cv > 0.25
                _append_reason!(reasons, score_ref, "high_cross_seed_variability", 3)
            elseif seed_cv > 0.10
                _append_reason!(reasons, score_ref, "moderate_cross_seed_variability", 1)
            end
        end
    end

    remediation_hint = if occursin("backcast", text)
        "Replace backcast with reconstructed or archival pre-1994 broad-underutilization series."
    elseif occursin("business_applications", source_id) || occursin("establishment_count", metric_id)
        "Upgrade to establishment birth/death and stock series aligned with simulator firm semantics."
    elseif occursin("price_to_income", metric_id)
        "Replace index-ratio affordability proxy with direct house-price to household-income mapping."
    elseif startswith(source_id, "derived.")
        "Document and validate derived transform against an independently reproducible benchmark."
    else
        "Add mapping evidence and validate source-window coverage against metric semantics."
    end

    return Dict{String, Any}(
        "id" => metric_id,
        "metric_set" => metric_set,
        "label" => String(get(metric, "label", metric_id)),
        "confidence" => confidence,
        "severity" => String(get(metric, "severity", "")),
        "source_id" => source_id,
        "source_frequency" => source_frequency,
        "simulator_metric" => String(get(metric, "simulator_metric", "")),
        "risk_score" => round(score_ref[]; digits = 3),
        "risk_reasons" => reasons,
        "window_span_years" => isnothing(window_span_years) ? nothing : round(window_span_years; digits = 2),
        "anchor_pass_fraction" => anchor_pass_fraction,
        "anchor_seed_cv" => isnothing(seed_cv) ? nothing : round(seed_cv; digits = 4),
        "remediation_hint" => remediation_hint,
    )
end

function _summary_rows(rows::Vector{Dict{String, Any}})
    conf_counts = Dict{String, Int}()
    for row in rows
        confidence = String(get(row, "confidence", "unknown"))
        conf_counts[confidence] = get(conf_counts, confidence, 0) + 1
    end

    high_risk = count(row -> Float64(get(row, "risk_score", 0.0)) >= 9.0, rows)
    medium_risk = count(row -> 6.0 <= Float64(get(row, "risk_score", 0.0)) < 9.0, rows)
    low_risk = length(rows) - high_risk - medium_risk

    return Dict(
        "metric_count" => length(rows),
        "risk_band_counts" => Dict(
            "high" => high_risk,
            "medium" => medium_risk,
            "low" => low_risk,
        ),
        "confidence_counts" => conf_counts,
    )
end

function _write_markdown(path::String, payload::Dict{String, Any})
    rows_any = get(payload, "rows", Any[])
    rows = Dict{String, Any}[Dict{String, Any}(string(k) => v for (k, v) in pairs(row)) for row in rows_any if row isa AbstractDict]
    summary = Dict{String, Any}(string(k) => v for (k, v) in pairs(get(payload, "summary", Dict{String, Any}())))

    lines = String[]
    timestamp = Dates.format(now(UTC), "yyyy-mm-ddTHH:MM:SS")
    push!(lines, "# Proxy Quality Audit")
    push!(lines, "")
    push!(lines, "Generated: $(timestamp)Z")
    push!(lines, "")

    push!(lines, "## Summary")
    metric_count = Int(get(summary, "metric_count", 0))
    push!(lines, "- Total metrics audited: `$(metric_count)`")
    risk_counts = Dict{String, Any}(string(k) => v for (k, v) in pairs(get(summary, "risk_band_counts", Dict{String, Any}())))
    risk_high = Int(get(risk_counts, "high", 0))
    risk_medium = Int(get(risk_counts, "medium", 0))
    risk_low = Int(get(risk_counts, "low", 0))
    push!(lines, "- Risk bands: high=`$(risk_high)`, medium=`$(risk_medium)`, low=`$(risk_low)`")

    conf_counts = Dict{String, Any}(string(k) => v for (k, v) in pairs(get(summary, "confidence_counts", Dict{String, Any}())))
    if !isempty(conf_counts)
        conf_parts = String[]
        for key in sort(collect(keys(conf_counts)))
            push!(conf_parts, "$(key)=$(conf_counts[key])")
        end
        push!(lines, "- Confidence distribution: `$(join(conf_parts, ", "))`")
    end
    push!(lines, "")

    push!(lines, "## Highest-Risk Metric Mappings")
    push!(lines, "| rank | metric_id | set | confidence | risk_score | reasons | anchor_pass_fraction | seed_cv |")
    push!(lines, "|---:|---|---|---|---:|---|---:|---:|")

    for (idx, row) in enumerate(first(rows, min(length(rows), 12)))
        reasons = join(String.(get(row, "risk_reasons", Any[])), ", ")
        pass_fraction = get(row, "anchor_pass_fraction", nothing)
        seed_cv = get(row, "anchor_seed_cv", nothing)
        pass_text = pass_fraction === nothing ? "-" : string(round(Float64(pass_fraction); digits = 3))
        cv_text = seed_cv === nothing ? "-" : string(round(Float64(seed_cv); digits = 4))
        metric_id = String(get(row, "id", ""))
        metric_set = String(get(row, "metric_set", ""))
        confidence = String(get(row, "confidence", ""))
        risk_score = get(row, "risk_score", "")
        reasons_text = isempty(reasons) ? "-" : reasons
        push!(lines, "| $idx | $metric_id | $metric_set | $confidence | $risk_score | $reasons_text | $pass_text | $cv_text |")
    end
    push!(lines, "")

    push!(lines, "## Recommended Next Focus")
    for row in first(rows, min(length(rows), 5))
        metric_id = String(get(row, "id", ""))
        hint = String(get(row, "remediation_hint", ""))
        push!(lines, "- `$(metric_id)`: $hint")
    end

    write(path, join(lines, "\n"))
end

function run_audit(cfg::AuditConfig)
    anchor_rows = _load_metrics(cfg.anchor_metrics, "anchor")
    path_rows = _load_metrics(cfg.path_metrics, "path")
    metrics = vcat(anchor_rows, path_rows)

    source_map = _load_source_map(cfg.source_map)
    anchor_context = _load_anchor_context(cfg.anchor_results)

    if cfg.strict && !Bool(get(anchor_context, "available", false))
        error("Strict mode requires anchor results artifact: $(cfg.anchor_results)")
    end

    rows = Dict{String, Any}[]
    for metric in metrics
        push!(rows, _assess_metric(metric, source_map, anchor_context))
    end

    sort!(rows, by = row -> (-Float64(get(row, "risk_score", 0.0)), String(get(row, "id", ""))))

    summary = _summary_rows(rows)
    payload = Dict(
        "generated_at" => string(now(UTC)),
        "schema_version" => "proxy-quality-audit-v1",
        "config" => Dict(
            "anchor_metrics" => cfg.anchor_metrics,
            "path_metrics" => cfg.path_metrics,
            "source_map" => cfg.source_map,
            "anchor_results" => cfg.anchor_results,
            "strict" => cfg.strict,
        ),
        "summary" => summary,
        "rows" => rows,
    )

    mkpath(cfg.output_dir)
    json_path = joinpath(cfg.output_dir, "proxy_quality_report.json")
    md_path = joinpath(cfg.output_dir, "proxy_quality_report.md")

    write(json_path, JSON3.write(payload))
    _write_markdown(md_path, payload)

    @info "Wrote proxy quality JSON: $json_path"
    @info "Wrote proxy quality markdown: $md_path"

    return payload
end

function main(args::Vector{String} = ARGS)
    cfg = _parse_args(args)
    if cfg.help
        _print_usage()
        return
    end
    payload = run_audit(cfg)
    summary = Dict{String, Any}(string(k) => v for (k, v) in pairs(get(payload, "summary", Dict{String, Any}())))
    metric_count = Int(get(summary, "metric_count", 0))
    println("Proxy quality audit complete: $(metric_count) metrics.")
end

if abspath(PROGRAM_FILE) == @__FILE__
    main()
end

end # module ProxyQualityAudit
