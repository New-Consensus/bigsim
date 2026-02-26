# Stock market index for economic simulation
# Phase 6: Aggregate stock market with bubble/crash dynamics

using Random: AbstractRNG, rand, randn

"""
    StockMarketParams

Parameters for stock market dynamics and bubble/crash mechanics.

# Valuation
- `base_pe::Float64`: Historical average P/E ratio (default: 17.0)
- `earnings_smoothing::Float64`: EMA alpha for smoothing earnings (default: 0.2)

# Bubble Detection
- `pe_bubble_threshold::Float64`: P/E above this = bubble territory (default: 25.0)
- `pe_severe_bubble::Float64`: P/E above this = severe bubble (default: 35.0)
- `growth_bubble_threshold::Float64`: Annual growth above this = bubble (default: 0.15)
- `bubble_years_trigger::Int`: Consecutive years of high growth to trigger (default: 3)

# Crash Mechanics
- `crash_prob_base::Float64`: Monthly crash probability in bubble territory (default: 0.02)
- `crash_prob_severe::Float64`: Monthly crash probability in severe bubble (default: 0.08)
- `crash_mean::Float64`: Mean crash magnitude (default: -0.35)
- `crash_std::Float64`: Standard deviation of crash magnitude (default: 0.10)
- `crash_floor::Float64`: Minimum crash magnitude (default: -0.55)
- `recovery_years::Float64`: Years for typical recovery (default: 4.0)

# Wealth Effect
- `wealth_effect_mpc::Float64`: MPC on paper gains (default: 0.03)
- `wealth_effect_loss_mult::Float64`: Losses hurt more (asymmetric, default: 1.5)

# Notes
Based on historical data from stock-bubble-history.md research:
- 1929: P/E ~30, crash -89%
- 2000 (dot-com): P/E ~45, crash -49%  
- 2008: P/E ~28, crash -57%
- Average P/E at peaks: ~25-35, crashes: -35% to -57% typically
"""
@kwdef struct StockMarketParams
    # Valuation
    base_pe::Float64 = 17.0              # Historical average (Shiller CAPE ~16-17)
    earnings_smoothing::Float64 = 0.20   # EMA alpha for earnings
    
    # Bubble detection
    pe_bubble_threshold::Float64 = 25.0  # Elevated territory
    pe_severe_bubble::Float64 = 35.0     # Severe bubble
    growth_bubble_threshold::Float64 = 0.15  # 15%+ annual growth
    bubble_years_trigger::Int = 3        # Years of overheating
    
    # Crash mechanics
    crash_prob_base::Float64 = 0.02      # 2% monthly when in bubble
    crash_prob_severe::Float64 = 0.08    # 8% monthly when severe
    crash_mean::Float64 = -0.35          # Mean crash: -35%
    crash_std::Float64 = 0.10            # Std dev of crash magnitude
    crash_floor::Float64 = -0.55         # Maximum crash: -55%
    recovery_years::Float64 = 4.0        # Average recovery time
    
    # Wealth effect
    wealth_effect_mpc::Float64 = 0.03    # 3% MPC on paper gains
    wealth_effect_loss_mult::Float64 = 1.5  # Losses hurt 50% more
    
    # Normal dynamics
    base_return::Float64 = 0.10          # 10% annual expected return
    volatility::Float64 = 0.04           # 4% monthly std dev
    pe_adjustment_speed::Float64 = 0.10  # Speed of P/E adjustment to target
    
    # Phase 14: Speculation/momentum dynamics (Real US Economy preset)
    # When prices rise, FOMO brings in more buyers, pushing prices higher
    speculation_momentum::Float64 = 0.0   # 0 = no momentum (stable), 0.05 = realistic
    momentum_persistence::Float64 = 0.8   # How sticky is momentum (0-1)

    # Earnings proxy for stock valuation
    # Actual firm profits can be negative; this uses revenue × margin for stability
    # Real S&P 500 margins average ~10-12% historically
    earnings_margin_proxy::Float64 = 0.10 # 10% normalized margin for valuation
