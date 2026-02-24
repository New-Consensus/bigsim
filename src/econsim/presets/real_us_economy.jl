# Scenario Preset: "Real US Economy"
# The economy we actually have. Bubbles every 10-15 years, crashes, bailouts for 
# the rich, repeat.
#
# Historical pattern:
# - 1987: Black Monday (stocks -22% in one day)
# - 2000: Dot-com crash (stocks -49% over 2 years)
# - 2008: GFC (stocks -57%, housing -27%)
# - 2020: COVID crash (stocks -34%, V-shaped recovery)
#
# Key dynamics that create this pattern:
# 1. Speculation/momentum: Rising prices → FOMO → more buying → higher prices
# 2. Credit procyclicality: Booms → looser lending → more leverage → bigger bubble
# 3. Leverage creep: LTVs drift upward, firms take on more debt in booms
# 4. Bailout → re-inflation: Fed cuts rates, does QE, fuels next bubble
#
# This preset enables all these dynamics with parameters calibrated to produce
# crashes roughly every 10-15 years (120-180 months).

"""
    real_us_economy_params()

Returns a NamedTuple of all parameters configured for the "Real US Economy" scenario.
This is the boom-bust cycle economy with speculative dynamics and bailouts.

# Properties
- Speculation momentum enabled (FOMO buying in stocks and housing)
- Credit procyclicality (banks loosen standards in booms)
- Leverage creep (LTVs and firm debt rise in booms)
- Aggressive Fed response (creates the "Fed put")
- Bank bailouts enabled (TARP-style)
- No homeowner bailouts (what actually happened)
"""
function real_us_economy_params()
    (
        name = "Real US Economy",
        description = "Bubbles every 10-15 years, crashes, bank bailouts, repeat.",
        
        # Stock market: momentum-driven, bubble-prone
        # Key insight: Real markets have "animal spirits" - random sentiment shifts
        # that can start momentum cycles. We model this with higher volatility
        # and stronger momentum feedback.
        #
        # Tuning notes (2026-02-06):
        # - pe_bubble_threshold must be well above base_pe (17), otherwise normal 
        #   fluctuations trigger "bubble" without P/E ever reaching crash territory
        # - crash_prob_base at 0.02 gives ~22% annual crash prob once in bubble
        # - With 2-3 year bubbles, expect ~1-4 crashes per 40 years
        stock_market_params = StockMarketParams(
            base_pe = 17.0,
            pe_bubble_threshold = 22.0,      # Bubble territory — reachable from base_pe 17 (needs +5 P/E points)
            pe_severe_bubble = 32.0,         # Dot-com level
            growth_bubble_threshold = 0.15,  # 15% annual growth = bubble
            bubble_years_trigger = 2,        # Need 2 years of high growth
            crash_prob_base = 0.02,          # 2% monthly when in bubble (~22% annual)
            crash_prob_severe = 0.10,        # 10% monthly when severe (~72% annual)
            crash_mean = -0.40,              # Bigger crashes (avg -40%)
            crash_std = 0.15,
            crash_floor = -0.60,             # Can crash up to 60%
            volatility = 0.05,               # 5% volatility
            pe_adjustment_speed = 0.15,      # Moderate P/E adjustment (was 0.20)
            speculation_momentum = 0.30,     # Strong FOMO — needs to push P/E from 17 to 21+ for bubbles
            momentum_persistence = 0.95      # Very sticky momentum — bubbles build over years
        ),
        
        # Housing market: momentum-driven, slow-building bubbles
        # Housing is slower than stocks but bubbles can still form
        housing_market_params = HousingMarketParams(
            base_appreciation = 0.05,        # 5% base (slightly above historical)
            appreciation_volatility = 0.008, # Higher volatility
            bubble_growth_threshold = 0.08,  # 8% = bubble territory
            bubble_years_trigger = 2,        # 2 years to confirm bubble
            price_to_income_bubble = 4.0,    # Lower P/I threshold
            crash_prob_base = 0.004,         # 0.4% monthly in bubble
            crash_magnitude_mean = -0.25,    # -25% mean crash
            crash_magnitude_std = 0.10,
            crash_floor = -0.40,             # Can crash up to 40%
            crash_duration_years_min = 3.0,
            crash_duration_years_max = 6.0,  # Long, grinding crashes
            speculation_momentum = 0.05,     # Stronger momentum
            momentum_persistence = 0.93      # Very persistent
        ),
        
        # Banking: procyclical lending that amplifies bubbles
        banking_params = BankingParams(
            min_capital_ratio = 0.04,
            target_capital_ratio = 0.10,
            credit_procyclicality = 0.30,    # 30% looser in booms
            max_ltv_base = 0.80,
            max_ltv_boom_adjustment = 0.15,  # LTV can rise to 95% in booms
            max_debt_to_revenue_adjustment = 1.5  # Firms can borrow 1.5x more in booms
        ),
        
        # Fed: aggressive, creates the "Fed put"
        # Tuning notes (2026-02-06):
        # - unemployment trigger was 5.5% but steady-state unemp is ~7%, 
        #   causing PERMANENT crisis mode. Raised to 8% so Fed only panics
        #   during actual recessions, not normal conditions.
        # - In expansion: Fed should hike to 3-5%. In recession: cut to 0%.
        #   This cycling is what fuels the next bubble (low rates → speculation).
        fed_params = FedParams(
            normal_rate = 0.04,               # 4% normal rate (realistic long-run average)
            rate_floor = 0.0,
            rate_cut_unemployment_trigger = 0.08,  # Only cut at 8%+ (actual recession, not normal churn)
            rate_cut_stock_trigger = -0.20,   # 20% stock decline triggers cuts (was -15%, too sensitive)
            rate_cut_housing_trigger = -0.10, # 10% housing decline
            rate_cut_increment = 0.005,       # 50bp cuts
            rate_hike_increment = 0.0025,     # 25bp hikes (slower on the way up)
            emergency_cut_increment = 0.01,   # 100bp emergency cuts
            mortgage_spread = 0.015
        ),
        
        # QE: aggressive, supports asset prices
        qe_params = QEParams(
            trigger_rate = 0.005,            # Start QE at 0.5%
            monthly_purchases = 20750.0,     # = old 100 × 207.5 scale ($100B/month at sim scale)
            max_balance_sheet = 2075000.0,   # = old 10000 × 207.5 scale ($10T cap at sim scale)
            mbs_share = 0.60
        ),
        
        # Bailouts: banks only (what actually happened in 2008)
        bailout_params = BailoutParams(
            homeowner_bailout_enabled = false,  # This is the key difference
            tier1_coverage = 1.0,               # 100% recap for TBTF
            tier2_coverage = 0.85,              # 85% for mid-size
            forced_merger_enabled = true
        ),
        
        # Stimulus: some response, but not aggressive
        stimulus_params = StimulusParams(
            ui_enabled = true,
            ui_weeks = 26,
            ui_replacement_rate = 0.50,
            enhanced_ui_enabled = false,     # No $600 boost (that was COVID-era)
            stimulus_check_amount = 0.0,
            ppp_enabled = false
        ),
        
        # Firm debt: allows leverage creep
        firm_debt_params = FirmDebtParams(
            max_debt_to_revenue = 4.0,       # Higher base limit
            principal_repayment_rate = 0.008, # Slower paydown
            working_capital_principal_repayment_multiplier = 1.00, # Keep baseline WC amortization; segment knob remains tunable for Phase 6 sweeps
            insolvency_months = 4            # More tolerance for distress
        ),

        # Labor force participation (Phase 13)
        labor_force_params = LaborForceParams(),
        
        # Government Transfer Programs (EITC, SNAP, Medicaid)
    )
