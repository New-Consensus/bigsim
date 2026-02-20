#!/usr/bin/env julia
"""
Sync docs/registry/data/parameters.yaml from runtime parameter definitions.

This script treats runtime code as truth for the parameter keyspace and default types,
while preserving manually curated registry metadata when existing rows are present.

Usage:
  julia --project=. scripts/registry/sync_parameters.jl
  julia --project=. scripts/registry/sync_parameters.jl --check
  julia --project=. scripts/registry/sync_parameters.jl --output docs/registry/data/parameters.yaml
"""

module ParameterRegistrySync

using Dates
using JSON3
using YAML

include(joinpath(@__DIR__, "..", "..", "src", "econsim", "EconSim.jl"))
using .EconSim

include(joinpath(@__DIR__, "validate_registries.jl"))
using .RegistryValidator

export DEFAULT_PARAMETERS_PATH,
       DEFAULT_SCHEMA_PATH,
       RuntimeParameterLeaf,
       collect_runtime_parameter_rows,
       load_registry_rows,
       sync_parameter_registry,
       main

const ROOT_DIR = normpath(joinpath(@__DIR__, "..", ".."))
const DEFAULT_PARAMETERS_PATH = joinpath(ROOT_DIR, "docs", "registry", "data", "parameters.yaml")
const DEFAULT_SCHEMA_PATH = joinpath(ROOT_DIR, "docs", "registry", "schemas", "parameter_registry.schema.json")

const PARAM_ROW_KEYS = (
    "id",
    "runtime_group",
    "runtime_path",
    "type",
    "default_source",
    "units",
    "scaling_class",
    "plausible_min",
    "plausible_max",
    "owner",
    "status",
    "linked_rule_ids",
    "linked_invariant_ids",
    "evidence_ids",
    "assumption_note",
    "last_reviewed",
)

Base.@kwdef struct RuntimeParameterLeaf
    runtime_group::String
    runtime_path::String
    value::Any
    julia_type::DataType
end

function _is_local_struct_type(T)::Bool
    return T isa DataType &&
           isstructtype(T) &&
           parentmodule(T) == EconSim &&
           fieldcount(T) > 0
end

function _normalize_dict(value, context::String)::Dict{String, Any}
    if value isa NamedTuple
        return Dict{String, Any}(string(k) => v for (k, v) in pairs(value))
    elseif value isa AbstractDict
        return Dict{String, Any}(string(k) => v for (k, v) in pairs(value))
    end

    error("expected dictionary at $context, got $(typeof(value))")
end

function _normalize_rows(raw_rows)::Vector{Dict{String, Any}}
    if isnothing(raw_rows)
        return Dict{String, Any}[]
    elseif raw_rows isa AbstractVector
        return [_normalize_dict(row, "registry row") for row in raw_rows]
    end

    error("parameter registry must be an array of rows; got $(typeof(raw_rows))")
end

function load_registry_rows(path::AbstractString)::Vector{Dict{String, Any}}
    if !isfile(path)
        return Dict{String, Any}[]
    end

    raw = YAML.load_file(path)
    return _normalize_rows(raw)
end

function _collect_leaf_rows!(rows::Vector{RuntimeParameterLeaf}, value, runtime_group::String, runtime_path::String)
    T = typeof(value)

    if _is_local_struct_type(T)
        for field in fieldnames(T)
            field_value = getfield(value, field)
            _collect_leaf_rows!(rows, field_value, runtime_group, "$runtime_path.$(field)")
        end
    else
        push!(rows, RuntimeParameterLeaf(
            runtime_group = runtime_group,
            runtime_path = runtime_path,
            value = value,
            julia_type = T,
        ))
    end
end

function collect_runtime_parameter_rows()::Vector{RuntimeParameterLeaf}
    runtime = EconSim.resolve_runtime_parameter_set(
        preset = "none",
        use_parameters_file = false,
    )

    rows = RuntimeParameterLeaf[]

    for spec in EconSim.RUNTIME_PARAMETER_SPECS
        value = spec.key == :params ? runtime.params : getproperty(runtime.step_kwargs, spec.key)
        _collect_leaf_rows!(rows, value, spec.group, spec.group)
    end

    sort!(rows; by = row -> row.runtime_path)
    return rows
