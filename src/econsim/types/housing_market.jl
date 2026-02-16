# Housing Market for economic simulation
# Phase 7: Home prices with leverage amplification

using Random: AbstractRNG, rand, randn

"""
    HousingMarketParams

Parameters for housing market dynamics and bubble/crash mechanics.

# Valuation & Appreciation
- `base_appreciation::Float64`: Normal annual appreciation rate (default: 0.04 = 4%)
- `appreciation_volatility::Float64`: Monthly std dev of price changes (default: 0.005)

# Homeownership
- `homeownership_rate::Float64`: Target fraction of households owning homes (default: 0.65)
- `initial_ltv_mean::Float64`: Mean initial LTV for new owners (default: 0.80)
- `initial_ltv_std::Float64`: Std dev of initial LTV (default: 0.10)
- `ltv_seasoning_rate::Float64`: Monthly LTV reduction from payments (default: 0.002)

# Bubble Detection
- `bubble_growth_threshold::Float64`: Annual growth above this = bubble (default: 0.10)
- `bubble_years_trigger::Int`: Consecutive years of high growth to trigger (default: 3)
- `price_to_income_bubble::Float64`: P/I ratio indicating bubble (default: 5.0)

# Crash Mechanics
- `crash_prob_base::Float64`: Monthly crash probability in bubble territory (default: 0.015)
- `crash_duration_years::Tuple{Float64,Float64}`: Min/max crash duration (default: (4.0, 6.0))
- `crash_magnitude_mean::Float64`: Mean crash magnitude (default: -0.27)
- `crash_magnitude_std::Float64`: Std dev of crash magnitude (default: 0.08)
- `crash_floor::Float64`: Minimum crash magnitude (default: -0.40)

# Wealth Effect
- `wealth_effect_mpc::Float64`: MPC on housing wealth changes (default: 0.07)
- `wealth_effect_loss_mult::Float64`: Losses hurt more (default: 1.3)

# Mortgage
- `mortgage_rate::Float64`: Annual mortgage interest rate (default: 0.065)
- `mortgage_term_years::Int`: Mortgage term in years (default: 30)
- `foreclosure_months::Int`: Months delinquent before foreclosure (default: 12)

# Notes
Based on Case-Shiller housing data and research from housing-bubble-history.md:
- 2006-2012: -27% peak-to-trough over 6 years
- Leverage amplification: 20% price drop = 100% equity loss at 80% LTV
- Housing wealth is 60-70% of median household net worth
"""
@kwdef struct HousingMarketParams
    # Valuation & Appreciation
    # NOTE: Historical US home appreciation is ~3-4%/year nominal.
    # Higher value compensates for occasional corrections in our stochastic model.
    base_appreciation::Float64 = 0.045       # 4.5%/year normal appreciation
    appreciation_volatility::Float64 = 0.004 # Monthly volatility (reduced for stability)
    
    # Homeownership
    homeownership_rate::Float64 = 0.65       # 65% target ownership rate
    initial_ltv_mean::Float64 = 0.80         # Mean LTV for new buyers
    initial_ltv_std::Float64 = 0.10          # Std dev of initial LTV
    ltv_seasoning_rate::Float64 = 0.002      # Monthly LTV reduction (principal paydown)
    
    # Bubble detection
    # NOTE: These thresholds determine when the market is considered "overheated"
    # Higher thresholds = less sensitive bubble detection = more stable baseline
    bubble_growth_threshold::Float64 = 0.12  # 12%+ annual = bubble territory (was 10%)
    bubble_years_trigger::Int = 4            # Years of overheating before risk (was 3)
    price_to_income_bubble::Float64 = 5.5    # Price/income ratio indicating bubble (was 5.0)
    
    # Crash mechanics (slower than stocks - Case-Shiller style)
    # NOTE: These are tuned for baseline stability. Real crashes are rare events.
    # In a 20-year baseline run, we expect 0-1 crashes. Crashes should be
    # triggered by external shocks in scenario runs, not random chance.
    crash_prob_base::Float64 = 0.002         # 0.2% monthly when in bubble (very rare)
    crash_duration_years_min::Float64 = 3.0  # Minimum crash duration
    crash_duration_years_max::Float64 = 5.0  # Maximum crash duration
    crash_magnitude_mean::Float64 = -0.20    # Mean crash: -20%
    crash_magnitude_std::Float64 = 0.05      # Std dev of crash magnitude
    crash_floor::Float64 = -0.30             # Maximum crash: -30%
    recovery_years::Float64 = 5.0            # Average recovery time
    
    # Wealth effect (stronger than stocks - housing is more of "real" wealth)
    wealth_effect_mpc::Float64 = 0.07        # 7% MPC on housing wealth
    wealth_effect_loss_mult::Float64 = 1.3   # Losses hurt 30% more
    
    # Mortgage
    mortgage_rate::Float64 = 0.065           # 6.5% annual rate
    mortgage_term_years::Int = 30            # 30-year mortgage
    foreclosure_months::Int = 12             # Months before foreclosure
    
    # Home-buying mechanism (BUG-002 fix: renters → homeowners)
    # Without this, homeownership can only decrease (foreclosures remove owners, nothing adds them)
    home_purchase_rate::Float64 = 0.008     # 0.8% of eligible renters buy per month (with ownership feedback)
    min_employment_months_to_buy::Int = 6   # Job stability requirement (months at current job)
    housing_turnover_rate::Float64 = 0.004  # 0.4%/month of homeowners sell & rebuy (~5%/yr, matches US)
    base_price_to_income::Float64 = 3.0      # Home price as multiple of annual income (US median ~3.2)
    min_down_payment_pct::Float64 = 0.20     # Minimum down payment (overridden by credit cycle LTV)
    
    # Phase 14: Speculation/momentum dynamics (Real US Economy preset)
    # Rising prices attract more buyers (FOMO), pushing prices higher
    speculation_momentum::Float64 = 0.0      # 0 = stable, 0.03 = realistic (housing slower than stocks)
    momentum_persistence::Float64 = 0.9      # Housing momentum is very sticky (slow to change)
