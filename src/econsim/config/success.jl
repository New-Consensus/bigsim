# Success Criteria Evaluation for CrashLab
# Part of Phase 3: Scores simulation outcomes against defined criteria

module SuccessEvaluation

using ..ConfigSchema
using ..Expressions
using Statistics

export evaluate_criteria, aggregate_metrics, check_constraint, score_metric
export CriteriaResult, AggregatedMetrics, get_metric_value

#==============================================================================#
# Result Types
#==============================================================================#

"""
    AggregatedMetrics

Metrics aggregated from simulation history for evaluation.
"""
struct AggregatedMetrics
    # Labor market
    avg_unemployment::Float64       # Mean over evaluation window
    max_unemployment::Float64       # Peak unemployment
    min_unemployment::Float64       # Lowest unemployment
    
    # Output
    initial_gdp::Float64
    final_gdp::Float64
    peak_gdp::Float64
    gdp_growth_annual::Float64      # CAGR
    
    # Prices
    avg_inflation::Float64          # Mean annual inflation
    max_inflation::Float64          # Peak inflation
    min_inflation::Float64          # Lowest (possibly deflation)
    
    # Inequality (if available)
    gini::Float64                   # Final Gini coefficient (0 if not tracked)
    
    # Fiscal
    debt_to_gdp::Float64            # Final debt/GDP ratio
    
    # Stability
    firm_survival_rate::Float64     # Final firms / initial firms
    
    # Raw data for custom metrics
    steps::Int
    years::Float64
end

"""
    CriteriaResult

Result of evaluating a single SuccessCriteria.
"""
struct CriteriaResult
    name::String
    passed::Bool                    # All hard constraints satisfied
    score::Float64                  # 0-100 weighted score
    metric_scores::Dict{String, Float64}
    failed_constraints::Vector{String}
end

"""
    EvaluationReport

Complete evaluation of all criteria for a simulation.
"""
struct EvaluationReport
    aggregated::AggregatedMetrics
    criteria_results::Vector{CriteriaResult}
    overall_score::Float64
    all_passed::Bool
end

#==============================================================================#
# Metric Aggregation
#==============================================================================#

"""
    aggregate_metrics(history::Vector; window_months::Int = 60) -> AggregatedMetrics

Aggregate simulation history into summary metrics for evaluation.

# Arguments
- `history`: Vector of StepMetrics from simulation
- `window_months`: Months to use for averaging (default 60 = 5 years)
"""
function aggregate_metrics(history::Vector; window_months::Int = 60)
    n = length(history)
    if n == 0
        return AggregatedMetrics(
            0.0, 0.0, 0.0,  # unemployment
            0.0, 0.0, 0.0, 0.0,  # GDP
            0.0, 0.0, 0.0,  # inflation
            0.0,  # gini
            0.0,  # debt_to_gdp
            0.0,  # firm_survival
            0, 0.0  # steps, years
        )
    end
    
    # Determine evaluation window
    window_start = max(1, n - window_months + 1)
    eval_window = history[window_start:n]
    
    # Unemployment
    unemployment_rates = [h.unemployment_rate for h in eval_window]
    avg_unemployment = mean(unemployment_rates)
    max_unemployment = maximum([h.unemployment_rate for h in history])  # All-time max
    min_unemployment = minimum([h.unemployment_rate for h in history])
    
    # GDP
    initial_gdp = history[1].gdp
    final_gdp = history[end].gdp
    peak_gdp = maximum(h.gdp for h in history)
    
    # CAGR = (final/initial)^(1/years) - 1
    years = n / 12.0
    gdp_growth_annual = if initial_gdp > 0 && years > 0
        (final_gdp / initial_gdp)^(1/years) - 1
    else
        0.0
    end
    
    # Inflation (use evaluation window)
    inflation_rates = [h.inflation * 12 for h in eval_window]  # Annualize monthly inflation
    avg_inflation = mean(inflation_rates)
    max_inflation = maximum([h.inflation * 12 for h in history])
    min_inflation = minimum([h.inflation * 12 for h in history])
    
    # Gini - not directly tracked in StepMetrics, would need to calculate
    # For now, use a placeholder based on wealth distribution if available
    gini = 0.0  # TODO: Calculate from household wealth distribution
    
    # Debt to GDP
    debt_to_gdp = if final_gdp > 0
        history[end].government_debt / final_gdp
    else
        0.0
    end
    
    # Firm survival
    initial_firms = history[1].active_firm_count
    final_firms = history[end].active_firm_count
    firm_survival_rate = if initial_firms > 0
        final_firms / initial_firms
    else
        0.0
    end
    
    return AggregatedMetrics(
        avg_unemployment, max_unemployment, min_unemployment,
        initial_gdp, final_gdp, peak_gdp, gdp_growth_annual,
        avg_inflation, max_inflation, min_inflation,
        gini,
        debt_to_gdp,
        firm_survival_rate,
        n, years
    )
end

#==============================================================================#
# Metric Scoring
#==============================================================================#