end

function _normalize_string_array(value)::Vector{String}
    if isnothing(value)
        return String[]
    elseif value isa AbstractVector
        out = String[]
        for item in value
            push!(out, string(item))
        end
        unique!(out)
        sort!(out)
        return out
    end

    return [string(value)]
end

function _normalize_date_string(value, fallback::String)::String
    if value isa AbstractString
        stripped = strip(value)
        if !isempty(stripped)
            try
                Date(stripped, dateformat"yyyy-mm-dd")
                return stripped
            catch
            end
        end
    end

    return fallback
end

function _registry_type(leaf::RuntimeParameterLeaf)::String
    value = leaf.value

    if value isa Bool
        return "Bool"
    elseif value isa Integer
        return "Int"
    elseif value isa AbstractFloat
        return "Float64"
    elseif value isa AbstractString
        return "String"
    elseif value isa Symbol || value isa Base.Enums.Enum
        return "Enum"
    elseif value isa AbstractVector
        if all(item -> item isa Real, value)
            return "Float64"
        end
        return "String"
    end

    return "String"
end

function _dimensionless_path(path::String)::Bool
    lowercase_path = lowercase(path)
    return occursin(r"rate|ratio|share|prob|probability|fraction|elasticity|multiplier|volatility|persistence|threshold|floor|cap|markup|stickiness|sensitivity|spread|coverage|ltv|dti|pct", lowercase_path)
end

function _monetary_path(path::String)::Bool
    lowercase_path = lowercase(path)
    return occursin(r"wage|income|cash|wealth|debt|loan|price|cost|spend|purchase|amount|benefit|grant|contract|revenue|gdp|capital|reserve|asset|liabilit|balance_sheet", lowercase_path)
end

function _population_path(path::String)::Bool
    lowercase_path = lowercase(path)
    return occursin(r"n_households|n_firms|population|households|firms|workers|jobs|count", lowercase_path)
end

function _infer_units(leaf::RuntimeParameterLeaf)::String
    path = leaf.runtime_path
    value = leaf.value

    if _dimensionless_path(path)
        return "ratio"
    elseif occursin(r"month|months|period|duration", lowercase(path))
        return "months"
    elseif _population_path(path) && value isa Integer
        return "count"
    elseif _monetary_path(path)
        return "usd_month"
    end

    return "index"
end

function _infer_scaling_class(leaf::RuntimeParameterLeaf)::String
    path = leaf.runtime_path

    if _population_path(path)
        return "population_scaled"
    elseif _dimensionless_path(path) || leaf.value isa Bool || leaf.value isa Symbol
        return "dimensionless"
    elseif _monetary_path(path)
        return "wage_scaled"
    end

    return "derived"
end

function _fallback_bounds(value)
    if value isa Bool
        return (0.0, 1.0)
    elseif value isa Integer
        v = Float64(value)
        if v >= 0
            return (0.0, max(v * 3.0, 1.0))
        end
        return (v * 3.0, max(abs(v), 1.0))
    elseif value isa AbstractFloat
        v = Float64(value)
        if !isfinite(v)
            return (0.0, 1.0)
        elseif v == 0.0
            return (0.0, 1.0)
        elseif v > 0.0
            return (0.0, max(v * 3.0, 1.0))
        end
        return (v * 3.0, max(abs(v), 1.0))
    elseif value isa AbstractVector && !isempty(value) && all(x -> x isa Real, value)
        numeric = Float64.(value)
        lo = minimum(numeric)
        hi = maximum(numeric)
        if lo == hi
            span = max(abs(lo) * 0.1, 1e-6)
            return (lo - span, hi + span)
        end
        return (lo, hi)
    end

    return (0.0, 1.0)
end

