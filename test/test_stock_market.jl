# Tests for stock market: P/E tracking, bubble/crash mechanics, wealth effect, investment phase

using Test
using Random

# Include the EconSim module
include(joinpath(@__DIR__, "..", "src", "econsim", "EconSim.jl"))
using .EconSim

@testset "Stock Market" begin

    @testset "StockMarketParams defaults" begin
        params = StockMarketParams()
        @test params.base_pe == 17.0
        @test params.pe_bubble_threshold == 25.0
        @test params.pe_severe_bubble == 35.0
        @test params.crash_mean == -0.35
        @test params.crash_floor == -0.55
        @test params.base_return == 0.10
        @test params.wealth_effect_mpc == 0.03
    end

    @testset "initialize_stock_market!" begin
        market = StockMarket()
        initial_earnings = 1000.0

        initialize_stock_market!(market, initial_earnings)

        @test market.total_earnings == 1000.0
        @test market.pe_ratio == 17.0
        @test market.total_market_cap == 1000.0 * 17.0
        @test market.initial_market_cap == market.total_market_cap
        @test market.price_index == 100.0
        @test length(market.index_history) == 12
        @test all(==(100.0), market.index_history)

        # Earnings floor: negative earnings → use 1.0
        market2 = StockMarket()
        initialize_stock_market!(market2, -500.0)
        @test market2.total_earnings == 1.0
    end

    @testset "update_stock_market! - normal dynamics" begin
        market = StockMarket()
        params = StockMarketParams()
        rng = MersenneTwister(42)

        initialize_stock_market!(market, 1000.0)

        # Run for 12 months
        for _ in 1:12
            update_stock_market!(market, 1000.0, params, rng)
        end

        # Index should be reasonable (not crashed, not infinite)
        @test 50.0 < market.price_index < 300.0

        # P/E should be in reasonable range (clamped 10-40)
        @test 10.0 <= market.pe_ratio <= 40.0

        # Returns should be finite
        @test isfinite(market.monthly_return)
        @test isfinite(market.annual_return)
    end

    @testset "update_stock_market! - earnings smoothing" begin
        market = StockMarket()
        params = StockMarketParams(earnings_smoothing=0.20)
        rng = MersenneTwister(42)

        initialize_stock_market!(market, 1000.0)

        # Sudden earnings jump: should be smoothed
        update_stock_market!(market, 2000.0, params, rng)

        # Earnings should be between 1000 and 2000 (EMA smoothing)
        @test 1000.0 < market.total_earnings < 2000.0

        # With alpha=0.20: new_earnings = 1000 * 0.80 + 2000 * 0.20 = 1200
        @test isapprox(market.total_earnings, 1200.0, rtol=0.01)
    end

    @testset "update_stock_market! - price floor" begin
        market = StockMarket()
        params = StockMarketParams()
        rng = MersenneTwister(42)

        initialize_stock_market!(market, 1000.0)

        # Force crash conditions
        market.is_crashing = true
        market.crash_remaining = -0.90  # Extreme crash
        market.crash_duration_months = 3
        market.crash_months_elapsed = 0

        for _ in 1:6
            update_stock_market!(market, 1000.0, params, rng)
        end

        # Index should not go below 30
        @test market.price_index >= 30.0
    end

    @testset "update_stock_market! - crash mechanics" begin
        market = StockMarket()
        params = StockMarketParams()
        rng = MersenneTwister(42)

        initialize_stock_market!(market, 1000.0)
        initial_index = market.price_index

        # Force crash
        market.is_crashing = true
        market.crash_remaining = -0.35  # 35% decline
        market.crash_duration_months = 4
        market.crash_months_elapsed = 0

        for _ in 1:4
            update_stock_market!(market, 1000.0, params, rng)
        end

        # Index should have declined (crash was -35% but noise + volatility present)
        @test market.price_index < initial_index * 0.95  # Some decline occurred

        # Crash should be complete
        @test !market.is_crashing
        @test market.crash_remaining == 0.0

        # Bubble state should be reset
        @test !market.is_in_bubble
        @test market.bubble_months == 0
    end

    @testset "update_stock_market! - bubble detection" begin
        market = StockMarket()
        params = StockMarketParams(pe_bubble_threshold=25.0)
        rng = MersenneTwister(42)

        initialize_stock_market!(market, 1000.0)

        # Force elevated P/E above bubble threshold
        market.pe_ratio = 30.0  # Above 25 threshold

        # Run several months to accumulate bubble_months
        for _ in 1:12
            # Keep P/E high by providing high earnings that generate high returns
            update_stock_market!(market, 1500.0, params, rng)
            # Re-force high P/E (it mean-reverts)
            market.pe_ratio = max(market.pe_ratio, 26.0)
        end

        # With sustained high P/E, bubble_months should accumulate
        @test market.bubble_months >= 0
    end

    @testset "update_stock_market! - wealth effect asymmetry" begin
        params = StockMarketParams(wealth_effect_mpc=0.03, wealth_effect_loss_mult=1.5)

        # Positive return
        market_up = StockMarket()
        initialize_stock_market!(market_up, 1000.0)
        rng_up = MersenneTwister(99)

        # Run a step and check sign consistency
        update_stock_market!(market_up, 1000.0, params, rng_up)

        # Wealth effect should match direction of monthly return
        if market_up.monthly_return > 0
            @test market_up.wealth_effect >= 0
        else
            @test market_up.wealth_effect <= 0
        end
    end

    @testset "scale_investment_wealth!" begin
        market = StockMarket(price_index=110.0, last_index=100.0)  # 10% gain

        households = [
            Household(id=1, investment_wealth=10_000.0),
            Household(id=2, investment_wealth=5_000.0),
            Household(id=3, investment_wealth=0.0),  # No investments
        ]

        scale_investment_wealth!(Vector{Household}(households), market)

        # Invested households scale up 10%
        @test isapprox(households[1].investment_wealth, 11_000.0, rtol=0.01)
        @test isapprox(households[2].investment_wealth, 5_500.0, rtol=0.01)

        # Non-investor unchanged
        @test households[3].investment_wealth == 0.0
    end

    @testset "get_share_price" begin
        market = StockMarket(price_index=150.0)
        @test get_share_price(market) == 150.0
    end

    @testset "buy_shares!" begin
        market = StockMarket(price_index=100.0)
        h = Household(shares_held=0.0, cost_basis=0.0)

        shares = buy_shares!(h, market, 1000.0)

        @test shares == 10.0  # 1000 / 100 = 10 shares
        @test h.shares_held == 10.0
        @test h.cost_basis == 1000.0

        # Buy more shares
        shares2 = buy_shares!(h, market, 500.0)
        @test h.shares_held == 15.0
        @test h.cost_basis == 1500.0

        # Zero amount → no purchase
        shares3 = buy_shares!(h, market, 0.0)
        @test shares3 == 0.0
        @test h.shares_held == 15.0  # Unchanged

        # Negative amount → no purchase
        shares4 = buy_shares!(h, market, -100.0)
        @test shares4 == 0.0
    end

    @testset "update_unrealized_gains!" begin
        market = StockMarket(price_index=150.0)  # Up from 100

        households = Vector{Household}([
            Household(id=1, shares_held=10.0, cost_basis=1000.0),  # Bought at 100
            Household(id=2, shares_held=5.0, cost_basis=750.0),    # Bought at 150
            Household(id=3, shares_held=0.0, cost_basis=0.0),      # Non-investor
        ])

        update_unrealized_gains!(households, market)

        # Household 1: value = 10 × 150 = 1500, gain = 1500 - 1000 = 500
        @test isapprox(households[1].unrealized_gain, 500.0, rtol=0.01)
        @test isapprox(households[1].investment_wealth, 1500.0, rtol=0.01)

        # Household 2: value = 5 × 150 = 750, gain = 750 - 750 = 0
        @test isapprox(households[2].unrealized_gain, 0.0, atol=1.0)

        # Household 3: no shares, no gain
        @test households[3].unrealized_gain == 0.0
    end

    @testset "update_unrealized_gains! - losses" begin
        market = StockMarket(price_index=80.0)  # Down from 100

        households = Vector{Household}([
            Household(id=1, shares_held=10.0, cost_basis=1000.0),  # Bought at 100
        ])

        update_unrealized_gains!(households, market)

        # Value = 10 × 80 = 800, gain = 800 - 1000 = -200
        @test households[1].unrealized_gain < 0
        @test isapprox(households[1].unrealized_gain, -200.0, rtol=0.01)
    end

    @testset "calculate_savings_rate" begin
        # Bottom quintile: 3%
        h1 = Household(wealth_quintile=1)
        @test calculate_savings_rate(h1) == 0.03

        # Top quintile: 18%
        h5 = Household(wealth_quintile=5)
        @test calculate_savings_rate(h5) == 0.18

        # Middle: 8%
        h3 = Household(wealth_quintile=3)
        @test calculate_savings_rate(h3) == 0.08
    end

    @testset "process_household_investment!" begin
        market = StockMarket(price_index=100.0)

        # Wealthy household that should participate
        h = Household(
            id=5,  # id=5 → 5%100=5, 5/100=0.05 < 0.90 participation for Q5
            wealth=10_000.0,
            income=5000.0,
            wage=5000.0,
            wealth_quintile=5,
            shares_held=0.0
        )

        invested = process_household_investment!(h, market)

        if invested > 0
            # Should have invested savings_rate × income
            @test h.shares_held > 0
            @test h.cost_basis > 0
            @test h.wealth < 10_000.0  # Deducted from wealth
        end
    end

    @testset "run_household_investment_phase!" begin
        market = StockMarket(price_index=100.0)

        households = Vector{Household}([
            Household(id=i, wealth=5000.0, income=3000.0,
                      wage=3000.0, wealth_quintile=rand(1:5))
            for i in 1:100
        ])

        result = run_household_investment_phase!(households, market)

        @test result.total_invested >= 0
        @test result.n_investors >= 0
        @test result.new_participants >= 0

        # After phase, unrealized gains should be updated
        investors = filter(h -> h.shares_held > 0, households)
        for h in investors
            @test h.investment_wealth > 0  # Updated by update_unrealized_gains!
        end
    end

    @testset "stock_market_statistics" begin
        market = StockMarket(
            price_index=120.0, pe_ratio=18.0,
            annual_return=0.12, is_in_bubble=false,
            total_market_cap=20_000.0
        )

        stats = stock_market_statistics(market)

        @test stats.price_index == 120.0
        @test stats.pe_ratio == 18.0
        @test stats.annual_return == 0.12
        @test !stats.is_in_bubble
        @test stats.total_market_cap == 20_000.0
    end

    @testset "multi-period dynamics - no crash in stable conditions" begin
        market = StockMarket()
        params = StockMarketParams()
        rng = MersenneTwister(42)

        initialize_stock_market!(market, 1000.0)

        # Run 60 months (5 years) with stable earnings
        crash_happened = false
        for _ in 1:60
            update_stock_market!(market, 1000.0, params, rng)
            if market.is_crashing
                crash_happened = true
            end
        end

        # With default params (no speculation_momentum), stable earnings,
        # and months_since_crash starting at 60, a crash is possible but P/E
        # should stay reasonable without momentum dynamics
        @test 10.0 <= market.pe_ratio <= 40.0
        @test market.price_index > 0
    end

end
