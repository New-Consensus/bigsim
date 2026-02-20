#!/usr/bin/env julia
"""
Validate realism registry data files against v1 JSON schemas.

Usage:
  julia --project=. scripts/registry/validate_registries.jl
  julia --project=. scripts/registry/validate_registries.jl --strict-data
  julia --project=. scripts/registry/validate_registries.jl --schema-dir PATH --data-dir PATH
"""

module RegistryValidator

using Dates
using JSON3
using YAML

export DEFAULT_SCHEMA_DIR,
       DEFAULT_DATA_DIR,
       REGISTRY_SPECS,
       RegistryReport,
       ValidationSummary,
       validate_registry_file,
       validate_all_registries,
       main

const ROOT_DIR = normpath(joinpath(@__DIR__, "..", ".."))
const DEFAULT_SCHEMA_DIR = joinpath(ROOT_DIR, "docs", "registry", "schemas")
const DEFAULT_DATA_DIR = joinpath(ROOT_DIR, "docs", "registry", "data")

const REGISTRY_SPECS = (
    (name = "parameter_registry", schema = "parameter_registry.schema.json", data = "parameters.yaml"),
    (name = "rule_registry", schema = "rule_registry.schema.json", data = "rules.yaml"),
    (name = "entity_registry", schema = "entity_registry.schema.json", data = "entities.yaml"),
    (name = "flow_registry", schema = "flow_registry.schema.json", data = "flows.yaml"),
    (name = "invariant_registry", schema = "invariant_registry.schema.json", data = "invariants.yaml"),
    (name = "evidence_registry", schema = "evidence_registry.schema.json", data = "evidence.yaml"),
)

const REQUIRED_MAJOR_STEP_PHASES = Set{String}([
    "Step 1-2b Banking",
    "Step 3-5f Production",
    "Step 6-7b Wage/Labor",
    "Step 8-9a3 Fiscal",
    "Step 9b-12 Housing/Goods",
    "Step 13-14 Profit/Investment",
    "Step 15-17 Stabilizer/Accounting",
])

Base.@kwdef struct RegistryReport
    registry::String
    schema_path::String
    data_path::String
    errors::Vector{String} = String[]
    warnings::Vector{String} = String[]
end

Base.@kwdef struct ValidationSummary
    reports::Vector{RegistryReport} = RegistryReport[]
    total_errors::Int = 0
    total_warnings::Int = 0
end

function _to_plain(value)
    if value isa JSON3.Object
        converted = Dict{String, Any}()
        for (k, v) in pairs(value)
            converted[string(k)] = _to_plain(v)
        end
        return converted
    elseif value isa JSON3.Array
        return [_to_plain(v) for v in value]
    elseif value isa AbstractDict
        converted = Dict{String, Any}()
        for (k, v) in pairs(value)
            converted[string(k)] = _to_plain(v)
        end
        return converted
    elseif value isa AbstractVector
        return [_to_plain(v) for v in value]
    else
        return value
    end
end

function _value_type_name(value)
    if value === nothing
        return "null"
    elseif value isa AbstractDict
        return "object"
    elseif value isa AbstractVector
        return "array"
    elseif value isa AbstractString
        return "string"
    elseif value isa Bool
        return "boolean"
    elseif value isa Integer
        return "integer"
    elseif value isa Real
        return "number"
    else
        return string(typeof(value))
    end
end

function _as_schema_dict(value, context::AbstractString)::Dict{String, Any}
    if value isa AbstractDict
        return Dict{String, Any}(string(k) => v for (k, v) in pairs(value))
    end
    error("$context expected an object, got $(_value_type_name(value))")
end

function load_document(path::AbstractString)
    if !isfile(path)
        error("file not found: $path")
    end

    lower = lowercase(path)
    if endswith(lower, ".yaml") || endswith(lower, ".yml")
        return _to_plain(YAML.load_file(path))
    elseif endswith(lower, ".json")
        return _to_plain(JSON3.read(read(path, String)))
    end

    error("unsupported file extension: $path")
end

function _resolve_json_pointer(root::Dict{String, Any}, ref::AbstractString)
    startswith(ref, "#/") || error("only local JSON pointers are supported, got `$ref`")

    node = root
    for token in split(ref[3:end], "/")
        key = replace(replace(token, "~1" => "/"), "~0" => "~")
        if node isa AbstractDict && haskey(node, key)
            node = node[key]
        else
            error("could not resolve JSON pointer `$ref` at `$key`")
        end
    end

    return node
