# Wage Dynamics for economic simulation
# Implements wage adjustment based on labor market conditions

#==============================================================================#
# Main Function
#==============================================================================#

"""
    update_wages!(
        firms::Vector{Firm}, 
        households::Vector{Household}, 
        params::WageParams
    )

Update wages based on labor market conditions.

# Algorithm

## Labor Market Tightness
Tightness = total_vacancies / max(total_unemployed, 1)
- Tightness > 1.0: More vacancies than unemployed (tight market) → wages rise
- Tightness < 0.5: Many more unemployed than vacancies (slack market) → wages fall (sticky)

## Firm Wage Adjustment
For each firm:
1. Calculate wage adjustment based on BOTH tightness AND unemployment rate
2. Tight market conditions (low unemployment <5% with any demand, OR tightness > 1.0):
   - Wages increase
   - Adjustment capped at max_wage_increase (default 10%)
3. Slack market conditions (high unemployment >10% AND low tightness <0.5):
   - Wages decrease slowly (sticky downward)
   - Adjustment capped at max_wage_decrease (default 3%)
4. Equilibrium (low unemployment, low vacancies): NO adjustment
   - This is the key fix: prevents wage cuts when market is balanced
5. Bound wage by productivity: max_wage = price * productivity * 0.9
6. Clamp to [min_wage, max_wage]

## Worker Reservation Wage Adjustment
For employed workers:
- reservation_wage = current_wage * reservation_premium (default 1.05)
- months_unemployed reset to 0 (already done in hiring)

For unemployed workers:
- Increment months_unemployed
- Decay reservation_wage by reservation_decay_rate * months_unemployed
- Floor at min_wage * 0.8

# Arguments
- `firms::Vector{Firm}`: All firms in the economy
- `households::Vector{Household}`: All households
- `params::WageParams`: Parameters controlling wage dynamics

# Modifies
- `firms[i].wage_offer`: Adjusted based on market conditions
- `households[j].reservation_wage`: Adjusted based on employment status
- `households[j].months_unemployed`: Incremented for unemployed workers
"""
function update_wages!(
    firms::Vector{Firm}, 
    households::Vector{Household}, 
    params::WageParams
)
    # Calculate labor market tightness
    tightness = calculate_labor_market_tightness(firms, households)
    
    # Update firm wage offers (now also considers unemployment rate)
    update_firm_wages!(firms, households, tightness, params)
    
    # Update worker reservation wages
    update_reservation_wages!(households, params)
end

#==============================================================================#
# Labor Market Tightness
#==============================================================================#

"""
    calculate_labor_market_tightness(
        firms::Vector{Firm}, 
        households::Vector{Household}
    ) -> Float64

Calculate labor market tightness = total_vacancies / max(total_unemployed, 1).

# Returns
- > 1.0: Tight labor market (more jobs than workers)
- < 0.5: Slack labor market (many more workers than jobs)
- ≈ 1.0: Balanced market
"""
function calculate_labor_market_tightness(
    firms::Vector{Firm}, 
    households::Vector{Household}
)
    # Use helper functions from labor_market.jl
    vacancies = total_vacancies(firms)
    unemployed = count_unemployed(households)
    
    return vacancies / max(unemployed, 1)
end

#==============================================================================#
# Firm Wage Adjustment
#==============================================================================#

