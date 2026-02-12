#!/usr/bin/env julia
# Session 10 Comprehensive Diagnostic
# Focus: Money conservation, circular flow, deposit sync, investment loan accounting,
# capacity utilization analysis, wage/price/productivity decomposition

using Random

# Include the simulation
include("src/econsim/EconSim.jl")
using .EconSim

println("=" ^ 80)
println("SESSION 10 COMPREHENSIVE DIAGNOSTIC")
println("=" ^ 80)

# Run 20-year simulation with detailed state tracking
seed = 42
n_steps = 240  # 20 years

params = EconomyParams()
wage_params = WageParams()
inventory_params = InventoryParams()
market_params = MarketParams()
credit_params = CreditParams()
investment_params = InvestmentParams()
firm_dynamics_params = FirmDynamicsParams()
productivity_params = ProductivityParams()
pricing_params = PricingParams()
job_search_params = JobSearchParams()

rng = Random.MersenneTwister(seed)
economy = initialize_economy(params, rng)

# Track detailed state over time
# Using Dict instead of struct for flexibility

function calculate_gini(values::Vector{Float64})
    n = length(values)
    n == 0 && return 0.0
    sorted = sort(values)
    total = sum(sorted)
    total == 0 && return 0.0
    cum_sum = 0.0
    gini_sum = 0.0
    for i in 1:n
        cum_sum += sorted[i]
        gini_sum += (2 * i - n - 1) * sorted[i]
    end
    return gini_sum / (n * total)
end

function capture_state(economy, metrics, step)
    firms = economy.firms
    households = economy.households
    cbank = economy.commercial_bank
    
    active_firms = filter(f -> f.is_active, firms)
    
    # Wealth distribution
    wealth_values = [h.wealth for h in households]
    sorted_wealth = sort(wealth_values)
    n = length(sorted_wealth)
    median_w = n > 0 ? sorted_wealth[div(n, 2)] : 0.0
    top10_idx = max(1, n - div(n, 10) + 1)
    top10_share = sum(sorted_wealth[top10_idx:end]) / max(sum(sorted_wealth), 1.0)
    gini = calculate_gini(wealth_values)
    
    # Investment loans
    total_inv_loans = sum(f.investment_loan for f in active_firms; init=0.0)
    total_wc_loans = sum(f.loan_balance for f in active_firms; init=0.0)
    
    # Capital stock
    total_capital = sum(f.capital_stock for f in active_firms; init=0.0)
    
    # Government workers
    n_govt = count(h -> h.employer_id == -1 && h.employed, households)
    
    # Zero wealth
    n_zero = count(h -> h.wealth <= 0.01, households)
    
    # Inventory value
    inv_value = sum(f.inventory * f.price for f in active_firms; init=0.0)
    
    return Dict{Symbol, Any}(
        :step => step,
        :total_hh_wealth => sum(h.wealth for h in households; init=0.0),
        :total_hh_deposits => sum(h.deposits for h in households; init=0.0),
        :total_firm_cash => sum(f.cash for f in active_firms; init=0.0),
        :total_firm_inventory_value => inv_value,
        :bank_reserves => cbank.reserves,
        :bank_deposits => cbank.deposits,
        :bank_capital => cbank.capital,
        :bank_loans => cbank.loans_outstanding,
        :ui_fund => economy.unemployment_fund.balance,
        :govt_debt => economy.government.debt,
        :total_wages_paid => metrics.avg_wage * count(h -> h.employed, households),
        :total_income_tax => economy.government.tax_revenue,
        :total_investment => sum(f.investment for f in active_firms; init=0.0),
        :total_rent => economy.housing.landlord_income,
        :total_consumption => metrics.total_consumption,
        :govt_spending => metrics.government_spending,
        :unemployment => metrics.unemployment_rate,
        :inflation => metrics.inflation,
        :gdp => metrics.gdp,
        :avg_wage => metrics.avg_wage,
        :avg_price => metrics.avg_price,
        :avg_productivity => metrics.avg_productivity,
        :capacity_util => metrics.avg_capacity_utilization,
        :inventory_months => metrics.inventory_months,
        :avg_markup => metrics.avg_markup,
        :active_firms => metrics.active_firm_count,
        :total_capital_stock => total_capital,
        :total_investment_loans => total_inv_loans,
        :total_wc_loans => total_wc_loans,
        :n_zero_wealth_hh => n_zero,
        :n_govt_workers => n_govt,
        :median_hh_wealth => median_w,
        :top10_wealth_share => top10_share,
        :gini => gini,
    )
