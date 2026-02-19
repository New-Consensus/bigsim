# Firm entity for economic simulation

"""
    Firm

Represents a production firm in the economy.

# Fields
## Identity & Resources
- `id::Int`: Unique identifier
- `cash::Float64`: Liquid assets (can be negative if insolvent)
- `age::Int`: Steps since firm was founded

## Production
- `employees::Vector{Int}`: Household IDs of current employees
- `target_employees::Int`: Desired headcount based on expected demand
- `wage_offer::Float64`: Wage paid to current workers
- `price::Float64`: Price per unit of output
- `productivity::Float64`: Output per worker per step
- `markup::Float64`: Price = marginal_cost * (1 + markup)

## Wage Posting & Labor Market (Agent-Based)
- `posted_wage::Float64`: Wage offered to NEW hires (may differ from current wages)
- `turnover_rate::Float64`: Recent quit rate (EMA smoothed)
- `quits_this_period::Int`: Number of workers who quit this period
- `applicants_this_period::Int`: Job applications received
- `vacancies::Int`: Open positions to fill

## Capital & Investment
- `capital_stock::Float64`: Productive capital (machinery, equipment)
- `capital_utilization::Float64`: Fraction of capital being used (0-1)
- `investment::Float64`: Investment spending this period
- `investment_loan::Float64`: Loan taken specifically for investment (long-term)
- `retained_earnings::Float64`: Accumulated profits for self-financing

## Capacity
- `production_capacity::Float64`: Max output with current capital/labor
- `capacity_utilization::Float64`: Actual output / capacity

## Inventory & Sales
- `inventory::Float64`: Unsold goods (buffer stock)
- `sales::Float64`: Units sold this step
- `sales_history::Vector{Float64}`: Sales from last N periods for forecasting
- `expected_demand::Float64`: Moving average of sales history

## Financial
- `revenue::Float64`: Revenue this step
- `costs::Float64`: Total costs this step
- `profit::Float64`: Profit this step (revenue - costs)
- `profit_history::Vector{Float64}`: Profit from last N periods
- `loan_balance::Float64`: Outstanding working capital debt to bank
- `interest_due::Float64`: Interest payment due this period
- `months_insolvent::Int`: Consecutive periods with negative cash

## Debt & Insolvency (Phase 8)
- `debt_service_due::Float64`: Monthly debt service payment (interest + principal)
- `months_debt_distress::Int`: Consecutive months unable to pay debt service
- `is_insolvent::Bool`: True if firm is being wound down (cannot recover)
- `firm_interest_rate::Float64`: Firm's borrowing rate (base rate + credit spread)

## Sector
- `sector::Symbol`: Sector classification. Valid values: `:private`, `:contractor`, `:nonprofit`, `:government`, `:religious`, `:self_employed`
- `govt_contract_share::Float64`: Fraction of revenue from government contracts (0.0 for most firms, 0.4-0.8 for contractors)

## Industry (Phase 3: Firm Industry Types)
- `naics_industry::Int`: NAICS 2-digit industry code (11-92), 0=unassigned
- `occupation_mix::Vector{Float64}`: Distribution of occupations in this firm (sums to 1.0)

## Flags
- `is_contractor::Bool`: [DEPRECATED - use sector == :contractor instead] True if firm is a government contractor
- `is_active::Bool`: True if firm is operating (not bankrupt)

# Notes
Firms produce goods using labor and capital, set prices based on costs + markup,
maintain inventory buffers, and adjust hiring based on expected demand.
They can borrow for working capital (short-term) or investment (long-term).

# Production Function
    output = min(labor_output, capital_output)
    where labor_output = employees * productivity
          capital_output = capital_stock * capital_productivity
"""
@kwdef mutable struct Firm
    # Identity & Resources
    id::Int = 0
    cash::Float64 = 40000.0   # 1986 small business working capital (overridden during init)
    age::Int = 0
    
    # Production
    employees::Vector{Int} = Int[]
    target_employees::Int = 10
    wage_offer::Float64 = 2075.0             # 1986 median monthly household income (base_wage)
    price::Float64 = 2656.0                  # base_wage * (1 + base_markup=0.28) at productivity=1
    productivity::Float64 = 1.0
    markup::Float64 = 0.20
    
    # Wage Posting & Labor Market (Agent-Based)
    posted_wage::Float64 = 2075.0             # Wage offered to new hires (scaled with base_wage)
    turnover_rate::Float64 = 0.0              # Recent quit rate (EMA)
    quits_this_period::Int = 0                # Workers who quit this period
    applicants_this_period::Int = 0           # Job applications received
    vacancies::Int = 0                        # Open positions
    
    # Capital & Investment
    capital_stock::Float64 = 20_750.0         # Scaled from legacy 100.0 by base_wage ratio (2075/10)
    capital_utilization::Float64 = 1.0
    investment::Float64 = 0.0
    investment_loan::Float64 = 0.0            # Long-term debt for investment
    retained_earnings::Float64 = 0.0
    
    # Capacity
    production_capacity::Float64 = 0.0        # Calculated from labor + capital
    capacity_utilization::Float64 = 0.0
    
    # Inventory & Sales
    inventory::Float64 = 0.0
    sales::Float64 = 0.0
    sales_history::Vector{Float64} = Float64[]
    expected_demand::Float64 = 0.0
    
    # Financial
    revenue::Float64 = 0.0
    costs::Float64 = 0.0
    profit::Float64 = 0.0
    profit_history::Vector{Float64} = Float64[]
    loan_balance::Float64 = 0.0               # Working capital loans
    interest_due::Float64 = 0.0
    months_insolvent::Int = 0
    
    # Debt & Insolvency (Phase 8)
    # Total debt = loan_balance + investment_loan (calculated via total_debt())
    debt_service_due::Float64 = 0.0           # Monthly debt service (interest + principal)
    months_debt_distress::Int = 0             # Consecutive months unable to pay debt service
    is_insolvent::Bool = false                # Firm is being wound down (can't recover)
    firm_interest_rate::Float64 = 0.05        # Firm's borrowing rate (base + spread)
    
    # Sector
    sector::Symbol = :private
    govt_contract_share::Float64 = 0.0    # Fraction of revenue from govt contracts
    grant_budget::Float64 = 0.0           # Fixed grant allocation for nonprofits (Phase 4)
    initial_employees::Int = 0            # Initial headcount at creation (Phase 4: stable grant basis)
    prev_contract_revenue::Float64 = 0.0  # Previous period contract revenue (Phase 5: stickiness smoothing)
    
    # Industry (Phase 3: Firm Industry Types)
    naics_industry::Int = 0                   # NAICS 2-digit code (11-92), 0=unassigned
    occupation_mix::Vector{Float64} = Float64[]  # Distribution of occupations (8 macro categories)
    
    # AI Disruption
    ai_headcount_cap::Int = -1                # Max employees after AI adoption (-1 = no cap, set by AI layoff function)
    ai_adopted::Bool = false                  # Whether firm has undergone AI transformation
    
    # Flags
    is_contractor::Bool = false  # DEPRECATED: use sector == :contractor instead
    is_active::Bool = true
