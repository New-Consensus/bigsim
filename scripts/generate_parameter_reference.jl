#!/usr/bin/env julia
"""
Generate docs/parameter-reference.md from code defaults.

Usage:
  julia --project=. scripts/generate_parameter_reference.jl
  CHECK=1 julia --project=. scripts/generate_parameter_reference.jl
"""

include(joinpath(@__DIR__, "..", "src", "econsim", "EconSim.jl"))
using .EconSim
using Dates

const OUTPUT_PATH = joinpath(@__DIR__, "..", "docs", "parameter-reference.md")

function _escape_cell(s::AbstractString)
    return replace(replace(s, "|" => "\\|"), "\n" => " ")
end

function _type_name(T)
    return string(T)
end

function _format_default(value)
    if value isa AbstractString
        return "\"$(value)\""
    elseif value isa Bool || value isa Integer || value isa AbstractFloat
        return repr(value)
    elseif value === nothing
        return "nothing"
    elseif isstructtype(typeof(value))
        return string(nameof(typeof(value)), "(...)")
    elseif value isa AbstractVector
        return string(typeof(value), "(len=", length(value), ")")
    elseif value isa AbstractDict
        return string(typeof(value), "(len=", length(value), ")")
    else
        return repr(value)
    end
end

function _is_local_struct_type(T)::Bool
    return T isa DataType &&
           isstructtype(T) &&
           parentmodule(T) == EconSim &&
           fieldcount(T) > 0
end

function _collect_struct_types!(ordered::Vector{DataType}, seen::Set{DataType}, T::DataType)
    if !_is_local_struct_type(T) || (T in seen)
        return
    end

    push!(ordered, T)
    push!(seen, T)

    for ft in fieldtypes(T)
        if ft isa DataType
            _collect_struct_types!(ordered, seen, ft)
        end
    end
end

function _group_specs()
    # Runtime_parameter specs are in declaration order; keep that order for docs.
    return [spec for spec in EconSim.RUNTIME_PARAMETER_SPECS]
end

function _source_hint_for_type(T::DataType)
    try
        file, line = Base.functionloc(T, Tuple{})
        return "$(basename(String(file))):$line"
    catch
        return "unknown"
    end
end

function render_parameter_reference()::String
    io = IOBuffer()
    generated_at = Dates.format(now(), dateformat"yyyy-mm-dd HH:MM:SS")

    println(io, "# CrashLab Parameter Reference")
    println(io)
    println(io, "> **Generated**: $generated_at")
    println(io, "> **Source of truth**: Julia defaults in `src/econsim/types/*.jl`")
    println(io, "> **Generator**: `scripts/generate_parameter_reference.jl`")
    println(io)
    println(io, "This file is generated. Edit parameter defaults in code, then regenerate.")
    println(io)

    specs = _group_specs()

    println(io, "## Runtime Groups")
    println(io)
    println(io, "| Group | Runtime key | Struct |")
    println(io, "|---|---|---|")
    for spec in specs
        println(
            io,
            "| `", _escape_cell(spec.group), "` | `", _escape_cell(string(spec.key)), "` | `",
            _escape_cell(string(spec.type)), "` |",
        )
    end
    println(io)

    struct_types = DataType[]
    seen = Set{DataType}()
    for spec in specs
        _collect_struct_types!(struct_types, seen, spec.type)
    end

    println(io, "## Struct Defaults")
    println(io)
    println(io, "Each table is code-derived from the no-arg constructor defaults.")
    println(io)

    for T in struct_types
        println(io, "### `", _escape_cell(string(T)), "`")
        println(io)
        println(io, "- Source hint: `", _escape_cell(_source_hint_for_type(T)), "`")
        println(io)
        println(io, "| Field | Type | Default |")
        println(io, "|---|---|---|")

        instance = try
            T()
        catch
            nothing
        end

        for (idx, field) in enumerate(fieldnames(T))
            ftype = fieldtype(T, idx)
            default_text = if instance === nothing
                "<constructor requires args>"
            else
                _format_default(getfield(instance, field))
            end

            println(
                io,
                "| `", _escape_cell(string(field)), "` | `", _escape_cell(_type_name(ftype)),
                "` | `", _escape_cell(default_text), "` |",
            )
        end
        println(io)
    end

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

function main()
    content = render_parameter_reference()
    check_mode = lowercase(strip(get(ENV, "CHECK", "0"))) in ("1", "true", "yes", "on")

    if check_mode
        if !isfile(OUTPUT_PATH)
            error("Parameter reference missing: $OUTPUT_PATH")
        end
        current = read(OUTPUT_PATH, String)
        if _normalize_for_check(current) != _normalize_for_check(content)
            error("Parameter reference is stale. Regenerate with: julia --project=. scripts/generate_parameter_reference.jl")
        end
        println("Parameter reference is up to date.")
        return
    end

    write(OUTPUT_PATH, content)
    println("Wrote: $OUTPUT_PATH")
end

main()