end

"""
    StockMarket

Aggregate stock market index tracking valuation and bubble dynamics.

# Design
The stock market is driven by two components:
1. Corporate earnings (fundamentals)
2. P/E ratio (valuation/sentiment)

Market cap = earnings × P/E
Index = market_cap / initial_market_cap × 100

P/E naturally mean-reverts to base_pe (~17) but can deviate during bubbles.

# Fields
## Index Levels
- `price_index::Float64`: Current index level (starts at 100)
- `last_index::Float64`: Index at end of last period
- `index_history::Vector{Float64}`: Last 12 months of index values

## Valuation
- `total_earnings::Float64`: Total corporate earnings (smoothed)
- `pe_ratio::Float64`: Current P/E ratio
- `total_market_cap::Float64`: Total market capitalization
- `initial_market_cap::Float64`: Market cap at initialization (for index scaling)

## Bubble State
- `bubble_months::Int`: Consecutive months in bubble territory
- `is_in_bubble::Bool`: Currently in bubble
- `is_crashing::Bool`: Currently in crash/correction
- `crash_remaining::Float64`: Remaining crash to play out
- `months_since_crash::Int`: Months since last crash started

## Returns
- `monthly_return::Float64`: Return this month
- `annual_return::Float64`: Rolling 12-month return
- `wealth_effect::Float64`: Consumption impact from paper gains/losses
"""
@kwdef mutable struct StockMarket
    # Index levels
    price_index::Float64 = 100.0         # Current level (normalized, starts at 100)
    last_index::Float64 = 100.0          # Previous period
    
    # Index history (for annual return calculation)
    index_history::Vector{Float64} = Float64[]  # Last 12 months
    
    # Valuation
    total_earnings::Float64 = 0.0        # Smoothed corporate earnings
    pe_ratio::Float64 = 17.0             # Price-to-earnings
    total_market_cap::Float64 = 0.0      # Market cap
    initial_market_cap::Float64 = 0.0    # For index normalization
    
    # Bubble state
    bubble_months::Int = 0               # Consecutive bubble months
    is_in_bubble::Bool = false           # Currently bubbling
    is_crashing::Bool = false            # In active crash
    crash_remaining::Float64 = 0.0       # Remaining decline to occur
    crash_duration_months::Int = 0       # How long crash will play out
    crash_months_elapsed::Int = 0        # Months into current crash
    months_since_crash::Int = 60         # Start with no recent crash
    
    # Returns
    monthly_return::Float64 = 0.0        # This month's return
    annual_return::Float64 = 0.10        # Rolling 12-month (starts at expected)
    wealth_effect::Float64 = 0.0         # Consumption impact
    
    # Tracking
    total_dividends_paid::Float64 = 0.0  # Dividends this period
    total_buybacks_this_period::Float64 = 0.0  # Buyback dollar value this period
    cumulative_buybacks::Float64 = 0.0         # Running total of all buybacks

    # Phase 14: Momentum state for speculation dynamics
    momentum_state::Float64 = 0.0        # Current momentum (-1 to 1, 0 = neutral)
end

# ============================================================
# Time-Varying Buyback Rate Schedule
# ============================================================

# Historical US stock buyback evolution (annual rate as fraction of market cap).
# SEC Rule 10b-18 (1982) created a safe harbor for buybacks, but they remained
# modest until the late 1990s. Buybacks exploded post-2004 as companies shifted
# from dividends to repurchases for tax efficiency.
#
# Sources:
#   - S&P Global: S&P 500 buyback quarterly reports
#   - Lazonick (2014): "Profits Without Prosperity" — buyback history
#   - Fed Flow of Funds: Corporate equity retirement data
#   - Grullon & Michaely (2002): "Dividends, Share Repurchases, and the Substitution Hypothesis"
#
# The rate represents annual share count reduction / market cap shrinkage.
# In the model, this shrinks initial_market_cap (the denominator), making
# the same earnings support a higher index.
const BUYBACK_RATE_SCHEDULE = [
    # (year, annual_rate) — rate applies from this year until the next entry
    (1986, 0.005),   # Pre-Rule 10b-18 era: buybacks rare, ~0.5%/yr
    (1995, 0.015),   # Early adoption: buybacks growing, ~1.5%/yr
    (2000, 0.025),   # Dot-com era: tax efficiency drives adoption, ~2.5%/yr
    (2005, 0.035),   # Bush tax cuts + profit recovery, ~3.5%/yr
    (2010, 0.045),   # Post-GFC: QE era, record buybacks, ~4.5%/yr
    (2018, 0.050),   # Tax Cuts and Jobs Act: repatriation fuels buybacks, ~5.0%/yr
]

