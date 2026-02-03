#!/usr/bin/env julia
# Session 11 Comprehensive Diagnostic
# Focus: Circular flow integrity, timing bugs, money conservation,
# government worker consumption timing, investment loan accounting,
# and edge case hunting.

using Random

include("src/econsim/EconSim.jl")
using .EconSim

println("=" ^ 80)
println("SESSION 11 DEEP DIAGNOSTIC")
println("=" ^ 80)

# Run simulation with detailed per-step tracking
seed = 42
n_steps = 240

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

# Pre-capture initial state
initial_hh_wealth = sum(h.wealth for h in economy.households; init=0.0)
initial_firm_cash = sum(f.cash for f in economy.firms if f.is_active; init=0.0)
initial_bank_reserves = economy.commercial_bank.reserves
initial_bank_capital = economy.commercial_bank.capital

# Track detailed flows per step
struct StepFlows
    step::Int
    # Wages
    total_wages_to_hh::Float64       # From firms to HH (Phase 8)
    total_govt_wages::Float64        # From govt to HH (Phase 15b)
    # Taxes
    income_tax_collected::Float64    # HH → govt (Phase 9)
    corporate_tax_collected::Float64 # Firms → govt (Phase 9)
    # Rent
    total_rent_collected::Float64    # HH → housing
    landlord_profit_dist::Float64    # Housing → HH (top 30%)
    housing_maintenance::Float64     # Housing → firms (operating costs)
    # Consumption
    goods_consumption::Float64       # HH → firms (goods market)
    # Government
    govt_spending_to_firms::Float64  # Govt → firms
    govt_deficit::Float64            # Net money creation
    # Investment
    total_investment::Float64        # Inter-firm
    # Dividends
    total_dividends::Float64         # Firms → HH
    # Banking
    deposit_interest::Float64        # Bank → HH
    wc_interest_collected::Float64   # Firms → bank (working capital)
    inv_interest_collected::Float64  # Firms → bank (investment loans)
    wc_loans_made::Float64           # Bank → firms
    inv_loans_made::Float64          # Bank → firms
    # UI
    ui_contributions::Float64        # HH → UI fund
    ui_benefits_paid::Float64        # UI/Govt → HH
    # Bank injections
    bank_injection::Float64          # Central bank → commercial bank
    # Totals
    total_hh_wealth::Float64
    total_firm_cash::Float64
    total_bank_reserves::Float64
    total_bank_deposits::Float64
    ui_fund_balance::Float64
    govt_debt::Float64
    # Metrics
    gdp::Float64
    unemployment::Float64
    inflation::Float64
    n_govt_workers::Int
    n_active_firms::Int
end

flows = StepFlows[]
history = Vector{EconSim.StepMetrics}(undef, n_steps)
last_metrics_var = nothing

for step in 1:n_steps
    global last_metrics_var
    
    # Capture pre-step state
    pre_hh_wealth = sum(h.wealth for h in economy.households; init=0.0)
    pre_firm_cash = sum(f.cash for f in economy.firms if f.is_active; init=0.0)
    pre_bank_reserves = economy.commercial_bank.reserves
    pre_bank_deposits = economy.commercial_bank.deposits
    pre_bank_capital = economy.commercial_bank.capital
    pre_bank_loans = economy.commercial_bank.loans_outstanding
    pre_ui = economy.unemployment_fund.balance
    pre_govt_debt = economy.government.debt
    
    # Run one step
    metrics = EconSim.step!(
        economy, params;
        wage_params=wage_params, inventory_params=inventory_params,
        market_params=market_params, credit_params=credit_params,
        investment_params=investment_params, firm_dynamics_params=firm_dynamics_params,
        productivity_params=productivity_params, pricing_params=pricing_params,
        job_search_params=job_search_params, rng=rng, last_metrics=last_metrics_var
    )
    history[step] = metrics
    
    # Capture post-step state
    post_hh_wealth = sum(h.wealth for h in economy.households; init=0.0)
    post_firm_cash = sum(f.cash for f in economy.firms if f.is_active; init=0.0)
    post_bank_reserves = economy.commercial_bank.reserves
    post_bank_deposits = economy.commercial_bank.deposits
    post_ui = economy.unemployment_fund.balance
    post_govt_debt = economy.government.debt
    post_bank_loans = economy.commercial_bank.loans_outstanding
    
    n_govt = count(h -> h.employer_id == -1 && h.employed, economy.households)
    
    push!(flows, StepFlows(
        step,
        # Approximate flows from deltas (not exact, but diagnostic)
        0.0, 0.0,  # wages (need instrumentation)
        metrics.government_revenue, 0.0,  # taxes
        economy.housing.landlord_income, economy.housing.landlord_profit, economy.housing.operating_costs_this_period,
        sum(h.consumption for h in economy.households; init=0.0),
        metrics.government_spending, economy.government.deficit,
        sum(f.investment for f in economy.firms if f.is_active; init=0.0),
        0.0,  # dividends (complex)
        0.0,  # deposit interest
        economy.commercial_bank.interest_income,
        0.0,  # inv interest
        post_bank_loans - pre_bank_loans > 0 ? post_bank_loans - pre_bank_loans : 0.0,
        0.0,  # inv loans
        0.0,  # ui contributions
        0.0,  # ui benefits
        0.0,  # bank injection
        post_hh_wealth, post_firm_cash, post_bank_reserves, post_bank_deposits,
        post_ui, post_govt_debt,
        metrics.gdp, metrics.unemployment_rate, metrics.inflation,
        n_govt, metrics.active_firm_count
    ))
    
    last_metrics_var = metrics
