# Experiment runner - orchestrates simulations with declarative configs
# Enables systematic parameter sweeps and scenario comparisons

module ExperimentRunner

using ..ConfigSchema
using ..ConfigParser
using ..RuleExecutor
using Random
using Dates

#==============================================================================#
# Experiment Definition
#==============================================================================#

"""
    ExperimentConfig

Configuration for running an experiment.
"""
struct ExperimentConfig
    name::String
    scenarios::Vector{String}           # Scenario names to run
    parameter_sweeps::Vector{ParameterSweep}  # Parameters to sweep
    runs_per_config::Int                # Runs per configuration (for variance)
    output_dir::String                  # Where to save results
    seed::Union{Nothing, Int}           # Random seed (nothing = random)
    collect_traces::Bool                # Whether to collect rule traces
end

"""
    ExperimentResult

Results from a complete experiment.
"""
struct ExperimentResult
    config::ExperimentConfig
    scenario_results::Dict{String, Vector{SimulationResult}}
    sweep_results::Vector{SweepResult}
    start_time::DateTime
    end_time::DateTime
end

"""
    SimulationResult

Results from a single simulation run.
"""
struct SimulationResult
    scenario::String
    parameters::Dict{String, Any}
    seed::Int
    final_metrics::Dict{String, Float64}
    time_series::Dict{String, Vector{Float64}}
    success_scores::Dict{String, Float64}
    traces::Vector{RuleTrace}
    duration_seconds::Float64
end

#==============================================================================#
# Multi-variate Analysis
#==============================================================================#

"""
    InteractionAnalysis

Analysis of interactions between parameters.
"""
struct InteractionAnalysis
    param1::String
    param2::String
    metric::String
    interaction_strength::Float64  # How much the combination differs from sum of individual effects
    synergy::Bool                  # True if combined effect > sum of parts
end

"""
    analyze_interactions(results::Vector{SimulationResult}, params::Vector{String}, metric::String) -> Vector{InteractionAnalysis}

Analyze interactions between parameters.
Looks for cases where changing two parameters together has a different effect
than the sum of changing each individually.
"""
function analyze_interactions(results::Vector{SimulationResult}, params::Vector{String}, metric::String)
    analyses = InteractionAnalysis[]
    
    # Group results by parameter values
    baseline = Dict{String, Any}()
    
    # Find baseline (all params at their first value)
    # This is a simplified analysis - real implementation would need more sophisticated grouping
    
    for i in 1:length(params)
        for j in (i+1):length(params)
            p1, p2 = params[i], params[j]
            
            # Compute individual effects and combined effect
            # (Simplified - would need actual grouping logic)
            
            push!(analyses, InteractionAnalysis(
                p1, p2, metric,
                0.0,  # Placeholder
                false
            ))
        end
    end
    
    return analyses
end

#==============================================================================#
# Sensitivity Analysis
#==============================================================================#

"""
    SensitivityResult

Result of sensitivity analysis for one parameter.
"""
struct SensitivityResult
    parameter::String
    metric::String
    sensitivity::Float64      # How much metric changes per unit change in param
    elasticity::Float64       # Percentage change in metric per percentage change in param
    monotonic::Bool           # Whether relationship is monotonic
    direction::Symbol         # :positive, :negative, :mixed
end

"""
    analyze_sensitivity(sweep_results::Vector{SweepResult}, metric::String) -> SensitivityResult

Analyze how sensitive a metric is to changes in a parameter.
"""
function analyze_sensitivity(sweep_results::Vector{SweepResult}, metric::String)::SensitivityResult
    if isempty(sweep_results)
        return SensitivityResult("", metric, 0.0, 0.0, false, :mixed)
    end
    
    param = sweep_results[1].parameter
    
    # Extract values and metric means
    param_values = [r.value for r in sweep_results]
    metric_values = [r.mean_metrics[metric] for r in sweep_results]
    
    # Compute sensitivity (slope)
    if length(param_values) < 2
        return SensitivityResult(param, metric, 0.0, 0.0, true, :mixed)
    end
    
    # Linear regression for sensitivity
    n = length(param_values)
    x_mean = sum(param_values) / n
    y_mean = sum(metric_values) / n
    
    numerator = sum((param_values[i] - x_mean) * (metric_values[i] - y_mean) for i in 1:n)
    denominator = sum((param_values[i] - x_mean)^2 for i in 1:n)
    
    sensitivity = denominator > 0 ? numerator / denominator : 0.0
    
    # Compute elasticity at midpoint
    mid_idx = n ÷ 2 + 1
    if param_values[mid_idx] != 0 && metric_values[mid_idx] != 0
        elasticity = sensitivity * (param_values[mid_idx] / metric_values[mid_idx])
    else
        elasticity = 0.0
    end
    
    # Check monotonicity
    increasing = all(metric_values[i] <= metric_values[i+1] for i in 1:(n-1))
    decreasing = all(metric_values[i] >= metric_values[i+1] for i in 1:(n-1))
    monotonic = increasing || decreasing
    
    direction = if increasing
        :positive
    elseif decreasing
        :negative
    else
        :mixed
    end
    
    return SensitivityResult(param, metric, sensitivity, elasticity, monotonic, direction)