"""
    get_buyback_rate(sim_step::Int) -> Float64

Return the annual buyback rate (fraction of market cap) for the given
simulation step. Buybacks were negligible before the mid-1990s and grew
dramatically after 2005. Step function based on historical data.
"""
function get_buyback_rate(sim_step::Int)
    sim_year = 1986 + (sim_step - 1) ÷ 12

    rate = BUYBACK_RATE_SCHEDULE[1][2]  # fallback to earliest
    for (year, r) in BUYBACK_RATE_SCHEDULE
        if sim_year >= year
            rate = r
        else
            break
        end
    end
    return rate
end

"""
    initialize_stock_market!(market::StockMarket, initial_earnings::Float64)

Initialize stock market with realistic starting values.
"""
function initialize_stock_market!(market::StockMarket, initial_earnings::Float64)
    market.total_earnings = max(initial_earnings, 1.0)
    market.pe_ratio = 17.0
    market.total_market_cap = market.total_earnings * market.pe_ratio
    market.initial_market_cap = market.total_market_cap  # For index normalization
    market.price_index = 100.0  # Index normalized to 100 at start
    market.last_index = 100.0
    
    # Initialize history with 12 months of flat index
    market.index_history = fill(100.0, 12)
    
    return market
end

"""
    update_stock_market!(
        market::StockMarket,
        current_earnings::Float64,
        params::StockMarketParams,
        rng::AbstractRNG
    ) -> Float64

Update stock market for one period. Returns the wealth effect (paper gains/losses).

# Process
1. Smooth earnings (EMA)
2. Determine target P/E (with mean reversion + noise)
3. Check for crash trigger (if in bubble)
4. Apply crash dynamics (if crashing)
5. Calculate new market cap = earnings × P/E
6. Update index proportionally to market cap change
7. Update bubble state
8. Calculate wealth effect for consumption
"""
function update_stock_market!(
    market::StockMarket,
    current_earnings::Float64,
    params::StockMarketParams,
    rng::AbstractRNG;
    sim_step::Union{Int, Nothing} = nothing
)
    # --- 1. Smooth earnings (prevent noise from driving prices) ---
    if market.total_earnings <= 0
        market.total_earnings = max(current_earnings, 1.0)
    else
        market.total_earnings = market.total_earnings * (1 - params.earnings_smoothing) +
                                max(current_earnings, 1.0) * params.earnings_smoothing
    end
    market.total_earnings = max(market.total_earnings, 1.0)  # Floor
    
    # --- 2. Store last index, update history ---
    market.last_index = market.price_index
    
    # Update history buffer (keep last 12 months)
    push!(market.index_history, market.last_index)
    if length(market.index_history) > 12
        popfirst!(market.index_history)
    end
    index_12m_ago = length(market.index_history) >= 12 ? 
                    market.index_history[1] : market.last_index
    
    # --- 3. Check crash trigger ---
    market.months_since_crash += 1
    
    if !market.is_crashing && market.is_in_bubble && market.months_since_crash > 60  # 5-year cooldown (markets take years to re-bubble)
        # Determine crash probability: PROGRESSIVE with bubble size
        # Key insight: small overvaluations correct gradually. Big bubbles are fragile.
        # Probability starts near zero and ramps up with how far above threshold we are.
        #
        # bubble_intensity = 0 at threshold, 1 at severe_bubble
        # crash_prob scales as intensity^2 (quadratic) — slow start, fast ramp
        #
        # Example with base_pe=17, threshold=22, severe=32:
        #   P/E 22 → intensity 0.0 → prob ~0%     (just crossed, very stable)
        #   P/E 24 → intensity 0.2 → prob ~0.08%   (barely frothy)
        #   P/E 27 → intensity 0.5 → prob ~0.5%    (getting bubbly)
        #   P/E 30 → intensity 0.8 → prob ~1.3%    (fragile)
        #   P/E 32 → intensity 1.0 → prob ~2%      (severe, will pop soon)
        #   P/E 35+ → intensity >1 → prob ~3-10%   (extreme, almost certain to pop)
        
        bubble_range = max(params.pe_severe_bubble - params.pe_bubble_threshold, 1.0)
        bubble_intensity = (market.pe_ratio - params.pe_bubble_threshold) / bubble_range
        bubble_intensity = max(0.0, bubble_intensity)  # Can go above 1.0 for extreme bubbles
        
        # Progressive ramp with floor: starts low, accelerates with bubble size
        # Floor of 0.2% monthly (~2.4% annual) just for being in bubble territory
        # Then ramps up quadratically toward crash_prob_base at severe level
        floor_prob = 0.003  # 0.3% monthly (~3.5% annual) background risk for being overvalued
        if bubble_intensity >= 1.0
            crash_prob = params.crash_prob_severe * bubble_intensity  # Accelerates beyond severe
        else
            crash_prob = floor_prob + params.crash_prob_base * bubble_intensity * bubble_intensity
        end
        
        # Duration matters too: longer bubbles are more fragile
        # But gentler than before — 25% boost after trigger period (was 50%)
        if market.bubble_months > params.bubble_years_trigger * 12
            duration_factor = 1.0 + 0.25 * min((market.bubble_months - params.bubble_years_trigger * 12) / 24.0, 2.0)
            crash_prob *= duration_factor
        end
        
        # Roll for crash
        if rand(rng) < crash_prob
            # Trigger crash
            market.is_crashing = true
            market.months_since_crash = 0
            
            # Determine crash magnitude (normal distribution, clamped)
            crash_magnitude = params.crash_mean + randn(rng) * params.crash_std
            crash_magnitude = clamp(crash_magnitude, params.crash_floor, -0.15)
            
            market.crash_remaining = crash_magnitude
            market.crash_duration_months = rand(rng, 2:6)  # 2-6 months
            market.crash_months_elapsed = 0
        end
    end
    
    # --- 4. Calculate target P/E and apply dynamics ---
    if market.is_crashing
        # During crash: P/E drops sharply, then index falls
        market.crash_months_elapsed += 1
        
        # Apply crash to index directly
        crash_this_month = market.crash_remaining / max(market.crash_duration_months - market.crash_months_elapsed + 1, 1)
        market.price_index *= (1 + crash_this_month)
        market.crash_remaining -= crash_this_month
        
        # P/E drops during crash
        target_pe = params.base_pe * 0.75  # Fear drives P/E below average
        pe_change_rate = 0.25  # Fast adjustment during crash
        
        # Check if crash complete
        if market.crash_months_elapsed >= market.crash_duration_months
            market.is_crashing = false
            market.crash_remaining = 0.0
            market.bubble_months = 0
            market.is_in_bubble = false
            market.momentum_state = -0.1  # Reset momentum to slightly negative post-crash
        end
        
        # Crash kills momentum (fear replaces greed)
        market.momentum_state *= 0.5
    else
        # Normal dynamics: index follows earnings with P/E mean reversion
        
        # --- Phase 14: Momentum/Speculation Dynamics ---
        # When prices rise, FOMO brings more buyers, pushing prices higher
        # This is the self-reinforcing cycle that creates bubbles
        if params.speculation_momentum > 0.0
            # Update momentum based on recent returns (FOMO effect)
            # Use annual return for more meaningful signal
            return_signal = market.annual_return  # Already annualized
            
            # Momentum responds to returns with speculation coefficient
            # Scale factor of 4 makes momentum responsive
            momentum_input = return_signal * params.speculation_momentum * 4.0
            
            # "Animal spirits" - random sentiment shocks that can initiate cycles
            # Medium shocks (6%) to get cycles started while keeping ~10-15 year cycle
            animal_spirits = randn(rng) * 0.06
            momentum_input += animal_spirits
            
            # Momentum is sticky (persistent) - use weighted average
            # Lower weight on new input for slower building cycles
            new_weight = 1.0 - params.momentum_persistence * 0.90
            market.momentum_state = market.momentum_state * (1 - new_weight) + 
                                   momentum_input * new_weight
            
            # Clamp momentum to reasonable range
            market.momentum_state = clamp(market.momentum_state, -0.6, 0.6)
        else
            # Reset momentum when momentum dynamics disabled
            market.momentum_state = 0.0
        end
        
        # Target P/E: base + sentiment + momentum
        # Momentum has strong effect on P/E (up to +/- 10 from base with momentum at 0.5)
        pe_sentiment = randn(rng) * 1.5  # Random sentiment noise
        pe_momentum_boost = market.momentum_state * 20.0  # Very strong momentum effect
        target_pe = params.base_pe + pe_sentiment + pe_momentum_boost
        pe_change_rate = params.pe_adjustment_speed
    end
    
    # Adjust P/E toward target (slow mean reversion)
    pe_gap = target_pe - market.pe_ratio
    market.pe_ratio += pe_gap * pe_change_rate
    
    # Clamp P/E to reasonable range
    market.pe_ratio = clamp(market.pe_ratio, 10.0, 40.0)
    
    # --- 5. Calculate market cap from earnings × P/E (fundamental relationship) ---
    new_market_cap = market.total_earnings * market.pe_ratio
    
    # --- 6. Update index ---
    if !market.is_crashing && market.initial_market_cap > 0
        # Buyback / reinvestment effect: firms use retained earnings to buy back
        # shares and reinvest in growth, reducing the effective share count over time.
        # This means the same level of aggregate earnings supports a HIGHER index.
        # Earnings growth (~2-3%/yr from revenue growth) is already in the fundamental
        # formula below. The buyback rate determines how much ADDITIONAL index growth
        # comes from share repurchases and reinvestment.
        #
        # Time-varying: buybacks were negligible pre-1995, grew steadily, and exploded
        # post-2010 as companies shifted from dividends to repurchases.
        if sim_step !== nothing
            annual_buyback_rate = get_buyback_rate(sim_step)
        else
            # Fallback: use the old flat rate (~5%/yr) for backward compatibility
            annual_buyback_rate = params.base_return * 0.5
        end
        monthly_buyback_rate = annual_buyback_rate / 12

        # Track the dollar value of buybacks before shrinking the denominator
        buyback_value = market.total_market_cap * monthly_buyback_rate
        market.total_buybacks_this_period = buyback_value
        market.cumulative_buybacks += buyback_value

        market.initial_market_cap *= (1 - monthly_buyback_rate)
        market.initial_market_cap = max(market.initial_market_cap, 1.0)  # Floor

        # Index reflects market cap changes (earnings growth + P/E changes)
        # The shrinking initial_market_cap makes the index grow over time
        # even when earnings are flat (buyback effect)
        market.price_index = (new_market_cap / market.initial_market_cap) * 100.0

        # Add small random volatility (2% monthly std dev)
        volatility_shock = randn(rng) * 0.02
        market.price_index *= (1 + volatility_shock)
    else
        market.total_buybacks_this_period = 0.0
    end
    
    # Floor: index can't go below 30
    market.price_index = max(market.price_index, 30.0)
    
    # Update market cap to match final index
    market.total_market_cap = market.price_index / 100.0 * market.initial_market_cap
    
    # --- 7. Calculate returns ---
    market.monthly_return = (market.price_index - market.last_index) / max(market.last_index, 1.0)
    
    # Annual return (12-month rolling)
    if index_12m_ago > 0
        market.annual_return = (market.price_index - index_12m_ago) / index_12m_ago
    end
    
    # --- 8. Update bubble state ---
    if market.pe_ratio > params.pe_bubble_threshold || 
       market.annual_return > params.growth_bubble_threshold
        market.bubble_months += 1
        market.is_in_bubble = market.bubble_months >= 6  # Need 6 months to confirm
    else
        market.bubble_months = max(0, market.bubble_months - 2)  # Cool off
        if market.bubble_months == 0
            market.is_in_bubble = false
        end
    end
    
    # --- 9. Calculate wealth effect ---
    # Paper gains/losses affect consumption
    index_change_pct = market.monthly_return
    
    if index_change_pct >= 0
        # Gains: modest consumption boost
        market.wealth_effect = market.total_market_cap * index_change_pct * params.wealth_effect_mpc
    else
        # Losses: larger consumption pullback (loss aversion)
        market.wealth_effect = market.total_market_cap * index_change_pct * params.wealth_effect_mpc * params.wealth_effect_loss_mult
    end
    
    return market.wealth_effect
