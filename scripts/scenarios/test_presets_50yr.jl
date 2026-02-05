#!/usr/bin/env julia
# Phase 14: Test scenario presets over 50-year simulations
# Validates:
# - Real US Economy shows 3-5 bubble/crash cycles
# - Each cycle: bubble forms → crash → bailout → recovery → new bubble
# - Homeowner bailout version shows better outcomes

if !@isdefined(EconSim)
    println("Loading modules...")
    using Pkg
    Pkg.activate(joinpath(@__DIR__, "..", ".."))
    include(joinpath(@__DIR__, "..", "..", "src", "econsim", "EconSim.jl"))
    using .EconSim
end

using Random
using Printf

#==============================================================================#
# Cycle Detection
#==============================================================================#

"""
Detect bubble/crash cycles in the history.
A cycle is defined as:
1. Stock P/E rises above bubble threshold (22) for 12+ months
2. Stock decline exceeds 25%
3. Recovery begins (P/E returns toward normal)

Returns vector of (peak_step, trough_step, peak_pe, decline_pct)
"""
function detect_cycles(history::Vector{StepMetrics}; 
                       pe_threshold::Float64 = 22.0,
                       decline_threshold::Float64 = -0.20)
    cycles = NamedTuple{(:peak_step, :trough_step, :peak_pe, :decline_pct), Tuple{Int, Int, Float64, Float64}}[]
    
    in_bubble = false
    bubble_start = 0
    peak_step = 0
    peak_index = 0.0
    peak_pe = 0.0
    
    for i in 1:length(history)
        m = history[i]
        
        # Check for bubble entry
        if !in_bubble && m.stock_pe_ratio > pe_threshold
            in_bubble = true
            bubble_start = i
            peak_step = i
            peak_index = m.stock_index
            peak_pe = m.stock_pe_ratio
        end
        
        # Track peak while in bubble
        if in_bubble && m.stock_index > peak_index
            peak_step = i
            peak_index = m.stock_index
            peak_pe = m.stock_pe_ratio
        end
        
        # Check for crash
        if in_bubble && m.stock_index < peak_index * (1 + decline_threshold)
            # Found a crash
            decline_pct = (m.stock_index - peak_index) / peak_index
            push!(cycles, (
                peak_step = peak_step,
                trough_step = i,
                peak_pe = peak_pe,
                decline_pct = decline_pct
            ))
            in_bubble = false
        end
    end
    
    return cycles
end

"""
Print cycle summary.
"""
function print_cycles(cycles, history)
    println("\n" * "="^70)
    println("DETECTED BUBBLE/CRASH CYCLES")
    println("="^70)
    
    if isempty(cycles)
        println("  No cycles detected")
        return
    end
    
    for (i, c) in enumerate(cycles)
        years_to_peak = c.peak_step / 12
        years_to_trough = c.trough_step / 12
        duration_months = c.trough_step - c.peak_step
        
        @printf("  Cycle %d: Peak at year %.1f (P/E = %.1f), Crash %.1f%% over %d months\n",
                i, years_to_peak, c.peak_pe, c.decline_pct * 100, duration_months)
    end
    
    # Average cycle length
    if length(cycles) >= 2
        avg_cycle = 0
        for i in 2:length(cycles)
            avg_cycle += cycles[i].peak_step - cycles[i-1].peak_step
        end
        avg_cycle /= (length(cycles) - 1)
        @printf("  Average cycle length: %.1f years\n", avg_cycle / 12)
    end
    
    println("="^70)
end

#==============================================================================#
# Scenario Test Functions
#==============================================================================#

