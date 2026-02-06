#!/usr/bin/env julia
# Margin trajectory over time

using Pkg
Pkg.activate(".")

include("src/econsim/EconSim.jl")
using .EconSim
using Statistics: mean

for (nh, nf) in [(1000, 80), (10000, 800)]
    println("\n$nh households, $nf firms — 5-year chunks")
    
    params = EconomyParams(n_households = nh, n_firms = nf)
    history, eco = run_simulation_with_economy(params, 480; seed=42)
    
    for chunk_start in [1, 61, 121, 181, 241, 361, 421]
        chunk_end = min(chunk_start + 59, 480)
        chunk = history[chunk_start:chunk_end]
        
        avg_unemp = mean([m.unemployment_rate for m in chunk])
        avg_margin = mean([m.avg_profit_margin for m in chunk])
        avg_gdp = mean([m.gdp for m in chunk])
        
        year_start = (chunk_start - 1) ÷ 12
        year_end = (chunk_end - 1) ÷ 12
        println("  Y$(year_start)-$(year_end): unemp=$(round(avg_unemp*100,digits=1))%, margin=$(round(avg_margin*100,digits=1))%, gdp=$(round(avg_gdp, digits=0))")
    end
end