end

"""
    HousingMarket

Aggregate housing market tracking home prices, bubbles, and crashes.

# Design
The housing market differs from stocks in key ways:
1. SLOWER dynamics (years, not months)
2. LEVERAGE amplification (mortgages magnify wealth effects)
3. REGIONAL effects (simplified to national index here)
4. CONSUMPTION impact larger (housing is primary wealth for middle class)

# Fields
## Price Levels
- `price_index::Float64`: National home price index (starts at 100)
- `last_index::Float64`: Index at end of last period
- `index_history::Vector{Float64}`: Last 36 months of index values

## Valuation
- `price_to_income::Float64`: Ratio of median home price to median income
- `median_home_value::Float64`: Median home value in economy

## Bubble State
- `bubble_months::Int`: Consecutive months in bubble territory
- `is_in_bubble::Bool`: Currently in bubble
- `is_crashing::Bool`: Currently in crash/correction
- `crash_remaining::Float64`: Remaining decline to play out
- `crash_duration_months::Int`: How long crash will last
- `crash_months_elapsed::Int`: Months into current crash
- `months_since_crash::Int`: Months since last crash started

## Returns
- `monthly_return::Float64`: Return this month
- `annual_return::Float64`: Rolling 12-month return
- `wealth_effect::Float64`: Consumption impact from home equity changes

## Foreclosures
- `foreclosures_this_month::Int`: Number of foreclosures this period
- `total_foreclosures::Int`: Cumulative foreclosures
"""
@kwdef mutable struct HousingMarket
    # Price levels
    price_index::Float64 = 100.0             # Current level (normalized, starts at 100)
    last_index::Float64 = 100.0              # Previous period
    
    # Index history (for annual return calculation - 36 months for housing)
    index_history::Vector{Float64} = Float64[]
    
    # Valuation
    price_to_income::Float64 = 3.5           # Normal ratio ~3.5
    median_home_value::Float64 = 0.0         # Set during initialization
    
    # Bubble state
    bubble_months::Int = 0                   # Consecutive bubble months
    is_in_bubble::Bool = false               # Currently bubbling
    is_crashing::Bool = false                # In active crash
    crash_remaining::Float64 = 0.0           # Remaining decline to occur
    crash_duration_months::Int = 0           # How long crash will play out
    crash_months_elapsed::Int = 0            # Months into current crash
    months_since_crash::Int = 120            # Start with no recent crash (10 years)
    
    # Returns
    monthly_return::Float64 = 0.0            # This month's return
    annual_return::Float64 = 0.04            # Rolling 12-month (starts at expected)
    wealth_effect::Float64 = 0.0             # Consumption impact
    
    # Foreclosures
    foreclosures_this_month::Int = 0         # This period
    total_foreclosures::Int = 0              # Cumulative
    
    # Aggregate tracking
    total_home_equity::Float64 = 0.0         # Sum of all household home equity
    total_mortgage_debt::Float64 = 0.0       # Sum of all mortgage balances
    avg_ltv::Float64 = 0.60                  # Average LTV across homeowners
    homeownership_rate::Float64 = 0.65       # Current ownership rate
    
    # Phase 14: Momentum state for speculation dynamics
    momentum_state::Float64 = 0.0            # Current momentum (-1 to 1, 0 = neutral)
    
    # Housing Cascade: Institutional Home Buying (Phase 15)
    institutional_units::Int = 0             # Number of units owned by institutional investors
    institutional_rental_income::Float64 = 0.0  # Total rental income from institutional units
