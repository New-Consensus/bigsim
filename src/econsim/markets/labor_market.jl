# Labor Market for economic simulation
# Implements hiring, firing, and job search with EMA smoothing

#==============================================================================#
# Constants
#==============================================================================#

"""
Number of periods to maintain in sales history for demand forecasting.
"""
const SALES_HISTORY_LENGTH = 6

"""
Smoothing factor for exponential moving average (α).
Higher values give more weight to recent observations.
"""
const EMA_ALPHA = 0.3

"""
Maximum fraction of current employees that can be changed per period.
Prevents drastic workforce swings.
"""
const MAX_WORKFORCE_CHANGE_RATE = 0.10  # Reduced from 0.20 - more employment inertia

"""
Maximum fraction of workforce that can be laid off per period.
Provides additional dampening for layoffs.
"""
const MAX_LAYOFF_RATE = 0.05  # Moderate layoff rate

#==============================================================================#
# Demand Forecasting
#==============================================================================#

"""
    update_expected_demand!(f::Firm)

Update the firm's expected demand using exponential moving average of sales history.

# Algorithm
1. Add current sales to history
2. Trim history to SALES_HISTORY_LENGTH periods
3. Calculate EMA with α = 0.3: weights[i] = α * (1-α)^(n-i)
4. Normalize weights and compute weighted average

# EMA Formula
For n observations, weight for observation i is:
    w_i = α * (1 - α)^(n - i)
Weights are normalized to sum to 1.

# Modifies
- `f.sales_history`: Appends current sales, trims if needed
- `f.expected_demand`: Updated to EMA of sales history
"""
function update_expected_demand!(f::Firm)
    # Add current sales to history
    push!(f.sales_history, f.sales)
    
    # Trim to max length
    while length(f.sales_history) > SALES_HISTORY_LENGTH
        popfirst!(f.sales_history)
    end
    
    # Calculate EMA
    n = length(f.sales_history)
    
    if n == 0
        f.expected_demand = 0.0
        return
    elseif n == 1
        f.expected_demand = f.sales_history[1]
        return
    end
    
    # Calculate weights: w_i = α * (1-α)^(n-i) for i = 1..n
    # Position i=1 is oldest, i=n is newest (most recent)
    α = EMA_ALPHA
    weights = Vector{Float64}(undef, n)
    
    for i in 1:n
        # Newer observations (higher i) get higher weight
        # When i = n (newest), exponent = 0, so weight = α * 1 = α
        # When i = 1 (oldest), exponent = n-1, so weight = α * (1-α)^(n-1)
        weights[i] = α * (1 - α)^(n - i)
    end
    
    # Normalize weights to sum to 1
    total_weight = sum(weights)
    weights ./= total_weight
    
    # Calculate weighted average
    base_demand = sum(f.sales_history .* weights)
    
    # === UNMET DEMAND ADJUSTMENT (BUG FIX) ===
    # When at full capacity with no inventory, sales don't reflect true demand.
    # There's likely UNSATISFIED demand we can't observe directly.
    # Signal to expand: capacity_utilization ≈ 100% AND inventory ≈ 0
    
    if f.capacity_utilization > 0.95 && f.inventory < 1.0
        # We're supply-constrained, not demand-constrained!
        # Assume true demand is at least 10% higher than what we could sell
        unmet_demand_boost = 1.10
        f.expected_demand = base_demand * unmet_demand_boost
    else
        f.expected_demand = base_demand
    end
end

"""
    calculate_ema(sales_history::Vector{Float64}, α::Float64 = EMA_ALPHA) -> Float64

Calculate exponential moving average of a sales history.

# Arguments
- `sales_history`: Vector of past sales, oldest first
- `α`: Smoothing factor (default: 0.3)

# Returns
The EMA value, giving more weight to recent observations.

This is a pure function for testing; use `update_expected_demand!` for modifying firms.
"""
function calculate_ema(sales_history::Vector{Float64}, α::Float64 = EMA_ALPHA)
    n = length(sales_history)
    
    if n == 0
        return 0.0
    elseif n == 1
        return sales_history[1]
    end
    
    # Calculate weights
    weights = [α * (1 - α)^(n - i) for i in 1:n]
    
    # Normalize
    total_weight = sum(weights)
    weights ./= total_weight
    
    # Weighted average
    return sum(sales_history .* weights)