"""
    score_metric(value::Float64, target::MetricTarget) -> Float64

Score a single metric value against its target (0-100 scale).

Scoring:
- At target: 100
- At edges of acceptable range: 0
- Linear interpolation between
"""
function score_metric(value::Float64, target::MetricTarget)::Float64
    # Check if within acceptable range
    if value < target.min || value > target.max
        return 0.0
    end
    
    # Handle degenerate case
    if target.min == target.max
        return value == target.target ? 100.0 : 0.0
    end
    
    # Calculate distance from target relative to the relevant side of the range
    if value <= target.target
        # Below or at target: measure against distance to min
        max_distance = target.target - target.min
        if max_distance == 0
            return 100.0  # At target
        end
        distance = target.target - value
        score = 100.0 * (1.0 - distance / max_distance)
    else
        # Above target: measure against distance to max
        max_distance = target.max - target.target
        if max_distance == 0
            return 100.0  # At target
        end
        distance = value - target.target
        score = 100.0 * (1.0 - distance / max_distance)
    end
    
    return clamp(score, 0.0, 100.0)
end

"""
    get_metric_value(agg::AggregatedMetrics, metric_name::String) -> Float64

Get a metric value from aggregated metrics by name.
"""
function get_metric_value(agg::AggregatedMetrics, metric_name::String)::Float64
    metric_map = Dict(
        "unemployment" => agg.avg_unemployment,
        "unemployment_rate" => agg.avg_unemployment,
        "avg_unemployment" => agg.avg_unemployment,
        "max_unemployment" => agg.max_unemployment,
        
        "gdp_growth" => agg.gdp_growth_annual,
        "gdp_growth_annual" => agg.gdp_growth_annual,
        
        "inflation" => agg.avg_inflation,
        "inflation_annual" => agg.avg_inflation,
        "avg_inflation" => agg.avg_inflation,
        "max_inflation" => agg.max_inflation,
        
        "gini" => agg.gini,
        "gini_coefficient" => agg.gini,
        
        "debt_to_gdp" => agg.debt_to_gdp,
        
        "firm_survival" => agg.firm_survival_rate,
        "firm_survival_rate" => agg.firm_survival_rate,
        
        "final_gdp" => agg.final_gdp,
        "peak_gdp" => agg.peak_gdp,
        "initial_gdp" => agg.initial_gdp,
    )
    
    return get(metric_map, lowercase(metric_name), 0.0)
end

#==============================================================================#
# Hard Constraint Checking
#==============================================================================#

"""
    check_constraint(constraint::String, history::Vector, agg::AggregatedMetrics) -> Tuple{Bool, String}

Check a hard constraint against simulation history.
Returns (passed, failure_description).
"""
function check_constraint(constraint::String, history::Vector, agg::AggregatedMetrics)::Tuple{Bool, String}
    # Parse constraint expression
    # Format: "metric < value" or "metric > value"
    
    # Try to parse as simple comparison
    m = match(r"^\s*(\w+)\s*([<>=!]+)\s*(.+)\s*$", constraint)
    
    if m === nothing
        @warn "Could not parse constraint: $constraint"
        return (true, "")  # Unparseable constraints pass by default
    end
    
    # Convert SubString to String
    field_name = String(m.captures[1])
    operator = String(m.captures[2])
    value_str = String(m.captures[3])
    
    # Parse the comparison value
    compare_value = try
        # Try as expression (might reference other metrics like "0.50 * peak_gdp")
        fields = Dict(
            "peak_gdp" => agg.peak_gdp,
            "initial_gdp" => agg.initial_gdp,
            "final_gdp" => agg.final_gdp,
        )
        evaluate(value_str, fields)
    catch e1
        try
            parse(Float64, value_str)
        catch e2
            # Complex expression we can't parse - skip with warning
            @warn "Cannot parse constraint value '$value_str' in '$constraint', skipping"
            return (true, "")
        end
    end
    
    # Check constraint type and evaluate
    if field_name in ["unemployment", "max_unemployment"]
        # Check max unemployment against all history
        max_val = maximum(h.unemployment_rate for h in history)
        passed = check_comparison(max_val, operator, compare_value)
        if !passed
            return (false, "Max unemployment $(round(max_val*100, digits=1))% violated '$constraint'")
        end
        
    elseif field_name == "gdp"
        # Check GDP against all history
        for (i, h) in enumerate(history)
            if !check_comparison(h.gdp, operator, compare_value)
                return (false, "GDP $(round(h.gdp, digits=0)) at step $i violated '$constraint'")
            end
        end
        
    elseif field_name == "inflation"
        # Check inflation against all history
        for (i, h) in enumerate(history)
            annual_inflation = h.inflation * 12
            if !check_comparison(annual_inflation, operator, compare_value)
                return (false, "Inflation $(round(annual_inflation*100, digits=1))% at step $i violated '$constraint'")
            end
        end
        
    else
        # Generic check against aggregated value
        metric_val = get_metric_value(agg, field_name)
        passed = check_comparison(metric_val, operator, compare_value)
        if !passed
            return (false, "$field_name = $(round(metric_val, digits=4)) violated '$constraint'")
        end
    end
    
    return (true, "")
end