end

"""
    initialize_housing_market!(market::HousingMarket, median_income::Float64, params::HousingMarketParams)

Initialize housing market with realistic starting values.
"""
function initialize_housing_market!(
    market::HousingMarket, 
    median_income::Float64,
    params::HousingMarketParams
)
    # Median home value = 3.5× median annual income (historical norm)
    annual_income = median_income * 12
    market.median_home_value = annual_income * 3.5
    market.price_to_income = 3.5
    
    market.price_index = 100.0
    market.last_index = 100.0
    
    # Initialize history with 36 months of flat index
    market.index_history = fill(100.0, 36)
    
    return market
end

"""
    calculate_mortgage_payment(principal::Float64, annual_rate::Float64, term_years::Int) -> Float64

Calculate monthly mortgage payment using standard amortization formula.
"""
function calculate_mortgage_payment(principal::Float64, annual_rate::Float64, term_years::Int)
    if principal <= 0
        return 0.0
    end
    
    monthly_rate = annual_rate / 12
    n_payments = term_years * 12
    
    if monthly_rate <= 0
        return principal / n_payments
    end
    
    # Standard amortization formula: P * r(1+r)^n / ((1+r)^n - 1)
    payment = principal * monthly_rate * (1 + monthly_rate)^n_payments / 
              ((1 + monthly_rate)^n_payments - 1)
    
    return payment
end