function _infer_bounds(leaf::RuntimeParameterLeaf)::Tuple{Float64, Float64}
    defaults = _fallback_bounds(leaf.value)
    constraint = get(EconSim.RUNTIME_RANGE_CONSTRAINTS, leaf.runtime_path, nothing)

    if isnothing(constraint)
        lo, hi = defaults
        return lo <= hi ? (lo, hi) : (hi, lo)
    end

    lo = isnothing(constraint.min) ? defaults[1] : Float64(constraint.min)
    hi = isnothing(constraint.max) ? defaults[2] : Float64(constraint.max)

    if lo > hi
        lo, hi = hi, lo
    end

    return (lo, hi)
end

function _default_assumption_note(leaf::RuntimeParameterLeaf)::String
    if leaf.value isa AbstractVector
        return "AUTO-GENERATED: vector-typed runtime parameter; document element semantics and add evidence links."
    end

    return "AUTO-GENERATED: add evidence_ids or replace with a domain-specific assumption_note."
end

function _normalize_number(value, fallback::Float64)::Float64
    if value isa Real && !(value isa Bool)
        as_float = Float64(value)
        if isfinite(as_float)
            return as_float
        end
    end

    return fallback
end

function _ordered_row_dict(row::Dict{String, Any})::Dict{String, Any}
    ordered = Dict{String, Any}()
    for key in PARAM_ROW_KEYS
        ordered[key] = row[key]
    end
    return ordered
end

function _canonical_row(row::Dict{String, Any})::Dict{String, Any}
    ordered = Dict{String, Any}()

    for key in PARAM_ROW_KEYS
        if key in ("linked_rule_ids", "linked_invariant_ids", "evidence_ids")
            ordered[key] = _normalize_string_array(get(row, key, String[]))
        elseif key in ("plausible_min", "plausible_max")
            ordered[key] = _normalize_number(get(row, key, 0.0), 0.0)
        elseif key == "last_reviewed"
            ordered[key] = _normalize_date_string(get(row, key, "1970-01-01"), "1970-01-01")
        else
            ordered[key] = string(get(row, key, ""))
        end
    end

    return ordered
end

function _build_row(leaf::RuntimeParameterLeaf, existing_by_id::Dict{String, Dict{String, Any}}, review_date::String)::Dict{String, Any}
    id = "param.$(leaf.runtime_path)"
    existing = get(existing_by_id, id, Dict{String, Any}())

    inferred_min, inferred_max = _infer_bounds(leaf)
    evidence_ids = _normalize_string_array(get(existing, "evidence_ids", String[]))

    row = Dict{String, Any}(
        "id" => id,
        "runtime_group" => leaf.runtime_group,
        "runtime_path" => leaf.runtime_path,
        "type" => _registry_type(leaf),
        "default_source" => "code_generated",
        "units" => string(get(existing, "units", _infer_units(leaf))),
        "scaling_class" => string(get(existing, "scaling_class", _infer_scaling_class(leaf))),
        "plausible_min" => _normalize_number(get(existing, "plausible_min", inferred_min), inferred_min),
        "plausible_max" => _normalize_number(get(existing, "plausible_max", inferred_max), inferred_max),
        "owner" => string(get(existing, "owner", "unassigned")),
        "status" => string(get(existing, "status", "active")),
        "linked_rule_ids" => _normalize_string_array(get(existing, "linked_rule_ids", String[])),
        "linked_invariant_ids" => _normalize_string_array(get(existing, "linked_invariant_ids", String[])),
        "evidence_ids" => evidence_ids,
        "assumption_note" => string(get(existing, "assumption_note", _default_assumption_note(leaf))),
        "last_reviewed" => _normalize_date_string(get(existing, "last_reviewed", review_date), review_date),
    )

    if row["plausible_min"] > row["plausible_max"]
        lo = row["plausible_max"]
        hi = row["plausible_min"]
        row["plausible_min"] = lo
        row["plausible_max"] = hi
    end

    if !isempty(evidence_ids)
        row["assumption_note"] = string(get(existing, "assumption_note", ""))
    elseif isempty(strip(row["assumption_note"]))
        row["assumption_note"] = _default_assumption_note(leaf)
    end

    return _ordered_row_dict(row)
end

function _canonical_json(rows::Vector{Dict{String, Any}})::String
    canonical_rows = [_canonical_row(row) for row in rows]
    sorted_rows = sort(canonical_rows; by = row -> row["id"])
    return JSON3.write(sorted_rows)
