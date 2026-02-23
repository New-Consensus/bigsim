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
    _raw_demand_target(f::Firm, params::EconomyParams) -> Int

Calculate base target from expected demand and productivity.
Self-employed firms have a minimum of 1; other firms minimum 5.
"""
function _raw_demand_target(f::Firm, params::EconomyParams)
    desired_output = f.expected_demand * (1.0 + params.output_buffer)
    raw_target_float = desired_output / max(f.productivity, 0.01)
    raw_target_float = min(raw_target_float, 500.0)  # Cap to prevent overflow

    if f.sector == :self_employed
        return max(1, ceil(Int, raw_target_float))
    else
        return max(5, ceil(Int, raw_target_float))
    end
end

"""
    _apply_distress_adjustment(raw_target::Int, f::Firm) -> (target::Int, min_employees::Int)

Reduce target for firms in financial distress.
- Negative cash: 10-30% reduction based on severity
- Long-term insolvency (>6 months): up to 40% additional cuts
Also adjusts min_employees downward for severely distressed firms.
"""
function _apply_distress_adjustment(raw_target::Int, f::Firm)
    distress_factor = 1.0
    min_employees = f.sector == :self_employed ? 1 : 3

    if f.cash < 0
        cash_severity = min(1.0, abs(f.cash) / 1000.0)
        distress_factor *= (1.0 - 0.30 * cash_severity)
    end

    if f.months_insolvent > 6
        insolvency_severity = min(1.0, (f.months_insolvent - 6) / 12.0)
        distress_factor *= (1.0 - 0.40 * insolvency_severity)

        if f.months_insolvent > 12 || f.sector == :self_employed
            min_employees = 1
        else
            min_employees = 2
        end
    end

    adjusted = max(min_employees, round(Int, raw_target * distress_factor))
    return (adjusted, min_employees)
end

"""
    _apply_recovery_floor(target::Int, f::Firm, min_employees::Int) -> Int

Profitable firms with healthy cash maintain or grow their workforce,
even when EMA-based demand hasn't caught up yet. This prevents
recessions from becoming permanent (demand targets ratchet down and never recover).
"""
function _apply_recovery_floor(target::Int, f::Firm, min_employees::Int)
    if f.profit > 0 && f.cash > 0
        wage_bill = length(f.employees) * f.wage_offer
        months_of_cash = wage_bill > 0 ? f.cash / wage_bill : 10.0

        if months_of_cash > 3.0
            cash_floor = max(min_employees, round(Int, length(f.employees) * 0.90))
            target = max(target, cash_floor)
        end

        if months_of_cash > 6.0 && avg_profit(f) > 0
            growth_target = round(Int, length(f.employees) * 1.01)
            target = max(target, growth_target)
        end
    end
    return target
end

"""
    _smooth_target_transition(raw_target::Int, f::Firm, min_employees::Int) -> Int

Blend old and new targets with asymmetric speed:
- Shrinking: margin-responsive speed (distressed firms cut faster)
- Growing: gradual (hiring takes time for recruitment/training/onboarding)
Enforces max change rate per period to prevent cascading layoff spirals.
"""
function _smooth_target_transition(raw_target::Int, f::Firm, min_employees::Int)
    current_target = f.target_employees > 0 ? f.target_employees : max(min_employees, length(f.employees))

    if raw_target < current_target
        revenue_check = max(f.revenue, 1.0)
        current_margin = f.profit / revenue_check

        if f.months_insolvent > 6
            blended = 0.80 * current_target + 0.20 * raw_target
            max_change_rate = 0.08
        elseif current_margin < -0.05
            blended = 0.85 * current_target + 0.15 * raw_target
            max_change_rate = 0.07
        else
            blended = 0.90 * current_target + 0.10 * raw_target
            max_change_rate = 0.05
        end
    else
        blended = 0.85 * current_target + 0.15 * raw_target
        max_change_rate = 0.10
    end

    max_change = max(1, round(Int, current_target * max_change_rate))

    if blended > current_target
        smoothed = min(blended, current_target + max_change)
    else
        smoothed = max(blended, current_target - max_change)
    end

    return max(min_employees, round(Int, smoothed))
end

"""
    calculate_target_employees(f::Firm, params::EconomyParams) -> Int

Calculate the target number of employees based on expected demand AND financial health.