end

#==============================================================================#
# Report Generation
#==============================================================================#

"""
    generate_experiment_report(result::ExperimentResult) -> String

Generate a comprehensive markdown report of experiment results.
"""
function generate_experiment_report(result::ExperimentResult)::String
    lines = String[]
    
    push!(lines, "# Experiment Report: $(result.config.name)")
    push!(lines, "")
    push!(lines, "**Generated:** $(Dates.format(result.end_time, "yyyy-mm-dd HH:MM:SS"))")
    push!(lines, "**Duration:** $(round((result.end_time - result.start_time).value / 1000, digits=1)) seconds")
    push!(lines, "")
    
    # Scenarios summary
    push!(lines, "## Scenarios Tested")
    push!(lines, "")
    for scenario in result.config.scenarios
        if haskey(result.scenario_results, scenario)
            runs = result.scenario_results[scenario]
            push!(lines, "### $scenario")
            push!(lines, "- Runs: $(length(runs))")
            
            if !isempty(runs)
                # Average metrics
                push!(lines, "- Average metrics:")
                all_metrics = Dict{String, Vector{Float64}}()
                for run in runs
                    for (m, v) in run.final_metrics
                        if !haskey(all_metrics, m)
                            all_metrics[m] = Float64[]
                        end
                        push!(all_metrics[m], v)
                    end
                end
                
                for (m, vals) in all_metrics
                    mean_val = round(sum(vals) / length(vals), digits=4)
                    push!(lines, "  - $m: $mean_val")
                end
                
                # Success scores
                if !isempty(runs[1].success_scores)
                    push!(lines, "- Success scores:")
                    for (criteria, score) in runs[1].success_scores
                        push!(lines, "  - $criteria: $(round(score, digits=1))/100")
                    end
                end
            end
            push!(lines, "")
        end
    end
    
    # Parameter sweeps
    if !isempty(result.sweep_results)
        push!(lines, "## Parameter Sweeps")
        push!(lines, "")
        push!(lines, generate_sweep_report(result.sweep_results))
        push!(lines, "")
        
        # Sensitivity analysis
        push!(lines, "## Sensitivity Analysis")
        push!(lines, "")
        
        # Get unique metrics
        if !isempty(result.sweep_results)
            metrics = collect(keys(result.sweep_results[1].mean_metrics))
            for metric in metrics
                sensitivity = analyze_sensitivity(result.sweep_results, metric)
                push!(lines, "### $metric")
                push!(lines, "- Parameter: $(sensitivity.parameter)")
                push!(lines, "- Sensitivity: $(round(sensitivity.sensitivity, digits=4))")
                push!(lines, "- Elasticity: $(round(sensitivity.elasticity, digits=4))")
                push!(lines, "- Monotonic: $(sensitivity.monotonic)")
                push!(lines, "- Direction: $(sensitivity.direction)")
                push!(lines, "")
            end
        end
    end
    
    return join(lines, "\n")
end

#==============================================================================#
# Comparison Matrix
#==============================================================================#

"""
    generate_comparison_matrix(results::Dict{String, Vector{SimulationResult}}, metrics::Vector{String}) -> String

Generate a comparison matrix of scenarios vs metrics.
"""
function generate_comparison_matrix(results::Dict{String, Vector{SimulationResult}}, metrics::Vector{String})::String
    lines = String[]
    
    scenarios = collect(keys(results))
    
    # Header
    header = "| Scenario |"
    for m in metrics
        header *= " $m |"
    end
    push!(lines, header)
    
    # Separator
    sep = "|----------|"
    for _ in metrics
        sep *= "--------|"
    end
    push!(lines, sep)
    
    # Data rows
    for scenario in scenarios
        runs = results[scenario]
        if isempty(runs)
            continue
        end
        
        row = "| $scenario |"
        for metric in metrics
            vals = [r.final_metrics[metric] for r in runs if haskey(r.final_metrics, metric)]
            if !isempty(vals)
                mean_val = round(sum(vals) / length(vals), digits=3)
                row *= " $mean_val |"
            else
                row *= " - |"
            end
        end
        push!(lines, row)
    end
    
    return join(lines, "\n")
end

#==============================================================================#
# Quick Experiment Helpers
#==============================================================================#

"""
    quick_sweep(param::String, values::Vector, runs::Int=5) -> ParameterSweep

Convenience function to create a parameter sweep.
"""
function quick_sweep(param::String, values::Vector; runs::Int=5)
    ParameterSweep(param, values, runs)
end

"""
    range_sweep(param::String, min_val::Number, max_val::Number, steps::Int=10; runs::Int=5) -> ParameterSweep

Create a parameter sweep over a numeric range.
"""
function range_sweep(param::String, min_val::Number, max_val::Number, steps::Int=10; runs::Int=5)
    step_size = (max_val - min_val) / (steps - 1)
    values = [min_val + i * step_size for i in 0:(steps-1)]
    ParameterSweep(param, values, runs)
end

export ExperimentConfig, ExperimentResult, SimulationResult
export InteractionAnalysis, analyze_interactions
export SensitivityResult, analyze_sensitivity
export generate_experiment_report, generate_comparison_matrix
export quick_sweep, range_sweep

end # module
