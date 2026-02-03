# Diagnose why Revenue/GDP is only 17% (target 18%) and
# why Deficit/GDP is ~5% (target ±3%), and why inflation is ~0.4% (target 1-3%)

using Pkg
Pkg.activate(".")

include("src/econsim/EconSim.jl")
using .EconSim

using Random
using Statistics
using Printf

function run_and_diagnose(; seed=42)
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
    
    return history, economy, params
end

println("=" ^ 80)
println("FISCAL & INFLATION DIAGNOSTIC")
println("=" ^ 80)

h, econ, params = run_and_diagnose(seed=42)

# === FISCAL ANALYSIS ===
println("\n=== FISCAL FLOW ANALYSIS ===")
println("\nYear-by-year breakdown:")
@printf("%-5s  %-8s %-8s %-8s %-8s %-8s %-8s %-8s %-8s\n",
    "Year", "GDP/mo", "Revenue", "Spending", "Deficit", "Debt", "D/GDP%", "Rev/GDP%", "Sp/GDP%")
println("-" ^ 80)

for year in 1:20
    y_start = (year-1)*12 + 1
    y_end = year * 12
    
    yearly_gdp = sum(h[i].gdp for i in y_start:y_end)
    avg_gdp = yearly_gdp / 12
    yearly_rev = sum(h[i].government_revenue for i in y_start:y_end)
    yearly_spend = sum(h[i].government_spending for i in y_start:y_end)
    yearly_deficit = yearly_spend - yearly_rev
    debt = h[y_end].government_debt
    debt_ratio = debt / max(yearly_gdp, 1) * 100
    rev_ratio = yearly_rev / max(yearly_gdp, 1) * 100
    spend_ratio = yearly_spend / max(yearly_gdp, 1) * 100
    
    @printf("Y%-4d  %8.0f %8.0f %8.0f %8.0f %8.0f %7.1f%% %7.1f%% %7.1f%%\n",
        year, avg_gdp, yearly_rev, yearly_spend, yearly_deficit, debt,
        debt_ratio, rev_ratio, spend_ratio)
end

# Decompose revenue
println("\n=== REVENUE DECOMPOSITION ===")
println("\nYear-by-year tax breakdown:")
@printf("%-5s  %-10s %-10s %-10s %-10s %-10s %-10s\n",
    "Year", "TotalWages", "IncomeTx%", "IncomeTax", "TotProfit", "CorpTx%", "CorpTax")
println("-" ^ 80)

for year in [1, 5, 10, 15, 20]
    y_start = (year-1)*12 + 1
    y_end = year * 12
    
    # From metrics - we need to look at what we can extract
    yearly_gdp = sum(h[i].gdp for i in y_start:y_end)
    yearly_rev = sum(h[i].government_revenue for i in y_start:y_end)
    
    # Estimate wage share
    avg_wages = mean(h[i].avg_wage for i in y_start:y_end)
    avg_employed = mean((1 - h[i].unemployment_rate) * 1000 for i in y_start:y_end)
    total_wages_year = avg_wages * avg_employed * 12
    
    income_tax_rate = 0.18  # from params
    corp_tax_rate = 0.12
    
    estimated_income_tax = total_wages_year * income_tax_rate
    estimated_corp_tax = yearly_rev - estimated_income_tax
    
    @printf("Y%-4d  %10.0f %9.0f%% %10.0f %10s %9.0f%% %10.0f\n",
        year, total_wages_year, income_tax_rate*100, estimated_income_tax,
        "-", corp_tax_rate*100, max(0, estimated_corp_tax))
end

# === INFLATION ANALYSIS ===
println("\n\n=== INFLATION ANALYSIS ===")
println("\nPrice, wage, and cost dynamics over time:")
@printf("%-5s  %-8s %-8s %-8s %-8s %-8s %-8s %-8s\n",
    "Year", "AvgPrice", "AvgWage", "P/W", "Markup%", "Inflat%", "WageGr%", "Productv")
println("-" ^ 80)

