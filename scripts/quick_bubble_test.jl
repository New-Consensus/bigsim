#!/usr/bin/env julia
# Quick test for bubble formation in Real US Economy preset

using Pkg
Pkg.activate(joinpath(@__DIR__, ".."))

include(joinpath(@__DIR__, "..", "src", "econsim", "EconSim.jl"))
using .EconSim
using Random
using Printf

println("Quick 20-year bubble test...")

# Load Real US Economy preset
preset = load_preset("real_us_economy")
println("Loaded preset: $(preset.name)")
println("  Stock momentum: $(preset.stock_market_params.speculation_momentum)")
println("  Stock volatility: $(preset.stock_market_params.volatility)")
println("  Housing momentum: $(preset.housing_market_params.speculation_momentum)")

# Run 20-year simulation
params = EconomyParams(n_households = 500, n_firms = 50)
rng = Random.MersenneTwister(42)  # Different seed
economy = initialize_economy(params, rng)

n_steps = 240  # 20 years
history = Vector{StepMetrics}(undef, n_steps)
last_metrics = collect_metrics(economy, nothing)

peak_pe = 0.0
min_pe = 17.0
peak_stock = 0.0
min_stock = 100.0
crashes_detected = 0

println("\nRunning 20-year simulation...")
for step in 1:n_steps
    global last_metrics, peak_pe, min_pe, peak_stock, min_stock, crashes_detected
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
    peak_pe = max(peak_pe, metrics.stock_pe_ratio)
    min_pe = min(min_pe, metrics.stock_pe_ratio)
    peak_stock = max(peak_stock, metrics.stock_index)
    min_stock = min(min_stock, metrics.stock_index)
    
    # Detect crash
    if economy.stock_market.is_crashing && economy.stock_market.crash_months_elapsed == 1
        crashes_detected += 1
        @printf("  *** CRASH DETECTED at year %.1f ***\n", step / 12)
    end
    
    if step % 24 == 0
        year = step ÷ 12
        @printf("  Year %2d: P/E=%5.1f, stock=%6.1f, momentum=%6.3f, bubble=%s, crashing=%s\n",
               year, metrics.stock_pe_ratio, metrics.stock_index, 
               economy.stock_market.momentum_state,
               economy.stock_market.is_in_bubble ? "YES" : "no",
               economy.stock_market.is_crashing ? "YES" : "no")
    end
end

final_m = history[end]
println("\nSummary:")
@printf("  P/E Range: %.1f - %.1f (final: %.1f)\n", min_pe, peak_pe, final_m.stock_pe_ratio)
@printf("  Stock Index Range: %.1f - %.1f (final: %.1f)\n", min_stock, peak_stock, final_m.stock_index)
@printf("  Crashes Detected: %d\n", crashes_detected)
println("  Bubble threshold: $(preset.stock_market_params.pe_bubble_threshold)")

if peak_pe > preset.stock_market_params.pe_bubble_threshold
    println("\n✓ Bubbles ARE forming (P/E exceeded threshold)")
else
    println("\n⚠ No bubbles formed yet (P/E never exceeded threshold)")
end
