# Shared utilities for scenario testing
# Phase 13: Crisis Cascade Integration

# Only load modules if not already loaded
if !@isdefined(EconSim)
    using Pkg
    Pkg.activate(joinpath(@__DIR__, "..", ".."))
    
    include(joinpath(@__DIR__, "..", "..", "src", "econsim", "EconSim.jl"))
    using .EconSim
end

using Random
using JSON
using Printf

#==============================================================================#
# Scenario Result Type
#==============================================================================#

"""
Captures key metrics from a scenario run for comparison.
"""
struct ScenarioResult
    name::String
    seed::Int
    
    # Crisis metrics
    peak_unemployment::Float64
    gdp_decline::Float64              # Max % decline from peak
    stock_decline::Float64            # Max % decline from peak
    housing_decline::Float64          # Max % decline from peak
    recovery_months::Int              # Months to return to pre-crisis GDP
    
    # Policy costs
    total_bailout_cost::Float64       # Bank + homeowner bailouts
    bank_bailout_cost::Float64
    homeowner_bailout_cost::Float64
    qe_total::Float64                 # Fed QE purchases
    stimulus_total::Float64           # Fiscal stimulus
    
    # Damage metrics
    total_foreclosures::Int
    total_insolvencies::Int
    banks_failed::Int
    
    # Final state
    final_unemployment::Float64
    final_gdp::Float64
    final_debt_to_gdp::Float64
    
    # Inequality (optional)
    final_gini::Float64
end

#==============================================================================#
# Helper Functions
#==============================================================================#

"""
Calculate peak unemployment from history.
"""
function peak_unemployment(history::Vector{StepMetrics})
    maximum(m.unemployment_rate for m in history)
end

"""
Calculate GDP decline (negative means contraction).
"""
function calculate_gdp_decline(history::Vector{StepMetrics})
    gdps = [m.gdp for m in history]
    if isempty(gdps) || all(g -> g <= 0, gdps)
        return 0.0
    end
    
    # Find peak GDP before any major decline
    peak_gdp = maximum(gdps)
    trough_gdp = minimum(gdps)
    
    if peak_gdp <= 0
        return 0.0
    end
    
    return (trough_gdp - peak_gdp) / peak_gdp
end

"""
Calculate stock market decline from peak.
"""
function calculate_stock_decline(history::Vector{StepMetrics})
    indices = [m.stock_index for m in history]
    if isempty(indices) || all(i -> i <= 0, indices)
        return 0.0
    end
    
    peak_idx = maximum(indices)
    trough_idx = minimum(indices)
    
    return (trough_idx - peak_idx) / peak_idx
end

"""
Calculate housing decline from peak.
"""
function calculate_housing_decline(history::Vector{StepMetrics})
    indices = [m.home_price_index for m in history]
    if isempty(indices) || all(i -> i <= 0, indices)
        return 0.0
    end
    
    peak_idx = maximum(indices)
    trough_idx = minimum(indices)
    
    return (trough_idx - peak_idx) / peak_idx
end

"""
Calculate recovery time in months.
Recovery = GDP returns to 95% of pre-crisis peak
"""
function calculate_recovery_months(history::Vector{StepMetrics}, crisis_start::Int)
    if crisis_start < 1 || crisis_start > length(history)
        return 0
    end
    
    pre_crisis_gdp = history[crisis_start].gdp
    recovery_threshold = pre_crisis_gdp * 0.95
    
    for i in crisis_start:length(history)
        if history[i].gdp >= recovery_threshold
            return i - crisis_start
        end
    end
    
    return length(history) - crisis_start  # Never recovered
end

"""
Find when crisis started (unemployment spike or stock crash).
"""
function find_crisis_start(history::Vector{StepMetrics}; unemployment_threshold=0.08, stock_drop_threshold=-0.20)
    for i in 2:length(history)
        # Unemployment spike
        if history[i].unemployment_rate > unemployment_threshold
            return i
        end
        # Stock crash
        if history[i].stock_monthly_return < stock_drop_threshold / 12
            return i
        end
    end
    return 1  # No crisis detected
end

