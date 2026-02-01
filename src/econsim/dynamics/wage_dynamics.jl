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
    # Calculate unemployment rate for better market assessment
    total_hh = length(households)
    unemployed_count = count(h -> !h.employed, households)
    unemployment_rate = unemployed_count / max(total_hh, 1)
    
    for f in firms
        current_wage = f.wage_offer
        adjusted_wage = current_wage
        
        # Determine market conditions using BOTH tightness AND unemployment
        # Tight conditions: Low unemployment (<5%) with any positive tightness, OR high tightness
        is_tight = (unemployment_rate < 0.05 && tightness > 0.5) || tightness > 1.0
        
        # Slack conditions: High unemployment (>10%) AND low tightness
        # This prevents wage cuts when unemployment is low but vacancies are also low (equilibrium)
        is_slack = unemployment_rate > 0.10 && tightness < 0.5
        
        if is_tight
            # Tight market: wage pressure upward
            # Base adjustment on how tight the market is
            if tightness > 1.0
                adjustment = params.wage_adjustment_speed * (tightness - 1.0)
            else
                # Low unemployment but not many vacancies - mild upward pressure
                adjustment = params.wage_adjustment_speed * (0.05 - unemployment_rate) * 2.0
                adjustment = max(0.0, adjustment)
            end
            adjustment = min(adjustment, params.max_wage_increase)
            adjusted_wage = current_wage * (1.0 + adjustment)
            
        elseif is_slack
            # Slack market: wage pressure downward (but sticky)
            # Only cut wages when unemployment is genuinely high
            slack_severity = min(unemployment_rate - 0.05, 0.15)  # Cap at 15% contribution
            adjustment = params.wage_adjustment_speed * slack_severity * params.downward_stickiness
            adjustment = min(adjustment, params.max_wage_decrease)
            adjusted_wage = current_wage * (1.0 - adjustment)
        end
        # else: equilibrium - no wage adjustment
        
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
function average_wage(households::Vector{Household}, base_wage::Float64 = 10.0)
    employed = filter(h -> h.employed, households)
    
    if isempty(employed)
        return base_wage
    end
    
    return sum(h.wage for h in employed) / length(employed)
end

"""
    wage_dispersion(households::Vector{Household}) -> Float64

Calculate the standard deviation of wages among employed households.
Returns 0.0 if fewer than 2 employed.
"""
function wage_dispersion(households::Vector{Household})
    employed = filter(h -> h.employed, households)
    
    if length(employed) < 2
        return 0.0
    end
    
    wages = [h.wage for h in employed]
    avg = sum(wages) / length(wages)
    variance = sum((w - avg)^2 for w in wages) / (length(wages) - 1)
    
    return sqrt(variance)
end
