# Scenario Runner for CrashLab
# Part of Phase 4: Applies shocks and policy interventions during simulation

module ScenarioRunner

using ..ConfigSchema
using Random

export create_runner, apply_scenario_step!, reset_runner!
export apply_shock!, apply_policy!, calculate_intensity
export ScenarioState, ShockState, PolicyState

#==============================================================================#
# State Tracking
#==============================================================================#

"""
    ShockState

Tracks the state of an active shock.
"""
mutable struct ShockState
    shock::Shock
    started::Bool
    ended::Bool
    current_intensity::Float64  # 0.0 to 1.0 (for ramp-up/down)
    affected_ids::Vector{Int}   # IDs of affected entities (firms, households)
end

ShockState(shock::Shock) = ShockState(shock, false, false, 0.0, Int[])

"""
    PolicyState

Tracks the state of an active policy.
"""
mutable struct PolicyState
    policy::Policy
    started::Bool
    cumulative_cost::Float64
end

PolicyState(policy::Policy) = PolicyState(policy, false, 0.0)

"""
    ScenarioState

Complete state for a running scenario.
"""
mutable struct ScenarioState
    scenario::Scenario
    shock_states::Vector{ShockState}
    policy_states::Vector{PolicyState}
    current_step::Int
    rng::AbstractRNG
end

"""
    create_runner(scenario::Scenario; seed=nothing) -> ScenarioState

Create a scenario runner for the given scenario.
"""
function create_runner(scenario::Scenario; seed::Union{Int, Nothing}=nothing)
    rng = isnothing(seed) ? Random.default_rng() : Random.MersenneTwister(seed)
    
    shock_states = [ShockState(s) for s in scenario.shocks]
    policy_states = [PolicyState(p) for p in scenario.policies]
    
    ScenarioState(scenario, shock_states, policy_states, 0, rng)
end

"""
    reset_runner!(state::ScenarioState)

Reset the scenario runner for a new simulation.
"""
function reset_runner!(state::ScenarioState)
    state.current_step = 0
    
    for ss in state.shock_states
        ss.started = false
        ss.ended = false
        ss.current_intensity = 0.0
        empty!(ss.affected_ids)
    end
    
    for ps in state.policy_states
        ps.started = false
        ps.cumulative_cost = 0.0
    end
end

#==============================================================================#
# Main Application Function
#==============================================================================#

"""
    apply_scenario_step!(state::ScenarioState, economy, step::Int)

Apply all applicable shocks and policies for the current step.
Call this at the START of each simulation step.
"""
function apply_scenario_step!(state::ScenarioState, economy, step::Int)
    state.current_step = step
    
    # Apply shocks
    for ss in state.shock_states
        apply_shock!(ss, economy, step, state.rng)
    end
    
    # Apply policies
    for ps in state.policy_states
        apply_policy!(ps, economy, step)
    end
end

#==============================================================================#
# Shock Application
#==============================================================================#

"""
    apply_shock!(ss::ShockState, economy, step::Int, rng::AbstractRNG)

Apply a shock to the economy if it's active at this step.
"""
function apply_shock!(ss::ShockState, economy, step::Int, rng::AbstractRNG)
    shock = ss.shock
    
    # Check if shock is active
    if step < shock.start_period
        return  # Not started yet
    end
    
    if shock.duration > 0 && step >= shock.start_period + shock.duration
        ss.ended = true
        return  # Ended
    end
    
    # Initialize on first step
    if !ss.started
        initialize_shock!(ss, economy, rng)
        ss.started = true
    end
    
    # Calculate intensity (for ramping)
    ss.current_intensity = calculate_intensity(shock, step)
    
    # Apply based on shock type
    if shock.type == :productivity
        apply_productivity_shock!(ss, economy)
    elseif shock.type == :demand
        apply_demand_shock!(ss, economy)
    elseif shock.type == :labor_supply
        apply_labor_supply_shock!(ss, economy, rng)
    elseif shock.type == :credit
        apply_credit_shock!(ss, economy)
    else
        @warn "Unknown shock type: $(shock.type)"
    end
