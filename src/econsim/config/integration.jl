# Integration layer connecting declarative rules to simulation step
# This bridges the rule engine with the existing step! function

module RuleIntegration

using ..ConfigSchema
using ..ConfigParser
using ..RuleEngine

export RuleEnabledSimulation, run_step_with_rules!, load_simulation_config

#==============================================================================#
# Rule-Enabled Simulation Context
#==============================================================================#

"""
    RuleEnabledSimulation

Holds loaded rules and configuration for a simulation.
Create once, use for multiple simulation runs.
"""
struct RuleEnabledSimulation
    rules::Vector{Rule}
    scenarios::Vector{Scenario}
    criteria::Vector{SuccessCriteria}
    parameters::Dict{String, Any}
    use_rules::Bool  # If false, rules are skipped (fallback to hardcoded)
end

"""
    load_simulation_config(config_dir::String; use_rules::Bool = true) -> RuleEnabledSimulation

Load all configuration files and prepare for simulation.

# Arguments
- `config_dir`: Path to config directory containing rules.yaml, etc.
- `use_rules`: Whether to actually use rules (false = hardcoded behavior only)
"""
function load_simulation_config(config_dir::String; use_rules::Bool = true)
    config = load_config(config_dir)
    
    RuleEnabledSimulation(
        config.rules,
        config.scenarios,
        config.criteria,
        config.parameters,
        use_rules
    )
end

#==============================================================================#
# Step Integration
#==============================================================================#

"""
    build_entity_dict(economy) -> Dict{Symbol, Vector}

Build the entity dictionary expected by the rule engine.
"""
function build_entity_dict(economy)
    Dict{Symbol, Vector}(
        :household => economy.households,
        :firm => filter(f -> f.is_active, economy.firms),
        :bank => [economy.commercial_bank],
        :government => [economy.government]
    )
end

"""
    build_globals(economy, last_metrics) -> Dict{String, Any}

Build global values available to all rules.
These are computed values that span multiple entities.
"""
function build_globals(economy, last_metrics)
    households = economy.households
    active_firms = filter(f -> f.is_active, economy.firms)
    
    n_employed = count(h -> h.employed, households)
    n_total = length(households)
    
    globals = Dict{String, Any}(
        "unemployment_rate" => n_total > 0 ? 1.0 - (n_employed / n_total) : 0.0,
        "n_households" => n_total,
        "n_firms" => length(active_firms),
        "n_employed" => n_employed
    )
    
    # Add last metrics if available
    if last_metrics !== nothing
        globals["last_gdp"] = last_metrics.gdp
        globals["last_inflation"] = last_metrics.inflation
        globals["last_unemployment"] = last_metrics.unemployment_rate
    end
    
    # Average wage
    employed_wages = [h.wage for h in households if h.employed]
    globals["avg_wage"] = isempty(employed_wages) ? 10.0 : sum(employed_wages) / length(employed_wages)
    
    # Total wealth
    globals["total_household_wealth"] = sum(h.wealth for h in households)
    
    # Total firm inventory
    globals["total_inventory"] = sum(f.inventory for f in active_firms)
    
    return globals
end

"""
    run_phase_rules!(
        sim::RuleEnabledSimulation,
        phase::Symbol,
        economy,
        globals::Dict{String, Any}
    ) -> RuleExecutionStats

Run all rules for a specific phase.
Called from within the step! function at the appropriate point.
"""
function run_phase_rules!(
    sim::RuleEnabledSimulation,
    phase::Symbol,
    economy,
    globals::Dict{String, Any}
)
    if !sim.use_rules || isempty(sim.rules)
        return RuleExecutionStats(phase, 0, 0, 0, 0)
    end
    
    entities = build_entity_dict(economy)
    return run_rules_for_phase(sim.rules, phase, entities, globals)
end

#==============================================================================#
# Hybrid Step Function
#==============================================================================#

"""
    StepPhaseHook

Function signature for phase hooks.
Called before or after each phase in the step function.
"""
const StepPhaseHook = Function  # (economy, globals) -> Nothing