end

function _matches_type(value, schema_type::AbstractString)::Bool
    if schema_type == "object"
        return value isa AbstractDict
    elseif schema_type == "array"
        return value isa AbstractVector
    elseif schema_type == "string"
        return value isa AbstractString
    elseif schema_type == "number"
        return value isa Real && !(value isa Bool)
    elseif schema_type == "integer"
        return value isa Integer && !(value isa Bool)
    elseif schema_type == "boolean"
        return value isa Bool
    elseif schema_type == "null"
        return value === nothing
    end

    return false
end

function _item_fingerprint(item)
    try
        return JSON3.write(item)
    catch
        return repr(item)
    end
end

function _validate_value!(
    errors::Vector{String},
    value,
    schema::Dict{String, Any},
    path::String,
    root_schema::Dict{String, Any},
)
    if haskey(schema, "\$ref")
        ref = string(schema["\$ref"])
        resolved = _as_schema_dict(_resolve_json_pointer(root_schema, ref), "$path \$ref")
        _validate_value!(errors, value, resolved, path, root_schema)
    end

    if haskey(schema, "allOf")
        all_of = schema["allOf"]
        if all_of isa AbstractVector
            for (idx, sub_schema_raw) in enumerate(all_of)
                sub_schema = _as_schema_dict(sub_schema_raw, "$path allOf[$idx]")
                _validate_value!(errors, value, sub_schema, path, root_schema)
            end
        else
            push!(errors, "$path: allOf must be an array of schemas")
        end
    end

    if haskey(schema, "anyOf")
        any_of = schema["anyOf"]
        if any_of isa AbstractVector
            matched = false
            for (idx, sub_schema_raw) in enumerate(any_of)
                sub_schema = _as_schema_dict(sub_schema_raw, "$path anyOf[$idx]")
                candidate_errors = String[]
                _validate_value!(candidate_errors, value, sub_schema, path, root_schema)
                if isempty(candidate_errors)
                    matched = true
                    break
                end
            end
            matched || push!(errors, "$path: value does not match any anyOf branch")
        else
            push!(errors, "$path: anyOf must be an array of schemas")
        end
    end

    if haskey(schema, "oneOf")
        one_of = schema["oneOf"]
        if one_of isa AbstractVector
            match_count = 0
            for (idx, sub_schema_raw) in enumerate(one_of)
                sub_schema = _as_schema_dict(sub_schema_raw, "$path oneOf[$idx]")
                candidate_errors = String[]
                _validate_value!(candidate_errors, value, sub_schema, path, root_schema)
                isempty(candidate_errors) && (match_count += 1)
            end
            match_count == 1 || push!(errors, "$path: expected exactly one oneOf match, got $match_count")
        else
            push!(errors, "$path: oneOf must be an array of schemas")
        end
    end

    if haskey(schema, "type")
        expected_type = schema["type"]
        type_matches = if expected_type isa AbstractString
            _matches_type(value, expected_type)
        elseif expected_type isa AbstractVector
            any(t -> t isa AbstractString && _matches_type(value, t), expected_type)
        else
            false
        end

        if !type_matches
            expected_text = expected_type isa AbstractVector ? join(string.(expected_type), " | ") : string(expected_type)
            push!(errors, "$path: expected type $expected_text, got $(_value_type_name(value))")
            return
        end
    end

    if haskey(schema, "const") && !isequal(value, schema["const"])
        push!(errors, "$path: expected constant value `$(schema["const"])`, got `$(value)`")
    end

    if haskey(schema, "enum")
        enum_values = schema["enum"]
        if enum_values isa AbstractVector
            value in enum_values || push!(errors, "$path: value `$(value)` is not in enum $(enum_values)")
        else
            push!(errors, "$path: enum must be an array")
        end
    end

    if value isa AbstractString
        if haskey(schema, "minLength")
            min_length = Int(schema["minLength"])
            length(value) >= min_length || push!(errors, "$path: string length must be >= $min_length")
        end

        if haskey(schema, "maxLength")
            max_length = Int(schema["maxLength"])
            length(value) <= max_length || push!(errors, "$path: string length must be <= $max_length")
        end

        if haskey(schema, "pattern")
            pattern_text = string(schema["pattern"])
            pattern = Regex(pattern_text)
            isnothing(match(pattern, value)) &&
                push!(errors, "$path: value `$value` does not match pattern `$pattern_text`")
        end

        if get(schema, "format", nothing) == "date"
            try
                Date(value, dateformat"yyyy-mm-dd")
            catch
                push!(errors, "$path: date must use yyyy-mm-dd format")
            end
        end
    end

    if value isa Real && !(value isa Bool)
        numeric = Float64(value)

        if haskey(schema, "minimum")
            minimum_value = Float64(schema["minimum"])
            numeric >= minimum_value || push!(errors, "$path: value must be >= $minimum_value")
        end

        if haskey(schema, "maximum")
            maximum_value = Float64(schema["maximum"])
            numeric <= maximum_value || push!(errors, "$path: value must be <= $maximum_value")
        end

        if haskey(schema, "exclusiveMinimum")
            minimum_value = Float64(schema["exclusiveMinimum"])
            numeric > minimum_value || push!(errors, "$path: value must be > $minimum_value")
        end

        if haskey(schema, "exclusiveMaximum")
            maximum_value = Float64(schema["exclusiveMaximum"])
            numeric < maximum_value || push!(errors, "$path: value must be < $maximum_value")
        end
    end

    if value isa AbstractVector
        if haskey(schema, "minItems")
            min_items = Int(schema["minItems"])
            length(value) >= min_items || push!(errors, "$path: array length must be >= $min_items")
        end

        if haskey(schema, "maxItems")
            max_items = Int(schema["maxItems"])
            length(value) <= max_items || push!(errors, "$path: array length must be <= $max_items")
        end

        if get(schema, "uniqueItems", false) === true
            seen = Set{String}()
            for (idx, item) in enumerate(value)
                fingerprint = _item_fingerprint(item)
                if fingerprint in seen
                    push!(errors, "$path[$idx]: duplicate item is not allowed")
                else
                    push!(seen, fingerprint)
                end
            end
        end

        if haskey(schema, "items")
            item_schema = _as_schema_dict(schema["items"], "$path.items")
            for (idx, item) in enumerate(value)
                _validate_value!(errors, item, item_schema, "$path[$idx]", root_schema)
            end
        end
    end

    if value isa AbstractDict
        properties = if haskey(schema, "properties")
            _as_schema_dict(schema["properties"], "$path.properties")
        else
            Dict{String, Any}()
        end

        if haskey(schema, "required")
            required_keys = schema["required"]
            if required_keys isa AbstractVector
                for required_key in required_keys
                    key = string(required_key)
                    haskey(value, key) || push!(errors, "$path: missing required property `$key`")
                end
            else
                push!(errors, "$path: required must be an array")
            end
        end

        for (key, property_schema_raw) in properties
            if haskey(value, key)
                property_schema = _as_schema_dict(property_schema_raw, "$path.$key")
                _validate_value!(errors, value[key], property_schema, "$path.$key", root_schema)
            end
        end

        if get(schema, "additionalProperties", true) === false
            for key_any in keys(value)
                key = string(key_any)
                haskey(properties, key) || push!(errors, "$path.$key: additional property is not allowed")
            end
        end
    end
