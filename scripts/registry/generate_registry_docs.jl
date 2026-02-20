#!/usr/bin/env julia
"""
Generate registry reference and audit dashboard markdown docs from registry YAML data.

Usage:
  julia --project=. scripts/registry/generate_registry_docs.jl
  CHECK=1 julia --project=. scripts/registry/generate_registry_docs.jl
"""

module RegistryDocsGenerator

using Dates
using Printf
using YAML

include(joinpath(@__DIR__, "check_registry_coverage.jl"))
using .RegistryCoverage

export REFERENCE_OUTPUT_PATH,
       DASHBOARD_OUTPUT_PATH,
       render_registry_reference,
       render_realism_audit_dashboard,
       main

const ROOT_DIR = normpath(joinpath(@__DIR__, "..", ".."))
const DATA_DIR = joinpath(ROOT_DIR, "docs", "registry", "data")
const REFERENCE_OUTPUT_PATH = joinpath(ROOT_DIR, "docs", "registry", "REGISTRY_REFERENCE.md")
const DASHBOARD_OUTPUT_PATH = joinpath(ROOT_DIR, "docs", "registry", "REALISM_AUDIT_DASHBOARD.md")

const REGISTRY_SPECS = (
    (key = "parameter_registry", file = "parameters.yaml", label = "Parameter Registry"),
    (key = "rule_registry", file = "rules.yaml", label = "Rule Registry"),
    (key = "entity_registry", file = "entities.yaml", label = "Entity Registry"),
    (key = "flow_registry", file = "flows.yaml", label = "Flow Registry"),
    (key = "invariant_registry", file = "invariants.yaml", label = "Invariant Registry"),
    (key = "evidence_registry", file = "evidence.yaml", label = "Evidence Registry"),
)

function _normalize_dict(value, context::String)::Dict{String, Any}
    if value isa NamedTuple
        return Dict{String, Any}(string(k) => v for (k, v) in pairs(value))
    elseif value isa AbstractDict
        return Dict{String, Any}(string(k) => v for (k, v) in pairs(value))
    end

    error("expected dictionary at $context, got $(typeof(value))")
end

function _normalize_rows(raw_rows, registry_name::String)::Vector{Dict{String, Any}}
    if isnothing(raw_rows)
        return Dict{String, Any}[]
    elseif raw_rows isa AbstractVector
        rows = Dict{String, Any}[]
        for (idx, row) in enumerate(raw_rows)
            push!(rows, _normalize_dict(row, "$registry_name[$idx]"))
        end
        return rows
    end

    error("$registry_name must be an array of rows; got $(typeof(raw_rows))")
end

function _load_registry_rows(data_dir::AbstractString = DATA_DIR)
    rows_by_registry = Dict{String, Vector{Dict{String, Any}}}()

    for spec in REGISTRY_SPECS
        path = joinpath(data_dir, spec.file)
        isfile(path) || error("registry file missing: $path")
        raw = YAML.load_file(path)
        rows = _normalize_rows(raw, spec.key)
        sort!(rows; by = row -> string(get(row, "id", "")))
        rows_by_registry[spec.key] = rows
    end

    return rows_by_registry
end

function _escape_cell(value)::String
    text = string(value)
    text = replace(text, "|" => "\\|")
    return replace(text, "\n" => " ")
end

function _as_string(value)::String
    if value === nothing
        return ""
    elseif value isa AbstractString
        return value
    elseif value isa Bool
        return value ? "true" : "false"
    elseif value isa Integer || value isa AbstractFloat
        return repr(value)
    end
    return string(value)
end

function _as_string_vector(value)::Vector{String}
    if value isa AbstractVector
        return [string(v) for v in value]
    elseif value === nothing
        return String[]
    end
    return [string(value)]
end

function _count_non_empty(rows::Vector{Dict{String, Any}}, field::String)::Int
    return count(row -> !isempty(_as_string_vector(get(row, field, String[]))), rows)
end

