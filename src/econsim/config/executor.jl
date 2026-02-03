# Rule executor - applies declarative rules to simulation state
# Part of Phase 2: Rule Engine implementation

module RuleExecutor

using ..ConfigSchema

#==============================================================================#
# Expression Evaluation
#==============================================================================#

"""
    ExpressionContext

Context for evaluating rule expressions.
Contains references to the current agent, model state, and helper functions.
"""
struct ExpressionContext
    agent::Any           # Current agent being processed
    model::Any           # Full model state
    params::Dict{String, Any}  # Global parameters
    cache::Dict{String, Any}   # Cached computed values
end

"""
    evaluate_value(value::Any, ctx::ExpressionContext) -> Any

Evaluate a value which may be a literal or an expression string.
"""
function evaluate_value(value::Any, ctx::ExpressionContext)
    if value isa Number
        return value
    elseif value isa Bool
        return value
    elseif value isa String
        return evaluate_expression(value, ctx)
    else
        return value
    end
end

"""
    evaluate_expression(expr::String, ctx::ExpressionContext) -> Any

Evaluate a simple expression string against the context.

Supports:
- Field access: "wage", "wealth", "turnover_rate"
- Arithmetic: "mpc * income + 0.02 * wealth"
- Comparisons: "inventory_months < 1.0"
- Functions: "min(x, y)", "max(x, y)"
"""
function evaluate_expression(expr::String, ctx::ExpressionContext)
    # Check cache first
    if haskey(ctx.cache, expr)
        return ctx.cache[expr]
    end
    
    # Simple field lookup (no operators)
    if !contains(expr, r"[\+\-\*\/\<\>\=\(\)]")
        result = get_field_value(expr, ctx)
        ctx.cache[expr] = result
        return result
    end
    
    # For complex expressions, we build a safe evaluation
    # Replace field names with their values
    evaluated_expr = expr
    
    # Find all field references (words not in quotes, not numbers)
    field_pattern = r"\b([a-zA-Z_][a-zA-Z0-9_]*)\b"
    for m in eachmatch(field_pattern, expr)
        field_name = m.match
        # Skip Julia keywords and function names
        if field_name in ["min", "max", "abs", "sqrt", "true", "false", "nothing"]
            continue
        end
        field_value = get_field_value(field_name, ctx)
        if field_value !== nothing
            evaluated_expr = replace(evaluated_expr, Regex("\\b$(field_name)\\b") => string(field_value))
        end
    end
    
    # Safely evaluate the arithmetic expression
    try
        # Use Meta.parse and eval for simple arithmetic
        # This is safe because we've replaced all variables with literals
        parsed = Meta.parse(evaluated_expr)
        result = Core.eval(Main, parsed)
        ctx.cache[expr] = result
        return result
    catch e
        @warn "Failed to evaluate expression: $expr -> $evaluated_expr" exception=e
        return 0.0
    end
end

"""
    get_field_value(field::String, ctx::ExpressionContext) -> Any

Get the value of a field from the current context.
Checks agent properties first, then model state, then parameters.
"""
function get_field_value(field::String, ctx::ExpressionContext)
    # Check agent first
    if ctx.agent !== nothing && hasproperty(ctx.agent, Symbol(field))
        return getproperty(ctx.agent, Symbol(field))
    end
    
    # Check model state
    if ctx.model !== nothing && hasproperty(ctx.model, Symbol(field))
        return getproperty(ctx.model, Symbol(field))
    end
    
    # Check parameters
    if haskey(ctx.params, field)
        return ctx.params[field]
    end
    
    # Check cache (for computed values)
    if haskey(ctx.cache, field)
        return ctx.cache[field]
    end
    
    @warn "Unknown field: $field"
    return nothing
end

#==============================================================================#
# Condition Evaluation
#==============================================================================#

"""
    evaluate_condition(cond::RuleCondition, ctx::ExpressionContext) -> Bool

Evaluate a single condition against the current context.
"""
function evaluate_condition(cond::RuleCondition, ctx::ExpressionContext)::Bool
    field_value = evaluate_value(cond.field, ctx)
    target_value = evaluate_value(cond.value, ctx)
    
    if field_value === nothing
        return false
    end
    
    op = cond.operator
    
    if op == :gt
        return field_value > target_value
    elseif op == :gte
        return field_value >= target_value
    elseif op == :lt
        return field_value < target_value
    elseif op == :lte
        return field_value <= target_value
    elseif op == :eq
        return field_value == target_value
    elseif op == :neq
        return field_value != target_value
    else
        @warn "Unknown operator: $op"
        return false
    end
