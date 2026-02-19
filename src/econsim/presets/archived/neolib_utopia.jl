# Scenario Preset: "Neolib Utopia" (Archived comparison preset)
# The economy that policymakers and economists pretend we have.
# 
# Characteristics:
# - Stable, self-correcting markets
# - No bubbles (P/E stays near fundamentals)
# - Steady 2-3% GDP growth
# - Unemployment hovers at 4-5%
# - The "Great Moderation" fantasy
#
# This is essentially the current baseline with no momentum/speculation dynamics.
# Markets are efficient, prices reflect fundamentals, and mean reversion works.

"""
    neolib_utopia_params()

Returns a NamedTuple of all parameters configured for the "Neolib Utopia" scenario.
This is the baseline stable economy with no speculative dynamics.

# Properties
- No speculation momentum (markets are efficient)
- No credit procyclicality (banks maintain standards)
- Low crash probabilities (markets self-correct)
- Normal Fed response (no aggressive intervention needed)
- No homeowner bailouts (not needed in stable world)
"""
function neolib_utopia_params()
    (
        name = "Neolib Utopia",
        description = "Stable, self-correcting markets. The Great Moderation fantasy.",
        
        # Stock market: stable, no momentum
        stock_market_params = StockMarketParams(
            base_pe = 17.0,
            pe_bubble_threshold = 25.0,
            pe_severe_bubble = 35.0,
            crash_prob_base = 0.015,        # Very low crash probability
            crash_prob_severe = 0.05,
            crash_mean = -0.30,
            speculation_momentum = 0.0,      # No FOMO/momentum
            momentum_persistence = 0.0
        ),
        
        # Housing market: stable appreciation
        housing_market_params = HousingMarketParams(
            base_appreciation = 0.04,        # 4% annual (matches inflation + productivity)
            bubble_growth_threshold = 0.12,
            crash_prob_base = 0.001,         # Very rare housing crashes
            crash_magnitude_mean = -0.15,    # Mild when they happen
            speculation_momentum = 0.0,      # No FOMO
            momentum_persistence = 0.0
        ),
        
        # Banking: stable, prudent
        banking_params = BankingParams(
            credit_procyclicality = 0.0,     # No procyclical lending
            max_ltv_base = 0.80,
            max_ltv_boom_adjustment = 0.0,   # LTV stays at 80%
            max_debt_to_revenue_adjustment = 0.0
        ),
        
        # Fed: normal Taylor rule response
        fed_params = FedParams(
            normal_rate = 0.05,
            rate_cut_unemployment_trigger = 0.06,
            rate_cut_stock_trigger = -0.20
        ),
        
        # QE: minimal
        qe_params = QEParams(
            trigger_rate = 0.0025,
            monthly_purchases = 10375.0,      # = old 50 × 207.5 scale (modest QE)
            max_balance_sheet = 1245000.0    # = old 6000 × 207.5 scale
        ),
        
        # Bailouts: banks only, conservative
        bailout_params = BailoutParams(
            homeowner_bailout_enabled = false,
            tier1_coverage = 1.0,
            tier2_coverage = 0.80
        ),
        
        # Stimulus: basic automatic stabilizers
        stimulus_params = StimulusParams(
            ui_enabled = true,
            enhanced_ui_enabled = false,
            stimulus_check_amount = 0.0,
            ppp_enabled = false
        ),
        
        # Firm debt: conservative leverage
        firm_debt_params = FirmDebtParams(
            max_debt_to_revenue = 3.0,
            insolvency_months = 3
        )
    )
end

"""
    load_neolib_utopia()

Compatibility loader for the archived Neolib Utopia preset.
"""
function load_neolib_utopia()
    @warn "Preset 'neolib_utopia' is archived and no longer active. Use 'real_us_economy' for normal runs."
    return neolib_utopia_params()
end
