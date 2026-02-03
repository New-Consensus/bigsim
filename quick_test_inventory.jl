# Quick test: check capacity utilization and inventory after Bug 24 fix
using Pkg
Pkg.activate(".")
include("src/econsim/EconSim.jl")
using .EconSim
using Random, Statistics, Printf

function run_test(; seed=42)
    params = EconomyParams()
    rng = Random.MersenneTwister(seed)
    economy = initialize_economy(params, rng)
    
    history = []
    global last_metrics = nothing
    
    for step_num in 1:240
        metrics = step!(economy, params; rng=rng, last_metrics=last_metrics)
        push!(history, metrics)
        global last_metrics = metrics
    end
    
    return history, economy
end

println("Testing Bug 24 fix: inventory-aware production")
println("=" ^ 70)

for seed in [42, 123, 456]
    h, e = run_test(seed=seed)
    
    avg_cap = mean(m.avg_capacity_utilization for m in h) * 100
    min_cap = minimum(m.avg_capacity_utilization for m in h) * 100
    max_cap = maximum(m.avg_capacity_utilization for m in h) * 100
    
    avg_inv = mean(m.inventory_months for m in h)
    min_inv = minimum(m.inventory_months for m in h)
    max_inv = maximum(m.inventory_months for m in h)
    
    avg_unemp = mean(m.unemployment_rate for m in h) * 100
    
    # GDP growth
    y1 = mean(m.total_production for m in h[1:12])
    y20 = mean(m.total_production for m in h[229:240])
    gdp_growth = ((y20/y1)^(1/19) - 1) * 100
    
    # Inflation
    annual_inflations = Float64[]
    for year in 1:20
        p_start = h[(year-1)*12 + 1].avg_price
        p_end = h[year*12].avg_price
        push!(annual_inflations, (p_end / p_start - 1) * 100)
    end
    avg_inflation = mean(annual_inflations)
    
    # Debt
    final_debt = h[240].government_debt / (h[240].gdp * 12) * 100
    
    @printf("\nSeed %d:\n", seed)
    @printf("  Capacity utilization: avg=%.1f%%, range=[%.1f%%, %.1f%%]  (target: 75-85%%)\n", avg_cap, min_cap, max_cap)
    @printf("  Inventory months:     avg=%.1f, range=[%.1f, %.1f]  (target: 1-3)\n", avg_inv, min_inv, max_inv)
    @printf("  Unemployment:         avg=%.1f%%\n", avg_unemp)
    @printf("  Real GDP growth:      %.1f%%/yr\n", gdp_growth)
    @printf("  Inflation:            %.1f%%/yr\n", avg_inflation)
    @printf("  Debt/GDP:             %.0f%%\n", final_debt)
end