"""
Calculate a simple Gini coefficient from household wealth distribution.
"""
function calculate_gini(households::Vector)
    n = length(households)
    if n == 0
        return 0.0
    end
    
    wealths = sort([max(h.wealth, 0.0) for h in households])
    total_wealth = sum(wealths)
    
    if total_wealth <= 0
        return 0.0
    end
    
    # Gini formula
    cumsum_wealth = cumsum(wealths)
    gini = 1 - 2 * sum((n - i + 0.5) * wealths[i] for i in 1:n) / (n * total_wealth)
    
    return clamp(gini, 0.0, 1.0)
end

"""
Create ScenarioResult from simulation history and final economy.
"""
function create_scenario_result(
    name::String,
    seed::Int,
    history::Vector{StepMetrics},
    economy::Economy;
    crisis_start::Int = 0
)
    if crisis_start == 0
        crisis_start = find_crisis_start(history)
    end
    
    # Calculate metrics
    peak_unemp = peak_unemployment(history)
    gdp_dec = calculate_gdp_decline(history)
    stock_dec = calculate_stock_decline(history)
    housing_dec = calculate_housing_decline(history)
    recovery = calculate_recovery_months(history, crisis_start)
    
    # Policy costs from final state
    fed = economy.federal_reserve
    stimulus = economy.stimulus_state
    
    # Calculate total stimulus cost from components
    total_stimulus = stimulus.total_ui_paid + stimulus.total_enhanced_ui_paid + 
                     stimulus.total_tax_cuts_paid + stimulus.total_infrastructure_spent +
                     stimulus.total_transfers_paid + stimulus.total_stimulus_checks_paid +
                     stimulus.total_ppp_disbursed
    
    # Cumulative from history
    total_foreclosures = length(history) > 0 ? history[end].total_foreclosures : 0
    total_insolvencies = length(history) > 0 ? history[end].total_insolvencies : 0
    
    # Final state
    final_m = history[end]
    annual_gdp = final_m.gdp * 12
    debt_to_gdp = annual_gdp > 0 ? economy.government.debt / annual_gdp : 0.0
    
    # Gini
    gini = calculate_gini(economy.households)
    
    return ScenarioResult(
        name,
        seed,
        peak_unemp,
        gdp_dec,
        stock_dec,
        housing_dec,
        recovery,
        fed.total_bank_bailout_cost + fed.total_homeowner_bailout_cost,
        fed.total_bank_bailout_cost,
        fed.total_homeowner_bailout_cost,
        fed.cumulative_qe_purchases,
        total_stimulus,
        total_foreclosures,
        total_insolvencies,
        fed.banks_bailed_out,
        final_m.unemployment_rate,
        final_m.gdp,
        debt_to_gdp,
        gini
    )
end

"""
Save scenario result to JSON.
"""
function save_result(result::ScenarioResult, filepath::String)
    data = Dict(
        "name" => result.name,
        "seed" => result.seed,
        "peak_unemployment" => result.peak_unemployment,
        "gdp_decline" => result.gdp_decline,
        "stock_decline" => result.stock_decline,
        "housing_decline" => result.housing_decline,
        "recovery_months" => result.recovery_months,
        "total_bailout_cost" => result.total_bailout_cost,
        "bank_bailout_cost" => result.bank_bailout_cost,
        "homeowner_bailout_cost" => result.homeowner_bailout_cost,
        "qe_total" => result.qe_total,
        "stimulus_total" => result.stimulus_total,
        "total_foreclosures" => result.total_foreclosures,
        "total_insolvencies" => result.total_insolvencies,
        "banks_failed" => result.banks_failed,
        "final_unemployment" => result.final_unemployment,
        "final_gdp" => result.final_gdp,
        "final_debt_to_gdp" => result.final_debt_to_gdp,
        "final_gini" => result.final_gini
    )
    
    open(filepath, "w") do io
        JSON.print(io, data, 2)
    end
    
    println("Saved results to $filepath")
end