end

"""
    scale_investment_wealth!(households::Vector{Household}, market::StockMarket)

Scale household investment wealth based on stock market return.
Households with investment_wealth > 0 see their holdings change with the market.
"""
function scale_investment_wealth!(households::Vector{Household}, market::StockMarket)
    if market.last_index <= 0 || market.price_index <= 0
        return
    end
    
    scale_factor = market.price_index / market.last_index
    
    for h in households
        if h.investment_wealth > 0
            h.investment_wealth *= scale_factor
        end
    end
end

"""
    stock_market_statistics(market::StockMarket) -> NamedTuple

Return summary statistics for the stock market.
"""
function stock_market_statistics(market::StockMarket)
    return (
        price_index = market.price_index,
        pe_ratio = market.pe_ratio,
        annual_return = market.annual_return,
        is_in_bubble = market.is_in_bubble,
        is_crashing = market.is_crashing,
        bubble_months = market.bubble_months,
        months_since_crash = market.months_since_crash,
        wealth_effect = market.wealth_effect,
        total_market_cap = market.total_market_cap,
        total_dividends = market.total_dividends_paid,
        total_buybacks = market.total_buybacks_this_period,
        cumulative_buybacks = market.cumulative_buybacks
    )
end

#==============================================================================#
# Phase 9: Individual Investment Tracking Functions
#==============================================================================#

