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

@testset "Registry Directionality - Phase 7 firm active-count contracts" begin
    cfg = SensitivityRunConfig(
        seeds = [42],
        cases = copy(RegistrySensitivitySmoke.DEFAULT_FIRM_CASES),
        n_steps = 24,
        warmup_months = 0,
        n_households = 1000,
        n_firms = nothing,
        delta = 0.20,
    )

    # Entry-control contract on active_firm_count under elevated churn stress.
    low_entry_runtime = RegistrySensitivitySmoke._build_runtime(
        cfg;
        runtime_overrides = Dict{String, Any}(
            "firm_dynamics.entry_rate" => 0.03,
            "firm_dynamics.exit_loss_months" => 2,
        ),
    )
    high_entry_runtime = RegistrySensitivitySmoke._build_runtime(
        cfg;
        runtime_overrides = Dict{String, Any}(
            "firm_dynamics.entry_rate" => 0.12,
            "firm_dynamics.exit_loss_months" => 2,
        ),
    )
    low_entry_history = RegistrySensitivitySmoke._run_history(low_entry_runtime, cfg, 42)
    high_entry_history = RegistrySensitivitySmoke._run_history(high_entry_runtime, cfg, 42)
    low_entry_active = RegistrySensitivitySmoke._metric_mean(low_entry_history, :active_firm_count)
    high_entry_active = RegistrySensitivitySmoke._metric_mean(high_entry_history, :active_firm_count)
    @test high_entry_active > low_entry_active

    # Exit-pressure contract on active_firm_count via deterministic distressed
    # private-cohort composition where relief should reduce avoidable exits.
    function active_after_bankruptcy_screen(exit_relief_private_max::Float64)
        econ_params = RegistrySensitivitySmoke.EconSim.EconomyParams(
            n_households = 200,
            n_firms = 40,
        )
        firm_params = RegistrySensitivitySmoke.EconSim.FirmDynamicsParams(
            exit_loss_months = 24,
            exit_relief_private_max = exit_relief_private_max,
            exit_relief_contractor_max = 1.0,
            exit_relief_deficit_half_saturation = 0.20,
            exit_relief_insolvency_weight = 1.0,
            exit_relief_zero_employee_weight = 1.0,
            exit_relief_micro_weight = 1.0,
        )

        firms = RegistrySensitivitySmoke.EconSim.Firm[
            RegistrySensitivitySmoke.EconSim.Firm(
                id = 1,
                sector = :private,
                is_active = true,
                months_insolvent = 24,
                loan_balance = 10.0,
                capital_stock = 5.0,
                inventory = 0.0,
                cash = 0.0,
            ),
            RegistrySensitivitySmoke.EconSim.Firm(
                id = 2,
                sector = :private,
                is_active = true,
                months_insolvent = 24,
                loan_balance = 8.0,
                capital_stock = 4.0,
                inventory = 0.0,
                cash = 0.0,
            ),
        ]
        for id in 3:30
            push!(firms, RegistrySensitivitySmoke.EconSim.Firm(
                id = id,
                sector = :contractor,
                is_active = true,
                months_insolvent = 0,
                cash = 100.0,
                capital_stock = 50.0,
                inventory = 10.0,
            ))
        end

        active_before = count(f -> f.is_active, firms)
        bankrupt = RegistrySensitivitySmoke.EconSim.identify_bankrupt_firms(
            firms,
            firm_params,
            econ_params,
        )
        return active_before - length(bankrupt)
    end

    low_relief_active = active_after_bankruptcy_screen(1.00)
    high_relief_active = active_after_bankruptcy_screen(1.30)
    @test high_relief_active > low_relief_active
end