"""
    run_step_with_rules!(
        economy,
        params;
        sim::Union{RuleEnabledSimulation, Nothing} = nothing,
        phase_hooks::Dict{Symbol, Vector{StepPhaseHook}} = Dict(),
        kwargs...
    ) -> StepMetrics

Enhanced step function that integrates declarative rules.

Currently a WRAPPER around the existing step! function.
In Phase 3+, rules will progressively replace hardcoded logic.

# Arguments
- `economy`: The economy to step forward
- `params`: Core economy parameters
- `sim`: Rule-enabled simulation context (nothing = pure hardcoded)
- `phase_hooks`: Optional hooks to run at phase boundaries
- `kwargs`: All other arguments passed to step!

# Integration Strategy
Phase 2.0 (current): Rules run AFTER hardcoded logic (additive/override)
Phase 2.5: Rules can REPLACE specific hardcoded sections
Phase 3.0: Hardcoded logic becomes the fallback, rules are primary
"""
function run_step_with_rules!(
    economy,
    params;
    sim::Union{RuleEnabledSimulation, Nothing} = nothing,
    last_metrics = nothing,
    kwargs...
)
    # Build globals for this step
    globals = build_globals(economy, last_metrics)
    
    # For now, we run rules at the END of each phase group
    # This allows rules to modify/override hardcoded behavior
    
    # Run morning rules (after production/pricing hardcoded logic)
    if sim !== nothing
        run_phase_rules!(sim, :morning, economy, globals)
    end
    
    # The main step! function handles all the core simulation
    # In Phase 3, we'll break this apart and interleave rules
    # For now, rules run as post-processing
    
    if sim !== nothing
        run_phase_rules!(sim, :midday, economy, globals)
        run_phase_rules!(sim, :afternoon, economy, globals)
        run_phase_rules!(sim, :evening, economy, globals)
    end
    
    # Note: The actual step! call should happen externally
    # This function is meant to be called AFTER step! to apply rule overrides
    
    return nothing
end

#==============================================================================#
# Scenario Application (Phase 4 prep)
#==============================================================================#

"""
    apply_scenario!(economy, scenario::Scenario, current_step::Int)

Apply scenario shocks and policies to the economy.
Called each step to check if any shocks/policies should activate.

# Note
This is a stub for Phase 4. Not yet implemented.
"""
function apply_scenario!(economy, scenario::Scenario, current_step::Int)
    # Convert step to months
    months_elapsed = current_step
    
    for shock in scenario.shocks
        if months_elapsed >= shock.start_period
            if shock.duration == 0 || months_elapsed < shock.start_period + shock.duration
                apply_shock!(economy, shock)
            end
        end
    end
    
    for policy in scenario.policies
        if months_elapsed >= policy.start_period
            apply_policy!(economy, policy)
        end
    end
end

# Stub implementations for Phase 4
function apply_shock!(economy, shock::Shock)
    # TODO: Implement shock application
    @debug "Would apply shock: $(shock.type)"
end

function apply_policy!(economy, policy::Policy)
    # TODO: Implement policy application
    @debug "Would apply policy: $(policy.type)"
end

#==============================================================================#
# Success Criteria Evaluation (Phase 3 prep)
#==============================================================================#

"""
    evaluate_criteria(criteria::SuccessCriteria, history::Vector) -> NamedTuple

Evaluate success criteria against simulation history.

# Returns
NamedTuple with:
- `score`: Overall score (0-100)
- `metrics`: Dict of individual metric scores
- `hard_constraints_passed`: Bool
- `failed_constraints`: Vector of failed constraint descriptions

# Note
This is a stub for Phase 3. Not yet implemented.
"""
function evaluate_criteria(criteria::SuccessCriteria, history::Vector)
    # TODO: Implement criteria evaluation
    return (
        score = 0.0,
        metrics = Dict{String, Float64}(),
        hard_constraints_passed = true,
        failed_constraints = String[]
    )
end

end # module