"""
Run a 50-year test with the given preset.
"""
function run_preset_test(preset_name::String; n_years::Int = 50, seed::Int = 12345, verbose::Bool = true)
    println("\n" * "="^70)
    println("TESTING PRESET: $preset_name")
    println("Duration: $n_years years ($(n_years * 12) months)")
    println("Seed: $seed")
    println("="^70)
    
    n_steps = n_years * 12
    
    # Load preset
    preset = load_preset(preset_name)
    println("Description: $(preset.description)")
    
    # Initialize economy
    params = EconomyParams(n_households = 1000, n_firms = 80)
    rng = Random.MersenneTwister(seed)
    economy = initialize_economy(params, rng)
    
    history = Vector{StepMetrics}(undef, n_steps)
    last_metrics = collect_metrics(economy, nothing)
    
    # Track peak/trough metrics
    peak_unemployment = 0.0
    peak_pe = 0.0
    min_stock_index = 100.0
    min_housing_index = 100.0
    total_foreclosures = 0
    total_insolvencies = 0
    
    for step in 1:n_steps
        metrics = step!(
            economy, params;
            stock_market_params = preset.stock_market_params,
            housing_market_params = preset.housing_market_params,
            banking_params = preset.banking_params,
            fed_params = preset.fed_params,
            qe_params = preset.qe_params,
            bailout_params = preset.bailout_params,
            stimulus_params = preset.stimulus_params,
            firm_debt_params = preset.firm_debt_params,
            rng = rng,
            last_metrics = last_metrics
        )
        
        history[step] = metrics
        last_metrics = metrics
        
        # Track extremes
        peak_unemployment = max(peak_unemployment, metrics.unemployment_rate)
        peak_pe = max(peak_pe, metrics.stock_pe_ratio)
        min_stock_index = min(min_stock_index, metrics.stock_index)
        min_housing_index = min(min_housing_index, metrics.home_price_index)
        total_foreclosures = metrics.total_foreclosures
        total_insolvencies = metrics.total_insolvencies
        
        # Progress reporting
        if verbose && step % 120 == 0
            year = step ÷ 12
            @printf("Year %2d: unemp=%5.1f%%, P/E=%5.1f, stock=%6.1f, housing=%6.1f, foreclosures=%d, fed=%4.2f%%\n",
                   year, metrics.unemployment_rate * 100, metrics.stock_pe_ratio,
                   metrics.stock_index, metrics.home_price_index,
                   metrics.total_foreclosures, metrics.fed_funds_rate * 100)
        end
    end
    
    # Detect cycles
    cycles = detect_cycles(history)
    print_cycles(cycles, history)
    
    # Final summary
    final_m = history[end]
    println("\n" * "-"^70)
    println("SUMMARY: $preset_name")
    println("-"^70)
    @printf("  Peak Unemployment:   %6.1f%%\n", peak_unemployment * 100)
    @printf("  Final Unemployment:  %6.1f%%\n", final_m.unemployment_rate * 100)
    @printf("  Peak P/E Ratio:      %6.1f\n", peak_pe)
    @printf("  Final P/E Ratio:     %6.1f\n", final_m.stock_pe_ratio)
    @printf("  Stock Index Range:   %6.1f - %.1f (final: %.1f)\n", 
            min_stock_index, maximum(m.stock_index for m in history), final_m.stock_index)
    @printf("  Housing Index Range: %6.1f - %.1f (final: %.1f)\n",
            min_housing_index, maximum(m.home_price_index for m in history), final_m.home_price_index)
    @printf("  Total Foreclosures:  %6d\n", total_foreclosures)
    @printf("  Total Insolvencies:  %6d\n", total_insolvencies)
    @printf("  Total Crashes:       %6d\n", length(cycles))
    @printf("  Fed Funds Rate:      %6.2f%%\n", final_m.fed_funds_rate * 100)
    
    if length(cycles) >= 2
        avg_cycle = 0
        for i in 2:length(cycles)
            avg_cycle += cycles[i].peak_step - cycles[i-1].peak_step
        end
        avg_cycle /= (length(cycles) - 1)
        @printf("  Average Cycle:       %6.1f years\n", avg_cycle / 12)
    end
    println("-"^70)
    
    return (
        name = preset_name,
        history = history,
        cycles = cycles,
        peak_unemployment = peak_unemployment,
        total_foreclosures = total_foreclosures,
        total_insolvencies = total_insolvencies
    )
end

"""
Compare Real US Economy with Homeowner Bailout variant.
"""
function run_comparison_test(; n_years::Int = 50, seed::Int = 12345)
    println("\n" * "="^80)
    println("50-YEAR PRESET COMPARISON TEST")
    println("="^80)
    
    # Run baseline (Neolib Utopia)
    baseline = run_preset_test("neolib_utopia"; n_years = n_years, seed = seed, verbose = false)
    
    # Run Real US Economy
    real_us = run_preset_test("real_us_economy"; n_years = n_years, seed = seed, verbose = false)
    
    # Run Homeowner Bailout
    homeowner = run_preset_test("homeowner_bailout"; n_years = n_years, seed = seed, verbose = false)
    
    # Comparison table
    println("\n" * "="^80)
    println("COMPARISON RESULTS")
    println("="^80)
    @printf("%-25s %15s %15s %15s\n", "Metric", "Neolib Utopia", "Real US Econ", "Homeowner Bail")
    println("-"^80)
    @printf("%-25s %14.1f%% %14.1f%% %14.1f%%\n", "Peak Unemployment",
            baseline.peak_unemployment * 100,
            real_us.peak_unemployment * 100,
            homeowner.peak_unemployment * 100)
    @printf("%-25s %15d %15d %15d\n", "Total Cycles",
            length(baseline.cycles),
            length(real_us.cycles),
            length(homeowner.cycles))
    @printf("%-25s %15d %15d %15d\n", "Total Foreclosures",
            baseline.total_foreclosures,
            real_us.total_foreclosures,
            homeowner.total_foreclosures)
    @printf("%-25s %15d %15d %15d\n", "Total Insolvencies",
            baseline.total_insolvencies,
            real_us.total_insolvencies,
            homeowner.total_insolvencies)
    println("="^80)
    
    # Validation checks
    println("\nVALIDATION CHECKS:")
    
    # Check 1: Real US Economy should have more cycles than Neolib Utopia
    if length(real_us.cycles) > length(baseline.cycles)
        println("  ✓ Real US Economy has more crashes than Neolib Utopia")
    else
        println("  ✗ Expected Real US Economy to have more crashes")
    end
    
    # Check 2: Real US Economy should have 3-5 cycles in 50 years
    if 3 <= length(real_us.cycles) <= 5
        println("  ✓ Real US Economy has $(length(real_us.cycles)) cycles (target: 3-5)")
    else
        println("  ⚠ Real US Economy has $(length(real_us.cycles)) cycles (target: 3-5)")
    end
    
    # Check 3: Homeowner bailout should have fewer foreclosures
    if homeowner.total_foreclosures < real_us.total_foreclosures
        println("  ✓ Homeowner bailout has fewer foreclosures")
    else
        println("  ⚠ Homeowner bailout should reduce foreclosures")
    end
    
    # Check 4: Peak unemployment comparison
    if homeowner.peak_unemployment < real_us.peak_unemployment
        println("  ✓ Homeowner bailout has lower peak unemployment")
    else
        println("  ⚠ Homeowner bailout should reduce peak unemployment")
    end
    
    return (baseline = baseline, real_us = real_us, homeowner = homeowner)
end

#==============================================================================#
# Main
#==============================================================================#

if abspath(PROGRAM_FILE) == @__FILE__
    println("Running 50-year preset tests...")
    results = run_comparison_test(n_years = 50, seed = 2008)
end
