# Experiment Runner for BigSim
# Part of Phase 5: CLI integration that ties all phases together

module ExperimentRunner

using ..ConfigSchema
using ..ConfigParser
using ..SuccessEvaluation
using ..ScenarioRunner

using Random
using Statistics
using Dates
using Printf

export run_experiment, run_single_scenario
export ExperimentConfig, ExperimentResult, ScenarioResult
export format_results_table, format_results_markdown, save_results_json

#==============================================================================#
# Configuration
#==============================================================================#

"""
    ExperimentConfig

Configuration for running an experiment.
"""
struct ExperimentConfig
    config_dir::String              # Path to config directory
    scenarios::Vector{String}       # Scenario names to run (empty = all)
    criteria::Vector{String}        # Criteria names to use (empty = all)
    n_runs::Int                     # Number of runs per scenario
    n_months::Int                   # Simulation duration in months
    seed::Union{Int, Nothing}       # Base seed (nothing = random)
    verbose::Bool                   # Print progress
    output_dir::Union{String, Nothing}  # Output directory (nothing = no save)
end

function ExperimentConfig(;
    config_dir::String = "config",
    scenarios::Vector{String} = String[],
    criteria::Vector{String} = String[],
    n_runs::Int = 1,
    n_months::Int = 120,
    seed::Union{Int, Nothing} = nothing,
    verbose::Bool = true,
    output_dir::Union{String, Nothing} = nothing
)
    ExperimentConfig(config_dir, scenarios, criteria, n_runs, n_months, seed, verbose, output_dir)
end

#==============================================================================#
# Result Types
#==============================================================================#

"""
    ScenarioResult

Results from running a single scenario (possibly multiple runs).
"""
struct ScenarioResult
    scenario_name::String
    n_runs::Int
    criteria_scores::Dict{String, Vector{Float64}}  # criteria -> scores from each run
    aggregated_metrics::Vector{AggregatedMetrics}   # One per run
    mean_scores::Dict{String, Float64}
    std_scores::Dict{String, Float64}
    overall_score::Float64
    all_passed::Bool
end

"""
    ExperimentResult

Complete results from an experiment.
"""
struct ExperimentResult
    timestamp::DateTime
    config::ExperimentConfig
    scenario_results::Vector{ScenarioResult}
    comparison::Dict{String, Any}
end

#==============================================================================#
# Mock Simulation (for testing without full EconSim)
#==============================================================================#

"""
    MockStepMetrics

Minimal metrics struct for testing the runner without full simulation.
"""
struct MockStepMetrics
    step::Int
    gdp::Float64
    unemployment_rate::Float64
    inflation::Float64
    government_debt::Float64
    active_firm_count::Int
    avg_wage::Float64
    avg_price::Float64
end

"""
    run_mock_simulation(n_months::Int, scenario_state, seed::Int) -> Vector{MockStepMetrics}

Run a mock simulation that responds to scenario shocks.
Used for testing the runner without the full EconSim module.
"""
function run_mock_simulation(n_months::Int, scenario_state, seed::Int)
    rng = Random.MersenneTwister(seed)
    history = MockStepMetrics[]
    
    # Base parameters
    base_gdp = 10000.0
    base_unemployment = 0.05
    base_inflation = 0.002
    
    gdp = base_gdp
    unemployment = base_unemployment
    debt = base_gdp * 0.5
    
    for t in 1:n_months
        # Check for active shocks
        shock_effect = 1.0
        policy_effect = 0.0
        
        if scenario_state !== nothing
            for ss in scenario_state.shock_states
                if ss.started && !ss.ended
                    # Productivity shock increases unemployment in affected scenario
                    if ss.shock.type == :productivity
                        shock_intensity = ss.current_intensity
                        # AI displacement causes unemployment spike
                        unemployment = base_unemployment + 0.15 * shock_intensity * (1 + 0.1 * randn(rng))
                    end
                end
            end
            
            for ps in scenario_state.policy_states
                if ps.started
                    if ps.policy.type == :ubi
                        # UBI reduces unemployment effect
                        unemployment *= 0.7
                        policy_effect += get(ps.policy.params, "amount_per_household", 0) * 1000
                    elseif ps.policy.type == :job_guarantee
                        # Job guarantee caps unemployment
                        unemployment = min(unemployment, 0.10)
                    end
                end
            end
            
            # Update scenario timing (don't pass economy to avoid errors in mock mode)
            scenario_state.current_step = t
            for ss in scenario_state.shock_states
                if t >= ss.shock.start_period && !ss.started
                    ss.started = true
                    ss.current_intensity = calculate_intensity(ss.shock, t)
                elseif ss.started && ss.shock.duration > 0 && t >= ss.shock.start_period + ss.shock.duration
                    ss.ended = true
                elseif ss.started && !ss.ended
                    ss.current_intensity = calculate_intensity(ss.shock, t)
                end
            end
            for ps in scenario_state.policy_states
                if t >= ps.policy.start_period && !ps.started
                    ps.started = true
                end
            end
        end
        
        # Apply noise
        gdp_growth = 0.002 + 0.005 * randn(rng)
        gdp *= (1 + gdp_growth)
        
        # Unemployment affects GDP
        if unemployment > 0.10
            gdp *= (1 - (unemployment - 0.10) * 0.5)
        end
        
        inflation = base_inflation + 0.001 * randn(rng)
        debt *= 1.001
        debt += policy_effect * 0.01  # Policy costs add to debt
        
        push!(history, MockStepMetrics(
            t,
            gdp,
            clamp(unemployment, 0.02, 0.40),
            inflation,
            debt,
            1000 - div(t, 24),  # Slight firm attrition
            10.0 + t * 0.01,
            1.0 + inflation * t
        ))
    end
    
    return history
