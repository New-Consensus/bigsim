# Federal Reserve for CrashLab v2 (Phase 11)
# Monetary policy, crisis intervention, and the full suite of Fed tools

"""
    FedParams

Parameters for Federal Reserve monetary policy.

# Rate Policy
- `normal_rate::Float64`: Normal Fed funds rate (default: 0.05 = 5%)
- `rate_floor::Float64`: Zero lower bound (default: 0.0)
- `rate_cut_unemployment_trigger::Float64`: Cut rates when unemployment > this (default: 0.065 = 6.5%)
- `rate_cut_stock_trigger::Float64`: Cut rates when stocks fall > this (default: -0.20 = -20%)
- `rate_cut_increment::Float64`: Rate change per meeting (default: 0.0025 = 25bp)
- `rate_hike_increment::Float64`: Rate hike per meeting (default: 0.0025 = 25bp)
- `mortgage_spread::Float64`: Spread over Fed funds for mortgages (default: 0.015 = 1.5%)
- `corporate_spread_base::Float64`: Base spread for corporate borrowing (default: 0.02 = 2%)

# Taylor Rule Parameters (for rate adjustment)
- `inflation_target::Float64`: Target inflation rate (default: 0.02 = 2%)
- `neutral_unemployment::Float64`: Natural rate of unemployment (default: 0.05 = 5%)
- `taylor_inflation_weight::Float64`: Weight on inflation gap (default: 0.5)
- `taylor_unemployment_weight::Float64`: Weight on unemployment gap (default: 0.75)
"""
@kwdef struct FedParams
    # Normal rate policy
    normal_rate::Float64 = 0.05              # 5% normal Fed funds rate
    rate_floor::Float64 = 0.0                # Zero lower bound
    rate_ceiling::Float64 = 0.20             # 20% ceiling (Volcker territory)
    
    # Crisis triggers
    rate_cut_unemployment_trigger::Float64 = 0.065    # 6.5% unemployment triggers cuts (raised from 6% to reflect slower post-2008 Fed response)
    rate_cut_stock_trigger::Float64 = -0.20          # 20% stock decline triggers cuts
    rate_cut_housing_trigger::Float64 = -0.10        # 10% housing decline triggers cuts
    
    # Adjustment increments
    rate_cut_increment::Float64 = 0.0025     # 25bp per meeting (cuts can be faster)
    rate_hike_increment::Float64 = 0.0025    # 25bp per meeting
    emergency_cut_increment::Float64 = 0.0075 # 75bp emergency cut
    
    # Spreads
    mortgage_spread::Float64 = 0.015         # Mortgages = Fed funds + 1.5%
    corporate_spread_base::Float64 = 0.02    # Corporate = Fed funds + 2%
    
    # Taylor rule
    inflation_target::Float64 = 0.02
    neutral_unemployment::Float64 = 0.05
    taylor_inflation_weight::Float64 = 0.5
    taylor_unemployment_weight::Float64 = 0.75  # Raised from 0.5 toward Yellen-era practice (1.0) to give more weight to employment
end

"""
    QEParams

Parameters for Quantitative Easing (Fed asset purchases).

# Triggers
- `trigger_rate::Float64`: Start QE when rate < this (default: 0.0025 = 0.25%)
- `trigger_unemployment::Float64`: QE needs unemployment above this too (default: 0.08 = 8%)

# Purchase Parameters
- `monthly_purchases::Float64`: Monthly purchase rate (default: 85.0 = \$85B/month)
- `max_balance_sheet::Float64`: Balance sheet cap (default: 9000.0 = \$9T)
- `mbs_share::Float64`: Share of purchases that are MBS (default: 0.60 = 60%)
- `treasury_share::Float64`: Share that are Treasuries (default: 0.40 = 40%)

# Taper Triggers
- `taper_unemployment::Float64`: Begin taper when unemployment < this (default: 0.065 = 6.5%)
- `taper_rate::Float64`: Reduce purchases by this fraction per month (default: 0.10 = 10%)
"""
@kwdef struct QEParams
    # Triggers
    trigger_rate::Float64 = 0.0025           # Start QE when rate < 0.25%
    trigger_unemployment::Float64 = 0.08     # And unemployment > 8%
    
    # Purchase parameters
    monthly_purchases::Float64 = 17638.0       # = old 85 × 207.5 scale ($85B/mo QE at sim scale)
    max_balance_sheet::Float64 = 1867500.0   # = old 9000 × 207.5 scale ($9T cap at sim scale)
    mbs_share::Float64 = 0.60                # 60% MBS
    treasury_share::Float64 = 0.40           # 40% Treasuries
    
    # Taper triggers
    taper_unemployment::Float64 = 0.065      # Begin taper when unemp < 6.5%
    taper_rate::Float64 = 0.10               # 10% reduction per month
end

