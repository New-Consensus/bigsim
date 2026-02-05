# Metrics collection for economic simulation
# Tracks key economic indicators across simulation steps

#==============================================================================#
# Step Metrics Structure
#==============================================================================#

"""
    StepMetrics

Captures economic indicators for a single simulation step.

# Fields
## Time & Identity
- `step::Int`: The simulation step number (month)

## Output & Activity
- `gdp::Float64`: Gross domestic product (total consumption + investment proxy)
- `total_consumption::Float64`: Total household consumption
- `total_production::Float64`: Total output produced this period

## Labor Market
- `unemployment_rate::Float64`: Fraction of households unemployed (0.0-1.0)
- `avg_wage::Float64`: Average wage among employed households

## Prices & Inflation
- `avg_price::Float64`: Average price across all firms
- `inflation::Float64`: Price change vs last period (decimal, e.g., 0.02 = 2%)

## Firm Health
- `avg_profit_margin::Float64`: Average (revenue - costs) / revenue
- `total_inventory::Float64`: Total inventory across all firms
- `active_firm_count::Int`: Number of active firms

## Financial Sector
- `bank_loans::Float64`: Total loans outstanding
- `bad_debt::Float64`: Cumulative bad debt written off

# Notes
StepMetrics is immutable after creation. Use `collect_metrics` to create instances.
"""
@kwdef struct StepMetrics
    # Time
    step::Int = 0
    
    # Output & Activity
    gdp::Float64 = 0.0
    total_consumption::Float64 = 0.0
    total_production::Float64 = 0.0
    
    # Labor Market
    unemployment_rate::Float64 = 0.0
    avg_wage::Float64 = 0.0
    
    # Prices
    avg_price::Float64 = 1.0
    inflation::Float64 = 0.0
    
    # Firm Health
    avg_profit_margin::Float64 = 0.0
    total_inventory::Float64 = 0.0
    active_firm_count::Int = 0
    
    # Financial
    bank_loans::Float64 = 0.0
    bad_debt::Float64 = 0.0
    
    # Government
    government_spending::Float64 = 0.0
    government_revenue::Float64 = 0.0
    government_debt::Float64 = 0.0
    
    # NEW: Diagnostic metrics
    avg_productivity::Float64 = 1.0
    avg_capacity_utilization::Float64 = 0.0
    inventory_months::Float64 = 0.0      # Inventory / monthly sales
    total_dividends::Float64 = 0.0
    avg_markup::Float64 = 0.20
    total_firm_cash::Float64 = 0.0
    total_household_wealth::Float64 = 0.0
    consumption_rate::Float64 = 0.0       # Consumption / Income
    
    # Housing sector
    housing_rent::Float64 = 0.0           # Current monthly rent
    housing_vacancy::Float64 = 0.05       # Vacancy rate
    housing_rent_growth::Float64 = 0.0    # Rent inflation rate
    landlord_profit::Float64 = 0.0        # Total landlord profit
    
    # Sector breakdown
    private_firm_count::Int = 0
    nonprofit_firm_count::Int = 0
    government_firm_count::Int = 0
    religious_firm_count::Int = 0
    private_employment::Int = 0
    nonprofit_employment::Int = 0
    government_employment::Int = 0
    religious_employment::Int = 0
    
    # Additional sector breakdown
    contractor_firm_count::Int = 0
    self_employed_count::Int = 0
    contractor_employment::Int = 0
    self_employed_employment::Int = 0
    
    # Government spending flow
    govt_flow_direct_payroll::Float64 = 0.0
    govt_flow_grants::Float64 = 0.0
    govt_flow_contracts::Float64 = 0.0
    govt_flow_transfers::Float64 = 0.0
    
    # Stock Market (Phase 6)
    stock_index::Float64 = 100.0          # Current index level
    stock_pe_ratio::Float64 = 17.0        # P/E ratio
    stock_annual_return::Float64 = 0.0    # Rolling 12-month return
    stock_monthly_return::Float64 = 0.0   # This month's return
    stock_is_bubble::Bool = false         # Currently in bubble territory
    stock_is_crashing::Bool = false       # Currently in crash
    stock_wealth_effect::Float64 = 0.0    # Consumption impact
    total_investment_wealth::Float64 = 0.0 # Total household investment wealth
    
    # Housing Market (Phase 7)
    home_price_index::Float64 = 100.0     # National home price index
    home_price_to_income::Float64 = 3.5   # Price-to-income ratio
    home_annual_return::Float64 = 0.04    # Rolling 12-month return
    home_monthly_return::Float64 = 0.0    # This month's return
    home_is_bubble::Bool = false          # Currently in bubble territory
    home_is_crashing::Bool = false        # Currently in crash
    home_wealth_effect::Float64 = 0.0     # Consumption impact
    homeownership_rate::Float64 = 0.65    # Fraction owning homes
    avg_ltv::Float64 = 0.60               # Average loan-to-value ratio
    total_home_equity::Float64 = 0.0      # Total household home equity
    total_mortgage_debt::Float64 = 0.0    # Total mortgage balances
    foreclosures_this_month::Int = 0      # Foreclosures this period
    total_foreclosures::Int = 0           # Cumulative foreclosures
    
    # Firm Debt & Insolvency (Phase 8)
    total_firm_debt::Float64 = 0.0        # Total firm debt (working capital + investment)
    avg_debt_to_revenue::Float64 = 0.0    # Average debt-to-revenue ratio
    firms_in_distress::Int = 0            # Firms with months_debt_distress > 0
    insolvencies_this_month::Int = 0      # New insolvencies this period
    total_insolvencies::Int = 0           # Cumulative insolvencies
    debt_defaults_this_month::Float64 = 0.0  # Debt defaulted this period
    
    # Investment Tracking (Phase 9: Individual Investment Tracking)
    total_shares_held::Float64 = 0.0      # Total shares owned by all households
    total_cost_basis::Float64 = 0.0       # Total cost basis (amount paid)
    total_unrealized_gain::Float64 = 0.0  # Total unrealized gains (can be negative)
    n_shareholders::Int = 0               # Number of households with shares > 0
    avg_gain_q5::Float64 = 0.0            # Average unrealized gain for Q5 (rich)
    avg_gain_q1::Float64 = 0.0            # Average unrealized gain for Q1 (poor)
    pct_underwater::Float64 = 0.0         # % of shareholders with negative gains
    
    # Banking Sector (Phase 10: Banks & Balance Sheets)
    banking_total_assets::Float64 = 0.0   # Total assets across all banks
    banking_total_equity::Float64 = 0.0   # Total bank equity
    banking_avg_capital_ratio::Float64 = 0.10  # Asset-weighted avg capital ratio
    banking_credit_multiplier::Float64 = 1.0   # Credit availability (1.0 = normal)
    banking_insolvent_count::Int = 0      # Number of insolvent banks
    banking_stressed_count::Int = 0       # Number of stressed (low capital) banks
    banking_bad_debt_month::Float64 = 0.0 # Bad debt this period
    banking_cumulative_bad_debt::Float64 = 0.0  # Total bad debt over time
    
    # Federal Reserve (Phase 11: Fed & Crisis Mechanics)
    fed_funds_rate::Float64 = 0.05        # Current Fed funds rate
    fed_target_rate::Float64 = 0.05       # Taylor rule target rate
    fed_balance_sheet::Float64 = 4000.0   # Fed balance sheet size
    fed_is_crisis_mode::Bool = false      # Is Fed in crisis response mode
    fed_is_qe_active::Bool = false        # Is QE active
    fed_qe_purchases::Float64 = 0.0       # QE purchases this month
    fed_cumulative_qe::Float64 = 0.0      # Total QE to date
    fed_bank_bailout_cost::Float64 = 0.0  # Cumulative bank bailout cost
    fed_homeowner_bailout_cost::Float64 = 0.0  # Cumulative homeowner bailout cost
    fed_banks_bailed_out::Int = 0         # Number of banks bailed out
    fed_homeowners_helped::Int = 0        # Number of homeowners helped
    fed_reo_units::Int = 0                # REO inventory (units)
    mortgage_rate::Float64 = 0.065        # Current mortgage rate (Fed + spread)
    corporate_rate::Float64 = 0.07        # Current corporate borrowing rate
    
    # Fiscal Stimulus (Phase 12: Fiscal Stimulus)
    stimulus_is_active::Bool = false          # Is discretionary stimulus active
    stimulus_months_active::Int = 0           # How long stimulus has been running
    ui_payments_this_month::Float64 = 0.0     # Base UI payments this period
    enhanced_ui_payments::Float64 = 0.0       # Enhanced UI bonus payments
    stimulus_tax_cuts::Float64 = 0.0          # Tax rebates this period
    stimulus_spending::Float64 = 0.0          # Infrastructure spending this period
    stimulus_transfers::Float64 = 0.0         # Safety net transfers this period
    stimulus_checks_paid::Float64 = 0.0       # Stimulus checks this period
    ppp_disbursed::Float64 = 0.0              # PPP grants this period
    ppp_forgiven::Float64 = 0.0               # PPP loans forgiven this period
    total_ui_paid::Float64 = 0.0              # Cumulative UI payments
    total_stimulus_cost::Float64 = 0.0        # Cumulative fiscal stimulus cost
    n_receiving_ui::Int = 0                   # Households receiving UI this period
    n_receiving_enhanced_ui::Int = 0          # Households receiving enhanced UI
    n_ppp_firms::Int = 0                      # Firms receiving PPP
