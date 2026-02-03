# Trace Year 8 when unemployment spikes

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

# Run to month 84 (start of year 8)
println("Running to Year 8...")
last_metrics = nothing
for step in 1:84
    global last_metrics
    metrics = step!(economy, params; rng=rng, last_metrics=last_metrics)
    last_metrics = metrics
end

println("")
println("=" ^ 70)
println("YEAR 8 DYNAMICS (Months 85-96)")
println("=" ^ 70)
println("")

@printf("%-6s %8s %8s %8s %8s %8s %10s %10s\n",
    "Month", "Employed", "Unemp%", "Firms", "AvgTgt", "AvgEmp", "GDP", "FirmDeaths")
println("-" ^ 80)

for step in 85:108  # Year 8 and 9
    n_employed_before = count(h -> h.employed, economy.households)
    n_firms_before = count(f -> f.is_active, economy.firms)
    
    global last_metrics
    metrics = step!(economy, params; rng=rng, last_metrics=last_metrics)
    last_metrics = metrics
    
    n_employed_after = count(h -> h.employed, economy.households)
    n_firms_after = metrics.active_firm_count
    unemp_rate = metrics.unemployment_rate * 100
    
    active_firms = filter(f -> f.is_active, economy.firms)
    avg_target = isempty(active_firms) ? 0.0 : mean(f.target_employees for f in active_firms)
    avg_emp = isempty(active_firms) ? 0.0 : mean(length(f.employees) for f in active_firms)
    
    firm_deaths = max(0, n_firms_before - n_firms_after)
    
    @printf("%-6d %8d %7.1f%% %8d %8.1f %8.1f %10.0f %10d\n",
        step, n_employed_after, unemp_rate, n_firms_after,
        avg_target, avg_emp, metrics.gdp, firm_deaths)
end

# Print firm state at end
println("")
println("=" ^ 70)
println("FIRM STATE (Month 108)")
println("=" ^ 70)

active_firms = filter(f -> f.is_active, economy.firms)
println("Active firms: $(length(active_firms))")

# Firm financial health
profitable = count(f -> f.profit > 0, active_firms)
cash_positive = count(f -> f.cash > 0, active_firms)
println("Profitable: $profitable / $(length(active_firms))")
println("Cash positive: $cash_positive / $(length(active_firms))")

# Firm sizes
sizes = [length(f.employees) for f in active_firms]
println("\nSize distribution:")
for (lo, hi) in [(0,2), (3,5), (6,10), (11,20), (21,50)]
    n = count(s -> lo <= s <= hi, sizes)
    println("  $lo-$hi employees: $n firms")
end

# Inventory situation
inv_months = [f.inventory / max(f.sales, 1.0) for f in active_firms]
println("\nInventory months: min=$(round(minimum(inv_months), digits=1)), avg=$(round(mean(inv_months), digits=1)), max=$(round(maximum(inv_months), digits=1))")