"""
    BailoutParams

Parameters for bank and homeowner bailouts.

# Bank Bailout Tiers (TBTF)
- `tier1_threshold::Float64`: Market share for Tier 1 TBTF (default: 0.05 = 5%)
- `tier2_threshold::Float64`: Market share for Tier 2 (default: 0.02 = 2%)
- `bailout_trigger_ratio::Float64`: Equity/assets ratio that triggers bailout (default: 0.04 = 4%)

# Bank Bailout Coverage
- `tier1_coverage::Float64`: Tier 1 gets 100% recapitalization (default: 1.0)
- `tier2_coverage::Float64`: Tier 2 gets 80% or forced merger (default: 0.80)
- `tier3_coverage::Float64`: Tier 3 can fail (FDIC resolution) (default: 0.0)

# Forced Merger
- `forced_merger_enabled::Bool`: Allow failing banks to be merged (default: true)
- `merger_sweetener::Float64`: Government sweetener for acquirer (default: 0.20 = 20%)

# Homeowner Bailout (Counterfactual - disabled by default)
- `homeowner_bailout_enabled::Bool`: Enable HAMP/principal reduction (default: false)
- `hamp_target_dti::Float64`: HAMP payment target as % of income (default: 0.31 = 31%)
- `principal_reduction_ltv::Float64`: Reduce principal to this LTV (default: 1.0 = 100%)
- `homeowner_bailout_income_cap::Float64`: Max income for eligibility (default: 75000.0)
"""
@kwdef struct BailoutParams
    # Bank bailout tiers (Too Big To Fail)
    tier1_threshold::Float64 = 0.05          # >5% market share = Tier 1
    tier2_threshold::Float64 = 0.02          # 2-5% = Tier 2
    bailout_trigger_ratio::Float64 = 0.04    # Equity < 4% triggers bailout
    
    # Bank bailout coverage
    tier1_coverage::Float64 = 1.0            # 100% recap for Tier 1
    tier2_coverage::Float64 = 0.80           # 80% for Tier 2
    tier3_coverage::Float64 = 0.0            # Tier 3 can fail
    
    # Forced merger mechanics
    forced_merger_enabled::Bool = true
    merger_sweetener::Float64 = 0.20         # 20% of bad assets guaranteed
    
    # Homeowner bailout (counterfactual - disabled by default)
    homeowner_bailout_enabled::Bool = false
    hamp_target_dti::Float64 = 0.31          # 31% of income
    principal_reduction_ltv::Float64 = 1.0   # Reduce to 100% LTV
    homeowner_bailout_income_cap::Float64 = 75000.0  # Income eligibility cap
end

"""
    ForeclosureParams

Parameters for foreclosure cascade dynamics.

# Fire Sale Dynamics
- `fire_sale_price_impact::Float64`: Price impact per foreclosure (default: 0.001 = 0.1%)
- `max_monthly_price_impact::Float64`: Cap on monthly price impact (default: 0.02 = 2%)

# REO Mechanics
- `reo_liquidation_rate::Float64`: Banks sell this fraction of REO monthly (default: 0.10 = 10%)
- `reo_discount::Float64`: REO sells at this discount (default: 0.35 = 65% of value)
"""
@kwdef struct ForeclosureParams
    # Fire sale dynamics
    fire_sale_price_impact::Float64 = 0.001  # Each foreclosure drops prices 0.1%
    max_monthly_price_impact::Float64 = 0.02 # Max 2% monthly price impact
    
    # REO mechanics
    reo_liquidation_rate::Float64 = 0.10     # 10% of REO sold monthly
    reo_discount::Float64 = 0.35             # REO sells at 65% of value
end