"""
    check_comparison(value, operator::String, compare_to) -> Bool

Evaluate a comparison.
"""
function check_comparison(value::Float64, operator::String, compare_to::Float64)::Bool
    if operator == "<"
        return value < compare_to
    elseif operator == "<="
        return value <= compare_to
    elseif operator == ">"
        return value > compare_to
    elseif operator == ">="
        return value >= compare_to
    elseif operator == "==" || operator == "="
        return value ≈ compare_to
    elseif operator == "!=" || operator == "<>"
        return !(value ≈ compare_to)
    else
        @warn "Unknown operator: $operator"
        return true
    end
end

#==============================================================================#
# Criteria Evaluation
#==============================================================================#

"""
    evaluate_criteria(history::Vector, criteria::SuccessCriteria; 
                      agg::Union{AggregatedMetrics, Nothing} = nothing) -> CriteriaResult

Evaluate a single success criteria against simulation history.
"""
function evaluate_criteria(
    history::Vector, 
    criteria::SuccessCriteria;
    agg::Union{AggregatedMetrics, Nothing} = nothing
)::CriteriaResult
    
    # Aggregate if not provided
    if agg === nothing
        agg = aggregate_metrics(history)
    end
    
    # Check hard constraints
    failed_constraints = String[]
    for constraint in criteria.hard_constraints
        passed, msg = check_constraint(constraint, history, agg)
        if !passed
            push!(failed_constraints, msg)
        end
    end
    
    constraints_passed = isempty(failed_constraints)
    
    # Score metrics
    metric_scores = Dict{String, Float64}()
    total_weight = 0.0
    weighted_sum = 0.0
    
    for target in criteria.metrics
        value = get_metric_value(agg, target.name)
        score = score_metric(value, target)
        metric_scores[target.name] = score
        
        weighted_sum += score * target.weight
        total_weight += target.weight
    end
    
    # Calculate overall score
    overall_score = if total_weight > 0
        weighted_sum / total_weight
    else
        constraints_passed ? 100.0 : 0.0
    end
    
    # If hard constraints failed, cap score at 50
    if !constraints_passed
        overall_score = min(overall_score, 50.0)
    end
    
    return CriteriaResult(
        criteria.name,
        constraints_passed,
        overall_score,
        metric_scores,
        failed_constraints
    )
end

"""
    evaluate_all_criteria(history::Vector, criteria_list::Vector{SuccessCriteria}) -> EvaluationReport

Evaluate all criteria and produce a complete report.
"""
function evaluate_all_criteria(
    history::Vector, 
    criteria_list::Vector{SuccessCriteria}
)::EvaluationReport
    
    # Aggregate once for all criteria
    agg = aggregate_metrics(history)
    
    # Evaluate each criteria
    results = [evaluate_criteria(history, c; agg=agg) for c in criteria_list]
    
    # Overall metrics
    all_passed = all(r -> r.passed, results)
    overall_score = if isempty(results)
        0.0
    else
        mean(r.score for r in results)
    end
    
    return EvaluationReport(agg, results, overall_score, all_passed)
end

#==============================================================================#
# Pretty Printing
#==============================================================================#

"""
    format_result(result::CriteriaResult) -> String

Format a criteria result for display.
"""
function format_result(result::CriteriaResult)::String
    status = result.passed ? "✓ PASS" : "✗ FAIL"
    lines = ["$(result.name): $status ($(round(result.score, digits=1))/100)"]
    
    # Metric scores
    for (name, score) in result.metric_scores
        push!(lines, "  $name: $(round(score, digits=1))")
    end
    
    # Failed constraints
    for msg in result.failed_constraints
        push!(lines, "  ⚠ $msg")
    end
    
    return join(lines, "\n")
end

"""
    format_report(report::EvaluationReport) -> String

Format a complete evaluation report.
"""
function format_report(report::EvaluationReport)::String
    lines = [
        "=" ^ 60,
        "Simulation Evaluation Report",
        "=" ^ 60,
        "",
        "Aggregated Metrics:",
        "  Unemployment: $(round(report.aggregated.avg_unemployment * 100, digits=1))% avg, $(round(report.aggregated.max_unemployment * 100, digits=1))% max",
        "  GDP Growth: $(round(report.aggregated.gdp_growth_annual * 100, digits=2))% annual",
        "  Inflation: $(round(report.aggregated.avg_inflation * 100, digits=2))% annual",
        "  Debt/GDP: $(round(report.aggregated.debt_to_gdp * 100, digits=1))%",
        "  Firm Survival: $(round(report.aggregated.firm_survival_rate * 100, digits=1))%",
        "",
        "-" ^ 60,
        "Criteria Results:",
        "-" ^ 60,
    ]
    
    for result in report.criteria_results
        push!(lines, "")
        push!(lines, format_result(result))
    end
    
    push!(lines, "")
    push!(lines, "=" ^ 60)
    status = report.all_passed ? "✓ ALL PASSED" : "✗ SOME FAILED"
    push!(lines, "Overall: $status — Score: $(round(report.overall_score, digits=1))/100")
    push!(lines, "=" ^ 60)
    
    return join(lines, "\n")
end

export evaluate_all_criteria, EvaluationReport
export format_result, format_report

end # module
