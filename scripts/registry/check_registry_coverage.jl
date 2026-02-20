#!/usr/bin/env julia
"""
Check runtime parameter coverage for docs/registry/data/parameters.yaml.

Usage:
  julia --project=. scripts/registry/check_registry_coverage.jl
  julia --project=. scripts/registry/check_registry_coverage.jl --data docs/registry/data/parameters.yaml
"""

module RegistryCoverage

include(joinpath(@__DIR__, "sync_parameters.jl"))
using .ParameterRegistrySync

include(joinpath(@__DIR__, "validate_registries.jl"))
using .RegistryValidator

export CoverageSummary,
       check_parameter_registry_coverage,
       main

Base.@kwdef struct CoverageSummary
    ok::Bool
    total_runtime_paths::Int
    total_registry_rows::Int
    duplicate_ids::Vector{String} = String[]
    duplicate_runtime_paths::Vector{String} = String[]
    id_mismatches::Vector{String} = String[]
    runtime_group_mismatches::Vector{String} = String[]
    missing_runtime_paths::Vector{String} = String[]
    extra_registry_paths::Vector{String} = String[]
    schema_errors::Vector{String} = String[]
end

function _normalize_dict(row)::Dict{String, Any}
    if row isa NamedTuple
        return Dict{String, Any}(string(k) => v for (k, v) in pairs(row))
    elseif row isa AbstractDict
        return Dict{String, Any}(string(k) => v for (k, v) in pairs(row))
    end
    return Dict{String, Any}()
end

function _duplicate_values(values::Vector{String})::Vector{String}
    seen = Set{String}()
    duplicates = Set{String}()

    for value in values
        if value in seen
            push!(duplicates, value)
        else
            push!(seen, value)
        end
    end

    return sort!(collect(duplicates))
end

function _first_segment(path::String)
    parts = split(path, ".")
    return isempty(parts) ? "" : parts[1]
end

function check_parameter_registry_coverage(; data_path::AbstractString = ParameterRegistrySync.DEFAULT_PARAMETERS_PATH,
                                           schema_path::AbstractString = ParameterRegistrySync.DEFAULT_SCHEMA_PATH,
                                           validate_schema::Bool = true)::CoverageSummary
    schema_errors = String[]

    if validate_schema
        report = RegistryValidator.validate_registry_file("parameter_registry", data_path, schema_path)
        append!(schema_errors, report.errors)
    end

    runtime_rows = ParameterRegistrySync.collect_runtime_parameter_rows()
    runtime_paths = sort!([row.runtime_path for row in runtime_rows])
    runtime_path_set = Set(runtime_paths)
    runtime_group_lookup = Dict(row.runtime_path => row.runtime_group for row in runtime_rows)

    registry_rows_raw = ParameterRegistrySync.load_registry_rows(data_path)
    registry_rows = [_normalize_dict(row) for row in registry_rows_raw]

    registry_ids = String[]
    registry_paths = String[]
    id_mismatches = String[]
    runtime_group_mismatches = String[]

    for (idx, row) in enumerate(registry_rows)
        id = string(get(row, "id", ""))
        path = string(get(row, "runtime_path", ""))
        group = string(get(row, "runtime_group", ""))

        push!(registry_ids, id)
        push!(registry_paths, path)

        if !isempty(path)
            expected_id = "param.$path"
            id == expected_id || push!(id_mismatches, "\$[$idx].id: expected `$expected_id`, got `$id`")

            expected_group = get(runtime_group_lookup, path, _first_segment(path))
            group == expected_group ||
                push!(runtime_group_mismatches, "\$[$idx].runtime_group: expected `$expected_group`, got `$group` for path `$path`")
        else
            push!(id_mismatches, "\$[$idx].runtime_path: missing runtime_path")
        end
    end

    duplicate_ids = _duplicate_values(registry_ids)
    duplicate_runtime_paths = _duplicate_values(registry_paths)

    registry_path_set = Set(registry_paths)
    missing_runtime_paths = sort!(collect(setdiff(runtime_path_set, registry_path_set)))
    extra_registry_paths = sort!(collect(setdiff(registry_path_set, runtime_path_set)))

    ok = isempty(schema_errors) &&
         isempty(duplicate_ids) &&
         isempty(duplicate_runtime_paths) &&
         isempty(id_mismatches) &&
         isempty(runtime_group_mismatches) &&
         isempty(missing_runtime_paths) &&
         isempty(extra_registry_paths)

    return CoverageSummary(
        ok = ok,
        total_runtime_paths = length(runtime_rows),
        total_registry_rows = length(registry_rows),
        duplicate_ids = duplicate_ids,
        duplicate_runtime_paths = duplicate_runtime_paths,
        id_mismatches = id_mismatches,
        runtime_group_mismatches = runtime_group_mismatches,
        missing_runtime_paths = missing_runtime_paths,
        extra_registry_paths = extra_registry_paths,
        schema_errors = schema_errors,
    )
