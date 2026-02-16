# AI Disruption Mechanics for CrashLab
# Implements AI-driven labor market disruption for the 40-year scenario

"""
    AIDisruptionParams

Parameters controlling AI disruption mechanics (starts at year 40 / step 480).

# Fields
## Activation
- `enabled::Bool`: Whether AI disruption is active (default: false for backward compat)
- `start_step::Int`: Step when AI disruption begins (default: 480 = year 40)

## Layoff Mechanics
- `layoff_rate::Float64`: Total fraction of workers to lay off over disruption period (default: 0.25 = 25%)
- `layoff_ramp_years::Int`: Number of years over which layoffs ramp up (default: 5)
- `max_layoff_rate::Float64`: Maximum fraction of workers a firm can lay off per month during disruption (default: 0.05)
- `base_layoff_factor::Float64`: Base multiplier for firm layoff rate based on AI exposure (default: 0.5)
- `professional_heavy_multiplier::Float64`: Additional layoff multiplier for professional-heavy firms (default: 1.5)
- `stochastic_variation::Float64`: ± variation in layoff rates (default: 0.3 = ±30%)

## Productivity Surge
- `productivity_surge_factor::Float64`: Multiplier > 1.0 for remaining workers after AI layoffs (default: 1.1)
  - Means remaining workers are 10% MORE productive with AI assistance

## Professional Pride Friction
- `professional_pride_months::Int`: Months white-collar workers resist taking manual jobs (default: 12)

## Business Destruction
- `business_destruction_rate::Float64`: Annual bankruptcy rate for professional-heavy firms during AI era (default: 0.05)
- `professional_heavy_threshold::Float64`: White-collar fraction threshold for "professional-heavy" classification (default: 0.6 = 60%)

## AI-Native Firm Creation
- `ai_firm_creation_rate::Float64`: Fraction of new firms per year that are AI-native (default: 0.10)

## Government Spending Cap
- `govt_stimulus_cap_gdp_share::Float64`: Max annual stimulus as fraction of GDP (default: 0.10 = COVID level ~10%/year)

## Consumption Behavior (AI-Displaced Workers)
- `ai_displaced_consumption_rate::Float64`: Fraction of previous wage AI-displaced workers consume (default: 0.40 = 40%)
- `ai_displaced_consumption_floor_pct::Float64`: Consumption floor as fraction of avg wage for AI-displaced (default: 0.15 = 15%)

## Business Sentiment
- `sentiment_unemployment_weight::Float64`: How much unemployment changes affect sentiment (default: 2.0)
- `sentiment_spending_weight::Float64`: How much spending trends affect sentiment (default: 1.5)
- `sentiment_bankruptcy_weight::Float64`: How much firm failures affect sentiment (default: 1.0)
- `sentiment_ai_shock::Float64`: Direct sentiment hit from AI disruption (default: 0.3 = 30% drop)
- `sentiment_recovery_rate::Float64`: How fast sentiment recovers per month (default: 0.05)
- `sentiment_floor::Float64`: Minimum sentiment (default: 0.2)
- `sentiment_hiring_effect::Float64`: How much low sentiment reduces hiring targets (default: 0.5)
- `sentiment_investment_effect::Float64`: How much low sentiment reduces investment (default: 0.7)

## Defaults
- `default_ai_exposure::Float64`: Default AI exposure for firms without occupation data (default: 0.35)
"""
@kwdef struct AIDisruptionParams
    # Activation
    enabled::Bool = false                    # Disabled by default for backward compatibility
    start_step::Int = 480                   # Year 40 (480 months)
    
    # Layoff mechanics
    layoff_rate::Float64 = 0.25              # 25% of workers over disruption period
    layoff_ramp_years::Int = 5               # 5 years to reach full layoff rate
    max_layoff_rate::Float64 = 0.25          # Max 25% of firm per month during disruption (allow full layoff rate)
    base_layoff_factor::Float64 = 0.5        # Base multiplier for AI exposure → layoff rate
    professional_heavy_multiplier::Float64 = 2.5  # Additional layoffs for professional-heavy firms (increased)
    stochastic_variation::Float64 = 0.3       # ±30% stochastic variation in layoff rates
    
    # Productivity surge (remaining workers become more productive with AI)
    productivity_surge_factor::Float64 = 1.1  # 10% productivity boost for remaining workers
    
    # Professional pride friction (white-collar workers resist manual jobs)
    professional_pride_months::Int = 12       # 12 months holdout before accepting blue-collar
    
    # Business destruction (professional-heavy firms fail at higher rate)
    business_destruction_rate::Float64 = 0.05 # 5% annual bankruptcy rate for professional-heavy firms
    professional_heavy_threshold::Float64 = 0.6 # 60% white-collar threshold for "professional-heavy"
    
    # AI-native firm creation (new firms with 0-2 employees, high productivity)
    ai_firm_creation_rate::Float64 = 0.10    # 10% of new firms are AI-native
    
    # Government spending cap (COVID-level cap on stimulus)
    govt_stimulus_cap_gdp_share::Float64 = 0.10  # 10% of GDP per year max (COVID level)
    
    # Consumption behavior for AI-displaced workers (Phase 15 Fix A)
    # These workers know their jobs are permanently gone, so they cut consumption drastically
    ai_displaced_consumption_rate::Float64 = 0.40  # 40% of previous wage (vs 80% for regular unemployed)
    ai_displaced_consumption_floor_pct::Float64 = 0.15  # 15% of avg wage floor (vs 30% for regular)
    
    # Business sentiment parameters (Phase 15 Fix B)
    # Sentiment affects hiring and investment decisions
    sentiment_unemployment_weight::Float64 = 2.0   # Weight for unemployment change signal
    sentiment_spending_weight::Float64 = 1.5       # Weight for spending change signal
    sentiment_bankruptcy_weight::Float64 = 1.0     # Weight for bankruptcy signal
    sentiment_ai_shock::Float64 = 0.3             # Direct hit when AI disruption starts (30%)
    sentiment_recovery_rate::Float64 = 0.05       # Monthly recovery rate (5% toward normal)
    sentiment_floor::Float64 = 0.2                # Never go below 20% (panic floor)
    sentiment_hiring_effect::Float64 = 0.5        # At sentiment=0.5, hiring reduced 25%
    sentiment_investment_effect::Float64 = 0.7    # At sentiment=0.5, investment reduced 35%
    
    # Defaults
    default_ai_exposure::Float64 = 0.35      # Default for firms without occupation data
    
    # Housing Cascade: Rent Tiers (Phase 15)
    rent_downgrade_months::Int = 3           # Months unemployed before rent tier drops
    premium_rent_mult::Float64 = 1.5         # Premium tier multiplier
    standard_rent_mult::Float64 = 1.0       # Standard tier multiplier
    budget_rent_mult::Float64 = 0.5          # Budget tier multiplier
    
    # Housing Cascade: Rental Eviction (Phase 15)
    rent_delinquency_months::Int = 3         # Months of underpayment before eviction
    eviction_credit_lockout_months::Int = 24 # Months credit lockout after eviction
    eviction_moving_cost_months::Float64 = 1.0  # Moving cost in months of new (budget) rent
    max_rent_wealth_fraction::Float64 = 0.50 # Max fraction of wealth household will spend on rent per month
    
    # Housing Cascade: Enhanced Wealth Effect (Phase 15)
    ai_housing_wealth_effect_mult::Float64 = 2.5  # Multiply wealth effect during AI disruption
    underwater_consumption_penalty::Float64 = 0.30  # Additional penalty when underwater
    negative_equity_threshold::Float64 = 1.0   # LTV at which penalty kicks in
    
    # Housing Cascade: AI-Triggered Housing Crash (Phase 15)
    ai_housing_crash_trigger_unemployment::Float64 = 0.12  # 12% unemployment triggers crash
    ai_housing_crash_magnitude::Float64 = -0.25  # 25% price decline
    ai_housing_crash_duration_months::Int = 48    # 4-year decline
    
    # Housing Cascade: Institutional Home Buying (Phase 15)
    institutional_buy_rate::Float64 = 0.60   # Fraction of foreclosed homes bought by institutions
    distressed_discount::Float64 = 0.70      # Price as fraction of market value
    institutional_rent_premium::Float64 = 1.10  # Rent multiplier for institutional rentals
    institutional_profit_to_q5::Bool = true  # Profits flow to top quintile
    
    # Housing Cascade: Foreclosure Transition Shock (Phase 15)
    foreclosure_consumption_shock_months::Int = 3   # Duration of shock
    foreclosure_consumption_penalty::Float64 = 0.20  # Additional consumption cut
