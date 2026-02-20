# Directional sensitivity smoke tests for fiscal registry slice.
# Run with: julia --project=. test/test_registry_directionality.jl

using Test

include(joinpath(@__DIR__, "..", "scripts", "registry", "run_sensitivity_smoke.jl"))
using .RegistrySensitivitySmoke

@testset "Registry Directionality" begin
    @test RegistrySensitivitySmoke.DEFAULT_SEEDS == [42, 123, 456]
    @test length(RegistrySensitivitySmoke.DEFAULT_FISCAL_CASES) >= 4

    config = SensitivityRunConfig(
        seeds = [42],
        cases = copy(RegistrySensitivitySmoke.DEFAULT_FISCAL_CASES),
        n_steps = 12,
        warmup_months = 0,
        n_households = 1000,
        n_firms = nothing,
        delta = 0.20,
    )

    result = run_sensitivity_smoke(config; verbose = false)

    @test result.summary.total_cases == length(config.cases)
    @test result.summary.failed_cases == 0
    @test result.summary.passed_cases == result.summary.total_cases

    report = format_markdown_report(result)
    @test occursin("# Registry Sensitivity Smoke Report", report)
    @test occursin("| case_id | rule_id | parameter_id | metric_field |", report)
    @test occursin("## Per-Seed Diagnostics", report)

    for evaluation in result.evaluations
        @test evaluation.passed
        @test evaluation.pass_count == length(config.seeds)
        @test evaluation.fail_count == 0
    end
end