"""
    update_housing_market!(
        market::HousingMarket,
        median_income::Float64,
        params::HousingMarketParams,
        rng::AbstractRNG
    ) -> Float64

Update housing market for one period. Returns the wealth effect scaling factor.

# Process
1. Calculate normal appreciation (with noise)
2. Check for crash trigger (if in bubble)
3. Apply crash dynamics (if crashing) - SLOW Case-Shiller style
4. Update price index
5. Update bubble state
6. Calculate wealth effect multiplier
"""
function update_housing_market!(
    market::HousingMarket,
    median_income::Float64,
    params::HousingMarketParams,
    rng::AbstractRNG
)
    # --- 1. Store last index, update history ---
    market.last_index = market.price_index
    
    # Update history buffer (keep last 36 months for housing)
    push!(market.index_history, market.last_index)
    if length(market.index_history) > 36
        popfirst!(market.index_history)
    end
    index_12m_ago = length(market.index_history) >= 12 ? 
                    market.index_history[end - 11] : market.last_index
    
    # --- 2. Check crash trigger ---
    market.months_since_crash += 1
    
    # Only check for crash if in bubble AND enough time since last crash (5+ years)
    if !market.is_crashing && market.is_in_bubble && market.months_since_crash > 60
        # Calculate crash probability based on bubble severity
        crash_prob = params.crash_prob_base
        
        # Higher probability after extended bubble
        bubble_years = market.bubble_months / 12
        if bubble_years > params.bubble_years_trigger
            crash_prob *= (1.0 + 0.3 * (bubble_years - params.bubble_years_trigger))
        end
        
        # Higher probability if price-to-income is extreme
        if market.price_to_income > params.price_to_income_bubble
            pi_excess = (market.price_to_income - params.price_to_income_bubble) / params.price_to_income_bubble
            crash_prob *= (1.0 + pi_excess)
        end
        
        crash_prob = min(crash_prob, 0.10)  # Cap at 10% monthly
        
        # Roll for crash
        if rand(rng) < crash_prob
            # Trigger crash
            market.is_crashing = true
            market.months_since_crash = 0
            
            # Determine crash magnitude (normal distribution, clamped)
            crash_magnitude = params.crash_magnitude_mean + randn(rng) * params.crash_magnitude_std
            crash_magnitude = clamp(crash_magnitude, params.crash_floor, -0.10)
            
            market.crash_remaining = crash_magnitude
            
            # Housing crashes are SLOW (4-6 years)
            duration_years = params.crash_duration_years_min + 
                           rand(rng) * (params.crash_duration_years_max - params.crash_duration_years_min)
            market.crash_duration_months = round(Int, duration_years * 12)
            market.crash_months_elapsed = 0
        end
    end
    
    # --- 3. Calculate price change ---
    if market.is_crashing
        # During crash: gradual decline following Case-Shiller style curve
        market.crash_months_elapsed += 1
        
        # Non-linear crash curve: faster at start, slower at end
        # Uses a smoothed decline that's faster initially
        progress = market.crash_months_elapsed / max(market.crash_duration_months, 1)
        
        # S-curve for decline: d(t) = total * (3t² - 2t³) for smooth transition
        if progress <= 1.0
            # How much of total crash should have occurred by now
            cumulative_target = market.crash_remaining * (3 * progress^2 - 2 * progress^3)
            already_declined = (100.0 - market.price_index) / 100.0 * market.crash_remaining / 
                              min(market.crash_remaining, -0.01)  # Avoid division by small numbers
            
            # This month's decline
            crash_this_month = (cumulative_target - (100.0 - market.price_index) / 100.0 * 
                               (market.crash_remaining / min(market.crash_remaining, -0.01)))
        else
            crash_this_month = 0.0
        end
        
        # Simpler approach: distribute remaining crash over remaining months
        months_left = max(market.crash_duration_months - market.crash_months_elapsed + 1, 1)
        crash_this_month = market.crash_remaining / months_left
        
        market.price_index *= (1 + crash_this_month)
        market.crash_remaining -= crash_this_month
        
        # Check if crash complete
        if market.crash_months_elapsed >= market.crash_duration_months || abs(market.crash_remaining) < 0.001
            market.is_crashing = false
            market.crash_remaining = 0.0
            market.bubble_months = 0
            market.is_in_bubble = false
            market.momentum_state = -0.1  # Reset momentum to slightly negative post-crash
        end
        
        # Crash kills momentum (fear replaces greed)
        market.momentum_state *= 0.7  # Slower decay than stocks (housing is stickier)
    else
        # --- Phase 14: Housing Momentum/Speculation Dynamics ---
        # Rising prices attract more buyers, pushing prices higher
        # Housing momentum is slower but stickier than stocks
        if params.speculation_momentum > 0.0
            # Update momentum based on recent returns (FOMO effect)
            return_signal = market.annual_return  # Use annual return for slower housing dynamics
            momentum_input = return_signal * params.speculation_momentum
            
            # "Animal spirits" - random sentiment shocks (new developments, zoning changes, etc.)
            # Housing animal spirits are smaller but can still initiate cycles
            animal_spirits = randn(rng) * 0.01 * params.speculation_momentum
            momentum_input += animal_spirits
            
            # Momentum is very sticky in housing (people plan purchases over years)
            market.momentum_state = market.momentum_state * params.momentum_persistence + 
                                   momentum_input * (1 - params.momentum_persistence)
            
            # Clamp momentum to prevent runaway
            market.momentum_state = clamp(market.momentum_state, -0.15, 0.15)
        else
            # Reset momentum when momentum dynamics disabled
            market.momentum_state = 0.0
        end
        
        # Normal dynamics: appreciation with noise + momentum
        base_monthly = params.base_appreciation / 12
        momentum_boost = market.momentum_state * 1.0  # Stronger momentum effect
        monthly_appreciation = base_monthly + momentum_boost / 12
        noise = randn(rng) * params.appreciation_volatility
        
        price_change = monthly_appreciation + noise
        market.price_index *= (1 + price_change)
    end
    
    # Floor: index can't go below 40
    market.price_index = max(market.price_index, 40.0)
    
    # --- 4. Calculate returns ---
    market.monthly_return = (market.price_index - market.last_index) / max(market.last_index, 1.0)
    
    # Annual return (12-month rolling)
    if index_12m_ago > 0
        market.annual_return = (market.price_index - index_12m_ago) / index_12m_ago
    end
    
    # --- 5. Update price-to-income ratio ---
    annual_income = median_income * 12
    if annual_income > 0
        current_median_value = market.median_home_value * (market.price_index / 100.0)
        market.price_to_income = current_median_value / annual_income
    end
    
    # --- 6. Update bubble state ---
    if market.annual_return > params.bubble_growth_threshold || 
       market.price_to_income > params.price_to_income_bubble
        market.bubble_months += 1
        # Need sustained high growth (12+ months) to confirm bubble
        market.is_in_bubble = market.bubble_months >= 12
    else
        market.bubble_months = max(0, market.bubble_months - 1)  # Cool off slowly
        if market.bubble_months == 0
            market.is_in_bubble = false
        end
    end
    
    # --- 7. Calculate wealth effect multiplier ---
    # This will be used to scale home equity and consumption effects
    return market.monthly_return