end

# Export the params type
export AIDisruptionParams

#==============================================================================#
# AI Exposure Calculation
#==============================================================================#

"""
    MACRO_CATEGORY_AI_EXPOSURE

Approximate AI exposure scores for the 8 macro occupation categories used in firm occupation_mix.
These are weighted averages of the SOC occupation AI exposures within each macro category.

Order: [mgmt_prof, edu_health, support_svc, office_admin, sales_svc, construction, prod_trans, other]
"""
const MACRO_CATEGORY_AI_EXPOSURE = [
    0.40,  # mgmt_prof - management + professional (mid-high exposure)
    0.30,  # edu_health - education + healthcare (lower exposure)
    0.25,  # support_svc - personal services (low-moderate)
    0.72,  # office_admin - very high ( clerical/administrative)
    0.42,  # sales_svc - moderate
    0.14,  # construction - low (manual labor)
    0.40,  # prod_trans - moderate (production + transport)
    0.30   # other - average
]

"""
    calculate_firm_ai_exposure(f::Firm; default_exposure::Float64=0.35) -> Float64

Calculate the weighted average AI exposure for a firm based on its occupation mix.
"""
function calculate_firm_ai_exposure(f::Firm; default_exposure::Float64=0.35)::Float64
    if isempty(f.occupation_mix)
        return default_exposure
    end
    
    total_exposure = 0.0
    for (i, share) in enumerate(f.occupation_mix)
        if i <= length(MACRO_CATEGORY_AI_EXPOSURE)
            total_exposure += share * MACRO_CATEGORY_AI_EXPOSURE[i]
        end
    end
    
    return total_exposure
