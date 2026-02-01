# Firm Dynamics for economic simulation
# Implements firm entry, exit, and bankruptcy

using Random

#==============================================================================#
# Firm Exit (Bankruptcy)
#==============================================================================#

"""
    identify_bankrupt_firms(firms::Vector{Firm}, params::FirmDynamicsParams) -> Vector{Firm}

Identify firms that should exit the economy.

# Exit Criteria
1. Negative net worth for 6+ consecutive months
2. No employees and no cash
3. Explicitly marked as inactive
"""
function identify_bankrupt_firms(firms::Vector{Firm}, params::FirmDynamicsParams)
    bankrupt = Firm[]
    
    for f in firms
        # Already inactive
        !f.is_active && continue
        
        # Check bankruptcy conditions
        if f.months_insolvent >= params.exit_loss_months
            if firm_net_worth(f) < 0
                push!(bankrupt, f)
            end
        end
        
        # Zombie firms: no employees, no cash, no activity
        if length(f.employees) == 0 && f.cash <= 0 && f.capital_stock <= 0
            push!(bankrupt, f)
        end
    end
    
    return bankrupt
end

"""
    process_bankruptcy!(
        firm::Firm,
        households::Vector{Household},
        cbank::CommercialBank,
        central_bank::CentralBank
    )

Handle a single firm bankruptcy.

# Actions
1. Fire all employees
2. Write off working capital loans (central bank)
3. Write off investment loans (commercial bank)
4. Mark firm as inactive
5. Return any remaining assets to... nowhere (destroyed in this model)
"""
function process_bankruptcy!(
    firm::Firm,
    households::Vector{Household},
    cbank::CommercialBank,
    central_bank::CentralBank
)
    # Build household lookup
    household_by_id = Dict(h.id => h for h in households)
    
    # Fire all employees
    for emp_id in firm.employees
        if haskey(household_by_id, emp_id)
            h = household_by_id[emp_id]
            h.employed = false
            h.employer_id = nothing
            h.wage = 0.0
            # Don't reset months_unemployed - they just became unemployed
        end
    end
    empty!(firm.employees)
    
    # Write off working capital loans (central bank)
    if firm.loan_balance > 0
        central_bank.bad_debt += firm.loan_balance
        central_bank.loans_outstanding -= min(firm.loan_balance, central_bank.loans_outstanding)
        firm.loan_balance = 0.0
    end
    
    # Write off investment loans (commercial bank)
    if firm.investment_loan > 0
        write_off_loan!(cbank, firm.investment_loan)
        firm.investment_loan = 0.0
    end
    
    # Zero out firm
    firm.cash = 0.0
    firm.inventory = 0.0
    firm.capital_stock = 0.0
    firm.revenue = 0.0
    firm.profit = 0.0
    firm.is_active = false
    firm.target_employees = 0
end

"""
    process_firm_exits!(
        firms::Vector{Firm},
        households::Vector{Household},
        cbank::CommercialBank,
        central_bank::CentralBank,
        params::FirmDynamicsParams
    ) -> Int

Process all firm bankruptcies this period.

Returns the number of firms that exited.
"""
function process_firm_exits!(
    firms::Vector{Firm},
    households::Vector{Household},
    cbank::CommercialBank,
    central_bank::CentralBank,
    params::FirmDynamicsParams
)
    bankrupt_firms = identify_bankrupt_firms(firms, params)
    
    for firm in bankrupt_firms
        process_bankruptcy!(firm, households, cbank, central_bank)
    end
    
    return length(bankrupt_firms)
end

#==============================================================================#
# Firm Entry
#==============================================================================#

"""
    calculate_industry_profit_rate(firms::Vector{Firm}) -> Float64

Calculate average profit rate across active firms.
This signals opportunity for new entrants.
"""
function calculate_industry_profit_rate(firms::Vector{Firm})
    active = filter(f -> f.is_active && f.capital_stock > 0, firms)
    isempty(active) && return 0.0
    
    total_profit = sum(avg_profit(f) for f in active)
    total_capital = sum(f.capital_stock for f in active)
    
    total_capital <= 0 && return 0.0
    return total_profit / total_capital
end

