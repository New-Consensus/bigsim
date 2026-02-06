#!/usr/bin/env julia
cd(@__DIR__)
include("src/econsim/EconSim.jl")
using .EconSim
using Statistics

println("Running 10K/800 for 480 months (40 years)...")
params = EconomyParams(n_households = 10000, n_firms = 800)
history, eco = run_simulation_with_economy(params, 480; seed=42, verbose=true)

# Analyze results
println("\n========== SUMMARY ==========")

# Unemployment
unemp = [h.unemployment_rate for h in history]
println("Unemployment: avg=$(round(mean(unemp)*100, digits=1))%, peak=$(round(maximum(unemp)*100, digits=1))%")
println("  Last 120 months avg: $(round(mean(unemp[end-119:end])*100, digits=1))%")

# GDP CAGR
gdp_start = mean([h.gdp for h in history[1:12]])
gdp_end = mean([h.gdp for h in history[end-11:end]])
years = 480 / 12
gdp_cagr = (gdp_end / max(gdp_start, 1.0))^(1/years) - 1
println("GDP: start=$(round(gdp_start, digits=0)), end=$(round(gdp_end, digits=0)), CAGR=$(round(gdp_cagr*100, digits=2))%")

# Inflation
inflation = [h.inflation for h in history]
println("Inflation (monthly): avg=$(round(mean(inflation)*100, digits=3))%, annualized=$(round(mean(inflation)*12*100, digits=1))%")

# Profit margins (approximate from available data)
println("\nDone.")