end

function _validate_parameter_semantics!(errors::Vector{String}, row::Dict{String, Any}, index::Int)
    row_path = "\$[$index]"

    if haskey(row, "plausible_min") && haskey(row, "plausible_max")
        min_value = row["plausible_min"]
        max_value = row["plausible_max"]

        if min_value isa Real && max_value isa Real && !(min_value isa Bool) && !(max_value isa Bool)
            min_value <= max_value ||
                push!(errors, "$row_path.plausible_min: must be <= plausible_max")
        end
    end

    if haskey(row, "evidence_ids") && row["evidence_ids"] isa AbstractVector && isempty(row["evidence_ids"])
        note = get(row, "assumption_note", nothing)
        if !(note isa AbstractString) || isempty(strip(note))
            push!(errors, "$row_path.assumption_note: required when evidence_ids is empty")
        end
    end
end

function _validate_evidence_semantics!(errors::Vector{String}, row::Dict{String, Any}, index::Int)
    row_path = "\$[$index]"

    if haskey(row, "era_start") && haskey(row, "era_end")
        start_year = row["era_start"]
        end_year = row["era_end"]

        if start_year isa Integer && end_year isa Integer
            end_year >= start_year ||
                push!(errors, "$row_path.era_end: must be >= era_start")
        end
    end
