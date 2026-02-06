#!/usr/bin/env julia
cd(@__DIR__)
include("src/econsim/EconSim.jl")
using .EconSim
using Statistics

params = EconomyParams(n_households = 10000, n_firms = 800)
history, eco = run_simulation_with_economy(params, 480; seed=42)

println("Year | Unemp | GDP    | Inflation | Margin | Markup | Wage  | Price | CapUtil | Firms")
println("-"^100)
for y in 1:40
    start_m = (y-1)*12 + 1
    end_m = y*12
    yr = history[start_m:end_m]
    avg_u = mean([h.unemployment_rate for h in yr])
    avg_gdp = mean([h.gdp for h in yr])
    avg_inf = mean([h.inflation for h in yr]) * 12
    avg_margin = mean([h.avg_profit_margin for h in yr])
    avg_markup = mean([h.avg_markup for h in yr])
    avg_w = mean([h.avg_wage for h in yr])
    avg_p = mean([h.avg_price for h in yr])
    avg_cu = mean([h.avg_capacity_utilization for h in yr])
    avg_firms = mean([h.active_firm_count for h in yr])
    
    using Printf
    line = @sprintf("  %2d  | %5.1f%% | %6.0f | %+6.1f%%   | %+5.1f%% | %5.1f%% | %5.2f | %5.2f | %5.1f%%   | %4.0f",
        y, avg_u*100, avg_gdp, avg_inf*100, avg_margin*100, avg_markup*100, avg_w, avg_p, avg_cu*100, avg_firms)
    println(line)
end