end

"""
    calculate_intensity(shock::Shock, step::Int) -> Float64

Calculate shock intensity (0-1) based on timing and ramp parameters.
"""
function calculate_intensity(shock::Shock, step::Int)::Float64
    elapsed = step - shock.start_period
    
    # Get ramp parameters from shock.params
    ramp_up = get(shock.params, "ramp_up", 0)
    ramp_down = get(shock.params, "ramp_down", 0)
    
    # Ramp up phase
    if ramp_up > 0 && elapsed < ramp_up
        return elapsed / ramp_up
    end
    
    # Full intensity phase
    if shock.duration == 0
        return 1.0  # Permanent shock
    end
    
    # Ramp down phase
    remaining = shock.duration - elapsed
    if ramp_down > 0 && remaining < ramp_down
        return remaining / ramp_down
    end
    
    return 1.0
end

"""
    initialize_shock!(ss::ShockState, economy, rng::AbstractRNG)

Initialize a shock - select which entities are affected.
"""
function initialize_shock!(ss::ShockState, economy, rng::AbstractRNG)
    shock = ss.shock
    
    # Select affected entities based on affected_fraction
    if shock.type == :productivity || shock.type == :credit
        # Affects firms
        firms = filter(f -> f.is_active, economy.firms)
        n_affected = round(Int, length(firms) * shock.affected_fraction)
        
        # Randomly select affected firms
        affected_indices = randperm(rng, length(firms))[1:n_affected]
        ss.affected_ids = [firms[i].id for i in affected_indices]
        
    elseif shock.type == :demand || shock.type == :labor_supply
        # Affects all households (no selection needed)
        ss.affected_ids = [h.id for h in economy.households]
    end
end

#==============================================================================#
# Specific Shock Implementations
#==============================================================================#

"""
    apply_productivity_shock!(ss::ShockState, economy)

AI/automation shock - increases productivity, reduces labor needs.
"""
function apply_productivity_shock!(ss::ShockState, economy)
    shock = ss.shock
    intensity = ss.current_intensity
    
    # Get multipliers from params
    prod_mult = get(shock.params, "productivity_multiplier", shock.magnitude)
    labor_mult = get(shock.params, "labor_requirement_multiplier", 1.0 / prod_mult)
    
    # Apply to affected firms
    for firm in economy.firms
        if firm.id in ss.affected_ids && firm.is_active
            # Productivity boost (ramped)
            boost = 1.0 + (prod_mult - 1.0) * intensity
            
            # Only apply incremental change each step (not cumulative)
            # This is done by tracking "base" productivity vs "shocked" productivity
            # For simplicity, we apply a small incremental boost
            monthly_boost = boost^(1/12) - 1  # Convert annual to monthly
            firm.productivity *= (1 + monthly_boost * 0.1)  # Slow application
            
            # Reduce labor target
            # This is handled by expected_demand / productivity in the step function
            # Higher productivity means fewer workers needed automatically
        end
    end
end

"""
    apply_demand_shock!(ss::ShockState, economy)

Aggregate demand shock - changes consumption propensity.
"""
function apply_demand_shock!(ss::ShockState, economy)
    shock = ss.shock
    intensity = ss.current_intensity
    
    demand_mult = shock.magnitude
    
    # Interpolate between 1.0 and target multiplier
    current_mult = 1.0 + (demand_mult - 1.0) * intensity
    
    # Apply to MPC temporarily
    # Note: This modifies households, so next step's consumption changes
    for h in economy.households
        if hasproperty(h, :mpc)
            # Adjust MPC toward target
            base_mpc = get(shock.params, "base_mpc", 0.75)
            target_mpc = clamp(base_mpc * current_mult, 0.3, 0.99)
            h.mpc = h.mpc * 0.9 + target_mpc * 0.1  # Gradual adjustment
        end
    end
end