end

#==============================================================================#
# Firm Helper Functions
#==============================================================================#

"""
    total_debt(f::Firm) -> Float64

Calculate total firm debt (working capital + investment loans).
"""
function total_debt(f::Firm)
    return f.loan_balance + f.investment_loan
end

"""
    debt_to_equity(f::Firm) -> Float64

Calculate debt-to-equity ratio.
Equity approximated as cash + inventory value + capital - debt.
"""
function debt_to_equity(f::Firm)
    equity = f.cash + f.inventory * f.price + f.capital_stock - total_debt(f)
    equity <= 0 && return Inf
    return total_debt(f) / equity
end

"""
    profit_rate(f::Firm) -> Float64

Calculate profit rate (return on capital).
"""
function profit_rate(f::Firm)
    capital = f.capital_stock + f.cash
    capital <= 0 && return 0.0
    return f.profit / capital
end

"""
    avg_profit(f::Firm, periods::Int=6) -> Float64

Calculate average profit over recent periods.
"""
function avg_profit(f::Firm, periods::Int=6)
    isempty(f.profit_history) && return f.profit
    n = min(periods, length(f.profit_history))
    return sum(f.profit_history[end-n+1:end]) / n
end

"""
    update_profit_history!(f::Firm, max_length::Int=12)

Add current profit to history and trim if needed.
"""
function update_profit_history!(f::Firm, max_length::Int=12)
    push!(f.profit_history, f.profit)
    while length(f.profit_history) > max_length
        popfirst!(f.profit_history)
    end
end

"""
    calculate_production_capacity(f::Firm; capital_productivity::Float64=0.5) -> Float64

Calculate maximum production capacity based on labor and capital.
Uses Leontief production function: output limited by scarcest factor.
"""
function calculate_production_capacity(f::Firm; capital_productivity::Float64=0.5)
    labor_capacity = length(f.employees) * f.productivity
    capital_capacity = f.capital_stock * capital_productivity
    return min(labor_capacity, capital_capacity)
end

"""
    firm_net_worth(f::Firm) -> Float64

Calculate firm net worth (assets - liabilities).
"""
function firm_net_worth(f::Firm)
    assets = f.cash + f.inventory * f.price + f.capital_stock
    liabilities = total_debt(f)
    return assets - liabilities
end

"""
    is_bankrupt(f::Firm) -> Bool

Check if firm should be declared bankrupt.
Criteria: negative net worth for 3+ months.
"""
function is_bankrupt(f::Firm)
    return f.months_insolvent >= 3 && firm_net_worth(f) < 0
end