end

function _escape_regex_literal(s::AbstractString)
    return replace(s, r"([\\^$.|?*+(){}\[\]])" => s"\\\1")
end

function _resolve_function_path(function_path::AbstractString)
    match_obj = match(r"^(src\/.+\.jl)::([A-Za-z_][A-Za-z0-9_!?]*)$", function_path)
    if isnothing(match_obj)
        return (false, "", "", "must match `src/... .jl::function_name` format")
    end

    relative_path = match_obj.captures[1]
    function_name = match_obj.captures[2]
    absolute_path = normpath(joinpath(ROOT_DIR, relative_path))

    if !startswith(absolute_path, ROOT_DIR)
        return (false, relative_path, function_name, "path escapes repository root")
    end

    return (true, relative_path, function_name, "")
end

function _function_name_present(file_content::AbstractString, function_name::AbstractString)::Bool
    escaped = _escape_regex_literal(function_name)
    pattern_blocks = (
        Regex("function\\s+$escaped(?:\\b|\\s*\\()"),
        Regex("(^|\\n)\\s*$escaped\\s*\\([^\\n]*\\)\\s*=", "m"),
    )

    for pattern in pattern_blocks
        if occursin(pattern, file_content)
            return true
        end
    end

    return false
end

function _validate_rule_semantics!(
    errors::Vector{String},
    row::Dict{String, Any},
    index::Int,
    observed_phases::Set{String},
)
    row_path = "\$[$index]"

    phase = get(row, "phase", nothing)
    if phase isa AbstractString && !isempty(strip(phase))
        push!(observed_phases, strip(phase))
    end

    function_path = get(row, "function_path", nothing)
    if !(function_path isa AbstractString)
        push!(errors, "$row_path.function_path: missing or non-string function_path")
        return
    end

    ok, relative_path, function_name, reason = _resolve_function_path(function_path)
    if !ok
        push!(errors, "$row_path.function_path: $reason (`$function_path`)")
        return
    end

    absolute_path = normpath(joinpath(ROOT_DIR, relative_path))
    if !isfile(absolute_path)
        push!(errors, "$row_path.function_path: file not found `$relative_path`")
        return
    end

    file_content = read(absolute_path, String)
    if !_function_name_present(file_content, function_name)
        push!(errors, "$row_path.function_path: function `$function_name` not found in `$relative_path`")
    end
end

function _run_registry_semantic_checks!(errors::Vector{String}, registry_name::String, rows::AbstractVector)
    observed_rule_phases = Set{String}()

    for (idx, row_raw) in enumerate(rows)
        if !(row_raw isa AbstractDict)
            push!(errors, "\$[$idx]: row must be an object")
            continue
        end

        row = Dict{String, Any}(string(k) => v for (k, v) in pairs(row_raw))

        if registry_name == "parameter_registry"
            _validate_parameter_semantics!(errors, row, idx)
        elseif registry_name == "rule_registry"
            _validate_rule_semantics!(errors, row, idx, observed_rule_phases)
        elseif registry_name == "evidence_registry"
            _validate_evidence_semantics!(errors, row, idx)
        end
    end

    if registry_name == "rule_registry"
        missing_major_phases = sort!(collect(setdiff(REQUIRED_MAJOR_STEP_PHASES, observed_rule_phases)))
        for phase in missing_major_phases
            push!(errors, "\$: missing rule coverage for required major step phase `$phase`")
        end
    end
end

function validate_registry_file(
    registry_name::String,
    data_path::AbstractString,
    schema_path::AbstractString,
)::RegistryReport
    errors = String[]
    warnings = String[]

    schema = try
        _as_schema_dict(load_document(schema_path), "schema root")
    catch err
        push!(errors, "failed to load schema `$schema_path`: $(sprint(showerror, err))")
        return RegistryReport(
            registry = registry_name,
            schema_path = schema_path,
            data_path = data_path,
            errors = errors,
            warnings = warnings,
        )
    end

    data = try
        load_document(data_path)
    catch err
        push!(errors, "failed to load data `$data_path`: $(sprint(showerror, err))")
        return RegistryReport(
            registry = registry_name,
            schema_path = schema_path,
            data_path = data_path,
            errors = errors,
            warnings = warnings,
        )
    end

    _validate_value!(errors, data, schema, "\$", schema)

    if data isa AbstractVector
        _run_registry_semantic_checks!(errors, registry_name, data)
    end

    return RegistryReport(
        registry = registry_name,
        schema_path = schema_path,
        data_path = data_path,
        errors = errors,
        warnings = warnings,
    )