"""
    can_create_new_firm(
        firms::Vector{Firm},
        households::Vector{Household},
        cbank::CommercialBank,
        params::FirmDynamicsParams
    ) -> Bool

Check if conditions are favorable for new firm entry.

# Entry Conditions (ANY of these trigger entry opportunity)
A) Traditional: Industry profit rate above threshold (lagged signal)
B) Supply shortage: High capacity utilization + low inventory (immediate signal)

PLUS these must all be true:
1. Credit available in commercial bank
2. Unemployment above minimum (labor available)
3. Not at firm population cap
"""
function can_create_new_firm(
    firms::Vector{Firm},
    households::Vector{Household},
    cbank::CommercialBank,
    params::FirmDynamicsParams
)
    # Check firm count
    active_count = count(f -> f.is_active, firms)
    active_count >= params.max_firms && return false
    
    # Check credit availability
    credit_available = lending_capacity(cbank)
    credit_available < params.min_entry_credit && return false
    
    # Check labor availability
    n_unemployed = count(h -> !h.employed, households)
    unemployment_rate = n_unemployed / max(length(households), 1)
    unemployment_rate < params.min_unemployment_for_entry && return false
    
    # === OPPORTUNITY SIGNALS (need at least one) ===
    
    # Signal A: Industry profitability (lagged, traditional)
    profit_rate = calculate_industry_profit_rate(firms)
    profit_signal = profit_rate >= params.entry_profit_threshold
    
    # Signal B: Supply shortage (immediate)
    # High capacity utilization + low inventory = excess demand = opportunity
    active_firms = filter(f -> f.is_active, firms)
    if !isempty(active_firms)
        avg_util = sum(f.capacity_utilization for f in active_firms) / length(active_firms)
        total_inventory = sum(f.inventory for f in active_firms; init=0.0)
        total_sales = sum(f.sales for f in active_firms; init=1.0)
        inventory_months = total_inventory / max(total_sales, 1.0)
        
        # Supply shortage: utilization > 90% AND inventory < 1 month
        supply_shortage_signal = avg_util > 0.90 && inventory_months < 1.0
    else
        supply_shortage_signal = true  # No firms = definitely need entry!
    end
    
    # Signal C: High unemployment + few firms = labor market opportunity
    # If unemployment is high, there are workers who want jobs
    # New firms can hire them at low wages and compete
    high_unemployment_signal = unemployment_rate > 0.10 && active_count < 80
    
    # Need at least one signal
    if !profit_signal && !supply_shortage_signal && !high_unemployment_signal
        return false
    end
    
    return true
end

"""
    create_new_firm(
        firms::Vector{Firm},
        cbank::CommercialBank,
        params::FirmDynamicsParams,
        econ_params::EconomyParams
    ) -> Firm

Create a new firm with startup loan.

New firms:
- Get modest startup capital
- Receive a startup loan
- Start small (target employees = min_firm_employees)
- Copy average industry characteristics
"""
function create_new_firm(
    firms::Vector{Firm},
    cbank::CommercialBank,
    params::FirmDynamicsParams,
    econ_params::EconomyParams
)
    active = filter(f -> f.is_active, firms)
    
    # Calculate industry averages for new firm parameters
    if !isempty(active)
        avg_wage = sum(f.wage_offer for f in active) / length(active)
        avg_price = sum(f.price for f in active) / length(active)
        avg_productivity = sum(f.productivity for f in active) / length(active)
        avg_markup = sum(f.markup for f in active) / length(active)
    else
        avg_wage = econ_params.base_wage
        avg_price = 1.0
        avg_productivity = econ_params.base_productivity
        avg_markup = econ_params.base_markup
    end
    
    # Generate new firm ID
    max_id = maximum(f.id for f in firms; init=0)
    new_id = max_id + 1
    
    # Request startup loan
    startup_loan = params.startup_cash * 2  # Borrow 2x starting cash
    actual_loan = make_loan!(cbank, startup_loan)
    
    # Create new firm
    new_firm = Firm(
        id = new_id,
        cash = params.startup_cash + actual_loan,
        age = 0,
        employees = Int[],
        target_employees = params.min_firm_employees,
        wage_offer = avg_wage * 0.95,  # Slightly below market to start
        price = avg_price,
        productivity = avg_productivity * (0.9 + 0.2 * rand()),  # Some variation
        markup = avg_markup,
        capital_stock = params.startup_capital,
        capital_utilization = 0.0,
        investment = 0.0,
        investment_loan = actual_loan,  # Startup loan is investment loan
        retained_earnings = 0.0,
        production_capacity = 0.0,
        capacity_utilization = 0.0,
        inventory = 0.0,
        sales = 0.0,
        sales_history = Float64[],
        expected_demand = avg_productivity * params.min_firm_employees,  # Initial estimate
        revenue = 0.0,
        costs = 0.0,
        profit = 0.0,
        profit_history = Float64[],
        loan_balance = 0.0,
        interest_due = 0.0,
        months_insolvent = 0,
        is_contractor = false,
        is_active = true
    )
    
    return new_firm
