# Diagnose unemployment dynamics — demand-side focus

using Pkg
Pkg.activate(".")

include("src/econsim/EconSim.jl")
using .EconSim

using Random
using Statistics
using Printf

function run_trace(; seed=42)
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

h, econ = run_trace(seed=42)

println("=" ^ 90)
println("UNEMPLOYMENT DYNAMICS — DEMAND-SIDE FOCUS (Seed 42)")
println("=" ^ 90)

# Year-by-year: GDP, demand components, employment, wages
println("\n=== DEMAND DECOMPOSITION ===")
@printf("%-5s %-8s %-8s %-8s %-8s %-8s %-8s %-8s\n",
    "Year", "Unemp%", "Consump", "GovSpnd", "FirmCsh", "ProfMar%", "WageGr%", "HHWealth")
println("-" ^ 75)

for year in 1:20
    y_start = (year-1)*12 + 1
    y_end = year * 12
    
    avg_unemp = mean(h[i].unemployment_rate for i in y_start:y_end) * 100
    avg_cons = mean(h[i].total_consumption for i in y_start:y_end)
    avg_gsp = mean(h[i].government_spending for i in y_start:y_end)
    avg_fc = mean(h[i].total_firm_cash for i in y_start:y_end)
    avg_pm = mean(h[i].avg_profit_margin for i in y_start:y_end) * 100
    avg_hhw = mean(h[i].total_household_wealth for i in y_start:y_end)
    
    # Wage growth
    w_start = h[y_start].avg_wage
    w_end = h[y_end].avg_wage
    wage_gr = (w_end / w_start - 1) * 100
    
    @printf("Y%-4d %7.1f%% %8.0f %8.0f %8.0f %7.1f%% %7.1f%% %8.0f\n",
        year, avg_unemp, avg_cons, avg_gsp, avg_fc, avg_pm, wage_gr, avg_hhw)
end

# What causes the recession?
println("\n=== RECESSION TRIGGER ANALYSIS ===")
println("Looking at transitions from expansion to recession...")
println("(When unemployment rises sharply)")

for i in 13:length(h)
    unemp = h[i].unemployment_rate * 100
    prev_unemp = h[i-1].unemployment_rate * 100
    # Detect sharp rises (>0.5pp in one month)
    if unemp - prev_unemp > 0.5 && unemp > 8
        @printf("Month %3d: unemp %.1f%% → %.1f%% (+%.1f%%) | GDP=%.0f | ProfMar=%.1f%% | FirmCash=%.0f | GovSpend=%.0f\n",
            i, prev_unemp, unemp, unemp-prev_unemp,
            h[i].gdp, h[i].avg_profit_margin*100, h[i].total_firm_cash, h[i].government_spending)
    end
end

# What prevents recovery?
println("\n=== RECOVERY SPEED ANALYSIS ===")
println("When unemployment is high (>8%), what's preventing hiring?")

high_unemp_months = filter(i -> h[i].unemployment_rate > 0.08, 1:length(h))
if !isempty(high_unemp_months)
    avg_profit_when_high = mean(h[i].avg_profit_margin for i in high_unemp_months) * 100
    avg_firm_cash_when_high = mean(h[i].total_firm_cash for i in high_unemp_months) / 
                              mean(h[i].active_firm_count for i in high_unemp_months)
    avg_cap_util_when_high = mean(h[i].avg_capacity_utilization for i in high_unemp_months) * 100
    avg_gov_spend_when_high = mean(h[i].government_spending for i in high_unemp_months)
    
    println("  When unemployment > 8%:")
    @printf("    Avg profit margin:     %6.1f%%\n", avg_profit_when_high)
    @printf("    Avg firm cash/firm:    %6.0f\n", avg_firm_cash_when_high)
    @printf("    Avg capacity util:     %6.1f%%\n", avg_cap_util_when_high)
    @printf("    Avg govt spending:     %6.0f\n", avg_gov_spend_when_high)
end

low_unemp_months = filter(i -> h[i].unemployment_rate < 0.07, 1:length(h))
if !isempty(low_unemp_months)
    avg_profit_when_low = mean(h[i].avg_profit_margin for i in low_unemp_months) * 100
    avg_firm_cash_when_low = mean(h[i].total_firm_cash for i in low_unemp_months) /
                             mean(h[i].active_firm_count for i in low_unemp_months)
    avg_cap_util_when_low = mean(h[i].avg_capacity_utilization for i in low_unemp_months) * 100
    avg_gov_spend_when_low = mean(h[i].government_spending for i in low_unemp_months)
    
    println("  When unemployment < 7%:")
    @printf("    Avg profit margin:     %6.1f%%\n", avg_profit_when_low)
    @printf("    Avg firm cash/firm:    %6.0f\n", avg_firm_cash_when_low)
    @printf("    Avg capacity util:     %6.1f%%\n", avg_cap_util_when_low)
    @printf("    Avg govt spending:     %6.0f\n", avg_gov_spend_when_low)
end

# Check the labor market flow rates
println("\n=== LABOR MARKET FLOW RATES ===")
println("Checking natural separation rate vs hiring rate")

# Approximate from consecutive unemployment changes
hiring_months = 0
firing_months = 0
total_hiring = 0.0
total_firing = 0.0

for i in 2:length(h)
    delta = (h[i].unemployment_rate - h[i-1].unemployment_rate) * 1000  # In workers
    if delta < 0
        hiring_months += 1
        total_hiring += abs(delta)
    else
        firing_months += 1
        total_firing += delta
    end
end

@printf("  Months with net hiring:  %d (avg %.1f workers/month)\n",
    hiring_months, total_hiring / max(hiring_months, 1))
@printf("  Months with net firing:  %d (avg %.1f workers/month)\n",
    firing_months, total_firing / max(firing_months, 1))

# Multi-seed check
println("\n\n=== MULTI-SEED TIME IN BANDS ===")
println("Percentage of time at each unemployment level:")
@printf("%-6s  <5%%   5-6%%  6-7%%  7-8%%  8-9%%  9-10%% >10%%\n", "Seed")
println("-" ^ 60)

for seed in [42, 123, 456, 789, 2024]
    h2, _ = run_trace(seed=seed)
    n = length(h2)
    
    b1 = count(m -> m.unemployment_rate < 0.05, h2) / n * 100
    b2 = count(m -> 0.05 <= m.unemployment_rate < 0.06, h2) / n * 100
    b3 = count(m -> 0.06 <= m.unemployment_rate < 0.07, h2) / n * 100
    b4 = count(m -> 0.07 <= m.unemployment_rate < 0.08, h2) / n * 100
    b5 = count(m -> 0.08 <= m.unemployment_rate < 0.09, h2) / n * 100
    b6 = count(m -> 0.09 <= m.unemployment_rate < 0.10, h2) / n * 100
    b7 = count(m -> m.unemployment_rate >= 0.10, h2) / n * 100
    
    @printf("%-6d %5.1f %5.1f %5.1f %5.1f %5.1f %5.1f %5.1f\n",
        seed, b1, b2, b3, b4, b5, b6, b7)
end