"""
    FederalReserve

The Federal Reserve as a first-class economic agent.

# Role
The Fed conducts monetary policy through:
1. Setting the Fed funds rate (influences all borrowing costs)
2. Quantitative easing (buying assets to inject liquidity)
3. Emergency lending (13(3) facilities)
4. Bank bailouts (TARP-style capital injections)
5. (Counterfactual) Homeowner bailouts

# Fields
## Policy Rate
- `fed_funds_rate::Float64`: Current policy rate (starts at 5%)
- `target_rate::Float64`: Target rate from Taylor rule / FOMC
- `rate_at_crisis_start::Float64`: Rate when crisis began (for measuring response)

## Balance Sheet
- `balance_sheet::Float64`: Total Fed assets (\$4T baseline)
- `treasury_holdings::Float64`: Treasury securities held
- `mbs_holdings::Float64`: Mortgage-backed securities held
- `emergency_lending::Float64`: 13(3) facility lending
- `initial_balance_sheet::Float64`: Starting balance sheet for normalization

## QE State
- `is_qe_active::Bool`: Currently conducting QE
- `qe_purchases_this_month::Float64`: Purchases this period
- `cumulative_qe_purchases::Float64`: Total QE to date

## Crisis Mode
- `is_crisis_mode::Bool`: Fed in crisis response mode
- `months_in_crisis::Int`: Duration of current crisis
- `consecutive_normal_months::Int`: Consecutive months of normal conditions (for crisis exit)
- `crisis_start_step::Int`: Step when crisis began

## Bailout Tracking
- `total_bank_bailout_cost::Float64`: Cumulative bank bailout cost
- `total_homeowner_bailout_cost::Float64`: Cumulative homeowner bailout cost
- `banks_bailed_out::Int`: Number of banks bailed out
- `homeowners_helped::Int`: Number of homeowners helped

## REO (Bank-Owned Real Estate)
- `total_reo_inventory::Float64`: Total REO held by banks (value)
- `reo_units::Int`: Number of REO properties

# Notes
The Fed's balance sheet expansion through QE creates money directly.
Unlike fiscal stimulus, QE doesn't add to government debt — it expands
the monetary base. The cost appears as potential future inflation risk,
not as debt service.
"""
@kwdef mutable struct FederalReserve
    # Policy rate
    fed_funds_rate::Float64 = 0.05           # Current rate (5% normal)
    target_rate::Float64 = 0.05              # FOMC target rate
    rate_at_crisis_start::Float64 = 0.05     # Rate when crisis began
    
    # Balance sheet
    balance_sheet::Float64 = 830000.0          # = old 4000 × 207.5 scale ($4T Fed BS at sim scale)
    treasury_holdings::Float64 = 2400.0      # 60% Treasuries
    mbs_holdings::Float64 = 1600.0           # 40% MBS
    emergency_lending::Float64 = 0.0         # 13(3) facilities
    initial_balance_sheet::Float64 = 830000.0     # = old 4000 × 207.5 scale (for normalization tracking)
    
    # QE state
    is_qe_active::Bool = false
    qe_purchases_this_month::Float64 = 0.0
    cumulative_qe_purchases::Float64 = 0.0
    qe_taper_factor::Float64 = 1.0           # 1.0 = full, <1.0 = tapering
    
    # Crisis mode
    is_crisis_mode::Bool = false
    months_in_crisis::Int = 0
    consecutive_normal_months::Int = 0     # For crisis exit: consecutive months where conditions are normal
    crisis_start_step::Int = 0
    
    # Bailout tracking
    total_bank_bailout_cost::Float64 = 0.0
    total_homeowner_bailout_cost::Float64 = 0.0
    banks_bailed_out::Int = 0
    homeowners_helped::Int = 0
    forced_mergers::Int = 0
    
    # REO tracking (bank-owned real estate from foreclosures)
    total_reo_inventory::Float64 = 0.0       # Total REO value
    reo_units::Int = 0                       # Number of properties
end

#==============================================================================#
# Rate Policy Functions
#==============================================================================#

"""
    calculate_taylor_rule_rate(
        fed::FederalReserve,
        inflation::Float64,
        unemployment::Float64,
        params::FedParams
    ) -> Float64

Calculate the Taylor rule target rate.

Taylor Rule: r = r* + 0.5*(π - π*) + 0.5*(u* - u)
Where:
- r* = neutral rate (normal_rate)
- π = current inflation, π* = target inflation
- u = current unemployment, u* = natural unemployment
"""
function calculate_taylor_rule_rate(
    fed::FederalReserve,
    inflation::Float64,
    unemployment::Float64,
    params::FedParams
)
    # Inflation gap (positive = above target = tighten)
    inflation_gap = inflation - params.inflation_target
    
    # Unemployment gap (positive = above natural = loosen)
    # Note: We flip the sign because high unemployment means lower rates
    unemployment_gap = params.neutral_unemployment - unemployment
    
    # Taylor rule
    target = params.normal_rate + 
             params.taylor_inflation_weight * inflation_gap +
             params.taylor_unemployment_weight * unemployment_gap
    
    # Clamp to floor/ceiling
    return clamp(target, params.rate_floor, params.rate_ceiling)
end

"""
    should_cut_rates_emergency(
        fed::FederalReserve,
        unemployment::Float64,
        stock_annual_return::Float64,
        housing_annual_return::Float64,
        params::FedParams
    ) -> Bool

Check if emergency rate cuts are warranted.
"""
function should_cut_rates_emergency(
    fed::FederalReserve,
    unemployment::Float64,
    stock_annual_return::Float64,
    housing_annual_return::Float64,
    params::FedParams
)
    # Emergency triggers
    unemployment_trigger = unemployment > params.rate_cut_unemployment_trigger
    stock_trigger = stock_annual_return < params.rate_cut_stock_trigger
    housing_trigger = housing_annual_return < params.rate_cut_housing_trigger
    
    # Any trigger warrants emergency cuts
    return unemployment_trigger || stock_trigger || housing_trigger
end