"""
    update_firm_wages!(
        firms::Vector{Firm}, 
        households::Vector{Household},
        tightness::Float64, 
        params::WageParams
    )

Adjust firm wage offers based on labor market tightness AND unemployment rate.

# Logic
The traditional tightness = vacancies/unemployed fails when both are low:
- Low unemployment + low vacancies = equilibrium, not slack!

New approach uses BOTH metrics:
- Slack market: HIGH unemployment (>10%) AND tightness < 0.5
- Tight market: LOW unemployment (<5%) AND tightness > 0.5, OR tightness > 1.0
- Neutral: everything else (no adjustment)

# Wage Bounds
- Minimum: params.min_wage
- Maximum: firm.price * firm.productivity * 0.9 (can't pay more than 90% of revenue per worker)
"""
function update_firm_wages!(
    firms::Vector{Firm}, 
    households::Vector{Household},
    tightness::Float64, 
    params::WageParams
)
    # PERFORMANCE: Calculate unemployment rate without allocating
    total_hh = length(households)
    unemployed_count = 0
    for h in households
        if !h.employed
            unemployed_count += 1
        end
    end
    unemployment_rate = unemployed_count / max(total_hh, 1)
    
    for f in firms
        current_wage = f.wage_offer
        adjusted_wage = current_wage
        
        # CONTINUOUS wage dynamics: always responsive to labor market conditions
        # No dead zone between 5-10% unemployment — wages adjust proportionally
        # to distance from natural rate (5%)
        natural_rate = 0.05
        unemp_gap = unemployment_rate - natural_rate  # Positive = slack, negative = tight
        
        if unemp_gap < 0
            # Below natural rate: upward wage pressure (tight market)
            # Stronger pressure when unemployment is very low
            tight_strength = min(abs(unemp_gap) / natural_rate, 1.0)  # 0-1 scale
            adjustment = params.wage_adjustment_speed * tight_strength
            
            # Extra boost from high vacancy-to-unemployed ratio
            if tightness > 1.0
                adjustment += params.wage_adjustment_speed * (tightness - 1.0) * 0.5
            end
            
            adjustment = min(adjustment, params.max_wage_increase)
            
            # MARGIN-GATED WAGE GROWTH: Firms must be profitable to raise wages.
            # Without this, tight labor at init causes all firms to bid wages up
            # even while margins are being crushed, creating a wage-price spiral
            # that takes 200+ months to self-correct at scale (10K+ agents).
            # Gate: no wage increases below 10% margin, proportional 10-15%.
            revenue = max(f.revenue, 1.0)
            profit_margin = f.profit / revenue
            if profit_margin < 0.0
                adjustment = 0.0  # Unprofitable firms NEVER raise wages
            elseif profit_margin < 0.15
                # Scale: 0% at 0% margin, full at 15% margin
                adjustment *= clamp(profit_margin / 0.15, 0.0, 1.0)
            end
            
            adjusted_wage = current_wage * (1.0 + adjustment)
            
        elseif unemp_gap > 0.02  # Above natural rate + 2pp buffer
            # Above natural rate: downward wage pressure (sticky but present)
            # Proportional to how far above natural rate
            slack_strength = min(unemp_gap / 0.10, 1.0)  # 0-1 scale, maxes at 15% unemp
            adjustment = params.wage_adjustment_speed * slack_strength * params.downward_stickiness
            
            # Firms with negative profits cut more aggressively
            if f.profit < 0
                adjustment *= 2.0  # Double the cut speed when losing money
            end
            
            adjustment = min(adjustment, params.max_wage_decrease)
            adjusted_wage = current_wage * (1.0 - adjustment)
        end
        # 0-2pp buffer around natural rate: no adjustment (actual equilibrium)
        
        # Calculate productivity-based maximum wage
        # Can't pay more than 90% of revenue per worker
        max_productivity_wage = f.price * f.productivity * 0.9
        
        # Clamp wage to valid range
        # Note: min_wage always wins if productivity bound is lower
        # (firms must pay at least min_wage even if unprofitable)
        max_bound = max(params.min_wage, max_productivity_wage)
        f.wage_offer = clamp(adjusted_wage, params.min_wage, max_bound)
    end
end

#==============================================================================#
# Phase 5: Sector-Aware Wage Anchoring
#==============================================================================#

