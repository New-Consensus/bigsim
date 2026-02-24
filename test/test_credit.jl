# Tests for credit system module

using Test
using Random

include(joinpath(@__DIR__, "..", "src", "econsim", "EconSim.jl"))
using .EconSim

@testset "Credit System" begin
    @testset "segmented credit flows remain non-negative and reconcile" begin
        bank = CommercialBank(
            deposits = 2_000.0,
            reserves = 400.0,
            capital = 1_000.0,
            capital_requirement = 0.08,
            reserve_ratio = 0.10,
        )

        wc_issued = make_segmented_loan!(bank, 300.0, :working_capital)
        inv_issued = make_segmented_loan!(bank, 200.0, :investment)
        @test wc_issued > 0
        @test inv_issued > 0

        receive_segmented_loan_payment!(bank, 120.0, 7.5, :working_capital)
        write_off_segmented_loan!(bank, 50.0, :investment)

        @test bank.working_capital_loans_outstanding >= 0.0
        @test bank.investment_loans_outstanding >= 0.0
        @test bank.loans_outstanding >= 0.0
        @test bank.wc_repayments_this_period >= 0.0
        @test bank.inv_writeoffs_this_period >= 0.0

        expected_total = bank.working_capital_loans_outstanding + bank.investment_loans_outstanding
        @test bank.loans_outstanding ≈ expected_total atol = 1e-9

        reset_period_accounting!(bank)
        @test bank.wc_new_loans_this_period == 0.0
        @test bank.wc_repayments_this_period == 0.0
        @test bank.wc_writeoffs_this_period == 0.0
        @test bank.inv_new_loans_this_period == 0.0
        @test bank.inv_repayments_this_period == 0.0
        @test bank.inv_writeoffs_this_period == 0.0
    end

    @testset "segmented payments and write-offs clamp to available stock" begin
        bank = CommercialBank(
            deposits = 1_500.0,
            reserves = 300.0,
            capital = 800.0,
            capital_requirement = 0.08,
        )

        make_segmented_loan!(bank, 100.0, :working_capital)
        make_segmented_loan!(bank, 80.0, :investment)

        receive_segmented_loan_payment!(bank, 1_000.0, 0.0, :working_capital)
        write_off_segmented_loan!(bank, 1_000.0, :investment)

        @test bank.working_capital_loans_outstanding == 0.0
        @test bank.investment_loans_outstanding == 0.0
        @test bank.loans_outstanding == 0.0
        @test bank.wc_repayments_this_period ≈ 100.0 atol = 1e-9
        @test bank.inv_writeoffs_this_period ≈ 80.0 atol = 1e-9

        # Negative principal inputs should have no effect.
        receive_segmented_loan_payment!(bank, -20.0, 0.0, :working_capital)
        write_off_segmented_loan!(bank, -10.0, :investment)
        @test bank.loans_outstanding == 0.0
    end

    @testset "lending capacity decomposition exposes binding constraint" begin
        bank = CommercialBank(
            deposits = 1_000.0,
            reserves = 200.0,
            loans_outstanding = 100.0,
            capital = 50.0,
            reserve_ratio = 0.10,
            capital_requirement = 0.20,
        )

        cap = lending_capacity_decomposition(bank)
        @test cap.required_reserves ≈ 100.0 atol = 1e-9
        @test cap.reserve_room ≈ 100.0 atol = 1e-9
        @test cap.reserve_constrained ≈ 1_000.0 atol = 1e-9
        @test cap.max_loans_by_capital ≈ 250.0 atol = 1e-9
        @test cap.capital_room ≈ 150.0 atol = 1e-9
        @test cap.lending_capacity ≈ 150.0 atol = 1e-9

        bank.reserves = 80.0
        cap_tight = lending_capacity_decomposition(bank)
        @test cap_tight.reserve_room < 0.0
        @test cap_tight.reserve_constrained == 0.0
        @test cap_tight.lending_capacity == 0.0
    end

    @testset "bankruptcy repayment applies cash before write-off" begin
        rng = Random.MersenneTwister(42)
        economy = initialize_economy(EconomyParams(n_households = 100, n_firms = 10), rng)

        firm = economy.firms[1]
        firm.cash = 200.0
        firm.loan_balance = 500.0
        firm.investment_loan = 100.0
        firm.months_insolvent = 3
        firm.is_active = true

        cbank = economy.commercial_bank
        cbank.loans_outstanding = 600.0
        cbank.working_capital_loans_outstanding = 500.0
        cbank.investment_loans_outstanding = 100.0

        initial_bad_debt = cbank.total_bad_debt

        process_bankruptcy!(
            firm,
            economy.households,
            cbank,
            economy.bank;
            rng = rng,
        )

        @test firm.loan_balance == 0.0
        @test firm.investment_loan == 0.0
        @test cbank.loans_outstanding ≈ 0.0 atol = 1e-9
        @test cbank.working_capital_loans_outstanding ≈ 0.0 atol = 1e-9
        @test cbank.investment_loans_outstanding ≈ 0.0 atol = 1e-9
        @test cbank.total_bad_debt ≈ initial_bad_debt + 400.0 atol = 1e-9
        @test cbank.loan_repayments_this_period ≈ 200.0 atol = 1e-9
        @test cbank.bad_debt_this_period ≈ 400.0 atol = 1e-9
    end

    @testset "bankruptcy recovery reduces capital-loss write-off" begin
        rng = Random.MersenneTwister(7)
        economy = initialize_economy(EconomyParams(n_households = 100, n_firms = 10), rng)

        firm = economy.firms[1]
        firm.cash = 200.0
        firm.loan_balance = 500.0
        firm.investment_loan = 100.0
        firm.months_insolvent = 3
        firm.is_active = true

        cbank = economy.commercial_bank
        cbank.loans_outstanding = 600.0
        cbank.working_capital_loans_outstanding = 500.0
        cbank.investment_loans_outstanding = 100.0

        initial_bad_debt = cbank.total_bad_debt

        process_bankruptcy!(
            firm,
            economy.households,
            cbank,
            economy.bank;
            firm_default_recovery_rate = 0.25,
            rng = rng,
        )

        # 200 cash repaid first, then 25% recovery on residual 400 debt.
        @test cbank.loans_outstanding ≈ 0.0 atol = 1e-9
        @test cbank.total_bad_debt ≈ initial_bad_debt + 300.0 atol = 1e-9
        @test cbank.loan_repayments_this_period ≈ 200.0 atol = 1e-9
        @test cbank.bad_debt_this_period ≈ 300.0 atol = 1e-9
    end
end
