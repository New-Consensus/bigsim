#!/usr/bin/env julia
cd(@__DIR__)
include("src/econsim/EconSim.jl")
using .EconSim
using Statistics

println("Running 10K/800 for 480 months (40 years)...")
params = EconomyParams(n_households = 10000, n_firms = 800)
history, eco = run_simulation_with_economy(params, 480; seed=42)

# Analyze results
println("\n========== DETAILED RESULTS ==========")

# Unemployment
unemp = [h.unemployment_rate for h in history]
println("Unemployment:")
println("  Average: $(round(mean(unemp)*100, digits=1))%")
println("  Peak: $(round(maximum(unemp)*100, digits=1))%")
println("  Last 120mo avg: $(round(mean(unemp[end-119:end])*100, digits=1))%")
println("  Std dev: $(round(std(unemp)*100, digits=1))%")

# GDP
gdp_vals = [h.gdp for h in history]
gdp_start = mean(gdp_vals[1:12])
gdp_end = mean(gdp_vals[end-11:end])
years = 480 / 12
gdp_cagr = (gdp_end / max(gdp_start, 1.0))^(1/years) - 1
println("\nGDP:")
println("  Start (year 1): $(round(gdp_start, digits=0))")
println("  End (year 40): $(round(gdp_end, digits=0))")
println("  CAGR: $(round(gdp_cagr*100, digits=2))%")

# Inflation
inflation = [h.inflation for h in history]
println("\nInflation (monthly):")
println("  Average: $(round(mean(inflation)*100, digits=3))%")
println("  Annualized: $(round(mean(inflation)*12*100, digits=2))%")

# Profit margins and markup from StepMetrics
if hasfield(typeof(history[1]), :avg_markup)
    markups = [h.avg_markup for h in history]
    println("\nMarkup: avg=$(round(mean(markups)*100, digits=1))%")
end
if hasfield(typeof(history[1]), :avg_profit_margin)
    margins = [h.avg_profit_margin for h in history]
    println("Profit margin: avg=$(round(mean(margins)*100, digits=1))%")
end

# Government debt
if hasfield(typeof(history[1]), :govt_debt_to_gdp)
    debt = [h.govt_debt_to_gdp for h in history]
    println("\nGovt Debt/GDP: start=$(round(debt[12]*100, digits=0))%, end=$(round(debt[end]*100, digits=0))%")
end

# Check what metrics are available
println("\n--- Available metric fields ---")
println(fieldnames(typeof(history[1])))

# Compute profit metrics from available data
println("\n--- Key metrics by year ---")
for y in [1, 5, 10, 20, 30, 40]
    start_m = (y-1)*12 + 1
    end_m = min(y*12, length(history))
    start_m > length(history) && break
    yr = history[start_m:end_m]
    avg_u = mean([h.unemployment_rate for h in yr])
    avg_gdp = mean([h.gdp for h in yr])
    avg_inf = mean([h.inflation for h in yr]) * 12
    avg_w = mean([h.avg_wage for h in yr])
    avg_p = mean([h.avg_price for h in yr])
    println("  Year $y: unemp=$(round(avg_u*100,digits=1))%, GDP=$(round(avg_gdp,digits=0)), inf=$(round(avg_inf*100,digits=1))%, wage=$(round(avg_w,digits=2)), price=$(round(avg_p,digits=2))")
end

println("\nDone.")