end

#==============================================================================#
# Metrics Collection
#==============================================================================#

"""
    collect_metrics(economy::Economy, last_metrics::Union{StepMetrics, Nothing} = nothing) -> StepMetrics

Collect current economic metrics from the economy state.

# Arguments
- `economy::Economy`: The current economy state
- `last_metrics`: Metrics from previous period (for inflation calculation)

# Returns
A `StepMetrics` struct capturing current economic indicators.

# Inflation Calculation
Inflation is calculated as: (current_avg_price - last_avg_price) / last_avg_price
Returns 0.0 if no last_metrics provided or if last_avg_price was 0.

# GDP Calculation
GDP = total_consumption (Phase 1 simplification)
Future phases may add investment, government spending, net exports.
"""
function collect_metrics(
    economy::Economy, 
    last_metrics::Union{StepMetrics, Nothing} = nothing
)
    firms = economy.firms
    households = economy.households
    bank = economy.bank
    
    # Handle empty economy edge case
    if isempty(firms) || isempty(households)
        return StepMetrics(step = economy.step)
    end
    
    #==========================================================================
    # Output & Activity
    ==========================================================================#
    
    # Total consumption from households (goods + housing)
    # BUG 20 FIX: Include housing rent in consumption metric.
    # Housing is ~30% of household spending but was invisible in the metric.
    # In national accounts (PCE), rent is the largest consumption category.
    goods_consumption = sum((h.consumption for h in households); init=0.0)
    housing_consumption = economy.housing.landlord_income
    total_consumption = goods_consumption + housing_consumption
    
    # Total production = employees * productivity for all firms
    active_firms = filter(f -> f.is_active, firms)
    total_production = sum(
        (length(f.employees) * f.productivity for f in active_firms);
        init=0.0
    )
    
    # GDP = Total firm revenue (includes consumption, government, and inter-firm)
    # This is the actual economic activity
    gdp = sum(f.revenue for f in active_firms; init=0.0)
    
    #==========================================================================
    # Labor Market
    ==========================================================================#
    
    n_households = length(households)
    n_unemployed = count(h -> !h.employed, households)
    unemployment_rate = n_unemployed / n_households
    
    # Average wage among employed
    employed_households = filter(h -> h.employed, households)
    avg_wage = if isempty(employed_households)
        0.0
    else
        sum(h.wage for h in employed_households) / length(employed_households)
    end
    
    #==========================================================================
    # Prices & Inflation
    ==========================================================================#
    
    # Average price across ACTIVE firms only (inactive firms have stale prices)
    avg_price = isempty(active_firms) ? 1.0 : sum(f.price for f in active_firms) / length(active_firms)
    
    # Inflation vs last period
    inflation = if isnothing(last_metrics) || last_metrics.avg_price <= 0
        0.0
    else
        (avg_price - last_metrics.avg_price) / last_metrics.avg_price
    end
    
    #==========================================================================
    # Firm Health
    ==========================================================================#
    
    # Total inventory
    total_inventory = sum((f.inventory for f in firms); init=0.0)
    
    # Active firm count (firms with at least 1 employee or positive cash)
    active_firm_count = count(f -> length(f.employees) > 0 || f.cash > 0, firms)
    
    # Average profit margin: revenue-weighted average of (revenue - costs) / revenue
    # Revenue-weighting prevents tiny firms with near-zero revenue from producing
    # extreme outliers (e.g., a firm with revenue=0.01 and costs=33 gives -3299% margin,
    # which drags the unweighted average to absurd values like -3237%).
    firms_with_revenue = filter(f -> f.revenue > 0, active_firms)
    avg_profit_margin = if isempty(firms_with_revenue)
        0.0
    else
        total_rev = sum(f.revenue for f in firms_with_revenue)
        total_profit = sum(f.revenue - f.costs for f in firms_with_revenue)
        total_profit / max(total_rev, 1.0)
    end
    
    #==========================================================================
    # Financial
    ==========================================================================#
    
    # BUG 19 FIX: Use commercial bank loans, not central bank loans.
    # The central bank's loans_outstanding can go negative (net payments exceed new loans).
    # The commercial bank tracks the actual credit in the economy.
    bank_loans = economy.commercial_bank.loans_outstanding
    bad_debt = bank.bad_debt
    
    #==========================================================================
    # Government
    ==========================================================================#
    
    govt = economy.government
    government_spending = govt.spending
    government_revenue = govt.tax_revenue
    government_debt = govt.debt
    
    #==========================================================================
    # NEW: Diagnostic Metrics
    ==========================================================================#
    
    # Average productivity
    avg_productivity = if isempty(active_firms)
        1.0
    else
        sum(f.productivity for f in active_firms) / length(active_firms)
    end
    
    # Average capacity utilization
    avg_capacity_utilization = if isempty(active_firms)
        0.0
    else
        sum(f.capacity_utilization for f in active_firms) / length(active_firms)
    end
    
    # Inventory in months of sales
    total_sales = sum(f.sales for f in active_firms; init=0.001)
    inventory_months = total_inventory / max(total_sales, 0.001)
    
    # Total dividends (estimated from profits * base dividend rate)
    # Note: actual dividend rate is 0.20 with dynamic reductions in step.jl.
    # This metric uses the base rate as an approximation.
    # BUG 35 FIX: Was using 0.5 (50%), but actual dividend_rate is 0.20 (20%).
    total_dividends = sum(max(0.0, f.profit) * 0.20 for f in active_firms; init=0.0)
    
    # Average markup
    avg_markup = if isempty(active_firms)
        0.20
    else
        sum(f.markup for f in active_firms) / length(active_firms)
    end
    
    # Total firm cash
    total_firm_cash = sum(f.cash for f in active_firms; init=0.0)
    
    # Total household wealth
    total_household_wealth = sum(h.wealth for h in households; init=0.0)
    
    # Consumption rate: PCE / Disposable Personal Income
    # BUG 25 FIX: h.income is now disposable after tax AND rent.
    # To compute the standard PCE/DPI ratio (where DPI = income - tax, before rent):
    #   DPI = sum(h.income) + total_rent = (wages - tax - rent) + rent = wages - tax
    # PCE = goods_consumption + housing_consumption
    # consumption_rate = PCE / DPI
    total_disposable_income = sum(h.income for h in households; init=0.001) + housing_consumption
    consumption_rate = total_consumption / max(total_disposable_income, 0.001)
    
    #==========================================================================
    # Housing Sector
    ==========================================================================#
    
    housing = economy.housing
    housing_rent = housing.current_rent
    housing_vacancy = housing.vacancy_rate
    housing_rent_growth = housing.rent_growth_rate
    landlord_profit = housing.landlord_profit
    
    #==========================================================================
    # Sector Breakdown
    ==========================================================================#
    
    private_firm_count = count(f -> f.sector == :private && f.is_active, firms)
    nonprofit_firm_count = count(f -> f.sector == :nonprofit && f.is_active, firms)
    government_firm_count = count(f -> f.sector == :government && f.is_active, firms)
    religious_firm_count = count(f -> f.sector == :religious && f.is_active, firms)
    
    private_employment = sum(length(f.employees) for f in firms if f.sector == :private && f.is_active; init=0)
    nonprofit_employment = sum(length(f.employees) for f in firms if f.sector == :nonprofit && f.is_active; init=0)
    government_employment = sum(length(f.employees) for f in firms if f.sector == :government && f.is_active; init=0)
    religious_employment = sum(length(f.employees) for f in firms if f.sector == :religious && f.is_active; init=0)
    
    # Additional sector breakdown
    contractor_firm_count = count(f -> f.sector == :contractor && f.is_active, firms)
    self_employed_count = count(f -> f.sector == :self_employed && f.is_active, firms)
    contractor_employment = sum(length(f.employees) for f in firms if f.sector == :contractor && f.is_active; init=0)
    self_employed_employment = sum(length(f.employees) for f in firms if f.sector == :self_employed && f.is_active; init=0)
    
    # Government spending flow
    gf = economy.govt_spending_flow
    govt_flow_direct_payroll = gf.direct_payroll
    govt_flow_grants = gf.grants
    govt_flow_contracts = gf.contracts
    govt_flow_transfers = gf.transfers
    
    #==========================================================================
    # Stock Market (Phase 6)
    ==========================================================================#
    sm = economy.stock_market
    stock_index = sm.price_index
    stock_pe_ratio = sm.pe_ratio
    stock_annual_return = sm.annual_return
    stock_monthly_return = sm.monthly_return
    stock_is_bubble = sm.is_in_bubble
    stock_is_crashing = sm.is_crashing
    stock_wealth_effect = sm.wealth_effect
    total_investment_wealth = sum(h.investment_wealth for h in households; init=0.0)
    
    #==========================================================================
    # Housing Market (Phase 7)
    ==========================================================================#
    hm = economy.housing_market
    home_price_index = hm.price_index
    home_price_to_income = hm.price_to_income
    home_annual_return = hm.annual_return
    home_monthly_return = hm.monthly_return
    home_is_bubble = hm.is_in_bubble
    home_is_crashing = hm.is_crashing
    home_wealth_effect = hm.wealth_effect
    homeownership_rate = hm.homeownership_rate
    avg_ltv = hm.avg_ltv
    total_home_equity = hm.total_home_equity
    total_mortgage_debt = hm.total_mortgage_debt
    foreclosures_this_month = hm.foreclosures_this_month
    total_foreclosures = hm.total_foreclosures
    
    #==========================================================================
    # Firm Debt & Insolvency (Phase 8)
    ==========================================================================#
    
    # Calculate total firm debt and debt-to-revenue ratios for private sector
    private_sector_firms = filter(f -> f.sector in (:private, :contractor, :self_employed), active_firms)
    
    total_firm_debt = sum(total_debt(f) for f in private_sector_firms; init=0.0)
    
    # Calculate average debt-to-revenue ratio (annualized)
    debt_to_revenue_ratios = Float64[]
    for f in private_sector_firms
        annual_revenue = f.revenue * 12  # Annualize monthly revenue
        if annual_revenue > 0
            ratio = total_debt(f) / annual_revenue
            push!(debt_to_revenue_ratios, ratio)
        end
    end
    avg_debt_to_revenue = isempty(debt_to_revenue_ratios) ? 0.0 : 
                          sum(debt_to_revenue_ratios) / length(debt_to_revenue_ratios)
    
    # Count firms in debt distress
    firms_in_distress = count(f -> f.months_debt_distress > 0, private_sector_firms)
    
    # Count insolvencies this period (firms newly marked as insolvent)
    insolvencies_this_month = count(f -> f.is_insolvent && f.is_active, private_sector_firms)
    
    # Cumulative insolvencies (inactive firms that were insolvent)
    total_insolvencies = count(f -> !f.is_active && f.is_insolvent, firms)
    
    # Debt defaults this month (tracked via bank bad debt increase)
    # Note: This is a cumulative value; for "this month" we'd need to track delta
    debt_defaults_this_month = 0.0  # Tracked in step.jl, passed here if needed
    
    #==========================================================================
    # Investment Tracking (Phase 9: Individual Investment Tracking)
    ==========================================================================#
    
    total_shares_held = sum(h.shares_held for h in households; init=0.0)
    total_cost_basis = sum(h.cost_basis for h in households; init=0.0)
    total_unrealized_gain = sum(h.unrealized_gain for h in households; init=0.0)
    n_shareholders = count(h -> h.shares_held > 0, households)
    
    # Calculate average unrealized gain by quintile
    q5_holders = filter(h -> h.wealth_quintile == 5 && h.shares_held > 0, households)
    q1_holders = filter(h -> h.wealth_quintile == 1 && h.shares_held > 0, households)
    
    avg_gain_q5 = if isempty(q5_holders)
        0.0
    else
        sum(h.unrealized_gain for h in q5_holders) / length(q5_holders)
    end
    
    avg_gain_q1 = if isempty(q1_holders)
        0.0
    else
        sum(h.unrealized_gain for h in q1_holders) / length(q1_holders)
    end
    
    # Percent of shareholders underwater (negative unrealized gain)
    shareholders = filter(h -> h.shares_held > 0, households)
    pct_underwater = if isempty(shareholders)
        0.0
    else
        count(h -> h.unrealized_gain < 0, shareholders) / length(shareholders)
    end
    
    #==========================================================================
    # Phase 10: Banking Sector Metrics
    ==========================================================================#
    
    banking_stats = banking_statistics(economy.banking_sector)
    banking_total_assets = banking_stats.total_assets
    banking_total_equity = banking_stats.total_equity
    banking_avg_capital_ratio = banking_stats.avg_capital_ratio
    banking_credit_multiplier = banking_stats.credit_multiplier
    banking_insolvent_count = banking_stats.insolvent_count
    banking_stressed_count = banking_stats.stressed_count
    banking_bad_debt_month = economy.banking_sector.total_bad_debt_this_period
    banking_cumulative_bad_debt = banking_stats.total_bad_debt
    
    #==========================================================================
    # Phase 11: Federal Reserve Metrics
    ==========================================================================#
    
    fed = economy.federal_reserve
    fed_stats = fed_statistics(fed)
    fed_funds_rate = fed_stats.fed_funds_rate
    fed_target_rate = fed_stats.target_rate
    fed_balance_sheet = fed_stats.balance_sheet
    fed_is_crisis_mode = fed_stats.is_crisis_mode
    fed_is_qe_active = fed_stats.is_qe_active
    fed_qe_purchases = fed_stats.qe_purchases_this_month
    fed_cumulative_qe = fed_stats.cumulative_qe_purchases
    fed_bank_bailout_cost = fed_stats.total_bank_bailout_cost
    fed_homeowner_bailout_cost = fed_stats.total_homeowner_bailout_cost
    fed_banks_bailed_out = fed_stats.banks_bailed_out
    fed_homeowners_helped = fed_stats.homeowners_helped
    fed_reo_units = fed_stats.reo_units
    
    # Calculate current rates (Fed rate + spreads)
    # Using default params for spread calculation
    mortgage_rate = fed.fed_funds_rate + 0.015  # +1.5% spread
    corporate_rate = fed.fed_funds_rate + 0.02  # +2% spread
    
    #==========================================================================
    # Phase 12: Fiscal Stimulus Metrics
    ==========================================================================#
    
    stimulus = economy.stimulus_state
    
    stimulus_is_active = stimulus.is_active
    stimulus_months_active = stimulus.months_active
    
    # Count households receiving UI
    n_receiving_ui = count(h -> !h.employed && h.ui_weeks_claimed > 0 && 
                           h.ui_weeks_claimed <= 26, households)
    n_receiving_enhanced_ui = count(h -> !h.employed && stimulus.enhanced_ui_active && 
                                    h.ui_weeks_claimed > 0, households)
    
    # Count PPP firms
    n_ppp_firms = length(stimulus.ppp_firms_enrolled)
    
    # Cumulative totals
    total_ui_paid = stimulus.total_ui_paid + stimulus.total_enhanced_ui_paid
    total_stimulus_cost = stimulus.total_tax_cuts_paid + stimulus.total_infrastructure_spent + 
                          stimulus.total_transfers_paid + stimulus.total_stimulus_checks_paid +
                          stimulus.total_ppp_disbursed + total_ui_paid
    
    return StepMetrics(
        step = economy.step,
        gdp = gdp,
        total_consumption = total_consumption,
        total_production = total_production,
        unemployment_rate = unemployment_rate,
        avg_wage = avg_wage,
        avg_price = avg_price,
        inflation = inflation,
        avg_profit_margin = avg_profit_margin,
        total_inventory = total_inventory,
        active_firm_count = active_firm_count,
        bank_loans = bank_loans,
        bad_debt = bad_debt,
        government_spending = government_spending,
        government_revenue = government_revenue,
        government_debt = government_debt,
        avg_productivity = avg_productivity,
        avg_capacity_utilization = avg_capacity_utilization,
        inventory_months = inventory_months,
        total_dividends = total_dividends,
        avg_markup = avg_markup,
        total_firm_cash = total_firm_cash,
        total_household_wealth = total_household_wealth,
        consumption_rate = consumption_rate,
        housing_rent = housing_rent,
        housing_vacancy = housing_vacancy,
        housing_rent_growth = housing_rent_growth,
        landlord_profit = landlord_profit,
        private_firm_count = private_firm_count,
        nonprofit_firm_count = nonprofit_firm_count,
        government_firm_count = government_firm_count,
        religious_firm_count = religious_firm_count,
        private_employment = private_employment,
        nonprofit_employment = nonprofit_employment,
        government_employment = government_employment,
        religious_employment = religious_employment,
        contractor_firm_count = contractor_firm_count,
        self_employed_count = self_employed_count,
        contractor_employment = contractor_employment,
        self_employed_employment = self_employed_employment,
        govt_flow_direct_payroll = govt_flow_direct_payroll,
        govt_flow_grants = govt_flow_grants,
        govt_flow_contracts = govt_flow_contracts,
        govt_flow_transfers = govt_flow_transfers,
        stock_index = stock_index,
        stock_pe_ratio = stock_pe_ratio,
        stock_annual_return = stock_annual_return,
        stock_monthly_return = stock_monthly_return,
        stock_is_bubble = stock_is_bubble,
        stock_is_crashing = stock_is_crashing,
        stock_wealth_effect = stock_wealth_effect,
        total_investment_wealth = total_investment_wealth,
        home_price_index = home_price_index,
        home_price_to_income = home_price_to_income,
        home_annual_return = home_annual_return,
        home_monthly_return = home_monthly_return,
        home_is_bubble = home_is_bubble,
        home_is_crashing = home_is_crashing,
        home_wealth_effect = home_wealth_effect,
        homeownership_rate = homeownership_rate,
        avg_ltv = avg_ltv,
        total_home_equity = total_home_equity,
        total_mortgage_debt = total_mortgage_debt,
        foreclosures_this_month = foreclosures_this_month,
        total_foreclosures = total_foreclosures,
        total_firm_debt = total_firm_debt,
        avg_debt_to_revenue = avg_debt_to_revenue,
        firms_in_distress = firms_in_distress,
        insolvencies_this_month = insolvencies_this_month,
        total_insolvencies = total_insolvencies,
        debt_defaults_this_month = debt_defaults_this_month,
        # Phase 9: Investment Tracking
        total_shares_held = total_shares_held,
        total_cost_basis = total_cost_basis,
        total_unrealized_gain = total_unrealized_gain,
        n_shareholders = n_shareholders,
        avg_gain_q5 = avg_gain_q5,
        avg_gain_q1 = avg_gain_q1,
        pct_underwater = pct_underwater,
        # Phase 10: Banking Sector
        banking_total_assets = banking_total_assets,
        banking_total_equity = banking_total_equity,
        banking_avg_capital_ratio = banking_avg_capital_ratio,
        banking_credit_multiplier = banking_credit_multiplier,
        banking_insolvent_count = banking_insolvent_count,
        banking_stressed_count = banking_stressed_count,
        banking_bad_debt_month = banking_bad_debt_month,
        banking_cumulative_bad_debt = banking_cumulative_bad_debt,
        # Phase 11: Federal Reserve
        fed_funds_rate = fed_funds_rate,
        fed_target_rate = fed_target_rate,
        fed_balance_sheet = fed_balance_sheet,
        fed_is_crisis_mode = fed_is_crisis_mode,
        fed_is_qe_active = fed_is_qe_active,
        fed_qe_purchases = fed_qe_purchases,
        fed_cumulative_qe = fed_cumulative_qe,
        fed_bank_bailout_cost = fed_bank_bailout_cost,
        fed_homeowner_bailout_cost = fed_homeowner_bailout_cost,
        fed_banks_bailed_out = fed_banks_bailed_out,
        fed_homeowners_helped = fed_homeowners_helped,
        fed_reo_units = fed_reo_units,
        mortgage_rate = mortgage_rate,
        corporate_rate = corporate_rate,
        # Phase 12: Fiscal Stimulus
        stimulus_is_active = stimulus_is_active,
        stimulus_months_active = stimulus_months_active,
        ui_payments_this_month = 0.0,  # Set in step.jl, passed via last_metrics if needed
        enhanced_ui_payments = 0.0,    # Set in step.jl
        stimulus_tax_cuts = 0.0,       # Set in step.jl
        stimulus_spending = 0.0,       # Set in step.jl
        stimulus_transfers = 0.0,      # Set in step.jl
        stimulus_checks_paid = 0.0,    # Set in step.jl
        ppp_disbursed = 0.0,           # Set in step.jl
        ppp_forgiven = 0.0,            # Set in step.jl
        total_ui_paid = total_ui_paid,
        total_stimulus_cost = total_stimulus_cost,
        n_receiving_ui = n_receiving_ui,
        n_receiving_enhanced_ui = n_receiving_enhanced_ui,
        n_ppp_firms = n_ppp_firms
    )
