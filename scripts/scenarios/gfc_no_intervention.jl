#!/usr/bin/env julia
# Phase 13: GFC No Intervention Scenario
# Same crisis but NO TARP, NO QE - what would have happened?

if !@isdefined(ScenarioResult)
    println("Loading modules...")
    include(joinpath(@__DIR__, "scenario_utils.jl"))
end

function run_gfc_no_intervention(;
    n_years::Int = 15,
    seed::Int = 2008,
    bubble_injection_year::Int = 3,
    verbose::Bool = true
)
    println("\n" * "="^60)
    println("SCENARIO: GFC NO INTERVENTION (Counterfactual)")
    println("="^60)
    println("  Duration: $n_years years ($(n_years * 12) months)")
    println("  Seed: $seed")
    println("  Bubble injection: Year $bubble_injection_year")
    println("  Policy: NO bank bailouts, NO QE, basic UI only")
    println("="^60)
    
    n_steps = n_years * 12
    bubble_injection_step = bubble_injection_year * 12
    crash_step = (bubble_injection_year + 2) * 12
    
    # Get no intervention parameters
    policy_params = gfc_no_intervention_params()
    
    params = default_scenario_params()
    rng = Random.MersenneTwister(seed)
    economy = initialize_economy(params, rng)
    
    history = Vector{StepMetrics}(undef, n_steps)
    last_metrics = collect_metrics(economy, nothing)
    
    housing_params = configure_housing_bubble(appreciation_rate = 0.15)
    
    println("\nRunning simulation...")
    println("WARNING: This scenario may show severe economic collapse!")
    
    for step in 1:n_steps
        if step == bubble_injection_step
            println("\n>>> Step $step: Injecting housing bubble")
            inject_housing_bubble!(economy, price_multiplier = 1.4)
            inject_stock_bubble!(economy, price_multiplier = 1.6, pe_ratio = 28.0)
        end
        
        if step == crash_step
            println("\n>>> Step $step: Triggering crisis cascade (NO INTERVENTION)")
            trigger_housing_crash!(economy, magnitude = -0.27)
            trigger_stock_crash!(economy, magnitude = -0.57)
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
        
        if verbose && step % 24 == 0
            year = step ÷ 12
            println("Year $year: unemp=$(round(metrics.unemployment_rate * 100, digits=1))%, " *
                   "stock=$(round(metrics.stock_index, digits=0)), " *
                   "housing=$(round(metrics.home_price_index, digits=0)), " *
                   "foreclosures=$(metrics.total_foreclosures), " *
                   "banks_failed=$(metrics.banking_insolvent_count)")
        end
    end
    
    result = create_scenario_result("GFC No Intervention", seed, history, economy;
                                    crisis_start = crash_step)
    
    println("\n" * "-"^60)
    println("GFC NO INTERVENTION RESULTS")
    println("-"^60)
    @printf("  Peak Unemployment:    %6.2f%% (could be Great Depression level!)\n", result.peak_unemployment * 100)
    @printf("  GDP Decline:          %6.2f%%\n", result.gdp_decline * 100)
    @printf("  Stock Decline:        %6.2f%%\n", result.stock_decline * 100)
    @printf("  Housing Decline:      %6.2f%%\n", result.housing_decline * 100)
    @printf("  Recovery Months:      %6d (may never fully recover)\n", result.recovery_months)
    @printf("  Banks Failed:         %6d\n", result.banks_failed)
    @printf("  Total Foreclosures:   %6d\n", result.total_foreclosures)
    @printf("  Total Insolvencies:   %6d\n", result.total_insolvencies)
    @printf("  Final Debt/GDP:       %6.2f%%\n", result.final_debt_to_gdp * 100)
    println("-"^60)
    
    output_path = joinpath(@__DIR__, "..", "..", "data", "scenario_results")
    mkpath(output_path)
    save_result(result, joinpath(output_path, "gfc_no_intervention.json"))
    
    return result, history, economy
end

if abspath(PROGRAM_FILE) == @__FILE__
    result, history, economy = run_gfc_no_intervention()
end
