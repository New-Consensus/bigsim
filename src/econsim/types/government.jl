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
    investment_tax_rate::Float64 = 0.10    # 10% tax on dividends/capital gains (effective rate after exemptions/deferrals)
    base_spending::Float64 = 0.17          # 17% of potential GDP as baseline spending (with counter-cyclical adj reaches ~20-22%)
    target_unemployment::Float64 = 0.05    # 5% natural unemployment rate
    spending_response::Float64 = 9.0       # +9% spending per 1pp above target (counter-cyclical stabilizer)
    potential_gdp::Float64 = 0.0           # Estimated potential GDP at full employment (set at init)

    # Counter-cyclical spending bounds
    spending_multiplier_cap::Float64 = 2.0        # Max spending multiplier during recession (cap on counter-cyclical)
    surplus_spending_response::Float64 = 5.0      # Spending reduction per pp below target unemployment
    surplus_spending_floor::Float64 = 0.70        # Min spending as fraction of base during booms
    max_spending_gdp_share::Float64 = 0.50        # Max spending as fraction of monthly potential GDP

    # Fiscal consolidation thresholds (debt-to-annual-GDP ratios)
    fiscal_strong_threshold::Float64 = 1.5        # Above 150% → strong consolidation
    fiscal_strong_rate::Float64 = 0.20            # Rate of consolidation per unit above threshold
    fiscal_strong_cap::Float64 = 0.20             # Max spending cut from strong consolidation
    fiscal_moderate_threshold::Float64 = 1.0      # Above 100% → moderate consolidation
    fiscal_moderate_rate::Float64 = 0.20           # Rate per unit above threshold
    fiscal_moderate_cap::Float64 = 0.10           # Max spending cut from moderate consolidation
    fiscal_mild_threshold::Float64 = 0.6          # Above 60% → mild consolidation
    fiscal_mild_rate::Float64 = 0.125             # Rate per unit above threshold
    fiscal_mild_cap::Float64 = 0.05               # Max spending cut from mild consolidation

    # Fiscal space dampening: high-debt countries can't afford full counter-cyclical spending
    # Real-world: Greece/Italy have less fiscal space than US/Japan during recessions
    fiscal_space_threshold::Float64 = 0.80        # Start dampening counter-cyclical bonus above 80% debt/GDP
    fiscal_space_rate::Float64 = 0.50             # Rate of dampening per unit above threshold
    fiscal_space_floor::Float64 = 0.40            # Minimum fiscal space (40% of counter-cyclical bonus preserved)

    # Sovereign debt crisis hard brakes
    sovereign_crisis_threshold::Float64 = 1.80    # At 180% debt/GDP: near-balanced budget (was 200%)
    sovereign_crisis_spending_cap::Float64 = 1.02 # Cap spending at 102% of revenue
    severe_stress_threshold::Float64 = 1.50       # At 150% debt/GDP: spending reduction (was 175%)
    severe_stress_multiplier::Float64 = 0.90      # Cut spending by 10%

    # Debt hard cap and restructuring
    debt_hard_cap::Float64 = 3.0                  # 300% debt/GDP → forced restructuring
    debt_restructure_target::Float64 = 2.5        # Restructure down to 250%

    # Post-warmup debt reset
    post_warmup_debt_ratio::Float64 = 0.20        # Reset debt to 20% of annual GDP after warmup

    # Transfer program tracking (reset each step, populated by process_government_transfers!)
    monthly_eitc_spending::Float64 = 0.0
    monthly_snap_spending::Float64 = 0.0
    monthly_medicaid_spending::Float64 = 0.0
    monthly_debt_stabilizer_revenue::Float64 = 0.0
    monthly_debt_guardrail_spending_cut::Float64 = 0.0
    monthly_debt_stock_levy_revenue::Float64 = 0.0
    monthly_debt_surplus_target_spending_cut::Float64 = 0.0
    
    # AI Disruption: Government Spending Cap (Phase 15)
    # Tracks cumulative stimulus spending to enforce COVID-level cap
    cumulative_stimulus_spent::Float64 = 0.0      # Total stimulus spent in current disruption period
    max_annual_stimulus_gdp_share::Float64 = 0.10 # Max stimulus as fraction of annual GDP (default: 10%)
end