end

println("✅ Simulation complete: $n_steps months ($(n_steps÷12) years)")

#==============================================================================#
# SECTION 1: GOVERNMENT WORKER CONSUMPTION TIMING BUG
# Government workers are paid in Phase 15b but consume in Phase 10.
# At consumption time, their h.income = deposit_interest - rent (no wage!)
# They're marked employed so consumption = MPC * h.income (near zero or negative).
#==============================================================================#
println("\n" * "=" ^ 80)
println("SECTION 1: GOVERNMENT WORKER CONSUMPTION TIMING ANALYSIS")
println("=" ^ 80)

# Run a fresh sim and instrument government worker income at consumption time
rng2 = Random.MersenneTwister(42)
econ2 = initialize_economy(params, rng2)
last_m = nothing

# Track government worker consumption vs private worker consumption
govt_worker_months = 0
govt_worker_consumption_total = 0.0
private_worker_consumption_total = 0.0
private_worker_count = 0

for step in 1:n_steps
    global last_m
    m = EconSim.step!(
        econ2, params;
        wage_params=wage_params, inventory_params=inventory_params,
        market_params=market_params, credit_params=credit_params,
        investment_params=investment_params, firm_dynamics_params=firm_dynamics_params,
        productivity_params=productivity_params, pricing_params=pricing_params,
        job_search_params=job_search_params, rng=rng2, last_metrics=last_m
    )
    last_m = m
    
    # After step, check government workers
    for h in econ2.households
        if h.employer_id == -1 && h.employed
            global govt_worker_months += 1
            global govt_worker_consumption_total += h.consumption
        elseif h.employed
            global private_worker_count += 1
            global private_worker_consumption_total += h.consumption
        end
    end
end

avg_govt_consumption = govt_worker_months > 0 ? govt_worker_consumption_total / govt_worker_months : 0.0
avg_private_consumption = private_worker_count > 0 ? private_worker_consumption_total / private_worker_count : 0.0

println("Government worker-months: $govt_worker_months")
println("Avg govt worker goods consumption: $(round(avg_govt_consumption, digits=3))")
println("Avg private worker goods consumption: $(round(avg_private_consumption, digits=3))")
if avg_private_consumption > 0
    ratio = avg_govt_consumption / avg_private_consumption
    println("Ratio (govt/private): $(round(ratio, digits=3))")
    if ratio < 0.5
        println("⚠️ BUG: Government workers consume $(round((1-ratio)*100, digits=1))% less than private workers!")
        println("   Root cause: Government workers are paid in Phase 15b (after goods market)")
        println("   At consumption time, their income = deposit_interest - rent (no wage)")
        println("   They consume mainly from wealth draw, not income")
    else
        println("✅ Government worker consumption is reasonable")
    end
end

#==============================================================================#
# SECTION 2: MONEY CONSERVATION — TOTAL PRIVATE SECTOR TRACKING
# Track: HH wealth + Firm cash + UI fund
# Money creation: Government deficit, bank lending, central bank injection
# Money destruction: Government surplus, loan repayment
#==============================================================================#
println("\n" * "=" ^ 80)
println("SECTION 2: MONEY CONSERVATION / CIRCULAR FLOW INTEGRITY")
println("=" ^ 80)

