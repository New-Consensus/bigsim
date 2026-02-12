# Tests for full simulation runs

using Test
using Random

# Include the EconSim module
include(joinpath(@__DIR__, "..", "src", "econsim", "EconSim.jl"))
using .EconSim

# Standard deviation helper (not included by default)
function std(x)
    n = length(x)
    n <= 1 && return 0.0
    μ = sum(x) / n
    return sqrt(sum((xi - μ)^2 for xi in x) / (n - 1))
end

@testset "Simulation Tests" begin
    
    @testset "run_simulation - basic" begin
        params = EconomyParams(n_households = 100, n_firms = 10)
        
        # Run short simulation
        history = run_simulation(params, 10; seed=42)
        
        @test length(history) == 10
        @test all(h.step == i for (i, h) in enumerate(history))
        @test all(validate_metrics(h) for h in history)
    end
    
    @testset "run_simulation - reproducibility with seed" begin
        params = EconomyParams(n_households = 100, n_firms = 10)
        
        # Run twice with same seed
        history1 = run_simulation(params, 20; seed=42)
        history2 = run_simulation(params, 20; seed=42)
        
        # Should be identical
        for i in 1:20
            @test history1[i].gdp == history2[i].gdp
            @test history1[i].unemployment_rate == history2[i].unemployment_rate
            @test history1[i].avg_wage == history2[i].avg_wage
        end
    end
    
    @testset "run_simulation - different seeds give different results" begin
        params = EconomyParams(n_households = 100, n_firms = 10)
        
        history1 = run_simulation(params, 20; seed=42)
        history2 = run_simulation(params, 20; seed=12345)
        
        # Should differ (at least in some metrics after a few steps)
        different = false
        for i in 10:20
            if history1[i].gdp != history2[i].gdp
                different = true
                break
            end
        end
        @test different
    end
    
    @testset "run_simulation - 100 steps" begin
        params = EconomyParams(n_households = 500, n_firms = 50)
        
        history = run_simulation(params, 100; seed=42)
        
        @test length(history) == 100
        
        # All metrics should be valid
        for m in history
            @test validate_metrics(m)
        end
        
        # Summary stats
        summary = summarize_history(history)
        @test summary.n_steps == 100
        @test 0.0 <= summary.avg_unemployment <= 1.0
    end
    
    @testset "run_simulation - 600 steps (50 years) completes without crash" begin
        # This is THE BIG TEST - 50 years of simulation
        params = EconomyParams(
            n_households = 1000,
            n_firms = 100
            # initial_firm_cash defaults to 500.0 (sweep-optimized to force banking system usage)
        )
        
        # Run 600 steps (50 years at 12 months/year)
        history = run_simulation(params, 600; seed=42)
        
        @test length(history) == 600
        
        # All metrics should be valid (no NaN, no Inf)
        invalid_count = 0
        for (i, m) in enumerate(history)
            if !validate_metrics(m)
                invalid_count += 1
                println("Invalid metrics at step $i: gdp=$(m.gdp), unemp=$(m.unemployment_rate)")
            end
        end
        @test invalid_count == 0
        
        # Economy should still be somewhat functional at the end
        final = history[end]
        @test final.active_firm_count > 0  # Some firms still exist
        @test final.gdp > 0  # Some economic activity
        
        # Summary
        summary = summarize_history(history)
        println("50-year simulation summary:")
        println("  Avg unemployment: $(round(summary.avg_unemployment * 100, digits=1))%")
        println("  Max unemployment: $(round(summary.max_unemployment * 100, digits=1))%")
        println("  GDP growth: $(round(summary.gdp_growth * 100, digits=1))%")
        println("  Total bad debt: $(round(summary.total_bad_debt, digits=0))")
    end
    
    @testset "run_simulation_with_economy returns economy" begin
        params = EconomyParams(n_households = 100, n_firms = 10)

        history, economy = run_simulation_with_economy(params, 10; seed=42)

        @test length(history) == 10
        @test economy.step == 10
        @test length(economy.households) == 100
        # Firm count may increase due to firm entry dynamics (FirmDynamicsParams)
        @test length(economy.firms) >= 10
    end
    
    @testset "metrics stability over time" begin
        params = EconomyParams(n_households = 500, n_firms = 50)
        
        history = run_simulation(params, 200; seed=42)
        
        # Check unemployment stays reasonable (not total collapse)
        for m in history
            @test m.unemployment_rate <= 0.80  # Not total collapse
            @test m.unemployment_rate >= 0.00  # Non-negative
        end
        
        # Check prices don't explode
        for m in history
            @test m.avg_price > 0
            @test m.avg_price < 1000  # No hyperinflation
        end
        
        # Check GDP doesn't collapse to zero
        gdp_values = [m.gdp for m in history]
        @test minimum(gdp_values) > 0
        @test !any(isnan, gdp_values)
        @test !any(isinf, gdp_values)
    end
    
    @testset "inflation calculation over time" begin
        params = EconomyParams(n_households = 500, n_firms = 50)
        
        history = run_simulation(params, 100; seed=42)
        
        # First step should have 0 inflation (no prior period)
        @test history[1].inflation == 0.0
        
        # Subsequent steps should have calculated inflation
        for i in 2:100
            # Inflation should be finite and reasonable
            @test !isnan(history[i].inflation)
            @test !isinf(history[i].inflation)
            @test abs(history[i].inflation) < 1.0  # Not >100% per month
        end
        
        # Average inflation should be reasonable
        avg_inflation = sum(m.inflation for m in history) / length(history)
        @test abs(avg_inflation) < 0.10  # Average < 10% per month
    end
    
    @testset "employment dynamics" begin
        params = EconomyParams(n_households = 500, n_firms = 50)
        
        history = run_simulation(params, 100; seed=42)
        
        # Employment should fluctuate but not collapse
        unemployment_rates = [m.unemployment_rate for m in history]
        
        # Should start with low unemployment (near full employment init)
        @test unemployment_rates[1] < 0.10  # <10% at start
        
        # Check for variation (economy isn't frozen)
        unemp_std = std(unemployment_rates)
        @test unemp_std > 0  # Some variation
        
        # No instant collapses (unemployment shouldn't jump 50% in one step)
        for i in 2:length(unemployment_rates)
            change = abs(unemployment_rates[i] - unemployment_rates[i-1])
            @test change < 0.50  # No >50% jump in one step
        end
    end
    
    @testset "credit system dynamics" begin
        params = EconomyParams(n_households = 500, n_firms = 50)
        
        history = run_simulation(params, 100; seed=42)
        
        # Check loan metrics
        for m in history
            @test m.bank_loans >= 0
            @test m.bad_debt >= 0
            @test !isnan(m.bank_loans)
            @test !isinf(m.bank_loans)
        end
        
        # Bad debt should not be larger than total historical loans
        # (Simplified check: bad debt should be reasonable relative to GDP)
        final_bad_debt = history[end].bad_debt
        avg_gdp = sum(m.gdp for m in history) / length(history)
        @test final_bad_debt < avg_gdp * 10  # Bad debt < 10x annual GDP
    end
    
    @testset "inventory dynamics" begin
        params = EconomyParams(n_households = 500, n_firms = 50)
        
        history = run_simulation(params, 100; seed=42)
        
        # Check inventory metrics
        for m in history
            @test m.total_inventory >= 0
            @test !isnan(m.total_inventory)
            @test !isinf(m.total_inventory)
        end
        
        # Inventory shouldn't grow unboundedly (firms adjust production)
        inventory_values = [m.total_inventory for m in history]
        max_inv = maximum(inventory_values)
        min_inv = minimum(inventory_values)
        
        # Ratio shouldn't be extreme (no 100x swings)
        if min_inv > 0
            @test max_inv / min_inv < 100
        end
    end
    
    @testset "firm count stability" begin
        params = EconomyParams(n_households = 500, n_firms = 50)
        
        history = run_simulation(params, 200; seed=42)
        
        # Should start with all firms active
        @test history[1].active_firm_count == 50
        
        # Some firms may fail over time, but not all
        for m in history
            @test m.active_firm_count > 0  # Always have some firms
        end
        
        # Final state should still have firms
        @test history[end].active_firm_count > 0
    end
    
    @testset "parameter sensitivity - small economy" begin
        # Very small economy
        params = EconomyParams(n_households = 50, n_firms = 5)
        
        history = run_simulation(params, 50; seed=42)
        
        @test length(history) == 50
        @test all(validate_metrics(m) for m in history)
    end
    
    @testset "parameter sensitivity - large economy" begin
        # Larger economy (but not huge, for test speed)
        params = EconomyParams(n_households = 2000, n_firms = 200)
        
        history = run_simulation(params, 50; seed=42)
        
        @test length(history) == 50
        @test all(validate_metrics(m) for m in history)
    end
    
    @testset "multiple runs stability check" begin
        # Run several simulations with different seeds
        params = EconomyParams(n_households = 500, n_firms = 50)
        
        n_runs = 5
        n_steps = 100
        
        successful_runs = 0
        
        for seed in 1:n_runs
            history = run_simulation(params, n_steps; seed=seed)
            
            # Check if all metrics are valid
            if all(validate_metrics(m) for m in history)
                successful_runs += 1
            else
                println("Run $seed had invalid metrics")
            end
        end
        
        @test successful_runs == n_runs  # All runs should succeed
    end
    
    @testset "GDP and consumption relationship" begin
        params = EconomyParams(n_households = 500, n_firms = 50)

        history = run_simulation(params, 100; seed=42)

        # GDP = total firm revenue, which includes consumption, investment,
        # government procurement, and housing maintenance. GDP >= consumption.
        for m in history
            @test m.gdp >= m.total_consumption - 0.01  # GDP includes all demand sources
        end

        # Consumption should be positive (people are buying things)
        for m in history
            @test m.total_consumption > 0
        end
    end
    
    @testset "production and firm activity" begin
        params = EconomyParams(n_households = 500, n_firms = 50)
        
        history = run_simulation(params, 100; seed=42)
        
        # Production should be positive when firms are active
        for m in history
            if m.active_firm_count > 0
                @test m.total_production > 0
            end
        end
    end

end
