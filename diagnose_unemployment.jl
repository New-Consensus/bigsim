# Diagnose why average unemployment stays at 8% (target 4-8%)
# Break down unemployment by component:
# - Frictional (job transition delay, match friction)
# - Cyclical (recession-driven)
# - Government employment effects

using Pkg
Pkg.activate(".")

include("src/econsim/EconSim.jl")
using .EconSim

using Random
using Statistics
using Printf

function run_and_trace(; seed=42)
    params = EconomyParams()
    rng = Random.MersenneTwister(seed)
    economy = initialize_economy(params, rng)
    
    history = []
    last_metrics = nothing
    
    for step in 1:240
        metrics = step!(economy, params; rng=rng, last_metrics=last_metrics)
        push!(history, metrics)
        last_metrics = metrics
    end
    
    return history, economy
end

h, econ = run_and_trace(seed=42)

println("=" ^ 80)
println("UNEMPLOYMENT DYNAMICS DIAGNOSTIC (Seed 42)")
println("=" ^ 80)

# Year-by-year unemployment decomposition
println("\n=== UNEMPLOYMENT OVER TIME ===")
@printf("%-5s  %-7s %-7s %-7s %-7s %-7s %-7s %-7s\n",
    "Year", "Avg%", "Min%", "Max%", "GovEmp", "Firms", "AvgSize", "Hiring")
println("-" ^ 70)

for year in 1:20
    y_start = (year-1)*12 + 1
    y_end = year * 12
    
    avg_unemp = mean(h[i].unemployment_rate for i in y_start:y_end) * 100
    min_unemp = minimum(h[i].unemployment_rate for i in y_start:y_end) * 100
    max_unemp = maximum(h[i].unemployment_rate for i in y_start:y_end) * 100
    avg_firms = mean(h[i].active_firm_count for i in y_start:y_end)
    
    @printf("Y%-4d  %6.1f%% %6.1f%% %6.1f%% %7s %7.0f %7s %7s\n",
        year, avg_unemp, min_unemp, max_unemp, "-", avg_firms, "-", "-")
end

# Check how much time is spent in each unemployment band
println("\n=== TIME SPENT IN UNEMPLOYMENT BANDS ===")
bands = [(0, 4, "< 4%"), (4, 5, "4-5%"), (5, 6, "5-6%"), (6, 7, "6-7%"), 
         (7, 8, "7-8%"), (8, 9, "8-9%"), (9, 10, "9-10%"), (10, 15, "> 10%")]

total_months = length(h)
for (lo, hi, label) in bands
    n = count(m -> lo/100 <= m.unemployment_rate < hi/100, h)
    pct = n / total_months * 100
    bar = repeat("█", round(Int, pct / 2))
    @printf("  %-8s: %3d months (%5.1f%%) %s\n", label, n, pct, bar)
end

# Analyze cycle phases
println("\n=== BUSINESS CYCLE ANALYSIS ===")
println("Identifying expansion and recession phases:")
# Define: expansion = unemployment falling or below 7%, recession = above 9%

phase = "startup"
phase_start = 1
phases = []

for i in 2:length(h)
    unemp = h[i].unemployment_rate * 100
    prev_unemp = h[i-1].unemployment_rate * 100
    
    new_phase = if unemp < 7
        "expansion"
    elseif unemp > 9
        "recession"
    else
        "transition"
    end
    
    if new_phase != phase && i > 12  # Skip first year of adjustment
        push!(phases, (phase=phase, start_month=phase_start, end_month=i-1, 
                       duration=i-1-phase_start+1,
                       avg_unemp=mean(h[j].unemployment_rate for j in phase_start:i-1)*100))
        phase_start = i
    end
    phase = new_phase
end
# Don't forget last phase
push!(phases, (phase=phase, start_month=phase_start, end_month=length(h),
               duration=length(h)-phase_start+1,
               avg_unemp=mean(h[j].unemployment_rate for j in phase_start:length(h))*100))

@printf("%-12s %-10s %-10s %-10s %-10s\n", "Phase", "Start", "Duration", "Avg Unemp", "")
println("-" ^ 55)
for p in phases
    @printf("%-12s M%-9d %-8d mo %6.1f%%\n",
        p.phase, p.start_month, p.duration, p.avg_unemp)
end

# Analyze hiring dynamics
println("\n=== DEMAND-SIDE ANALYSIS ===")
println("Year-by-year: GDP per capita, demand gap, firm profitability")
@printf("%-5s  %-8s %-8s %-8s %-8s %-8s %-8s\n",
    "Year", "GDP/cap", "Demand*", "CapUtil", "ProfMar", "FirmCsh", "HHWealth")
println("-" ^ 60)

for year in 1:20
    y_start = (year-1)*12 + 1
    y_end = year * 12
    
    avg_gdp = mean(h[i].gdp for i in y_start:y_end)
    gdp_per_cap = avg_gdp / 1000
    avg_cap = mean(h[i].avg_capacity_utilization for i in y_start:y_end) * 100
    avg_profit = mean(h[i].avg_profit_margin for i in y_start:y_end) * 100
    avg_firm_cash = mean(h[i].total_firm_cash for i in y_start:y_end)
    avg_hh_wealth = mean(h[i].total_household_wealth for i in y_start:y_end)
    avg_consumption = mean(h[i].total_consumption for i in y_start:y_end)
    demand_ratio = avg_consumption / max(avg_gdp, 1) * 100
    
    @printf("Y%-4d  %8.1f %7.0f%% %7.0f%% %7.1f%% %8.0f %8.0f\n",
        year, gdp_per_cap, demand_ratio, avg_cap, avg_profit, avg_firm_cash, avg_hh_wealth)
end

# Check multi-seed unemployment patterns
println("\n\n=== MULTI-SEED UNEMPLOYMENT COMPARISON ===")
@printf("%-6s  %-7s %-7s %-7s %-7s %-7s\n",
    "Seed", "Avg%", "Min%", "Max%", "Months<6%", "Months>9%")
println("-" ^ 50)

for seed in [42, 123, 456, 789, 2024]
    h2, _ = run_and_trace(seed=seed)
    avg = mean(m.unemployment_rate for m in h2) * 100
    mn = minimum(m.unemployment_rate for m in h2) * 100
    mx = maximum(m.unemployment_rate for m in h2) * 100
    low = count(m -> m.unemployment_rate < 0.06, h2)
    high = count(m -> m.unemployment_rate > 0.09, h2)
    @printf("%-6d  %6.1f%% %6.1f%% %6.1f%% %9d %9d\n",
        seed, avg, mn, mx, low, high)
end