end

#==============================================================================#
# Target Employee Calculation
#==============================================================================#

"""
    calculate_target_employees(f::Firm, params::EconomyParams) -> Int

Calculate the target number of employees based on expected demand AND financial health.

# Algorithm
1. Desired output = expected_demand * (1 + output_buffer)
2. Raw target = desired_output / productivity
3. **NEW: Apply financial distress factor** - firms bleeding cash cut more aggressively
4. Smooth adjustment: max 10% change from current target
5. Minimum: 3 employees (but lower for severely distressed firms)

# Financial Distress Response
- Firms with negative cash: reduce target by 10-30% based on severity
- Firms with months_insolvent > 6: aggressive cost cutting mode
- This prevents firms from slowly bleeding to death without responding

# Arguments
- `f::Firm`: The firm to calculate target for
- `params::EconomyParams`: Parameters including output_buffer

# Returns
The smoothed target number of employees (Int, minimum 1-3 based on distress).
"""
function calculate_target_employees(f::Firm, params::EconomyParams)
    # Calculate desired output based on expected demand with buffer
    desired_output = f.expected_demand * (1.0 + params.output_buffer)
    
    # Raw target: how many workers needed to produce desired output
    raw_target_float = desired_output / max(f.productivity, 0.01)  # Avoid division by zero
    
    # Cap to reasonable bounds to prevent overflow (max 500 employees per firm)
    raw_target_float = min(raw_target_float, 500.0)
    raw_target = max(5, ceil(Int, raw_target_float))  # Minimum 5 employees per firm
    
    # === FINANCIAL DISTRESS ADJUSTMENT (BUG FIX) ===
    # Firms in financial trouble should cut workers to survive, not maintain
    # workforce while bleeding to death.
    
    distress_factor = 1.0
    min_employees = 3  # Default minimum
    
    if f.cash < 0
        # Negative cash: reduce target based on severity
        # Mild distress (cash > -500): reduce by 10%
        # Severe distress (cash < -500): reduce by 30%
        cash_severity = min(1.0, abs(f.cash) / 1000.0)  # 0 to 1 scale
        distress_factor *= (1.0 - 0.30 * cash_severity)  # 10-30% reduction
    end
    
    if f.months_insolvent > 6
        # Long-term insolvency: emergency cost cutting mode
        # More months insolvent = more aggressive cuts
        insolvency_severity = min(1.0, (f.months_insolvent - 6) / 12.0)
        distress_factor *= (1.0 - 0.40 * insolvency_severity)  # Up to 40% more cuts
        
        # Allow lower minimum for severely distressed firms
        if f.months_insolvent > 12
            min_employees = 1  # Skeleton crew
        else
            min_employees = 2
        end
    end
    
    # Apply distress factor to raw target
    raw_target = max(min_employees, round(Int, raw_target * distress_factor))
    
    # Current target (or current employees if no target set)
    current_target = f.target_employees > 0 ? f.target_employees : max(min_employees, length(f.employees))
    
    # Smooth adjustment: blend old and new target
    # Asymmetric: MUCH faster adjustment DOWN (firms must cut costs to survive)
    # Slower adjustment UP (hiring takes time)
    if raw_target < current_target
        # Cutting: aggressive (60%/40%) - firms must shed labor to survive
        # Even more aggressive if distressed
        if f.months_insolvent > 6
            blended = 0.40 * current_target + 0.60 * raw_target  # Very aggressive
            max_change_rate = 0.40  # 40% max cut per period for distressed firms
        else
            blended = 0.60 * current_target + 0.40 * raw_target
            max_change_rate = 0.25  # 25% max cut per period
        end
    else
        # Growing: slower (85%/15%) - hiring takes time
        blended = 0.85 * current_target + 0.15 * raw_target
        max_change_rate = 0.15  # 15% max growth per period
    end
    
    # Enforce max change per period
    max_change = max(1, round(Int, current_target * max_change_rate))
    
    if blended > current_target
        smoothed = min(blended, current_target + max_change)
    else
        smoothed = max(blended, current_target - max_change)
    end
    
    # Apply minimum (which may be lower for distressed firms)
    return max(min_employees, round(Int, smoothed))
