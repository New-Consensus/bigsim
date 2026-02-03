# Test effect of increasing base_productivity on price/wage ratio
# Goal: Start with price/wage < 1.0 without destabilizing the economy

using Pkg
Pkg.activate(".")

include("src/econsim/EconSim.jl")
using .EconSim

using Random
using Statistics
using Printf

function run_with_params(; base_productivity=1.0, growth_rate=0.0005, seed=42)
    params = EconomyParams(base_productivity=base_productivity)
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

function report(history, label)
    println("\n" * "=" ^ 65)
    println("  $label")
    println("=" ^ 65)
    
    unemp_rates = [m.unemployment_rate for m in history]
    
    # Real GDP (total_production)
    y1_real = mean(m.total_production for m in history[1:12])
    y20_real = mean(m.total_production for m in history[229:240])
    real_growth = (y20_real/y1_real)^(1/19) - 1
    
    # Nominal GDP
    y1_nom = mean(m.gdp for m in history[1:12])
    y20_nom = mean(m.gdp for m in history[229:240])
    nom_growth = (y20_nom/y1_nom)^(1/19) - 1
    
    # Price/wage
    pw_y1 = mean(m.avg_price/m.avg_wage for m in history[1:12])
    pw_y5 = mean(m.avg_price/m.avg_wage for m in history[49:60])
    pw_y10 = mean(m.avg_price/m.avg_wage for m in history[109:120])
    pw_y20 = mean(m.avg_price/m.avg_wage for m in history[229:240])
    
    @printf("  Real GDP growth:     %+.1f%%/yr\n", real_growth * 100)
    @printf("  Nominal GDP growth:  %+.1f%%/yr\n", nom_growth * 100)
    @printf("  Avg unemployment:    %.1f%%\n", mean(unemp_rates) * 100)
    @printf("  Min unemployment:    %.1f%%\n", minimum(unemp_rates) * 100)
    @printf("  Max unemployment:    %.1f%%\n", maximum(unemp_rates) * 100)
    @printf("  Final debt/GDP:      %.0f%%\n", history[240].government_debt / (history[240].gdp * 12) * 100)
    @printf("  Price/wage Y1:       %.2f\n", pw_y1)
    @printf("  Price/wage Y5:       %.2f\n", pw_y5)
    @printf("  Price/wage Y10:      %.2f\n", pw_y10)
    @printf("  Price/wage Y20:      %.2f\n", pw_y20)
    
    return (real_growth=real_growth, avg_unemp=mean(unemp_rates), 
            min_unemp=minimum(unemp_rates), max_unemp=maximum(unemp_rates),
            debt=history[240].government_debt / (history[240].gdp * 12),
            pw_y1=pw_y1, pw_y20=pw_y20)
end

# Test different base productivities
println("TESTING BASE PRODUCTIVITY CHANGES")
println("Current base_productivity = 1.0, price/wage starts at ~1.19")
println("Need: price/wage < 1.0")
println("Formula: price/wage = (1 + markup) / productivity")
println("  markup = 0.18 → need productivity > 1.18 for price/wage < 1.0")

for bp in [1.0, 1.15, 1.2, 1.25, 1.3]
    theoretical_pw = (1 + 0.18) / bp
    println("\n  base_productivity=$bp → theoretical initial P/W = $(round(theoretical_pw, digits=2))")
    h = run_with_params(base_productivity=bp)
    report(h, "base_productivity=$bp, seed=42")
end

# Multi-seed test for best candidate (1.2)
println("\n" * "=" ^ 65)
println("MULTI-SEED ROBUSTNESS: base_productivity=1.2")
println("=" ^ 65)

all_pass = true
for seed in [42, 123, 456, 789, 2024]
    h = run_with_params(base_productivity=1.2, seed=seed)
    r = report(h, "Seed $seed (base_productivity=1.2)")
    
    if r.min_unemp < 0.03
        println("  ❌ Min unemployment below 3%!")
        all_pass = false
    end
    if r.max_unemp > 0.15
        println("  ❌ Max unemployment above 15%!")
        all_pass = false
    end
    if r.debt > 1.0
        println("  ❌ Debt/GDP above 100%!")
        all_pass = false
    end
end
println("\n  ALL SEEDS PASS: $all_pass")