end

function _candidate_data_paths(data_dir::AbstractString, canonical_name::AbstractString)
    candidates = [joinpath(data_dir, canonical_name)]

    if endswith(canonical_name, ".yaml")
        stem = canonical_name[1:(end - 5)]
        push!(candidates, joinpath(data_dir, "$stem.yml"))
        push!(candidates, joinpath(data_dir, "$stem.json"))
    elseif endswith(canonical_name, ".yml")
        stem = canonical_name[1:(end - 4)]
        push!(candidates, joinpath(data_dir, "$stem.yaml"))
        push!(candidates, joinpath(data_dir, "$stem.json"))
    elseif endswith(canonical_name, ".json")
        stem = canonical_name[1:(end - 5)]
        push!(candidates, joinpath(data_dir, "$stem.yaml"))
        push!(candidates, joinpath(data_dir, "$stem.yml"))
    end

    unique!(candidates)
    return candidates
end

function _resolve_data_path(data_dir::AbstractString, canonical_name::AbstractString)
    for candidate in _candidate_data_paths(data_dir, canonical_name)
        if isfile(candidate)
            return candidate
        end
    end
    return nothing
end

function _normalize_rows(rows_raw, registry_name::String)::Vector{Dict{String, Any}}
    if isnothing(rows_raw)
        return Dict{String, Any}[]
    end

    rows_raw isa AbstractVector || error("$registry_name must be an array of rows")

    normalized = Dict{String, Any}[]
    for (idx, row_raw) in enumerate(rows_raw)
        if !(row_raw isa AbstractDict)
            error("$registry_name[$idx] must be an object row")
        end
        push!(normalized, Dict{String, Any}(string(k) => v for (k, v) in pairs(row_raw)))
    end
    return normalized
end

function _report_lookup(reports::Vector{RegistryReport})
    lookup = Dict{String, RegistryReport}()
    for report in reports
        lookup[report.registry] = report
    end
    return lookup
end

function _append_report_error!(report_lookup::Dict{String, RegistryReport}, registry_name::String, message::String)
    if haskey(report_lookup, registry_name)
        push!(report_lookup[registry_name].errors, message)
    end
end

function _extract_id_set(rows::Vector{Dict{String, Any}}, registry_name::String, report_lookup::Dict{String, RegistryReport})
    seen = Set{String}()
    duplicates = Set{String}()

    for (idx, row) in enumerate(rows)
        if !haskey(row, "id")
            _append_report_error!(report_lookup, registry_name, "\$[$idx].id: missing id")
            continue
        end

        id = string(row["id"])
        if id in seen
            push!(duplicates, id)
        else
            push!(seen, id)
        end
    end

    for id in sort!(collect(duplicates))
        _append_report_error!(report_lookup, registry_name, "\$: duplicate id `$id`")
    end

    return seen
end

function _as_string_vector(value)::Vector{String}
    if value isa AbstractVector
        return [string(v) for v in value]
    end
    return String[]
end

function _validate_id_refs!(
    report_lookup::Dict{String, RegistryReport},
    registry_name::String,
    rows::Vector{Dict{String, Any}},
    field_name::String,
    valid_ids::Set{String},
    target_label::String,
)
    for (idx, row) in enumerate(rows)
        refs = _as_string_vector(get(row, field_name, String[]))
        for ref in refs
            if !(ref in valid_ids)
                _append_report_error!(
                    report_lookup,
                    registry_name,
                    "\$[$idx].$field_name: unresolved $target_label id `$ref`",
                )
            end
        end
    end
end