end

"""
    evaluate_conditions(conditions::Vector{RuleCondition}, ctx::ExpressionContext) -> Bool

Evaluate all conditions (AND logic). Returns true if all conditions pass.
"""
function evaluate_conditions(conditions::Vector{RuleCondition}, ctx::ExpressionContext)::Bool
    if isempty(conditions)
        return true  # No conditions = always fires
    end
    
    for cond in conditions
        if !evaluate_condition(cond, ctx)
            return false
        end
    end
    
    return true
end

#==============================================================================#
# Action Execution
#==============================================================================#

"""
    execute_action!(action::RuleAction, ctx::ExpressionContext)

Execute a single action, modifying the agent or model state.
"""
function execute_action!(action::RuleAction, ctx::ExpressionContext)
    new_value = evaluate_value(action.value, ctx)
    target = action.target
    
    if ctx.agent !== nothing && hasproperty(ctx.agent, Symbol(target))
        current_value = getproperty(ctx.agent, Symbol(target))
        final_value = apply_operation(current_value, new_value, action.operation)
        setproperty!(ctx.agent, Symbol(target), final_value)
    elseif ctx.model !== nothing && hasproperty(ctx.model, Symbol(target))
        current_value = getproperty(ctx.model, Symbol(target))
        final_value = apply_operation(current_value, new_value, action.operation)
        setproperty!(ctx.model, Symbol(target), final_value)
    else
        # Store in cache for later use
        ctx.cache[target] = new_value
    end
end

"""
    apply_operation(current::Any, new_val::Any, op::Symbol) -> Any

Apply an operation to compute the new value.
"""
function apply_operation(current::Any, new_val::Any, op::Symbol)
    if op == :set
        return new_val
    elseif op == :add
        return current + new_val
    elseif op == :subtract
        return current - new_val
    elseif op == :multiply
        return current * new_val
    else
        return new_val
    end
end

"""
    execute_actions!(actions::Vector{RuleAction}, ctx::ExpressionContext)

Execute all actions in order.
"""
function execute_actions!(actions::Vector{RuleAction}, ctx::ExpressionContext)
    for action in actions
        execute_action!(action, ctx)
    end
end

#==============================================================================#
# Rule Execution
#==============================================================================#

"""
    RuleTrace

Record of a rule execution for debugging.
"""
struct RuleTrace
    rule_name::String
    agent_id::Any
    conditions_met::Bool
    actions_taken::Vector{String}
    timestamp::Float64
end

"""
    execute_rule!(rule::Rule, agent::Any, model::Any, params::Dict; trace::Bool=false) -> Union{Nothing, RuleTrace}

Execute a single rule against an agent.
Returns a trace if tracing is enabled and the rule fired.
"""
function execute_rule!(rule::Rule, agent::Any, model::Any, params::Dict; trace::Bool=false)
    if !rule.enabled
        return nothing
    end
    
    ctx = ExpressionContext(agent, model, params, Dict{String, Any}())
    
    # Evaluate conditions
    conditions_met = evaluate_conditions(rule.conditions, ctx)
    
    if conditions_met
        # Execute actions
        execute_actions!(rule.actions, ctx)
        
        if trace
            actions_taken = [string(a.target, " ", a.operation, " ", a.value) for a in rule.actions]
            agent_id = hasproperty(agent, :id) ? agent.id : nothing
            return RuleTrace(rule.name, agent_id, true, actions_taken, time())
        end
    end
    
    return nothing
end

