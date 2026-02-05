# Phase 12: Fiscal Stimulus
# Automatic stabilizers and discretionary fiscal response to crises

"""
    StimulusParams

Parameters for fiscal stimulus programs including automatic stabilizers
and discretionary crisis response.

# Subphase 12a: Automatic Stabilizers (always on)
Unemployment Insurance provides a safety net for displaced workers,
replacing 50% of prior wages for up to 26 weeks. This is funded by
payroll taxes and acts as an automatic stabilizer.

# Subphase 12b: Discretionary Stimulus (triggered by crisis)
ARRA-style fiscal stimulus activates when unemployment exceeds the trigger.
Components include tax rebates, infrastructure spending, and safety net expansion.
Enhanced UI (like the 600 dollar CARES Act bonus) and stimulus checks are also available.

# Subphase 12c: Firm Support
PPP-style grants help firms retain workers during crises.
Conditional on maintaining headcount.

# Fields

## Unemployment Insurance (Automatic Stabilizer)
- `ui_weeks::Int`: Maximum weeks of UI benefits (default: 26)
- `ui_replacement_rate::Float64`: UI as fraction of prior wage (default: 0.50)
- `ui_payroll_tax_rate::Float64`: FUTA-style tax rate (default: 0.006)
- `ui_enabled::Bool`: Toggle UI system on/off (default: true)

## Progressive Taxation
- `progressive_tax_enabled::Bool`: Enable progressive tax brackets (default: false)
- `tax_brackets::Vector{Float64}`: Income thresholds [low, mid, high]
- `tax_rates::Vector{Float64}`: Marginal rates for each bracket

## Discretionary Stimulus Triggers
- `stimulus_unemployment_trigger::Float64`: Unemployment rate to activate (default: 0.08)
- `stimulus_active::Bool`: Is discretionary stimulus currently active
- `stimulus_cooldown_months::Int`: Months before stimulus can reactivate (default: 24)
- `months_since_stimulus::Int`: Tracking for cooldown

## ARRA-Style Stimulus Package
- `stimulus_total::Float64`: Total package size (0 = auto-calculate based on GDP gap)
- `stimulus_tax_share::Float64`: Share as tax cuts/rebates (default: 0.33)
- `stimulus_spending_share::Float64`: Share as infrastructure spending (default: 0.40)
- `stimulus_safety_net_share::Float64`: Share as safety net transfers (default: 0.27)
- `stimulus_multiplier::Float64`: Fiscal multiplier for spending (default: 1.5)
- `stimulus_duration_months::Int`: Duration of discretionary stimulus (default: 24)

## Enhanced UI (Crisis Mode)
- `ui_bonus::Float64`: Extra weekly benefit (like 600/week CARES, default: 0)
- `ui_extension_weeks::Int`: Extra weeks beyond base 26 (default: 0)
- `enhanced_ui_enabled::Bool`: Toggle enhanced UI (default: false)

## Direct Payments (Stimulus Checks)
- `stimulus_check_amount::Float64`: Amount per adult (default: 0)
- `stimulus_income_cutoff::Float64`: Phase-out threshold (default: 75000)
- `stimulus_income_phaseout::Float64`: Income range for phase-out (default: 25000)
- `stimulus_checks_sent::Int`: Tracking how many checks sent

## PPP-Style Firm Support (Subphase 12c)
- `ppp_enabled::Bool`: Toggle PPP-style grants (default: false)
- `ppp_months_covered::Int`: Months of payroll covered (default: 2)
- `ppp_forgiveness_rate::Float64`: Fraction forgiven if headcount maintained (default: 1.0)
- `ppp_total_disbursed::Float64`: Tracking total PPP disbursed
- `ppp_total_forgiven::Float64`: Tracking total PPP forgiven

## Bailout Comparison Tracking
These track the counterfactual comparison between bank vs homeowner bailouts
- `total_ui_paid::Float64`: Cumulative UI payments
- `total_stimulus_paid::Float64`: Cumulative stimulus spending
- `total_ppp_paid::Float64`: Cumulative PPP grants
- `total_fiscal_cost::Float64`: Total fiscal cost of stimulus programs

"""
@kwdef struct StimulusParams
    #==========================================================================
    # Automatic Stabilizers (always on by default)
    ==========================================================================#
    
    # Unemployment Insurance
    ui_weeks::Int = 26                           # Standard 26 weeks
    ui_replacement_rate::Float64 = 0.50          # 50% of prior wage
    ui_payroll_tax_rate::Float64 = 0.006         # 0.6% FUTA rate
    ui_max_weekly_benefit::Float64 = 500.0       # Weekly cap (state average ~450)
    ui_enabled::Bool = true
    
    # Progressive taxation (Phase 12a.2)
    # Note: The basic progressive effect is already captured by income_tax_rate
    # applying to wages (workers) and corporate_tax_rate to profits (firms).
    # This adds bracket-based marginal rates for more realism.
    progressive_tax_enabled::Bool = false         # Optional enhancement
    tax_brackets::Vector{Float64} = [2500.0, 8333.0, 16667.0]  # Monthly: ~30K, 100K, 200K annual
    tax_rates::Vector{Float64} = [0.10, 0.22, 0.32, 0.37]      # Marginal rates
    
    #==========================================================================
    # Discretionary Stimulus (triggered by crisis)
    ==========================================================================#
    
    # Triggers
    stimulus_unemployment_trigger::Float64 = 0.08  # 8% unemployment activates
    stimulus_gdp_decline_trigger::Float64 = -0.02  # OR -2% GDP growth (quarterly)
    stimulus_cooldown_months::Int = 24             # Cooldown before reactivation
    
    # ARRA-style package composition
    stimulus_gdp_share::Float64 = 0.05           # Default: 5% of annual GDP
    stimulus_tax_share::Float64 = 0.33           # 33% as tax rebates
    stimulus_spending_share::Float64 = 0.40      # 40% as govt spending
    stimulus_safety_net_share::Float64 = 0.27    # 27% as transfers
    stimulus_duration_months::Int = 24            # Spread over 24 months
    
    # Fiscal multipliers (from research)
    # Tax cuts: 0.5-1.0, Infrastructure: 1.5-2.0, Transfers to poor: 1.5
    tax_multiplier::Float64 = 0.75
    spending_multiplier::Float64 = 1.70
    transfer_multiplier::Float64 = 1.50
    
    #==========================================================================
    # Enhanced UI (Crisis Mode)
    ==========================================================================#
    
    enhanced_ui_enabled::Bool = false
    ui_bonus::Float64 = 600.0                    # Like 600/week CARES Act
    ui_extension_weeks::Int = 13                 # 13 extra weeks (39 total)
    
    #==========================================================================
    # Direct Payments (Stimulus Checks)
    ==========================================================================#
    
    stimulus_check_amount::Float64 = 0.0         # 0 = disabled
    stimulus_income_cutoff::Float64 = 75000.0    # Phase-out starts
    stimulus_income_phaseout::Float64 = 25000.0  # Full phase-out range
    
    #==========================================================================
    # PPP-Style Firm Support (Subphase 12c)
    ==========================================================================#
    
    ppp_enabled::Bool = false
    ppp_months_covered::Int = 2                  # 2 months of payroll
    ppp_forgiveness_rate::Float64 = 1.0          # 100% forgiven if headcount kept
    ppp_eligibility_threshold::Float64 = 500.0   # Max employees for eligibility
    ppp_headcount_tolerance::Float64 = 0.10      # 10% headcount drop allowed