Orchestrates four sub-functions:
1. `_raw_demand_target` — base target from expected demand / productivity
2. `_apply_distress_adjustment` — reduce target for financially distressed firms
3. `_apply_recovery_floor` — profitable firms maintain/grow workforce
4. `_smooth_target_transition` — asymmetric blending to prevent cascading layoffs
"""
function calculate_target_employees(f::Firm, params::EconomyParams;
                                     business_sentiment::Float64 = 1.0,
                                     ai_disruption = nothing)
    raw_target = _raw_demand_target(f, params)
    adjusted_target, min_employees = _apply_distress_adjustment(raw_target, f)
    floored_target = _apply_recovery_floor(adjusted_target, f, min_employees)
    smoothed = _smooth_target_transition(floored_target, f, min_employees)
    
    # Business Sentiment: when sentiment < 1.0, firms preemptively reduce hiring.
    # This is the "headlines" mechanism — firms see mass layoffs and freeze hiring
    # even if their own demand hasn't dropped yet. Creates coordinated contraction.
    if business_sentiment < 1.0 && ai_disruption !== nothing
        sentiment_factor = 1.0 - (1.0 - business_sentiment) * ai_disruption.sentiment_hiring_effect
        smoothed = round(Int, smoothed * sentiment_factor)
    end
    
    # AI Disruption: enforce permanent headcount cap
    # Once a firm has adopted AI and reduced headcount, it CANNOT rehire back above the cap.
    # The cap may decrease further in subsequent AI layoff rounds, but never increases.
    # This is the key mechanism that makes AI layoffs permanent — without it,
    # demand-driven target calculation immediately rehires laid-off workers.
    if f.ai_headcount_cap >= 0
        smoothed = min(smoothed, f.ai_headcount_cap)
    end
    
    return smoothed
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
function process_layoffs!(
    firms::Vector{Firm},
    households::Vector{Household};
    labor_params::LaborForceParams = LaborForceParams(),
    rng::AbstractRNG = Random.default_rng(),
)
    # PERFORMANCE: Use direct vector indexing instead of Dict.
    # Household IDs match vector indices (set in initialize_economy).
    n_hh = length(households)
    # Phase 3: Use labor-force semantics (status-based employed count), not
    # household-income semantics (`h.employed` includes caregivers). This keeps
    # feasibility control aligned with hard-invariant U3/LFPR definitions.
    n_employed_status = count(h -> h.labor_status == :employed, households)
    n_unemployed_status = count(h -> h.labor_status == :unemployed, households)
    labor_force_now = n_employed_status + n_unemployed_status
    u3_now = labor_force_now > 0 ? n_unemployed_status / labor_force_now : 0.0
    lfpr_now = labor_force_now / max(n_hh, 1)
    u3_gap = max(0.0, u3_now - labor_params.feasible_u3_ceiling)
    u3_layoff_dampening = 1.0 / (1.0 + labor_params.feasibility_feedback_gain * u3_gap)^2
    hard_u3_guard = 0.35
    u3_emergency_pressure = clamp(
        u3_gap / max(hard_u3_guard - labor_params.feasible_u3_ceiling, 1.0e-9),
        0.0,
        1.0,
    )
    # Phase 3: Under severe U3 stress near the emergency LFPR floor, preserve
    # incumbent jobs so labor-state feasibility is not lost via forced downsizing.
    lfpr_floor_distance = max(0.0, lfpr_now - labor_params.feasible_lfpr_floor_emergency)
    lfpr_safety = clamp(lfpr_floor_distance / 0.03, 0.0, 1.0)
    collapse_preservation = (1.0 - u3_emergency_pressure * (1.0 - lfpr_safety))^2
    # Phase 3: At the U3 hard-feasibility frontier (near 35%) and near the
    # emergency LFPR floor, fully suppress incremental layoffs from this channel.
    # This avoids deterministic employment-stock erosion when labor-force
    # headroom is too thin to absorb additional unemployment.
    if u3_emergency_pressure > 0.75 && lfpr_floor_distance < 0.03
        collapse_preservation = 0.0
    end
    caregiver_unemployment_risk = 1.0 / (1.0 + labor_params.feasibility_feedback_gain * u3_gap)^2
    lfpr_headroom = max(0.0, lfpr_now - labor_params.feasible_lfpr_floor_emergency)
    lfpr_headroom_scale = clamp(lfpr_headroom / 0.05, 0.0, 1.0)
    displacement_to_discouraged_prob = clamp(
        (1.0 - caregiver_unemployment_risk) * lfpr_headroom_scale,
        0.0,
        0.95,
    )
    _route_discouraged(worker_id::Int, p::Float64) = begin
        p <= 0.0 && return false
        p >= 1.0 && return true
        bucket = mod(worker_id * 7919 + 104729, 10_000) / 10_000
        return bucket < p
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

        # Phase 5: Sector-aware layoff speed
        # Contractors with government contracts fire at a dampened rate
        # (government contracts come with obligations — can't just dump workers)
        effective_layoff_rate = labor_params.max_layoff_rate
        if f.sector == :contractor && f.govt_contract_share > 0.4
            effective_layoff_rate = labor_params.max_layoff_rate * labor_params.contractor_layoff_dampening
        end
        effective_layoff_rate *= u3_layoff_dampening * collapse_preservation
        
        # Use expected layoffs with stochastic rounding so the layoff channel
        # can taper to zero under U3 stress instead of forcing at least one
        # layoff per overstaffed firm each month.
        expected_layoffs = max(0.0, n_current * effective_layoff_rate)
        max_layoffs = floor(Int, expected_layoffs)
        if rand(rng) < (expected_layoffs - max_layoffs)
            max_layoffs += 1
        end
        if max_layoffs <= 0
            continue
        end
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
                    # Under severe U3 stress and while LFPR has emergency-floor
                    # headroom, route some displacements to discouraged to avoid
                    # unemployment-stock feedback loops.
                    if _route_discouraged(worker_id, displacement_to_discouraged_prob)
                        h.labor_status = :discouraged
                    else
                        h.labor_status = rand(rng) < caregiver_unemployment_risk ? :unemployed : :discouraged
                    end
                else
                    # Apply the same bounded U3-pressure routing for non-caregivers.
                    h.labor_status = _route_discouraged(worker_id, displacement_to_discouraged_prob) ? :discouraged : :unemployed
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
    match_prob = if unemp_rate_now > 0.18
        0.95
    elseif unemp_rate_now > 0.12
        0.85
    elseif unemp_rate_now > 0.08
        0.75
    else
        0.60
    end
    
    # HIRING CAP: Scale-aware friction to maintain frictional unemployment at ~4-5%.
    #
    # Math: With N employed and ~1.5% average monthly separation rate (weighted
    # across sectors: private 2%, govt 1%, nonprofit 0.8%, etc.), monthly
    # separations ≈ 0.015 * N_employed. With 50% match probability, we need
    # hiring_attempts ≈ 2 * separations at equilibrium to replace them.
    #
    # At 4-5% unemployment (target): hiring should roughly match separations.
    # Below 4%: hiring < separations (friction pushes unemp back up).
    # Above 5%: hiring > separations (recovery pulls unemp back down).
    #
    # For 20K households with ~18K employed: separations ≈ 270/month.
    # Need cap ≈ 540 attempts → cap_rate ≈ 0.027 at equilibrium.
    # For 1K households with ~950 employed: separations ≈ 14/month.
    # Need cap ≈ 28 attempts → cap_rate ≈ 0.028 at equilibrium.
    # Rates are scale-independent; floor handles very small economies.
    if unemp_rate_now > 0.09
        cap_rate = 0.100  # High unemployment: stronger recovery hiring
    elseif unemp_rate_now > 0.07
        cap_rate = 0.075 + (unemp_rate_now - 0.07) / 0.02 * 0.025
    elseif unemp_rate_now > 0.06
        cap_rate = 0.062  # Moderate slack: strong hiring
    elseif unemp_rate_now > 0.05
        cap_rate = 0.052  # Above target: solid recovery
    elseif unemp_rate_now > 0.04
        # Target range (4-5%): hiring roughly matches separations
        cap_rate = 0.033
    elseif unemp_rate_now > 0.03
        # Below target: tighten to let unemployment rise toward 4%
        cap_rate = 0.022
    elseif unemp_rate_now > 0.02
        # Well below target: significantly restrict hiring
        cap_rate = 0.016
    else
        # Extremely low (<2%): strong friction — frictional floor enforcement
        cap_rate = 0.011
    end
    max_hires_economy = max(12, round(Int, length(households) * cap_rate))
    # Phase 3: emergency hiring throughput when unemployment stock is deeply elevated.
    if unemp_rate_now > 0.10
        stress_uplift = clamp((unemp_rate_now - 0.10) / 0.10, 0.0, 1.0)
        emergency_cap = round(Int, length(households) * (0.10 + 0.10 * stress_uplift))
        max_hires_economy = max(max_hires_economy, emergency_cap)
    end
    total_hired = 0
    
    # Match workers to firms
    for f in hiring_firms
        total_vacancies = f.target_employees - length(f.employees)
        
        # Hiring friction: firms can fill at most 2 positions per month or 35% of vacancies
        # Job search, interviews, onboarding take time — you can't hire instantly
        max_hires_this_period = max(2, ceil(Int, total_vacancies * 0.35))
        if unemp_rate_now > 0.10
            stress_uplift = clamp((unemp_rate_now - 0.10) / 0.10, 0.0, 1.0)
            max_hires_this_period = max(max_hires_this_period, ceil(Int, total_vacancies * (0.65 + 0.30 * stress_uplift)))
        end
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
    labor_force_params::LaborForceParams = LaborForceParams(),
    rng::AbstractRNG = Random.default_rng(),
    business_sentiment::Float64 = 1.0,
    ai_disruption = nothing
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

    # Phase 3: damp unemployment inflows when U3 is already above the
    # feasibility ceiling, so separation mechanics do not force impossible
    # labor-state trajectories.
    # Keep U3/LFPR feedback aligned to contract semantics.
    n_employed_status = count(h -> h.labor_status == :employed, households)
    n_unemployed_status = count(h -> h.labor_status == :unemployed, households)
    n_households = max(length(households), 1)
    labor_force_now = n_employed_status + n_unemployed_status
    u3_now = labor_force_now > 0 ? n_unemployed_status / labor_force_now : 0.0
    lfpr_now = labor_force_now / n_households
    u3_gap = max(0.0, u3_now - labor_force_params.feasible_u3_ceiling)
    u3_separation_dampening = 1.0 / (1.0 + labor_force_params.feasibility_feedback_gain * u3_gap)^2
    hard_u3_guard = 0.35
    u3_emergency_pressure = clamp(
        u3_gap / max(hard_u3_guard - labor_force_params.feasible_u3_ceiling, 1.0e-9),
        0.0,
        1.0,
    )
    # Phase 3: mirror layoff preservation in natural separations when U3 is high
    # and LFPR is close to the emergency floor.
    lfpr_floor_distance = max(0.0, lfpr_now - labor_force_params.feasible_lfpr_floor_emergency)
    lfpr_safety = clamp(lfpr_floor_distance / 0.03, 0.0, 1.0)
    collapse_preservation = (1.0 - u3_emergency_pressure * (1.0 - lfpr_safety))^2
    # Mirror layoff hard-frontier protection for natural separations.
    if u3_emergency_pressure > 0.75 && lfpr_floor_distance < 0.03
        collapse_preservation = 0.0
    end
    caregiver_unemployment_risk = 1.0 / (1.0 + labor_force_params.feasibility_feedback_gain * u3_gap)^2
    lfpr_headroom = max(0.0, lfpr_now - labor_force_params.feasible_lfpr_floor_emergency)
    lfpr_headroom_scale = clamp(lfpr_headroom / 0.05, 0.0, 1.0)
    displacement_to_discouraged_prob = clamp(
        (1.0 - caregiver_unemployment_risk) * lfpr_headroom_scale,
        0.0,
        0.95,
    )
    _route_discouraged(worker_id::Int, p::Float64) = begin
        p <= 0.0 && return false
        p >= 1.0 && return true
        bucket = mod(worker_id * 7919 + 104729, 10_000) / 10_000
        return bucket < p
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
            sep_rate *= u3_separation_dampening * collapse_preservation
            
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
                if h.labor_status == :caregiver
                    # Mirror layoff behavior: when U3 is already elevated,
                    # separations should not force caregivers into job search.
                    if _route_discouraged(h.id, displacement_to_discouraged_prob)
                        h.labor_status = :discouraged
                    else
                        h.labor_status = rand(rng) < caregiver_unemployment_risk ? :unemployed : :discouraged
                    end
                else
                    h.labor_status = _route_discouraged(h.id, displacement_to_discouraged_prob) ? :discouraged : :unemployed
                end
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
        f.target_employees = calculate_target_employees(f, params;
            business_sentiment=business_sentiment, ai_disruption=ai_disruption)
        # Phase 3 emergency feasibility guard:
        # when U3 is near hard-fail and LFPR is close to the floor, avoid
        # abrupt target cuts that can trigger reinforcing layoff spirals.
        if u3_now > labor_force_params.feasible_u3_ceiling &&
           lfpr_now < (labor_force_params.feasible_lfpr_floor_emergency + 0.08)
            u3_emergency_pressure = clamp(
                (u3_now - labor_force_params.feasible_u3_ceiling) /
                max(0.35 - labor_force_params.feasible_u3_ceiling, 1.0e-9),
                0.0,
                1.0,
            )
            lfpr_safety = clamp(
                (lfpr_now - labor_force_params.feasible_lfpr_floor_emergency) / 0.03,
                0.0,
                1.0,
            )
            # Keep demand targeting active, but sharply limit cuts as the state
            # approaches hard-feasibility limits. At the frontier, freeze target
            # to current headcount so private targets cannot force a layoff spiral.
            preserve_share = if u3_emergency_pressure > 0.75 && lfpr_safety < 0.55
                1.0
            else
                1.0 - 0.005 * u3_emergency_pressure * (1.0 - lfpr_safety)^2
            end
            emergency_target_floor = round(Int, length(f.employees) * clamp(preserve_share, 0.0, 1.0))
            f.target_employees = max(f.target_employees, emergency_target_floor)
        end
        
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
    process_layoffs!(private_sector_firms, households; labor_params=labor_force_params, rng=rng)
    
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
