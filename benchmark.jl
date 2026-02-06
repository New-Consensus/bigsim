#!/usr/bin/env julia
# Benchmark script: 10K households, 600 months, seed=42

using Pkg
Pkg.activate(@__DIR__)

push!(LOAD_PATH, joinpath(@__DIR__, "src", "econsim"))
using EconSim
using Random

println("=== CrashLab Simulation Benchmark ===")
println("Config: 10K households, 600 months (50 years), seed=42")
println()

params = EconomyParams(n_households=10_000, n_firms=1000)

# Warmup run (small)
println("Warmup...")
warmup_params = EconomyParams(n_households=100, n_firms=10)
_ = run_simulation(warmup_params, 10; seed=1)
println("Warmup done.")
println()

# Benchmark run
println("Running benchmark...")
t_start = time_ns()
history = run_simulation(params, 600; seed=42)
t_end = time_ns()

elapsed_sec = (t_end - t_start) / 1e9
println("Elapsed: $(round(elapsed_sec, digits=3)) seconds")
println()

# Print key metrics for correctness verification
last = history[end]
mid = history[300]
println("=== Key Metrics (for correctness check) ===")
println("Step 300:")
println("  GDP: $(round(mid.gdp, digits=2))")
println("  Unemployment: $(round(mid.unemployment_rate * 100, digits=2))%")
println("  Inflation: $(round(mid.inflation * 100, digits=4))%")
println("  Avg Wage: $(round(mid.avg_wage, digits=4))")
println("  Avg Price: $(round(mid.avg_price, digits=4))")
println("  Active Firms: $(mid.active_firm_count)")
println("  Total HH Wealth: $(round(mid.total_household_wealth, digits=2))")
println("  Stock Index: $(round(mid.stock_index, digits=2))")
println("  Home Price Index: $(round(mid.home_price_index, digits=2))")
println("  Fed Rate: $(round(mid.fed_funds_rate * 100, digits=3))%")
println()
println("Step 600 (final):")
println("  GDP: $(round(last.gdp, digits=2))")
println("  Unemployment: $(round(last.unemployment_rate * 100, digits=2))%")
println("  Inflation: $(round(last.inflation * 100, digits=4))%")
println("  Avg Wage: $(round(last.avg_wage, digits=4))")
println("  Avg Price: $(round(last.avg_price, digits=4))")
println("  Active Firms: $(last.active_firm_count)")
println("  Total HH Wealth: $(round(last.total_household_wealth, digits=2))")
println("  Stock Index: $(round(last.stock_index, digits=2))")
println("  Home Price Index: $(round(last.home_price_index, digits=2))")
println("  Fed Rate: $(round(last.fed_funds_rate * 100, digits=3))%")
println("  Govt Debt: $(round(last.government_debt, digits=2))")

# Summary
summary = summarize_history(history)
println()
println("=== Summary ===")
println("  Avg Unemployment: $(round(summary.avg_unemployment * 100, digits=2))%")
println("  Avg Inflation: $(round(summary.avg_inflation * 100, digits=4))%")
println("  GDP Growth: $(round(summary.gdp_growth * 100, digits=2))%")
println("  Max Unemployment: $(round(summary.max_unemployment * 100, digits=2))%")
println()
println("TIME: $(round(elapsed_sec, digits=3))s")
