# Batch Stability Tests
#
# Purpose: Prove that the economic simulation is robust across many runs.
# Success Criteria: 95%+ of 100 simulations complete 600 steps without crash.
#
# Expected Behavior (post-calibration):
# - Economy maintains 2-6% unemployment equilibrium (with govt spending, housing, banking)
# - GDP grows over time driven by productivity growth
# - Most firms survive (some may fail, new ones enter)

using Test
using Random
using Statistics

# Include the EconSim module
include(joinpath(@__DIR__, "..", "..", "src", "econsim", "EconSim.jl"))
using .EconSim

#==============================================================================#
# Helper Functions
#==============================================================================#

"""
Check if metrics are valid (no NaN, no Inf)
"""
function metrics_valid(m::StepMetrics)
    !isnan(m.gdp) && !isinf(m.gdp) &&
    !isnan(m.unemployment_rate) && !isinf(m.unemployment_rate) &&
    !isnan(m.avg_price) && !isinf(m.avg_price) &&
    !isnan(m.inflation) && !isinf(m.inflation) &&
    !isnan(m.total_inventory) && !isinf(m.total_inventory) &&
    !isnan(m.bank_loans) && !isinf(m.bank_loans)
end

"""
Check if economy is in a viable state (not total collapse)
"""
function economy_viable(m::StepMetrics)
    m.gdp > 0 &&               # Some economic activity
    m.active_firm_count > 0 && # Some firms still exist
    m.unemployment_rate < 1.0  # Not everyone unemployed
end

"""
Run a single simulation and return results summary
"""
function run_single_test(seed::Int, n_steps::Int = 600)
    params = EconomyParams(
        n_households = 1000,
        n_firms = 100
        # initial_firm_cash defaults to 500.0 (sweep-optimized)
    )
    
    try
        history = run_simulation(params, n_steps; seed=seed)
        
        # Check if all metrics are valid
        all_valid = all(metrics_valid(m) for m in history)
        
        # Check if economy is viable at the end
        final_viable = economy_viable(history[end])
        
        # Calculate summary statistics
        unemployment_rates = [m.unemployment_rate for m in history]
        gdp_values = [m.gdp for m in history]
        firm_counts = [m.active_firm_count for m in history]
        
        return (
            completed = true,
            all_metrics_valid = all_valid,
            final_viable = final_viable,
            avg_unemployment = mean(unemployment_rates),
            min_unemployment = minimum(unemployment_rates),
            max_unemployment = maximum(unemployment_rates),
            final_unemployment = unemployment_rates[end],
            avg_gdp = mean(gdp_values),
            min_gdp = minimum(gdp_values),
            final_gdp = gdp_values[end],
            initial_gdp = gdp_values[1],
            final_firms = firm_counts[end],
            min_firms = minimum(firm_counts),
            crash_step = nothing,
            error_msg = nothing
        )
    catch e
        return (
            completed = false,
            all_metrics_valid = false,
            final_viable = false,
            avg_unemployment = NaN,
            min_unemployment = NaN,
            max_unemployment = NaN,
            final_unemployment = NaN,
            avg_gdp = NaN,
            min_gdp = NaN,
            final_gdp = NaN,
            initial_gdp = NaN,
            final_firms = 0,
            min_firms = 0,
            crash_step = nothing,
            error_msg = string(e)
        )
    end
end

#==============================================================================#
# Main Test Suite
#==============================================================================#

