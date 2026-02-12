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

    # Per-sector metrics (Phase B — populated when sectors enabled)
    sector_names::Vector{Symbol} = Symbol[]              # Sector names in order
    sector_unemployment::Vector{Float64} = Float64[]     # Unemployment rate per sector
    sector_avg_wage::Vector{Float64} = Float64[]         # Average wage per sector
    sector_avg_productivity::Vector{Float64} = Float64[] # Avg productivity per sector
    sector_firm_count::Vector{Int} = Int[]               # Active firms per sector
    sector_employment::Vector{Int} = Int[]               # Total employed per sector

    # AI adoption metrics (Phase B2 — populated when AI adoption enabled)
    avg_ai_adoption::Float64 = 0.0                       # Economy-wide average AI adoption level
    sector_ai_adoption::Vector{Float64} = Float64[]      # Per-sector average adoption
    total_ai_capital::Float64 = 0.0                      # Total AI-specific capital stock
    ai_displaced_workers::Int = 0                        # Workers displaced by AI this period (approx)

    # Public ownership metrics (Phase B3 — populated when any public firms exist)
    public_firm_count::Int = 0                           # Number of publicly owned firms
    public_firm_employment::Int = 0                      # Workers at public firms
    avg_hours_per_worker::Float64 = 1.0                  # Economy-wide average hours
    public_firm_hours::Float64 = 1.0                     # Average hours at public firms
    leisure_index::Float64 = 0.0                         # (1 - avg_hours) for employed workers

    # Tax decomposition metrics (Phase B4)
    income_tax_revenue::Float64 = 0.0       # Income/payroll tax on wages
    corporate_tax_revenue::Float64 = 0.0    # Corporate tax on profits
    total_tax_base::Float64 = 0.0           # Total taxable income + profits
    labor_share_of_gdp::Float64 = 0.0       # Total wages / GDP
    ubi_monthly_cost::Float64 = 0.0         # What UBI would cost (if active)
    ubi_funding_gap::Float64 = 0.0          # UBI cost - available tax revenue
    required_corp_tax_rate::Float64 = 0.0   # Corp tax rate needed to fund UBI from profits alone
    debt_to_gdp::Float64 = 0.0             # Government debt / annual GDP

    # Wage distribution metrics (Phase B5)
    gini_coefficient::Float64 = 0.0         # Income Gini (0 = perfect equality, 1 = perfect inequality)
    wage_p90_p10::Float64 = 1.0             # 90th/10th percentile wage ratio
    median_income::Float64 = 0.0            # Median household income
    bottom_quintile_income::Float64 = 0.0   # Average income of bottom 20%
    top_quintile_income::Float64 = 0.0      # Average income of top 20%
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
    total_dividends = sum(max(0.0, f.profit) * 0.20 for f in active_firms if f.owner != :public; init=0.0)
    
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
    # Per-Sector Metrics (Phase B)
    ==========================================================================#

    s_names = Symbol[]
    s_unemployment = Float64[]
    s_avg_wage = Float64[]
    s_avg_productivity = Float64[]
    s_firm_count = Int[]
    s_employment = Int[]

    # Detect if sectors are active (any firm has sector != :general)
    unique_sectors = unique(f.sector for f in active_firms)
    if length(unique_sectors) > 1 || (length(unique_sectors) == 1 && first(unique_sectors) != :general)
        for sname in unique_sectors
            push!(s_names, sname)
            sector_firms_s = filter(f -> f.sector == sname, active_firms)
            push!(s_firm_count, length(sector_firms_s))

            # Workers with skills in this sector
            sector_workers = filter(h -> sname in h.sector_skills, households)
            n_sector_workers = length(sector_workers)
            n_sector_employed = count(h -> h.employed, sector_workers)
            push!(s_employment, n_sector_employed)
            push!(s_unemployment, n_sector_workers > 0 ? 1.0 - n_sector_employed / n_sector_workers : 0.0)

            # Average wage in sector (from employed workers)
            employed_in_sector = filter(h -> h.employed && h.wage > 0, sector_workers)
            push!(s_avg_wage, isempty(employed_in_sector) ? 0.0 :
                sum(h.wage for h in employed_in_sector) / length(employed_in_sector))

            # Average productivity of sector firms
            push!(s_avg_productivity, isempty(sector_firms_s) ? 1.0 :
                sum(f.productivity for f in sector_firms_s) / length(sector_firms_s))
        end
    end

    #==========================================================================
    # AI Adoption Metrics (Phase B2)
    ==========================================================================#

    ai_avg_adoption = 0.0
    ai_sector_adoption = Float64[]
    ai_total_capital = 0.0
    ai_displaced = 0

    # Detect if any firm has AI adoption
    any_ai = any(f -> f.ai_adoption_level > 0.0, active_firms)
    if any_ai
        ai_avg_adoption = sum(f.ai_adoption_level for f in active_firms) / max(length(active_firms), 1)
        ai_total_capital = sum(f.ai_capital for f in active_firms; init=0.0)

        # Per-sector AI adoption (parallel arrays with sector metrics)
        for sname in s_names
            sector_firms_ai = filter(f -> f.sector == sname, active_firms)
            if !isempty(sector_firms_ai)
                push!(ai_sector_adoption, sum(f.ai_adoption_level for f in sector_firms_ai) / length(sector_firms_ai))
            else
                push!(ai_sector_adoption, 0.0)
            end
        end

        # Approximate displaced workers: sum across adopting firms of
        # (adoption_level * susceptibility * employee_count) gives workers that
        # "should" have been displaced; compare to actual to get delta
        # For now, use a simpler approximation based on last_metrics
        if !isnothing(last_metrics)
            prev_employed = round(Int, (1.0 - last_metrics.unemployment_rate) * n_households)
            curr_employed = n_households - n_unemployed
            if curr_employed < prev_employed
                ai_displaced = prev_employed - curr_employed
            end
        end
    end

    #==========================================================================
    # Public Ownership Metrics (Phase B3)
    ==========================================================================#

    po_firm_count = count(f -> f.owner == :public, active_firms)
    po_employment = 0
    po_hours_sum = 0.0
    po_hours_count = 0
    all_hours_sum = 0.0
    all_hours_count = 0

    if po_firm_count > 0
        for f in active_firms
            if f.owner == :public
                n_emp = length(f.employees)
                po_employment += n_emp
                po_hours_sum += f.hours_per_worker * n_emp
                po_hours_count += n_emp
            end
        end
    end

    # Economy-wide average hours (all employed workers)
    for f in active_firms
        n_emp = length(f.employees)
        all_hours_sum += f.hours_per_worker * n_emp
        all_hours_count += n_emp
    end
    avg_hours = all_hours_count > 0 ? all_hours_sum / all_hours_count : 1.0
    po_avg_hours = po_hours_count > 0 ? po_hours_sum / po_hours_count : 1.0
    leisure = max(0.0, 1.0 - avg_hours)

    # --- Tax decomposition (Phase B4) ---
    b4_income_tax = govt.last_income_tax
    b4_corporate_tax = govt.last_corporate_tax
    total_wages = sum(h.wage for h in households if h.employed; init=0.0)
    total_profits_economy = sum(max(0.0, f.profit) for f in active_firms; init=0.0)
    b4_tax_base = total_wages + total_profits_economy
    b4_labor_share = gdp > 0 ? total_wages / gdp : 0.0

    # UBI indicators (compute what UBI *would* cost even if not active)
    # Assume UBI = 50% of base_wage per person (base_wage = params.initial_wage = 10.0)
    b4_ubi_cost = length(households) * 5.0
    b4_ubi_gap = b4_ubi_cost - (b4_income_tax + b4_corporate_tax)
    b4_req_corp_rate = total_profits_economy > 0.001 ?
        b4_ubi_cost / total_profits_economy : 0.0

    # Debt/GDP
    annual_gdp = gdp * 12
    b4_debt_to_gdp = annual_gdp > 0 ? govt.debt / annual_gdp : 0.0

    # --- Wage distribution (Phase B5) ---
    all_incomes = sort([h.income for h in households])
    n_hh = length(all_incomes)
    b5_gini = 0.0
    b5_median = 0.0
    b5_bottom_q = 0.0
    b5_top_q = 0.0

    if n_hh > 0 && sum(all_incomes) > 0
        cumulative_income = cumsum(all_incomes)
        total_income_sum = cumulative_income[end]
        lorenz_sum = sum(cumulative_income) / total_income_sum
        b5_gini = 1.0 - 2.0 * lorenz_sum / n_hh + 1.0 / n_hh
    end

    if n_hh > 0
        b5_median = all_incomes[max(1, n_hh ÷ 2)]
        q_size = max(1, n_hh ÷ 5)
        b5_bottom_q = sum(all_incomes[1:q_size]) / q_size
        b5_top_q = sum(all_incomes[end-q_size+1:end]) / q_size
    end

    # Percentile wages (among employed only)
    employed_wages = sort([h.wage for h in households if h.employed && h.wage > 0])
    b5_p90_p10 = 1.0
    if length(employed_wages) >= 10
        p10_idx = max(1, round(Int, 0.10 * length(employed_wages)))
        p90_idx = min(length(employed_wages), round(Int, 0.90 * length(employed_wages)))
        b5_p90_p10 = employed_wages[p90_idx] / max(employed_wages[p10_idx], 0.01)
    end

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
        sector_names = s_names,
        sector_unemployment = s_unemployment,
        sector_avg_wage = s_avg_wage,
        sector_avg_productivity = s_avg_productivity,
        sector_firm_count = s_firm_count,
        sector_employment = s_employment,
        avg_ai_adoption = ai_avg_adoption,
        sector_ai_adoption = ai_sector_adoption,
        total_ai_capital = ai_total_capital,
        ai_displaced_workers = ai_displaced,
        public_firm_count = po_firm_count,
        public_firm_employment = po_employment,
        avg_hours_per_worker = avg_hours,
        public_firm_hours = po_avg_hours,
        leisure_index = leisure,
        income_tax_revenue = b4_income_tax,
        corporate_tax_revenue = b4_corporate_tax,
        total_tax_base = b4_tax_base,
        labor_share_of_gdp = b4_labor_share,
        ubi_monthly_cost = b4_ubi_cost,
        ubi_funding_gap = b4_ubi_gap,
        required_corp_tax_rate = b4_req_corp_rate,
        debt_to_gdp = b4_debt_to_gdp,
        gini_coefficient = b5_gini,
        wage_p90_p10 = b5_p90_p10,
        median_income = b5_median,
        bottom_quintile_income = b5_bottom_q,
        top_quintile_income = b5_top_q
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