"""
    get_share_price(market::StockMarket) -> Float64

Get the current price per "share" of the index.
We normalize so that 1 share = 1 unit when index = 100.
This means share_price = price_index.
"""
function get_share_price(market::StockMarket)
    return market.price_index
end

"""
    buy_shares!(h::Household, market::StockMarket, amount::Float64)

Purchase shares with the given amount of cash.
- Increases shares_held
- Increases cost_basis by the amount spent
- Does NOT deduct from h.wealth (caller must do this)

Returns the number of shares purchased.
"""
function buy_shares!(h::Household, market::StockMarket, amount::Float64)
    if amount <= 0 || market.price_index <= 0
        return 0.0
    end
    
    shares_purchased = amount / market.price_index
    h.shares_held += shares_purchased
    h.cost_basis += amount
    
    return shares_purchased
end

"""
    update_unrealized_gains!(households::Vector{Household}, market::StockMarket)

Update unrealized gain for all households based on current share prices.
unrealized_gain = current_value - cost_basis = shares_held * price - cost_basis

Also updates investment_wealth to match share value.
"""
function update_unrealized_gains!(households::Vector{Household}, market::StockMarket)
    share_price = get_share_price(market)
    
    for h in households
        if h.shares_held > 0
            current_value = h.shares_held * share_price
            h.unrealized_gain = current_value - h.cost_basis
            # investment_wealth now tracks the actual market value of shares
            h.investment_wealth = current_value
        else
            h.unrealized_gain = 0.0
            # Keep existing investment_wealth for non-share holders (bonds, etc.)
        end
    end