"""
    update_fed_rate!(
        fed::FederalReserve,
        inflation::Float64,
        unemployment::Float64,
        stock_annual_return::Float64,
        housing_annual_return::Float64,
        params::FedParams
    )

Update the Fed funds rate based on economic conditions.
"""
function update_fed_rate!(
    fed::FederalReserve,
    inflation::Float64,
    unemployment::Float64,
    stock_annual_return::Float64,
    housing_annual_return::Float64,
    params::FedParams
)
    # Calculate Taylor rule target
    fed.target_rate = calculate_taylor_rule_rate(fed, inflation, unemployment, params)
    
    # Check for emergency conditions
    is_emergency = should_cut_rates_emergency(
        fed, unemployment, stock_annual_return, housing_annual_return, params
    )
    
    # Determine rate adjustment
    if is_emergency && fed.fed_funds_rate > params.rate_floor
        # Emergency cut: larger and faster
        adjustment = -params.emergency_cut_increment
        
        # Enter crisis mode if not already
        if !fed.is_crisis_mode
            fed.is_crisis_mode = true
            fed.rate_at_crisis_start = fed.fed_funds_rate
        end
        fed.months_in_crisis += 1
    elseif fed.fed_funds_rate > fed.target_rate
        # Normal cut toward target
        adjustment = -min(params.rate_cut_increment, fed.fed_funds_rate - fed.target_rate)
    elseif fed.fed_funds_rate < fed.target_rate
        # Hike toward target
        # Allow hiking even during crisis if conditions have been normal for 6+ months
        # (gradual normalization). This prevents rates being stuck at 0% forever.
        if !fed.is_crisis_mode || fed.consecutive_normal_months >= 6
            adjustment = min(params.rate_hike_increment, fed.target_rate - fed.fed_funds_rate)
        else
            adjustment = 0.0  # No hikes during active crisis
        end
    else
        adjustment = 0.0
    end
    
    # Apply adjustment
    fed.fed_funds_rate += adjustment
    fed.fed_funds_rate = clamp(fed.fed_funds_rate, params.rate_floor, params.rate_ceiling)
    
    # Check if crisis is over
    # Crisis exit requires sustained normalization, not just one good month.
    # We track consecutive_normal_months separately from months_in_crisis.
    if fed.is_crisis_mode
        # Crisis exit: labor market must be OK + assets not in freefall.
        # Use a lenient threshold for asset returns — we want to exit crisis
        # during normal post-crash recovery, not wait for a full bull market.
        # The entry triggers (-20% stocks, -10% housing) are much stricter than
        # exit conditions — this asymmetry is realistic (Fed is slow to tighten).
        labor_ok = unemployment < params.rate_cut_unemployment_trigger
        assets_ok = stock_annual_return > -0.20 && housing_annual_return > -0.10
        
        if labor_ok && assets_ok
            fed.consecutive_normal_months += 1
        elseif !labor_ok
            fed.consecutive_normal_months = 0  # Labor deterioration: full reset
        else
            # Asset weakness but labor OK: slow decay instead of full reset
            # This prevents stock volatility from perpetually blocking crisis exit
            fed.consecutive_normal_months = max(0, fed.consecutive_normal_months - 1)
        end
        
        # Need 4 consecutive normal months to exit crisis
        # (6 was too strict — Fed was staying in crisis 58% of months,
        # suppressing both employment and inflation)
        if fed.consecutive_normal_months >= 4
            fed.is_crisis_mode = false
            fed.months_in_crisis = 0
            fed.consecutive_normal_months = 0
        end
    end
end

"""
    get_mortgage_rate(fed::FederalReserve, params::FedParams) -> Float64

Get the current mortgage rate (Fed funds + spread).
"""
function get_mortgage_rate(fed::FederalReserve, params::FedParams)
    return fed.fed_funds_rate + params.mortgage_spread
end

"""
    get_corporate_rate(fed::FederalReserve, params::FedParams, risk_premium::Float64=0.0) -> Float64

Get the corporate borrowing rate (Fed funds + spread + risk premium).
"""
function get_corporate_rate(fed::FederalReserve, params::FedParams, risk_premium::Float64=0.0)
    return fed.fed_funds_rate + params.corporate_spread_base + risk_premium
end

#==============================================================================#
# Quantitative Easing Functions
#==============================================================================#

"""
    should_start_qe(
        fed::FederalReserve,
        unemployment::Float64,
        params::QEParams
    ) -> Bool

Check if QE should be initiated.
"""
function should_start_qe(
    fed::FederalReserve,
    unemployment::Float64,
    params::QEParams
)
    # QE triggers: rate near zero AND still in crisis
    rate_trigger = fed.fed_funds_rate <= params.trigger_rate
    unemployment_trigger = unemployment > params.trigger_unemployment
    crisis_trigger = unemployment_trigger || fed.is_crisis_mode
    not_at_cap = fed.balance_sheet < params.max_balance_sheet
    
    return rate_trigger && crisis_trigger && not_at_cap && !fed.is_qe_active
end

"""
    should_taper_qe(
        fed::FederalReserve,
        unemployment::Float64,
        params::QEParams
    ) -> Bool

Check if QE should begin tapering.
"""
function should_taper_qe(
    fed::FederalReserve,
    unemployment::Float64,
    params::QEParams
)
    return fed.is_qe_active && unemployment < params.taper_unemployment
end