println("\nPrivate sector wealth (HH + Firms + UI) over time:")
println("Year | HH wealth | Firm cash | UI fund | Total priv | Govt debt | Δ money | Δ debt")
for year in [1, 5, 10, 15, 20]
    month = year * 12
    month > n_steps && continue
    f = flows[month]
    prev_month = year > 1 ? (year-1) * 12 : 1
    fp = flows[prev_month]
    
    total_priv = f.total_hh_wealth + f.total_firm_cash + f.ui_fund_balance
    prev_priv = fp.total_hh_wealth + fp.total_firm_cash + fp.ui_fund_balance
    
    println("  $(lpad(year, 2)) | $(lpad(round(f.total_hh_wealth, digits=0), 8)) | $(lpad(round(f.total_firm_cash, digits=0), 8)) | $(lpad(round(f.ui_fund_balance, digits=1), 6)) | $(lpad(round(total_priv, digits=0), 9)) | $(lpad(round(f.govt_debt, digits=0), 8)) | $(lpad(round(total_priv - prev_priv, digits=0), 7)) | $(lpad(round(f.govt_debt - fp.govt_debt, digits=0), 7))")
end

# The fundamental accounting identity:
# Δ(Private sector wealth) ≈ Government deficit + Net bank lending + Central bank injections
# If this doesn't hold, money is being created or destroyed somewhere unexpected.
println("\nSector balance analysis (annual):")
println("Year | Govt deficit | Δ priv wealth | Δ bank loans | Δ bank reserves | Gap")
for year in 2:20
    m = year * 12
    mp = (year-1) * 12
    (m > n_steps || mp > n_steps) && continue
    
    f = flows[m]
    fp = flows[mp]
    
    # Annual government deficit (sum of monthly deficits)
    annual_deficit = sum(flows[i].govt_deficit for i in (mp+1):m)
    
    priv_now = f.total_hh_wealth + f.total_firm_cash + f.ui_fund_balance
    priv_prev = fp.total_hh_wealth + fp.total_firm_cash + fp.ui_fund_balance
    delta_priv = priv_now - priv_prev
    
    delta_loans = f.total_bank_deposits - fp.total_bank_deposits  # using deposits as proxy
    delta_reserves = f.total_bank_reserves - fp.total_bank_reserves
    
    # Gap: money unaccounted for
    # In theory: Δ private = govt deficit + Δ bank credit - Δ bank reserves
    # (bank credit creation adds to private wealth; reserve accumulation removes from circulation)
    gap = delta_priv - annual_deficit
    
    println("  $(lpad(year, 2)) | $(lpad(round(annual_deficit, digits=0), 10)) | $(lpad(round(delta_priv, digits=0), 12)) | $(lpad(round(delta_loans, digits=0), 11)) | $(lpad(round(delta_reserves, digits=0), 14)) | $(lpad(round(gap, digits=0), 6))")
end

#==============================================================================#
# SECTION 3: INVESTMENT LOAN LIFECYCLE VERIFICATION
# Verify that investment loans are properly created, tracked, and repaid
# on both firm side and bank side.
#==============================================================================#
println("\n" * "=" ^ 80)
println("SECTION 3: INVESTMENT LOAN LIFECYCLE")
println("=" ^ 80)

# Run fresh sim and track investment loans
rng3 = Random.MersenneTwister(42)
econ3 = initialize_economy(params, rng3)
last_m3 = nothing

inv_loan_tracking = []
for step in 1:n_steps
    global last_m3
    m = EconSim.step!(
        econ3, params;
        wage_params=wage_params, inventory_params=inventory_params,
        market_params=market_params, credit_params=credit_params,
        investment_params=investment_params, firm_dynamics_params=firm_dynamics_params,
        productivity_params=productivity_params, pricing_params=pricing_params,
        job_search_params=job_search_params, rng=rng3, last_metrics=last_m3
    )
    last_m3 = m
    
    if step % 12 == 0
        active = filter(f -> f.is_active, econ3.firms)
        total_inv_loans_firm = sum(f.investment_loan for f in active; init=0.0)
        total_wc_loans_firm = sum(f.loan_balance for f in active; init=0.0)
        total_firm_debt = total_inv_loans_firm + total_wc_loans_firm
        bank_loans = econ3.commercial_bank.loans_outstanding
        
        push!(inv_loan_tracking, (
            year = step ÷ 12,
            inv_loans_firm = total_inv_loans_firm,
            wc_loans_firm = total_wc_loans_firm,
            total_firm = total_firm_debt,
            bank_loans = bank_loans,
            discrepancy = total_firm_debt - bank_loans
        ))
    end
