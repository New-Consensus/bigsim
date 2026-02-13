# Tests for banking sector: balance sheets, capital ratios, credit crunch, interest income, bailouts

using Test
using Random

# Include the EconSim module
include(joinpath(@__DIR__, "..", "src", "econsim", "EconSim.jl"))
using .EconSim

@testset "Banking Sector" begin

    @testset "create_banks" begin
        banks = create_banks()
        @test length(banks) == 14

        # Market shares should sum to ~1.0
        total_share = sum(b.market_share for b in banks)
        @test isapprox(total_share, 1.0, atol=0.01)

        # All banks start healthy
        for bank in banks
            @test bank.capital_ratio == 0.10
            @test !bank.is_insolvent
            @test bank.assets == 0.0  # Not yet initialized with loans
        end

        # JPMorgan is largest (16%)
        @test banks[1].name == "JPMorgan Chase"
        @test banks[1].market_share == 0.16

        # Regional Banks aggregate is last (33%)
        @test banks[end].name == "Regional Banks"
        @test banks[end].market_share == 0.33
    end

    @testset "initialize_banking_sector!" begin
        banking = BankingSector()
        total_mortgages = 1_000_000.0
        total_firm_loans = 500_000.0

        initialize_banking_sector!(banking, total_mortgages, total_firm_loans)

        @test length(banking.banks) == 14

        # Total assets should equal total loans
        total_bank_assets = sum(b.assets for b in banking.banks)
        @test isapprox(total_bank_assets, total_mortgages + total_firm_loans, rtol=0.01)

        # Each bank gets loans proportional to market share
        jpm = banking.banks[1]  # 16% share
        @test isapprox(jpm.mortgage_loans, total_mortgages * 0.16, rtol=0.01)
        @test isapprox(jpm.firm_loans, total_firm_loans * 0.16, rtol=0.01)

        # Balance sheet identity: Assets = Liabilities + Equity
        for bank in banking.banks
            @test isapprox(bank.assets, bank.liabilities + bank.equity, atol=1.0)
        end

        # Initial capital ratio should be at target (10%)
        for bank in banking.banks
            if bank.assets > 0
                @test isapprox(bank.capital_ratio, 0.10, atol=0.01)
            end
        end

        # Aggregates should be set
        @test banking.total_assets > 0
        @test banking.total_equity > 0
        @test isapprox(banking.avg_capital_ratio, 0.10, atol=0.01)
        @test banking.credit_multiplier == 1.0  # All banks healthy → full credit
    end

    @testset "total_bank_assets" begin
        bank = Bank(mortgage_loans=500.0, firm_loans=300.0)
        @test total_bank_assets(bank) == 800.0

        bank_empty = Bank()
        @test total_bank_assets(bank_empty) == 0.0
    end

    @testset "update_bank_balance_sheet!" begin
        params = BankingParams()

        # Healthy bank
        bank = Bank(mortgage_loans=500.0, firm_loans=300.0, equity=80.0)
        update_bank_balance_sheet!(bank, params)
        @test bank.assets == 800.0
        @test bank.capital_ratio == 80.0 / 800.0  # 10%
        @test bank.liabilities == 800.0 - 80.0    # 720
        @test !bank.is_insolvent

        # Undercapitalized bank (below 4% minimum)
        weak_bank = Bank(mortgage_loans=1000.0, firm_loans=0.0, equity=30.0)
        update_bank_balance_sheet!(weak_bank, params)
        @test weak_bank.capital_ratio == 0.03  # 3%
        @test weak_bank.is_insolvent  # Below min_capital_ratio (4%)

        # Zero-asset bank gets ratio 1.0
        empty_bank = Bank(mortgage_loans=0.0, firm_loans=0.0, equity=0.0)
        update_bank_balance_sheet!(empty_bank, params)
        @test empty_bank.capital_ratio == 1.0
    end

    @testset "update_banking_aggregates!" begin
        banking = BankingSector()
        initialize_banking_sector!(banking, 1_000_000.0, 500_000.0)

        # Manually damage one bank's equity to create a stressed bank
        banking.banks[1].equity = banking.banks[1].assets * 0.05  # 5% < 6% stress threshold
        update_bank_balance_sheet!(banking.banks[1], banking.params)

        update_banking_aggregates!(banking)

        @test banking.total_assets > 0
        @test banking.total_equity > 0
        @test banking.stressed_bank_count >= 1  # At least the damaged bank
        @test 0.0 < banking.avg_capital_ratio < 0.10  # Below target due to stressed bank
    end

    @testset "calculate_credit_multiplier!" begin
        banking = BankingSector()
        initialize_banking_sector!(banking, 1_000_000.0, 500_000.0)

        # All banks healthy → full credit
        calculate_credit_multiplier!(banking)
        @test banking.credit_multiplier == 1.0

        # Make one bank insolvent → credit reduced by its market share
        banking.banks[1].is_insolvent = true  # JPM, 16% share
        calculate_credit_multiplier!(banking)
        @test banking.credit_multiplier < 1.0
        @test banking.credit_multiplier >= 0.84 - 0.01  # At most lost 16%

        # Make all banks insolvent → near-zero credit
        for bank in banking.banks
            bank.is_insolvent = true
        end
        calculate_credit_multiplier!(banking)
        @test banking.credit_multiplier ≈ 0.0 atol=0.01
    end

    @testset "process_firm_default!" begin
        banking = BankingSector()
        initialize_banking_sector!(banking, 1_000_000.0, 500_000.0)
        params = banking.params

        # Use a large default that overwhelms loan loss reserves
        # Reserves = 1% of total assets = 15,000. Net loss must exceed that.
        default_amount = 200_000.0
        net_loss = process_firm_default!(banking, default_amount)

        # Net loss = default × (1 - recovery_rate)
        expected_net_loss = default_amount * (1 - params.firm_default_recovery_rate)
        @test isapprox(net_loss, expected_net_loss, rtol=0.01)

        # Large default → bad debt should appear (exceeds reserves)
        total_bad_debt = sum(b.cumulative_bad_debt for b in banking.banks)
        @test total_bad_debt > 0

        # Balance sheet identity still holds
        for bank in banking.banks
            @test isapprox(bank.assets, bank.liabilities + bank.equity, atol=1.0)
        end

        # Small default: loan loss reserves absorb it, recovery adds to equity
        banking2 = BankingSector()
        initialize_banking_sector!(banking2, 1_000_000.0, 500_000.0)
        small_net = process_firm_default!(banking2, 1_000.0)
        @test small_net == 1_000.0 * (1 - params.firm_default_recovery_rate)
    end

    @testset "process_foreclosure_loss!" begin
        banking = BankingSector()
        initialize_banking_sector!(banking, 1_000_000.0, 500_000.0)
        params = banking.params

        # Foreclosure: mortgage $200K on home worth $180K (underwater)
        mortgage_balance = 200_000.0
        home_value = 180_000.0

        net_loss = process_foreclosure_loss!(banking, mortgage_balance, home_value)

        # Net loss = mortgage - (home_value × recovery_rate)
        recovery = home_value * params.foreclosure_recovery_rate
        expected_net_loss = max(0.0, mortgage_balance - recovery)
        @test isapprox(net_loss, expected_net_loss, rtol=0.01)

        # Balance sheet identity still holds
        for bank in banking.banks
            @test isapprox(bank.assets, bank.liabilities + bank.equity, atol=1.0)
        end

        # No-loss case: home worth much more than mortgage
        banking2 = BankingSector()
        initialize_banking_sector!(banking2, 1_000_000.0, 500_000.0)
        no_loss = process_foreclosure_loss!(banking2, 100_000.0, 300_000.0)
        # Recovery = 300K × 0.60 = 180K > 100K mortgage → no loss
        @test no_loss == 0.0
    end

    @testset "process_interest_income!" begin
        banking = BankingSector()
        initialize_banking_sector!(banking, 1_000_000.0, 500_000.0)
        params = banking.params

        initial_equity = sum(b.equity for b in banking.banks)

        result = process_interest_income!(banking)

        # Should return dividends and operating costs
        @test result.dividends >= 0.0
        @test result.operating_costs >= 0.0

        # Operating costs should be non-trivial (55% of gross income)
        expected_gross = banking.total_assets * (params.net_interest_margin / 12)
        expected_ops = expected_gross * params.bank_operating_cost_rate
        @test isapprox(result.operating_costs, expected_ops, rtol=0.1)

        # After interest income, capital ratios should still be near target
        # (overcapitalized banks pay dividends, undercapitalized retain earnings)
        for bank in banking.banks
            if !bank.is_insolvent && bank.assets > 0
                @test bank.capital_ratio > 0.0
                @test bank.net_income >= 0  # Should be positive (or zero for insolvent)
            end
        end

        # Total dividends tracked at sector level
        @test banking.total_bank_dividends == result.dividends
        @test banking.total_operating_costs == result.operating_costs
    end

    @testset "process_interest_income! - capital ratio targeting (BUG-001)" begin
        # The BUG-001 fix ensures banks don't accumulate unlimited equity
        banking = BankingSector()
        initialize_banking_sector!(banking, 1_000_000.0, 500_000.0)

        # Run interest income for many periods to test convergence
        for _ in 1:120  # 10 years
            reset_period_accounting!(banking)
            process_interest_income!(banking)
        end

        # Capital ratios should stay near target (10%), not balloon to 100%+
        for bank in banking.banks
            if !bank.is_insolvent && bank.assets > 0
                @test bank.capital_ratio < 0.20  # Well below 20%
                @test bank.capital_ratio > 0.05  # Above 5%
            end
        end

        # Average capital ratio near target
        @test isapprox(banking.avg_capital_ratio, 0.10, atol=0.05)
    end

    @testset "reset_period_accounting!" begin
        banking = BankingSector()
        initialize_banking_sector!(banking, 1_000_000.0, 500_000.0)

        # Generate some period activity
        process_interest_income!(banking)
        @test banking.total_bank_dividends > 0  # Has period data

        # Reset
        reset_period_accounting!(banking)

        @test banking.total_bad_debt_this_period == 0.0
        @test banking.total_bank_dividends == 0.0
        @test banking.total_operating_costs == 0.0
        for bank in banking.banks
            @test bank.new_bad_debt == 0.0
            @test bank.interest_income == 0.0
            @test bank.operating_costs == 0.0
            @test bank.dividends_paid == 0.0
            @test bank.net_income == 0.0
        end
    end

    @testset "banking_statistics" begin
        banking = BankingSector()
        initialize_banking_sector!(banking, 1_000_000.0, 500_000.0)

        stats = banking_statistics(banking)

        @test stats.total_assets > 0
        @test stats.total_equity > 0
        @test isapprox(stats.avg_capital_ratio, 0.10, atol=0.01)
        @test stats.credit_multiplier == 1.0
        @test stats.insolvent_count == 0
        @test stats.stressed_count == 0
        @test stats.total_mortgages > 0
        @test stats.total_firm_loans > 0
    end

    @testset "credit crunch cascade" begin
        # Integration test: large default → credit crunch
        banking = BankingSector()
        initialize_banking_sector!(banking, 1_000_000.0, 500_000.0)

        # Before: full credit
        @test banking.credit_multiplier == 1.0

        # Massive default: 30% of firm loans
        massive_default = 500_000.0 * 0.30
        process_firm_default!(banking, massive_default)

        # After: credit should be reduced
        @test banking.credit_multiplier < 1.0

        # Some banks might be stressed or insolvent
        @test banking.stressed_bank_count >= 0
    end

    @testset "assign_bank_to_mortgage" begin
        banking = BankingSector()
        initialize_banking_sector!(banking, 1_000_000.0, 500_000.0)
        rng = MersenneTwister(42)

        # Run many assignments and check distribution
        assignments = [assign_bank_to_mortgage(banking, rng) for _ in 1:10_000]

        # All assignments should be valid bank IDs
        @test all(1 .<= assignments .<= 14)

        # Distribution should roughly match market shares
        # JPM (16%) should get ~16% of assignments
        jpm_count = count(==(1), assignments)
        @test 0.12 < jpm_count / 10_000 < 0.20

        # Regional Banks (33%) should get ~33%
        regional_count = count(==(14), assignments)
        @test 0.28 < regional_count / 10_000 < 0.38
    end

end