end

"""
    process_firm_entry!(
        firms::Vector{Firm},
        households::Vector{Household},
        cbank::CommercialBank,
        params::FirmDynamicsParams,
        econ_params::EconomyParams;
        rng::AbstractRNG = Random.default_rng()
    ) -> Int

Process potential firm entry this period.

Returns the number of new firms created.
"""
function process_firm_entry!(
    firms::Vector{Firm},
    households::Vector{Household},
    cbank::CommercialBank,
    params::FirmDynamicsParams,
    econ_params::EconomyParams;
    rng::AbstractRNG = Random.default_rng()
)
    # How many firms could potentially enter?
    active_count = count(f -> f.is_active, firms)
    max_new_firms = max(1, round(Int, active_count * params.entry_rate))
    
    new_firms_created = 0
    
    for _ in 1:max_new_firms
        # Check entry conditions each time (credit depletes)
        if can_create_new_firm(firms, households, cbank, params)
            # Probabilistic entry (50% chance if conditions are met)
            if rand(rng) < 0.5
                new_firm = create_new_firm(firms, cbank, params, econ_params)
                push!(firms, new_firm)
                new_firms_created += 1
            end
        else
            break  # Conditions no longer favorable
        end
    end
    
    return new_firms_created
end

#==============================================================================#
# Firm Dynamics Orchestration
#==============================================================================#

"""
    run_firm_dynamics!(
        economy::Economy,
        params::FirmDynamicsParams,
        econ_params::EconomyParams;
        rng::AbstractRNG = Random.default_rng()
    ) -> NamedTuple

Run complete firm dynamics phase (exit then entry).

# Steps
1. Identify and process bankrupt firms
2. Check for and process new firm entry
3. Clean up inactive firms from main vector (optional)

Returns statistics about entries and exits.
"""
function run_firm_dynamics!(
    economy,  # Can't type this as Economy due to circular dependency
    params::FirmDynamicsParams,
    econ_params::EconomyParams;
    rng::AbstractRNG = Random.default_rng()
)
    firms = economy.firms
    households = economy.households
    cbank = economy.commercial_bank
    central_bank = economy.bank
    
    # Step 1: Process exits
    n_exits = process_firm_exits!(firms, households, cbank, central_bank, params)
    
    # Step 2: Process entries (only if economy isn't in crisis)
    unemployment_rate = count(h -> !h.employed, households) / max(length(households), 1)
    
    # Don't allow entry during high unemployment (firms should hire, not start new)
    n_entries = 0
    if unemployment_rate < 0.15  # Only allow entry if unemployment < 15%
        n_entries = process_firm_entry!(firms, households, cbank, params, econ_params; rng=rng)
    end
    
    # Calculate final statistics
    active_count = count(f -> f.is_active, firms)
    
    return (
        firms_exited = n_exits,
        firms_entered = n_entries,
        net_change = n_entries - n_exits,
        active_firms = active_count,
        total_firms = length(firms)
    )
end

#==============================================================================#
# Statistics
#==============================================================================#

"""
    firm_population_statistics(firms::Vector{Firm}) -> NamedTuple

Calculate statistics about the firm population.
"""
function firm_population_statistics(firms::Vector{Firm})
    active = filter(f -> f.is_active, firms)
    
    isempty(active) && return (
        active_firms = 0,
        total_firms = length(firms),
        avg_age = 0.0,
        avg_employees = 0.0,
        avg_capital = 0.0,
        total_employment = 0,
        profitable_firms = 0,
        insolvent_firms = 0
    )
    
    total_employees = sum(length(f.employees) for f in active)
    
    return (
        active_firms = length(active),
        total_firms = length(firms),
        avg_age = sum(f.age for f in active) / length(active),
        avg_employees = total_employees / length(active),
        avg_capital = sum(f.capital_stock for f in active) / length(active),
        total_employment = total_employees,
        profitable_firms = count(f -> avg_profit(f) > 0, active),
        insolvent_firms = count(f -> f.months_insolvent > 0, active)
    )
end