"""
    execute_qe_purchases!(
        fed::FederalReserve,
        banking::BankingSector,
        params::QEParams
    ) -> Float64

Execute QE purchases for this month. Returns amount purchased.

QE mechanics:
1. Fed buys MBS and Treasuries from banks
2. Banks receive cash (reserves) in exchange
3. Bank balance sheets improve (bad assets → cash)
4. Fed balance sheet expands
"""
function execute_qe_purchases!(
    fed::FederalReserve,
    banking,  # BankingSector type
    params::QEParams
)
    if !fed.is_qe_active
        fed.qe_purchases_this_month = 0.0
        return 0.0
    end
    
    # Apply taper factor
    purchase_amount = params.monthly_purchases * fed.qe_taper_factor
    
    # Check balance sheet cap
    remaining_capacity = params.max_balance_sheet - fed.balance_sheet
    purchase_amount = min(purchase_amount, remaining_capacity)
    
    if purchase_amount <= 0
        fed.is_qe_active = false
        fed.qe_purchases_this_month = 0.0
        return 0.0
    end
    
    # Split into MBS and Treasury purchases
    mbs_purchase = purchase_amount * params.mbs_share
    treasury_purchase = purchase_amount * params.treasury_share
    
    # Update Fed holdings
    fed.mbs_holdings += mbs_purchase
    fed.treasury_holdings += treasury_purchase
    fed.balance_sheet += purchase_amount
    fed.qe_purchases_this_month = purchase_amount
    fed.cumulative_qe_purchases += purchase_amount
    
    # MBS purchases help banks: buy bad mortgages → banks get cash
    # Distribute benefit to banks by market share
    for bank in banking.banks
        if !bank.is_insolvent
            bank_share_of_mbs = mbs_purchase * bank.market_share
            # Bank gets cash (equity increases)
            bank.equity += bank_share_of_mbs * 0.5  # Half is "profit" on selling assets
            # Bad debt effectively reduced
            bad_debt_relief = min(bank.cumulative_bad_debt * 0.01, bank_share_of_mbs * 0.3)
            bank.cumulative_bad_debt -= bad_debt_relief
        end
    end
    
    return purchase_amount
end

"""
    update_qe_state!(
        fed::FederalReserve,
        unemployment::Float64,
        params::QEParams
    )

Update QE state (start, continue, taper, or stop).
"""
function update_qe_state!(
    fed::FederalReserve,
    unemployment::Float64,
    params::QEParams
)
    if !fed.is_qe_active
        # Check if QE should start
        if should_start_qe(fed, unemployment, params)
            fed.is_qe_active = true
            fed.qe_taper_factor = 1.0
        end
    else
        # Check if tapering should begin
        if should_taper_qe(fed, unemployment, params)
            fed.qe_taper_factor *= (1.0 - params.taper_rate)
            
            # Stop QE if taper factor very low
            if fed.qe_taper_factor < 0.1
                fed.is_qe_active = false
                fed.qe_taper_factor = 1.0
            end
        end
        
        # Stop if at cap
        if fed.balance_sheet >= params.max_balance_sheet
            fed.is_qe_active = false
        end
    end
end

#==============================================================================#
# Bank Bailout Functions (TARP-style)
#==============================================================================#

"""
    get_bank_tbtf_tier(bank::Bank, params::BailoutParams) -> Int

Determine a bank's Too Big To Fail tier.
- Tier 1: >5% market share (JPM, BofA, Wells, Citi)
- Tier 2: 2-5% market share
- Tier 3: <2% market share (can fail)
"""
function get_bank_tbtf_tier(bank, params::BailoutParams)
    if bank.market_share >= params.tier1_threshold
        return 1
    elseif bank.market_share >= params.tier2_threshold
        return 2
    else
        return 3
    end
end

"""
    bank_needs_bailout(bank::Bank, params::BailoutParams) -> Bool

Check if a bank needs a bailout (equity below regulatory minimum).
"""
function bank_needs_bailout(bank, params::BailoutParams)
    return bank.assets > 0 && bank.capital_ratio < params.bailout_trigger_ratio
end

"""
    calculate_bailout_amount(bank::Bank, banking_params::BankingParams) -> Float64

Calculate the amount needed to recapitalize a bank to target ratio.
"""
function calculate_bailout_amount(bank, target_ratio::Float64)
    target_equity = bank.assets * target_ratio
    shortfall = target_equity - bank.equity
    return max(0.0, shortfall)
end

"""
    execute_bank_bailout!(
        fed::FederalReserve,
        bank::Bank,
        govt::Government,
        params::BailoutParams,
        banking_params::BankingParams
    ) -> Float64

Execute a TARP-style bailout of a bank. Returns bailout cost.

Tier 1: Full recapitalization to 10%
Tier 2: 80% recapitalization or forced merger
Tier 3: FDIC resolution (no bailout)
"""
function execute_bank_bailout!(
    fed::FederalReserve,
    bank,
    govt,  # Government type
    params::BailoutParams,
    target_capital_ratio::Float64
)
    tier = get_bank_tbtf_tier(bank, params)
    
    if tier == 3
        # Tier 3: No bailout, FDIC resolution
        # Bank fails, depositors protected, equity wiped
        bank.is_insolvent = true
        return 0.0
    end
    
    # Calculate bailout amount
    full_bailout = calculate_bailout_amount(bank, target_capital_ratio)
    
    # Apply tier-specific coverage
    coverage = tier == 1 ? params.tier1_coverage : params.tier2_coverage
    bailout_amount = full_bailout * coverage
    
    # Inject capital
    bank.equity += bailout_amount
    bank.capital_ratio = bank.equity / max(bank.assets, 1.0)
    if bank.capital_ratio >= params.bailout_trigger_ratio
        bank.is_insolvent = false
    end
    
    # Track costs
    fed.total_bank_bailout_cost += bailout_amount
    fed.banks_bailed_out += 1
    
    # Add to government debt (TARP was fiscal, not monetary)
    govt.debt += bailout_amount
    
    return bailout_amount
