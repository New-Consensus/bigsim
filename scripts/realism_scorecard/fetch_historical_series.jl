#!/usr/bin/env julia
"""
Fetch historical source series for the realism scorecard.

Usage:
  julia --project=. scripts/realism_scorecard/fetch_historical_series.jl
  julia --project=. scripts/realism_scorecard/fetch_historical_series.jl --provider fred
  julia --project=. scripts/realism_scorecard/fetch_historical_series.jl --strict
  julia --project=. scripts/realism_scorecard/fetch_historical_series.jl --source-map PATH --output-dir PATH
"""

module HistoricalSeriesFetcher

using Dates
using Downloads
using JSON3
using YAML

const ROOT_DIR = normpath(joinpath(@__DIR__, "..", ".."))
const DEFAULT_SOURCE_MAP = joinpath(ROOT_DIR, "docs", "realism_scorecard", "data", "source_map.yaml")
const DEFAULT_OUTPUT_DIR = joinpath(ROOT_DIR, "docs", "realism_scorecard", "artifacts", "historical_sources")

Base.@kwdef struct FetchConfig
    source_map::String = DEFAULT_SOURCE_MAP
    output_dir::String = DEFAULT_OUTPUT_DIR
    provider_filter::Union{Nothing, String} = nothing
    strict::Bool = false
    help::Bool = false
end

function _print_usage()
    println("Fetch historical source series for realism scorecard")
    println()
    println("Usage:")
    println("  julia --project=. scripts/realism_scorecard/fetch_historical_series.jl")
    println("  julia --project=. scripts/realism_scorecard/fetch_historical_series.jl --provider fred")
    println("  julia --project=. scripts/realism_scorecard/fetch_historical_series.jl --strict")
    println("  julia --project=. scripts/realism_scorecard/fetch_historical_series.jl --source-map PATH --output-dir PATH")
end

