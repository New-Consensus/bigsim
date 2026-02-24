# Investment Dynamics for economic simulation
# Implements firm investment decisions and capital accumulation

#==============================================================================#
# Investment Decision
#==============================================================================#

"""
    should_invest(f::Firm, params::InvestmentParams) -> Bool

Determine if a firm should invest based on profitability and capacity utilization.

# Investment Triggers
1. Profit rate above threshold (firm is profitable)
2. Capacity utilization above threshold (firm is near capacity)
3. Positive expected demand (firm expects sales)
4. Firm is solvent (not in bankruptcy zone)

A firm invests when it's both profitable AND capacity-constrained.
"""
function should_invest(f::Firm, params::InvestmentParams)
    # Must be active
    f.is_active || return false
    
    # Must be solvent
    f.months_insolvent > 0 && return false
    
    # Must have positive expected demand
    f.expected_demand <= 0 && return false
    
    # Check profit rate (return on capital)
    capital = max(f.capital_stock, 1.0)
    profit_rate = avg_profit(f) / capital
    
    profit_rate < params.profit_threshold && return false
    
    # Check capacity utilization
    capacity = calculate_production_capacity(f; capital_productivity=params.capital_productivity)
    capacity <= 0 && return false
    
    capacity_util = f.expected_demand / capacity
    capacity_util < params.capacity_gap_threshold && return false
    
    return true
end

"""
    calculate_desired_investment(f::Firm, params::InvestmentParams) -> Float64

Calculate how much a firm wants to invest.

# Investment Formula
    desired_investment = capacity_gap * investment_rate * capital_cost
    
Where:
- capacity_gap = expected_demand - current_capacity
- investment_rate = fraction of gap to fill this period
- capital_cost = cost per unit of capacity (approximated as 10x monthly wage)
"""
function calculate_desired_investment(f::Firm, params::InvestmentParams)
    # Calculate current capacity
    capacity = calculate_production_capacity(f; capital_productivity=params.capital_productivity)
    
    # Capacity gap: how much more could we sell?
    capacity_gap = max(0.0, f.expected_demand - capacity)
    
    # Convert capacity gap to capital needed
    capital_needed = capacity_gap / params.capital_productivity
    
    # Only invest a fraction of the gap per period
    desired_capital = capital_needed * params.investment_rate
    
    # Cost of capital: productivity × capital_cost_base (constant reference, = base_wage at init)
    # Using constant prevents deflation feedback loop where cheaper capital → overinvestment → more deflation
    capital_cost_per_unit = f.productivity * params.capital_cost_base
    
    desired_investment = desired_capital * capital_cost_per_unit
    
    # Multiple caps to prevent runaway investment:
    # 1. Cap at 10% of current capital stock per period
    max_by_capital = f.capital_stock * 0.10
    
    # 2. Cap at 20% of monthly revenue 
    max_by_revenue = max(f.revenue, f.expected_demand * f.price) * 0.20
    
    # NOTE: We no longer cap desired investment by current cash/earnings.
    # The financing function (calculate_financing) properly handles
    # internal vs external (bank loan) financing with leverage limits.
    # The old cap (retained_earnings + cash*0.2) prevented firms from
    # expressing demand for bank credit, keeping firm debt/GDP at ~9%
    # vs the US reality of 50-80%.
    
    return min(desired_investment, max_by_capital, max_by_revenue)
end

"""
    calculate_financing(f::Firm, desired::Float64, params::InvestmentParams) -> NamedTuple

Determine how to finance desired investment.

# Financing Sources
1. Internal (retained earnings) - preferred, no interest
2. External (bank loan) - limited by leverage constraints

Returns (internal, external, total) amounts.
"""
function calculate_financing(f::Firm, desired::Float64, params::InvestmentParams)
    desired <= 0 && return (internal=0.0, external=0.0, total=0.0)
    
    # Internal financing: fraction from retained earnings + available cash
    internal_available = f.retained_earnings + max(0.0, f.cash - f.wage_offer * length(f.employees) * 2)
    internal_funds = min(internal_available * params.internal_finance_rate, desired)
    
    # External financing: limited by leverage
    remaining_needed = desired - internal_funds
    
    # Calculate current leverage
    equity = firm_net_worth(f)
    current_debt = total_debt(f)
    
    # Max additional debt
    if equity > 0
        max_debt = equity * params.max_leverage
        debt_room = max(0.0, max_debt - current_debt)
        external_funds = min(remaining_needed, debt_room)
    else
        external_funds = 0.0
    end
    
    total = internal_funds + external_funds
    
    return (internal=internal_funds, external=external_funds, total=total)
end

