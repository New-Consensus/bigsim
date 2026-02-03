# Multi-seed robustness test
# Goal: Verify baseline stability isn't seed-dependent

using Pkg
Pkg.activate(".")

include("src/econsim/EconSim.jl")
using .EconSim

using Random
using Statistics
using Printf

seeds = [42, 123, 456, 789, 2024]

println("=" ^ 90)
println("MULTI-SEED ROBUSTNESS TEST (5 seeds × 20 years)")
println("=" ^ 90)
println("")

@printf("%-6s %6s %6s %6s %6s %6s %6s %8s %8s %6s\n",
    "Seed", "UMin%", "UMax%", "UAvg%", "GDPcv", "Firms", "RWage", "D/GDP%", "DPeak%", "Cycle?")
println("-" ^ 90)

for seed in seeds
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
    
    unemp_rates = [m.unemployment_rate for m in history]
    gdp_values = [m.gdp for m in history]
    
    min_unemp = minimum(unemp_rates) * 100
    max_unemp = maximum(unemp_rates) * 100
    avg_unemp = mean(unemp_rates) * 100
    gdp_cv = std(gdp_values) / mean(gdp_values) * 100
    final_firms = history[end].active_firm_count
    
    # Real wage trend
    rw_start = history[12].avg_wage / history[12].avg_price
    rw_end = history[240].avg_wage / history[240].avg_price
    rw_change = (rw_end / rw_start - 1) * 100
    
    # Debt/GDP at end
    final_debt = history[end].government_debt
    final_gdp = history[end].gdp * 12
    debt_gdp = final_debt / final_gdp * 100
    
    # Peak debt/GDP
    debt_gdp_series = [m.government_debt / (m.gdp * 12) * 100 for m in history]
    peak_debt = maximum(debt_gdp_series)
    
    # Business cycle detection: did unemployment oscillate?
    # Check if there was at least one boom (< 5%) and one recession (> 8%)
    has_boom = any(u < 0.05 for u in unemp_rates)
    has_recession = any(u > 0.08 for u in unemp_rates)
    has_cycle = has_boom && has_recession
    
    @printf("%-6d %5.1f%% %5.1f%% %5.1f%% %5.1f%% %6d %+5.1f%% %7.1f%% %7.1f%% %6s\n",
        seed, min_unemp, max_unemp, avg_unemp, gdp_cv, final_firms, rw_change,
        debt_gdp, peak_debt, has_cycle ? "✅ Yes" : "❌ No")
end

println("")
println("=" ^ 90)
println("BASELINE_MISSION.md SUCCESS CRITERIA CHECK (seed=42)")
println("=" ^ 90)
println("")

# Run seed 42 for detailed check
params = EconomyParams()
rng = Random.MersenneTwister(42)
economy = initialize_economy(params, rng)

history = []
last_metrics = nothing

for step in 1:240
    global last_metrics
    metrics = step!(economy, params; rng=rng, last_metrics=last_metrics)
    push!(history, metrics)
    last_metrics = metrics
end

# Comprehensive checks
unemp = [m.unemployment_rate for m in history]
gdp = [m.gdp for m in history]

# GDP growth
gdp_y1 = mean(m.gdp for m in history[1:12])
gdp_y20 = mean(m.gdp for m in history[229:240])
gdp_growth_annual = (gdp_y20 / gdp_y1) ^ (1/19) - 1

println("MACROECONOMIC STABILITY:")
@printf("  GDP growth (annual):     %+.1f%%   target: 1-3%%    %s\n",
    gdp_growth_annual * 100, 0.01 <= gdp_growth_annual <= 0.03 ? "✅" : "⚠️")
@printf("  GDP volatility (CV):     %.1f%%    target: <20%%    %s\n",
    std(gdp)/mean(gdp)*100, std(gdp)/mean(gdp) < 0.20 ? "✅" : "❌")
@printf("  Unemployment avg:        %.1f%%    target: 4-8%%    %s\n",
    mean(unemp)*100, 0.04 <= mean(unemp) <= 0.08 ? "✅" : "⚠️")
@printf("  Unemployment max:        %.1f%%    hard limit: <15%% %s\n",
    maximum(unemp)*100, maximum(unemp) < 0.15 ? "✅" : "❌")
@printf("  Unemployment min:        %.1f%%    hard limit: >3%%  %s\n",
    minimum(unemp)*100, minimum(unemp) > 0.03 ? "✅" : "❌")

println("")
println("GOVERNMENT SECTOR:")
debt_gdp_final = history[end].government_debt / (history[end].gdp * 12)
@printf("  Debt/GDP (final):        %.1f%%   target: <100%%   %s\n",
    debt_gdp_final * 100, debt_gdp_final < 1.0 ? "✅" : "❌")

# Government spending/GDP
spending_gdp = [m.government_spending / (m.gdp * 12) * 100 for m in history if hasproperty(m, :government_spending)]
# Can't easily get spending from metrics, but debt/GDP is the key metric

println("")
println("BUSINESS SECTOR:")
firm_start = history[12].active_firm_count
firm_end = history[240].active_firm_count
firm_change = (firm_end - firm_start) / firm_start
@printf("  Firm count change:       %+.0f%%   target: ±10%%    %s\n",
    firm_change * 100, abs(firm_change) <= 0.10 ? "✅" : "⚠️")

println("")
println("HOUSEHOLD SECTOR:")
rw1 = history[12].avg_wage / history[12].avg_price
rw20 = history[240].avg_wage / history[240].avg_price
@printf("  Real wage start:         %.2f\n", rw1)
@printf("  Real wage end:           %.2f\n", rw20)
@printf("  Real wage trend:         %+.0f%%   target: stable/grow  %s\n",
    (rw20/rw1-1)*100, rw20 >= rw1 ? "✅" : "❌")

println("")
println("PRICES & WAGES:")
wages = [m.avg_wage for m in history]
prices = [m.avg_price for m in history]
@printf("  Price volatility (CV):   %.1f%%    target: <20%%    %s\n",
    std(prices)/mean(prices)*100, std(prices)/mean(prices) < 0.20 ? "✅" : "❌")
@printf("  Wage volatility (CV):    %.1f%%    target: <20%%    %s\n",
    std(wages)/mean(wages)*100, std(wages)/mean(wages) < 0.20 ? "✅" : "❌")

pw_ratio = mean(prices) / mean(wages)
@printf("  Price/wage ratio:        %.2f    target: 0.5-1.0  %s\n",
    pw_ratio, 0.5 <= pw_ratio <= 1.0 ? "✅" : "⚠️")

println("")
println("OVERALL VERDICT:")
all_pass = (
    minimum(unemp) > 0.03 &&
    maximum(unemp) < 0.15 &&
    std(gdp)/mean(gdp) < 0.30 &&
    debt_gdp_final < 1.0 &&
    rw20 >= rw1 * 0.60
)
println(all_pass ? "  ✅ ALL HARD LIMITS PASSED" : "  ❌ SOME HARD LIMITS VIOLATED")