end

#==============================================================================#
# Main Runner Functions
#==============================================================================#

"""
    run_single_scenario(
        scenario::Scenario,
        criteria_list::Vector{SuccessCriteria},
        n_months::Int,
        seed::Int;
        verbose::Bool = false,
        use_mock::Bool = true
    ) -> Tuple{Vector, EvaluationReport}

Run a single scenario and evaluate against criteria.
"""
function run_single_scenario(
    scenario::Scenario,
    criteria_list::Vector{SuccessCriteria},
    n_months::Int,
    seed::Integer;
    verbose::Bool = false,
    use_mock::Bool = true
)
    if verbose
        println("  Running scenario: $(scenario.name) (seed=$seed)")
    end
    
    # Create scenario runner
    state = create_runner(scenario; seed=seed)
    
    # Run simulation
    if use_mock
        history = run_mock_simulation(n_months, state, seed)
    else
        # TODO: Integrate with actual EconSim.run_simulation
        # For now, always use mock
        history = run_mock_simulation(n_months, state, seed)
    end
    
    # Evaluate criteria
    report = evaluate_all_criteria(history, criteria_list)
    
    if verbose
        println("    Score: $(round(report.overall_score, digits=1))/100")
    end
    
    return history, report
end

"""
    run_experiment(config::ExperimentConfig; use_mock::Bool = true) -> ExperimentResult

Run a complete experiment with multiple scenarios and runs.
"""
function run_experiment(config::ExperimentConfig; use_mock::Bool = true)
    timestamp = now()
    
    if config.verbose
        println("=" ^ 60)
        println("BigSim Experiment")
        println("Started: $timestamp")
        println("=" ^ 60)
    end
    
    # Load configurations
    all_scenarios = load_scenarios(joinpath(config.config_dir, "scenarios.yaml"))
    all_criteria = load_criteria(joinpath(config.config_dir, "scenario_criteria.yaml"))
    
    # Filter scenarios if specified
    scenarios = if isempty(config.scenarios)
        all_scenarios
    else
        filter(s -> s.name in config.scenarios, all_scenarios)
    end
    
    # Filter criteria if specified
    criteria = if isempty(config.criteria)
        all_criteria
    else
        filter(c -> c.name in config.criteria, all_criteria)
    end
    
    if config.verbose
        println("Scenarios: $(join([s.name for s in scenarios], ", "))")
        println("Criteria: $(join([c.name for c in criteria], ", "))")
        println("Runs per scenario: $(config.n_runs)")
        println("Simulation length: $(config.n_months) months")
        println("-" ^ 60)
    end
    
    # Run each scenario
    scenario_results = ScenarioResult[]
    
    for scenario in scenarios
        if config.verbose
            println("\nScenario: $(scenario.name)")
        end
        
        criteria_scores = Dict{String, Vector{Float64}}()
        aggregated_list = AggregatedMetrics[]
        
        for crit in criteria
            criteria_scores[crit.name] = Float64[]
        end
        
        for run in 1:config.n_runs
            # Compute seed for this run
            run_seed = if config.seed !== nothing
                Int(mod(config.seed + hash(scenario.name) + run, 2^31))
            else
                rand(1:1000000)
            end
            
            history, report = run_single_scenario(
                scenario, criteria, config.n_months, run_seed;
                verbose = config.verbose && config.n_runs <= 5,
                use_mock = use_mock
            )
            
            push!(aggregated_list, report.aggregated)
            
            for result in report.criteria_results
                push!(criteria_scores[result.name], result.score)
            end
        end
        
        # Compute statistics
        mean_scores = Dict{String, Float64}()
        std_scores = Dict{String, Float64}()
        
        for (name, scores) in criteria_scores
            mean_scores[name] = mean(scores)
            std_scores[name] = config.n_runs > 1 ? std(scores) : 0.0
        end
        
        overall = mean(values(mean_scores))
        all_passed = all(s -> s >= 50, values(mean_scores))  # Pass threshold
        
        push!(scenario_results, ScenarioResult(
            scenario.name,
            config.n_runs,
            criteria_scores,
            aggregated_list,
            mean_scores,
            std_scores,
            overall,
            all_passed
        ))
        
        if config.verbose
            println("  Mean score: $(round(overall, digits=1))/100")
        end
    end
    
    # Build comparison
    comparison = build_comparison(scenario_results)
    
    result = ExperimentResult(timestamp, config, scenario_results, comparison)
    
    # Save if output dir specified
    if config.output_dir !== nothing
        save_results(result, config.output_dir)
    end
    
    if config.verbose
        println("\n" * "=" ^ 60)
        println("Results Summary")
        println("=" ^ 60)
        println(format_results_table(result))
    end
    
    return result