#==============================================================================#
# Investment Execution
#==============================================================================#

"""
    execute_investment!(
        f::Firm, 
        cbank::CommercialBank,
        amount::Float64, 
        financing::NamedTuple,
        params::InvestmentParams
    )

Execute an investment decision.

# Actions
1. Deduct internal financing from cash/retained earnings
2. Create investment loan for external financing  
3. Increase capital stock
4. Record investment spending

Investment spending flows into the economy as demand (firms buy capital goods).
"""
function execute_investment!(
    f::Firm, 
    cbank::CommercialBank,
    amount::Float64, 
    financing::NamedTuple,
    params::InvestmentParams
)
    amount <= 0 && return
    
    # Use internal funds
    if financing.internal > 0
        # First from retained earnings
        from_retained = min(financing.internal, f.retained_earnings)
        f.retained_earnings -= from_retained
        
        # Remainder from cash
        from_cash = financing.internal - from_retained
        f.cash -= from_cash
    end
    
    # Request investment loan from commercial bank
    if financing.external > 0
        # Bank creates loan (increases bank assets & money supply)
        actual_loan = make_segmented_loan!(cbank, financing.external, :investment)
        
        if actual_loan > 0
            f.investment_loan += actual_loan
            f.cash += actual_loan  # Loan proceeds go to firm's account
        end
    end
    
    # Convert investment spending to capital (uses constant base, not current wage)
    capital_cost_per_unit = max(f.productivity * params.capital_cost_base, 1.0)
    capital_added = amount / capital_cost_per_unit
    
    f.capital_stock += capital_added
    f.investment = amount
end

"""
    apply_depreciation!(firms::Vector{Firm}, params::InvestmentParams)

Apply capital depreciation to all firms.

Capital depreciates at a constant rate each period:
    capital_stock *= (1 - depreciation_rate)
"""
function apply_depreciation!(firms::Vector{Firm}, params::InvestmentParams)
    for f in firms
        f.is_active || continue
        
        depreciation = f.capital_stock * params.depreciation_rate
        f.capital_stock = max(0.0, f.capital_stock - depreciation)
    end
end

#==============================================================================#
# Investment Loan Servicing
#==============================================================================#

"""
    process_investment_loan_payments!(
        cbank::CommercialBank, 
        firms::Vector{Firm},
        params::InvestmentParams
    )

Process monthly payments on investment loans.

Investment loans have:
- Monthly interest payments
- Gradual principal amortization (segment-specific parameter)
"""
function process_investment_loan_payments!(
    cbank::CommercialBank, 
    firms::Vector{Firm},
    params::InvestmentParams
)
    monthly_rate = params.investment_loan_rate / 12
    amortization_rate = clamp(params.investment_principal_repayment_rate, 0.0, 1.0)
    
    total_interest = 0.0
    total_principal = 0.0
    
    for f in firms
        f.investment_loan <= 0 && continue
        
        # Calculate payments
        interest_due = f.investment_loan * monthly_rate
        principal_due = f.investment_loan * amortization_rate
        total_payment = interest_due + principal_due
        
        # Try to pay
        if f.cash >= total_payment
            # Full payment
            f.cash -= total_payment
            f.investment_loan -= principal_due
            
            # Bank receives payment
            receive_segmented_loan_payment!(cbank, principal_due, interest_due, :investment)
            
            total_interest += interest_due
            total_principal += principal_due
        elseif f.cash >= interest_due
            # Interest only (cash constrained)
            f.cash -= interest_due
            receive_segmented_loan_payment!(cbank, 0.0, interest_due, :investment)
            total_interest += interest_due
        else
            # Can't even pay interest - distressed
            # NOTE: insolvency tracking moved to step.jl for consolidation
        end
    end
    
    return (interest=total_interest, principal=total_principal)
end

#==============================================================================#
# Investment Orchestration
#==============================================================================#