end

"""
    process_bank_bailouts!(
        fed::FederalReserve,
        banking::BankingSector,
        govt::Government,
        params::BailoutParams
    ) -> Float64

Process bailouts for all banks that need them. Returns total bailout cost.
"""
function process_bank_bailouts!(
    fed::FederalReserve,
    banking,
    govt,
    params::BailoutParams
)
    total_bailout_cost = 0.0
    
    for bank in banking.banks
        if bank_needs_bailout(bank, params)
            cost = execute_bank_bailout!(
                fed, bank, govt, params, 
                banking.params.target_capital_ratio
            )
            total_bailout_cost += cost
        end
    end
    
    return total_bailout_cost
end

"""
    find_merger_acquirer(
        failing_bank::Bank,
        banking::BankingSector
    ) -> Union{Bank, Nothing}

Find a healthy bank to acquire a failing bank.
Prefers largest healthy bank (JPM acquiring Bear/WaMu style).
"""
function find_merger_acquirer(failing_bank, banking)
    # Find healthy banks (capital ratio > 8%)
    healthy_banks = filter(b -> b.capital_ratio > 0.08 && b.id != failing_bank.id, 
                          banking.banks)
    
    if isempty(healthy_banks)
        return nothing
    end
    
    # Sort by assets (largest first)
    sort!(healthy_banks, by=b -> b.assets, rev=true)
    
    return healthy_banks[1]
end

"""
    execute_forced_merger!(
        fed::FederalReserve,
        failing_bank::Bank,
        acquirer::Bank,
        govt::Government,
        params::BailoutParams
    ) -> Float64

Execute a forced merger (Bear → JPM, Wachovia → Wells style).
Returns government cost.
"""
function execute_forced_merger!(
    fed::FederalReserve,
    failing_bank,
    acquirer,
    govt,
    params::BailoutParams
)
    # Government sweetener: guarantee portion of bad assets
    bad_asset_guarantee = failing_bank.cumulative_bad_debt * params.merger_sweetener
    
    # Transfer assets and liabilities to acquirer
    acquirer.mortgage_loans += failing_bank.mortgage_loans
    acquirer.firm_loans += failing_bank.firm_loans
    acquirer.liabilities += failing_bank.liabilities
    acquirer.assets = acquirer.mortgage_loans + acquirer.firm_loans
    
    # Acquirer gets government sweetener as equity boost
    acquirer.equity += bad_asset_guarantee
    acquirer.capital_ratio = acquirer.equity / max(acquirer.assets, 1.0)
    
    # Mark failing bank as insolvent (removed from active operations)
    failing_bank.is_insolvent = true
    failing_bank.mortgage_loans = 0.0
    failing_bank.firm_loans = 0.0
    failing_bank.assets = 0.0
    failing_bank.equity = 0.0
    
    # Track
    fed.forced_mergers += 1
    fed.total_bank_bailout_cost += bad_asset_guarantee
    govt.debt += bad_asset_guarantee
    return bad_asset_guarantee
end

#==============================================================================#
# Homeowner Bailout Functions (Counterfactual)
#==============================================================================#

"""
    household_eligible_for_bailout(
        h::Household,
        params::BailoutParams
    ) -> Bool

Check if a household is eligible for homeowner bailout.
Criteria:
- Has a mortgage (home_value > 0)
- Underwater (LTV > 100%) OR delinquent
- Income below cap
"""
function household_eligible_for_bailout(h, params::BailoutParams)
    # Must be enabled
    !params.homeowner_bailout_enabled && return false
    
    # Must have mortgage
    h.home_value <= 0 && return false
    
    # Must be underwater or delinquent
    is_underwater = h.ltv > params.principal_reduction_ltv
    is_delinquent = h.months_delinquent > 0
    !(is_underwater || is_delinquent) && return false
    
    # Income below cap (use wage as proxy for annual income)
    annual_income = h.wage * 12
    annual_income > params.homeowner_bailout_income_cap && return false
    
    return true
end

"""
    calculate_hamp_modification(
        h::Household,
        params::BailoutParams
    ) -> NamedTuple

Calculate HAMP-style mortgage modification.
Returns new payment amount and modification cost.
"""
function calculate_hamp_modification(h, params::BailoutParams)
    # Monthly income
    monthly_income = max(h.wage, 1.0)
    
    # Target payment = 31% of income
    target_payment = monthly_income * params.hamp_target_dti
    
    # Current payment reduction needed
    payment_reduction = h.mortgage_payment - target_payment
    
    if payment_reduction <= 0
        return (new_payment = h.mortgage_payment, cost = 0.0, modified = false)
    end
    
    # Cost = NPV of payment reduction over remaining term (simplified: 5 years)
    # Government subsidizes the difference
    months_subsidized = 60  # 5 years
    modification_cost = payment_reduction * months_subsidized
    
    return (new_payment = target_payment, cost = modification_cost, modified = true)
end