end

"""
    load_real_us_economy()

Convenience function to load the Real US Economy preset.
"""
load_real_us_economy() = real_us_economy_params()

#==============================================================================#
# Credit Cycle Dynamics
#==============================================================================#

"""
    update_credit_cycle!(banking_sector::BankingSector, stock_market::StockMarket, 
                         housing_market::HousingMarket, params::BankingParams)

Update the credit cycle state based on asset prices.
This implements the procyclical lending dynamics:
- Rising asset prices → banks feel confident → loosen standards
- Falling asset prices → banks get scared → tighten standards

Called each step when credit_procyclicality > 0.
"""
function update_credit_cycle!(
    banking_sector::BankingSector,
    stock_market,  # Type hint causes issues with include order
    housing_market,
    params::BankingParams
)
    if params.credit_procyclicality <= 0
        # No procyclicality - keep defaults
        banking_sector.credit_cycle_state = 0.0
        banking_sector.current_max_ltv = params.max_ltv_base
        banking_sector.current_max_debt_to_revenue = 3.0
        return
    end
    
    # Calculate boom/bust signal from asset returns
    # Use rolling annual returns from both stock and housing markets
    stock_signal = stock_market.annual_return  # -1 to +1 typically
    housing_signal = housing_market.annual_return
    
    # Weighted average (housing is more important for credit cycle)
    combined_signal = 0.4 * stock_signal + 0.6 * housing_signal
    
    # Smooth update to credit cycle state (very persistent)
    alpha = 0.05  # Slow adjustment
    banking_sector.credit_cycle_state = banking_sector.credit_cycle_state * (1 - alpha) + 
                                        combined_signal * alpha
    
    # Clamp to reasonable range
    banking_sector.credit_cycle_state = clamp(banking_sector.credit_cycle_state, -0.5, 0.5)
    
    # Calculate effective lending standards
    cycle = banking_sector.credit_cycle_state
    procyclicality = params.credit_procyclicality
    
    # LTV adjustment: in booms, banks accept higher LTVs
    # cycle=0.3, procyclicality=0.3 → adjustment = 0.3 * 0.3 * 0.15 = 0.0135
    # cycle=0.5, procyclicality=0.3 → adjustment = 0.5 * 0.3 * 0.15 = 0.0225
    ltv_adjustment = cycle * procyclicality * params.max_ltv_boom_adjustment
    banking_sector.current_max_ltv = clamp(
        params.max_ltv_base + ltv_adjustment,
        0.70,  # Floor: never go below 70% LTV
        0.97   # Cap: never above 97% (subprime territory)
    )
    
    # Firm leverage adjustment: in booms, firms can borrow more
    leverage_adjustment = cycle * procyclicality * params.max_debt_to_revenue_adjustment
    banking_sector.current_max_debt_to_revenue = clamp(
        3.0 + leverage_adjustment,
        2.0,   # Floor: at least 2x debt/revenue
        6.0    # Cap: never above 6x (extremely leveraged)
    )
end
