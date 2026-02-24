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
    unemployment_rate_u3::Float64 = 0.0    # unemployed / (employed + unemployed) — official rate
    unemployment_rate_u6::Float64 = 0.0    # (unemployed + discouraged) / (employed + unemployed + discouraged)
    labor_force_participation::Float64 = 0.0  # (employed + unemployed) / total working-age
    n_caregivers::Int = 0
    n_discouraged::Int = 0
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

    # Firm composition churn diagnostics (Phase 7 Step 1)
    firm_churn_active_before::Int = 0
    firm_churn_active_after::Int = 0
    firm_churn_entries_total::Int = 0
    firm_churn_exits_total::Int = 0
    firm_churn_net_change::Int = 0
    firm_churn_entry_attempts_total::Int = 0
    firm_churn_entry_attempts_private::Int = 0
    firm_churn_entry_attempts_contractor::Int = 0
    firm_churn_entry_attempts_nonprofit::Int = 0
    firm_churn_entry_attempts_government::Int = 0
    firm_churn_entry_attempts_religious::Int = 0
    firm_churn_entry_attempts_self_employed::Int = 0
    firm_churn_entries_private::Int = 0
    firm_churn_entries_contractor::Int = 0
    firm_churn_entries_nonprofit::Int = 0
    firm_churn_entries_government::Int = 0
    firm_churn_entries_religious::Int = 0
    firm_churn_entries_self_employed::Int = 0
    firm_churn_exits_private::Int = 0
    firm_churn_exits_contractor::Int = 0
    firm_churn_exits_nonprofit::Int = 0
    firm_churn_exits_government::Int = 0
    firm_churn_exits_religious::Int = 0
    firm_churn_exits_self_employed::Int = 0
    firm_churn_active_before_private::Int = 0
    firm_churn_active_before_contractor::Int = 0
    firm_churn_active_before_nonprofit::Int = 0
    firm_churn_active_before_government::Int = 0
    firm_churn_active_before_religious::Int = 0
    firm_churn_active_before_self_employed::Int = 0
    firm_churn_active_after_private::Int = 0
    firm_churn_active_after_contractor::Int = 0
    firm_churn_active_after_nonprofit::Int = 0
    firm_churn_active_after_government::Int = 0
    firm_churn_active_after_religious::Int = 0
    firm_churn_active_after_self_employed::Int = 0
    firm_churn_age_before_0_12::Int = 0
    firm_churn_age_before_13_60::Int = 0
    firm_churn_age_before_61_plus::Int = 0
    firm_churn_age_after_0_12::Int = 0
    firm_churn_age_after_13_60::Int = 0
    firm_churn_age_after_61_plus::Int = 0
    firm_churn_age_exits_0_12::Int = 0
    firm_churn_age_exits_13_60::Int = 0
    firm_churn_age_exits_61_plus::Int = 0
    firm_churn_age_survival_0_12::Float64 = 1.0
    firm_churn_age_survival_13_60::Float64 = 1.0
    firm_churn_age_survival_61_plus::Float64 = 1.0
    firm_churn_age_share_after_0_12::Float64 = 0.0
    firm_churn_age_share_after_13_60::Float64 = 0.0
    firm_churn_age_share_after_61_plus::Float64 = 0.0
    firm_churn_reconcile_total_stock_flow_residual::Int = 0
    firm_churn_reconcile_entry_attempts_total_residual::Int = 0
    firm_churn_reconcile_entries_total_residual::Int = 0
    firm_churn_reconcile_exits_total_residual::Int = 0
    firm_churn_reconcile_sector_before_total_residual::Int = 0
    firm_churn_reconcile_sector_after_total_residual::Int = 0
    firm_churn_reconcile_sector_exits_total_residual::Int = 0
    firm_churn_reconcile_sector_flow_private_residual::Int = 0
    firm_churn_reconcile_sector_flow_contractor_residual::Int = 0
    firm_churn_reconcile_sector_flow_nonprofit_residual::Int = 0
    firm_churn_reconcile_sector_flow_government_residual::Int = 0
    firm_churn_reconcile_sector_flow_religious_residual::Int = 0
    firm_churn_reconcile_sector_flow_self_employed_residual::Int = 0
    firm_churn_reconcile_age_before_total_residual::Int = 0
    firm_churn_reconcile_age_after_total_residual::Int = 0
    firm_churn_reconcile_age_exits_total_residual::Int = 0
    firm_churn_reconcile_pass::Bool = true
    
    # Government spending flow
    govt_flow_direct_payroll::Float64 = 0.0
    govt_flow_grants::Float64 = 0.0
    govt_flow_contracts::Float64 = 0.0
    govt_flow_transfers::Float64 = 0.0
    govt_flow_channel_sum::Float64 = 0.0
    govt_flow_core_spending::Float64 = 0.0
    govt_flow_supplemental_contracts::Float64 = 0.0
    govt_flow_supplemental_ui_backstop::Float64 = 0.0
    govt_flow_supplemental_stimulus_spending::Float64 = 0.0
    govt_flow_supplemental_stimulus_tax_cuts::Float64 = 0.0
    govt_flow_supplemental_stimulus_transfers::Float64 = 0.0
    govt_flow_supplemental_stimulus_checks::Float64 = 0.0
    govt_flow_supplemental_ppp::Float64 = 0.0
    govt_flow_supplemental_firm_entry::Float64 = 0.0
    govt_flow_supplemental_total::Float64 = 0.0
    govt_flow_reconciled_total::Float64 = 0.0
    govt_flow_reconciliation_residual::Float64 = 0.0
    govt_flow_channel_sum_residual::Float64 = 0.0
    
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
    fed_balance_sheet::Float64 = 830000.0   # = old 4000 × 207.5 scale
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
    
    # Government Transfer Programs (EITC, SNAP, Medicaid)
    govt_transfer_eitc::Float64 = 0.0         # Monthly EITC spending
    govt_transfer_snap::Float64 = 0.0         # Monthly SNAP spending
    govt_transfer_medicaid::Float64 = 0.0     # Monthly Medicaid value
    govt_transfers_total::Float64 = 0.0       # Total transfers (EITC + SNAP + Medicaid + existing UI)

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
    
    # PERFORMANCE: Single pass over households for consumption, wage, unemployment, labor status
    goods_consumption = 0.0
    n_households = length(households)
    n_unemployed = 0
    _n_caregivers = 0
    _n_discouraged = 0
    _sum_wages = 0.0
    _n_employed = 0
    _total_hh_wealth = 0.0
    _total_inv_wealth = 0.0
    _total_shares = 0.0
    _total_cost_basis = 0.0
    _total_unrealized = 0.0
    _n_shareholders = 0
    for h in households
        goods_consumption += h.consumption
        if h.labor_status == :caregiver
            _n_caregivers += 1
        elseif h.labor_status == :discouraged
            _n_discouraged += 1
        elseif !h.employed
            n_unemployed += 1
        else
            _sum_wages += h.wage
            _n_employed += 1
        end
        _total_hh_wealth += h.wealth
        _total_inv_wealth += h.investment_wealth
        if h.shares_held > 0
            _total_shares += h.shares_held
            _total_cost_basis += h.cost_basis
            _total_unrealized += h.unrealized_gain
            _n_shareholders += 1
        end
    end
    
    housing_consumption = economy.housing.landlord_income
    total_consumption = goods_consumption + housing_consumption
    
    # PERFORMANCE: Single pass over firms for production, GDP, prices, inventory, profit margin, diagnostics
    # PERFORMANCE: No separate active_firms array needed — all computed in single pass
    total_production = 0.0
    gdp = 0.0
    _sum_price = 0.0
    _n_active = 0
    total_inventory = 0.0
    active_firm_count = 0
    _total_rev_positive = 0.0
    _total_profit_positive = 0.0
    _private_rev_positive = 0.0
    _private_profit_positive = 0.0
    _sum_productivity = 0.0
    _sum_capacity_util = 0.0
    _total_sales = 0.0
    _total_dividends = 0.0
    _sum_markup = 0.0
    _total_firm_cash = 0.0
    # Sector counts
    _private_count = 0; _nonprofit_count = 0; _government_count = 0; _religious_count = 0
    _contractor_count = 0; _self_employed_count = 0
    _private_emp = 0; _nonprofit_emp = 0; _government_emp = 0; _religious_emp = 0
    _contractor_emp = 0; _self_employed_emp = 0
    
    for f in firms
        total_inventory += f.inventory
        if length(f.employees) > 0 || f.cash > 0
            active_firm_count += 1
        end
        if f.is_active
            _n_active += 1
            _n_emp = length(f.employees)
            total_production += _n_emp * f.productivity
            gdp += f.revenue
            _sum_price += f.price
            _sum_productivity += f.productivity
            _sum_capacity_util += f.capacity_utilization
            _total_sales += f.sales
            _total_dividends += max(0.0, f.profit) * 0.20
            _sum_markup += f.markup
            _total_firm_cash += f.cash
            if f.revenue > 0
                _total_rev_positive += f.revenue
                _total_profit_positive += (f.revenue - f.costs)
            end
            # Private-sector only profit margin (non-private firms are mission-driven, not profit-driven)
            if f.sector in (:private, :contractor, :self_employed) && f.revenue > 0
                _private_rev_positive += f.revenue
                _private_profit_positive += (f.revenue - f.costs)
            end
            # Sector breakdown
            if f.sector == :private
                _private_count += 1; _private_emp += _n_emp
            elseif f.sector == :nonprofit
                _nonprofit_count += 1; _nonprofit_emp += _n_emp
            elseif f.sector == :government
                _government_count += 1; _government_emp += _n_emp
            elseif f.sector == :religious
                _religious_count += 1; _religious_emp += _n_emp
            elseif f.sector == :contractor
                _contractor_count += 1; _contractor_emp += _n_emp
            elseif f.sector == :self_employed
                _self_employed_count += 1; _self_employed_emp += _n_emp
            end
        end
    end
    
    # Backward-compatible unemployment_rate: non-employed (excluding caregivers) / non-caregiver population.
    # Caregivers are voluntary non-participants (stay-at-home parents) — they are NOT labor market slack.
    # Including them would inflate the rate from ~7% to ~14%, breaking all internal step function logic
    # (hiring caps, government spending, Fed decisions) that was calibrated for ~5-7%.
    n_labor_eligible = n_households - _n_caregivers
    n_not_employed_eligible = n_unemployed + _n_discouraged  # People who WANT to work
    unemployment_rate = n_labor_eligible > 0 ? n_not_employed_eligible / n_labor_eligible : 0.0
    
    # U-3: official unemployment = (unemployed + discouraged who are "recent") / labor force
    # In our model, the labor force = everyone except caregivers.
    # "Unemployed" in the BLS sense = not working AND actively seeking = 
    # anyone with labor_status :unemployed (plus those laid off this step).
    # 
    # Key insight: In the real world, U-3 excludes only "not in labor force" (caregivers, 
    # students, retired, etc). Discouraged workers ARE counted in U-6 but NOT U-3.
    # Our model's labor force = employed + unemployed (those actively seeking).
    # Discouraged = gave up seeking, NOT in labor force for U-3 purposes.
    labor_force = _n_employed + n_unemployed
    unemployment_rate_u3 = labor_force > 0 ? n_unemployed / labor_force : 0.0
    
    # U-6: broad unemployment = (unemployed + discouraged) / (labor force + discouraged)
    broad_labor_force = labor_force + _n_discouraged
    unemployment_rate_u6 = broad_labor_force > 0 ? (n_unemployed + _n_discouraged) / broad_labor_force : 0.0
    
    # LFPR: labor force participation rate = labor force / total working-age
    labor_force_participation = n_households > 0 ? labor_force / n_households : 0.0
    avg_wage = _n_employed > 0 ? _sum_wages / _n_employed : 0.0
    
    avg_price = _n_active > 0 ? _sum_price / _n_active : 1.0
    
    inflation = if isnothing(last_metrics) || last_metrics.avg_price <= 0
        0.0
    else
        (avg_price - last_metrics.avg_price) / last_metrics.avg_price
    end
    
    # Use private-sector only margin: non-private firms (govt, nonprofit, religious) are
    # mission-driven with synthetic revenue that doesn't cover costs by design (they're funded
    # by taxes/grants/donations, not markup). Including them drags margin to -30%, masking
    # the real private-sector margin of ~8-10%.
    avg_profit_margin = _private_rev_positive > 0 ? _private_profit_positive / _private_rev_positive : 0.0
    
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
    
    # Transfer program metrics
    govt_transfer_eitc = govt.monthly_eitc_spending
    govt_transfer_snap = govt.monthly_snap_spending
    govt_transfer_medicaid = govt.monthly_medicaid_spending
    
    #==========================================================================
    # NEW: Diagnostic Metrics
    ==========================================================================#
    
    # PERFORMANCE: All these were computed in the single-pass loops above
    avg_productivity = _n_active > 0 ? _sum_productivity / _n_active : 1.0
    avg_capacity_utilization = _n_active > 0 ? _sum_capacity_util / _n_active : 0.0
    inventory_months = total_inventory / max(_total_sales, 0.001)
    total_dividends = _total_dividends
    avg_markup = _n_active > 0 ? _sum_markup / _n_active : 0.20
    total_firm_cash = _total_firm_cash
    total_household_wealth = _total_hh_wealth
    
    # Consumption rate: PCE / DPI analog
    # BUG FIX: The consumption function (calculate_desired_consumption) includes
    # wealth draws: (1 - h.mpc) × h.wealth × 0.08 for employed, and consumption
    # smoothing draws for unemployed. These are spending from accumulated savings,
    # NOT current-period income, but they ARE included in h.consumption (and thus
    # in goods_consumption). Without accounting for wealth-based spending power,
    # consumption_rate > 100% (structural dissaving).
    #
    # We include estimated wealth draws in "effective disposable income" to produce
    # a meaningful ratio comparable to real-world PCE/DPI (~85-97%). The income-
    # weighted average MPC is ~0.75, so pure income-based goods consumption is ~75%
    # of post-rent income — giving a rate of ~80% without wealth draws. To reach
    # the real-world 85-97% range, we must account for wealth-based spending power.
    #
    # We scale the estimate by 0.35 because: (a) not all theoretical draws are
    # realized due to wealth constraints, rationing, and different unemployed
    # smoothing logic, (b) the income-weighted average MPC (~0.75) means pure
    # income-based consumption gives a rate of ~80%, and (c) only the portion
    # of wealth draws actually spent on goods should count. The 35% factor
    # produces rates in the 85-90% range, matching real-world PCE/DPI.
    _total_income = 0.0
    _total_wealth_draws = 0.0
    for h in households
        _total_income += h.income
        _total_wealth_draws += (1 - h.mpc) * max(h.wealth, 0.0) * 0.08
    end
    total_disposable_income = _total_income + housing_consumption + _total_wealth_draws * 0.35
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
    
    # PERFORMANCE: All sector counts computed in single-pass loop above
    private_firm_count = _private_count
    nonprofit_firm_count = _nonprofit_count
    government_firm_count = _government_count
    religious_firm_count = _religious_count
    private_employment = _private_emp
    nonprofit_employment = _nonprofit_emp
    government_employment = _government_emp
    religious_employment = _religious_emp
    contractor_firm_count = _contractor_count
    self_employed_count = _self_employed_count
    contractor_employment = _contractor_emp
    self_employed_employment = _self_employed_emp

    # Firm composition churn diagnostics (captured in run_firm_dynamics!)
    fdiag = economy.firm_composition_diagnostics
    
    # Government spending flow
    gf = economy.govt_spending_flow
    govt_flow_direct_payroll = gf.direct_payroll
    govt_flow_grants = gf.grants
    govt_flow_contracts = gf.contracts
    govt_flow_transfers = gf.transfers
    govt_flow_channel_sum = (
        govt_flow_direct_payroll +
        govt_flow_grants +
        govt_flow_contracts +
        govt_flow_transfers
    )
    # Core fiscal envelope is finalized at the end of Phase 9a and tracked as gf.total.
    # Channel fields may drift from this envelope later due within-step reallocations.
    govt_flow_core_spending = gf.total
    govt_flow_supplemental_contracts = gf.supplemental_contracts
    govt_flow_supplemental_ui_backstop = gf.supplemental_ui_backstop
    govt_flow_supplemental_stimulus_spending = gf.supplemental_stimulus_spending
    govt_flow_supplemental_stimulus_tax_cuts = gf.supplemental_stimulus_tax_cuts
    govt_flow_supplemental_stimulus_transfers = gf.supplemental_stimulus_transfers
    govt_flow_supplemental_stimulus_checks = gf.supplemental_stimulus_checks
    govt_flow_supplemental_ppp = gf.supplemental_ppp
    govt_flow_supplemental_firm_entry = gf.supplemental_firm_entry
    govt_flow_supplemental_total = (
        govt_flow_supplemental_contracts +
        govt_flow_supplemental_ui_backstop +
        govt_flow_supplemental_stimulus_spending +
        govt_flow_supplemental_stimulus_tax_cuts +
        govt_flow_supplemental_stimulus_transfers +
        govt_flow_supplemental_stimulus_checks +
        govt_flow_supplemental_ppp +
        govt_flow_supplemental_firm_entry
    )
    govt_flow_reconciled_total = govt_flow_core_spending + govt_flow_supplemental_total
    govt_flow_reconciliation_residual = government_spending - govt_flow_reconciled_total
    govt_flow_channel_sum_residual = govt_flow_channel_sum - govt_flow_core_spending
    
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
    # PERFORMANCE: Use pre-computed value from single-pass loop
    total_investment_wealth = _total_inv_wealth
    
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
    
    # PERFORMANCE: Single pass for firm debt metrics instead of multiple filter+sum+count
    total_firm_debt = 0.0
    _sum_debt_ratios = 0.0
    _n_debt_ratios = 0
    firms_in_distress = 0
    insolvencies_this_month = 0
    total_insolvencies = 0
    for f in firms
        if f.is_active && f.sector in (:private, :contractor, :self_employed)
            fd = total_debt(f)
            total_firm_debt += fd
            annual_revenue = f.revenue * 12
            if annual_revenue > 0
                _sum_debt_ratios += fd / annual_revenue
                _n_debt_ratios += 1
            end
            if f.months_debt_distress > 0
                firms_in_distress += 1
            end
            if f.is_insolvent
                insolvencies_this_month += 1
            end
        end
        if !f.is_active && f.is_insolvent
            total_insolvencies += 1
        end
    end
    avg_debt_to_revenue = _n_debt_ratios > 0 ? _sum_debt_ratios / _n_debt_ratios : 0.0
    
    # Debt defaults this month (tracked via bank bad debt increase)
    # Note: This is a cumulative value; for "this month" we'd need to track delta
    debt_defaults_this_month = 0.0  # Tracked in step.jl, passed here if needed
    
    #==========================================================================
    # Investment Tracking (Phase 9: Individual Investment Tracking)
    ==========================================================================#
    
    # PERFORMANCE: Use values from single-pass household loop + one more pass for quintile detail
    total_shares_held = _total_shares
    total_cost_basis = _total_cost_basis
    total_unrealized_gain = _total_unrealized
    n_shareholders = _n_shareholders
    
    # Calculate average unrealized gain by quintile and underwater count in one pass
    _sum_gain_q5 = 0.0; _n_q5 = 0
    _sum_gain_q1 = 0.0; _n_q1 = 0
    _n_underwater = 0
    for h in households
        if h.shares_held > 0
            if h.wealth_quintile == 5
                _sum_gain_q5 += h.unrealized_gain; _n_q5 += 1
            elseif h.wealth_quintile == 1
                _sum_gain_q1 += h.unrealized_gain; _n_q1 += 1
            end
            if h.unrealized_gain < 0
                _n_underwater += 1
            end
        end
    end
    avg_gain_q5 = _n_q5 > 0 ? _sum_gain_q5 / _n_q5 : 0.0
    avg_gain_q1 = _n_q1 > 0 ? _sum_gain_q1 / _n_q1 : 0.0
    pct_underwater = _n_shareholders > 0 ? _n_underwater / _n_shareholders : 0.0
    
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
    
    # PERFORMANCE: Count UI recipients in one pass
    n_receiving_ui = 0
    n_receiving_enhanced_ui = 0
    for h in households
        if !h.employed && h.ui_weeks_claimed > 0
            if h.ui_weeks_claimed <= 26
                n_receiving_ui += 1
            end
            if stimulus.enhanced_ui_active
                n_receiving_enhanced_ui += 1
            end
        end
    end
    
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
        unemployment_rate_u3 = unemployment_rate_u3,
        unemployment_rate_u6 = unemployment_rate_u6,
        labor_force_participation = labor_force_participation,
        n_caregivers = _n_caregivers,
        n_discouraged = _n_discouraged,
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
        # Transfer programs
        govt_transfer_eitc = govt_transfer_eitc,
        govt_transfer_snap = govt_transfer_snap,
        govt_transfer_medicaid = govt_transfer_medicaid,
        govt_transfers_total = govt_transfer_eitc + govt_transfer_snap + govt_transfer_medicaid,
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
        firm_churn_active_before = fdiag.active_firms_before,
        firm_churn_active_after = fdiag.active_firms_after,
        firm_churn_entries_total = fdiag.firms_entered_total,
        firm_churn_exits_total = fdiag.firms_exited_total,
        firm_churn_net_change = fdiag.net_firm_change,
        firm_churn_entry_attempts_total = fdiag.entry_attempts_total,
        firm_churn_entry_attempts_private = fdiag.entry_attempts_private,
        firm_churn_entry_attempts_contractor = fdiag.entry_attempts_contractor,
        firm_churn_entry_attempts_nonprofit = fdiag.entry_attempts_nonprofit,
        firm_churn_entry_attempts_government = fdiag.entry_attempts_government,
        firm_churn_entry_attempts_religious = fdiag.entry_attempts_religious,
        firm_churn_entry_attempts_self_employed = fdiag.entry_attempts_self_employed,
        firm_churn_entries_private = fdiag.entries_private,
        firm_churn_entries_contractor = fdiag.entries_contractor,
        firm_churn_entries_nonprofit = fdiag.entries_nonprofit,
        firm_churn_entries_government = fdiag.entries_government,
        firm_churn_entries_religious = fdiag.entries_religious,
        firm_churn_entries_self_employed = fdiag.entries_self_employed,
        firm_churn_exits_private = fdiag.exits_private,
        firm_churn_exits_contractor = fdiag.exits_contractor,
        firm_churn_exits_nonprofit = fdiag.exits_nonprofit,
        firm_churn_exits_government = fdiag.exits_government,
        firm_churn_exits_religious = fdiag.exits_religious,
        firm_churn_exits_self_employed = fdiag.exits_self_employed,
        firm_churn_active_before_private = fdiag.active_before_private,
        firm_churn_active_before_contractor = fdiag.active_before_contractor,
        firm_churn_active_before_nonprofit = fdiag.active_before_nonprofit,
        firm_churn_active_before_government = fdiag.active_before_government,
        firm_churn_active_before_religious = fdiag.active_before_religious,
        firm_churn_active_before_self_employed = fdiag.active_before_self_employed,
        firm_churn_active_after_private = fdiag.active_after_private,
        firm_churn_active_after_contractor = fdiag.active_after_contractor,
        firm_churn_active_after_nonprofit = fdiag.active_after_nonprofit,
        firm_churn_active_after_government = fdiag.active_after_government,
        firm_churn_active_after_religious = fdiag.active_after_religious,
        firm_churn_active_after_self_employed = fdiag.active_after_self_employed,
        firm_churn_age_before_0_12 = fdiag.age_bucket_before_0_12,
        firm_churn_age_before_13_60 = fdiag.age_bucket_before_13_60,
        firm_churn_age_before_61_plus = fdiag.age_bucket_before_61_plus,
        firm_churn_age_after_0_12 = fdiag.age_bucket_after_0_12,
        firm_churn_age_after_13_60 = fdiag.age_bucket_after_13_60,
        firm_churn_age_after_61_plus = fdiag.age_bucket_after_61_plus,
        firm_churn_age_exits_0_12 = fdiag.age_bucket_exits_0_12,
        firm_churn_age_exits_13_60 = fdiag.age_bucket_exits_13_60,
        firm_churn_age_exits_61_plus = fdiag.age_bucket_exits_61_plus,
        firm_churn_age_survival_0_12 = fdiag.age_bucket_survival_0_12,
        firm_churn_age_survival_13_60 = fdiag.age_bucket_survival_13_60,
        firm_churn_age_survival_61_plus = fdiag.age_bucket_survival_61_plus,
        firm_churn_age_share_after_0_12 = fdiag.age_bucket_share_after_0_12,
        firm_churn_age_share_after_13_60 = fdiag.age_bucket_share_after_13_60,
        firm_churn_age_share_after_61_plus = fdiag.age_bucket_share_after_61_plus,
        firm_churn_reconcile_total_stock_flow_residual = fdiag.reconcile_total_stock_flow_residual,
        firm_churn_reconcile_entry_attempts_total_residual = fdiag.reconcile_entry_attempts_total_residual,
        firm_churn_reconcile_entries_total_residual = fdiag.reconcile_entries_total_residual,
        firm_churn_reconcile_exits_total_residual = fdiag.reconcile_exits_total_residual,
        firm_churn_reconcile_sector_before_total_residual = fdiag.reconcile_sector_before_total_residual,
        firm_churn_reconcile_sector_after_total_residual = fdiag.reconcile_sector_after_total_residual,
        firm_churn_reconcile_sector_exits_total_residual = fdiag.reconcile_sector_exits_total_residual,
        firm_churn_reconcile_sector_flow_private_residual = fdiag.reconcile_sector_flow_private_residual,
        firm_churn_reconcile_sector_flow_contractor_residual = fdiag.reconcile_sector_flow_contractor_residual,
        firm_churn_reconcile_sector_flow_nonprofit_residual = fdiag.reconcile_sector_flow_nonprofit_residual,
        firm_churn_reconcile_sector_flow_government_residual = fdiag.reconcile_sector_flow_government_residual,
        firm_churn_reconcile_sector_flow_religious_residual = fdiag.reconcile_sector_flow_religious_residual,
        firm_churn_reconcile_sector_flow_self_employed_residual = fdiag.reconcile_sector_flow_self_employed_residual,
        firm_churn_reconcile_age_before_total_residual = fdiag.reconcile_age_before_total_residual,
        firm_churn_reconcile_age_after_total_residual = fdiag.reconcile_age_after_total_residual,
        firm_churn_reconcile_age_exits_total_residual = fdiag.reconcile_age_exits_total_residual,
        firm_churn_reconcile_pass = fdiag.reconcile_pass,
        govt_flow_direct_payroll = govt_flow_direct_payroll,
        govt_flow_grants = govt_flow_grants,
        govt_flow_contracts = govt_flow_contracts,
        govt_flow_transfers = govt_flow_transfers,
        govt_flow_channel_sum = govt_flow_channel_sum,
        govt_flow_core_spending = govt_flow_core_spending,
        govt_flow_supplemental_contracts = govt_flow_supplemental_contracts,
        govt_flow_supplemental_ui_backstop = govt_flow_supplemental_ui_backstop,
        govt_flow_supplemental_stimulus_spending = govt_flow_supplemental_stimulus_spending,
        govt_flow_supplemental_stimulus_tax_cuts = govt_flow_supplemental_stimulus_tax_cuts,
        govt_flow_supplemental_stimulus_transfers = govt_flow_supplemental_stimulus_transfers,
        govt_flow_supplemental_stimulus_checks = govt_flow_supplemental_stimulus_checks,
        govt_flow_supplemental_ppp = govt_flow_supplemental_ppp,
        govt_flow_supplemental_firm_entry = govt_flow_supplemental_firm_entry,
        govt_flow_supplemental_total = govt_flow_supplemental_total,
        govt_flow_reconciled_total = govt_flow_reconciled_total,
        govt_flow_reconciliation_residual = govt_flow_reconciliation_residual,
        govt_flow_channel_sum_residual = govt_flow_channel_sum_residual,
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

    if !metrics.firm_churn_reconcile_pass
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