end

#==============================================================================#
# Validation Functions
#==============================================================================#

"""
    validate_metrics(metrics::StepMetrics) -> Bool

Check if metrics are reasonable (no NaN, no Inf, within expected bounds).

# Returns
- `true` if all metrics are valid
- `false` if any metric is NaN, Inf, or clearly unreasonable
"""
function validate_metrics(metrics::StepMetrics)
    # Check for NaN
    if any(isnan, [
        metrics.gdp, metrics.total_consumption, metrics.total_production,
        metrics.unemployment_rate, metrics.avg_wage, metrics.avg_price,
        metrics.inflation, metrics.avg_profit_margin, metrics.total_inventory,
        metrics.bank_loans, metrics.bad_debt
    ])
        return false
    end
    
    # Check for Inf
    if any(isinf, [
        metrics.gdp, metrics.total_consumption, metrics.total_production,
        metrics.unemployment_rate, metrics.avg_wage, metrics.avg_price,
        metrics.inflation, metrics.avg_profit_margin, metrics.total_inventory,
        metrics.bank_loans, metrics.bad_debt
    ])
        return false
    end
    
    # Check basic bounds
    if metrics.unemployment_rate < 0.0 || metrics.unemployment_rate > 1.0
        return false
    end
    
    if metrics.gdp < 0.0
        return false
    end
    
    if metrics.active_firm_count < 0
        return false
    end
    
    return true