end

"""
    is_professional_heavy(f::Firm; threshold::Float64=0.6) -> Bool

Returns true if firm has >threshold white-collar workers (mgmt_prof + office_admin).
"""
function is_professional_heavy(f::Firm; threshold::Float64=0.6)::Bool
    if isempty(f.occupation_mix) || length(f.occupation_mix) < 4
        return false
    end
    
    # mgmt_prof is index 1, office_admin is index 4
    white_collar = f.occupation_mix[1] + f.occupation_mix[4]
    return white_collar > threshold
end

#==============================================================================#
# AI Layoff Forcing Function
#==============================================================================#

"""
    apply_ai_layoffs!(economy::Economy, step::Int; rng::AbstractRNG=Random.default_rng())

Apply AI-driven layoffs to the economy.

# Algorithm
1. Only runs when AI disruption is enabled and we've passed start_step
2. Calculate current layoff pressure: ramps from 0% to layoff_rate over layoff_ramp_years
3. For each firm:
   - Calculate firm-specific layoff target based on firm's AI exposure score
   - Stochastic element: some firms hit harder than others
   - ALL firms lose at least some workers, professional-heavy firms lose most
4. Fire workers with highest AI exposure first
5. Mark displaced workers with ai_displaced = true and set pride holdout
"""
function apply_ai_layoffs!(economy::Economy, step::Int; rng::AbstractRNG=Random.default_rng())
    params = economy.ai_disruption
    
    # Handle case where params is nothing (not initialized)
    if params === nothing || !params.enabled || step < params.start_step
        return
    end
    
    # Reset diagnostics for this step
    economy.ai_layoffs_this_step = 0
    economy.pride_holdout_count = 0
    economy.white_collar_unemployed = 0
    economy.blue_collar_unemployed = 0
    
    # Count pride holdout and collar-type unemployed
    for h in economy.households
        if h.pride_holdout_remaining > 0
            economy.pride_holdout_count += 1
        end
        if !h.employed && h.labor_status == :unemployed
            if h.collar_type == :white
                economy.white_collar_unemployed += 1
            elseif h.collar_type == :blue
                economy.blue_collar_unemployed += 1
            end
        end
    end
    
    # Calculate how far we are into the disruption
    months_since_start = step - params.start_step
    ramp_months = params.layoff_ramp_years * 12
    
    if months_since_start < 0
        return
    end
    
    # Calculate current layoff pressure (ramps from 0 to layoff_rate)
    # Add 1 to months_since_start so first month gets some progress
    progress = min(1.0, (months_since_start + 1) / ramp_months)
    current_layoff_rate = params.layoff_rate * progress
    
    # Get active private firms (where layoffs make sense)
    active_firms = filter(f -> f.is_active && f.sector in (:private, :contractor), economy.firms)
    
    if isempty(active_firms)
        return
    end
    
    # Calculate total employees across all firms
    total_employees = sum(length(f.employees) for f in active_firms)
    
    if total_employees == 0
        return
    end
    
    # Get params for cleaner reference
    base_layoff_factor = params.base_layoff_factor
    professional_heavy_multiplier = params.professional_heavy_multiplier
    stochastic_variation = params.stochastic_variation
    max_layoff_rate = params.max_layoff_rate
    professional_heavy_threshold = params.professional_heavy_threshold
    default_ai_exposure = params.default_ai_exposure
    
    # Calculate how many workers to lay off this period
    # Spread layoffs across all firms based on their AI exposure
    for f in active_firms
        isempty(f.employees) && continue
        
        firm_ai_exposure = calculate_firm_ai_exposure(f; default_exposure=default_ai_exposure)
        
        # Base layoff rate for this firm based on its AI exposure
        # Higher AI exposure = higher layoff rate
        base_layoff_rate = current_layoff_rate * (base_layoff_factor + firm_ai_exposure)
        
        # Professional-heavy firms get additional layoffs
        if is_professional_heavy(f; threshold=professional_heavy_threshold)
            base_layoff_rate *= professional_heavy_multiplier
        end
        
        # Add stochastic variation (±variation%)
        stochastic_factor = (1.0 - stochastic_variation) + 2 * stochastic_variation * rand(rng)
        actual_layoff_rate = base_layoff_rate * stochastic_factor
        
        # Cap at max_layoff_rate per month during disruption
        actual_layoff_rate = min(actual_layoff_rate, max_layoff_rate)
        
        n_to_layoff = round(Int, length(f.employees) * actual_layoff_rate)
        n_to_layoff = max(0, min(n_to_layoff, length(f.employees) - 1))  # Keep at least 1 worker
        
        if n_to_layoff <= 0
            continue
        end
        
        # Get workers sorted by AI exposure (highest first)
        # Workers with higher AI exposure are replaced first
        worker_ids = copy(f.employees)
        worker_ai_exposures = [economy.households[wid].ai_exposure for wid in worker_ids]
        
        # Sort by AI exposure descending
        perm = sortperm(worker_ai_exposures, rev=true)
        sorted_workers = worker_ids[perm]
        
        # Lay off the highest AI exposure workers
        workers_to_layoff = sorted_workers[1:n_to_layoff]
        
        for wid in workers_to_layoff
            h = economy.households[wid]
            
            # Save previous wage BEFORE any changes (for consumption calculation)
            h.previous_wage = h.wage
            
            # Mark as AI displaced
            h.ai_displaced = true
            h.pride_holdout_remaining = params.professional_pride_months
            
            # Remove from firm
            filter!(id -> id != wid, f.employees)
            
            # Update household employment status
            h.employed = false
            h.employer_id = nothing
            h.months_unemployed = 0
            h.months_at_job = 0
            
            # Track diagnostics
            economy.ai_layoffs_this_step += 1
            economy.cumulative_ai_layoffs += 1
        end
        
        # CRITICAL: Set a PERMANENT headcount cap so calculate_target_employees can't rehire
        # This represents the structural reduction in labor demand from AI adoption
        # The cap only goes DOWN, never up — progressive AI adoption is irreversible
        new_cap = length(f.employees)
        if f.ai_headcount_cap < 0
            f.ai_headcount_cap = new_cap  # First time: set cap
        else
            f.ai_headcount_cap = min(f.ai_headcount_cap, new_cap)  # Only decrease
        end
        f.ai_adopted = true
        f.target_employees = new_cap
        
        # Apply productivity surge - remaining workers become more productive with AI
        old_employee_count = length(f.employees) + n_to_layoff
        new_employee_count = length(f.employees)
        
        if new_employee_count > 0 && n_to_layoff > 0
            # Productivity increases to compensate for fewer workers
            # Plus a surge factor to represent AI assistance
            productivity_boost = (old_employee_count / new_employee_count) * params.productivity_surge_factor
            f.productivity *= productivity_boost
        end
    end