end

println("\nInvestment + WC Loans: Firm-side vs Bank-side")
println("Year | Inv loans | WC loans | Total firm | Bank loans | Discrepancy")
for t in inv_loan_tracking
    d_pct = t.bank_loans != 0 ? t.discrepancy / t.bank_loans * 100 : 0.0
    println("  $(lpad(t.year, 2)) | $(lpad(round(t.inv_loans_firm, digits=0), 8)) | $(lpad(round(t.wc_loans_firm, digits=0), 7)) | $(lpad(round(t.total_firm, digits=0), 9)) | $(lpad(round(t.bank_loans, digits=0), 9)) | $(lpad(round(t.discrepancy, digits=0), 10)) ($(round(d_pct, digits=1))%)")
end

# Check if discrepancies exist
max_disc = maximum(abs(t.discrepancy) for t in inv_loan_tracking)
if max_disc > 10
    println("\n⚠️ LOAN ACCOUNTING DISCREPANCY: Max |Δ| = $(round(max_disc, digits=0))")
    println("   Firm-side total debt ≠ bank loans outstanding!")
    println("   This means loans are being created/destroyed without matching bank records.")
else
    println("\n✅ Loan accounting is consistent (max |Δ| = $(round(max_disc, digits=1)))")
end

#==============================================================================#
# SECTION 4: GOODS MARKET REVENUE VERIFICATION
# Verify: firm.revenue = consumer spending + govt spending + investment + maintenance
#==============================================================================#
println("\n" * "=" ^ 80)
println("SECTION 4: GDP COMPONENT DECOMPOSITION")
println("=" ^ 80)

# Use the main simulation results
println("\nGDP components (end of each year):")
println("Year | GDP/rev | Consumption | Govt spend | Investment | Maint   | Sum    | Gap")
for year in [1, 5, 10, 15, 20]
    month = year * 12
    month > n_steps && continue
    f = flows[month]
    m = history[month]
    
    # Components
    consumption = f.goods_consumption
    govt = m.government_spending
    investment = f.total_investment
    maintenance = f.housing_maintenance
    component_sum = consumption + govt + investment + maintenance
    gap = m.gdp - component_sum
    
    # Note: govt_spending in metrics includes govt wages (Phase 15b), 
    # but those don't go through firm revenue. Need to separate.
    
    println("  $(lpad(year, 2)) | $(lpad(round(m.gdp, digits=0), 6)) | $(lpad(round(consumption, digits=0), 10)) | $(lpad(round(govt, digits=0), 9)) | $(lpad(round(investment, digits=0), 9)) | $(lpad(round(maintenance, digits=0), 6)) | $(lpad(round(component_sum, digits=0), 5)) | $(lpad(round(gap, digits=0), 5))")
end

println("\nNote: Gap = GDP - (consumption + govt + investment + maintenance)")
println("Government spending in metrics includes govt WAGES (not just firm procurement).")
println("So gap ≈ govt wages (goes to HH, not through firm revenue).")

#==============================================================================#
# SECTION 5: DIVIDEND METRIC ACCURACY
# metrics.jl uses hardcoded 0.5 dividend rate, but actual is 0.20 + dynamic
#==============================================================================#
println("\n" * "=" ^ 80)
println("SECTION 5: DIVIDEND METRIC CHECK")
println("=" ^ 80)

# The metrics struct has total_dividends = sum(max(0, profit) * 0.5)
# But actual dividend_rate is 0.20 and the dynamic calculation in step.jl
# reduces it further based on profit margin and cash position.
println("In metrics.jl, total_dividends = sum(max(0, profit) * 0.5)")
println("But investment_params.dividend_rate = $(investment_params.dividend_rate)")
println("And step.jl applies dynamic reductions based on margin/cash.")
println("")
println("This is a DISPLAY-ONLY bug — doesn't affect simulation, but the")
println("total_dividends metric overstates actual dividends by ~2.5x.")
println("Fix: Change 0.5 to investment_params.dividend_rate in metrics.jl,")
println("     or better, track actual dividends paid in step.jl.")