end

#==============================================================================#
# Layoffs
#==============================================================================#

"""
    process_layoffs!(firms::Vector{Firm}, households::Vector{Household})

Process gradual layoffs for firms with excess employees.

# Algorithm
For each firm:
1. If length(employees) > target_employees, need to lay off
2. Calculate excess = employees - target
3. Limit layoffs to max 10% of current workforce per period
4. Select workers to lay off (currently: last hired first)
5. Update household: employed=false, employer_id=nothing
6. Remove from firm's employee list

# Modifies
- `firms[i].employees`: Workers removed
- `households[j].employed`: Set to false for laid off workers
- `households[j].employer_id`: Set to nothing
"""
function process_layoffs!(firms::Vector{Firm}, households::Vector{Household})
    # Build household lookup for O(1) access
    household_by_id = Dict{Int, Household}()
    for h in households
        household_by_id[h.id] = h
    end
    
    for f in firms
        n_current = length(f.employees)
        target = f.target_employees
        
        if n_current <= target
            # No layoffs needed
            continue
        end
        
        # Calculate how many to lay off
        excess = n_current - target
        
        # Limit to max 10% of workforce per period
        max_layoffs = max(1, ceil(Int, n_current * MAX_LAYOFF_RATE))
        n_to_layoff = min(excess, max_layoffs)
        
        # Select workers to lay off (last hired first - LIFO)
        # Workers are at the end of the employees vector (most recent hires)
        for _ in 1:n_to_layoff
            if isempty(f.employees)
                break
            end
            
            # Remove last employee (most recently hired)
            worker_id = pop!(f.employees)
            
            # Update household status
            if haskey(household_by_id, worker_id)
                h = household_by_id[worker_id]
                h.employed = false
                h.employer_id = nothing
                h.wage = 0.0
                # months_unemployed will increment in wage dynamics phase
            end
        end
    end
end

#==============================================================================#
# Hiring
#==============================================================================#

