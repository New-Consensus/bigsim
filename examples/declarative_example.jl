# Example: Using the Declarative Model System
# This shows how to load configs, run parameter sweeps, and analyze results

# Add project to path
push!(LOAD_PATH, joinpath(@__DIR__, "..", "src"))

using EconSim
using EconSim.ConfigSchema
using EconSim.ConfigParser
using EconSim.RuleExecutor
using EconSim.ExperimentRunner

#==============================================================================#
# Example 1: Load and inspect configuration
#==============================================================================#

println("=" ^ 60)
println("Example 1: Loading Configuration")
println("=" ^ 60)

config_dir = joinpath(@__DIR__, "..", "config")

# Load all configs
rules = load_rules(joinpath(config_dir, "rules.yaml"))
criteria = load_criteria(joinpath(config_dir, "success.yaml"))
scenarios = load_scenarios(joinpath(config_dir, "scenarios.yaml"))

println("\nLoaded $(length(rules)) rules:")
for rule in rules
    println("  - $(rule.name) [$(rule.phase)] -> $(rule.applies_to)")
end

println("\nLoaded $(length(criteria)) success criteria:")
for c in criteria
    println("  - $(c.name): $(length(c.metrics)) metrics, $(length(c.hard_constraints)) constraints")
end

println("\nLoaded $(length(scenarios)) scenarios:")
for s in scenarios
    println("  - $(s.name): $(length(s.shocks)) shocks, $(length(s.policies)) policies")
end

#==============================================================================#
# Example 2: Simple rule evaluation
#==============================================================================#

println("\n" * "=" ^ 60)
println("Example 2: Rule Evaluation")
println("=" ^ 60)

# Create a mock agent for testing
mutable struct MockHousehold
    id::Int
    wealth::Float64
    income::Float64
    mpc::Float64
    consumption::Float64
    employed::Bool
    months_unemployed::Int
end

# Test household
household = MockHousehold(1, 1000.0, 100.0, 0.8, 0.0, true, 0)

# Create context
params = Dict{String, Any}("ui_replacement_rate" => 0.5)
ctx = ExpressionContext(household, nothing, params, Dict{String, Any}())

# Find consumption rule
consumption_rule = filter(r -> r.name == "household_consumption", rules)
if !isempty(consumption_rule)
    rule = consumption_rule[1]
    println("\nTesting rule: $(rule.name)")
    println("  Conditions: $(length(rule.conditions))")
    println("  Actions: $(length(rule.actions))")
    
    # Evaluate conditions
    conditions_met = evaluate_conditions(rule.conditions, ctx)
    println("  Conditions met: $conditions_met")
    
    if conditions_met
        # Before
        println("  Before: consumption = $(household.consumption)")
        
        # Execute actions
        execute_actions!(rule.actions, ctx)
        
        # After
        println("  After: consumption = $(household.consumption)")
        println("  Expected: mpc * income + 0.02 * wealth = 0.8 * 100 + 0.02 * 1000 = 100")
    end
end

#==============================================================================#
# Example 3: Parameter sweep definition
#==============================================================================#

println("\n" * "=" ^ 60)
println("Example 3: Parameter Sweep Definition")
println("=" ^ 60)

# Define parameter sweeps to understand model sensitivity
sweeps = [
    range_sweep("mpc", 0.5, 0.95, 10; runs=5),
    range_sweep("ui_replacement_rate", 0.3, 0.7, 5; runs=5),
    range_sweep("wage_adjustment_speed", 0.01, 0.10, 10; runs=5),
    quick_sweep("n_firms", [50, 100, 200, 500]; runs=3),
]

println("\nDefined $(length(sweeps)) parameter sweeps:")
for sweep in sweeps
    println("  - $(sweep.parameter): $(length(sweep.values)) values × $(sweep.runs_per_value) runs")
end

#==============================================================================#
# Example 4: Experiment configuration
#==============================================================================#

println("\n" * "=" ^ 60)
println("Example 4: Experiment Configuration")
println("=" ^ 60)

experiment = ExperimentConfig(
    "AI Transition Sensitivity Analysis",
    ["baseline", "ai_displacement", "ai_with_ubi", "ai_with_public_ownership"],
    sweeps,
    10,  # runs per config
    "results/sensitivity_study",
    42,  # seed for reproducibility
    true  # collect traces
)

println("\nExperiment: $(experiment.name)")
println("  Scenarios: $(length(experiment.scenarios))")
println("  Sweeps: $(length(experiment.parameter_sweeps))")
println("  Runs per config: $(experiment.runs_per_config)")
println("  Output: $(experiment.output_dir)")

#==============================================================================#
# Example 5: What a full run would look like (pseudocode)
#==============================================================================#

println("\n" * "=" ^ 60)
println("Example 5: Full Experiment Run (Pseudocode)")
println("=" ^ 60)

println("""
# To run a full experiment:

# 1. Load configuration
config = load_config("config/")

# 2. For each scenario
for scenario in config.scenarios
    # 3. Apply shocks and policies
    model = initialize_economy(params)
    apply_shocks!(model, scenario.shocks)
    apply_policies!(model, scenario.policies)
    
    # 4. Run simulation with rule-based step
    for month in 1:(scenario.duration_years * 12)
        for phase in [:morning, :midday, :afternoon, :evening]
            execute_rules_for_phase!(config.rules, phase, model.agents, model, params)
        end
        step!(model, params)  # Core simulation step
    end
    
    # 5. Evaluate success criteria
    scores = evaluate_criteria(model, config.criteria)
    
    # 6. Record results
    save_results(scenario.name, model, scores)
end

# 7. Analyze and report
report = generate_experiment_report(results)
sensitivity = analyze_sensitivity(results, "unemployment")
interactions = analyze_interactions(results, ["mpc", "ui_rate"], "gdp_growth")
""")

#==============================================================================#
# Summary
#==============================================================================#

println("\n" * "=" ^ 60)
println("Summary: Declarative Model System")
println("=" ^ 60)

println("""
The declarative model system enables:

1. **Readable Rules** - Business logic in YAML, not buried in code
   - Conditions: simple comparisons (turnover_rate > 0.10)
   - Actions: set, multiply, add operations
   - Phases: morning, midday, afternoon, evening

2. **Success Criteria** - Explicit definition of "good" outcomes
   - Metrics with targets and acceptable ranges
   - Hard constraints that must pass
   - Weighted scoring

3. **Scenarios** - Structured experiment definitions
   - Shocks (productivity, demand, etc.)
   - Policies (UBI, job guarantee, public ownership)
   - Easy to compare alternatives

4. **Parameter Sweeps** - Systematic exploration
   - Test ranges of values
   - Multiple runs for variance
   - Sensitivity analysis

5. **Interaction Analysis** - Find multivariate dependencies
   - Which parameters interact?
   - Where are the tipping points?

Next steps:
- Integrate with main EconSim simulation loop
- Build CLI runner: julia run_experiment.jl config/
- Add visualization of sweep results
""")