end

function _print_list(title::String, rows::Vector{String}; max_items::Int = 20)
    isempty(rows) && return

    println(title, " (", length(rows), ")")
    limit = min(length(rows), max_items)
    for idx in 1:limit
        println("  - ", rows[idx])
    end

    if length(rows) > max_items
        println("  - ... +", length(rows) - max_items, " more")
    end
end

function _print_usage()
    println("Usage:")
    println("  julia --project=. scripts/registry/check_registry_coverage.jl [options]")
    println()
    println("Options:")
    println("  --data PATH      Registry data path (default docs/registry/data/parameters.yaml)")
    println("  --schema PATH    Schema path (default docs/registry/schemas/parameter_registry.schema.json)")
    println("  --no-schema      Skip schema validation (coverage checks only)")
    println("  -h, --help       Show this help message")
end

function _parse_args(args::Vector{String})
    data_path = ParameterRegistrySync.DEFAULT_PARAMETERS_PATH
    schema_path = ParameterRegistrySync.DEFAULT_SCHEMA_PATH
    validate_schema = true

    i = 1
    while i <= length(args)
        arg = args[i]

        if arg == "--data"
            i += 1
            i <= length(args) || error("missing value after --data")
            data_path = args[i]
        elseif startswith(arg, "--data=")
            data_path = split(arg, "=", limit = 2)[2]
        elseif arg == "--schema"
            i += 1
            i <= length(args) || error("missing value after --schema")
            schema_path = args[i]
        elseif startswith(arg, "--schema=")
            schema_path = split(arg, "=", limit = 2)[2]
        elseif arg == "--no-schema"
            validate_schema = false
        elseif arg == "-h" || arg == "--help"
            return nothing
        else
            error("unknown argument: $arg")
        end

        i += 1
    end

    return (
        data_path = data_path,
        schema_path = schema_path,
        validate_schema = validate_schema,
    )
end

function main(args::Vector{String} = collect(ARGS))::Int
    parsed = try
        _parse_args(args)
    catch err
        println(stderr, "argument error: $(sprint(showerror, err))")
        _print_usage()
        return 2
    end

    if parsed === nothing
        _print_usage()
        return 0
    end

    summary = check_parameter_registry_coverage(
        data_path = parsed.data_path,
        schema_path = parsed.schema_path,
        validate_schema = parsed.validate_schema,
    )

    println("Runtime paths:  $(summary.total_runtime_paths)")
    println("Registry rows:  $(summary.total_registry_rows)")

    _print_list("Schema errors", summary.schema_errors)
    _print_list("Duplicate IDs", summary.duplicate_ids)
    _print_list("Duplicate runtime paths", summary.duplicate_runtime_paths)
    _print_list("ID mismatches", summary.id_mismatches)
    _print_list("Runtime group mismatches", summary.runtime_group_mismatches)
    _print_list("Missing runtime paths", summary.missing_runtime_paths)
    _print_list("Extra registry paths", summary.extra_registry_paths)

    if !summary.ok
        println(stderr, "Parameter registry coverage check FAILED.")
        return 1
    end

    println("Parameter registry coverage check passed.")
    return 0
end

end # module RegistryCoverage

if abspath(PROGRAM_FILE) == @__FILE__
    exit(RegistryCoverage.main())
end