#==============================================================================#
# SECTION 6: EDGE CASE HUNTING
# Look for extreme values, negative quantities, impossible states
#==============================================================================#
println("\n" * "=" ^ 80)
println("SECTION 6: EDGE CASE HUNTING")
println("=" ^ 80)

# Check final economy state
active_firms = filter(f -> f.is_active, economy.firms)
households = economy.households

# 6a: Negative income at end of simulation
neg_income_hh = filter(h -> h.income < -0.01, households)
println("\n--- Negative income households: $(length(neg_income_hh)) ---")
if !isempty(neg_income_hh)
    for h in neg_income_hh[1:min(5, length(neg_income_hh))]
        println("  HH $(h.id): income=$(round(h.income, digits=3)), wealth=$(round(h.wealth, digits=1)), employed=$(h.employed), employer=$(h.employer_id)")
    end
    println("  ⚠️ Negative income means rent > (wage - tax + deposit_interest)")
    println("  This could happen if rent grows faster than wages")
end

# 6b: Firms with negative inventory (should be impossible)
neg_inv_firms = filter(f -> f.inventory < -0.01, active_firms)
println("\n--- Firms with negative inventory: $(length(neg_inv_firms)) ---")
if !isempty(neg_inv_firms)
    println("  ❌ BUG: Inventory should never be negative!")
end

# 6c: Firms with very high cash (potential accumulation bug)
high_cash_firms = sort(active_firms, by=f->f.cash, rev=true)[1:min(5, length(active_firms))]
println("\n--- Top 5 firms by cash ---")
avg_gdp = sum(m.gdp for m in history[(n_steps-11):n_steps]) / 12
for f in high_cash_firms
    months_of_wages = length(f.employees) > 0 ? f.cash / (length(f.employees) * f.wage_offer) : Inf
    cash_pct_gdp = f.cash / max(avg_gdp, 1) * 100
    println("  Firm $(f.id): cash=$(round(f.cash, digits=0)), employees=$(length(f.employees)), months_wages=$(round(months_of_wages, digits=1)), cash/GDP=$(round(cash_pct_gdp, digits=1))%")
end

# 6d: Household wealth concentration
sorted_hh = sort(households, by=h->h.wealth, rev=true)
total_wealth = sum(h.wealth for h in households)
top1_wealth = sorted_hh[1].wealth
top10_wealth = sum(sorted_hh[i].wealth for i in 1:min(100, length(sorted_hh)))
bottom50_wealth = sum(sorted_hh[i].wealth for i in max(1, length(sorted_hh)÷2):length(sorted_hh))
println("\n--- Wealth distribution ---")
println("  Top 1 household: $(round(top1_wealth, digits=0)) ($(round(top1_wealth/total_wealth*100, digits=1))% of total)")
println("  Top 10%: $(round(top10_wealth, digits=0)) ($(round(top10_wealth/total_wealth*100, digits=1))%)")
println("  Bottom 50%: $(round(bottom50_wealth, digits=0)) ($(round(bottom50_wealth/total_wealth*100, digits=1))%)")
println("  Min wealth: $(round(sorted_hh[end].wealth, digits=2))")
println("  Max wealth: $(round(sorted_hh[1].wealth, digits=0))")

# 6e: Check rent vs income ratio
avg_wage_now = sum(h.wage for h in households if h.employed; init=0.0) / max(count(h -> h.employed, households), 1)
rent_now = economy.housing.current_rent
println("\n--- Rent burden ---")
println("  Current rent: $(round(rent_now, digits=2))")
println("  Average wage: $(round(avg_wage_now, digits=2))")
println("  Rent/wage: $(round(rent_now/avg_wage_now*100, digits=1))%")
println("  Rent/disposable (wage-tax): $(round(rent_now/(avg_wage_now*(1-economy.government.income_tax_rate))*100, digits=1))%")

# 6f: Check for firms with investment loans but zero employees
zombie_firms = filter(f -> f.is_active && length(f.employees) == 0 && f.investment_loan > 0, economy.firms)
println("\n--- Zombie firms (0 employees + investment loans): $(length(zombie_firms)) ---")
for f in zombie_firms
    println("  Firm $(f.id): inv_loan=$(round(f.investment_loan, digits=0)), cash=$(round(f.cash, digits=0)), age=$(f.age)")