end

"""
    update_household_housing!(
        h::Household,
        market::HousingMarket,
        params::HousingMarketParams
    )

Update a single household's housing values based on market changes.
Applies leverage amplification to home equity.
"""
function update_household_housing!(
    h,  # Household type (avoid circular dependency)
    market::HousingMarket,
    params::HousingMarketParams
)
    # Skip if not a homeowner
    if h.home_value <= 0
        return
    end
    
    # Scale home value with market
    scale_factor = market.price_index / market.last_index
    h.home_value *= scale_factor
    
    # Recalculate equity (mortgage balance unchanged by market)
    h.home_equity = h.home_value - h.mortgage_balance
    
    # Update LTV (leverage ratio)
    if h.home_value > 0
        h.ltv = h.mortgage_balance / h.home_value
    else
        h.ltv = 1.0
    end
end

"""
    process_mortgage_payment!(
        h::Household,
        params::HousingMarketParams
    ) -> Float64

Process monthly mortgage payment for a household.
Returns the amount paid (may be less than payment_due if household can't afford it).
"""
function process_mortgage_payment!(
    h,  # Household type (avoid circular dependency)
    params::HousingMarketParams
)
    if h.mortgage_balance <= 0 || h.mortgage_payment <= 0
        return 0.0
    end
    
    # Check if household can afford payment
    if h.wealth >= h.mortgage_payment
        # Full payment
        h.wealth -= h.mortgage_payment
        
        # Split into interest and principal
        monthly_rate = params.mortgage_rate / 12
        interest_portion = h.mortgage_balance * monthly_rate
        principal_portion = h.mortgage_payment - interest_portion
        
        # Reduce mortgage balance
        h.mortgage_balance = max(0.0, h.mortgage_balance - principal_portion)
        
        # Update equity
        h.home_equity = h.home_value - h.mortgage_balance
        
        # Update LTV
        if h.home_value > 0
            h.ltv = h.mortgage_balance / h.home_value
        end
        
        # Reset delinquency
        h.months_delinquent = 0
        
        return h.mortgage_payment
    else
        # Partial or no payment - becoming delinquent
        h.months_delinquent += 1
        
        # Try partial payment
        partial = min(h.wealth * 0.5, h.mortgage_payment)  # Pay what they can
        if partial > 0
            h.wealth -= partial
        end
        
        return partial
    end
end

"""
    process_foreclosure!(
        h::Household,
        market::HousingMarket,
        params::HousingMarketParams
    ) -> Bool

Check if household should be foreclosed and process it.
Returns true if foreclosure occurred.
"""
function process_foreclosure!(
    h,  # Household type (avoid circular dependency)
    market::HousingMarket,
    params::HousingMarketParams
)
    # Check foreclosure conditions
    if h.months_delinquent < params.foreclosure_months
        return false
    end
    
    if h.home_value <= 0
        return false
    end
    
    # Foreclosure: bank takes house
    # Household loses all equity (often negative in crashes)
    market.foreclosures_this_month += 1
    market.total_foreclosures += 1
    
    # Reset household housing status
    h.home_value = 0.0
    h.mortgage_balance = 0.0
    h.mortgage_payment = 0.0
    h.home_equity = 0.0
    h.ltv = 0.0
    h.months_delinquent = 0
    
    return true
end