end

# Run simulation and capture states
states = Dict{Symbol,Any}[]
history = Vector{EconSim.StepMetrics}(undef, n_steps)
last_metrics_var = nothing

for step in 1:n_steps
    global last_metrics_var
    metrics = EconSim.step!(
        economy, params;
        wage_params=wage_params, inventory_params=inventory_params,
        market_params=market_params, credit_params=credit_params,
        investment_params=investment_params, firm_dynamics_params=firm_dynamics_params,
        productivity_params=productivity_params, pricing_params=pricing_params,
        job_search_params=job_search_params, rng=rng, last_metrics=last_metrics_var
    )
    history[step] = metrics
    push!(states, capture_state(economy, metrics, step))
    last_metrics_var = metrics
end

println("\n✅ Simulation complete: $n_steps months ($(n_steps÷12) years)")

#==============================================================================#
# SECTION 1: MONEY CONSERVATION AUDIT
#==============================================================================#
println("\n" * "=" ^ 80)
println("SECTION 1: MONEY CONSERVATION AUDIT")
println("=" ^ 80)

# Total money in the system = HH wealth + Firm cash + UI fund + Bank capital + Bank reserves
# (minus bank deposits which are HH claims, not separate money)
# The key: money_created - money_destroyed should explain changes

for year in [1, 5, 10, 15, 20]
    month = year * 12
    month > n_steps && continue
    s = states[month]
    s_prev = year > 1 ? states[(year-1)*12] : states[1]
    
    total_money = s[:total_hh_wealth] + s[:total_firm_cash] + s[:ui_fund]
    total_money_prev = s_prev[:total_hh_wealth] + s_prev[:total_firm_cash] + s_prev[:ui_fund]
    
    println("\nYear $year (month $month):")
    println("  HH wealth:     $(round(s[:total_hh_wealth], digits=0))")
    println("  Firm cash:     $(round(s[:total_firm_cash], digits=0))")
    println("  UI fund:       $(round(s[:ui_fund], digits=1))")
    println("  Bank capital:  $(round(s[:bank_capital], digits=0))")
    println("  Bank reserves: $(round(s[:bank_reserves], digits=0))")
    println("  Bank deposits: $(round(s[:bank_deposits], digits=0))")
    println("  Bank loans:    $(round(s[:bank_loans], digits=0))")
    println("  Govt debt:     $(round(s[:govt_debt], digits=0))")
    println("  --- Total private sector: $(round(total_money, digits=0)) (Δ$(round(total_money - total_money_prev, digits=0))/yr)")
end

#==============================================================================#
# SECTION 2: DEPOSIT SYNCHRONIZATION CHECK
#==============================================================================#
println("\n" * "=" ^ 80)
println("SECTION 2: DEPOSIT SYNCHRONIZATION CHECK")
println("=" ^ 80)
println("Checking if commercial bank deposits match household deposits...")

for year in [1, 5, 10, 15, 20]
    month = year * 12
    month > n_steps && continue
    s = states[month]
    
    desync = s[:bank_deposits] - s[:total_hh_deposits]
    pct = s[:total_hh_deposits] > 0 ? desync / s[:total_hh_deposits] * 100 : 0.0
    
    println("Year $year: HH deposits=$(round(s[:total_hh_deposits], digits=0)), " *
            "Bank deposits=$(round(s[:bank_deposits], digits=0)), " *
            "Δ=$(round(desync, digits=0)) ($(round(pct, digits=1))%)")
end

# Check if deposit interest is the cause
println("\nDeposit interest creates deposits on bank side but also adds to HH deposits...")
println("If desync grows linearly, it's likely the deposit tracking is correct")
println("but bank.deposits was initialized differently from sum(h.deposits).")

#==============================================================================#
# SECTION 3: INVESTMENT LOAN ACCOUNTING
#==============================================================================#
println("\n" * "=" ^ 80)
println("SECTION 3: INVESTMENT LOAN ACCOUNTING")
println("=" ^ 80)