"""
    execute_rules_for_phase!(rules::Vector{Rule}, phase::Symbol, agents::Vector, model::Any, params::Dict; trace::Bool=false) -> Vector{RuleTrace}

Execute all rules for a given phase across all relevant agents.
"""
function execute_rules_for_phase!(rules::Vector{Rule}, phase::Symbol, agents::Dict{Symbol, Vector}, model::Any, params::Dict; trace::Bool=false)
    traces = RuleTrace[]
    
    phase_rules = filter(r -> r.phase == phase && r.enabled, rules)
    
    for rule in phase_rules
        entity_type = rule.applies_to
        
        if haskey(agents, entity_type)
            for agent in agents[entity_type]
                result = execute_rule!(rule, agent, model, params; trace=trace)
                if result !== nothing
                    push!(traces, result)
                end
            end
        end
    end
    
    return traces
end

#==============================================================================#
# Parameter Sweep Support
#==============================================================================#

"""
    ParameterSweep

Definition of a parameter sweep experiment.
"""
struct ParameterSweep
    parameter::String
    values::Vector{Any}
    runs_per_value::Int
end

"""
    SweepResult

Results from a single parameter value test.
"""
struct SweepResult
    parameter::String
    value::Any
    runs::Int
    metrics::Dict{String, Vector{Float64}}  # metric_name => [value per run]
    mean_metrics::Dict{String, Float64}
    std_metrics::Dict{String, Float64}
end

"""
    run_parameter_sweep(sweep::ParameterSweep, base_params::Dict, run_fn::Function, metric_fn::Function) -> Vector{SweepResult}

Run a parameter sweep experiment.

Arguments:
- sweep: The sweep configuration
- base_params: Base parameter dictionary
- run_fn: Function(params) -> simulation result
- metric_fn: Function(result) -> Dict{String, Float64} of metrics
"""
function run_parameter_sweep(sweep::ParameterSweep, base_params::Dict, run_fn::Function, metric_fn::Function)
    results = SweepResult[]
    
    for value in sweep.values
        # Create params with this value
        params = copy(base_params)
        params[sweep.parameter] = value
        
        # Collect metrics across runs
        all_metrics = Dict{String, Vector{Float64}}()
        
        for run in 1:sweep.runs_per_value
            result = run_fn(params)
            metrics = metric_fn(result)
            
            for (name, val) in metrics
                if !haskey(all_metrics, name)
                    all_metrics[name] = Float64[]
                end
                push!(all_metrics[name], val)
            end
        end
        
        # Compute mean and std
        mean_metrics = Dict{String, Float64}()
        std_metrics = Dict{String, Float64}()
        
        for (name, values) in all_metrics
            mean_metrics[name] = sum(values) / length(values)
            if length(values) > 1
                variance = sum((v - mean_metrics[name])^2 for v in values) / (length(values) - 1)
                std_metrics[name] = sqrt(variance)
            else
                std_metrics[name] = 0.0
            end
        end
        
        push!(results, SweepResult(
            sweep.parameter,
            value,
            sweep.runs_per_value,
            all_metrics,
            mean_metrics,
            std_metrics
        ))
    end
    
    return results
end

"""
    generate_sweep_report(results::Vector{SweepResult}) -> String

Generate a markdown report of sweep results.
"""
function generate_sweep_report(results::Vector{SweepResult})::String
    if isempty(results)
        return "No results to report."
    end
    
    param = results[1].parameter
    metric_names = collect(keys(results[1].mean_metrics))
    
    lines = String[]
    push!(lines, "# Parameter Sweep: $param\n")
    push!(lines, "Runs per value: $(results[1].runs)\n")
    push!(lines, "")
    
    # Header
    header = "| Value |"
    for m in metric_names
        header *= " $m (mean ± std) |"
    end
    push!(lines, header)
    
    # Separator
    sep = "|-------|"
    for _ in metric_names
        sep *= "----------------------|"
    end
    push!(lines, sep)
    
    # Data rows
    for r in results
        row = "| $(r.value) |"
        for m in metric_names
            mean_val = round(r.mean_metrics[m], digits=4)
            std_val = round(r.std_metrics[m], digits=4)
            row *= " $mean_val ± $std_val |"
        end
        push!(lines, row)
    end
    
    return join(lines, "\n")
end

export ExpressionContext, evaluate_value, evaluate_expression
export evaluate_condition, evaluate_conditions
export execute_action!, execute_actions!, execute_rule!
export execute_rules_for_phase!
export RuleTrace
export ParameterSweep, SweepResult, run_parameter_sweep, generate_sweep_report

end # module