function _validate_cross_registry_integrity!(
    reports::Vector{RegistryReport};
    data_dir::AbstractString,
    strict_data::Bool,
)
    report_lookup = _report_lookup(reports)
    rows_by_registry = Dict{String, Vector{Dict{String, Any}}}()
    path_by_registry = Dict{String, String}()

    for spec in REGISTRY_SPECS
        resolved = _resolve_data_path(data_dir, spec.data)
        if isnothing(resolved)
            strict_data && _append_report_error!(
                report_lookup,
                spec.name,
                "registry data missing for integrity checks",
            )
            continue
        end

        path_by_registry[spec.name] = resolved
        rows_by_registry[spec.name] = try
            _normalize_rows(load_document(resolved), spec.name)
        catch err
            _append_report_error!(
                report_lookup,
                spec.name,
                "failed to load rows for integrity checks: $(sprint(showerror, err))",
            )
            Dict{String, Any}[]
        end
    end

    parameter_rows = get(rows_by_registry, "parameter_registry", Dict{String, Any}[])
    rule_rows = get(rows_by_registry, "rule_registry", Dict{String, Any}[])
    entity_rows = get(rows_by_registry, "entity_registry", Dict{String, Any}[])
    flow_rows = get(rows_by_registry, "flow_registry", Dict{String, Any}[])
    invariant_rows = get(rows_by_registry, "invariant_registry", Dict{String, Any}[])
    evidence_rows = get(rows_by_registry, "evidence_registry", Dict{String, Any}[])

    parameter_ids = _extract_id_set(parameter_rows, "parameter_registry", report_lookup)
    rule_ids = _extract_id_set(rule_rows, "rule_registry", report_lookup)
    entity_ids = _extract_id_set(entity_rows, "entity_registry", report_lookup)
    flow_ids = _extract_id_set(flow_rows, "flow_registry", report_lookup)
    invariant_ids = _extract_id_set(invariant_rows, "invariant_registry", report_lookup)
    evidence_ids = _extract_id_set(evidence_rows, "evidence_registry", report_lookup)

    global_seen = Dict{String, String}()
    for (registry_name, id_set) in [
        ("parameter_registry", parameter_ids),
        ("rule_registry", rule_ids),
        ("entity_registry", entity_ids),
        ("flow_registry", flow_ids),
        ("invariant_registry", invariant_ids),
        ("evidence_registry", evidence_ids),
    ]
        for id in id_set
            if haskey(global_seen, id)
                _append_report_error!(
                    report_lookup,
                    registry_name,
                    "\$: id `$id` collides with $(global_seen[id])",
                )
            else
                global_seen[id] = registry_name
            end
        end
    end

    # Parameter links
    _validate_id_refs!(report_lookup, "parameter_registry", parameter_rows, "linked_rule_ids", rule_ids, "rule")
    _validate_id_refs!(report_lookup, "parameter_registry", parameter_rows, "linked_invariant_ids", invariant_ids, "invariant")
    _validate_id_refs!(report_lookup, "parameter_registry", parameter_rows, "evidence_ids", evidence_ids, "evidence")

    # Rule links
    _validate_id_refs!(report_lookup, "rule_registry", rule_rows, "touched_entities", entity_ids, "entity")
    _validate_id_refs!(report_lookup, "rule_registry", rule_rows, "touched_flows", flow_ids, "flow")
    _validate_id_refs!(report_lookup, "rule_registry", rule_rows, "evidence_ids", evidence_ids, "evidence")

    # Entity links
    _validate_id_refs!(report_lookup, "entity_registry", entity_rows, "allowed_inflows", flow_ids, "flow")
    _validate_id_refs!(report_lookup, "entity_registry", entity_rows, "allowed_outflows", flow_ids, "flow")

    # Flow source/sink + links
    for (idx, row) in enumerate(flow_rows)
        source_id = string(get(row, "source_entity_id", ""))
        sink_id = string(get(row, "sink_entity_id", ""))

        if !(source_id in entity_ids)
            _append_report_error!(
                report_lookup,
                "flow_registry",
                "\$[$idx].source_entity_id: unresolved entity id `$source_id`",
            )
        end

        if !(sink_id in entity_ids)
            _append_report_error!(
                report_lookup,
                "flow_registry",
                "\$[$idx].sink_entity_id: unresolved entity id `$sink_id`",
            )
        end
    end
    _validate_id_refs!(report_lookup, "flow_registry", flow_rows, "linked_param_ids", parameter_ids, "parameter")
    _validate_id_refs!(report_lookup, "flow_registry", flow_rows, "linked_rule_ids", rule_ids, "rule")

    # Invariant links
    _validate_id_refs!(report_lookup, "invariant_registry", invariant_rows, "linked_entity_ids", entity_ids, "entity")
    _validate_id_refs!(report_lookup, "invariant_registry", invariant_rows, "linked_flow_ids", flow_ids, "flow")
    _validate_id_refs!(report_lookup, "invariant_registry", invariant_rows, "linked_rule_ids", rule_ids, "rule")

    # Evidence links
    _validate_id_refs!(report_lookup, "evidence_registry", evidence_rows, "mapped_param_ids", parameter_ids, "parameter")
    _validate_id_refs!(report_lookup, "evidence_registry", evidence_rows, "mapped_rule_ids", rule_ids, "rule")