"""
    apply_labor_supply_shock!(ss::ShockState, economy, rng::AbstractRNG)

Labor supply shock - changes available workforce.
"""
function apply_labor_supply_shock!(ss::ShockState, economy, rng::AbstractRNG)
    shock = ss.shock
    intensity = ss.current_intensity
    
    # Get direction from magnitude (>1 = increase, <1 = decrease)
    supply_change = (shock.magnitude - 1.0) * intensity
    
    if supply_change > 0
        # Increase labor supply - unemployed people enter market
        # (In full implementation, would add new households)
        @debug "Labor supply increase: $(supply_change * 100)%"
    else
        # Decrease labor supply - people leave market
        # (In full implementation, would remove households)
        @debug "Labor supply decrease: $(abs(supply_change) * 100)%"
    end
    
    # For now, this is a stub - full implementation would modify household count
end

"""
    apply_credit_shock!(ss::ShockState, economy)

Credit shock - affects bank lending capacity.
"""
function apply_credit_shock!(ss::ShockState, economy)
    shock = ss.shock
    intensity = ss.current_intensity
    
    credit_mult = shock.magnitude
    current_mult = 1.0 + (credit_mult - 1.0) * intensity
    
    # Apply to commercial bank
    if hasproperty(economy, :commercial_bank)
        bank = economy.commercial_bank
        
        # Modify lending capacity
        if hasproperty(bank, :capital)
            # Credit crunch: reduce effective capital
            # This limits how much the bank can lend
            @debug "Credit shock: lending capacity at $(current_mult * 100)%"
        end
    end
end

#==============================================================================#
# Policy Application
#==============================================================================#

"""
    apply_policy!(ps::PolicyState, economy, step::Int)

Apply a policy intervention to the economy.
"""
function apply_policy!(ps::PolicyState, economy, step::Int)
    policy = ps.policy
    
    # Check if policy has started
    if step < policy.start_period
        return
    end
    
    if !ps.started
        ps.started = true
        @info "Policy activated: $(policy.type) at step $step"
    end
    
    # Apply based on policy type
    if policy.type == :ubi
        apply_ubi!(ps, economy)
    elseif policy.type == :job_guarantee
        apply_job_guarantee!(ps, economy)
    elseif policy.type == :tax_change
        apply_tax_change!(ps, economy)
    elseif policy.type == :public_ownership
        apply_public_ownership!(ps, economy)
    else
        @warn "Unknown policy type: $(policy.type)"
    end
end

"""
    apply_ubi!(ps::PolicyState, economy)

Universal Basic Income - pay every household a fixed amount.
"""
function apply_ubi!(ps::PolicyState, economy)
    policy = ps.policy
    
    amount = get(policy.params, "amount_per_household", 1000.0)
    funding = get(policy.params, "funding", "deficit")
    
    total_payment = 0.0
    
    for h in economy.households
        h.wealth += amount
        h.income += amount
        total_payment += amount
    end
    
    ps.cumulative_cost += total_payment
    
    # Handle funding
    if funding == "corporate_tax" && hasproperty(economy, :government)
        increase = get(policy.params, "tax_rate_increase", 0.0)
        economy.government.corporate_tax_rate += increase * 0.01  # Apply gradually
    elseif funding == "deficit" && hasproperty(economy, :government)
        economy.government.debt += total_payment
    end
end

"""
    apply_job_guarantee!(ps::PolicyState, economy)

Job guarantee - government hires unemployed at a base wage.
"""
function apply_job_guarantee!(ps::PolicyState, economy)
    policy = ps.policy
    
    wage = get(policy.params, "wage", 12.0)
    max_enrollment = get(policy.params, "max_enrollment", 0.10)
    
    n_total = length(economy.households)
    max_jobs = round(Int, n_total * max_enrollment)
    
    # Count current government employees (sector-based check)
    current_govt = sum(length(f.employees) for f in filter(f -> f.sector == :government, economy.firms); init=0)
    
    # Find unemployed
    unemployed = filter(h -> !h.employed, economy.households)
    
    # Hire up to limit
    n_to_hire = min(length(unemployed), max_jobs - current_govt)
    n_to_hire = max(0, n_to_hire)
    
    # Find government firms to assign new hires to
    govt_firms_scenario = filter(f -> f.sector == :government && f.is_active, economy.firms)
    
    cost = 0.0
    for i in 1:n_to_hire
        h = unemployed[i]
        h.employed = true
        # Assign to government firm with fewest employees (load balance)
        if !isempty(govt_firms_scenario)
            target_firm = govt_firms_scenario[argmin([length(f.employees) for f in govt_firms_scenario])]
            h.employer_id = target_firm.id
            h.wage = target_firm.wage_offer
            push!(target_firm.employees, h.id)
        else
            h.employer_id = nothing  # Fallback if no govt firms
            h.wage = wage
        end
        h.income += h.wage
        h.wealth += h.wage
        h.months_unemployed = 0
        cost += h.wage
    end
    
    ps.cumulative_cost += cost
    
    # Add to government spending
    if hasproperty(economy, :government)
        economy.government.spending += cost
    end