"""
    calculate_principal_reduction(
        h::Household,
        params::BailoutParams
    ) -> NamedTuple

Calculate principal reduction to bring LTV to 100%.
Returns new balance and cost.
"""
function calculate_principal_reduction(h, params::BailoutParams)
    if h.ltv <= params.principal_reduction_ltv
        return (new_balance = h.mortgage_balance, cost = 0.0, reduced = false)
    end
    
    # Target balance = 100% of home value
    target_balance = h.home_value * params.principal_reduction_ltv
    
    # Principal reduction
    reduction = h.mortgage_balance - target_balance
    
    return (new_balance = target_balance, cost = reduction, reduced = true)
end

"""
    execute_homeowner_bailout!(
        fed::FederalReserve,
        h::Household,
        govt::Government,
        params::BailoutParams,
        housing_params::HousingMarketParams
    ) -> Float64

Execute homeowner bailout (HAMP + principal reduction).
Returns total cost.
"""
function execute_homeowner_bailout!(
    fed::FederalReserve,
    h,
    govt,
    params::BailoutParams,
    mortgage_rate::Float64,
    mortgage_term::Int
)
    total_cost = 0.0
    
    # 1. Principal reduction (if underwater)
    principal_result = calculate_principal_reduction(h, params)
    if principal_result.reduced
        h.mortgage_balance = principal_result.new_balance
        total_cost += principal_result.cost
        
        # Recalculate payment with new principal
        h.mortgage_payment = calculate_mortgage_payment(
            h.mortgage_balance, mortgage_rate, mortgage_term
        )
    end
    
    # 2. Payment modification (HAMP)
    hamp_result = calculate_hamp_modification(h, params)
    if hamp_result.modified
        h.mortgage_payment = hamp_result.new_payment
        total_cost += hamp_result.cost
    end
    
    # 3. Update household state
    h.ltv = h.mortgage_balance / max(h.home_value, 1.0)
    h.home_equity = h.home_value - h.mortgage_balance
    h.months_delinquent = 0  # Cured
    
    # Track costs
    fed.total_homeowner_bailout_cost += total_cost
    fed.homeowners_helped += 1
    govt.debt += total_cost
    return total_cost
end

"""
    process_homeowner_bailouts!(
        fed::FederalReserve,
        households::Vector{Household},
        govt::Government,
        params::BailoutParams,
        housing_params::HousingMarketParams
    ) -> NamedTuple

Process bailouts for all eligible homeowners.
"""
function process_homeowner_bailouts!(
    fed::FederalReserve,
    households::Vector,
    govt,
    params::BailoutParams,
    mortgage_rate::Float64,
    mortgage_term::Int
)
    if !params.homeowner_bailout_enabled
        return (total_cost = 0.0, households_helped = 0)
    end
    
    total_cost = 0.0
    helped = 0
    
    for h in households
        if household_eligible_for_bailout(h, params)
            cost = execute_homeowner_bailout!(
                fed, h, govt, params, mortgage_rate, mortgage_term
            )
            total_cost += cost
            helped += 1
        end
    end
    
    return (total_cost = total_cost, households_helped = helped)
end

#==============================================================================#
# Foreclosure Cascade Functions
#==============================================================================#

"""
    apply_fire_sale_impact!(
        housing_market::HousingMarket,
        foreclosures_this_month::Int,
        params::ForeclosureParams
    )

Apply fire sale price impact from foreclosures.
More foreclosures → lower prices → more underwater → more foreclosures.
"""
function apply_fire_sale_impact!(
    housing_market,
    foreclosures_this_month::Int,
    params::ForeclosureParams
)
    if foreclosures_this_month <= 0
        return
    end
    
    # Calculate price impact
    raw_impact = foreclosures_this_month * params.fire_sale_price_impact
    
    # Cap at max monthly impact
    price_impact = min(raw_impact, params.max_monthly_price_impact)
    
    # Apply to home price index (negative)
    housing_market.price_index *= (1.0 - price_impact)
    housing_market.price_index = max(housing_market.price_index, 30.0)  # Floor
end

"""
    add_to_reo!(fed::FederalReserve, home_value::Float64)

Add a foreclosed property to REO inventory.
"""
function add_to_reo!(fed::FederalReserve, home_value::Float64)
    fed.total_reo_inventory += home_value
    fed.reo_units += 1
end

"""
    liquidate_reo!(
        fed::FederalReserve,
        banking::BankingSector,
        params::ForeclosureParams
    ) -> Float64

Liquidate portion of REO inventory. Returns proceeds.
"""
function liquidate_reo!(
    fed::FederalReserve,
    banking,
    params::ForeclosureParams
)
    if fed.reo_units <= 0 || fed.total_reo_inventory <= 0
        return 0.0
    end
    
    # Liquidate portion of inventory
    units_to_sell = max(1, round(Int, fed.reo_units * params.reo_liquidation_rate))
    avg_value = fed.total_reo_inventory / fed.reo_units
    
    # Sell at discount
    proceeds_per_unit = avg_value * (1.0 - params.reo_discount)
    total_proceeds = proceeds_per_unit * units_to_sell
    
    # Update REO tracking
    fed.reo_units -= units_to_sell
    fed.total_reo_inventory -= avg_value * units_to_sell
    fed.reo_units = max(0, fed.reo_units)
    fed.total_reo_inventory = max(0.0, fed.total_reo_inventory)
    
    # Distribute proceeds to banks by market share
    for bank in banking.banks
        if !bank.is_insolvent
            bank_proceeds = total_proceeds * bank.market_share
            bank.equity += bank_proceeds
        end
    end
    
    return total_proceeds