for year in [1, 5, 10, 15, 20]
    month = year * 12
    month > n_steps && continue
    s = states[month]
    
    total_firm_debt = s[:total_investment_loans] + s[:total_wc_loans]
    
    println("Year $year:")
    println("  WC loans (firm side): $(round(s[:total_wc_loans], digits=0))")
    println("  Inv loans (firm side): $(round(s[:total_investment_loans], digits=0))")
    println("  Total firm debt:       $(round(total_firm_debt, digits=0))")
    println("  Bank loans outstanding: $(round(s[:bank_loans], digits=0))")
    println("  Δ (should be ~0):      $(round(total_firm_debt - s[:bank_loans], digits=0))")
end

#==============================================================================#
# SECTION 4: CAPACITY UTILIZATION DEEP DIVE
#==============================================================================#
println("\n" * "=" ^ 80)
println("SECTION 4: CAPACITY UTILIZATION DEEP DIVE")
println("=" ^ 80)

# Check what's driving capacity utilization below target (72-74% vs 75-85%)
println("Tracking capacity utilization components over time...")

active_firms = filter(f -> f.is_active, economy.firms)
println("\nEnd-of-simulation firm-level analysis ($(length(active_firms)) active firms):")

# Decompose capacity
global total_labor_capacity = 0.0
global total_capital_capacity = 0.0
global total_production_target = 0.0
global total_actual_output = 0.0

for f in active_firms
    global total_labor_capacity, total_capital_capacity, total_actual_output
    labor_cap = length(f.employees) * f.productivity
    capital_cap = f.capital_stock * investment_params.capital_productivity
    potential = min(labor_cap, capital_cap)
    
    total_labor_capacity += labor_cap
    total_capital_capacity += capital_cap
    total_actual_output += potential * f.capacity_utilization  # approximate
end

n_labor_constrained = count(f -> begin
    lc = length(f.employees) * f.productivity
    cc = f.capital_stock * investment_params.capital_productivity
    lc < cc * 0.95
end, active_firms)

n_capital_constrained = count(f -> begin
    lc = length(f.employees) * f.productivity
    cc = f.capital_stock * investment_params.capital_productivity
    cc < lc * 0.95
end, active_firms)

n_balanced = length(active_firms) - n_labor_constrained - n_capital_constrained

println("  Labor-constrained firms:   $n_labor_constrained")
println("  Capital-constrained firms:  $n_capital_constrained")
println("  Balanced firms:            $n_balanced")
println("  Total labor capacity:      $(round(total_labor_capacity, digits=0))")
println("  Total capital capacity:    $(round(total_capital_capacity, digits=0))")

# Capacity utilization over time
println("\nCapacity utilization trend (yearly):")
for year in 1:20
    month = year * 12
    month > n_steps && continue
    println("  Year $year: $(round(states[month][:capacity_util] * 100, digits=1))%")
end

#==============================================================================#
# SECTION 5: WAGE / PRICE / PRODUCTIVITY GROWTH DECOMPOSITION  
#==============================================================================#
println("\n" * "=" ^ 80)
println("SECTION 5: WAGE / PRICE / PRODUCTIVITY GROWTH DECOMPOSITION")
println("=" ^ 80)

# Calculate annual growth rates
println("\nAnnual growth rates:")
println("Year | Wage gr. | Price gr. | Prod. gr. | Real wage | ULC gr. | Markup")
for year in 2:20
    m = year * 12
    m_prev = (year - 1) * 12
    (m > n_steps || m_prev > n_steps) && continue
    
    s = states[m]
    sp = states[m_prev]
    
    wage_gr = sp[:avg_wage] > 0 ? (s[:avg_wage] / sp[:avg_wage] - 1) * 100 : 0.0
    price_gr = sp[:avg_price] > 0 ? (s[:avg_price] / sp[:avg_price] - 1) * 100 : 0.0
    prod_gr = sp[:avg_productivity] > 0 ? (s[:avg_productivity] / sp[:avg_productivity] - 1) * 100 : 0.0
    real_wage_gr = wage_gr - price_gr
    ulc_gr = wage_gr - prod_gr  # Unit labor cost growth
    
    println("  $(lpad(year, 2)) |  $(lpad(round(wage_gr, digits=1), 5))% | $(lpad(round(price_gr, digits=1), 6))% | $(lpad(round(prod_gr, digits=1), 6))% | $(lpad(round(real_wage_gr, digits=1), 6))% | $(lpad(round(ulc_gr, digits=1), 5))% | $(round(s[:avg_markup] * 100, digits=1))%")
end