function _parse_args(args::Vector{String})::FetchConfig
    source_map = DEFAULT_SOURCE_MAP
    output_dir = DEFAULT_OUTPUT_DIR
    provider_filter = nothing
    strict = false
    help = false
    i = 1
    while i <= length(args)
        arg = args[i]
        if arg == "--source-map"
            i += 1
            i > length(args) && error("--source-map requires a path")
            source_map = abspath(args[i])
        elseif arg == "--output-dir"
            i += 1
            i > length(args) && error("--output-dir requires a path")
            output_dir = abspath(args[i])
        elseif arg == "--provider"
            i += 1
            i > length(args) && error("--provider requires a value")
            provider_filter = lowercase(strip(args[i]))
        elseif arg == "--strict"
            strict = true
        elseif arg == "--help" || arg == "-h"
            help = true
        else
            error("Unknown argument: $arg")
        end
        i += 1
    end
    return FetchConfig(;
        source_map = source_map,
        output_dir = output_dir,
        provider_filter = provider_filter,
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

function _fetch_fred_csv(series_id::String)::String
    url = "https://fred.stlouisfed.org/graph/fredgraph.csv?id=$(series_id)"
    temp_path = Downloads.download(url)
    return read(temp_path, String)
end

function _fetch_census_bds_json(source::Dict{String, Any})::String
    metric = String(get(source, "census_metric", ""))
    naics = String(get(source, "census_naics", "00"))
    geo = String(get(source, "census_geo", "us:*"))
    isempty(metric) && error("Missing `census_metric` for source `$(get(source, "id", "unknown"))`")

    url = "https://api.census.gov/data/timeseries/bds?get=YEAR,$metric&for=$(geo)&NAICS=$(naics)"
    temp_path = Downloads.download(url)
    return read(temp_path, String)
end

function _parse_two_column_csv(raw_csv::String)::Vector{Dict{String, Any}}
    lines = split(raw_csv, '\n')
    isempty(lines) && return Dict{String, Any}[]

    observations = Dict{String, Any}[]
    for line in lines[2:end]
        stripped = strip(line)
        isempty(stripped) && continue
        parts = split(stripped, ',')
        length(parts) < 2 && continue

        date_str = strip(parts[1])
        value_str = strip(parts[2])
        value_str == "." && continue

        try
            date_val = Date(date_str)
            numeric_val = parse(Float64, value_str)
            push!(observations, Dict("date" => string(date_val), "value" => numeric_val))
        catch
            # Ignore malformed rows from upstream sources.
        end
    end

    sort!(observations, by = row -> row["date"])
    return observations
end

function _parse_census_metric_json(raw_json::String, metric::String)::Vector{Dict{String, Any}}
    payload = JSON3.read(raw_json)
    payload isa AbstractVector || error("Malformed Census BDS payload")
    length(payload) >= 2 || return Dict{String, Any}[]

    header_raw = payload[1]
    header_raw isa AbstractVector || error("Malformed Census BDS header row")
    header = [String(col) for col in header_raw]
    year_idx = findfirst(==("YEAR"), header)
    metric_idx = findfirst(==(metric), header)
    (year_idx === nothing || metric_idx === nothing) && error("Census BDS payload missing YEAR/$metric columns")

    observations = Dict{String, Any}[]
    for row_raw in payload[2:end]
        row_raw isa AbstractVector || continue
        year_idx > length(row_raw) && continue
        metric_idx > length(row_raw) && continue
        year_str = String(row_raw[year_idx])
        value_str = String(row_raw[metric_idx])
        isempty(strip(year_str)) && continue
        value_str == "." && continue
        try
            year = parse(Int, year_str)
            value = parse(Float64, value_str)
            push!(observations, Dict("date" => string(Date(year, 1, 1)), "value" => value))
        catch
            # Ignore malformed rows from upstream sources.
        end
    end
    sort!(observations, by = row -> row["date"])
    return observations
end

function _default_max_staleness_days(frequency::String, defaults::Dict{String, Any})::Int
    key = "$(lowercase(frequency))_max_staleness_days"
    if haskey(defaults, key)
        return Int(defaults[key])
    end
    frequency == "monthly" && return 75
    frequency == "quarterly" && return 140
    frequency == "annual" && return 800
    frequency == "weekly" && return 45
    return 365
end

function _build_quality_report(source::Dict{String, Any}, observations::Vector{Dict{String, Any}}, defaults::Dict{String, Any})::Dict{String, Any}
    if isempty(observations)
        return Dict(
            "observation_count" => 0,
            "violations" => ["no_observations"],
        )
    end

    oldest = Date(String(first(observations)["date"]))
    latest = Date(String(last(observations)["date"]))
    age_days = Dates.value(Date(now(UTC)) - latest)
    frequency = lowercase(String(get(source, "frequency", "monthly")))
    max_staleness_days = Int(get(source, "max_staleness_days", _default_max_staleness_days(frequency, defaults)))
    min_history_start = get(source, "min_history_start", nothing)

    violations = String[]
    if age_days > max_staleness_days
        push!(violations, "stale_series")
    end
    if min_history_start !== nothing
        required_start = Date(String(min_history_start))
        if oldest > required_start
            push!(violations, "insufficient_history")
        end
    end

    return Dict(
        "observation_count" => length(observations),
        "oldest_observation_date" => string(oldest),
        "latest_observation_date" => string(latest),
        "staleness_days" => age_days,
        "max_staleness_days" => max_staleness_days,
        "violations" => violations,
    )
end

function _save_source_artifacts(
    source::Dict{String, Any},
    raw_payload::String,
    observations::Vector{Dict{String, Any}},
    output_dir::String,
    defaults::Dict{String, Any};
    raw_extension::String = "csv",
)
    raw_dir = joinpath(output_dir, "raw")
    normalized_dir = joinpath(output_dir, "normalized")
    mkpath(raw_dir)
    mkpath(normalized_dir)

    source_id = String(source["id"])
    file_stem = _sanitize_id(source_id)
    raw_path = joinpath(raw_dir, "$(file_stem).$(raw_extension)")
    normalized_path = joinpath(normalized_dir, "$(file_stem).json")

    quality_report = _build_quality_report(source, observations, defaults)
    write(raw_path, raw_payload)
    payload = Dict(
        "source_id" => source_id,
        "provider" => get(source, "provider", "unknown"),
        "series_id" => get(source, "series_id", nothing),
        "title" => get(source, "title", source_id),
        "frequency" => get(source, "frequency", nothing),
        "units" => get(source, "units", nothing),
        "citation" => get(source, "citation", nothing),
        "value_notes" => get(source, "value_notes", nothing),
        "default_start" => get(source, "default_start", nothing),
        "min_history_start" => get(source, "min_history_start", nothing),
        "fetched_at" => string(now(UTC)),
        "observation_count" => length(observations),
        "quality" => quality_report,
        "observations" => observations,
    )
    write(normalized_path, JSON3.write(payload))

    return Dict(
        "source_id" => source_id,
        "raw_path" => raw_path,
        "normalized_path" => normalized_path,
        "observation_count" => length(observations),
        "quality" => quality_report,
    )
end

function run_fetch(cfg::FetchConfig)
    if !isfile(cfg.source_map)
        error("Source map not found: $(cfg.source_map)")
    end

    source_map = _to_plain(YAML.load_file(cfg.source_map))
    sources = get(source_map, "sources", Any[])
    freshness_defaults = Dict{String, Any}(string(k) => v for (k, v) in pairs(get(source_map, "freshness_policy_defaults", Dict{String, Any}())))
    sources isa AbstractVector || error("`sources` must be an array in $(cfg.source_map)")

    mkpath(cfg.output_dir)
    results = Dict{String, Any}[]
    failures = Dict{String, Any}[]

    for source_raw in sources
        source_raw isa AbstractDict || continue
        source = Dict{String, Any}(string(k) => v for (k, v) in pairs(source_raw))
        source_id = String(get(source, "id", "unknown"))
        provider = lowercase(String(get(source, "provider", "")))

        if cfg.provider_filter !== nothing && provider != cfg.provider_filter
            continue
        end

        try
            raw_payload = ""
            observations = Dict{String, Any}[]
            raw_extension = "csv"

            if provider == "fred"
                series_id = String(get(source, "series_id", ""))
                isempty(series_id) && error("Missing `series_id` for source `$source_id`")
                raw_payload = _fetch_fred_csv(series_id)
                observations = _parse_two_column_csv(raw_payload)
                raw_extension = "csv"
            elseif provider == "census_bds"
                metric = String(get(source, "census_metric", ""))
                raw_payload = _fetch_census_bds_json(source)
                observations = _parse_census_metric_json(raw_payload, metric)
                raw_extension = "json"
            else
                error("Unsupported provider `$provider` for source `$source_id`")
            end

            artifact = _save_source_artifacts(
                source,
                raw_payload,
                observations,
                cfg.output_dir,
                freshness_defaults;
                raw_extension = raw_extension,
            )
            quality = Dict{String, Any}(string(k) => v for (k, v) in pairs(get(artifact, "quality", Dict{String, Any}())))
            violations = [String(v) for v in get(quality, "violations", Any[])]
            if !isempty(violations)
                quality_error = merge(Dict(
                    "status" => "quality_error",
                    "source_id" => source_id,
                    "provider" => provider,
                    "quality_violations" => violations,
                ), artifact)
                push!(results, quality_error)
                push!(failures, quality_error)
                @warn "Quality validation failed for $source_id: $(join(violations, ", "))"
                continue
            end

            push!(results, merge(Dict("status" => "ok"), artifact))
            @info "Fetched $source_id ($(length(observations)) observations)"
        catch err
            failure = Dict(
                "status" => "error",
                "source_id" => source_id,
                "provider" => provider,
                "error" => sprint(showerror, err),
            )
            push!(results, failure)
            push!(failures, failure)
            @warn "Failed to fetch $source_id: $(failure["error"])"
        end
    end

    manifest_path = joinpath(cfg.output_dir, "fetch_manifest.json")
    manifest = Dict(
        "generated_at" => string(now(UTC)),
        "source_map" => cfg.source_map,
        "provider_filter" => cfg.provider_filter,
        "strict" => cfg.strict,
        "success_count" => count(row -> row["status"] == "ok", results),
        "failure_count" => length(failures),
        "results" => results,
    )
    write(manifest_path, JSON3.write(manifest))
    @info "Wrote manifest: $manifest_path"

    if cfg.strict && !isempty(failures)
        error("Strict mode failed: $(length(failures)) source(s) could not be fetched")
    end

    println("Historical source fetch complete: $(length(results)) result(s), $(length(failures)) failure(s).")
end

function main(args::Vector{String} = ARGS)
    cfg = _parse_args(args)
    if cfg.help
        _print_usage()
        return
    end
    run_fetch(cfg)
end

if abspath(PROGRAM_FILE) == @__FILE__
    main()
end

end # module HistoricalSeriesFetcher
