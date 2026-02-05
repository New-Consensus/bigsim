#!/usr/bin/env julia
# Quick test for preset functionality

using Pkg
Pkg.activate(joinpath(@__DIR__, ".."))

include(joinpath(@__DIR__, "..", "src", "econsim", "EconSim.jl"))
using .EconSim
using Random

println("Quick 10-year simulation test...")

# Load Real US Economy preset
preset = load_preset("real_us_economy")
println("Loaded preset: $(preset.name)")
println("  Stock momentum: $(preset.stock_market_params.speculation_momentum)")
println("  Credit procyclicality: $(preset.banking_params.credit_procyclicality)")

# Run 10-year simulation
params = EconomyParams(n_households = 500, n_firms = 50)
rng = Random.MersenneTwister(12345)
economy = initialize_economy(params, rng)

n_steps = 120  # 10 years
history = Vector{StepMetrics}(undef, n_steps)
last_metrics = collect_metrics(economy, nothing)

println("\nRunning 10-year simulation...")
for step in 1:n_steps
    global last_metrics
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
    
    if step % 24 == 0
        year = step ÷ 12
        println("  Year $year: unemp=$(round(metrics.unemployment_rate * 100, digits=1))%, " *
               "P/E=$(round(metrics.stock_pe_ratio, digits=1)), " *
               "momentum=$(round(economy.stock_market.momentum_state, digits=3)), " *
               "credit=$(round(economy.banking_sector.credit_cycle_state, digits=3))")
    end
end

final_m = history[end]
println("\nFinal state:")
println("  Unemployment: $(round(final_m.unemployment_rate * 100, digits=1))%")
println("  Stock Index: $(round(final_m.stock_index, digits=1))")
println("  Stock P/E: $(round(final_m.stock_pe_ratio, digits=1))")
println("  Momentum: $(round(economy.stock_market.momentum_state, digits=3))")
println("  Credit cycle: $(round(economy.banking_sector.credit_cycle_state, digits=3))")
println("  Max LTV: $(round(economy.banking_sector.current_max_ltv * 100, digits=1))%")
println("\n✓ 10-year simulation completed successfully!")