end

#==============================================================================#
# Main Fed Update Function
#==============================================================================#

"""
    update_federal_reserve!(
        fed::FederalReserve,
        economy::Economy,
        inflation::Float64,
        unemployment::Float64,
        stock_annual_return::Float64,
        housing_annual_return::Float64;
        fed_params::FedParams = FedParams(),
        qe_params::QEParams = QEParams(),
        bailout_params::BailoutParams = BailoutParams(),
        foreclosure_params::ForeclosureParams = ForeclosureParams()
    )

Main update function for Federal Reserve. Called once per step.
"""
function update_federal_reserve!(
    fed::FederalReserve,
    banking,
    govt,
    households::Vector,
    housing_market,
    inflation::Float64,
    unemployment::Float64,
    stock_annual_return::Float64,
    housing_annual_return::Float64;
    fed_params::FedParams = FedParams(),
    qe_params::QEParams = QEParams(),
    bailout_params::BailoutParams = BailoutParams(),
    foreclosure_params::ForeclosureParams = ForeclosureParams()
)
    # 1. Update Fed funds rate
    update_fed_rate!(fed, inflation, unemployment, stock_annual_return, 
                     housing_annual_return, fed_params)
    
    # 2. Update QE state and execute purchases
    update_qe_state!(fed, unemployment, qe_params)
    execute_qe_purchases!(fed, banking, qe_params)
    
    # 3. Process bank bailouts
    process_bank_bailouts!(fed, banking, govt, bailout_params)
    
    # 4. Process homeowner bailouts (if enabled)
    mortgage_rate = get_mortgage_rate(fed, fed_params)
    process_homeowner_bailouts!(
        fed, households, govt, bailout_params,
        mortgage_rate, 30  # 30-year term
    )
    
    # 5. Apply fire sale dynamics
    apply_fire_sale_impact!(housing_market, housing_market.foreclosures_this_month, 
                           foreclosure_params)
    
    # 6. Liquidate REO
    liquidate_reo!(fed, banking, foreclosure_params)
end

#==============================================================================#
# Statistics & Reporting
#==============================================================================#

"""
    fed_statistics(fed::FederalReserve) -> NamedTuple

Get summary statistics for the Federal Reserve.
"""
function fed_statistics(fed::FederalReserve)
    return (
        fed_funds_rate = fed.fed_funds_rate,
        target_rate = fed.target_rate,
        balance_sheet = fed.balance_sheet,
        mbs_holdings = fed.mbs_holdings,
        treasury_holdings = fed.treasury_holdings,
        is_qe_active = fed.is_qe_active,
        qe_purchases_this_month = fed.qe_purchases_this_month,
        cumulative_qe_purchases = fed.cumulative_qe_purchases,
        is_crisis_mode = fed.is_crisis_mode,
        months_in_crisis = fed.months_in_crisis,
        total_bank_bailout_cost = fed.total_bank_bailout_cost,
        total_homeowner_bailout_cost = fed.total_homeowner_bailout_cost,
        banks_bailed_out = fed.banks_bailed_out,
        homeowners_helped = fed.homeowners_helped,
        forced_mergers = fed.forced_mergers,
        reo_units = fed.reo_units,
        total_reo_inventory = fed.total_reo_inventory,
    )
end

"""
    print_fed_report(fed::FederalReserve)

Print a formatted report of Federal Reserve status.
"""
function print_fed_report(fed::FederalReserve)
    stats = fed_statistics(fed)
    
    println("\n========== FEDERAL RESERVE REPORT ==========")
    println("Fed Funds Rate:       $(round(stats.fed_funds_rate * 100, digits=2))%")
    println("Target Rate:          $(round(stats.target_rate * 100, digits=2))%")
    println("Crisis Mode:          $(stats.is_crisis_mode ? "YES ($(stats.months_in_crisis) months)" : "No")")
    println()
    println("Balance Sheet:        \$$(round(stats.balance_sheet, digits=0))B")
    println("  MBS Holdings:       \$$(round(stats.mbs_holdings, digits=0))B")
    println("  Treasury Holdings:  \$$(round(stats.treasury_holdings, digits=0))B")
    println("QE Active:            $(stats.is_qe_active ? "YES" : "No")")
    println("Cumulative QE:        \$$(round(stats.cumulative_qe_purchases, digits=0))B")
    println()
    println("Bank Bailouts:        $(stats.banks_bailed_out) banks")
    println("  Total Cost:         \$$(round(stats.total_bank_bailout_cost, digits=0))B")
    println("  Forced Mergers:     $(stats.forced_mergers)")
    println()
    println("Homeowner Bailouts:   $(stats.homeowners_helped) households")
    println("  Total Cost:         \$$(round(stats.total_homeowner_bailout_cost, digits=0))B")
    println()
    println("REO Inventory:        $(stats.reo_units) properties")
    println("  Total Value:        \$$(round(stats.total_reo_inventory, digits=0))")
    println("=" ^ 45)
end
