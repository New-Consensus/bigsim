# Comprehensive check of ALL BASELINE_MISSION.md indicators
# For each indicator, check target range and hard limits
# Run across 5 seeds for robustness

using Pkg
Pkg.activate(".")

include("src/econsim/EconSim.jl")
using .EconSim

using Random
using Statistics
using Printf

function run_baseline(; seed=42)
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

function check_indicator(name, value, target_lo, target_hi, hard_lo, hard_hi)
    in_target = target_lo <= value <= target_hi
    in_hard = hard_lo <= value <= hard_hi
    
    status = if in_target
        "✅"
    elseif in_hard
        "⚠️"
    else
        "❌"
    end
    
    @printf("  %-30s %8.1f  [%6.1f-%6.1f]  [%6.1f-%6.1f]  %s\n",
        name, value, target_lo, target_hi, hard_lo, hard_hi, status)
    
    return (in_target=in_target, in_hard=in_hard)
end

function full_check(history, economy; label="")
    println("\n" * "=" ^ 85)
    println("  FULL INDICATOR CHECK: $label")
    println("=" ^ 85)
    @printf("  %-30s %8s  %14s  %14s  %s\n", "Indicator", "Value", "Target", "Hard Limit", "")
    println("  " * "-" ^ 80)
    
    violations_hard = 0
    violations_target = 0
    total = 0
    
    function check(name, val, tlo, thi, hlo, hhi)
        total += 1  # Need to reference outer variable
        r = check_indicator(name, val, tlo, thi, hlo, hhi)
        if !r.in_hard
            violations_hard += 1
        elseif !r.in_target
            violations_target += 1
        end
    end
    
    # ============ MACROECONOMIC STABILITY ============
    println("\n  === MACROECONOMIC STABILITY ===")
    
    # GDP growth (annual) — USE REAL GDP (total_production)
    y1_real = mean(m.total_production for m in history[1:12])
    y20_real = mean(m.total_production for m in history[229:240])
    real_gdp_growth = ((y20_real/y1_real)^(1/19) - 1) * 100
    check("Real GDP growth (%/yr)", real_gdp_growth, 1.0, 3.0, -5.0, 8.0)
    
    # Also show nominal for reference
    y1_nom = mean(m.gdp for m in history[1:12])
    y20_nom = mean(m.gdp for m in history[229:240])
    nom_growth = ((y20_nom/y1_nom)^(1/19) - 1) * 100
    @printf("  %-30s %8.1f  (nominal, for reference)\n", "  (Nominal GDP growth)", nom_growth)
    
    # GDP volatility (CV)
    gdp_cv = std(m.total_production for m in history) / mean(m.total_production for m in history) * 100
    check("GDP volatility CV (%)", gdp_cv, 0.0, 20.0, 0.0, 30.0)
    
    # Unemployment
    avg_unemp = mean(m.unemployment_rate for m in history) * 100
    check("Unemployment avg (%)", avg_unemp, 4.0, 8.0, 3.0, 15.0)
    
    min_unemp = minimum(m.unemployment_rate for m in history) * 100
    check("Unemployment min (%)", min_unemp, 4.0, 8.0, 3.0, 15.0)
    
    max_unemp = maximum(m.unemployment_rate for m in history) * 100
    check("Unemployment max (%)", max_unemp, 4.0, 8.0, 3.0, 15.0)
    
    # Inflation (annual, approximate from monthly)
    annual_inflations = Float64[]
    for year in 1:20
        y_start = (year-1)*12 + 1
        y_end = year * 12
        p_start = history[y_start].avg_price
        p_end = history[y_end].avg_price
        push!(annual_inflations, (p_end / p_start - 1) * 100)
    end
    avg_inflation = mean(annual_inflations)
    min_inflation = minimum(annual_inflations)
    max_inflation = maximum(annual_inflations)
    check("Inflation avg (%/yr)", avg_inflation, 1.0, 3.0, -2.0, 10.0)
    check("Inflation min (%/yr)", min_inflation, 1.0, 3.0, -2.0, 10.0)
    check("Inflation max (%/yr)", max_inflation, 1.0, 3.0, -2.0, 10.0)
    
    # ============ GOVERNMENT SECTOR ============
    println("\n  === GOVERNMENT SECTOR ===")
    
    # Spending/GDP
    avg_spend_gdp = mean(m.government_spending / max(m.gdp, 1) for m in history) * 100
    check("Spending/GDP (%)", avg_spend_gdp, 20.0, 30.0, 15.0, 40.0)
    
    # Revenue/GDP
    avg_rev_gdp = mean(m.government_revenue / max(m.gdp, 1) for m in history) * 100
    check("Revenue/GDP (%)", avg_rev_gdp, 18.0, 28.0, 15.0, 35.0)
    
    # Debt/GDP (annual)
    final_debt_gdp = history[240].government_debt / (history[240].gdp * 12) * 100
    check("Debt/GDP final (%)", final_debt_gdp, 0.0, 100.0, 0.0, 200.0)
    
    max_debt_gdp = maximum(m.government_debt / (m.gdp * 12) for m in history) * 100
    check("Debt/GDP max (%)", max_debt_gdp, 0.0, 100.0, 0.0, 200.0)
    
    # Deficit/GDP
    annual_deficits = Float64[]
    for year in 1:20
        y_start = (year-1)*12 + 1
        y_end = year * 12
        yearly_deficit = sum(history[i].government_spending - history[i].government_revenue for i in y_start:y_end)
        yearly_gdp = sum(history[i].gdp for i in y_start:y_end)
        push!(annual_deficits, yearly_deficit / max(yearly_gdp, 1) * 100)
    end
    avg_deficit = mean(annual_deficits)
    check("Deficit/GDP avg (%)", avg_deficit, -3.0, 3.0, -10.0, 10.0)
    
    # Gov employment/total — need to check from economy
    n_govt = count(h -> h.employer_id == -1 && h.employed, economy.households)
    n_total = length(economy.households)
    n_employed = count(h -> h.employed, economy.households)
    govt_emp_share = n_employed > 0 ? n_govt / n_employed * 100 : 0.0
    check("Gov employment (% of empl)", govt_emp_share, 0.0, 25.0, 0.0, 30.0)
    
    # ============ BANKING & CREDIT ============
    println("\n  === BANKING & CREDIT ===")
    
    # Loans/GDP
    avg_loans_gdp = mean(m.bank_loans / max(m.gdp * 12, 1) for m in history) * 100
    check("Loans/annual GDP (%)", avg_loans_gdp, 80.0, 120.0, 50.0, 200.0)
    
    # ============ BUSINESS SECTOR ============
    println("\n  === BUSINESS SECTOR ===")
    
    # Firm count
    initial_firms = history[1].active_firm_count
    final_firms = history[240].active_firm_count
    firm_change = (final_firms / initial_firms - 1) * 100
    check("Firm count change (%)", firm_change, -10.0, 10.0, -30.0, 30.0)
    
    # Capacity utilization
    avg_cap_util = mean(m.avg_capacity_utilization for m in history) * 100
    check("Capacity utilization avg (%)", avg_cap_util, 75.0, 85.0, 55.0, 95.0)
    
    # Inventory months
    avg_inv_months = mean(m.inventory_months for m in history)
    check("Inventory months avg", avg_inv_months, 1.0, 3.0, 1.0, 9.0)
    
    # Markup
    avg_markup = mean(m.avg_markup for m in history) * 100
    check("Avg markup (%)", avg_markup, 15.0, 25.0, 5.0, 50.0)
    
    # ============ HOUSEHOLD SECTOR ============
    println("\n  === HOUSEHOLD SECTOR ===")
    
    # Consumption/income
    avg_cons_rate = mean(m.consumption_rate for m in history) * 100
    check("Consumption/income (%)", avg_cons_rate, 80.0, 90.0, 70.0, 100.0)
    
    # Wealth/income
    avg_wealth_income = mean(m.total_household_wealth / max(sum(h.income for h in economy.households; init=1), 1) for m in history[229:240])
    # Actually need per-period income. Use last year's avg
    last_year_income = mean(m.avg_wage * (1 - m.unemployment_rate) * 1000 for m in history[229:240])
    last_year_wealth = mean(m.total_household_wealth for m in history[229:240])
    wealth_to_annual_income = last_year_wealth / max(last_year_income * 12, 1)
    check("Wealth/annual income (x)", wealth_to_annual_income, 4.0, 7.0, 2.0, 10.0)
    
    # Real wage trend
    initial_rw = history[12].avg_wage / history[12].avg_price
    final_rw = history[240].avg_wage / history[240].avg_price
    rw_retention = final_rw / initial_rw * 100
    check("Real wage (% of start)", rw_retention, 100.0, 200.0, 60.0, 300.0)
    
    # ============ PRICES & WAGES ============
    println("\n  === PRICES & WAGES ===")
    
    # Price/wage ratio
    avg_pw = mean(m.avg_price / m.avg_wage for m in history)
    check("Price/wage ratio avg", avg_pw, 0.5, 1.0, 0.3, 1.5)
    
    final_pw = mean(m.avg_price / m.avg_wage for m in history[229:240])
    check("Price/wage ratio Y20", final_pw, 0.5, 1.0, 0.3, 1.5)
    
    # Price volatility (CV)
    price_cv = std(m.avg_price for m in history) / mean(m.avg_price for m in history) * 100
    check("Price volatility CV (%)", price_cv, 0.0, 20.0, 0.0, 40.0)
    
    # Wage volatility (CV)
    wage_cv = std(m.avg_wage for m in history) / mean(m.avg_wage for m in history) * 100
    check("Wage volatility CV (%)", wage_cv, 0.0, 20.0, 0.0, 40.0)
    
    println("\n  SUMMARY:")
    @printf("  Hard limit violations: %d\n", violations_hard)
    @printf("  Target violations:     %d (within hard limits)\n", violations_target)
    @printf("  Total indicators:      %d\n", total)
    
    return (hard_violations=violations_hard, target_violations=violations_target)
end

# Run for all seeds
println("COMPREHENSIVE BASELINE CHECK — ALL INDICATORS vs BASELINE_MISSION.md")
println("Seeds: 42, 123, 456, 789, 2024")

total_hard = 0
total_target = 0

for seed in [42, 123, 456, 789, 2024]
    h, e = run_baseline(seed=seed)
    r = full_check(h, e; label="Seed $seed")
    global total_hard += r.hard_violations
    global total_target += r.target_violations
end

println("\n" * "=" ^ 85)
println("AGGREGATE RESULTS ACROSS 5 SEEDS")
println("=" ^ 85)
@printf("Total hard limit violations: %d\n", total_hard)
@printf("Total target violations:     %d\n", total_target)
