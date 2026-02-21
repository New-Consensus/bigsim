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

function _save_source_artifacts(source::Dict{String, Any}, raw_csv::String, observations::Vector{Dict{String, Any}}, output_dir::String)
    raw_dir = joinpath(output_dir, "raw")
    normalized_dir = joinpath(output_dir, "normalized")
    mkpath(raw_dir)
    mkpath(normalized_dir)

    source_id = String(source["id"])
    file_stem = _sanitize_id(source_id)
    raw_path = joinpath(raw_dir, "$(file_stem).csv")
    normalized_path = joinpath(normalized_dir, "$(file_stem).json")

    write(raw_path, raw_csv)
    payload = Dict(
        "source_id" => source_id,
        "provider" => get(source, "provider", "unknown"),
        "series_id" => get(source, "series_id", nothing),
        "title" => get(source, "title", source_id),
        "frequency" => get(source, "frequency", nothing),
        "units" => get(source, "units", nothing),
        "fetched_at" => string(now(UTC)),
        "observation_count" => length(observations),
        "observations" => observations,
    )
    write(normalized_path, JSON3.write(payload))

    return Dict(
        "source_id" => source_id,
        "raw_path" => raw_path,
        "normalized_path" => normalized_path,
        "observation_count" => length(observations),
    )
end

function run_fetch(cfg::FetchConfig)
    if !isfile(cfg.source_map)
        error("Source map not found: $(cfg.source_map)")
    end

    source_map = _to_plain(YAML.load_file(cfg.source_map))
    sources = get(source_map, "sources", Any[])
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
            provider == "fred" || error("Unsupported provider `$provider` for source `$source_id`")
            series_id = String(get(source, "series_id", ""))
            isempty(series_id) && error("Missing `series_id` for source `$source_id`")

            raw_csv = _fetch_fred_csv(series_id)
            observations = _parse_two_column_csv(raw_csv)
            artifact = _save_source_artifacts(source, raw_csv, observations, cfg.output_dir)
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