for year in 1:20
    y_start = (year-1)*12 + 1
    y_end = year * 12
    
    avg_price = mean(h[i].avg_price for i in y_start:y_end)
    avg_wage = mean(h[i].avg_wage for i in y_start:y_end)
    pw = avg_price / avg_wage
    markup = mean(h[i].avg_markup for i in y_start:y_end) * 100
    
    # Year-over-year price change
    p_start = h[y_start].avg_price
    p_end = h[y_end].avg_price
    inflation = (p_end / p_start - 1) * 100
    
    # Year-over-year wage change
    w_start = h[y_start].avg_wage
    w_end = h[y_end].avg_wage
    wage_growth = (w_end / w_start - 1) * 100
    
    # Average productivity
    avg_prod = mean(h[i].avg_productivity for i in y_start:y_end)
    
    @printf("Y%-4d  %8.3f %8.3f %8.3f %7.1f%% %7.1f%% %7.1f%% %8.3f\n",
        year, avg_price, avg_wage, pw, markup, inflation, wage_growth, avg_prod)
end

# === WHY IS INFLATION LOW? ===
println("\n\n=== INFLATION MECHANISM ANALYSIS ===")
println("In our model, price = marginal_cost * (1 + markup)")
println("marginal_cost = wage / productivity")
println("So inflation = wage_growth - productivity_growth + markup_change")
println("")

y1_wage = mean(h[i].avg_wage for i in 1:12)
y20_wage = mean(h[i].avg_wage for i in 229:240)
wage_growth_total = (y20_wage / y1_wage - 1) * 100
wage_growth_annual = ((y20_wage / y1_wage)^(1/19) - 1) * 100

y1_prod = mean(h[i].avg_productivity for i in 1:12)
y20_prod = mean(h[i].avg_productivity for i in 229:240)
prod_growth_total = (y20_prod / y1_prod - 1) * 100
prod_growth_annual = ((y20_prod / y1_prod)^(1/19) - 1) * 100

y1_price = mean(h[i].avg_price for i in 1:12)
y20_price = mean(h[i].avg_price for i in 229:240)
price_growth_total = (y20_price / y1_price - 1) * 100
price_growth_annual = ((y20_price / y1_price)^(1/19) - 1) * 100

y1_markup = mean(h[i].avg_markup for i in 1:12)
y20_markup = mean(h[i].avg_markup for i in 229:240)

println("Over 20 years:")
@printf("  Wage growth:         %+.1f%% total (%+.2f%%/yr)\n", wage_growth_total, wage_growth_annual)
@printf("  Productivity growth: %+.1f%% total (%+.2f%%/yr)\n", prod_growth_total, prod_growth_annual)
@printf("  Price growth:        %+.1f%% total (%+.2f%%/yr)\n", price_growth_total, price_growth_annual)
@printf("  Markup Y1: %.3f → Y20: %.3f (Δ%+.1f%%)\n", y1_markup, y20_markup, (y20_markup/y1_markup-1)*100)
println("")
println("Expected inflation ≈ wage_growth - productivity_growth")
@printf("  %.2f - %.2f = %.2f%%/yr\n", wage_growth_annual, prod_growth_annual, wage_growth_annual - prod_growth_annual)
@printf("  Actual inflation: %.2f%%/yr\n", price_growth_annual)

# === SPENDING DECOMPOSITION ===
println("\n\n=== SPENDING DECOMPOSITION ===")
println("Government spending = goods_purchases + govt_wage_bill")

# We need to check what govt spending looks like relative to its components
println("\nChecking government parameters:")
println("  income_tax_rate = $(econ.government.income_tax_rate)")
println("  corporate_tax_rate = $(econ.government.corporate_tax_rate)")
println("  base_spending = $(econ.government.base_spending)")
println("  spending_response = $(econ.government.spending_response)")
println("  target_unemployment = $(econ.government.target_unemployment)")

# Check unemployment fund
println("\n=== UNEMPLOYMENT FUND ===")
println("  contribution_rate = $(econ.unemployment_fund.contribution_rate)")
println("  benefit_rate = $(econ.unemployment_fund.benefit_rate)")
println("  balance = $(round(econ.unemployment_fund.balance, digits=0))")

# Final state
println("\n=== FINAL STATE (Month 240) ===")
m = h[240]
@printf("  GDP (monthly):     %8.0f\n", m.gdp)
@printf("  GDP (annual):      %8.0f\n", m.gdp * 12)
@printf("  Govt debt:         %8.0f\n", m.government_debt)
@printf("  Debt/annual GDP:   %7.1f%%\n", m.government_debt / (m.gdp * 12) * 100)
@printf("  Unemployment:      %7.1f%%\n", m.unemployment_rate * 100)
@printf("  Avg price:         %8.4f\n", m.avg_price)
@printf("  Avg wage:          %8.4f\n", m.avg_wage)
@printf("  Avg productivity:  %8.4f\n", m.avg_productivity)
@printf("  Active firms:      %8d\n", m.active_firm_count)