function _count_owner_assigned(rows::Vector{Dict{String, Any}})::Int
    return count(rows) do row
        owner = lowercase(strip(_as_string(get(row, "owner", ""))))
        !(isempty(owner) || owner == "unassigned" || owner == "tbd")
    end
end

function _percentage(numerator::Int, denominator::Int)::String
    if denominator <= 0
        return "0.0%"
    end
    return @sprintf("%.1f%%", 100 * numerator / denominator)
end

function _table(io::IO, headers::Vector{String}, rows::Vector{Vector{String}})
    println(io, "| ", join(headers, " | "), " |")
    println(io, "|", join(fill("---", length(headers)), "|"), "|")

    for row in rows
        escaped = [_escape_cell(cell) for cell in row]
        println(io, "| ", join(escaped, " | "), " |")
    end

    println(io)
end

function _bool_status(flag::Bool)::String
    return flag ? "PASS" : "FAIL"
end

function _coverage_detail(coverage_summary)::String
    parts = String[]
    push!(parts, "runtime_paths=$(coverage_summary.total_runtime_paths)")
    push!(parts, "registry_rows=$(coverage_summary.total_registry_rows)")

    issue_count = length(coverage_summary.schema_errors) +
                  length(coverage_summary.duplicate_ids) +
                  length(coverage_summary.duplicate_runtime_paths) +
                  length(coverage_summary.id_mismatches) +
                  length(coverage_summary.runtime_group_mismatches) +
                  length(coverage_summary.missing_runtime_paths) +
                  length(coverage_summary.extra_registry_paths)
    push!(parts, "issues=$issue_count")

    return join(parts, ", ")
end

function _validation_detail(validation_summary)::String
    return "errors=$(validation_summary.total_errors), warnings=$(validation_summary.total_warnings)"
end

function _registry_overview_rows(rows_by_registry::Dict{String, Vector{Dict{String, Any}}})
    rows = Vector{Vector{String}}()
    for spec in REGISTRY_SPECS
        row_count = length(get(rows_by_registry, spec.key, Dict{String, Any}[]))
        push!(rows, [spec.label, spec.file, string(row_count)])
    end
    return rows
end

function _parameter_reference_rows(parameter_rows::Vector{Dict{String, Any}})
    rows = Vector{Vector{String}}()

    for row in parameter_rows
        push!(rows, [
            _as_string(get(row, "id", "")),
            _as_string(get(row, "runtime_path", "")),
            _as_string(get(row, "type", "")),
            _as_string(get(row, "units", "")),
            _as_string(get(row, "scaling_class", "")),
            _as_string(get(row, "status", "")),
            _as_string(get(row, "owner", "")),
            string(length(_as_string_vector(get(row, "linked_rule_ids", String[])))),
            string(length(_as_string_vector(get(row, "linked_invariant_ids", String[])))),
            string(length(_as_string_vector(get(row, "evidence_ids", String[])))),
            _as_string(get(row, "last_reviewed", "")),
        ])
    end

    return rows
end

function _rule_reference_rows(rule_rows::Vector{Dict{String, Any}})
    rows = Vector{Vector{String}}()

    for row in rule_rows
        push!(rows, [
            _as_string(get(row, "id", "")),
            _as_string(get(row, "phase", "")),
            _as_string(get(row, "function_path", "")),
            string(length(_as_string_vector(get(row, "touched_entities", String[])))),
            string(length(_as_string_vector(get(row, "touched_flows", String[])))),
            string(length(_as_string_vector(get(row, "expected_directions", String[])))),
            string(length(_as_string_vector(get(row, "evidence_ids", String[])))),
            _as_string(get(row, "owner", "")),
        ])
    end

    return rows
end

function _entity_reference_rows(entity_rows::Vector{Dict{String, Any}})
    rows = Vector{Vector{String}}()

    for row in entity_rows
        push!(rows, [
            _as_string(get(row, "id", "")),
            _as_string(get(row, "class", "")),
            _as_string(get(row, "objective", "")),
            string(length(_as_string_vector(get(row, "state_struct_paths", String[])))),
            string(length(_as_string_vector(get(row, "stocks", String[])))),
            string(length(_as_string_vector(get(row, "allowed_inflows", String[])))),
            string(length(_as_string_vector(get(row, "allowed_outflows", String[])))),
        ])
    end

    return rows