end

"""
    StimulusState

Mutable state tracking for active stimulus programs.
Attached to Economy for persistence across steps.
"""
@kwdef mutable struct StimulusState
    # Stimulus activation state
    is_active::Bool = false
    months_active::Int = 0
    months_since_last_stimulus::Int = 0
    
    # Stimulus budget tracking (for multi-month disbursement)
    remaining_tax_cuts::Float64 = 0.0
    remaining_spending::Float64 = 0.0
    remaining_transfers::Float64 = 0.0
    
    # Enhanced UI state
    enhanced_ui_active::Bool = false
    
    # PPP state
    ppp_active::Bool = false
    ppp_firms_enrolled::Set{Int} = Set{Int}()
    ppp_baseline_headcount::Dict{Int, Int} = Dict{Int, Int}()
    
    # Cumulative tracking
    total_ui_paid::Float64 = 0.0
    total_enhanced_ui_paid::Float64 = 0.0
    total_tax_cuts_paid::Float64 = 0.0
    total_infrastructure_spent::Float64 = 0.0
    total_transfers_paid::Float64 = 0.0
    total_stimulus_checks_paid::Float64 = 0.0
    total_ppp_disbursed::Float64 = 0.0
    total_ppp_forgiven::Float64 = 0.0
    n_stimulus_checks_sent::Int = 0
    n_ppp_firms_helped::Int = 0
