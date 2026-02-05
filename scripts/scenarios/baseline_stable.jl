#!/usr/bin/env julia
# Phase 13: Baseline Stable Scenario
# 20-year stable run for comparison (no crisis injection)

# Load modules only if not already loaded (supports both standalone and included use)
if !@isdefined(ScenarioResult)
    println("Loading modules...")
    include(joinpath(@__DIR__, "scenario_utils.jl"))
end

function run_baseline_stable(;
    n_years::Int = 20,
    seed::Int = 42,
    verbose::Bool = true
)
    println("\n" * "="^60)
    println("SCENARIO: BASELINE STABLE (20-year run)")
    println("="^60)
    println("  Duration: $n_years years ($(n_years * 12) months)")
    println("  Seed: $seed")
    println("  Policy: Normal (no crisis intervention)")
    println("="^60)
    
    n_steps = n_years * 12
    
    # Standard parameters - no special bubble/crash configuration
    params = default_scenario_params()
    
    println("\nRunning simulation...")
    history, economy = run_simulation_with_economy(
        params, n_steps;
        seed = seed,
        verbose = verbose,
        # Standard params, no crisis-prone settings
        housing_market_params = HousingMarketParams(),
        stock_market_params = StockMarketParams(),
        bailout_params = BailoutParams(homeowner_bailout_enabled = false),
        stimulus_params = StimulusParams()
    )
    
    # Create result
    result = create_scenario_result("Baseline Stable", seed, history, economy)
    
    # Print summary
    println("\n" * "-"^60)
    println("BASELINE STABLE RESULTS")
    println("-"^60)
    @printf("  Peak Unemployment:    %6.2f%%\n", result.peak_unemployment * 100)
    @printf("  GDP Decline:          %6.2f%%\n", result.gdp_decline * 100)
    @printf("  Stock Decline:        %6.2f%%\n", result.stock_decline * 100)
    @printf("  Housing Decline:      %6.2f%%\n", result.housing_decline * 100)
    @printf("  Total Foreclosures:   %6d\n", result.total_foreclosures)
    @printf("  Total Insolvencies:   %6d\n", result.total_insolvencies)
    @printf("  Final Unemployment:   %6.2f%%\n", result.final_unemployment * 100)
    @printf("  Final Debt/GDP:       %6.2f%%\n", result.final_debt_to_gdp * 100)
    println("-"^60)
    
    # Save result
    output_path = joinpath(@__DIR__, "..", "..", "data", "scenario_results")
    mkpath(output_path)
    save_result(result, joinpath(output_path, "baseline_stable.json"))
    
    return result, history, economy
end

# Run if executed directly
if abspath(PROGRAM_FILE) == @__FILE__
    result, history, economy = run_baseline_stable()
end