#==============================================================================#
# SECTION 6: CAPITAL STOCK AND INVESTMENT DYNAMICS
#==============================================================================#
println("\n" * "=" ^ 80)
println("SECTION 6: CAPITAL STOCK AND INVESTMENT DYNAMICS")
println("=" ^ 80)

println("\nCapital stock and investment over time:")
println("Year | Capital  | Inv/GDP | Cap growth | Firms")
for year in 1:20
    m = year * 12
    m > n_steps && continue
    s = states[m]
    
    inv_gdp = s[:gdp] > 0 ? s[:total_investment] / s[:gdp] * 100 : 0.0
    cap_growth = year > 1 ? (s[:total_capital_stock] / states[(year-1)*12][:total_capital_stock] - 1) * 100 : 0.0
    
    println("  $(lpad(year, 2)) | $(lpad(round(s[:total_capital_stock], digits=0), 7)) | $(lpad(round(inv_gdp, digits=1), 5))% | $(lpad(round(cap_growth, digits=1), 7))% | $(s[:active_firms])")
end

#==============================================================================#
# SECTION 7: GOVERNMENT WORKER LIFECYCLE
#==============================================================================#
println("\n" * "=" ^ 80)
println("SECTION 7: GOVERNMENT WORKER LIFECYCLE")
println("=" ^ 80)

println("Government workers over time:")
for year in 1:20
    m = year * 12
    m > n_steps && continue
    s = states[m]
    println("  Year $year: $(s[:n_govt_workers]) govt workers, unemployment=$(round(s[:unemployment] * 100, digits=1))%")
end

#==============================================================================#
# SECTION 8: WEALTH DISTRIBUTION DYNAMICS
#==============================================================================#
println("\n" * "=" ^ 80)
println("SECTION 8: WEALTH DISTRIBUTION DYNAMICS")
println("=" ^ 80)

println("Wealth distribution over time:")
println("Year | Median | Top10% | Gini | Zero-wealth | Total HH wealth")
for year in [1, 5, 10, 15, 20]
    m = year * 12
    m > n_steps && continue
    s = states[m]
    println("  $(lpad(year, 2)) | $(lpad(round(s[:median_hh_wealth], digits=1), 6)) | $(lpad(round(s[:top10_wealth_share] * 100, digits=1), 5))% | $(round(s[:gini], digits=3)) | $(lpad(s[:n_zero_wealth_hh], 4)) | $(round(s[:total_hh_wealth], digits=0))")
end

#==============================================================================#
# SECTION 9: COMPREHENSIVE INDICATOR CHECK (ALL BASELINE_MISSION TARGETS)
#==============================================================================#
println("\n" * "=" ^ 80)
println("SECTION 9: COMPREHENSIVE INDICATOR CHECK")
println("=" ^ 80)

# GDP growth (annual, real — using total_production as real proxy)
real_gdp_start = sum(history[i].total_production for i in 1:12) / 12
real_gdp_end = sum(history[i].total_production for i in (n_steps-11):n_steps) / 12
annual_real_growth = (real_gdp_end / real_gdp_start)^(1/20) - 1

# Unemployment stats
unemp_rates = [h.unemployment_rate for h in history]
avg_unemp = sum(unemp_rates) / length(unemp_rates)
max_unemp = maximum(unemp_rates)
min_unemp = minimum(unemp_rates)

# Inflation stats (annualized from monthly)
monthly_inflations = [h.inflation for h in history]
annual_inflations = Float64[]
for year in 1:20
    start_m = (year-1) * 12 + 1
    end_m = year * 12
    end_m > n_steps && continue
    annual_inf = prod(1 + monthly_inflations[i] for i in start_m:end_m) - 1
    push!(annual_inflations, annual_inf)
end
avg_annual_inflation = isempty(annual_inflations) ? 0.0 : sum(annual_inflations) / length(annual_inflations)
max_annual_inflation = isempty(annual_inflations) ? 0.0 : maximum(annual_inflations)
min_annual_inflation = isempty(annual_inflations) ? 0.0 : minimum(annual_inflations)

# Government stats
final_s = states[end]
annual_gdp = final_s[:gdp] * 12
debt_gdp = annual_gdp > 0 ? final_s[:govt_debt] / annual_gdp : 0.0
spending_gdp = annual_gdp > 0 ? final_s[:govt_spending] / final_s[:gdp] : 0.0
revenue_gdp = annual_gdp > 0 ? final_s[:total_income_tax] / final_s[:gdp] : 0.0  # approximate
deficit_gdp = spending_gdp - revenue_gdp