end

function _flow_reference_rows(flow_rows::Vector{Dict{String, Any}})
    rows = Vector{Vector{String}}()

    for row in flow_rows
        push!(rows, [
            _as_string(get(row, "id", "")),
            _as_string(get(row, "phase", "")),
            _as_string(get(row, "source_entity_id", "")),
            _as_string(get(row, "sink_entity_id", "")),
            _as_string(get(row, "instrument", "")),
            _as_string(get(row, "conservation_treatment", "")),
            _as_string(get(row, "gdp_treatment", "")),
            _as_string(get(row, "function_path", "")),
        ])
    end

    return rows
end

function _invariant_reference_rows(invariant_rows::Vector{Dict{String, Any}})
    rows = Vector{Vector{String}}()

    for row in invariant_rows
        push!(rows, [
            _as_string(get(row, "id", "")),
            _as_string(get(row, "scope", "")),
            _as_string(get(row, "severity", "")),
            _as_string(get(row, "test_path", "")),
            _as_string(get(row, "tolerance", "")),
            string(length(_as_string_vector(get(row, "linked_entity_ids", String[])))),
            string(length(_as_string_vector(get(row, "linked_flow_ids", String[])))),
            string(length(_as_string_vector(get(row, "linked_rule_ids", String[])))),
        ])
    end

    return rows
end

function _evidence_reference_rows(evidence_rows::Vector{Dict{String, Any}})
    rows = Vector{Vector{String}}()

    for row in evidence_rows
        era_start = _as_string(get(row, "era_start", ""))
        era_end = _as_string(get(row, "era_end", ""))
        era_range = isempty(era_start) && isempty(era_end) ? "" : "$(era_start)-$(era_end)"

        push!(rows, [
            _as_string(get(row, "id", "")),
            _as_string(get(row, "source_type", "")),
            _as_string(get(row, "confidence", "")),
            era_range,
            _as_string(get(row, "title", "")),
            string(length(_as_string_vector(get(row, "mapped_param_ids", String[])))),
            string(length(_as_string_vector(get(row, "mapped_rule_ids", String[])))),
        ])
    end

    return rows
end

function render_registry_reference(rows_by_registry::Dict{String, Vector{Dict{String, Any}}})::String
    io = IOBuffer()
    generated_at = Dates.format(now(), dateformat"yyyy-mm-dd HH:MM:SS")

    parameter_rows = rows_by_registry["parameter_registry"]
    rule_rows = rows_by_registry["rule_registry"]
    entity_rows = rows_by_registry["entity_registry"]
    flow_rows = rows_by_registry["flow_registry"]
    invariant_rows = rows_by_registry["invariant_registry"]
    evidence_rows = rows_by_registry["evidence_registry"]

    println(io, "# Realism Registry Reference")
    println(io)
    println(io, "> **Generated**: $generated_at")
    println(io, "> **Source of truth**: `docs/registry/data/*.yaml`")
    println(io, "> **Generator**: `scripts/registry/generate_registry_docs.jl`")
    println(io)
    println(io, "This file is generated. Edit registry YAML files or generation logic, then regenerate.")
    println(io)

    println(io, "## Registry Row Counts")
    println(io)
    _table(io, ["Registry", "Data file", "Rows"], _registry_overview_rows(rows_by_registry))

    println(io, "## Parameter Registry")
    println(io)
    _table(
        io,
        ["ID", "Runtime path", "Type", "Units", "Scaling", "Status", "Owner", "Rule links", "Invariant links", "Evidence links", "Last reviewed"],
        _parameter_reference_rows(parameter_rows),
    )

    println(io, "## Rule Registry")
    println(io)
    _table(
        io,
        ["ID", "Phase", "Function path", "Entities", "Flows", "Directions", "Evidence", "Owner"],
        _rule_reference_rows(rule_rows),
    )

    println(io, "## Entity Registry")
    println(io)
    _table(
        io,
        ["ID", "Class", "Objective", "Struct paths", "Stocks", "Inflows", "Outflows"],
        _entity_reference_rows(entity_rows),
    )

    println(io, "## Flow Registry")
    println(io)
    _table(
        io,
        ["ID", "Phase", "Source entity", "Sink entity", "Instrument", "Conservation", "GDP", "Function path"],
        _flow_reference_rows(flow_rows),
    )

    println(io, "## Invariant Registry")
    println(io)
    _table(
        io,
        ["ID", "Scope", "Severity", "Test path", "Tolerance", "Entities", "Flows", "Rules"],
        _invariant_reference_rows(invariant_rows),
    )

    println(io, "## Evidence Registry")
    println(io)
    _table(
        io,
        ["ID", "Source type", "Confidence", "Era", "Title", "Param links", "Rule links"],
        _evidence_reference_rows(evidence_rows),
    )

    return String(take!(io))
