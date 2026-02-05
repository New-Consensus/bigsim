#!/usr/bin/env julia
# Phase 13: GFC Replay Scenario
# Trigger a housing bubble, let it crash, observe cascade
# Uses bank bailout only (what actually happened in 2008)

if !@isdefined(ScenarioResult)
    println("Loading modules...")
    include(joinpath(@__DIR__, "scenario_utils.jl"))
end

function run_gfc_replay(;
    n_years::Int = 15,
    seed::Int = 2008,
    bubble_injection_year::Int = 3,
    verbose::Bool = true
)
    println("\n" * "="^60)
    println("SCENARIO: GFC REPLAY (Bank Bailout Only)")
    println("="^60)
    println("  Duration: $n_years years ($(n_years * 12) months)")
    println("  Seed: $seed")
    println("  Bubble injection: Year $bubble_injection_year")
    println("  Policy: Bank bailouts (TARP), QE, NO homeowner bailout")
    println("="^60)
    
    n_steps = n_years * 12
    bubble_injection_step = bubble_injection_year * 12
    crash_step = (bubble_injection_year + 2) * 12  # Crash 2 years after bubble
    
    # Get GFC parameters
    policy_params = gfc_bank_bailout_params()
    
    # Initialize economy
    params = default_scenario_params()
    rng = Random.MersenneTwister(seed)
    economy = initialize_economy(params, rng)
    
    history = Vector{StepMetrics}(undef, n_steps)
    last_metrics = collect_metrics(economy, nothing)
    
    # Configure housing market for bubble
    housing_params = configure_housing_bubble(appreciation_rate = 0.15)
    
    println("\nRunning simulation...")
    
    for step in 1:n_steps
        # Inject bubble at specified year
        if step == bubble_injection_step
            println("\n>>> Step $step: Injecting housing bubble")
            inject_housing_bubble!(economy, price_multiplier = 1.4)
            inject_stock_bubble!(economy, price_multiplier = 1.6, pe_ratio = 28.0)
        end
        
        # Trigger crash
        if step == crash_step
            println("\n>>> Step $step: Triggering crisis cascade")
            trigger_housing_crash!(economy, magnitude = -0.27)  # GFC housing drop
            trigger_stock_crash!(economy, magnitude = -0.57)     # GFC stock drop
        end
        
        metrics = step!(
            economy, params;
            housing_market_params = housing_params,
            stock_market_params = configure_stock_bubble(),
            bailout_params = policy_params.bailout_params,
            stimulus_params = policy_params.stimulus_params,
            fed_params = policy_params.fed_params,
            qe_params = policy_params.qe_params,
            rng = rng,
            last_metrics = last_metrics
        )
        
        history[step] = metrics
        last_metrics = metrics
        
        # Progress reporting
        if verbose && step % 24 == 0
            year = step ÷ 12
            println("Year $year: unemp=$(round(metrics.unemployment_rate * 100, digits=1))%, " *
                   "stock=$(round(metrics.stock_index, digits=0)), " *
                   "housing=$(round(metrics.home_price_index, digits=0)), " *
                   "foreclosures=$(metrics.total_foreclosures), " *
                   "fed_rate=$(round(metrics.fed_funds_rate * 100, digits=2))%")
        end
    end
    
    # Create result
    result = create_scenario_result("GFC Replay (Bank Bailout)", seed, history, economy;
                                    crisis_start = crash_step)
    
    # Print summary
    println("\n" * "-"^60)
    println("GFC REPLAY RESULTS")
    println("-"^60)
    @printf("  Peak Unemployment:    %6.2f%% (target: 10%%)\n", result.peak_unemployment * 100)
    @printf("  GDP Decline:          %6.2f%% (target: -4.3%%)\n", result.gdp_decline * 100)
    @printf("  Stock Decline:        %6.2f%% (target: -57%%)\n", result.stock_decline * 100)
    @printf("  Housing Decline:      %6.2f%% (target: -27%%)\n", result.housing_decline * 100)
    @printf("  Recovery Months:      %6d\n", result.recovery_months)
    @printf("  Bank Bailout Cost:    %6.0f\n", result.bank_bailout_cost)
    @printf("  QE Total:             %6.0f\n", result.qe_total)
    @printf("  Total Foreclosures:   %6d\n", result.total_foreclosures)
    @printf("  Total Insolvencies:   %6d\n", result.total_insolvencies)
    @printf("  Final Debt/GDP:       %6.2f%%\n", result.final_debt_to_gdp * 100)
    println("-"^60)
    
    # Save result
    output_path = joinpath(@__DIR__, "..", "..", "data", "scenario_results")
    mkpath(output_path)
    save_result(result, joinpath(output_path, "gfc_replay.json"))
    
    return result, history, economy
end

# Run if executed directly
if abspath(PROGRAM_FILE) == @__FILE__
    result, history, economy = run_gfc_replay()
end