# Capacity utilization & inventory
avg_cap_util = sum(s[:capacity_util] for s in states) / length(states)
avg_inv_months = sum(s[:inventory_months] for s in states) / length(states)
avg_markup = sum(s[:avg_markup] for s in states) / length(states)

# Wealth/income
final_annual_income = final_s[:avg_wage] * count(h -> h.employed, economy.households) * 12
wealth_income = final_annual_income > 0 ? final_s[:total_hh_wealth] / final_annual_income : 0.0

# Loans/GDP
loans_gdp = annual_gdp > 0 ? final_s[:bank_loans] / annual_gdp : 0.0

# Price/wage ratio
pw_ratio = final_s[:avg_wage] > 0 ? final_s[:avg_price] / final_s[:avg_wage] : 0.0

# Business cycle check
has_cycle = max_unemp - min_unemp > 0.03  # >3pp variation indicates cycle

println("\n=== MACROECONOMIC STABILITY ===")
println("GDP growth (real annual):  $(round(annual_real_growth * 100, digits=2))%  | Target: 1-3% | Hard: -5% to +8%  | $(1 <= annual_real_growth*100 <= 3 ? "✅" : "⚠️")")
println("Unemployment avg:          $(round(avg_unemp * 100, digits=1))%  | Target: 4-8% | Hard: 3-15%  | $(4 <= avg_unemp*100 <= 8 ? "✅" : "⚠️")")
println("Unemployment max:          $(round(max_unemp * 100, digits=1))%  | Hard: < 15%  | $(max_unemp < 0.15 ? "✅" : "❌")")
println("Unemployment min:          $(round(min_unemp * 100, digits=1))%  | Hard: > 3%   | $(min_unemp > 0.03 ? "✅" : "❌")")
println("Inflation avg (annual):    $(round(avg_annual_inflation * 100, digits=1))%  | Target: 1-3% | Hard: -2% to +10%  | $(1 <= avg_annual_inflation*100 <= 3 ? "✅" : "⚠️")")
println("Inflation max (annual):    $(round(max_annual_inflation * 100, digits=1))%  | Hard: < 10%  | $(max_annual_inflation < 0.10 ? "✅" : "❌")")
println("Inflation min (annual):    $(round(min_annual_inflation * 100, digits=1))%  | Hard: > -2%  | $(min_annual_inflation > -0.02 ? "✅" : "⚠️")")
println("Business cycle:            $(has_cycle ? "YES" : "NO")  | Required: YES")

println("\n=== GOVERNMENT SECTOR ===")
println("Debt/GDP:                  $(round(debt_gdp * 100, digits=1))%  | Target: < 100% | Hard: < 200%  | $(debt_gdp < 1.0 ? "✅" : "⚠️")")

println("\n=== BUSINESS SECTOR ===")
println("Capacity utilization avg:  $(round(avg_cap_util * 100, digits=1))%  | Target: 75-85% | Hard: 55-95%  | $(75 <= avg_cap_util*100 <= 85 ? "✅" : "⚠️")")
println("Inventory months avg:      $(round(avg_inv_months, digits=1))  | Target: 1-3 | Hard: 1-9  | $(1 <= avg_inv_months <= 3 ? "✅" : "⚠️")")
println("Average markup:            $(round(avg_markup * 100, digits=1))%  | Target: 15-25% | Hard: 5-50%  | $(15 <= avg_markup*100 <= 25 ? "✅" : "⚠️")")
println("Active firms (end):        $(final_s[:active_firms])  | Started: 100")

println("\n=== STRUCTURAL ===")
println("Loans/GDP:                 $(round(loans_gdp * 100, digits=1))%  | Target: 80-120% | Hard: 50-200%  | $(loans_gdp*100 >= 50 ? "✅" : "❌ structural")")
println("Wealth/income:             $(round(wealth_income, digits=2))x  | Target: 4-7x | Hard: 2-10x  | $(wealth_income >= 2 ? "✅" : "❌ structural")")
println("Capital stock change:      $(round((final_s[:total_capital_stock] / states[12][:total_capital_stock] - 1) * 100, digits=1))%  | Growing? $(final_s[:total_capital_stock] > states[12][:total_capital_stock] ? "✅" : "❌")")
println("Price/wage ratio (end):    $(round(pw_ratio, digits=3))")

