#!/usr/bin/env julia
"""
Run the Phase 9 composite promotion gate for registry-backed baseline realism.

Usage:
  julia --project=. scripts/registry/run_promotion_gate.jl
  julia --project=. scripts/registry/run_promotion_gate.jl --warn-only
  julia --project=. scripts/registry/run_promotion_gate.jl --no-doc-freshness
"""

module RegistryPromotionGate

using Dates
using Printf

export GateCheck,
       GateCheckResult,
       GateSummary,
       default_gate_checks,
       run_gate_check,
       summarize_results,
       run_promotion_gate,
       main

const ROOT_DIR = normpath(joinpath(@__DIR__, "..", ".."))
const DEFAULT_TAIL_LINES = 30

Base.@kwdef struct GateCheck
    id::String
    title::String
    command::Cmd
    threshold::String
    release_policy::String
    required::Bool = true
end

Base.@kwdef struct GateCheckResult
    check::GateCheck
    passed::Bool
    exit_code::Int
    duration_seconds::Float64
    output::String = ""
end

Base.@kwdef struct GateSummary
    generated_at::DateTime
    results::Vector{GateCheckResult}
    passed::Bool
    failed_required_ids::Vector{String} = String[]
end

function _julia_cmd(script_path::String, extra_args::Vector{String} = String[])
    return `$(Base.julia_cmd()) --project=. $script_path $(extra_args...)`
end

function default_gate_checks(; include_doc_freshness::Bool = true)::Vector{GateCheck}
    checks = GateCheck[
        GateCheck(
            id = "baseline_regression",
            title = "Year-1 anchor closeness + Year-40 stability",
            command = _julia_cmd("test/test_baseline_regression.jl"),
            threshold = "All assertions in `Baseline 40-year Regression Bands` must pass (includes Year-1 anchor score/pass-count limits and Year-40 macro-stability bands).",
            release_policy = "Hard fail on non-zero exit.",
            required = true,
        ),
        GateCheck(
            id = "registry_schema_integrity",
            title = "Registry schema + cross-registry integrity",
            command = _julia_cmd("scripts/registry/validate_registries.jl", ["--strict-data"]),
            threshold = "`scripts/registry/validate_registries.jl --strict-data` must report 0 errors (warnings allowed only if command exits 0).",
            release_policy = "Hard fail on non-zero exit.",
            required = true,
        ),
        GateCheck(
            id = "registry_parameter_coverage",
            title = "Registry runtime parameter coverage",
            command = _julia_cmd("scripts/registry/check_registry_coverage.jl"),
            threshold = "Coverage must be exact: no missing runtime paths, no extra paths, no ID/group mismatches.",
            release_policy = "Hard fail on non-zero exit.",
            required = true,
        ),
        GateCheck(
            id = "registry_invariants",
            title = "Registry invariants suite",
            command = _julia_cmd("test/test_registry_invariants.jl"),
            threshold = "All invariant tests must pass.",
            release_policy = "Hard fail on non-zero exit.",
            required = true,
        ),
        GateCheck(
            id = "registry_directionality",
            title = "Registry directional sensitivity suite",
            command = _julia_cmd("test/test_registry_directionality.jl"),
            threshold = "All directionality tests must pass (no failing directional hypotheses).",
            release_policy = "Hard fail on non-zero exit.",
            required = true,
        ),
    ]

    if include_doc_freshness
        push!(checks,
            GateCheck(
                id = "generated_docs_freshness",
                title = "Generated docs freshness",
                command = `bash scripts/ci/check_generated_docs.sh`,
                threshold = "Generated docs freshness checks for parameter reference and registry docs must pass.",
                release_policy = "Hard fail on non-zero exit.",
                required = true,
            ),
        )
    end

    return checks
end

function run_gate_check(check::GateCheck)::GateCheckResult
    capture = IOBuffer()
    started = time()

    process = run(
        pipeline(ignorestatus(Cmd(check.command; dir = ROOT_DIR)), stdout = capture, stderr = capture);
        wait = false,
    )
    wait(process)

    return GateCheckResult(
        check = check,
        passed = process.exitcode == 0,
        exit_code = process.exitcode,
        duration_seconds = time() - started,
        output = String(take!(capture)),
    )
end

function summarize_results(results::Vector{GateCheckResult})::GateSummary
    failed_required_ids = String[]

    for result in results
        if result.check.required && !result.passed
            push!(failed_required_ids, result.check.id)
        end
    end

    return GateSummary(
        generated_at = now(),
        results = results,
        passed = isempty(failed_required_ids),
        failed_required_ids = failed_required_ids,
    )