end

#==============================================================================#
# Automatic Stabilizer Functions (Subphase 12a)
#==============================================================================#

"""
    calculate_ui_benefit(h::Household, stimulus_params::StimulusParams) -> Float64

Calculate unemployment insurance benefit for a household.

UI = min(replacement_rate × prior_wage, max_weekly_benefit) × 4.33 weeks/month

Only paid if:
- Household is unemployed
- Household has been employed in the past (has wage history)
- Within benefit duration (26 weeks = ~6 months)
"""
function calculate_ui_benefit(
    prior_wage::Float64,
    months_unemployed::Int,
    stimulus_params::StimulusParams
)
    # Check duration eligibility
    max_months = stimulus_params.ui_weeks / 4.33  # Convert weeks to months
    if months_unemployed > max_months
        return 0.0
    end
    
    # Calculate weekly benefit (capped)
    weekly_benefit = min(
        prior_wage / 4.33 * stimulus_params.ui_replacement_rate,  # Replace prior weekly wage
        stimulus_params.ui_max_weekly_benefit
    )
    
    # Monthly benefit (average 4.33 weeks per month)
    monthly_benefit = weekly_benefit * 4.33
    
    return monthly_benefit
end

"""
    calculate_enhanced_ui_benefit(h::Household, stimulus_params::StimulusParams, 
                                  stimulus_state::StimulusState) -> Float64

Calculate enhanced UI benefit during crisis mode.
Adds the UI bonus (like 600/week CARES Act) and extends duration.
"""
function calculate_enhanced_ui_benefit(
    prior_wage::Float64,
    months_unemployed::Int,
    stimulus_params::StimulusParams,
    stimulus_state::StimulusState
)
    if !stimulus_state.enhanced_ui_active
        return 0.0
    end
    
    # Extended duration
    max_weeks = stimulus_params.ui_weeks + stimulus_params.ui_extension_weeks
    max_months = max_weeks / 4.33
    
    if months_unemployed > max_months
        return 0.0
    end
    
    # Only enhanced portion if already receiving base UI
    if months_unemployed <= stimulus_params.ui_weeks / 4.33
        # During base UI period: just the bonus
        return stimulus_params.ui_bonus * 4.33  # Weekly bonus × weeks/month
    else
        # Extension period: base benefit + bonus
        base = calculate_ui_benefit(prior_wage, 1, stimulus_params)  # Force eligibility check
        return base + stimulus_params.ui_bonus * 4.33
    end
end

