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

## Productivity Surge
- `productivity_surge_factor::Float64`: Multiplier > 1.0 for remaining workers after AI layoffs (default: 1.1)
  - Means remaining workers are 10% MORE productive with AI assistance

## Professional Pride Friction
- `professional_pride_months::Int`: Months white-collar workers resist taking manual jobs (default: 12)

## Business Destruction
- `business_destruction_rate::Float64`: Annual bankruptcy rate for professional-heavy firms during AI era (default: 0.05)

## AI-Native Firm Creation
- `ai_firm_creation_rate::Float64`: Fraction of new firms per year that are AI-native (default: 0.10)

## Government Spending Cap
- `govt_stimulus_cap_gdp_share::Float64`: Max annual stimulus as fraction of GDP (default: 0.10 = COVID level ~10%/year)
"""
@kwdef struct AIDisruptionParams
    # Activation
    enabled::Bool = false                    # Disabled by default for backward compatibility
    start_step::Int = 480                   # Year 40 (480 months)
    
    # Layoff mechanics
    layoff_rate::Float64 = 0.25              # 25% of workers over disruption period
    layoff_ramp_years::Int = 5               # 5 years to reach full layoff rate
    
    # Productivity surge (remaining workers become more productive with AI)
    productivity_surge_factor::Float64 = 1.1 # 10% productivity boost for remaining workers
    
    # Professional pride friction (white-collar workers resist manual jobs)
    professional_pride_months::Int = 12      # 12 months holdout before accepting blue-collar
    
    # Business destruction (professional-heavy firms fail at higher rate)
    business_destruction_rate::Float64 = 0.05 # 5% annual bankruptcy rate for professional-heavy firms
    
    # AI-native firm creation (new firms with 0-2 employees, high productivity)
    ai_firm_creation_rate::Float64 = 0.10   # 10% of new firms are AI-native
    
    # Government spending cap (COVID-level cap on stimulus)
    govt_stimulus_cap_gdp_share::Float64 = 0.10 # 10% of GDP per year max (COVID level)
end

# Export the params type
export AIDisruptionParams
