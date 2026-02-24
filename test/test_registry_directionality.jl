# Directional sensitivity smoke tests for registry slices.
# Run with: julia --project=. test/test_registry_directionality.jl

using Test

include(joinpath(@__DIR__, "..", "scripts", "registry", "run_sensitivity_smoke.jl"))
using .RegistrySensitivitySmoke

@testset "Registry Directionality" begin
    @test RegistrySensitivitySmoke.DEFAULT_SEEDS == [42, 123, 456]
    @test length(RegistrySensitivitySmoke.DEFAULT_FISCAL_CASES) >= 4
    @test length(RegistrySensitivitySmoke.DEFAULT_LABOR_CASES) >= 4
    @test length(RegistrySensitivitySmoke.DEFAULT_CREDIT_CASES) >= 5
    @test length(RegistrySensitivitySmoke.DEFAULT_HOUSING_CASES) >= 2
    @test length(RegistrySensitivitySmoke.DEFAULT_FIRM_CASES) >= 3

    for (label, cases, n_steps) in [
        ("fiscal", copy(RegistrySensitivitySmoke.DEFAULT_FISCAL_CASES), 12),
        ("labor", copy(RegistrySensitivitySmoke.DEFAULT_LABOR_CASES), 24),
        ("credit", copy(RegistrySensitivitySmoke.DEFAULT_CREDIT_CASES), 24),
        ("housing", copy(RegistrySensitivitySmoke.DEFAULT_HOUSING_CASES), 24),
        ("firm", copy(RegistrySensitivitySmoke.DEFAULT_FIRM_CASES), 24),
    ]
        config = SensitivityRunConfig(
            seeds = [42],
            cases = cases,
            n_steps = n_steps,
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
        @test occursin(
            label == "fiscal" ? "fiscal.transfer_snap_max_benefit" :
            label == "labor" ? "labor.wage_target_cola_monthly" :
            label == "credit" ? "credit.target_capital_ratio_avg_capital_ratio" :
            label == "housing" ? "housing.homeownership_target_rate" :
            "firm.startup_cash_total_firm_cash",
            report
        )
        if label == "credit"
            @test occursin("credit.working_capital_principal_multiplier_bank_loans", report)
            @test occursin("credit.investment_principal_repayment_rate_total_firm_debt", report)
        end

        for evaluation in result.evaluations
            @test evaluation.passed
            @test evaluation.pass_count == length(config.seeds)
            @test evaluation.fail_count == 0
        end
    end
end