end

#==============================================================================#
# Comparison & Analysis
#==============================================================================#

"""
    build_comparison(results::Vector{ScenarioResult}) -> Dict{String, Any}

Build comparison statistics across scenarios.
"""
function build_comparison(results::Vector{ScenarioResult})
    comparison = Dict{String, Any}()
    
    # Find best scenario per criteria
    criteria_names = collect(keys(results[1].mean_scores))
    
    for crit_name in criteria_names
        scores = [(r.scenario_name, r.mean_scores[crit_name]) for r in results]
        sort!(scores, by=x -> x[2], rev=true)
        comparison["best_$(crit_name)"] = scores[1][1]
        comparison["ranking_$(crit_name)"] = [s[1] for s in scores]
    end
    
    # Overall ranking
    overall_scores = [(r.scenario_name, r.overall_score) for r in results]
    sort!(overall_scores, by=x -> x[2], rev=true)
    comparison["overall_ranking"] = [s[1] for s in overall_scores]
    comparison["best_overall"] = overall_scores[1][1]
    
    return comparison
end

#==============================================================================#
# Output Formatting
#==============================================================================#

"""
    format_results_table(result::ExperimentResult) -> String

Format results as an ASCII table.
"""
function format_results_table(result::ExperimentResult)::String
    if isempty(result.scenario_results)
        return "No results"
    end
    
    # Get criteria names
    criteria_names = collect(keys(result.scenario_results[1].mean_scores))
    sort!(criteria_names)
    
    # Build header
    col_width = 12
    scenario_width = maximum(length(r.scenario_name) for r in result.scenario_results)
    scenario_width = max(scenario_width, 8)
    
    lines = String[]
    
    # Header
    header = @sprintf("%-*s", scenario_width, "Scenario")
    for crit in criteria_names
        short_name = length(crit) > col_width - 1 ? crit[1:col_width-1] : crit
        header *= @sprintf(" │ %*s", col_width - 1, short_name)
    end
    header *= @sprintf(" │ %*s", col_width - 1, "Overall")
    
    # Separator
    sep = "─" ^ scenario_width
    for _ in 1:length(criteria_names) + 1
        sep *= "─┼─" * "─" ^ (col_width - 1)
    end
    
    push!(lines, sep)
    push!(lines, header)
    push!(lines, sep)
    
    # Data rows
    for r in result.scenario_results
        row = @sprintf("%-*s", scenario_width, r.scenario_name)
        for crit in criteria_names
            score = r.mean_scores[crit]
            row *= @sprintf(" │ %*.1f", col_width - 1, score)
        end
        row *= @sprintf(" │ %*.1f", col_width - 1, r.overall_score)
        push!(lines, row)
    end
    
    push!(lines, sep)
    
    return join(lines, "\n")
end