#==============================================================================#
# SECTION 10: BUG HUNT — SUSPICIOUS PATTERNS
#==============================================================================#
println("\n" * "=" ^ 80)
println("SECTION 10: BUG HUNT — SUSPICIOUS PATTERNS")
println("=" ^ 80)

# Check 1: Is there hidden money creation/destruction?
# Total private wealth should only change through:
# + Government deficit spending (money creation)
# + Bank lending (money creation)
# + Central bank operations
# - Tax collection that exceeds spending (money destruction)
# - Loan repayments (money destruction)

println("\n--- Money supply growth vs nominal GDP growth ---")
m1_wealth = states[12][:total_hh_wealth] + states[12][:total_firm_cash] + states[12][:ui_fund]
m_end_wealth = states[end][:total_hh_wealth] + states[end][:total_firm_cash] + states[end][:ui_fund]
money_growth_annual = (m_end_wealth / m1_wealth)^(1/19) - 1

nom_gdp_start = sum(history[i].gdp for i in 1:12) / 12
nom_gdp_end = sum(history[i].gdp for i in (n_steps-11):n_steps) / 12
nom_gdp_growth_annual = (nom_gdp_end / nom_gdp_start)^(1/19) - 1

println("Money supply growth: $(round(money_growth_annual * 100, digits=2))%/yr")
println("Nominal GDP growth:  $(round(nom_gdp_growth_annual * 100, digits=2))%/yr")
println("Velocity change:     $(round((nom_gdp_growth_annual - money_growth_annual) * 100, digits=2))%/yr")

# Check 2: Firm cash trends — are firms accumulating or depleting?
println("\n--- Firm cash health ---")
for year in [1, 5, 10, 15, 20]
    m = year * 12
    m > n_steps && continue
    s = states[m]
    active = filter(f -> f.is_active, economy.firms)
    # Approximate per-firm cash at end
    avg_cash = s[:total_firm_cash] / max(s[:active_firms], 1)
    println("  Year $year: avg firm cash=$(round(avg_cash, digits=1)), total=$(round(s[:total_firm_cash], digits=0))")
end

# Check 3: Are there any NaN or Inf values in the history?
println("\n--- NaN/Inf check ---")
has_nan = false
for (i, m) in enumerate(history)
    for field in [:gdp, :unemployment_rate, :inflation, :avg_wage, :avg_price, :total_consumption, :government_debt]
        val = getfield(m, field)
        if isnan(val) || isinf(val)
            println("  ⚠️ $field = $val at step $i")
            has_nan = true
        end
    end
end
if !has_nan
    println("  ✅ No NaN or Inf values found")
end

# Check 4: Does bank balance sheet balance?
println("\n--- Bank balance sheet check (end of simulation) ---")
cbank = economy.commercial_bank
assets = cbank.reserves + cbank.loans_outstanding
liabilities = cbank.deposits
equity = cbank.capital - cbank.loan_loss_provision
println("  Assets (reserves + loans): $(round(assets, digits=0))")
println("  Liabilities (deposits):    $(round(liabilities, digits=0))")
println("  Capital:                   $(round(cbank.capital, digits=0))")
println("  Loan loss provision:       $(round(cbank.loan_loss_provision, digits=0))")
println("  A - L:                     $(round(assets - liabilities, digits=0))")
println("  Capital - LLP:             $(round(equity, digits=0))")
println("  Balance (A-L-Eq):          $(round(assets - liabilities - equity, digits=0))")

# Check 5: Household deposit vs bank deposit tracking
println("\n--- Deposit tracking deep dive ---")
hh_deposits = sum(h.deposits for h in economy.households; init=0.0)
println("  Sum(h.deposits):       $(round(hh_deposits, digits=0))")
println("  bank.deposits:         $(round(cbank.deposits, digits=0))")
println("  Difference:            $(round(cbank.deposits - hh_deposits, digits=0))")

# Check 6: Look for firms with negative cash
n_neg_cash = count(f -> f.is_active && f.cash < 0, economy.firms)
println("\n--- Firms with negative cash: $n_neg_cash ---")
if n_neg_cash > 0
    for f in filter(f -> f.is_active && f.cash < 0, economy.firms)
        println("  Firm $(f.id): cash=$(round(f.cash, digits=1)), employees=$(length(f.employees)), profit=$(round(f.profit, digits=1))")
    end
