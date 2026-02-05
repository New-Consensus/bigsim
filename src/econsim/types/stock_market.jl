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
    rng::AbstractRNG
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
    
    if !market.is_crashing && market.is_in_bubble && market.months_since_crash > 24
        # Determine crash probability based on bubble severity
        crash_prob = if market.pe_ratio > params.pe_severe_bubble
            params.crash_prob_severe
        elseif market.pe_ratio > params.pe_bubble_threshold
            params.crash_prob_base * (1 + (market.pe_ratio - params.pe_bubble_threshold) / 10)
        else
            0.0
        end
        
        # Higher probability after extended bubble
        if market.bubble_months > params.bubble_years_trigger * 12
            crash_prob *= 1.5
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
        end
    else
        # Normal dynamics: index follows earnings with P/E mean reversion
        
        # Target P/E: base + small random sentiment
        pe_sentiment = randn(rng) * 0.5  # Small noise around base
        target_pe = params.base_pe + pe_sentiment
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
        # Index reflects market cap changes (earnings growth + P/E changes)
        market.price_index = (new_market_cap / market.initial_market_cap) * 100.0
        
        # Add small random volatility (2% monthly std dev)
        volatility_shock = randn(rng) * 0.02
        market.price_index *= (1 + volatility_shock)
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
        total_market_cap = market.total_market_cap
    )
end