@testset "Batch Stability Validation" begin

    @testset "100-run batch stability test (600 steps each)" begin
        println("\n" * "="^70)
        println("BATCH STABILITY TEST: 100 runs × 600 steps")
        println("="^70)
        
        n_runs = 100
        n_steps = 600
        results = Vector{NamedTuple}(undef, n_runs)
        
        # Run all simulations
        println("\nRunning simulations...")
        for i in 1:n_runs
            if i % 10 == 0
                print(".")
            end
            results[i] = run_single_test(i, n_steps)
        end
        println(" Done!\n")
        
        # Count successes
        completed_count = count(r -> r.completed, results)
        valid_metrics_count = count(r -> r.all_metrics_valid, results)
        viable_count = count(r -> r.final_viable, results)
        
        # Calculate completion rate
        completion_rate = completed_count / n_runs * 100
        
        println("Results Summary:")
        println("-"^40)
        println("Completed runs:        $completed_count / $n_runs ($(round(completion_rate, digits=1))%)")
        println("Valid metrics:         $valid_metrics_count / $n_runs")
        println("Viable final state:    $viable_count / $n_runs")
        
        # Analyze completed runs
        completed_results = filter(r -> r.completed, results)
        
        if !isempty(completed_results)
            avg_unemployments = [r.avg_unemployment for r in completed_results]
            final_unemployments = [r.final_unemployment for r in completed_results]
            max_unemployments = [r.max_unemployment for r in completed_results]
            final_gdps = [r.final_gdp for r in completed_results]
            final_firms = [r.final_firms for r in completed_results]
            
            println("\nUnemployment Statistics (across completed runs):")
            println("  Average final unemployment:  $(round(mean(final_unemployments) * 100, digits=1))%")
            println("  Final unemployment range:    $(round(minimum(final_unemployments) * 100, digits=1))% - $(round(maximum(final_unemployments) * 100, digits=1))%")
            println("  Max unemployment reached:    $(round(maximum(max_unemployments) * 100, digits=1))%")
            
            println("\nGDP Statistics:")
            println("  Average final GDP:           $(round(mean(final_gdps), digits=0))")
            println("  GDP range:                   $(round(minimum(final_gdps), digits=0)) - $(round(maximum(final_gdps), digits=0))")
            
            println("\nFirm Survival:")
            println("  Average final firms:         $(round(mean(final_firms), digits=1))")
            println("  Minimum firms (any run):     $(minimum([r.min_firms for r in completed_results]))")
        end
        
        # Report failures
        failed_results = filter(r -> !r.completed, results)
        if !isempty(failed_results)
            println("\nFailed runs:")
            for (i, r) in enumerate(failed_results)
                println("  Run $(i): $(r.error_msg)")
            end
        end
        
        # CRITICAL TEST: 95%+ must complete without crash
        @test completion_rate >= 95.0
        println("\n✓ PASS: $(round(completion_rate, digits=1))% completed (threshold: 95%)")
        
        # Additional quality checks on completed runs
        if !isempty(completed_results)
            # All completed runs should have valid metrics
            @test all(r -> r.all_metrics_valid, completed_results)
            
            # Economy should still be viable (not total collapse)
            viable_rate = count(r -> r.final_viable, completed_results) / length(completed_results)
            @test viable_rate >= 0.95  # 95% should be viable at the end
            println("✓ PASS: $(round(viable_rate * 100, digits=1))% viable at end")
            
            # GDP should not collapse to zero in any run
            @test all(r -> r.final_gdp > 0, completed_results)
            println("✓ PASS: No GDP collapse to zero")
            
            # Most firms should survive (at least 50% in each run)
            firm_survival = [r.final_firms / 100 for r in completed_results]  # 100 initial firms
            @test mean(firm_survival) >= 0.50  # Average 50%+ survival
            println("✓ PASS: Average firm survival $(round(mean(firm_survival) * 100, digits=1))%")
        end
    end
    
    @testset "Unemployment equilibrium consistency" begin
        println("\n" * "="^70)
        println("UNEMPLOYMENT EQUILIBRIUM CONSISTENCY TEST")
        println("="^70)
        
        # Run several simulations and check they converge to similar equilibrium
        n_test_runs = 10
        n_steps = 400  # Enough to reach equilibrium
        
        final_unemployments = Float64[]
        
        for seed in 1:n_test_runs
            result = run_single_test(seed, n_steps)
            if result.completed
                push!(final_unemployments, result.final_unemployment)
            end
        end
        
        # All runs should converge to similar equilibrium
        avg_eq = mean(final_unemployments)
        std_eq = std(final_unemployments)
        
        println("Final unemployment across $(length(final_unemployments)) runs:")
        println("  Mean:     $(round(avg_eq * 100, digits=1))%")
        println("  Std Dev:  $(round(std_eq * 100, digits=2))%")
        println("  Range:    $(round(minimum(final_unemployments) * 100, digits=1))% - $(round(maximum(final_unemployments) * 100, digits=1))%")
        
        # Standard deviation should be relatively low (consistent equilibrium)
        # Post-calibration: ~2-6% unemployment is expected; std should be <10%
        @test std_eq < 0.10
        println("\n✓ PASS: Equilibrium is consistent (std < 10%)")
    end
    
    @testset "Economy doesn't explode (no hyperinflation)" begin
        println("\n" * "="^70)
        println("HYPERINFLATION CHECK")
        println("="^70)
        
        params = EconomyParams(n_households = 1000, n_firms = 100)
        history = run_simulation(params, 300; seed=42)
        
        # Check monthly inflation stays reasonable
        max_inflation = maximum(abs(m.inflation) for m in history)
        
        println("Maximum monthly inflation: $(round(max_inflation * 100, digits=2))%")
        
        # No month should have >20% inflation/deflation
        @test max_inflation < 0.20
        println("✓ PASS: No hyperinflation (max monthly < 20%)")
        
        # Average inflation should be small
        avg_inflation = mean(m.inflation for m in history)
        println("Average monthly inflation: $(round(avg_inflation * 100, digits=3))%")
        @test abs(avg_inflation) < 0.05  # Average < 5% monthly
        println("✓ PASS: Average inflation reasonable")
    end
    
    @testset "Price stability" begin
        println("\n" * "="^70)
        println("PRICE STABILITY CHECK")
        println("="^70)
        
        params = EconomyParams(n_households = 1000, n_firms = 100)
        history = run_simulation(params, 400; seed=42)
        
        prices = [m.avg_price for m in history]
        initial_price = prices[1]
        final_price = prices[end]
        max_price = maximum(prices)
        min_price = minimum(prices)
        
        println("Price range: $(round(min_price, digits=2)) - $(round(max_price, digits=2))")
        println("Initial price: $(round(initial_price, digits=2))")
        println("Final price: $(round(final_price, digits=2))")
        
        # Prices shouldn't swing wildly (no 10x changes)
        @test max_price / min_price < 10.0
        println("✓ PASS: Price volatility acceptable")
        
        # All prices should be positive
        @test all(p -> p > 0, prices)
        println("✓ PASS: All prices positive")
    end
    
    @testset "Parameter sensitivity - smaller economy" begin
        println("\n" * "="^70)
        println("PARAMETER SENSITIVITY: SMALLER ECONOMY")
        println("="^70)
        
        # Test with smaller economy
        params = EconomyParams(n_households = 200, n_firms = 20)
        
        n_runs = 20
        completed = 0
        
        for seed in 1:n_runs
            try
                history = run_simulation(params, 300; seed=seed)
                if all(metrics_valid(m) for m in history)
                    completed += 1
                end
            catch
                # Count as failed
            end
        end
        
        completion_rate = completed / n_runs * 100
        println("Small economy (200 HH, 20 firms): $(completed)/$n_runs completed")
        
        @test completion_rate >= 90.0
        println("✓ PASS: Small economy stable")
    end
    
    @testset "Parameter sensitivity - larger economy" begin
        println("\n" * "="^70)
        println("PARAMETER SENSITIVITY: LARGER ECONOMY")
        println("="^70)
        
        # Test with larger economy
        params = EconomyParams(n_households = 2000, n_firms = 200)
        
        n_runs = 10  # Fewer runs since larger
        completed = 0
        
        for seed in 1:n_runs
            try
                history = run_simulation(params, 200; seed=seed)
                if all(metrics_valid(m) for m in history)
                    completed += 1
                end
            catch
                # Count as failed
            end
        end
        
        completion_rate = completed / n_runs * 100
        println("Large economy (2000 HH, 200 firms): $(completed)/$n_runs completed")
        
        @test completion_rate >= 90.0
        println("✓ PASS: Large economy stable")
    end

end

println("\n" * "="^70)
println("BATCH STABILITY VALIDATION COMPLETE")
println("="^70)