end

# Check 7: Consumption budget constraint
println("\n--- Household budget constraint check (end of simulation) ---")
employed_hh = filter(h -> h.employed, economy.households)
if !isempty(employed_hh)
    sample = employed_hh[1:min(5, length(employed_hh))]
    for h in sample
        income = h.income  # This is disposable (after tax, after rent)
        wealth_draw = (1 - h.mpc) * h.wealth * 0.055
        goods_demand = h.mpc * h.income + wealth_draw
        println("  HH $(h.id): income=$(round(h.income, digits=2)), wealth=$(round(h.wealth, digits=1)), goods_demand=$(round(goods_demand, digits=2)), consumption=$(round(h.consumption, digits=2))")
    end
end

# Check 8: Inflation expectations vs actual inflation
println("\n--- Inflation: Expected vs Actual ---")
for year in [5, 10, 15, 20]
    m = year * 12
    m > n_steps && continue
    # COLA target: 1.75%/yr
    actual_annual = annual_inflations[min(year, length(annual_inflations))]
    println("  Year $year: Target COLA=1.75%/yr, Actual inflation=$(round(actual_annual * 100, digits=2))%/yr")
end

# Check 9: Revenue consistency
println("\n--- Government revenue consistency ---")
for year in [1, 5, 10, 15, 20]
    m = year * 12
    m > n_steps && continue
    s = states[m]
    # Expected income tax: 24% of total wages
    total_employed_wages = s[:avg_wage] * (1 - s[:unemployment]) * 1000  # approx
    expected_income_tax = total_employed_wages * 0.24
    println("  Year $year: spending/GDP=$(round(s[:govt_spending]/max(s[:gdp],1)*100, digits=1))%, revenue(approx)=$(round(expected_income_tax, digits=0)), actual_revenue=$(round(s[:total_income_tax], digits=0))")
end

#==============================================================================#
# SECTION 11: MULTI-SEED VALIDATION (Quick 3-seed check)
#==============================================================================#
println("\n" * "=" ^ 80)
println("SECTION 11: MULTI-SEED VALIDATION")
println("=" ^ 80)

for test_seed in [42, 123, 789]
    test_history = EconSim.run_simulation(params, 240; seed=test_seed,
        wage_params=wage_params, inventory_params=inventory_params,
        market_params=market_params, credit_params=credit_params,
        investment_params=investment_params, firm_dynamics_params=firm_dynamics_params,
        productivity_params=productivity_params, pricing_params=pricing_params,
        job_search_params=job_search_params)
    
    unemp = [h.unemployment_rate for h in test_history]
    avg_u = sum(unemp) / length(unemp)
    min_u = minimum(unemp)
    max_u = maximum(unemp)
    
    monthly_inf = [h.inflation for h in test_history]
    ann_infs = Float64[]
    for yr in 1:20
        s_m = (yr-1)*12+1; e_m = yr*12
        push!(ann_infs, prod(1+monthly_inf[i] for i in s_m:e_m) - 1)
    end
    avg_inf = sum(ann_infs) / length(ann_infs)
    
    last_gdp = test_history[end].gdp
    debt = test_history[end].government_debt
    debt_ratio = debt / max(last_gdp * 12, 1)
    
    cap_utils = [h.avg_capacity_utilization for h in test_history]
    avg_cu = sum(cap_utils) / length(cap_utils)
    
    violations = []
    min_u < 0.03 && push!(violations, "min_unemp=$(round(min_u*100,digits=1))%<3%")
    max_u > 0.15 && push!(violations, "max_unemp=$(round(max_u*100,digits=1))%>15%")
    debt_ratio > 2.0 && push!(violations, "debt/GDP=$(round(debt_ratio*100,digits=0))%>200%")
    
    status = isempty(violations) ? "✅ PASS" : "❌ FAIL: $(join(violations, ", "))"
    
    println("Seed $test_seed: unemp=$(round(avg_u*100,digits=1))% [$(round(min_u*100,digits=1))-$(round(max_u*100,digits=1))], " *
            "inflation=$(round(avg_inf*100,digits=1))%, debt/GDP=$(round(debt_ratio*100,digits=0))%, " *
            "cap_util=$(round(avg_cu*100,digits=1))% → $status")
end

println("\n" * "=" ^ 80)
println("DIAGNOSTIC COMPLETE")
println("=" ^ 80)
