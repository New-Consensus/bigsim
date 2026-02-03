# Trace what happens in the first 12 months
# Goal: Understand why unemployment starts at 2% and changes

using Pkg
Pkg.activate(".")

include("src/econsim/EconSim.jl")
using .EconSim

using Random
using Statistics
using Printf

params = EconomyParams()
rng = Random.MersenneTwister(42)
economy = initialize_economy(params, rng)

println("=" ^ 70)
println("EARLY DYNAMICS TRACE (First 12 Months)")
println("=" ^ 70)
println("")

# Print header
@printf("%-6s %8s %8s %8s %8s %8s %8s %8s\n",
    "Month", "Employed", "Unemp%", "Firms", "AvgTgt", "AvgEmp", "Hires", "Fires")
println("-" ^ 70)

last_employed = count(h -> h.employed, economy.households)

for step in 1:12
    # Get state before step
    n_employed_before = count(h -> h.employed, economy.households)
    
    # Run step
    metrics = step!(economy, params; rng=rng)
    
    # Get state after step
    n_employed_after = count(h -> h.employed, economy.households)
    n_unemployed = count(h -> !h.employed, economy.households)
    unemp_rate = n_unemployed / length(economy.households) * 100
    
    active_firms = filter(f -> f.is_active, economy.firms)
    avg_target = mean(f.target_employees for f in active_firms)
    avg_emp = mean(length(f.employees) for f in active_firms)
    
    # Calculate hires and fires
    hires = max(0, n_employed_after - n_employed_before)
    fires = max(0, n_employed_before - n_employed_after)
    
    @printf("%-6d %8d %7.1f%% %8d %8.1f %8.1f %8d %8d\n",
        step, n_employed_after, unemp_rate, metrics.active_firm_count,
        avg_target, avg_emp, hires, fires)
end

println("")
println("=" ^ 70)
println("FIRM SIZE DISTRIBUTION (Month 12)")
println("=" ^ 70)

active_firms = filter(f -> f.is_active, economy.firms)
sizes = [length(f.employees) for f in active_firms]
println("Min: $(minimum(sizes)), Max: $(maximum(sizes)), Avg: $(round(mean(sizes), digits=1))")
println("Size distribution:")
for (lo, hi) in [(0,2), (3,5), (6,10), (11,20), (21,50), (51,100)]
    n = count(s -> lo <= s <= hi, sizes)
    println("  $lo-$hi employees: $n firms")
end

println("")
println("=" ^ 70)
println("TARGET vs ACTUAL EMPLOYEES (Sample Firms)")
println("=" ^ 70)

for (i, f) in enumerate(active_firms[1:min(10, length(active_firms))])
    actual = length(f.employees)
    target = f.target_employees
    gap = actual - target
    @printf("Firm %3d: actual=%3d, target=%3d, gap=%+3d\n", f.id, actual, target, gap)
end