end

function _frequency_rows(values::Vector{String})
    counts = Dict{String, Int}()
    for value in values
        counts[value] = get(counts, value, 0) + 1
    end

    rows = Vector{Vector{String}}()
    for key in sort!(collect(keys(counts)))
        push!(rows, [key, string(counts[key])])
    end

    return rows
end

function _metric_row(metric::String, numerator::Int, denominator::Int)
    return [metric, string(numerator), string(denominator), _percentage(numerator, denominator)]
end

function render_realism_audit_dashboard(
    rows_by_registry::Dict{String, Vector{Dict{String, Any}}};
    validation_summary,
    coverage_summary,
)::String
    io = IOBuffer()
    generated_at = Dates.format(now(), dateformat"yyyy-mm-dd HH:MM:SS")

    parameter_rows = rows_by_registry["parameter_registry"]
    rule_rows = rows_by_registry["rule_registry"]
    entity_rows = rows_by_registry["entity_registry"]
    flow_rows = rows_by_registry["flow_registry"]
    invariant_rows = rows_by_registry["invariant_registry"]
    evidence_rows = rows_by_registry["evidence_registry"]

    total_parameters = length(parameter_rows)
    total_rules = length(rule_rows)
    total_entities = length(entity_rows)
    total_flows = length(flow_rows)
    total_invariants = length(invariant_rows)
    total_evidence = length(evidence_rows)

    println(io, "# Realism Audit Dashboard")
    println(io)
    println(io, "> **Generated**: $generated_at")
    println(io, "> **Source of truth**: `docs/registry/data/*.yaml` + registry validators")
    println(io, "> **Generator**: `scripts/registry/generate_registry_docs.jl`")
    println(io)
    println(io, "This file is generated. It tracks integrity and metadata-coverage signals for registry rollout gating.")
    println(io)

    println(io, "## Gate Snapshot")
    println(io)

    gate_rows = Vector{Vector{String}}()
    push!(gate_rows, [
        "Schema + cross-registry integrity",
        _bool_status(validation_summary.total_errors == 0),
        _validation_detail(validation_summary),
    ])
    push!(gate_rows, [
        "Runtime parameter coverage",
        _bool_status(coverage_summary.ok),
        _coverage_detail(coverage_summary),
    ])
    push!(gate_rows, [
        "Generated docs freshness",
        "PASS",
        "Checked via CHECK=1 mode for parameter reference and registry docs.",
    ])
    _table(io, ["Gate", "Status", "Detail"], gate_rows)

    println(io, "## Registry Totals")
    println(io)
    totals_rows = [
        ["Parameters", string(total_parameters)],
        ["Rules", string(total_rules)],
        ["Entities", string(total_entities)],
        ["Flows", string(total_flows)],
        ["Invariants", string(total_invariants)],
        ["Evidence rows", string(total_evidence)],
    ]
    _table(io, ["Registry", "Count"], totals_rows)

    println(io, "## Parameter Metadata Coverage")
    println(io)
    parameter_metrics = [
        _metric_row("Rows with linked_rule_ids", _count_non_empty(parameter_rows, "linked_rule_ids"), total_parameters),
        _metric_row("Rows with linked_invariant_ids", _count_non_empty(parameter_rows, "linked_invariant_ids"), total_parameters),
        _metric_row("Rows with evidence_ids", _count_non_empty(parameter_rows, "evidence_ids"), total_parameters),
        _metric_row("Rows with non-empty assumption_note", count(r -> !isempty(strip(_as_string(get(r, "assumption_note", "")))), parameter_rows), total_parameters),
        _metric_row("Rows with owner assigned", _count_owner_assigned(parameter_rows), total_parameters),
    ]
    _table(io, ["Metric", "Rows", "Total", "Coverage"], parameter_metrics)

    println(io, "## Rule Registry Linkage Coverage")
    println(io)
    rule_metrics = [
        _metric_row("Rows with touched_entities", _count_non_empty(rule_rows, "touched_entities"), total_rules),
        _metric_row("Rows with touched_flows", _count_non_empty(rule_rows, "touched_flows"), total_rules),
        _metric_row("Rows with expected_directions", _count_non_empty(rule_rows, "expected_directions"), total_rules),
        _metric_row("Rows with failure_modes", _count_non_empty(rule_rows, "failure_modes"), total_rules),
        _metric_row("Rows with evidence_ids", _count_non_empty(rule_rows, "evidence_ids"), total_rules),
        _metric_row("Rows with owner assigned", _count_owner_assigned(rule_rows), total_rules),
    ]
    _table(io, ["Metric", "Rows", "Total", "Coverage"], rule_metrics)

    println(io, "## Entity, Flow, and Invariant Linkage Coverage")
    println(io)
    efi_metrics = [
        _metric_row("Entity rows with allowed_inflows", _count_non_empty(entity_rows, "allowed_inflows"), total_entities),
        _metric_row("Entity rows with allowed_outflows", _count_non_empty(entity_rows, "allowed_outflows"), total_entities),
        _metric_row("Flow rows with linked_param_ids", _count_non_empty(flow_rows, "linked_param_ids"), total_flows),
        _metric_row("Flow rows with linked_rule_ids", _count_non_empty(flow_rows, "linked_rule_ids"), total_flows),
        _metric_row("Invariant rows with linked_entity_ids", _count_non_empty(invariant_rows, "linked_entity_ids"), total_invariants),
        _metric_row("Invariant rows with linked_flow_ids", _count_non_empty(invariant_rows, "linked_flow_ids"), total_invariants),
        _metric_row("Invariant rows with linked_rule_ids", _count_non_empty(invariant_rows, "linked_rule_ids"), total_invariants),
    ]
    _table(io, ["Metric", "Rows", "Total", "Coverage"], efi_metrics)

    println(io, "## Evidence Mapping Coverage")
    println(io)
    evidence_metrics = [
        _metric_row("Evidence rows with mapped_param_ids", _count_non_empty(evidence_rows, "mapped_param_ids"), total_evidence),
        _metric_row("Evidence rows with mapped_rule_ids", _count_non_empty(evidence_rows, "mapped_rule_ids"), total_evidence),
    ]
    _table(io, ["Metric", "Rows", "Total", "Coverage"], evidence_metrics)

    println(io, "## Distribution Snapshots")
    println(io)

    println(io, "### Parameter status")
    println(io)
    parameter_status_values = [_as_string(get(row, "status", "")) for row in parameter_rows]
    _table(io, ["Status", "Rows"], _frequency_rows(parameter_status_values))

    println(io, "### Invariant severity")
    println(io)
    invariant_severity_values = [_as_string(get(row, "severity", "")) for row in invariant_rows]
    _table(io, ["Severity", "Rows"], _frequency_rows(invariant_severity_values))

    println(io, "### Evidence confidence")
    println(io)
    evidence_confidence_values = [_as_string(get(row, "confidence", "")) for row in evidence_rows]
    _table(io, ["Confidence", "Rows"], _frequency_rows(evidence_confidence_values))

    println(io, "## Open Hygiene Signals")
    println(io)
    auto_assumption_count = count(row -> startswith(_as_string(get(row, "assumption_note", "")), "AUTO-GENERATED:"), parameter_rows)
    rule_missing_touched_entities = total_rules - _count_non_empty(rule_rows, "touched_entities")
    rule_missing_touched_flows = total_rules - _count_non_empty(rule_rows, "touched_flows")

    hygiene_rows = [
        ["Parameter rows with AUTO-GENERATED assumption_note", string(auto_assumption_count), string(total_parameters), _percentage(auto_assumption_count, total_parameters)],
        ["Rule rows missing touched_entities", string(rule_missing_touched_entities), string(total_rules), _percentage(rule_missing_touched_entities, total_rules)],
        ["Rule rows missing touched_flows", string(rule_missing_touched_flows), string(total_rules), _percentage(rule_missing_touched_flows, total_rules)],
    ]
    _table(io, ["Signal", "Rows", "Total", "Rate"], hygiene_rows)

    println(io, "## Registry Validation Breakdown")
    println(io)

    report_rows = Vector{Vector{String}}()
    for report in validation_summary.reports
        status = isempty(report.errors) ? (isempty(report.warnings) ? "PASS" : "WARN") : "FAIL"
        push!(report_rows, [
            report.registry,
            status,
            string(length(report.errors)),
            string(length(report.warnings)),
            basename(report.data_path),
            basename(report.schema_path),
        ])
    end
    _table(io, ["Registry", "Status", "Errors", "Warnings", "Data file", "Schema file"], report_rows)

    return String(take!(io))