end

#==============================================================================#
# SECTION 7: DEPOSIT INTEREST VS BANK PROFITABILITY
# Bug 30 fixed deposit interest. Let's verify bank P&L makes sense.
#==============================================================================#
println("\n" * "=" ^ 80)
println("SECTION 7: COMMERCIAL BANK P&L CHECK")
println("=" ^ 80)

cbank = economy.commercial_bank
println("Bank state at end of simulation:")
println("  Reserves:         $(round(cbank.reserves, digits=0))")
println("  Loans outstanding: $(round(cbank.loans_outstanding, digits=0))")
println("  Deposits:         $(round(cbank.deposits, digits=0))")
println("  Capital:          $(round(cbank.capital, digits=0))")
println("  Interest income:  $(round(cbank.interest_income, digits=0)) (cumulative for last period)")
println("  Interest expense: $(round(cbank.interest_expense, digits=0)) (cumulative for last period)")
println("  Net interest:     $(round(cbank.interest_income - cbank.interest_expense, digits=0))")
println("  Bad debt (total): $(round(cbank.total_bad_debt, digits=0))")
println("  LLP:              $(round(cbank.loan_loss_provision, digits=0))")

# Balance sheet: Assets = Reserves + Loans, Liabilities = Deposits, Equity = Capital - LLP
assets = cbank.reserves + cbank.loans_outstanding
liabilities = cbank.deposits
equity = cbank.capital - cbank.loan_loss_provision
println("\n  Balance sheet:")
println("    Assets (R+L):    $(round(assets, digits=0))")
println("    Liabilities (D): $(round(liabilities, digits=0))")
println("    Equity (C-LLP):  $(round(equity, digits=0))")
println("    A - L - E:       $(round(assets - liabilities - equity, digits=0)) (should be ~0)")

if abs(assets - liabilities - equity) > 100
    println("  ⚠️ Bank balance sheet imbalanced by $(round(assets - liabilities - equity, digits=0))")
    println("  Known issue: bank injections + loan flows don't maintain double-entry")
end

#==============================================================================#
# SECTION 8: INTEREST PAYMENT MONEY LEAK CHECK
# When firms pay interest to bank, does it drain private sector money?
# Track: Σ(interest paid) vs bank reserves growth
#==============================================================================#
println("\n" * "=" ^ 80)
println("SECTION 8: INTEREST PAYMENT MONEY FLOW")
println("=" ^ 80)

# Bank interest income is cumulative for last period only (reset each period)
# We'd need to accumulate it across the simulation
# Instead, estimate from loan balance × rate
avg_loans = sum(f.total_bank_deposits for f in flows) / length(flows)  # approx

# Better: track bank reserves growth vs private sector
first_year = flows[12]
last_year = flows[end]
delta_reserves = last_year.total_bank_reserves - first_year.total_bank_reserves
delta_priv = (last_year.total_hh_wealth + last_year.total_firm_cash + last_year.ui_fund_balance) - 
             (first_year.total_hh_wealth + first_year.total_firm_cash + first_year.ui_fund_balance)

println("Over 19 years (year 1 to 20):")
println("  Bank reserves change: $(round(delta_reserves, digits=0))")
println("  Private sector wealth change: $(round(delta_priv, digits=0))")
println("  Government debt change: $(round(last_year.govt_debt - first_year.govt_debt, digits=0))")
println("  Ratio reserves/private: $(round(delta_reserves/max(abs(delta_priv), 1)*100, digits=1))%")

if delta_reserves > 0.5 * delta_priv
    println("  ⚠️ Bank reserves absorbing significant share of money growth")
    println("  Interest payments may be draining money from circular flow")
else
    println("  ✅ Bank reserves growth is modest relative to economy")
end

#==============================================================================#
# SECTION 9: COMPREHENSIVE 5-SEED VALIDATION
#==============================================================================#
println("\n" * "=" ^ 80)
println("SECTION 9: MULTI-SEED VALIDATION (5 seeds)")
println("=" ^ 80)