"""
    calculate_progressive_tax(income::Float64, stimulus_params::StimulusParams) -> Float64

Calculate tax using progressive brackets.
Returns tax amount.
"""
function calculate_progressive_tax(income::Float64, stimulus_params::StimulusParams)
    if !stimulus_params.progressive_tax_enabled || income <= 0
        return 0.0
    end
    
    brackets = stimulus_params.tax_brackets
    rates = stimulus_params.tax_rates
    
    total_tax = 0.0
    remaining_income = income
    
    for (i, threshold) in enumerate(brackets)
        if i == 1
            taxable = min(remaining_income, threshold)
        else
            taxable = min(remaining_income, threshold - brackets[i-1])
        end
        
        if taxable > 0
            total_tax += taxable * rates[i]
            remaining_income -= taxable
        end
    end
    
    # Remaining income taxed at highest rate
    if remaining_income > 0 && length(rates) > length(brackets)
        total_tax += remaining_income * rates[end]
    end
    
    return total_tax
end

#==============================================================================#
# Discretionary Stimulus Functions (Subphase 12b)
#==============================================================================#

"""
    should_activate_stimulus(unemployment_rate::Float64, gdp_growth::Float64,
                            stimulus_params::StimulusParams, 
                            stimulus_state::StimulusState) -> Bool

Check if discretionary stimulus should be activated.
Triggers on unemployment > threshold OR GDP decline > threshold.
Respects cooldown period.
"""
function should_activate_stimulus(
    unemployment_rate::Float64,
    gdp_growth::Float64,
    stimulus_params::StimulusParams,
    stimulus_state::StimulusState
)
    # Already active?
    if stimulus_state.is_active
        return false
    end
    
    # Cooldown period
    if stimulus_state.months_since_last_stimulus < stimulus_params.stimulus_cooldown_months
        return false
    end
    
    # Check triggers
    unemployment_trigger = unemployment_rate >= stimulus_params.stimulus_unemployment_trigger
    gdp_trigger = gdp_growth <= stimulus_params.stimulus_gdp_decline_trigger
    
    return unemployment_trigger || gdp_trigger
end

"""
    activate_stimulus!(stimulus_state::StimulusState, annual_gdp::Float64,
                       stimulus_params::StimulusParams)

Initialize a new discretionary stimulus program.
Sets up monthly disbursement budgets based on package size and duration.
"""
function activate_stimulus!(
    stimulus_state::StimulusState,
    annual_gdp::Float64,
    stimulus_params::StimulusParams
)
    # Calculate total package size
    total_package = annual_gdp * stimulus_params.stimulus_gdp_share
    
    # Divide into components
    tax_total = total_package * stimulus_params.stimulus_tax_share
    spending_total = total_package * stimulus_params.stimulus_spending_share
    transfer_total = total_package * stimulus_params.stimulus_safety_net_share
    
    # Set up monthly disbursement
    duration = stimulus_params.stimulus_duration_months
    stimulus_state.remaining_tax_cuts = tax_total
    stimulus_state.remaining_spending = spending_total
    stimulus_state.remaining_transfers = transfer_total
    
    # Activate
    stimulus_state.is_active = true
    stimulus_state.months_active = 0
    stimulus_state.months_since_last_stimulus = 0
    
    # Activate enhanced UI and PPP
    stimulus_state.enhanced_ui_active = stimulus_params.enhanced_ui_enabled
    stimulus_state.ppp_active = stimulus_params.ppp_enabled
end

