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
function update_expected_demand!(f::Firm; lm_params::LaborMarketParams = LaborMarketParams())
    # Add current sales to history
    push!(f.sales_history, f.sales)

    # Trim to max length
    while length(f.sales_history) > lm_params.sales_history_length
        popfirst!(f.sales_history)
    end

    # Calculate EMA with asymmetric responsiveness
    # Faster adjustment to rising sales (catch recovery signals early)
    # Slower adjustment to falling sales (don't panic from one bad month)
    n = length(f.sales_history)

    if n == 0
        f.expected_demand = 0.0
        return
    elseif n == 1
        f.expected_demand = f.sales_history[1]
        return
    end

    # Determine if trend is rising or falling
    recent = n >= 2 ? f.sales_history[end] : f.sales_history[1]
    older = n >= 2 ? f.sales_history[end-1] : f.sales_history[1]
    α = recent >= older ? lm_params.ema_alpha_rising : lm_params.ema_alpha

    weights = Vector{Float64}(undef, n)

    for i in 1:n
        weights[i] = α * (1 - α)^(n - i)
    end

    # Normalize weights to sum to 1
    total_weight = sum(weights)
    weights ./= total_weight

    # Calculate weighted average
    base_demand = sum(f.sales_history .* weights)

    # === UNMET DEMAND ADJUSTMENT (CRITICAL FOR RECOVERY) ===
    if f.capacity_utilization > lm_params.capacity_util_threshold && f.inventory < 1.0
        # Supply-constrained: expected demand is at least production capacity
        production_capacity = length(f.employees) * f.productivity
        capacity_demand = production_capacity * lm_params.supply_constrained_demand_boost
        f.expected_demand = max(base_demand, capacity_demand)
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
    
    # === PROFITABILITY-BASED HIRING FLOOR (RECOVERY MECHANISM) ===
    # Profitable firms with cash should maintain or grow their workforce,
    # even if expected_demand hasn't caught up yet (EMA lags reality).
    # This creates the virtuous cycle: more hiring → more wages → more demand.
    # Without this, recessions become permanent because demand-driven targets
    # ratchet down and never recover.
    if f.profit > 0 && f.cash > 0
        wage_bill = length(f.employees) * f.wage_offer
        months_of_cash = wage_bill > 0 ? f.cash / wage_bill : 10.0
        
        if months_of_cash > 3.0  # Healthy cash position
            # Maintain at least 95% of current workforce
            cash_floor = max(min_employees, round(Int, length(f.employees) * 0.95))
            raw_target = max(raw_target, cash_floor)
        end
        
        if months_of_cash > 6.0 && avg_profit(f) > 0  # Very healthy
            # Expand: target 5% above current (invest in growth)
            growth_target = round(Int, length(f.employees) * 1.05)
            raw_target = max(raw_target, growth_target)
        end
    end
    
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
function process_layoffs!(firms::Vector{Firm}, households::Vector{Household}; lm_params::LaborMarketParams = LaborMarketParams())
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

        # Limit layoffs per period
        max_layoffs = max(1, ceil(Int, n_current * lm_params.max_layoff_rate))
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
    rng::AbstractRNG = Random.default_rng(),
    lm_params::LaborMarketParams = LaborMarketParams(),
    sector_params::SectorParams = SectorParams()
)
    # Get list of firms with vacancies
    hiring_firms = filter(f -> length(f.employees) < f.target_employees, firms)

    if isempty(hiring_firms)
        return
    end

    # Shuffle for fairness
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

    # ECONOMY-WIDE HIRING CAP: counter-cyclical matching speed
    n_unemployed_now = count(h -> !h.employed, households)
    unemp_rate_now = n_unemployed_now / max(length(households), 1)

    if unemp_rate_now > lm_params.high_unemp_threshold
        # High unemployment: many candidates, faster matching
        cap_rate = lm_params.cap_rate_high_unemp
    elseif unemp_rate_now > lm_params.moderate_unemp_threshold
        # Moderate slack: linear interpolation
        cap_rate = lm_params.cap_rate_moderate_unemp + (unemp_rate_now - lm_params.moderate_unemp_threshold) / (lm_params.high_unemp_threshold - lm_params.moderate_unemp_threshold) * (lm_params.cap_rate_high_unemp - lm_params.cap_rate_moderate_unemp)
    elseif unemp_rate_now < lm_params.frictional_threshold
        # Near frictional floor — almost no hiring allowed
        cap_rate = lm_params.cap_rate_frictional
    elseif unemp_rate_now < lm_params.very_tight_threshold
        # Extremely tight: severe matching friction
        cap_rate = lm_params.cap_rate_very_tight
    elseif unemp_rate_now < lm_params.tight_threshold
        # Very tight labor: harder to find candidates
        cap_rate = lm_params.cap_rate_tight
    else
        # Normal labor market
        cap_rate = lm_params.cap_rate_normal
    end
    max_hires_economy = max(lm_params.min_hires_economy, round(Int, length(households) * cap_rate))
    total_hired = 0

    # Match workers to firms
    for f in hiring_firms
        total_vacancies_count = f.target_employees - length(f.employees)

        # Hiring friction: firms can fill limited positions per period
        max_hires_this_period = max(lm_params.min_hires_per_firm, ceil(Int, total_vacancies_count * lm_params.max_vacancy_fill_rate))
        vacancies = min(total_vacancies_count, max_hires_this_period)

        for h in unemployed
            if vacancies <= 0
                break
            end

            # Skip if already hired this round
            if h.id in hired_set
                continue
            end

            # Sector compatibility check (Phase B)
            if sector_params.enabled
                worker_sectors = h.sector_skills
                if !(:general in worker_sectors) && !(f.sector in worker_sectors)
                    continue  # Worker doesn't have skills for this sector
                end
            end

            # Worker accepts if wage >= reservation wage
            if f.wage_offer >= h.reservation_wage
                # FRICTIONAL UNEMPLOYMENT: Workers need time between jobs
                if h.months_unemployed < lm_params.min_months_to_hire
                    continue  # Still in job transition
                end

                # HIRING FRICTION: Not every match succeeds
                if rand(rng) > lm_params.match_probability
                    continue  # Match failed
                end

                # Hire the worker
                push!(f.employees, h.id)
                h.employed = true
                h.employer_id = f.id
                h.wage = f.wage_offer
                h.months_unemployed = 0

                push!(hired_set, h.id)
                vacancies -= 1
                total_hired += 1

                # Economy-wide hiring cap reached
                if total_hired >= max_hires_economy
                    return
                end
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
    rng::AbstractRNG = Random.default_rng(),
    labor_market_params::LaborMarketParams = LaborMarketParams(),
    sector_params::SectorParams = SectorParams()
)
    # Phase 0: NATURAL SEPARATIONS (frictional unemployment source)
    household_by_id = Dict(h.id => h for h in households)
    firm_by_id = Dict(f.id => f for f in firms)

    for h in households
        if h.employed && h.employer_id !== nothing && h.employer_id > 0  # Not govt
            if rand(rng) < labor_market_params.natural_separation_rate
                # BUG 17 FIX: Originally 1.0%, then 1.3%, 1.4%.
                # BUG 24 FIX: Increased to 1.6%. With inventory-aware production,
                # the economy runs more efficiently (lower unemployment avg).
                # 1.6% creates ~15 separations/month with 3-month pipeline = ~45
                # unhireable (4.5% floor). US JOLTS shows ~3.5% monthly — still conservative.
                # Remove from firm's employee list
                if haskey(firm_by_id, h.employer_id)
                    emp_list = firm_by_id[h.employer_id].employees
                    idx = findfirst(==(h.id), emp_list)
                    if idx !== nothing
                        deleteat!(emp_list, idx)
                    end
                end
                h.employed = false
                h.employer_id = nothing
                h.wage = 0.0
                h.months_unemployed = 0
                h.months_at_job = 0
            end
        end
    end
    
    # Phase 1: Update expected demand for all firms
    for f in firms
        update_expected_demand!(f; lm_params=labor_market_params)
    end

    # Phase 2: Calculate target employees for all firms
    for f in firms
        f.target_employees = calculate_target_employees(f, params)
    end

    # Phase 3: Process layoffs (before hiring, so laid-off can be rehired)
    process_layoffs!(firms, households; lm_params=labor_market_params)

    # Phase 4: Process hiring
    process_hiring!(firms, households, params; rng=rng, lm_params=labor_market_params, sector_params=sector_params)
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