end

"""
    apply_tax_change!(ps::PolicyState, economy)

Tax policy changes.
"""
function apply_tax_change!(ps::PolicyState, economy)
    policy = ps.policy
    
    if !hasproperty(economy, :government)
        return
    end
    
    govt = economy.government
    
    # Apply tax rate changes gradually
    income_delta = get(policy.params, "income_tax_delta", 0.0)
    corp_delta = get(policy.params, "corporate_tax_delta", 0.0)
    
    # Gradual adjustment (1% of delta per step)
    if income_delta != 0 && hasproperty(govt, :income_tax_rate)
        target = govt.income_tax_rate + income_delta
        govt.income_tax_rate += (target - govt.income_tax_rate) * 0.01
    end
    
    if corp_delta != 0 && hasproperty(govt, :corporate_tax_rate)
        target = govt.corporate_tax_rate + corp_delta
        govt.corporate_tax_rate += (target - govt.corporate_tax_rate) * 0.01
    end
end

"""
    apply_public_ownership!(ps::PolicyState, economy)

Nationalize highly profitable firms and distribute dividends.
"""
function apply_public_ownership!(ps::PolicyState, economy)
    policy = ps.policy
    
    profit_threshold = get(policy.params, "profit_margin_threshold", 0.40)
    market_share_threshold = get(policy.params, "market_share_threshold", 0.20)
    
    # Find firms exceeding thresholds
    total_revenue = sum(f.revenue for f in economy.firms if f.is_active; init=1.0)
    
    nationalized_profits = 0.0
    
    for f in economy.firms
        if !f.is_active
            continue
        end
        
        profit_margin = f.profit / max(f.revenue, 1.0)
        market_share = f.revenue / total_revenue
        
        if profit_margin > profit_threshold || market_share > market_share_threshold
            # "Nationalize" by redistributing profits
            if f.profit > 0
                nationalized_profits += f.profit * 0.5  # Take 50% of profits
            end
        end
    end
    
    # Distribute as citizen dividend
    if nationalized_profits > 0 && !isempty(economy.households)
        dividend_per_person = nationalized_profits / length(economy.households)
        for h in economy.households
            h.wealth += dividend_per_person
            h.income += dividend_per_person
        end
    end
    
    ps.cumulative_cost += nationalized_profits  # Track as "cost" (redistribution)
end

#==============================================================================#
# Scenario Comparison Utilities
#==============================================================================#

"""
    run_scenario_comparison(scenarios::Vector{Scenario}, params::EconomyParams, n_runs::Int=5)

Run multiple scenarios and compare outcomes.
Returns a Dict mapping scenario names to their averaged results.
"""
function run_scenario_comparison(
    scenarios::Vector{Scenario}, 
    params,  # EconomyParams
    n_runs::Int = 5;
    verbose::Bool = false
)
    results = Dict{String, Any}()
    
    for scenario in scenarios
        if verbose
            println("Running scenario: $(scenario.name)")
        end
        
        # Would integrate with run_simulation here
        # For now, return placeholder
        results[scenario.name] = (
            scenario = scenario,
            runs = n_runs,
            # history, metrics, etc. would go here
        )
    end
    
    return results
end

end # module
