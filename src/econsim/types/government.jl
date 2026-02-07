# Government entity for economic simulation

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
    income_tax_rate::Float64 = 0.22        # 22% effective rate (federal income 12% + FICA 7.65% + state ~3%)
    corporate_tax_rate::Float64 = 0.12     # 12% corporate profits tax (effective rate after deductions)
    base_spending::Float64 = 0.17          # 17% of potential GDP as baseline spending (with counter-cyclical adj reaches ~20-22%)
    target_unemployment::Float64 = 0.05    # 5% natural unemployment rate
    spending_response::Float64 = 8.0       # +8% spending per 1pp above target (reduced from 10 to limit deficit growth)
    potential_gdp::Float64 = 0.0           # Estimated potential GDP at full employment (set at init)
    # Transfer program tracking (reset each step, populated by process_government_transfers!)
    monthly_eitc_spending::Float64 = 0.0
    monthly_snap_spending::Float64 = 0.0
    monthly_medicaid_spending::Float64 = 0.0
end