"""
    process_home_purchases!(
        households::Vector,
        market::HousingMarket,
        housing_params::HousingMarketParams,
        banking_sector,
        unemployment_rate::Float64,
        rng::AbstractRNG;
        ai_disruption = nothing
    ) -> Int

Allow eligible renters to buy homes each month. Returns the number of purchases.

# Eligibility
- Renter (home_value == 0)
- Employed with job stability (months_at_job >= min_employment_months_to_buy)
- Has enough wealth for down payment
- No credit lockout from eviction

# Purchase Rate
Slightly procyclical: more buying when unemployment is low and credit is easy.
Base rate adjusted by ±30% based on economic conditions.

# Housing Cascade
- Credit lockout from eviction prevents home purchases
"""
function process_home_purchases!(
    households::Vector,
    market::HousingMarket,
    housing_params::HousingMarketParams,
    banking_sector,
    unemployment_rate::Float64,
    rng::AbstractRNG;
    ai_disruption = nothing
)
    n_purchases = 0

    # --- Homeownership feedback: auto-adjust purchase rate toward target ---
    # This is the key mechanism that stabilizes homeownership at the target rate.
    # Without feedback, purchases either outpace or undershoot foreclosures.
    current_ownership = count(h -> h.home_value > 0, households) / max(length(households), 1)
    target_ownership = housing_params.homeownership_rate  # default 0.65
    ownership_gap = target_ownership - current_ownership  # positive = buy more, negative = buy less

    # Strong exponential feedback: each 5pp above target halves rate, each 5pp below doubles
    ownership_factor = clamp(exp(ownership_gap * 14.0), 0.05, 4.0)

    # --- Determine effective purchase rate (procyclical) ---
    base_rate = housing_params.home_purchase_rate

    # Procyclical adjustment: more buying when unemployment is low, credit is easy
    # At 5% unemployment (healthy): no adjustment
    # At 3% unemployment (boom): +0.3 boost
    # At 10% unemployment (recession): -0.3 penalty
    unemp_adjustment = clamp((0.05 - unemployment_rate) * 6.0, -0.3, 0.3)

    # Credit cycle effect: easier credit = more buying
    credit_adjustment = banking_sector.credit_cycle_state * 0.3  # ±0.15 from credit cycle

    effective_rate = base_rate * (1.0 + unemp_adjustment + credit_adjustment) * ownership_factor
    effective_rate = clamp(effective_rate, 0.001, 0.015)  # Floor/ceiling for stability
    
    # --- Determine effective max LTV from banking sector ---
    effective_max_ltv = banking_sector.current_max_ltv
    effective_down_pct = 1.0 - effective_max_ltv  # e.g., 0.20 at 80% LTV
    effective_down_pct = max(effective_down_pct, housing_params.min_down_payment_pct * 0.5)  # Never below half of min
    
    # --- Collect eligible renters ---
    eligible = Int[]
    for (i, h) in enumerate(households)
        # === HOUSING CASCADE: CREDIT LOCKOUT CHECK ===
        # Eviction credit lockout prevents home purchases
        if ai_disruption !== nothing && ai_disruption.enabled
            if h.eviction_credit_lockout > 0
                continue  # Can't buy - credit locked out
            end
        end
        
        # Only employed workers with sufficient job stability can buy
        if h.home_value == 0.0 && h.employed && h.months_at_job >= housing_params.min_employment_months_to_buy
            annual_income = h.wage * 12
            home_price = annual_income * housing_params.base_price_to_income
            down_payment = home_price * effective_down_pct

            if h.wealth >= down_payment && home_price > 0
                push!(eligible, i)
            end
        end
    end
    
    isempty(eligible) && return 0
    
    # --- Randomly select buyers from eligible pool ---
    n_to_buy = round(Int, length(eligible) * effective_rate)
    n_to_buy = max(n_to_buy, 1)  # At least 1 if there are eligible renters
    n_to_buy = min(n_to_buy, length(eligible))
    
    # Shuffle and take first n_to_buy (Fisher-Yates partial shuffle)
    for i in 1:min(n_to_buy, length(eligible))
        j = rand(rng, i:length(eligible))
        eligible[i], eligible[j] = eligible[j], eligible[i]
    end
    
    total_new_mortgages = 0.0
    
    for k in 1:n_to_buy
        h = households[eligible[k]]
        
        # --- Calculate purchase details ---
        annual_income = h.wage * 12
        home_price = annual_income * housing_params.base_price_to_income
        
        # Scale with housing price index (homes cost more when market is up)
        home_price *= (market.price_index / 100.0)
        
        # Ensure reasonable price bounds
        home_price = max(home_price, market.median_home_value * 0.3)  # At least 30% of median
        home_price = min(home_price, market.median_home_value * 3.0)  # At most 300% of median
        
        down_payment = home_price * effective_down_pct
        
        # Double-check affordability after price index adjustment
        if h.wealth < down_payment || home_price <= 0
            continue
        end
        
        mortgage_amount = home_price - down_payment
        
        # Calculate monthly payment
        monthly_payment = calculate_mortgage_payment(
            mortgage_amount,
            housing_params.mortgage_rate,
            housing_params.mortgage_term_years
        )
        
        # Affordability check: payment shouldn't exceed 40% of monthly income
        if monthly_payment > h.wage * 0.40
            continue
        end
        
        # --- Execute purchase ---
        h.wealth -= down_payment
        h.home_value = home_price
        h.mortgage_balance = mortgage_amount
        h.mortgage_payment = monthly_payment
        h.ltv = mortgage_amount / home_price
        h.home_equity = home_price - mortgage_amount
        h.months_delinquent = 0
        
        total_new_mortgages += mortgage_amount
        n_purchases += 1
    end
    
    # --- Distribute new mortgages to banks by market share ---
    if total_new_mortgages > 0
        for bank in banking_sector.banks
            bank.mortgage_loans += total_new_mortgages * bank.market_share
            bank.assets = bank.mortgage_loans + bank.firm_loans
        end
    end
    
    return n_purchases
