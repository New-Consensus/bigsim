# Government entity for economic simulation

"""
    GovernmentParams

Parameters for fiscal policy dynamics extracted from step.jl.
Controls debt consolidation, spending caps, and crisis thresholds.
"""
@kwdef struct GovernmentParams
    # Potential GDP adjustment speeds (asymmetric)
    potential_gdp_up_speed::Float64 = 0.10       # Speed upward (10%/period)
    potential_gdp_down_speed::Float64 = 0.01     # Speed downward (1%/period — very slow, prevents pro-cyclical)
    
    # Spending dynamics
    spending_multiplier_cap::Float64 = 2.0       # Max counter-cyclical spending multiplier
    surplus_response_factor::Float64 = 5.0       # Surplus spending response factor
    surplus_spending_floor::Float64 = 0.70       # Minimum spending fraction during surplus
    max_spending_gdp_share::Float64 = 0.50       # Max spending as fraction of monthly GDP
    
    # Debt consolidation (graduated)
    debt_consolidation_threshold_1::Float64 = 3.0   # Above 300% → strong consolidation
    debt_consolidation_max_1::Float64 = 0.15         # Max 15% spending cut
    debt_consolidation_rate_1::Float64 = 0.15        # Rate at threshold 1
    debt_consolidation_threshold_2::Float64 = 2.5    # Above 250% → moderate
    debt_consolidation_max_2::Float64 = 0.08         # Max 8% spending cut
    debt_consolidation_rate_2::Float64 = 0.16        # Rate at threshold 2
    debt_consolidation_threshold_3::Float64 = 2.0    # Above 200% → mild
    debt_consolidation_max_3::Float64 = 0.03         # Max 3% spending cut
    debt_consolidation_rate_3::Float64 = 0.06        # Rate at threshold 3
    
    # Hard brakes
    debt_crisis_threshold::Float64 = 4.0             # Above 400% → sovereign crisis
    debt_crisis_spending_cap::Float64 = 1.05         # Cap spending at 105% of revenue
    debt_severe_threshold::Float64 = 3.5             # Above 350% → severe stress
    debt_severe_spending_cut::Float64 = 0.92         # 8% spending cut
end

"""
    Government

Represents the government sector providing fiscal policy and automatic stabilizers.

# Fields
- `tax_revenue::Float64`: Income from taxes this period
- `spending::Float64`: Purchases from firms this period
- `deficit::Float64`: spending - revenue (positive = deficit)
- `debt::Float64`: Accumulated deficits (can be negative = surplus)
- `income_tax_rate::Float64`: Flat tax on wages (simplified from progressive)
- `corporate_tax_rate::Float64`: Tax on firm profits
- `base_spending::Float64`: Baseline government purchases (fraction of GDP proxy)
- `target_unemployment::Float64`: Natural rate of unemployment target
- `spending_response::Float64`: How much spending increases per % unemployment above target

# Counter-cyclical Spending Rule:
    spending = base_spending * GDP_proxy * (1 + spending_response * (unemployment - target))
    
When unemployment rises above target, government spending automatically increases,
providing demand stabilization. When unemployment is below target, spending decreases.

# Notes
The government acts as an automatic stabilizer:
- In recessions: tax revenue falls (less income), spending rises → deficit
- In booms: tax revenue rises, spending falls → surplus
- Debt accumulates/decumulates over time
"""
@kwdef mutable struct Government
    tax_revenue::Float64 = 0.0
    spending::Float64 = 0.0
    deficit::Float64 = 0.0
    debt::Float64 = 0.0
    income_tax_rate::Float64 = 0.14        # 14% flat income tax (effective rate for median US household ~15%, lower to boost demand)
    corporate_tax_rate::Float64 = 0.10     # 10% corporate profits tax
    base_spending::Float64 = 0.16          # 16% of potential GDP as baseline spending (stable)
    target_unemployment::Float64 = 0.05    # 5% natural unemployment rate
    spending_response::Float64 = 10.0      # +10% spending per 1pp above target (gap in decimal: 10*0.01=10%)
    potential_gdp::Float64 = 0.0           # Estimated potential GDP at full employment (set at init)
end