end

function _validated_rows(rows::Vector{Dict{String, Any}}, schema_path::AbstractString)
    mktempdir() do tmp
        temp_path = joinpath(tmp, "parameters.yaml")
        YAML.write_file(temp_path, rows)
        report = RegistryValidator.validate_registry_file("parameter_registry", temp_path, schema_path)
        if !isempty(report.errors)
            joined = join(report.errors, "\n")
            error("generated parameter registry failed schema validation:\n$joined")
        end
    end
end

function sync_parameter_registry(; output_path::AbstractString = DEFAULT_PARAMETERS_PATH,
                                 schema_path::AbstractString = DEFAULT_SCHEMA_PATH,
                                 check::Bool = false)
    leaves = collect_runtime_parameter_rows()
    existing_rows = load_registry_rows(output_path)
    existing_by_id = Dict{String, Dict{String, Any}}()
    for row in existing_rows
        haskey(row, "id") || continue
        existing_by_id[string(row["id"])] = Dict{String, Any}(row)
    end
    review_date = Dates.format(Dates.today(), dateformat"yyyy-mm-dd")

    generated_rows = Dict{String, Any}[]
    for leaf in leaves
        push!(generated_rows, _build_row(leaf, existing_by_id, review_date))
    end

    _validated_rows(generated_rows, schema_path)

    existing_canonical = _canonical_json(existing_rows)
    generated_canonical = _canonical_json(generated_rows)
    changed = existing_canonical != generated_canonical

    if check
        return (
            changed = changed,
            rows = generated_rows,
            runtime_count = length(leaves),
            path = output_path,
        )
    end

    mkpath(dirname(output_path))
    YAML.write_file(output_path, generated_rows)

    return (
        changed = changed,
        rows = generated_rows,
        runtime_count = length(leaves),
        path = output_path,
    )
end

function _print_usage()
    println("Usage:")
    println("  julia --project=. scripts/registry/sync_parameters.jl [options]")
    println()
    println("Options:")
    println("  --check           Do not write files; fail if generated output differs")
    println("  --output PATH     Override output path (default docs/registry/data/parameters.yaml)")
    println("  --schema PATH     Override parameter schema path")
    println("  -h, --help        Show this help message")
end

function _parse_args(args::Vector{String})
    check = false
    output_path = DEFAULT_PARAMETERS_PATH
    schema_path = DEFAULT_SCHEMA_PATH

    i = 1
    while i <= length(args)
        arg = args[i]

        if arg == "--check"
            check = true
        elseif arg == "--output"
            i += 1
            i <= length(args) || error("missing value after --output")
            output_path = args[i]
        elseif startswith(arg, "--output=")
            output_path = split(arg, "=", limit = 2)[2]
        elseif arg == "--schema"
            i += 1
            i <= length(args) || error("missing value after --schema")
            schema_path = args[i]
        elseif startswith(arg, "--schema=")
            schema_path = split(arg, "=", limit = 2)[2]
        elseif arg == "-h" || arg == "--help"
            return nothing
        else
            error("unknown argument: $arg")
        end

        i += 1
    end

    return (
        check = check,
        output_path = output_path,
        schema_path = schema_path,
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

    result = try
        sync_parameter_registry(
            output_path = parsed.output_path,
            schema_path = parsed.schema_path,
            check = parsed.check,
        )
    catch err
        println(stderr, "parameter sync failed: $(sprint(showerror, err))")
        return 1
    end

    if parsed.check
        if result.changed
            println(stderr, "Parameter registry is stale: $(result.path)")
            println(stderr, "Run: julia --project=. scripts/registry/sync_parameters.jl")
            return 1
        end

        println("Parameter registry is up to date ($(result.runtime_count) runtime paths).")
        return 0
    end

    status = result.changed ? "updated" : "unchanged"
    println("Parameter registry $status: $(result.path)")
    println("Rows: $(length(result.rows)) (runtime paths: $(result.runtime_count))")
    return 0
end

end # module ParameterRegistrySync

if abspath(PROGRAM_FILE) == @__FILE__
    exit(ParameterRegistrySync.main())
end