end

"""
    process_housing_turnover!(households, market, housing_params, banking_sector, rng)

Simulate housing turnover: some homeowners "sell and rebuy" (trade up/down).
This creates new mortgages and keeps the mortgage pool alive, preventing
the bank asset base from shrinking to zero as mortgages amortize.

In the US, ~5% of homes sell per year. When an owner sells:
1. Old mortgage is paid off (if any)
2. Owner receives proceeds (home_value - mortgage_balance)
3. Owner buys new home at current market price
4. New mortgage created (80% LTV on new price)

Net effect: refreshes the mortgage pool without changing homeownership rate.
"""
function process_housing_turnover!(
    households::Vector,
    market::HousingMarket,
    housing_params::HousingMarketParams,
    banking_sector,
    rng::AbstractRNG
)
    turnover_rate = housing_params.housing_turnover_rate
    n_turnover = 0
    total_new_mortgages = 0.0
    total_old_mortgages = 0.0
    
    for h in households
        if h.home_value > 0 && rand(rng) < turnover_rate
            # === Sell current home ===
            old_mortgage = h.mortgage_balance
            
            # Proceeds: home value minus mortgage payoff
            proceeds = h.home_value - h.mortgage_balance
            h.wealth += max(proceeds, 0.0)  # Add equity to wealth
            
            # === Buy new home at current market price ===
            annual_income = h.employed ? h.wage * 12 : h.prior_wage * 12
            new_price = annual_income * housing_params.base_price_to_income
            new_price *= (market.price_index / 100.0)
            new_price = clamp(new_price, market.median_home_value * 0.3, market.median_home_value * 3.0)
            
            # Down payment from proceeds/savings
            down_pct = 0.20
            down_payment = new_price * down_pct
            
            if h.wealth >= down_payment
                h.wealth -= down_payment
                new_mortgage = new_price - down_payment
                
                # Calculate new monthly payment
                monthly_payment = calculate_mortgage_payment(
                    new_mortgage,
                    housing_params.mortgage_rate,
                    housing_params.mortgage_term_years
                )
                
                h.home_value = new_price
                h.mortgage_balance = new_mortgage
                h.mortgage_payment = monthly_payment
                h.ltv = new_mortgage / new_price
                h.home_equity = new_price - new_mortgage
                h.months_delinquent = 0
                
                total_new_mortgages += new_mortgage
                # BUG 04 FIX: Only count old mortgage payoff for successful turnovers.
                # Previously this was accumulated for ALL attempts (including failed ones),
                # causing net_mortgage_change to incorrectly shrink bank balance sheets.
                total_old_mortgages += old_mortgage
                n_turnover += 1
            else
                # Can't afford new home — stay in current home (undo sale)
                # This is a simplification; they keep their old home
                h.wealth -= max(proceeds, 0.0)  # Undo the proceeds
                # Keep old home values unchanged
            end
        end
    end
    
    # Update bank balance sheets with net change in mortgages
    net_mortgage_change = total_new_mortgages - total_old_mortgages
    if abs(net_mortgage_change) > 0
        for bank in banking_sector.banks
            bank.mortgage_loans += net_mortgage_change * bank.market_share
            bank.mortgage_loans = max(bank.mortgage_loans, 0.0)  # Can't go negative
            bank.assets = bank.mortgage_loans + bank.firm_loans
        end
    end
    
    return n_turnover
end