"""
    process_hiring!(
        firms::Vector{Firm}, 
        households::Vector{Household},
        params::EconomyParams;
        rng::AbstractRNG = Random.default_rng()
    )

Match unemployed workers to firms with vacancies.

# Algorithm
1. Build list of firms with vacancies (target > current employees)
2. Build list of unemployed workers willing to work
3. Shuffle both lists for fairness
4. For each firm with vacancies:
   - Try to hire from unemployed pool
   - Worker accepts if wage_offer >= reservation_wage
   - Update both firm.employees and household fields

# Matching
- Workers are shuffled randomly each period
- Firms are shuffled randomly each period  
- First-come-first-served matching after shuffle
- Reservation wage provides wage floor for workers

# Modifies
- `firms[i].employees`: Workers added
- `households[j].employed`: Set to true for hired workers
- `households[j].employer_id`: Set to hiring firm's ID
- `households[j].wage`: Set to firm's wage_offer
- `households[j].months_unemployed`: Reset to 0
"""
function process_hiring!(
    firms::Vector{Firm}, 
    households::Vector{Household},
    params::EconomyParams;
    rng::AbstractRNG = Random.default_rng()
)
    # Get list of firms with vacancies, sorted by wage offer (higher pays first)
    hiring_firms = filter(f -> length(f.employees) < f.target_employees, firms)
    
    if isempty(hiring_firms)
        return
    end
    
    # Shuffle for fairness (within wage bands, random order)
    shuffle!(rng, hiring_firms)
    
    # Get unemployed workers
    unemployed = filter(h -> !h.employed, households)
    
    if isempty(unemployed)
        return
    end
    
    # Shuffle unemployed for fair matching
    shuffle!(rng, unemployed)
    
    # Track which workers have been hired this round
    hired_set = Set{Int}()
    
    # Match workers to firms
    for f in hiring_firms
        total_vacancies = f.target_employees - length(f.employees)
        
        # Hiring friction: firms can fill at most 2 positions per month or 30% of vacancies
        # Job search, interviews, onboarding take time — you can't hire instantly
        max_hires_this_period = max(2, ceil(Int, total_vacancies * 0.30))
        vacancies = min(total_vacancies, max_hires_this_period)
        
        for h in unemployed
            if vacancies <= 0
                break
            end
            
            # Skip if already hired this round
            if h.id in hired_set
                continue
            end
            
            # Worker accepts if wage >= reservation wage
            if f.wage_offer >= h.reservation_wage
                # Hire the worker
                push!(f.employees, h.id)
                h.employed = true
                h.employer_id = f.id
                h.wage = f.wage_offer
                h.months_unemployed = 0
                
                push!(hired_set, h.id)
                vacancies -= 1
            end
        end
    end
end

#==============================================================================#
# Labor Market Orchestration
#==============================================================================#

"""
    run_labor_market!(
        firms::Vector{Firm},
        households::Vector{Household},
        params::EconomyParams;
        rng::AbstractRNG = Random.default_rng()
    )

Run the complete labor market step.

# Phases
1. **Update expected demand**: Each firm calculates EMA of sales history
2. **Calculate targets**: Each firm determines target employees
3. **Process layoffs**: Firms with excess workers lay off (gradual)
4. **Process hiring**: Firms with vacancies hire from unemployed pool

# Order Matters
- Layoffs happen before hiring so laid-off workers can be rehired same period
- EMA update happens first so targets use latest sales data

# Arguments
- `firms`: Vector of all firms
- `households`: Vector of all households  
- `params`: EconomyParams with output_buffer
- `rng`: Random number generator for shuffle (optional)

# Modifies
All employment-related fields on firms and households.
"""
function run_labor_market!(
    firms::Vector{Firm},
    households::Vector{Household},
    params::EconomyParams;
    rng::AbstractRNG = Random.default_rng()
)
    # Phase 1: Update expected demand for all firms
    for f in firms
        update_expected_demand!(f)
    end
    
    # Phase 2: Calculate target employees for all firms
    for f in firms
        f.target_employees = calculate_target_employees(f, params)
    end
    
    # Phase 3: Process layoffs (before hiring, so laid-off can be rehired)
    process_layoffs!(firms, households)
    
    # Phase 4: Process hiring
    process_hiring!(firms, households, params; rng=rng)
end

#==============================================================================#
# Helper Functions
#==============================================================================#

"""
    count_employed(households::Vector{Household}) -> Int

Count the number of employed households.
"""
function count_employed(households::Vector{Household})
    return count(h -> h.employed, households)
end

"""
    count_unemployed(households::Vector{Household}) -> Int

Count the number of unemployed households.
"""
function count_unemployed(households::Vector{Household})
    return count(h -> !h.employed, households)
end

"""
    unemployment_rate(households::Vector{Household}) -> Float64

Calculate the unemployment rate (unemployed / total).
"""
function unemployment_rate(households::Vector{Household})
    total = length(households)
    total == 0 && return 0.0
    return count_unemployed(households) / total
end

"""
    total_vacancies(firms::Vector{Firm}) -> Int

Calculate total vacancies across all ACTIVE firms.
"""
function total_vacancies(firms::Vector{Firm})
    return sum((max(0, f.target_employees - length(f.employees)) for f in firms if f.is_active); init=0)
end