for test_seed in [42, 123, 456, 789, 2024]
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
    min_inf = minimum(ann_infs)
    max_inf = maximum(ann_infs)
    
    last_gdp = test_history[end].gdp
    debt = test_history[end].government_debt
    debt_ratio = debt / max(last_gdp * 12, 1)
    
    cap_utils = [h.avg_capacity_utilization for h in test_history]
    avg_cu = sum(cap_utils) / length(cap_utils)
    
    inv_months = [h.inventory_months for h in test_history]
    avg_im = sum(inv_months) / length(inv_months)
    
    markups = [h.avg_markup for h in test_history]
    avg_mk = sum(markups) / length(markups)
    
    # Real GDP growth
    real_start = sum(test_history[i].total_production for i in 1:12) / 12
    real_end = sum(test_history[i].total_production for i in 229:240) / 12
    real_growth = (real_end / max(real_start, 0.01))^(1/19) - 1
    
    # Wealth/income
    final_wealth = test_history[end].total_household_wealth
    final_wage = test_history[end].avg_wage
    employed_count = (1 - test_history[end].unemployment_rate) * params.n_households
    wealth_income = final_wealth / max(final_wage * employed_count * 12, 1)
    
    violations = String[]
    min_u < 0.03 && push!(violations, "min_u=$(round(min_u*100,digits=1))%<3%")
    max_u > 0.15 && push!(violations, "max_u=$(round(max_u*100,digits=1))%>15%")
    debt_ratio > 2.0 && push!(violations, "debt=$(round(debt_ratio*100,digits=0))%>200%")
    avg_cu < 0.55 && push!(violations, "cap_u=$(round(avg_cu*100,digits=0))%<55%")
    avg_cu > 0.95 && push!(violations, "cap_u=$(round(avg_cu*100,digits=0))%>95%")
    avg_im < 1.0 && push!(violations, "inv=$(round(avg_im,digits=1))<1mo")
    min_inf < -0.02 && push!(violations, "min_inf=$(round(min_inf*100,digits=1))%<-2%")
    max_inf > 0.10 && push!(violations, "max_inf=$(round(max_inf*100,digits=1))%>10%")
    
    status = isempty(violations) ? "✅ PASS" : "❌ FAIL: $(join(violations, ", "))"
    
    println("Seed $test_seed: u=$(round(avg_u*100,digits=1))% [$(round(min_u*100,digits=1))-$(round(max_u*100,digits=1))], " *
            "inf=$(round(avg_inf*100,digits=1))%, debt=$(round(debt_ratio*100,digits=0))%, " *
            "cu=$(round(avg_cu*100,digits=1))%, inv=$(round(avg_im,digits=1))mo, " *
            "mk=$(round(avg_mk*100,digits=1))%, " *
            "rgdp=$(round(real_growth*100,digits=1))%, " *
            "w/i=$(round(wealth_income,digits=2))x → $status")
end

#==============================================================================#
# SECTION 10: RENT GROWTH vs WAGE GROWTH
# Check if rent is outpacing wages (could cause household distress)
#==============================================================================#
println("\n" * "=" ^ 80)
println("SECTION 10: RENT vs WAGE DYNAMICS")
println("=" ^ 80)

println("Year | Avg wage | Rent | Rent/wage | Wage gr | Rent gr")
for year in [1, 5, 10, 15, 20]
    month = year * 12
    month > n_steps && continue
    m = history[month]
    
    prev_year_month = max(1, (year-1) * 12)
    mp = history[prev_year_month]
    
    wage_gr = year > 1 ? (m.avg_wage / mp.avg_wage - 1) * 100 : 0.0
    rent_gr = year > 1 ? (m.housing_rent / mp.housing_rent - 1) * 100 : 0.0
    rent_wage = m.avg_wage > 0 ? m.housing_rent / m.avg_wage * 100 : 0.0
    
    println("  $(lpad(year, 2)) | $(lpad(round(m.avg_wage, digits=2), 7)) | $(lpad(round(m.housing_rent, digits=2), 5)) | $(lpad(round(rent_wage, digits=1), 7))% | $(lpad(round(wage_gr, digits=1), 6))% | $(lpad(round(rent_gr, digits=1), 6))%")
end

#==============================================================================#
# SECTION 11: BUG HUNT — FIRM COST ACCOUNTING DEEP DIVE
# Verify: firm.costs = wages + wc_interest + inv_interest + depreciation
# And that actual cash flows match cost accounting
#==============================================================================#
println("\n" * "=" ^ 80)
println("SECTION 11: FIRM COST ACCOUNTING VERIFICATION")
println("=" ^ 80)

