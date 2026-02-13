# Tests for housing market: mortgage math, foreclosures, home purchases, turnover, wealth effect

using Test
using Random

# Include the EconSim module
include(joinpath(@__DIR__, "..", "src", "econsim", "EconSim.jl"))
using .EconSim

@testset "Housing Market" begin

    @testset "HousingMarketParams defaults" begin
        params = HousingMarketParams()
        @test params.base_appreciation == 0.045
        @test params.homeownership_rate == 0.65
        @test params.mortgage_rate == 0.065
        @test params.mortgage_term_years == 30
        @test params.foreclosure_months == 12
    end

    @testset "initialize_housing_market!" begin
        market = HousingMarket()
        params = HousingMarketParams()
        median_income = 5000.0  # Monthly

        initialize_housing_market!(market, median_income, params)

        @test market.price_index == 100.0
        @test market.last_index == 100.0
        @test market.price_to_income == 3.5
        @test market.median_home_value == 5000.0 * 12 * 3.5  # 210,000
        @test length(market.index_history) == 36
        @test all(==(100.0), market.index_history)
    end

    @testset "calculate_mortgage_payment" begin
        # Standard 30-year mortgage at 6.5%
        principal = 200_000.0
        rate = 0.065
        term = 30

        payment = calculate_mortgage_payment(principal, rate, term)

        # Known value: ~$1,264/month for 200K at 6.5%
        @test 1200 < payment < 1350

        # Payment × 360 months should exceed principal (interest)
        total_paid = payment * 360
        @test total_paid > principal

        # Zero principal → zero payment
        @test calculate_mortgage_payment(0.0, rate, term) == 0.0

        # Zero rate → simple division
        simple_payment = calculate_mortgage_payment(120_000.0, 0.0, 30)
        @test isapprox(simple_payment, 120_000.0 / 360, rtol=0.01)

        # Higher rate → higher payment
        low_rate_payment = calculate_mortgage_payment(principal, 0.04, term)
        high_rate_payment = calculate_mortgage_payment(principal, 0.08, term)
        @test low_rate_payment < high_rate_payment

        # Shorter term → higher payment
        short_term_payment = calculate_mortgage_payment(principal, rate, 15)
        @test short_term_payment > payment  # 15yr > 30yr monthly payment
    end

    @testset "update_housing_market! - normal appreciation" begin
        market = HousingMarket()
        params = HousingMarketParams()
        rng = MersenneTwister(42)
        median_income = 5000.0

        initialize_housing_market!(market, median_income, params)

        # Run for 12 months (1 year)
        for _ in 1:12
            update_housing_market!(market, median_income, params, rng)
        end

        # Price index should have appreciated roughly 4.5%/year (with noise)
        # Allow wide range due to stochastic nature
        @test 95.0 < market.price_index < 115.0

        # Monthly and annual returns should be finite
        @test isfinite(market.monthly_return)
        @test isfinite(market.annual_return)

        # Should not be in bubble or crashing in normal conditions
        @test !market.is_crashing
        # Bubble possible but unlikely in one year with default params
    end

    @testset "update_housing_market! - price floor" begin
        market = HousingMarket()
        params = HousingMarketParams()
        rng = MersenneTwister(42)

        initialize_housing_market!(market, 5000.0, params)

        # Force crash conditions
        market.is_crashing = true
        market.crash_remaining = -0.80  # Massive crash
        market.crash_duration_months = 12
        market.crash_months_elapsed = 0

        for _ in 1:24
            update_housing_market!(market, 5000.0, params, rng)
        end

        # Index should not go below 40
        @test market.price_index >= 40.0
    end

    @testset "update_household_housing!" begin
        market = HousingMarket(price_index=110.0, last_index=100.0)
        params = HousingMarketParams()

        # Homeowner with 80% LTV
        h = Household(
            home_value=200_000.0,
            mortgage_balance=160_000.0,
            home_equity=40_000.0,
            ltv=0.80
        )

        update_household_housing!(h, market, params)

        # Home value should scale with market (10% up)
        @test isapprox(h.home_value, 220_000.0, rtol=0.01)

        # Equity increases (leverage amplification)
        @test h.home_equity > 40_000.0  # Was 40K, now ~60K (mortgage unchanged)

        # Mortgage balance unchanged
        @test h.mortgage_balance == 160_000.0

        # LTV decreased (appreciation → more equity)
        @test h.ltv < 0.80

        # Renter: no effect
        renter = Household(home_value=0.0)
        update_household_housing!(renter, market, params)
        @test renter.home_value == 0.0
    end

    @testset "update_household_housing! - leverage amplification" begin
        # Key mechanic: 10% price drop → 50% equity loss at 80% LTV
        market = HousingMarket(price_index=90.0, last_index=100.0)  # 10% decline
        params = HousingMarketParams()

        h = Household(
            home_value=200_000.0,
            mortgage_balance=160_000.0,
            home_equity=40_000.0,
            ltv=0.80
        )

        update_household_housing!(h, market, params)

        # Home value drops 10%
        @test isapprox(h.home_value, 180_000.0, rtol=0.01)

        # Equity drops 50% (40K → 20K): leverage amplifies losses
        @test isapprox(h.home_equity, 20_000.0, rtol=0.01)

        # LTV increases (underwater risk)
        @test h.ltv > 0.80
    end

    @testset "process_mortgage_payment! - full payment" begin
        params = HousingMarketParams(mortgage_rate=0.065)

        h = Household(
            wealth=5000.0,
            home_value=200_000.0,
            mortgage_balance=160_000.0,
            mortgage_payment=1200.0,
            home_equity=40_000.0,
            ltv=0.80,
            months_delinquent=0
        )

        paid = process_mortgage_payment!(h, params)

        @test paid == 1200.0
        @test h.wealth < 5000.0  # Wealth decreased by payment
        @test h.mortgage_balance < 160_000.0  # Principal paid down
        @test h.months_delinquent == 0
    end

    @testset "process_mortgage_payment! - can't afford" begin
        params = HousingMarketParams(mortgage_rate=0.065)

        h = Household(
            wealth=500.0,  # Can't afford $1200 payment
            home_value=200_000.0,
            mortgage_balance=160_000.0,
            mortgage_payment=1200.0,
            home_equity=40_000.0,
            ltv=0.80,
            months_delinquent=0
        )

        paid = process_mortgage_payment!(h, params)

        @test paid < 1200.0  # Partial payment
        @test h.months_delinquent == 1  # Now delinquent
    end

    @testset "process_foreclosure!" begin
        market = HousingMarket()
        params = HousingMarketParams(foreclosure_months=12)

        # Household delinquent for 12 months → foreclosure
        h = Household(
            home_value=200_000.0,
            mortgage_balance=180_000.0,
            mortgage_payment=1200.0,
            home_equity=20_000.0,
            ltv=0.90,
            months_delinquent=12
        )

        result = process_foreclosure!(h, market, params)

        @test result == true  # Foreclosure occurred
        @test h.home_value == 0.0
        @test h.mortgage_balance == 0.0
        @test h.mortgage_payment == 0.0
        @test h.home_equity == 0.0
        @test h.months_delinquent == 0
        @test market.foreclosures_this_month == 1
        @test market.total_foreclosures == 1

        # Not yet delinquent enough → no foreclosure
        h2 = Household(
            home_value=200_000.0,
            mortgage_balance=180_000.0,
            months_delinquent=6  # Only 6 months
        )
        result2 = process_foreclosure!(h2, market, params)
        @test result2 == false
        @test h2.home_value == 200_000.0  # Unchanged
    end

    @testset "process_home_purchases!" begin
        rng = MersenneTwister(42)
        market = HousingMarket(
            price_index=100.0,
            median_home_value=210_000.0
        )
        housing_params = HousingMarketParams()
        banking_sector = BankingSector()
        initialize_banking_sector!(banking_sector, 1_000_000.0, 500_000.0)

        # Create mix of renters and homeowners
        households = Household[]
        for i in 1:100
            if i <= 65
                # Homeowner
                push!(households, Household(
                    id=i, home_value=200_000.0, employed=true,
                    wage=5000.0, wealth=50_000.0, months_at_job=12
                ))
            else
                # Eligible renter: employed, stable job, has savings for down payment
                push!(households, Household(
                    id=i, home_value=0.0, employed=true,
                    wage=5000.0, wealth=50_000.0, months_at_job=12
                ))
            end
        end

        n_purchases = process_home_purchases!(
            households, market, housing_params, banking_sector, 0.05, rng
        )

        @test n_purchases >= 0

        # Some renters should have become homeowners
        new_owners = count(h -> h.home_value > 0 && h.id > 65, households)
        if n_purchases > 0
            @test new_owners > 0

            # New homeowners should have mortgages
            for h in households
                if h.id > 65 && h.home_value > 0
                    @test h.mortgage_balance > 0
                    @test h.mortgage_payment > 0
                    @test h.ltv > 0
                    @test h.wealth < 50_000.0  # Spent down payment
                end
            end
        end
    end

    @testset "process_home_purchases! - ownership feedback" begin
        rng = MersenneTwister(42)
        market = HousingMarket(price_index=100.0, median_home_value=210_000.0)
        housing_params = HousingMarketParams(homeownership_rate=0.65)
        banking_sector = BankingSector()
        initialize_banking_sector!(banking_sector, 1_000_000.0, 500_000.0)

        # Create households with ownership rate already above target (80% own)
        # Feedback should reduce purchase rate
        households_high = Household[]
        for i in 1:100
            if i <= 80  # 80% homeowners (above 65% target)
                push!(households_high, Household(
                    id=i, home_value=200_000.0, employed=true,
                    wage=5000.0, wealth=50_000.0, months_at_job=12
                ))
            else
                push!(households_high, Household(
                    id=i, home_value=0.0, employed=true,
                    wage=5000.0, wealth=50_000.0, months_at_job=12
                ))
            end
        end

        # Low ownership (30% own) — should have higher purchase rate
        households_low = Household[]
        for i in 1:100
            if i <= 30
                push!(households_low, Household(
                    id=i, home_value=200_000.0, employed=true,
                    wage=5000.0, wealth=50_000.0, months_at_job=12
                ))
            else
                push!(households_low, Household(
                    id=i, home_value=0.0, employed=true,
                    wage=5000.0, wealth=50_000.0, months_at_job=12
                ))
            end
        end

        rng1 = MersenneTwister(42)
        rng2 = MersenneTwister(42)

        n_high = process_home_purchases!(
            households_high, market, housing_params, banking_sector, 0.05, rng1
        )
        n_low = process_home_purchases!(
            households_low, market, housing_params, banking_sector, 0.05, rng2
        )

        # With more eligible renters and lower ownership, more should buy
        # (feedback boosts rate when below target)
        @test n_low >= n_high
    end

    @testset "process_housing_turnover!" begin
        rng = MersenneTwister(42)
        market = HousingMarket(price_index=100.0, median_home_value=210_000.0)
        housing_params = HousingMarketParams(housing_turnover_rate=0.004)
        banking_sector = BankingSector()
        initialize_banking_sector!(banking_sector, 1_000_000.0, 500_000.0)

        households = [
            Household(
                id=i, employed=true, wage=5000.0, prior_wage=5000.0,
                wealth=50_000.0, home_value=200_000.0,
                mortgage_balance=100_000.0, mortgage_payment=800.0,
                ltv=0.50, home_equity=100_000.0
            )
            for i in 1:200
        ]

        initial_total_mortgages = sum(h.mortgage_balance for h in households)

        n_turnover = process_housing_turnover!(
            households, market, housing_params, banking_sector, rng
        )

        @test n_turnover >= 0

        # Homeownership count should be unchanged (turnover = sell + rebuy)
        owners = count(h -> h.home_value > 0, households)
        @test owners == 200  # All still own homes (turnover replaces, doesn't remove)

        # Total mortgage pool might change slightly (new mortgages at current prices)
        new_total_mortgages = sum(h.mortgage_balance for h in households)
        @test new_total_mortgages > 0  # Mortgages still exist
    end

    @testset "calculate_housing_wealth_effect" begin
        market = HousingMarket(monthly_return=0.01)  # 1% gain
        params = HousingMarketParams(wealth_effect_mpc=0.07, wealth_effect_loss_mult=1.3)

        # Create homeowners with equity
        households = [
            Household(home_value=200_000.0, home_equity=50_000.0)
            for _ in 1:10
        ]

        effect = calculate_housing_wealth_effect(households, market, params)

        # Positive return → positive wealth effect
        @test effect > 0

        # Negative return → larger absolute effect (loss aversion)
        market_down = HousingMarket(monthly_return=-0.01)
        effect_down = calculate_housing_wealth_effect(households, market_down, params)
        @test effect_down < 0
        @test abs(effect_down) > abs(effect)  # Losses hurt more

        # Empty households → zero effect
        @test calculate_housing_wealth_effect(Household[], market, params) == 0.0
    end

    @testset "bubble detection" begin
        market = HousingMarket()
        params = HousingMarketParams(bubble_growth_threshold=0.12)
        rng = MersenneTwister(42)

        initialize_housing_market!(market, 5000.0, params)

        # Simulate normal conditions: should not trigger bubble
        for _ in 1:24
            update_housing_market!(market, 5000.0, params, rng)
        end
        # With default 4.5% appreciation, shouldn't be in bubble
        @test !market.is_in_bubble || market.annual_return > params.bubble_growth_threshold
    end

    @testset "crash mechanics" begin
        market = HousingMarket()
        params = HousingMarketParams()
        rng = MersenneTwister(42)

        initialize_housing_market!(market, 5000.0, params)

        # Force crash state
        market.is_crashing = true
        market.crash_remaining = -0.20  # 20% decline
        market.crash_duration_months = 48  # 4 years
        market.crash_months_elapsed = 0

        initial_index = market.price_index

        # Run through crash
        for _ in 1:48
            update_housing_market!(market, 5000.0, params, rng)
        end

        # Index should have declined
        @test market.price_index < initial_index

        # Crash should be complete (or very close)
        @test !market.is_crashing || abs(market.crash_remaining) < 0.01
    end

end