end

function _normalize_for_check(content::String)::String
    lines = split(content, '\n')
    for i in eachindex(lines)
        if startswith(lines[i], "> **Generated**:")
            lines[i] = "> **Generated**: <normalized>"
        end
    end
    return join(lines, "\n")
end

function _is_check_mode()::Bool
    check_raw = lowercase(strip(get(ENV, "CHECK", "0")))
    return check_raw in ("1", "true", "yes", "on")
end

function _render_outputs()
    rows_by_registry = _load_registry_rows(DATA_DIR)
    validation_summary = RegistryCoverage.RegistryValidator.validate_all_registries(
        schema_dir = RegistryCoverage.RegistryValidator.DEFAULT_SCHEMA_DIR,
        data_dir = DATA_DIR,
        strict_data = true,
    )
    coverage_summary = RegistryCoverage.check_parameter_registry_coverage(
        data_path = RegistryCoverage.ParameterRegistrySync.DEFAULT_PARAMETERS_PATH,
        schema_path = RegistryCoverage.ParameterRegistrySync.DEFAULT_SCHEMA_PATH,
        validate_schema = true,
    )

    reference_doc = render_registry_reference(rows_by_registry)
    dashboard_doc = render_realism_audit_dashboard(
        rows_by_registry;
        validation_summary = validation_summary,
        coverage_summary = coverage_summary,
    )

    return Dict(
        REFERENCE_OUTPUT_PATH => reference_doc,
        DASHBOARD_OUTPUT_PATH => dashboard_doc,
    )
end

function main()
    outputs = _render_outputs()

    if _is_check_mode()
        for (path, content) in outputs
            if !isfile(path)
                error("generated registry doc missing: $path")
            end

            current = read(path, String)
            if _normalize_for_check(current) != _normalize_for_check(content)
                error("registry generated docs are stale. Regenerate with: julia --project=. scripts/registry/generate_registry_docs.jl")
            end
        end

        println("Registry generated docs are up to date.")
        return
    end

    for path in sort!(collect(keys(outputs)))
        write(path, outputs[path])
        println("Wrote: $path")
    end
end

end # module RegistryDocsGenerator

if abspath(PROGRAM_FILE) == @__FILE__
    RegistryDocsGenerator.main()
end