"""
    run_investment_phase!(
        firms::Vector{Firm},
        cbank::CommercialBank,
        params::InvestmentParams;
        rng::AbstractRNG = Random.default_rng()
    ) -> NamedTuple

Run the complete investment phase.

# Steps
1. Apply depreciation to existing capital
2. Process investment loan payments
3. For each firm, decide whether to invest
4. Calculate and execute investments
5. Investment spending becomes demand (captured elsewhere)

# Returns
NamedTuple with total investment, loans made, etc.
"""
function run_investment_phase!(
    firms::Vector{Firm},
    cbank::CommercialBank,
    params::InvestmentParams;
    rng::AbstractRNG = Random.default_rng()
)
    # Step 1: Depreciation
    apply_depreciation!(firms, params)
    
    # Step 2: Service existing investment loans
    loan_payments = process_investment_loan_payments!(cbank, firms, params)
    
    # Step 3-4: Investment decisions and execution
    total_investment = 0.0
    total_internal = 0.0
    total_external = 0.0
    investing_firms = 0
    
    # Reset investment tracking
    for f in firms
        f.investment = 0.0
    end
    
    # PERFORMANCE: Shuffle indices instead of collecting + shuffling entire firms vector
    _firm_indices = collect(eachindex(firms))
    shuffle!(rng, _firm_indices)
    
    for _fi in _firm_indices
        f = firms[_fi]
        f.is_active || continue
        
        # Step A: MAINTENANCE INVESTMENT (mandatory)
        # Firms invest to maintain capital stock proportional to their labor force
        # Target: enough capital for Leontief production to not be capital-constrained
        # Target capital = (n_employees * productivity) / capital_productivity
        
        n_employees = length(f.employees)
        if n_employees > 0 && f.cash > 0
            # Calculate target capital stock (to match labor capacity)
            labor_capacity = n_employees * f.productivity
            target_capital = labor_capacity / params.capital_productivity
            
            # Capital gap (how much below target?)
            capital_gap = max(0.0, target_capital - f.capital_stock)
            
            # Invest to close 5% of gap per period (gradual adjustment)
            # Plus 100% of depreciation
            depreciation_this_period = f.capital_stock * params.depreciation_rate
            maintenance_target = depreciation_this_period + capital_gap * 0.05
            
            # Cost of maintenance capital (constant base, same as investment)
            capital_cost_per_unit = max(f.productivity * params.capital_cost_base, params.capital_cost_base * 0.1)
            maintenance_investment = maintenance_target * capital_cost_per_unit
            
            # Cap at available cash (after keeping 2 months wages)
            min_cash_reserve = n_employees * f.wage_offer * 2
            available_for_maintenance = max(0.0, f.cash - min_cash_reserve)
            actual_maintenance = min(maintenance_investment, available_for_maintenance)
            
            if actual_maintenance > 0
                # Execute maintenance investment (from cash only, no loans)
                f.cash -= actual_maintenance
                capital_added = actual_maintenance / capital_cost_per_unit
                f.capital_stock += capital_added
                f.investment += actual_maintenance
                total_investment += actual_maintenance
                total_internal += actual_maintenance
            end
        end
        
        # Step B: GROWTH INVESTMENT (conditional)
        # Invest to expand capacity if profitable and near capacity
        if should_invest(f, params)
            # Calculate desired investment
            desired = calculate_desired_investment(f, params)
            
            if desired > 0
                # Determine financing mix
                financing = calculate_financing(f, desired, params)
                
                if financing.total > 0
                    # Execute investment
                    execute_investment!(f, cbank, financing.total, financing, params)
                    
                    total_investment += financing.total
                    total_internal += financing.internal
                    total_external += financing.external
                    investing_firms += 1
                end
            end
        end
    end
    
    return (
        total_investment = total_investment,
        internal_financing = total_internal,
        external_financing = total_external,
        investing_firms = investing_firms,
        loan_interest_paid = loan_payments.interest,
        loan_principal_paid = loan_payments.principal
    )
end

#==============================================================================#
# Investment Statistics
#==============================================================================#

"""
    investment_statistics(firms::Vector{Firm}) -> NamedTuple

Calculate investment-related statistics across the economy.
"""
function investment_statistics(firms::Vector{Firm})
    active_firms = filter(f -> f.is_active, firms)
    
    isempty(active_firms) && return (
        total_capital = 0.0,
        total_investment = 0.0,
        avg_capital_per_firm = 0.0,
        avg_capacity_utilization = 0.0,
        investment_rate = 0.0,
        total_investment_loans = 0.0
    )
    
    total_capital = sum(f.capital_stock for f in active_firms)
    total_investment = sum(f.investment for f in active_firms)
    avg_capital = total_capital / length(active_firms)
    
    # Average capacity utilization (weighted by capital)
    weighted_util = 0.0
    for f in active_firms
        capacity = calculate_production_capacity(f)
        util = capacity > 0 ? f.expected_demand / capacity : 0.0
        weighted_util += util * f.capital_stock
    end
    avg_util = total_capital > 0 ? weighted_util / total_capital : 0.0
    
    total_inv_loans = sum(f.investment_loan for f in active_firms)
    
    return (
        total_capital = total_capital,
        total_investment = total_investment,
        avg_capital_per_firm = avg_capital,
        avg_capacity_utilization = avg_util,
        investment_rate = total_capital > 0 ? total_investment / total_capital : 0.0,
        total_investment_loans = total_inv_loans
    )
end