"""
    apply_sector_wage_anchoring!(firms::Vector{Firm}, households::Vector{Household}, step::Int)

Anchor non-private sector wages to market rates with sector-specific multipliers.

Government wages: 90% of market, adjusted annually (not monthly)
Nonprofit wages: 85% of market, slow monthly adjustment (10% of gap)
Religious wages: 70% of market, very slow monthly adjustment (5% of gap)

This prevents non-private wages from drifting to match private sector wages
through COLA and general wage dynamics. In reality, government pay scales
are set annually, nonprofits lag the market, and religious organizations
pay significantly below market (vocational discount).
"""
function apply_sector_wage_anchoring!(firms::Vector{Firm}, households::Vector{Household}, step::Int)
    # PERFORMANCE: Calculate market wage without filter allocation
    _sum_priv_wage = 0.0
    _n_priv = 0
    for f in firms
        if f.is_active && f.sector == :private
            _sum_priv_wage += f.wage_offer
            _n_priv += 1
        end
    end
    if _n_priv == 0
        return
    end
    market_wage = _sum_priv_wage / _n_priv
    
    for f in firms
        if !f.is_active
            continue
        end
        
        if f.sector == :government
            # Government wages: 90% of market, adjusted monthly (smooth)
            # Previously adjusted annually (step % 12 == 0) with 50% jumps,
            # which caused discrete spikes in avg_wage → rent spikes.
            # Now adjusts 4%/month (≈ 50%/year effective rate, but smooth).
            target_wage = market_wage * 0.90
            gap = target_wage - f.wage_offer
            f.wage_offer += gap * 0.04
            f.posted_wage = f.wage_offer
            
        elseif f.sector == :nonprofit
            # Nonprofit wages: 85% of market, slow monthly adjustment
            target_wage = market_wage * 0.85
            # Move 10% of gap per month
            gap = target_wage - f.wage_offer
            f.wage_offer += gap * 0.10
            f.posted_wage = f.wage_offer
            
        elseif f.sector == :religious
            # Religious wages: 70% of market, very slow monthly adjustment
            target_wage = market_wage * 0.70
            # Move 5% of gap per month
            gap = target_wage - f.wage_offer
            f.wage_offer += gap * 0.05
            f.posted_wage = f.wage_offer
        end
    end
end

#==============================================================================#
# Worker Reservation Wage Adjustment
#==============================================================================#

"""
    update_reservation_wages!(
        households::Vector{Household}, 
        params::WageParams
    )

Adjust worker reservation wages based on employment status.

# Employed Workers
- reservation_wage = current_wage * reservation_premium
- They want at least a small premium over their current pay to switch jobs

# Unemployed Workers
- Increment months_unemployed counter
- Decay reservation_wage by reservation_decay_rate * months_unemployed
- Floor: can't go below min_wage * 0.8
- Long-term unemployed become more willing to accept lower wages
"""
function update_reservation_wages!(
    households::Vector{Household}, 
    params::WageParams
)
    # Calculate reservation wage floor
    reservation_floor = params.min_wage * 0.8
    
    for h in households
        if h.employed
            # Employed: reservation wage = premium over current wage
            # (months_unemployed is reset to 0 during hiring in labor_market.jl)
            h.reservation_wage = h.wage * params.reservation_premium
        else
            # Unemployed: increment unemployment counter and decay reservation wage
            h.months_unemployed += 1
            
            # Decay based on duration of unemployment
            # Longer unemployment → lower expectations
            decay = params.reservation_decay_rate * h.months_unemployed
            
            # Apply decay (cap at 50% reduction to avoid too-aggressive decay)
            decay = min(decay, 0.5)
            h.reservation_wage *= (1.0 - decay)
            
            # Floor: can't go below min_wage * 0.8
            h.reservation_wage = max(h.reservation_wage, reservation_floor)
        end
    end
end

#==============================================================================#
# Helper Functions
#==============================================================================#

"""
    average_wage(households::Vector{Household}) -> Float64

Calculate the average wage among employed households.
Returns base_wage if no one is employed.
"""
function average_wage(households::Vector{Household}, base_wage::Float64 = 1961.0)
    # PERFORMANCE: Single pass without allocation
    _sum = 0.0
    _n = 0
    for h in households
        if h.employed
            _sum += h.wage
            _n += 1
        end
    end
    return _n > 0 ? _sum / _n : base_wage
end

"""
    wage_dispersion(households::Vector{Household}) -> Float64

Calculate the standard deviation of wages among employed households.
Returns 0.0 if fewer than 2 employed.
"""
function wage_dispersion(households::Vector{Household})
    # PERFORMANCE: Two-pass without allocation
    _sum = 0.0
    _n = 0
    for h in households
        if h.employed
            _sum += h.wage
            _n += 1
        end
    end
    _n < 2 && return 0.0
    avg = _sum / _n
    _sumsq = 0.0
    for h in households
        if h.employed
            _sumsq += (h.wage - avg)^2
        end
    end
    return sqrt(_sumsq / (_n - 1))
end