"""
Print formatted comparison table.
"""
function print_comparison_table(results::Vector{ScenarioResult})
    println("\n" * "="^90)
    println("SCENARIO COMPARISON TABLE")
    println("="^90)
    
    # Header
    @printf("%-25s %12s %12s %12s %12s %12s\n", 
            "Scenario", "Peak Unemp", "GDP Decline", "Stock Dec", "Housing Dec", "Recovery")
    println("-"^90)
    
    for r in results
        @printf("%-25s %11.1f%% %11.1f%% %11.1f%% %11.1f%% %10d mo\n",
                r.name[1:min(25, length(r.name))],
                r.peak_unemployment * 100,
                r.gdp_decline * 100,
                r.stock_decline * 100,
                r.housing_decline * 100,
                r.recovery_months)
    end
    
    println("-"^90)
    @printf("%-25s %12s %12s %12s %12s %12s\n",
            "", "Bank Bail", "Homeowner", "QE Total", "Foreclosure", "Insolvenc")
    println("-"^90)
    
    for r in results
        @printf("%-25s %12.0f %12.0f %12.0f %12d %12d\n",
                r.name[1:min(25, length(r.name))],
                r.bank_bailout_cost,
                r.homeowner_bailout_cost,
                r.qe_total,
                r.total_foreclosures,
                r.total_insolvencies)
    end
    
    println("="^90)
end

#==============================================================================#
# Bubble Trigger Functions
#==============================================================================#

"""
Configure housing market for bubble formation.
Sets high appreciation and low crash probability initially.
"""
function configure_housing_bubble(; 
    appreciation_rate::Float64 = 0.15,  # 15% annual
    bubble_trigger_years::Int = 2       # Shorter trigger
)
    HousingMarketParams(
        base_appreciation = appreciation_rate,  # Already annual rate
        bubble_growth_threshold = 0.12,
        bubble_years_trigger = bubble_trigger_years,
        crash_prob_base = 0.005,         # Higher crash prob once in bubble
        crash_magnitude_mean = -0.25,    # -25% mean crash
        crash_magnitude_std = 0.10,
        wealth_effect_mpc = 0.07
    )
end

"""
Configure stock market for bubble formation.
Uses actual StockMarketParams field names.
"""
function configure_stock_bubble(;
    pe_bubble_threshold::Float64 = 22.0,  # Lower threshold
    crash_prob::Float64 = 0.08            # Higher crash probability in severe bubble
)
    StockMarketParams(
        base_pe = 17.0,
        pe_bubble_threshold = pe_bubble_threshold,
        pe_severe_bubble = 30.0,
        crash_prob_base = 0.03,           # 3% monthly when in bubble
        crash_prob_severe = crash_prob,   # Higher when severe
        crash_mean = -0.40,
        crash_std = 0.15,
        wealth_effect_mpc = 0.03
    )
end

"""
Inject a housing bubble into the economy by directly manipulating state.
This is useful for testing crisis dynamics without waiting for organic bubble formation.
"""
function inject_housing_bubble!(economy::Economy; 
    price_multiplier::Float64 = 1.5,     # Inflate prices 50%
    bubble_months::Int = 36              # 3 years of bubble state
)
    hm = economy.housing_market
    
    # Inflate price index
    original_price = hm.price_index
    hm.price_index *= price_multiplier
    hm.last_index = hm.price_index  # Prevent immediate crash from monthly return calculation
    
    # Set bubble state
    hm.is_in_bubble = true
    hm.bubble_months = bubble_months
    
    # Set high appreciation history
    hm.annual_return = 0.15  # 15% annual
    hm.months_since_crash = 120  # No recent crash
    
    # Update history buffer
    for i in 1:length(hm.index_history)
        # Create ascending history to maintain bubble state
        hm.index_history[i] = original_price * (1 + 0.01 * (i - 1))
    end
    
    # Inflate household home values correspondingly
    for h in economy.households
        if h.home_value > 0
            h.home_value *= price_multiplier
            h.home_equity = h.home_value - h.mortgage_balance
            h.ltv = h.mortgage_balance / max(h.home_value, 1.0)
        end
    end
    
    println("  Injected housing bubble: price index $(round(original_price, digits=1)) → $(round(hm.price_index, digits=1))")
    
    return nothing
end

