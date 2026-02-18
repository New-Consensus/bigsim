# Household entity for economic simulation

"""
    Household

Represents a household (consumer/worker) in the economy.

# Fields
## Identity
- `id::Int`: Unique identifier

## Wealth & Income
- `wealth::Float64`: Total savings (liquid assets)
- `deposits::Float64`: Bank deposits (earns interest)
- `income::Float64`: Income this step (wages + interest + benefits)
- `consumption::Float64`: Consumption this step

## Employment
- `employed::Bool`: Currently employed
- `employer_id::Union{Int, Nothing}`: ID of employing firm, or nothing if unemployed
- `wage::Float64`: Current wage if employed
- `reservation_wage::Float64`: Minimum acceptable wage
- `months_unemployed::Int`: Consecutive months without work
- `months_at_job::Int`: Tenure at current job

## Job Search (Agent-Based)
- `best_outside_offer::Float64`: Best wage offer found this period
- `searching::Bool`: Whether actively searching this period
- `quit_this_period::Bool`: Flag for processing quits

## Characteristics
- `mpc::Float64`: Marginal propensity to consume (0.5-0.95)
- `sector_skills::Vector{Symbol}`: Sectors this worker can work in (Phase 5+)

## Occupation (Phase 2: Worker Heterogeneity)
- `occupation::Int`: SOC major group (1-23, 0=unassigned)
- `ai_exposure::Float64`: AI/automation exposure score (0-1)

## Wealth & Investment (Phase 4: Income Distribution)
- `wealth_quintile::Int`: Position in wealth distribution (1=bottom 20%, 5=top 20%)
- `investment_wealth::Float64`: Stock/bond holdings (distinct from liquid savings)
- `investment_income::Float64`: Income from dividends/interest this step

## Housing & Mortgage (Phase 7: Housing Market)
- `home_value::Float64`: Current market value of home (0 if renting)
- `mortgage_balance::Float64`: Outstanding mortgage principal
- `mortgage_payment::Float64`: Fixed monthly mortgage payment
- `ltv::Float64`: Loan-to-value ratio (mortgage_balance / home_value)
- `home_equity::Float64`: home_value - mortgage_balance
- `months_delinquent::Int`: Consecutive months of missed/partial payments

## Investment Tracking (Phase 9: Individual Investment Tracking)
- `shares_held::Float64`: Number of index "shares" owned
- `cost_basis::Float64`: Total amount paid for shares (cumulative)
- `unrealized_gain::Float64`: Current value - cost basis (can be negative in crash)

# Notes
Households earn income from wages, deposit interest, investment income, and 
unemployment benefits. They consume based on their MPC and save the rest. 
MPC is typically inversely correlated with wealth (poor households spend more 
of their income).

In the agent-based labor market, employed workers can search for better offers
and quit to switch jobs, creating wage competition between firms.

Phase 4 adds wealth inequality: top 10% owns 93% of investment assets (from 
Fed SCF data), so profit shocks from AI automation flow disproportionately 
to wealthy households who have lower MPC, dampening demand effects.
"""
@kwdef mutable struct Household
    # Identity
    id::Int = 0
    
    # Wealth & Income
    wealth::Float64 = 38000.0   # 1986 US median household net worth
    deposits::Float64 = 50.0
    income::Float64 = 0.0
    consumption::Float64 = 0.0
    
    # Employment
    employed::Bool = false
    employer_id::Union{Int, Nothing} = nothing
    wage::Float64 = 0.0
    reservation_wage::Float64 = 8.0
    months_unemployed::Int = 0
    months_at_job::Int = 0
    
    # Labor Force Status (Phase 13: Labor Force Participation)
    # :employed, :unemployed, :caregiver, :discouraged
    # employed::Bool kept for backward compatibility; always == (labor_status == :employed)
    labor_status::Symbol = :unemployed
    
    # Job Search (Agent-Based)
    best_outside_offer::Float64 = 0.0
    searching::Bool = false
    quit_this_period::Bool = false
    
    # Characteristics
    mpc::Float64 = 0.75
    sector_skills::Vector{Symbol} = [:general]
    
    # Occupation (Phase 2: Worker Heterogeneity)
    occupation::Int = 0                    # SOC major group (1-23), 0=unassigned
    ai_exposure::Float64 = 0.0             # AI/automation exposure score (0-1)
    
    # Wealth & Investment (Phase 4: Income Distribution)
    wealth_quintile::Int = 3               # 1=bottom 20%, 5=top 20% (default: middle)
    investment_wealth::Float64 = 0.0       # Stock/bond holdings
    investment_income::Float64 = 0.0       # Dividends + interest income this step
    
    # Housing & Mortgage (Phase 7: Housing Market)
    home_value::Float64 = 0.0              # Current market value of home (0 if renting)
    mortgage_balance::Float64 = 0.0        # Outstanding mortgage principal
    mortgage_payment::Float64 = 0.0        # Fixed monthly payment
    ltv::Float64 = 0.0                     # Loan-to-value ratio
    home_equity::Float64 = 0.0             # home_value - mortgage_balance
    months_delinquent::Int = 0             # Months of missed payments
    
    # Investment Tracking (Phase 9: Individual Investment Tracking)
    # These fields track WHEN and HOW MUCH each household invested, enabling
    # differentiated impact of crashes on early vs late investors.
    # Someone in the market 20 years is still up even after 30% crash,
    # while someone who bought at the peak gets wiped out.
    shares_held::Float64 = 0.0             # Number of index "shares" owned
    cost_basis::Float64 = 0.0              # Total amount paid for shares (cumulative)
    unrealized_gain::Float64 = 0.0         # Current value - cost basis (can be negative)
    
    # Unemployment Insurance Tracking (Phase 12: Fiscal Stimulus)
    # These fields track UI eligibility and prior wage for benefit calculation.
    prior_wage::Float64 = 0.0              # Wage at last employment (for UI calculation)
    ui_weeks_claimed::Int = 0              # Weeks of UI already claimed this spell
    received_stimulus_check::Bool = false  # Already received one-time check
    
    # AI Disruption Tracking (Phase 15: AI Disruption Scenario)
    pride_holdout_remaining::Int = 0       # Months remaining in professional pride holdout
    ai_displaced::Bool = false             # Whether worker was displaced due to AI
    collar_type::Symbol = :mixed           # :white, :blue, :mixed, :special (set from occupation data)
    previous_wage::Float64 = 0.0           # Wage at last employment (for consumption calculation)
    
    # Housing Cascade: Rent Tiers (Phase 15)
    # :premium, :standard, :budget - affects rent amount
    rent_tier::Symbol = :standard
    months_rent_delinquent::Int = 0        # Months of paying less than full rent
    back_rent_owed::Float64 = 0.0          # Accumulated unpaid rent (must be paid to avoid eviction)
    eviction_credit_lockout::Int = 0       # Months remaining until can buy home again
    
    # Housing Cascade: Foreclosure Transition Shock (Phase 15)
    recently_foreclosed::Bool = false      # Just experienced foreclosure
    foreclosure_shock_months::Int = 0      # Months remaining in consumption shock
end