end

"""
    calculate_savings_rate(h::Household, quintile_savings_rates::Vector{Float64}) -> Float64

Calculate the savings rate for a household based on wealth quintile.
Rich households save a higher fraction of income.

Default savings rates by quintile (percent of disposable income):
- Q1 (bottom 20%): 3% (poor households barely save)
- Q2: 5%
- Q3: 8%
- Q4: 12%
- Q5 (top 20%): 18% (wealthy households save aggressively)
"""
function calculate_savings_rate(h::Household)
    # Savings rates by quintile (from Fed SCF data)
    # These represent the fraction of disposable income invested in stocks
    # Note: This is ADDITIONAL saving beyond consumption, from their disposable income
    quintile_savings_rates = [0.03, 0.05, 0.08, 0.12, 0.18]
    
    q = clamp(h.wealth_quintile, 1, 5)
    return quintile_savings_rates[q]
end

"""
    process_household_investment!(
        h::Household, 
        market::StockMarket,
        participation_rates::Vector{Float64}
    ) -> Float64

Process investment decision for a single household.
- Only households that participate in stock market (by quintile) can invest
- Investment amount = savings_rate × disposable_income
- Deducts investment from wealth, purchases shares

Returns the amount invested.
"""
function process_household_investment!(h::Household, market::StockMarket)
    # Stock market participation rates by quintile (from Fed SCF data)
    # Q1: 10%, Q2: 25%, Q3: 50%, Q4: 70%, Q5: 90%
    participation_rates = [0.10, 0.25, 0.50, 0.70, 0.90]
    
    q = clamp(h.wealth_quintile, 1, 5)
    participation = participation_rates[q]
    
    # Check if household participates in stock market
    # Use deterministic rule based on wealth within quintile
    # If shares_held > 0, they're already participants and continue
    if h.shares_held == 0
        # New entrants: probability based on quintile participation rate
        # We use a deterministic cutoff based on household ID for consistency
        # (So same household doesn't randomly enter/exit each period)
        if (h.id % 100) / 100.0 >= participation
            return 0.0  # Non-participant
        end
    end
    
    # Calculate disposable income available for investment
    # This is income AFTER consumption (the actual savings)
    # h.income is post-tax, and consumption has already been deducted from wealth
    # Available savings = income - consumption (approximately)
    # We use: investment = savings_rate × income (a fraction of income goes to stocks)
    
    savings_rate = calculate_savings_rate(h)
    investment_amount = max(0.0, h.income * savings_rate)
    
    # Can't invest more than available liquid wealth
    # Keep a buffer of 1 month income for emergencies
    min_buffer = max(h.wage, 50.0)  # At least 1 month wage or $50
    available_to_invest = max(0.0, h.wealth - min_buffer)
    investment_amount = min(investment_amount, available_to_invest)
    
    if investment_amount <= 0
        return 0.0
    end
    
    # Buy shares
    buy_shares!(h, market, investment_amount)
    
    # Deduct from liquid wealth (money goes into stocks)
    # investment_amount is already capped at (h.wealth - min_buffer), so this can't go negative
    h.wealth -= investment_amount
    
    return investment_amount
end

"""
    run_investment_phase!(
        households::Vector{Household}, 
        market::StockMarket
    ) -> NamedTuple

Process investment decisions for all households.
Called once per step AFTER consumption has been calculated.

Returns summary statistics:
- total_invested: Total amount invested this period
- n_investors: Number of households that invested
- new_participants: Number of first-time investors
"""
function run_household_investment_phase!(
    households::Vector{Household}, 
    market::StockMarket
)
    total_invested = 0.0
    n_investors = 0
    new_participants = 0
    
    for h in households
        was_participant = h.shares_held > 0
        
        invested = process_household_investment!(h, market)
        
        if invested > 0
            total_invested += invested
            n_investors += 1
            
            if !was_participant
                new_participants += 1
            end
        end
    end
    
    # After all investments, update unrealized gains
    update_unrealized_gains!(households, market)
    
    return (
        total_invested = total_invested,
        n_investors = n_investors,
        new_participants = new_participants
    )
end