end

"""
    is_economy_stable(metrics::StepMetrics) -> Bool

Check if the economy is in a reasonably stable state.

# Stability Criteria
- Unemployment rate < 50% (not total collapse)
- GDP > 0 (some economic activity)
- At least 1 active firm
- No extreme inflation (|inflation| < 50% per period)
"""
function is_economy_stable(metrics::StepMetrics)
    # Check unemployment isn't total collapse
    if metrics.unemployment_rate > 0.50
        return false
    end
    
    # Check there's some economic activity
    if metrics.gdp <= 0
        return false
    end
    
    # Check we have firms
    if metrics.active_firm_count < 1
        return false
    end
    
    # Check for hyperinflation or deflation spiral
    if abs(metrics.inflation) > 0.50
        return false
    end
    
    return true
end

#==============================================================================#
# Summary Statistics
#==============================================================================#

"""
    summarize_history(history::Vector{StepMetrics}) -> NamedTuple

Calculate summary statistics across simulation history.

# Returns NamedTuple with:
- `n_steps::Int`: Number of steps
- `avg_unemployment::Float64`: Mean unemployment rate
- `avg_inflation::Float64`: Mean inflation rate
- `gdp_growth::Float64`: Overall GDP growth (end vs start)
- `max_unemployment::Float64`: Peak unemployment
- `min_gdp::Float64`: Minimum GDP reached
- `total_bad_debt::Float64`: Final bad debt
"""
function summarize_history(history::Vector{StepMetrics})
    if isempty(history)
        return (
            n_steps = 0,
            avg_unemployment = 0.0,
            avg_inflation = 0.0,
            gdp_growth = 0.0,
            max_unemployment = 0.0,
            min_gdp = 0.0,
            total_bad_debt = 0.0
        )
    end
    
    n = length(history)
    
    avg_unemployment = sum(m.unemployment_rate for m in history) / n
    avg_inflation = sum(m.inflation for m in history) / n
    
    start_gdp = history[1].gdp
    end_gdp = history[end].gdp
    gdp_growth = start_gdp > 0 ? (end_gdp - start_gdp) / start_gdp : 0.0
    
    max_unemployment = maximum(m.unemployment_rate for m in history)
    min_gdp = minimum(m.gdp for m in history)
    total_bad_debt = history[end].bad_debt
    
    return (
        n_steps = n,
        avg_unemployment = avg_unemployment,
        avg_inflation = avg_inflation,
        gdp_growth = gdp_growth,
        max_unemployment = max_unemployment,
        min_gdp = min_gdp,
        total_bad_debt = total_bad_debt
    )
end
