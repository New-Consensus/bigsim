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
const MAX_LAYOFF_RATE = 0.02  # Conservative layoff rate — prevents cascading layoff spirals at scale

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
    α = recent >= older ? 0.40 : EMA_ALPHA  # Faster response to rising sales
    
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
    # When at full capacity with no inventory, sales don't reflect true demand.
    # The firm is SUPPLY-CONSTRAINED: it sells everything it produces but can't
    # see how much MORE it could sell. Using past sales as demand forecast
    # creates a trap: low production → low sales → low expected demand → 
    # low hiring → low production → ...
    #
    # Fix: When supply-constrained, set expected demand to AT LEAST current
    # production capacity. The firm knows demand >= what it sold (which = what
    # it could produce). True demand is likely even higher.
    
    if f.capacity_utilization > 0.90 && f.inventory < 1.0
        # Supply-constrained: expected demand is at least production capacity
        production_capacity = length(f.employees) * f.productivity
        # Assume true demand is above what we could produce.
        # MARGIN-GATED (after settling period): Once the firm has enough history
        # (age > 12 months), gate expansion by profitability. This prevents the
        # init-period overshoot where all firms expand simultaneously, driving
        # unemployment to ~2% and triggering a wage-price spiral at scale.
        # In the first 12 months, use conservative fixed expansion (10%)
        # because profit/revenue aren't meaningful until circular flow stabilizes.
        revenue = max(f.revenue, 1.0)
        profit_margin = f.profit / revenue
        if f.age <= 12
            # Early period: conservative fixed expansion rate
            capacity_demand = production_capacity * 1.10
        elseif profit_margin > 0.05
            # Profitable: expand proportional to margin strength
            expansion_rate = min(0.15, profit_margin * 0.8)  # Cap at 15%, scales with margin
            capacity_demand = production_capacity * (1.0 + expansion_rate)
        else
            # Low/negative margins: don't expand beyond actual sales
            capacity_demand = base_demand
        end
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
    
    # BUG FIX: Self-employed firms are 1-person operations. The minimum of 5
    # was forcing them to grow from 1 to 3+ employees, absorbing 28+ workers
    # from the hiring pool and competing with firms that actually need workers.
    if f.sector == :self_employed
        raw_target = max(1, ceil(Int, raw_target_float))  # Self-employed: min 1
    else
        raw_target = max(5, ceil(Int, raw_target_float))  # Other firms: min 5
    end
    
    # === FINANCIAL DISTRESS ADJUSTMENT (BUG FIX) ===
    # Firms in financial trouble should cut workers to survive, not maintain
    # workforce while bleeding to death.
    
    distress_factor = 1.0
    min_employees = f.sector == :self_employed ? 1 : 3  # Self-employed: 1, others: 3
    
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
        if f.months_insolvent > 12 || f.sector == :self_employed
            min_employees = 1  # Skeleton crew / self-employed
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
            # Maintain at least 90% of current workforce.
            # Balance: 95% was too sticky (low utilization, low margins),
            # 85% was too aggressive (high unemployment). 90% is the sweet spot.
            cash_floor = max(min_employees, round(Int, length(f.employees) * 0.90))
            raw_target = max(raw_target, cash_floor)
        end
        
        if months_of_cash > 6.0 && avg_profit(f) > 0  # Very healthy
            # Expand: target 1% above current (invest in growth)
            growth_target = round(Int, length(f.employees) * 1.01)
            raw_target = max(raw_target, growth_target)
        end
    end
    
    # Current target (or current employees if no target set)
    current_target = f.target_employees > 0 ? f.target_employees : max(min_employees, length(f.employees))
    
    # Smooth adjustment: blend old and new target
    # Asymmetric: moderately faster adjustment DOWN (firms must cut costs to survive)
    # Slower adjustment UP (hiring takes time)
    # CALIBRATION: Slower downward adjustment prevents cascading layoff spirals.
    # When all firms fire simultaneously, lost wages → lost demand → more firing.
    # Slower firing gives the economy time to find equilibrium without overreacting.
    if raw_target < current_target
        # MARGIN-RESPONSIVE ADJUSTMENT SPEED: Firms with deeply negative margins
        # cut faster to stop the bleeding. This prevents the 10K init transient
        # where firms slowly bleed for 100+ months, accumulating government debt
        # and dragging unemployment upward. Key insight: it's better to do a
        # faster, shallower correction than a slow, deep recession.
        revenue_check = max(f.revenue, 1.0)
        current_margin = f.profit / revenue_check
        
        if f.months_insolvent > 6
            blended = 0.80 * current_target + 0.20 * raw_target  # Distressed but slow
            max_change_rate = 0.08  # 8% max cut per period for distressed firms
        elseif current_margin < -0.05
            # Deeply unprofitable (margin < -5%): cut faster to survive
            blended = 0.85 * current_target + 0.15 * raw_target
            max_change_rate = 0.07  # 7% max cut — urgency without panic
        else
            blended = 0.90 * current_target + 0.10 * raw_target  # Gradual adjustment
            max_change_rate = 0.05  # 5% max cut per period — prevents cascading layoffs
        end
    else
        # Growing: gradual (85%/15%) - hiring takes time (recruitment, training, onboarding)
        # Slower hiring prevents the economy from overshooting below natural unemployment,
        # which triggers wage-price spirals that inevitably end in recession.
        blended = 0.85 * current_target + 0.15 * raw_target
        max_change_rate = 0.10  # 10% max growth per period (measured expansion)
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
    # PERFORMANCE: Use direct vector indexing instead of Dict.
    # Household IDs match vector indices (set in initialize_economy).
    n_hh = length(households)
    
    for f in firms
        n_current = length(f.employees)
        target = f.target_employees
        
        if n_current <= target
            # No layoffs needed
            continue
        end
        
        # Calculate how many to lay off
        excess = n_current - target
        
        # Phase 5: Sector-aware layoff speed
        # Contractors with government contracts fire at 70% of normal speed
        # (government contracts come with obligations — can't just dump workers)
        effective_layoff_rate = MAX_LAYOFF_RATE
        if f.sector == :contractor && f.govt_contract_share > 0.4
            effective_layoff_rate = MAX_LAYOFF_RATE * 0.70  # 70% of normal speed
        end
        
        # Limit to max layoff rate of workforce per period
        max_layoffs = max(1, ceil(Int, n_current * effective_layoff_rate))
        n_to_layoff = min(excess, max_layoffs)
        
        # Select workers to lay off (last hired first - LIFO)
        # Workers are at the end of the employees vector (most recent hires)
        for _ in 1:n_to_layoff
            if isempty(f.employees)
                break
            end
            
            # Remove last employee (most recently hired)
            worker_id = pop!(f.employees)
            
            # Update household status (direct vector access)
            if 1 <= worker_id <= n_hh
                h = households[worker_id]
                h.employed = false
                if h.labor_status == :caregiver
                    h.labor_status = :unemployed  # Partner lost job, caregiver enters labor force
                else
                    h.labor_status = :unemployed  # Phase 13: sync labor_status
                end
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
    
    # PERFORMANCE: Build unemployed index vector instead of filter() (avoids 20K allocation).
    # Collect indices of unemployed households, then shuffle indices.
    # Phase 13: Only include :unemployed status (not :caregiver or :discouraged — 
    # they are not in the labor force and not looking for work).
    _unemployed_indices = Int[]
    sizehint!(_unemployed_indices, length(households) ÷ 10)  # ~10% expected
    for i in eachindex(households)
        h = households[i]
        if !h.employed && h.labor_status == :unemployed
            push!(_unemployed_indices, i)
        end
    end
    
    n_unemployed_now = length(_unemployed_indices)
    if n_unemployed_now == 0
        return
    end
    
    # Shuffle for fair matching
    shuffle!(rng, _unemployed_indices)
    
    # Track which workers have been hired this round
    hired_set = Set{Int}()
    
    # ECONOMY-WIDE HIRING CAP
    unemp_rate_now = n_unemployed_now / max(length(households), 1)
    
    # HIRING FRICTION: Real labor markets have significant search/matching delays.
    # Average time to fill a vacancy is ~36 days (~1.2 months). Only 40-60% of
    # vacancies fill in any given month. This, combined with natural separations
    # (~1-2% of workers/month), creates frictional unemployment of ~4-5%.
    #
    # The cap must balance two forces:
    # 1. Enough hiring to offset separations (prevent drift to 8%+)
    # 2. Slow enough matching to maintain frictional floor (~4%)
    #
    # With ~14-19 separations/month (1.5-2% of ~950 employed) and 50% match
    # probability, we need ~28-38 hiring attempts/month at equilibrium to 
    # replace separations. But we want some NET unemployment accumulation
    # to maintain the frictional floor, so the cap should be BELOW full
    # replacement at low unemployment.
    # Calibration: With ~18K employed, separations are ~270-360/month (1.5-2%).
    # With 50% match probability, we need cap to allow ~600-800 attempts/month
    # at equilibrium (4-5% unemp). At 20K households, that's cap_rate ~0.03-0.04.
    # Below 4% unemp: cap must be BELOW replacement to create frictional floor.
    # Above 7% unemp: fast recovery to prevent permanent recession.
    if unemp_rate_now > 0.09
        cap_rate = 0.060  # High unemployment: rapid recovery
    elseif unemp_rate_now > 0.07
        cap_rate = 0.045 + (unemp_rate_now - 0.07) / 0.02 * 0.015
    elseif unemp_rate_now > 0.06
        cap_rate = 0.040  # Moderate slack: healthy hiring
    elseif unemp_rate_now > 0.05
        cap_rate = 0.035  # Above target: solid hiring
    elseif unemp_rate_now > 0.04
        # Near target range (4-5%): hiring roughly matches separations
        cap_rate = 0.030
    elseif unemp_rate_now > 0.03
        # Below target: tighten to let unemployment rise toward 4%
        cap_rate = 0.022
    elseif unemp_rate_now > 0.02
        # Well below target: restrict hiring significantly
        cap_rate = 0.015
    else
        # Extremely low (<2%): strong friction — frictional floor enforcement
        cap_rate = 0.010
    end
    # Floor of 12: prevents total hiring freeze. With 50% match probability,
    # floor of 12 yields ~6 actual hires/month — a bare minimum.
    max_hires_economy = max(12, round(Int, length(households) * cap_rate))
    total_hired = 0
    
    # Match workers to firms
    for f in hiring_firms
        total_vacancies = f.target_employees - length(f.employees)
        
        # Hiring friction: firms can fill at most 2 positions per month or 30% of vacancies
        # Job search, interviews, onboarding take time — you can't hire instantly
        max_hires_this_period = max(2, ceil(Int, total_vacancies * 0.30))
        vacancies = min(total_vacancies, max_hires_this_period)
        
        for _ui in _unemployed_indices
            h = households[_ui]
            if vacancies <= 0
                break
            end
            
            # Skip if already hired this round
            if h.id in hired_set
                continue
            end
            
            # Worker accepts if wage >= reservation wage
            if f.wage_offer >= h.reservation_wage
                # HIRING FRICTION: Not every match succeeds (interviews, skill mismatches)
                match_prob = 0.50  # 50% of eligible matches hire
                if rand(rng) > match_prob
                    continue  # Match failed — try next worker
                end
                
                # Hire the worker
                push!(f.employees, h.id)
                h.employed = true
                h.labor_status = :employed  # Phase 13: sync labor_status
                h.employer_id = f.id
                h.wage = f.wage_offer
                h.months_unemployed = 0
                
                push!(hired_set, h.id)
                vacancies -= 1
                total_hired += 1
                
                # Economy-wide hiring cap reached
                if total_hired >= max_hires_economy
                    return  # Stop all hiring this period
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
    rng::AbstractRNG = Random.default_rng()
)
    # Phase 0: NATURAL SEPARATIONS (frictional unemployment source)
    # Even in a booming economy, ~1% of workers are separated each month:
    # firm restructuring, geographic moves, contract endings, personal reasons.
    # Without this, unemployment hits 0% during booms, causing unsustainable
    # wage growth. This creates a constant inflow into unemployment,
    # maintaining the ~4-5% frictional floor.
    # PERFORMANCE: Build firm lookup Dict once with sizehint instead of 2 separate Dicts
    # (household_by_id eliminated — h.id == vector index)
    firm_by_id = Dict{Int, Firm}()
    sizehint!(firm_by_id, length(firms))
    for f in firms
        firm_by_id[f.id] = f
    end
    
    for h in households
        if h.employed && h.employer_id !== nothing && h.employer_id > 0  # Not govt
            # Phase 4: Determine separation rate based on sector
            sep_rate = 0.020  # Default private sector
            f = get(firm_by_id, h.employer_id, nothing)
            if f !== nothing
                emp_sector = f.sector
                if emp_sector == :government
                    sep_rate = 0.01  # Government: very stable employment
                elseif emp_sector == :nonprofit
                    sep_rate = 0.008  # Nonprofits: mission-driven retention
                elseif emp_sector == :religious
                    sep_rate = 0.005  # Religious: extremely stable (vocational)
                elseif emp_sector == :self_employed
                    sep_rate = 0.002  # Self-employed: you do not randomly fire yourself
                end
            end
            
            if rand(rng) < sep_rate
                # Remove from firm's employee list
                if f !== nothing
                    emp_list = f.employees
                    idx = findfirst(==(h.id), emp_list)
                    if idx !== nothing
                        deleteat!(emp_list, idx)
                    end
                end
                h.employed = false
                h.labor_status = :unemployed  # Phase 13: sync labor_status
                h.employer_id = nothing
                h.wage = 0.0
                h.months_unemployed = 0
                h.months_at_job = 0
            end
        end
    end
    
    # Phase 4: Filter firms for market-driven labor dynamics
    # Non-private firms (government, nonprofit, religious) are managed in their
    # own specialized phases (15b, 15c, 15d) — they don't respond to market demand.
    private_sector_firms = filter(f -> f.sector in (:private, :contractor, :self_employed), firms)
    
    # Phase 1: Update expected demand for private sector firms only
    for f in private_sector_firms
        update_expected_demand!(f)
    end
    
    # Phase 2: Calculate target employees for private sector firms only
    for f in private_sector_firms
        f.target_employees = calculate_target_employees(f, params)
        
        # Phase 5: Cap contractor hiring based on initial establishment size
        # Government contracts specify staffing levels — contractors can't unilaterally
        # grow their workforce beyond contract scope. Limits positive feedback loop
        # where more capacity -> more contract share -> more revenue -> more hiring.
        if f.sector == :contractor && f.initial_employees > 0
            max_contractor_target = round(Int, f.initial_employees * 1.2)  # 20% growth cap (Phase 5: tighter)
            f.target_employees = min(f.target_employees, max_contractor_target)
            
            # Phase 5 FIX: If actual employees EXCEED the cap (e.g. from job search poaching),
            # force target well below current to trigger layoffs back to cap.
            if length(f.employees) > max_contractor_target
                f.target_employees = max_contractor_target - 1  # Force layoffs toward cap
            end
        end
    end
    
    # Phase 3: Process layoffs (private sector only)
    process_layoffs!(private_sector_firms, households)
    
    # Phase 4: Process hiring (PRIVATE sector firms only — non-private hire in Phases 15b/c/d)
    process_hiring!(private_sector_firms, households, params; rng=rng)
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