println("Sample of 5 firms at end of simulation:")
sample_firms = active_firms[1:min(5, length(active_firms))]
for f in sample_firms
    n_emp = length(f.employees)
    wage_bill = n_emp * f.wage_offer
    wc_int = f.interest_due
    inv_int = f.investment_loan * (investment_params.investment_loan_rate / 12)
    dep_units = f.capital_stock * investment_params.depreciation_rate
    dep_charge = dep_units * max(f.wage_offer * 10, 10.0)
    expected_cost = wage_bill + wc_int + inv_int + dep_charge
    
    println("\nFirm $(f.id) ($(n_emp) employees):")
    println("  Wage bill:     $(round(wage_bill, digits=2))")
    println("  WC interest:   $(round(wc_int, digits=2))")
    println("  Inv interest:  $(round(inv_int, digits=2))")
    println("  Depreciation:  $(round(dep_charge, digits=2)) ($(round(dep_units, digits=2)) units × $(round(max(f.wage_offer*10,10.0), digits=1)) cost)")
    println("  Expected cost: $(round(expected_cost, digits=2))")
    println("  Actual costs:  $(round(f.costs, digits=2))")
    println("  Revenue:       $(round(f.revenue, digits=2))")
    println("  Profit:        $(round(f.profit, digits=2))")
    println("  Cash:          $(round(f.cash, digits=0)), Capital: $(round(f.capital_stock, digits=1))")
    println("  Inv loan:      $(round(f.investment_loan, digits=1)), WC loan: $(round(f.loan_balance, digits=1))")
    
    if abs(expected_cost - f.costs) > 0.1
        println("  ⚠️ Cost mismatch: expected=$(round(expected_cost,digits=2)) vs actual=$(round(f.costs,digits=2))")
    end
end

#==============================================================================#
# SECTION 12: 40-YEAR STRESS TEST
#==============================================================================#
println("\n" * "=" ^ 80)
println("SECTION 12: 40-YEAR STRESS TEST")
println("=" ^ 80)

stress_history = EconSim.run_simulation(params, 480; seed=42,
    wage_params=wage_params, inventory_params=inventory_params,
    market_params=market_params, credit_params=credit_params,
    investment_params=investment_params, firm_dynamics_params=firm_dynamics_params,
    productivity_params=productivity_params, pricing_params=pricing_params,
    job_search_params=job_search_params)

println("40-year simulation complete!")
println("\nYear | Unemp | Inflation | Debt/GDP | Cap util | Inv months")
for year in [5, 10, 15, 20, 25, 30, 35, 40]
    month = year * 12
    month > 480 && continue
    m = stress_history[month]
    
    # Annual inflation
    s_m = (year-1)*12+1; e_m = year*12
    ann_inf = prod(1+stress_history[i].inflation for i in s_m:e_m) - 1
    
    debt_ratio = m.government_debt / max(m.gdp * 12, 1)
    
    println("  $(lpad(year, 2)) | $(lpad(round(m.unemployment_rate*100, digits=1), 5))% | $(lpad(round(ann_inf*100, digits=1), 7))% | $(lpad(round(debt_ratio*100, digits=0), 6))% | $(lpad(round(m.avg_capacity_utilization*100, digits=1), 7))% | $(round(m.inventory_months, digits=1))")
end

# Check for any violations in years 20-40
violations_40 = String[]
for month in 241:480
    m = stress_history[month]
    m.unemployment_rate < 0.03 && push!(violations_40, "unemp<3% at month $month")
    m.unemployment_rate > 0.15 && push!(violations_40, "unemp>15% at month $month")
end

# Annual inflation check for years 21-40
for year in 21:40
    s_m = (year-1)*12+1; e_m = year*12
    ann_inf = prod(1+stress_history[i].inflation for i in s_m:e_m) - 1
    ann_inf > 0.10 && push!(violations_40, "inflation>10% in year $year ($(round(ann_inf*100,digits=1))%)")
    ann_inf < -0.02 && push!(violations_40, "deflation<-2% in year $year ($(round(ann_inf*100,digits=1))%)")
end

if isempty(violations_40)
    println("\n✅ 40-year stress test: NO VIOLATIONS in years 21-40")
else
    println("\n⚠️ 40-year stress test violations:")
    for v in violations_40[1:min(10, length(violations_40))]
        println("  - $v")
    end
end

println("\n" * "=" ^ 80)
println("DIAGNOSTIC COMPLETE")
println("=" ^ 80)