end

function validate_all_registries(; schema_dir::AbstractString = DEFAULT_SCHEMA_DIR,
                                  data_dir::AbstractString = DEFAULT_DATA_DIR,
                                  strict_data::Bool = false)::ValidationSummary
    reports = RegistryReport[]

    for spec in REGISTRY_SPECS
        schema_path = joinpath(schema_dir, spec.schema)
        expected_data = _candidate_data_paths(data_dir, spec.data)
        resolved_data = _resolve_data_path(data_dir, spec.data)

        if !isfile(schema_path)
            push!(reports, RegistryReport(
                registry = spec.name,
                schema_path = schema_path,
                data_path = first(expected_data),
                errors = ["schema file not found: $schema_path"],
            ))
            continue
        end

        if isnothing(resolved_data)
            message = "registry data file not found. Expected one of: $(join(expected_data, ", "))"
            if strict_data
                push!(reports, RegistryReport(
                    registry = spec.name,
                    schema_path = schema_path,
                    data_path = first(expected_data),
                    errors = [message],
                ))
            else
                push!(reports, RegistryReport(
                    registry = spec.name,
                    schema_path = schema_path,
                    data_path = first(expected_data),
                    warnings = [message],
                ))
            end
            continue
        end

        push!(reports, validate_registry_file(spec.name, resolved_data, schema_path))
    end

    _validate_cross_registry_integrity!(reports; data_dir = data_dir, strict_data = strict_data)

    total_errors = sum(length(report.errors) for report in reports)
    total_warnings = sum(length(report.warnings) for report in reports)

    return ValidationSummary(
        reports = reports,
        total_errors = total_errors,
        total_warnings = total_warnings,
    )
end

function _print_usage()
    println("Usage:")
    println("  julia --project=. scripts/registry/validate_registries.jl [options]")
    println()
    println("Options:")
    println("  --schema-dir PATH   Override schema directory")
    println("  --data-dir PATH     Override data directory")
    println("  --strict-data       Treat missing registry data files as errors")
    println("  -h, --help          Show this help message")
end

function _parse_args(args::Vector{String})
    schema_dir = DEFAULT_SCHEMA_DIR
    data_dir = DEFAULT_DATA_DIR
    strict_data = false

    i = 1
    while i <= length(args)
        arg = args[i]

        if arg == "-h" || arg == "--help"
            return nothing
        elseif arg == "--strict-data"
            strict_data = true
        elseif arg == "--schema-dir"
            i += 1
            i <= length(args) || error("missing value after --schema-dir")
            schema_dir = args[i]
        elseif startswith(arg, "--schema-dir=")
            schema_dir = split(arg, "=", limit = 2)[2]
        elseif arg == "--data-dir"
            i += 1
            i <= length(args) || error("missing value after --data-dir")
            data_dir = args[i]
        elseif startswith(arg, "--data-dir=")
            data_dir = split(arg, "=", limit = 2)[2]
        else
            error("unknown argument: $arg")
        end

        i += 1
    end

    return (
        schema_dir = schema_dir,
        data_dir = data_dir,
        strict_data = strict_data,
    )
end

function _print_report(report::RegistryReport)
    if isempty(report.errors) && isempty(report.warnings)
        return
    end

    println("[$(report.registry)]")
    println("  schema: $(report.schema_path)")
    println("  data: $(report.data_path)")

    for err in report.errors
        println("  ERROR: $err")
    end

    for warn in report.warnings
        println("  WARN:  $warn")
    end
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

    summary = validate_all_registries(
        schema_dir = parsed.schema_dir,
        data_dir = parsed.data_dir,
        strict_data = parsed.strict_data,
    )

    for report in summary.reports
        _print_report(report)
    end

    if summary.total_errors > 0
        println(stderr, "Registry validation failed with $(summary.total_errors) error(s) and $(summary.total_warnings) warning(s).")
        return 1
    end

    println("Registry validation passed with $(summary.total_warnings) warning(s).")
    return 0
end

end # module RegistryValidator

if abspath(PROGRAM_FILE) == @__FILE__
    exit(RegistryValidator.main())
end