"""
    disburse_monthly_stimulus!(stimulus_state::StimulusState, 
                               stimulus_params::StimulusParams) -> NamedTuple

Disburse one month's worth of stimulus spending.
Returns the amounts for each category.
"""
function disburse_monthly_stimulus!(
    stimulus_state::StimulusState,
    stimulus_params::StimulusParams
)
    if !stimulus_state.is_active
        return (tax_cuts=0.0, spending=0.0, transfers=0.0)
    end
    
    duration = stimulus_params.stimulus_duration_months
    months_remaining = duration - stimulus_state.months_active
    
    if months_remaining <= 0
        # Stimulus period ended
        stimulus_state.is_active = false
        stimulus_state.enhanced_ui_active = false
        stimulus_state.ppp_active = false
        return (tax_cuts=0.0, spending=0.0, transfers=0.0)
    end
    
    # Disburse equal monthly amounts of remaining budget
    tax_cut_month = stimulus_state.remaining_tax_cuts / months_remaining
    spending_month = stimulus_state.remaining_spending / months_remaining
    transfer_month = stimulus_state.remaining_transfers / months_remaining
    
    # Deduct from remaining
    stimulus_state.remaining_tax_cuts -= tax_cut_month
    stimulus_state.remaining_spending -= spending_month
    stimulus_state.remaining_transfers -= transfer_month
    
    # Track cumulative
    stimulus_state.total_tax_cuts_paid += tax_cut_month
    stimulus_state.total_infrastructure_spent += spending_month
    stimulus_state.total_transfers_paid += transfer_month
    
    stimulus_state.months_active += 1
    
    return (tax_cuts=tax_cut_month, spending=spending_month, transfers=transfer_month)
end

"""
    calculate_stimulus_check(income::Float64, stimulus_params::StimulusParams) -> Float64

Calculate stimulus check amount for a household based on income.
Phases out linearly above cutoff.
"""
function calculate_stimulus_check(income::Float64, stimulus_params::StimulusParams)
    if stimulus_params.stimulus_check_amount <= 0
        return 0.0
    end
    
    annual_income = income * 12  # Convert monthly to annual
    
    if annual_income <= stimulus_params.stimulus_income_cutoff
        return stimulus_params.stimulus_check_amount
    end
    
    excess = annual_income - stimulus_params.stimulus_income_cutoff
    phaseout = excess / stimulus_params.stimulus_income_phaseout
    
    if phaseout >= 1.0
        return 0.0
    end
    
    return stimulus_params.stimulus_check_amount * (1.0 - phaseout)
end

#==============================================================================#
# PPP-Style Firm Support Functions (Subphase 12c)
#==============================================================================#

"""
    firm_eligible_for_ppp(firm, stimulus_params::StimulusParams) -> Bool

Check if a firm is eligible for PPP-style support.
"""
function firm_eligible_for_ppp(
    n_employees::Int,
    sector::Symbol,
    stimulus_params::StimulusParams
)
    # Size eligibility
    if n_employees > stimulus_params.ppp_eligibility_threshold
        return false
    end
    
    # Sector eligibility (private sector firms only)
    if sector ∉ (:private, :contractor, :self_employed)
        return false
    end
    
    return true
end

"""
    calculate_ppp_grant(firm, stimulus_params::StimulusParams) -> Float64

Calculate PPP grant amount for a firm.
Grant = months_covered × monthly_payroll
"""
function calculate_ppp_grant(
    n_employees::Int,
    wage_offer::Float64,
    stimulus_params::StimulusParams
)
    monthly_payroll = n_employees * wage_offer
    return monthly_payroll * stimulus_params.ppp_months_covered
end

"""
    check_ppp_forgiveness(current_headcount::Int, baseline_headcount::Int,
                          stimulus_params::StimulusParams) -> Float64

Check if PPP loan should be forgiven based on headcount retention.
Returns forgiveness rate (0.0 to 1.0).
"""
function check_ppp_forgiveness(
    current_headcount::Int,
    baseline_headcount::Int,
    stimulus_params::StimulusParams
)
    if baseline_headcount <= 0
        return 1.0  # Edge case: fully forgive
    end
    
    retention_rate = current_headcount / baseline_headcount
    
    if retention_rate >= (1.0 - stimulus_params.ppp_headcount_tolerance)
        # Maintained headcount within tolerance → full forgiveness
        return stimulus_params.ppp_forgiveness_rate
    else
        # Partial forgiveness proportional to retention
        return retention_rate * stimulus_params.ppp_forgiveness_rate
    end
end
