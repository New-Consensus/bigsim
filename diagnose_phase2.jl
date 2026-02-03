# Phase 2 Diagnostic: GDP growth, price/wage ratio, avg unemployment
# Tests different productivity growth rates to find optimal calibration

using Pkg
Pkg.activate(".")

include("src/econsim/EconSim.jl")
using .EconSim

using Random
using Statistics
using Printf

function run_with_productivity(growth_rate::Float64; seed::Int=42)
    params = EconomyParams()
    productivity_params = ProductivityParams(base_growth_rate=growth_rate)
    
    rng = Random.MersenneTwister(seed)
    economy = initialize_economy(params, rng)
    
    history = []
    last_metrics = nothing
    
    for step in 1:240
        metrics = step!(economy, params; 
            rng=rng, 
            last_metrics=last_metrics,
            productivity_params=productivity_params)
        push!(history, metrics)
        last_metrics = metrics
    end
    
    return history
end

function analyze(history, label::String)
    println("\n" * "=" ^ 60)
    println("  $label")
    println("=" ^ 60)
    
    # GDP growth
    y1_gdp = mean(m.gdp for m in history[1:12])
    y20_gdp = mean(m.gdp for m in history[229:240])
    annual_growth = (y20_gdp / y1_gdp)^(1/19) - 1
    
    # Unemployment
    avg_unemp = mean(m.unemployment_rate for m in history) * 100
    min_unemp = minimum(m.unemployment_rate for m in history) * 100
    max_unemp = maximum(m.unemployment_rate for m in history) * 100
    
    # Price/wage ratio over time
    pw_ratios = [m.avg_price / m.avg_wage for m in history]
    avg_pw = mean(pw_ratios)
    final_pw = mean(pw_ratios[229:240])
    initial_pw = mean(pw_ratios[1:12])
    
    # Real wage trend
    initial_rw = history[12].avg_wage / history[12].avg_price
    final_rw = history[240].avg_wage / history[240].avg_price
    rw_change = (final_rw / initial_rw - 1) * 100
    
    # GDP volatility
    gdp_cv = std(m.gdp for m in history) / mean(m.gdp for m in history) * 100
    
    # Debt/GDP
    final_debt_gdp = history[240].government_debt / (history[240].gdp * 12) * 100
    
    @printf("  GDP growth:          %+.1f%%/year (target: 1-3%%)\n", annual_growth * 100)
    @printf("  GDP volatility (CV): %.1f%% (target: <20%%)\n", gdp_cv)
    @printf("  Avg unemployment:    %.1f%% (target: 4-8%%)\n", avg_unemp)
    @printf("  Min unemployment:    %.1f%% (hard limit: >3%%)\n", min_unemp)
    @printf("  Max unemployment:    %.1f%% (hard limit: <15%%)\n", max_unemp)
    @printf("  Price/wage (initial):%.2f (target: 0.5-1.0)\n", initial_pw)
    @printf("  Price/wage (final):  %.2f (target: 0.5-1.0)\n", final_pw)
    @printf("  Price/wage (avg):    %.2f\n", avg_pw)
    @printf("  Real wage change:    %+.0f%% (target: >0%%)\n", rw_change)
    @printf("  Final debt/GDP:      %.0f%% (target: <100%%)\n", final_debt_gdp)
    
    # Year-by-year GDP for growth trend
    println("\n  Year-by-year GDP:")
    for year in [1, 5, 10, 15, 20]
        idx = year * 12
        yr_gdp = mean(m.gdp for m in history[max(1,(year-1)*12+1):idx])
        yr_unemp = mean(m.unemployment_rate for m in history[max(1,(year-1)*12+1):idx]) * 100
        yr_pw = mean(m.avg_price / m.avg_wage for m in history[max(1,(year-1)*12+1):idx])
        @printf("    Year %2d: GDP=%8.0f  Unemp=%.1f%%  P/W=%.2f\n", year, yr_gdp, yr_unemp, yr_pw)
    end
    
    return (growth=annual_growth, avg_unemp=avg_unemp, final_pw=final_pw, 
            min_unemp=min_unemp, max_unemp=max_unemp, debt_gdp=final_debt_gdp)
end

println("PHASE 2 DIAGNOSTIC: Testing productivity growth rates")
println("Current: 0.0005/month (0.6%/year)")
println("Goal: Find rate that gives 1-2% GDP growth AND price/wage < 1.0")

# Test different growth rates
rates = [0.0005, 0.0008, 0.0010, 0.0012, 0.0015]
labels = ["0.05%/mo (0.6%/yr - CURRENT)", 
          "0.08%/mo (1.0%/yr)", 
          "0.10%/mo (1.2%/yr)",
          "0.12%/mo (1.5%/yr)",
          "0.15%/mo (1.8%/yr)"]

results = []
for (rate, label) in zip(rates, labels)
    h = run_with_productivity(rate)
    r = analyze(h, label)
    push!(results, r)
end

# Summary comparison
println("\n" * "=" ^ 70)
println("SUMMARY COMPARISON")
println("=" ^ 70)
@printf("%-30s %8s %8s %8s %8s %8s\n", "Rate", "GDP gr", "AvgUn%", "P/W", "MinUn%", "Debt%")
println("-" ^ 70)
for (i, (label, r)) in enumerate(zip(labels, results))
    short_label = split(label, "(")[1]
    @printf("%-30s %+7.1f%% %7.1f%% %7.2f %7.1f%% %7.0f%%\n",
        short_label, r.growth*100, r.avg_unemp, r.final_pw, r.min_unemp, r.debt_gdp)
end

# Multi-seed test for best candidate
println("\n" * "=" ^ 70)
println("MULTI-SEED ROBUSTNESS TEST (rate = 0.0010)")
println("=" ^ 70)

for seed in [42, 123, 456, 789, 2024]
    h = run_with_productivity(0.0010; seed=seed)
    r = analyze(h, "Seed $seed")
end