"""
    format_results_markdown(result::ExperimentResult) -> String

Format results as Markdown.
"""
function format_results_markdown(result::ExperimentResult)::String
    if isempty(result.scenario_results)
        return "No results"
    end
    
    criteria_names = sort(collect(keys(result.scenario_results[1].mean_scores)))
    
    lines = [
        "# BigSim Experiment Results",
        "",
        "**Date:** $(result.timestamp)",
        "**Runs per scenario:** $(result.config.n_runs)",
        "**Simulation length:** $(result.config.n_months) months",
        "",
        "## Summary",
        "",
    ]
    
    # Table header
    header = "| Scenario |"
    sep = "|----------|"
    for crit in criteria_names
        header *= " $(crit) |"
        sep *= "------:|"
    end
    header *= " Overall |"
    sep *= "------:|"
    
    push!(lines, header)
    push!(lines, sep)
    
    # Rows
    for r in result.scenario_results
        status = r.all_passed ? "✓" : "✗"
        row = "| $(r.scenario_name) $status |"
        for crit in criteria_names
            row *= @sprintf(" %.1f |", r.mean_scores[crit])
        end
        row *= @sprintf(" **%.1f** |", r.overall_score)
        push!(lines, row)
    end
    
    # Best scenario
    push!(lines, "")
    push!(lines, "## Analysis")
    push!(lines, "")
    push!(lines, "**Best overall:** $(result.comparison["best_overall"])")
    push!(lines, "")
    push!(lines, "**Ranking:**")
    for (i, name) in enumerate(result.comparison["overall_ranking"])
        push!(lines, "$i. $name")
    end
    
    return join(lines, "\n")
end

"""
    save_results_json(result::ExperimentResult, path::String)

Save results as JSON.
"""
function save_results_json(result::ExperimentResult, path::String)
    # Build JSON-serializable dict
    data = Dict(
        "timestamp" => string(result.timestamp),
        "config" => Dict(
            "scenarios" => result.config.scenarios,
            "criteria" => result.config.criteria,
            "n_runs" => result.config.n_runs,
            "n_months" => result.config.n_months
        ),
        "scenarios" => [
            Dict(
                "name" => r.scenario_name,
                "n_runs" => r.n_runs,
                "mean_scores" => r.mean_scores,
                "std_scores" => r.std_scores,
                "overall_score" => r.overall_score,
                "all_passed" => r.all_passed
            )
            for r in result.scenario_results
        ],
        "comparison" => result.comparison
    )
    
    # Write JSON (basic serialization)
    open(path, "w") do io
        write_json(io, data)
    end
end

# Simple JSON writer (avoid dependency)
function write_json(io::IO, data, indent::Int = 0)
    prefix = "  " ^ indent
    
    if data isa Dict
        println(io, "{")
        pairs = collect(data)
        for (i, (k, v)) in enumerate(pairs)
            print(io, prefix, "  \"$k\": ")
            write_json(io, v, indent + 1)
            if i < length(pairs)
                println(io, ",")
            else
                println(io)
            end
        end
        print(io, prefix, "}")
    elseif data isa Vector
        println(io, "[")
        for (i, v) in enumerate(data)
            print(io, prefix, "  ")
            write_json(io, v, indent + 1)
            if i < length(data)
                println(io, ",")
            else
                println(io)
            end
        end
        print(io, prefix, "]")
    elseif data isa String
        print(io, "\"$(escape_string(data))\"")
    elseif data isa Bool
        print(io, data ? "true" : "false")
    elseif data isa Number
        if isnan(data) || isinf(data)
            print(io, "null")
        else
            print(io, data)
        end
    elseif data === nothing
        print(io, "null")
    else
        print(io, "\"$data\"")
    end
end

function escape_string(s::String)
    s = replace(s, "\\" => "\\\\")
    s = replace(s, "\"" => "\\\"")
    s = replace(s, "\n" => "\\n")
    s = replace(s, "\r" => "\\r")
    s = replace(s, "\t" => "\\t")
    return s
end

"""
    save_results(result::ExperimentResult, output_dir::String)

Save results in multiple formats.
"""
function save_results(result::ExperimentResult, output_dir::String)
    mkpath(output_dir)
    
    # JSON
    save_results_json(result, joinpath(output_dir, "results.json"))
    
    # Markdown
    open(joinpath(output_dir, "results.md"), "w") do io
        write(io, format_results_markdown(result))
    end
    
    # Console table (for reference)
    open(joinpath(output_dir, "results.txt"), "w") do io
        write(io, format_results_table(result))
    end
end

end # module
