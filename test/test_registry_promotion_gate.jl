# Tests for Phase 9 composite promotion gate wiring/policy.
# Run with: julia --project=. test/test_registry_promotion_gate.jl

using Test

include(joinpath(@__DIR__, "..", "scripts", "registry", "run_promotion_gate.jl"))
using .RegistryPromotionGate

@testset "Registry Promotion Gate" begin
    @testset "Default checks cover required gate set" begin
        checks = default_gate_checks(include_doc_freshness = true)
        ids = Set(check.id for check in checks)
        checks_by_id = Dict(check.id => check for check in checks)

        @test "baseline_regression" in ids
        @test "registry_schema_integrity" in ids
        @test "registry_parameter_coverage" in ids
        @test "registry_invariants" in ids
        @test "registry_directionality" in ids
        @test "generated_docs_freshness" in ids

        for check in checks
            @test !isempty(strip(check.threshold))
            @test !isempty(strip(check.release_policy))
            @test check.required
        end

        # Ensure schema-integrity check passes script path and flag as distinct args.
        schema_cmd_tokens = collect(checks_by_id["registry_schema_integrity"].command)
        @test "scripts/registry/validate_registries.jl" in schema_cmd_tokens
        @test "--strict-data" in schema_cmd_tokens
    end

    @testset "Release policy blocks on any failed required gate" begin
        passing_check = GateCheck(
            id = "pass.check",
            title = "Pass check",
            command = `true`,
            threshold = "must pass",
            release_policy = "hard fail",
            required = true,
        )

        failing_required_check = GateCheck(
            id = "fail.required",
            title = "Fail check",
            command = `false`,
            threshold = "must pass",
            release_policy = "hard fail",
            required = true,
        )

        failing_optional_check = GateCheck(
            id = "fail.optional",
            title = "Optional fail",
            command = `false`,
            threshold = "may fail",
            release_policy = "warn-only",
            required = false,
        )

        summary_all_pass = summarize_results([
            GateCheckResult(check = passing_check, passed = true, exit_code = 0, duration_seconds = 0.1),
        ])
        @test summary_all_pass.passed
        @test isempty(summary_all_pass.failed_required_ids)

        summary_required_fail = summarize_results([
            GateCheckResult(check = passing_check, passed = true, exit_code = 0, duration_seconds = 0.1),
            GateCheckResult(check = failing_required_check, passed = false, exit_code = 1, duration_seconds = 0.1),
        ])
        @test !summary_required_fail.passed
        @test summary_required_fail.failed_required_ids == ["fail.required"]

        summary_optional_fail = summarize_results([
            GateCheckResult(check = passing_check, passed = true, exit_code = 0, duration_seconds = 0.1),
            GateCheckResult(check = failing_optional_check, passed = false, exit_code = 1, duration_seconds = 0.1),
        ])
        @test summary_optional_fail.passed
        @test isempty(summary_optional_fail.failed_required_ids)
    end
end