end

#==============================================================================#
# Business Sentiment / Expectations
#==============================================================================#

"""
    update_business_sentiment!(economy::Economy)

Update business sentiment based on macro conditions.
Sentiment drives hiring and investment decisions — when firms see mass layoffs,
falling spending, and rising bankruptcies, they preemptively freeze hiring.

# Algorithm
1. Compute signals from unemployment rate change, spending change, bankruptcy count
2. Apply initial AI shock (one-time) when disruption starts
3. Blend negative signals with recovery toward 1.0
4. Clamp to [sentiment_floor, 1.0]
"""
function update_business_sentiment!(economy::Economy)
    params = economy.ai_disruption
    
    # Only run if AI disruption is active
    if params === nothing || !params.enabled
        return
    end
    
    # --- Compute current macro indicators ---
    n_employed = 0
    n_labor_force = 0
    total_spending = 0.0
    for h in economy.households
        if h.labor_status in (:employed, :unemployed)
            n_labor_force += 1
            if h.employed
                n_employed += 1
            end
        end
        total_spending += h.consumption
    end
    
    current_unemployment = n_labor_force > 0 ? 1.0 - (n_employed / n_labor_force) : 0.0
    
    # Count bankruptcies this step (firms that became inactive)
    current_bankruptcies = count(f -> !f.is_active for f in economy.firms)
    
    # --- Compute delta signals (negative = bad news) ---
    # Unemployment rising is bad
    unemployment_delta = current_unemployment - economy.prev_unemployment_rate
    unemployment_signal = max(0.0, unemployment_delta) * params.sentiment_unemployment_weight
    
    # Spending falling is bad (normalize by previous spending to get % change)
    spending_delta = economy.prev_total_spending > 0.0 ?
        (economy.prev_total_spending - total_spending) / economy.prev_total_spending : 0.0
    spending_signal = max(0.0, spending_delta) * params.sentiment_spending_weight
    
    # Rising bankruptcies are bad (compare to previous count)
    bankruptcy_delta = current_bankruptcies - economy.prev_bankruptcies
    bankruptcy_signal = max(0.0, Float64(bankruptcy_delta) / max(1.0, Float64(length(economy.firms)))) *
        params.sentiment_bankruptcy_weight
    
    # Total negative signal (capped at 1.0)
    total_negative = min(1.0, unemployment_signal + spending_signal + bankruptcy_signal)
    
    # --- Apply initial AI shock (one-time when disruption starts) ---
    if economy.step >= params.start_step && !economy.sentiment_ai_shock_applied
        economy.business_sentiment *= (1.0 - params.sentiment_ai_shock)
        economy.sentiment_ai_shock_applied = true
    end
    
    # --- Update sentiment ---
    # Drag down by negative signals, recover toward 1.0
    sentiment = economy.business_sentiment
    sentiment *= (1.0 - total_negative)
    
    # Recovery: slowly mean-revert toward 1.0
    sentiment += params.sentiment_recovery_rate * (1.0 - sentiment)
    
    # Clamp to valid range
    economy.business_sentiment = clamp(sentiment, params.sentiment_floor, 1.0)
    
    # --- Save current values for next step's delta computation ---
    economy.prev_unemployment_rate = current_unemployment
    economy.prev_total_spending = total_spending
    economy.prev_bankruptcies = current_bankruptcies
end

# Export helper functions
export calculate_firm_ai_exposure, is_professional_heavy, apply_ai_layoffs!, update_business_sentiment!
export trigger_ai_housing_crash!, check_and_trigger_ai_crash, distribute_institutional_rental_income!