"""
Inject a stock market bubble.
"""
function inject_stock_bubble!(economy::Economy;
    price_multiplier::Float64 = 1.8,      # Inflate 80%
    pe_ratio::Float64 = 32.0              # High P/E
)
    sm = economy.stock_market
    
    original_index = sm.price_index
    sm.price_index *= price_multiplier
    sm.last_index = sm.price_index  # Prevent immediate crash
    sm.pe_ratio = pe_ratio
    sm.is_in_bubble = true
    sm.bubble_months = 24  # 2 years in bubble
    sm.annual_return = 0.25  # 25% annual
    sm.months_since_crash = 120  # No recent crash
    
    # Update market cap to match
    sm.total_market_cap = sm.price_index / 100.0 * sm.initial_market_cap
    
    # Update history buffer
    for i in 1:length(sm.index_history)
        sm.index_history[i] = original_index * (1 + 0.015 * (i - 1))
    end
    
    # Update household investment wealth
    scale_factor = sm.price_index / original_index
    for h in economy.households
        if h.investment_wealth > 0
            h.investment_wealth *= scale_factor
        end
        if h.shares_held > 0
            # Don't change shares_held, just update unrealized gain
            h.unrealized_gain = h.shares_held * sm.price_index - h.cost_basis
        end
    end
    
    println("  Injected stock bubble: index $(round(original_index, digits=1)) → $(round(sm.price_index, digits=1)), P/E = $(round(pe_ratio, digits=1))")
    
    return nothing
end

"""
Trigger a housing crash manually.
"""
function trigger_housing_crash!(economy::Economy; magnitude::Float64 = -0.27)
    hm = economy.housing_market
    
    hm.is_crashing = true
    hm.crash_remaining = magnitude
    hm.crash_duration_months = 48  # 4 years (Case-Shiller style)
    hm.crash_months_elapsed = 0
    hm.months_since_crash = 0
    
    println("  Triggered housing crash: $(round(magnitude * 100, digits=1))% over $(hm.crash_duration_months) months")
    
    return nothing
end

"""
Trigger a stock market crash manually.
"""
function trigger_stock_crash!(economy::Economy; magnitude::Float64 = -0.50)
    sm = economy.stock_market
    
    sm.is_crashing = true
    sm.crash_remaining = magnitude
    sm.crash_duration_months = 6  # Stocks crash faster than housing
    sm.crash_months_elapsed = 0
    sm.months_since_crash = 0
    
    println("  Triggered stock crash: $(round(magnitude * 100, digits=1))% over $(sm.crash_duration_months) months")
    
    return nothing
end

#==============================================================================#
# Standard Scenario Parameters
#==============================================================================#

"""
Default economy parameters for scenarios.
"""
function default_scenario_params()
    EconomyParams(
        n_households = 1000,
        n_firms = 80
    )
end

"""
GFC-style scenario: Bank bailout only (what actually happened).
"""
function gfc_bank_bailout_params()
    (
        bailout_params = BailoutParams(
            homeowner_bailout_enabled = false,
            tier1_coverage = 1.0,
            tier2_coverage = 0.80
        ),
        stimulus_params = StimulusParams(
            ui_enabled = true,
            enhanced_ui_enabled = false,  # No CARES Act style boost
            stimulus_check_amount = 0.0,  # No stimulus checks
            ppp_enabled = false
        ),
        fed_params = FedParams(),
        qe_params = QEParams()
    )
end

"""
GFC with homeowner bailout (counterfactual).
"""
function gfc_homeowner_bailout_params()
    (
        bailout_params = BailoutParams(
            homeowner_bailout_enabled = true,
            hamp_target_dti = 0.31,
            principal_reduction_ltv = 1.0,
            homeowner_bailout_income_cap = 100000.0,
            tier1_coverage = 1.0,
            tier2_coverage = 0.80
        ),
        stimulus_params = StimulusParams(
            ui_enabled = true,
            enhanced_ui_enabled = false,
            stimulus_check_amount = 0.0,
            ppp_enabled = false
        ),
        fed_params = FedParams(),
        qe_params = QEParams()
    )
end

"""
GFC with no intervention (counterfactual).
"""
function gfc_no_intervention_params()
    (
        bailout_params = BailoutParams(
            homeowner_bailout_enabled = false,
            tier1_coverage = 0.0,   # No bank bailouts
            tier2_coverage = 0.0,
            tier3_coverage = 0.0
        ),
        stimulus_params = StimulusParams(
            ui_enabled = true,      # Keep basic UI
            enhanced_ui_enabled = false,
            stimulus_check_amount = 0.0,
            ppp_enabled = false
        ),
        fed_params = FedParams(),
        qe_params = QEParams(
            trigger_rate = -1.0,    # Never trigger QE
            monthly_purchases = 0.0
        )
    )
end

println("✓ scenario_utils.jl loaded")