"""
    calculate_housing_wealth_effect(
        households::Vector,
        market::HousingMarket,
        params::HousingMarketParams;
        ai_disruption = nothing
    ) -> Float64

Calculate total consumption impact from housing wealth changes.

# Housing Cascade: Enhanced Wealth Effect
- During AI disruption, wealth effect is multiplied (more cautious consumers)
- Underwater homeowners (LTV > 1.0) face additional consumption penalty
"""
function calculate_housing_wealth_effect(
    households::Vector,
    market::HousingMarket,
    params::HousingMarketParams;
    ai_disruption = nothing
)
    if isempty(households)
        return 0.0
    end
    
    # Calculate total equity change
    total_equity = 0.0
    for h in households
        if h.home_value > 0
            total_equity += h.home_equity
        end
    end
    
    # Base wealth effect multiplier
    wealth_mult = params.wealth_effect_mpc
    
    # === HOUSING CASCADE: ENHANCED WEALTH EFFECT ===
    # During AI disruption, amplify wealth effect (more cautious consumers)
    if ai_disruption !== nothing && ai_disruption.enabled
        wealth_mult *= ai_disruption.ai_housing_wealth_effect_mult
    end
    
    # Wealth effect based on market return
    if market.monthly_return >= 0
        # Gains: modest consumption boost
        market.wealth_effect = total_equity * market.monthly_return * wealth_mult
    else
        # Losses: larger consumption pullback (loss aversion)
        market.wealth_effect = total_equity * market.monthly_return * wealth_mult * params.wealth_effect_loss_mult
    end
    
    return market.wealth_effect
end

"""
    housing_market_statistics(market::HousingMarket) -> NamedTuple

Return summary statistics for the housing market.
"""
function housing_market_statistics(market::HousingMarket)
    return (
        price_index = market.price_index,
        price_to_income = market.price_to_income,
        annual_return = market.annual_return,
        is_in_bubble = market.is_in_bubble,
        is_crashing = market.is_crashing,
        bubble_months = market.bubble_months,
        months_since_crash = market.months_since_crash,
        wealth_effect = market.wealth_effect,
        foreclosures_this_month = market.foreclosures_this_month,
        total_foreclosures = market.total_foreclosures,
        homeownership_rate = market.homeownership_rate,
        avg_ltv = market.avg_ltv,
        total_home_equity = market.total_home_equity,
        total_mortgage_debt = market.total_mortgage_debt
    )
end

#==============================================================================#
# Housing Cascade: AI-Triggered Housing Crash
#==============================================================================#

"""
    trigger_ai_housing_crash!(
        market::HousingMarket,
        ai_params
    )

Trigger a housing market crash when AI disruption unemployment exceeds threshold.
This is the deterministic crash trigger for the housing cascade.
"""
function trigger_ai_housing_crash!(
    market::HousingMarket,
    ai_params
)
    # Only trigger if not already crashing
    if market.is_crashing
        return false
    end
    
    # Set crash parameters
    market.is_crashing = true
    market.crash_remaining = ai_params.ai_housing_crash_magnitude
    market.crash_duration_months = ai_params.ai_housing_crash_duration_months
    market.crash_months_elapsed = 0
    market.months_since_crash = 0
    
    return true
end

"""
    check_and_trigger_ai_crash(
        market::HousingMarket,
        unemployment_rate::Float64,
        ai_params
    ) -> Bool

Check if AI unemployment threshold is exceeded and trigger housing crash.
Returns true if crash was triggered.
"""
function check_and_trigger_ai_crash(
    market::HousingMarket,
    unemployment_rate::Float64,
    ai_params
)::Bool
    # Only during AI disruption
    if !ai_params.enabled
        return false
    end
    
    # Check if unemployment exceeds trigger threshold
    if unemployment_rate >= ai_params.ai_housing_crash_trigger_unemployment
        return trigger_ai_housing_crash!(market, ai_params)
    end
    
    return false
end

"""
    distribute_institutional_rental_income!(
        market::HousingMarket,
        households::Vector{Household},
        ai_params
    )

Distribute institutional rental income to Q5 households.
This represents PE firms/landlords collecting rent from institutional rentals.
"""
function distribute_institutional_rental_income!(
    market::HousingMarket,
    households::Vector{Household},
    ai_params
)
    # Only distribute if enabled and there are institutional units
    if !ai_params.enabled || market.institutional_units <= 0
        return
    end
    
    # Institutional profit goes to top quintile (Q5)
    q5_households = filter(h -> h.wealth_quintile == 5, households)
    
    if isempty(q5_households)
        return
    end
    
    # Distribute institutional rental income proportionally to Q5 wealth
    total_q5_wealth = sum(h.wealth for h in q5_households)
    
    if total_q5_wealth <= 0
        return
    end
    
    # Add institutional rental income to housing market total
    # (this was already calculated in step_phases)
    institutional_income = market.institutional_rental_income
    
    if institutional_income <= 0
        return
    end
    
    for h in q5_households
        wealth_share = h.wealth / total_q5_wealth
        income = institutional_income * wealth_share
        h.wealth += income
        h.income += income
    end
    
    # Reset institutional rental income for next period
    market.institutional_rental_income = 0.0
end