end

function _print_output_tail(output::String, tail_lines::Int)
    stripped = chomp(output)
    isempty(stripped) && return

    lines = split(stripped, '\n')
    start_idx = max(1, length(lines) - tail_lines + 1)
    for line in lines[start_idx:end]
        println("    ", line)
    end
end

function _print_usage()
    println("Usage:")
    println("  julia --project=. scripts/registry/run_promotion_gate.jl [options]")
    println()
    println("Options:")
    println("  --warn-only         Always exit 0; still prints promotion readiness status")
    println("  --no-doc-freshness  Skip generated-doc freshness check")
    println("  --tail-lines N      Number of output tail lines to print per check (default: $(DEFAULT_TAIL_LINES))")
    println("  -h, --help          Show this help message")
end

function _parse_args(args::Vector{String})
    warn_only = false
    include_doc_freshness = true
    tail_lines = DEFAULT_TAIL_LINES

    i = 1
    while i <= length(args)
        arg = args[i]

        if arg == "--warn-only"
            warn_only = true
        elseif arg == "--no-doc-freshness"
            include_doc_freshness = false
        elseif arg == "--tail-lines"
            i += 1
            i <= length(args) || error("missing value after --tail-lines")
            tail_lines = parse(Int, args[i])
            tail_lines > 0 || error("--tail-lines must be > 0")
        elseif startswith(arg, "--tail-lines=")
            tail_lines = parse(Int, split(arg, "=", limit = 2)[2])
            tail_lines > 0 || error("--tail-lines must be > 0")
        elseif arg == "-h" || arg == "--help"
            return nothing
        else
            error("unknown argument: $arg")
        end

        i += 1
    end

    return (
        warn_only = warn_only,
        include_doc_freshness = include_doc_freshness,
        tail_lines = tail_lines,
    )
end

function _status_text(result::GateCheckResult)::String
    return result.passed ? "PASS" : "FAIL"
end

function run_promotion_gate(; include_doc_freshness::Bool = true,
                             tail_lines::Int = DEFAULT_TAIL_LINES,
                             print_output_tails::Bool = true)::GateSummary
    checks = default_gate_checks(include_doc_freshness = include_doc_freshness)

    println("=" ^ 100)
    println("Registry Promotion Gate")
    println("=" ^ 100)
    println("Repository root: $ROOT_DIR")
    println("Generated at: $(Dates.format(now(), dateformat"yyyy-mm-dd HH:MM:SS"))")
    println("Checks: $(length(checks))")
    println("-" ^ 100)

    results = GateCheckResult[]

    for (idx, check) in enumerate(checks)
        println("[$idx/$(length(checks))] $(check.title) [$(check.id)]")
        println("  threshold: $(check.threshold)")
        println("  policy:    $(check.release_policy)")
        println("  command:   $(check.command)")

        result = run_gate_check(check)
        push!(results, result)

        println("  result:    $(_status_text(result)) (exit=$(result.exit_code), duration=$(@sprintf("%.1f", result.duration_seconds))s)")

        if print_output_tails && (!result.passed)
            println("  output tail:")
            _print_output_tail(result.output, tail_lines)
        end

        println("-" ^ 100)
    end

    summary = summarize_results(results)

    println("Summary:")
    for result in summary.results
        println("  - $(result.check.id): $(_status_text(result)) (exit=$(result.exit_code))")
    end

    if summary.passed
        println("Promotion readiness: READY")
        println("Release policy: baseline calibration/default promotion is allowed.")
    else
        println("Promotion readiness: BLOCKED")
        println("Release policy: any failing required gate blocks baseline calibration/default promotion.")
        println("Failed required gates: $(join(summary.failed_required_ids, ", "))")
    end

    println("=" ^ 100)

    return summary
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

    summary = run_promotion_gate(
        include_doc_freshness = parsed.include_doc_freshness,
        tail_lines = parsed.tail_lines,
        print_output_tails = true,
    )

    if summary.passed
        return 0
    end

    if parsed.warn_only
        println("WARN-ONLY mode enabled: returning exit code 0 despite failing required gates.")
        return 0
    end

    return 1
end

end # module RegistryPromotionGate

if abspath(PROGRAM_FILE) == @__FILE__
    exit(RegistryPromotionGate.main())
end
