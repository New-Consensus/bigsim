# Scenario Preset: "Homeowner Bailout" (Archived counterfactual preset)
# Same as Real US Economy, but with homeowner bailouts enabled.
#
# The counterfactual question: What if, instead of bailing out banks and letting
# homeowners foreclose, we had bailed out homeowners directly?
#
# Policy interventions:
# - HAMP-style mortgage modifications (reduce payment to 31% of income)
# - Principal reduction for underwater mortgages (LTV > 100% → 100%)
# - Same Fed rate cuts and QE as bank bailout scenario
#
# Expected outcomes compared to bank bailout:
# - Fewer foreclosures (breaking the fire sale spiral)
# - Faster recovery (homeowners keep spending, firms keep revenue)
# - Lower peak unemployment (less demand destruction)
# - Potentially cheaper (direct intervention vs indirect through banks)
# - Less wealth inequality increase (middle class preserves equity)

"""
    homeowner_bailout_params()

Returns a NamedTuple of all parameters configured for the "Homeowner Bailout" scenario.
This is identical to Real US Economy except homeowner bailouts are enabled.

# Properties
- Same speculation momentum as Real US Economy
- Same credit procyclicality
- Same Fed response
- Bank bailouts PLUS homeowner bailouts (HAMP + principal reduction)
"""
function homeowner_bailout_params()
    # Start with real US economy params
    base = real_us_economy_params()
    
    # Override the bailout params to enable homeowner bailouts
    (
        name = "Homeowner Bailout",
        description = "Real US Economy with HAMP-style homeowner bailouts enabled.",
        
        # Keep all market dynamics the same
        stock_market_params = base.stock_market_params,
        housing_market_params = base.housing_market_params,
        banking_params = base.banking_params,
        fed_params = base.fed_params,
        qe_params = base.qe_params,
        stimulus_params = base.stimulus_params,
        firm_debt_params = base.firm_debt_params,
        
        # Override bailout params: enable homeowner bailouts
        bailout_params = BailoutParams(
            # Bank bailouts still enabled (same as 2008)
            tier1_coverage = 1.0,
            tier2_coverage = 0.85,
            forced_merger_enabled = true,
            
            # Homeowner bailouts: THE KEY DIFFERENCE
            homeowner_bailout_enabled = true,
            hamp_target_dti = 0.31,              # Reduce payments to 31% of income
            principal_reduction_ltv = 1.0,        # Write down to 100% LTV
            homeowner_bailout_income_cap = 150000.0  # Higher eligibility cap
        )
    )
end

"""
    load_homeowner_bailout()

Compatibility loader for the archived Homeowner Bailout preset.
"""
function load_homeowner_bailout()
    @warn "Preset 'homeowner_bailout' is archived and no longer active. Use 'real_us_economy' for normal runs."
    return homeowner_bailout_params()
end
