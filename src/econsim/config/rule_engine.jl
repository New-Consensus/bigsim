# Rule Engine for CrashLab Declarative Model
# Part of Phase 2: Evaluates conditions and executes actions from rules.yaml
# Updated in Phase 2.5: Now supports expression parsing

module RuleEngine

using ..ConfigSchema
using ..Expressions

export evaluate_condition, execute_action, run_rules_for_phase, run_all_phases
export execute_rule, evaluate_conditions, execute_actions
export EntityContext, get_field, set_field!
export trace_rule, RuleExecutionStats

#==============================================================================#
# Entity Context
#==============================================================================#

"""
    EntityContext

Wrapper that provides named field access to any entity type.
Allows rules to reference fields like "wealth" or "posted_wage" generically.

# Fields
- `entity`: The actual entity (Household, Firm, etc.)
- `entity_type`: Symbol identifying the type (:household, :firm, :bank, :government)
- `globals`: Dict of global/computed values available to all rules
"""
struct EntityContext
    entity::Any
    entity_type::Symbol
    globals::Dict{String, Any}
end

EntityContext(entity, entity_type::Symbol) = EntityContext(entity, entity_type, Dict{String, Any}())

"""
    get_field(ctx::EntityContext, field::String) -> Any

Get a field value from the entity context.
Supports direct entity fields and computed/global values.
"""
function get_field(ctx::EntityContext, field::String)
    # First check globals (computed values, aggregates)
    if haskey(ctx.globals, field)
        return ctx.globals[field]
    end
    
    # Then check entity fields
    entity = ctx.entity
    field_sym = Symbol(field)
    
    if hasproperty(entity, field_sym)
        return getproperty(entity, field_sym)
    end
    
    # Special computed fields based on entity type
    if ctx.entity_type == :firm
        return get_firm_computed_field(entity, field)
    elseif ctx.entity_type == :household
        return get_household_computed_field(entity, field)
    end
    
    # Field not found
    @warn "Field '$field' not found on $(ctx.entity_type)"
    return nothing
end

"""
    set_field!(ctx::EntityContext, field::String, value::Any)

Set a field value on the entity.
Only works for mutable entity fields, not computed values.
"""
function set_field!(ctx::EntityContext, field::String, value::Any)
    entity = ctx.entity
    field_sym = Symbol(field)
    
    if hasproperty(entity, field_sym)
        setproperty!(entity, field_sym, value)
        return true
    end
    
    @warn "Cannot set field '$field' on $(ctx.entity_type) - field not found"
    return false
end

#==============================================================================#
# Computed Fields
#==============================================================================#

"""
    get_firm_computed_field(firm, field::String) -> Any

Compute derived fields for firms that aren't stored directly.
"""
function get_firm_computed_field(firm, field::String)
    if field == "employee_count"
        return length(firm.employees)
    elseif field == "labor_gap"
        # Target - actual employees
        target = firm.expected_demand / max(firm.productivity, 0.01)
        return target - length(firm.employees)
    elseif field == "inventory_months"
        avg_sales = !isempty(firm.sales_history) ? 
            sum(firm.sales_history) / length(firm.sales_history) : 
            max(firm.expected_demand, 1.0)
        return firm.inventory / max(avg_sales, 0.01)
    elseif field == "turnover_rate"
        # Would need to track quits - return 0 for now
        return get(firm, :turnover_rate, 0.0)
    elseif field == "applicant_ratio"
        # Would need to track applicants - return 1 for now
        return get(firm, :applicant_ratio, 1.0)
    elseif field == "wage_bill"
        return length(firm.employees) * firm.wage_offer
    elseif field == "target_price"
        marginal_cost = firm.wage_offer / max(firm.productivity, 0.01)
        return marginal_cost * (1 + firm.markup)
    elseif field == "unit_cost"
        return firm.wage_offer / max(firm.productivity, 0.01)
    end
    
    return nothing
end

"""
    get_household_computed_field(household, field::String) -> Any

Compute derived fields for households.
"""
function get_household_computed_field(household, field::String)
    if field == "previous_wage"
        # Would need to track - use current wage as fallback
        return household.wage
    end
    
    return nothing
end

#==============================================================================#
# Condition Evaluation
#==============================================================================#

"""
    evaluate_condition(cond::RuleCondition, ctx::EntityContext) -> Bool

Evaluate a single condition against an entity context.
Returns true if the condition is satisfied.
"""
function evaluate_condition(cond::RuleCondition, ctx::EntityContext)::Bool
    # Get the field value
    field_value = get_field(ctx, cond.field)
    
    if field_value === nothing
        return false  # Can't evaluate if field doesn't exist
    end
    
    # Get the comparison value (could be a number or expression)
    compare_value = resolve_value(cond.value, ctx)
    
    if compare_value === nothing
        return false
    end
    
    # Apply the operator
    return apply_operator(cond.operator, field_value, compare_value)
end

"""
    resolve_value(value, ctx::EntityContext) -> Any

Resolve a value that might be a literal or an expression string.
Phase 2.5: Now uses the full expression parser for string values.
"""
function resolve_value(value, ctx::EntityContext)
    # If it's already a number, return it
    if value isa Number
        return value
    end
    
    # If it's a boolean, return it (convert to 0/1 for comparisons)
    if value isa Bool
        return value ? 1.0 : 0.0
    end
    
    # If it's a string, use the expression parser
    if value isa String
        try
            # Build expression context from entity fields
            expr_ctx = build_expression_context(ctx)
            return evaluate(value, expr_ctx)
        catch e
            @warn "Failed to evaluate expression '$value': $e"
            return nothing
        end
    end
    
    return value
end

"""
    build_expression_context(ctx::EntityContext) -> ExpressionContext

Convert an EntityContext to an ExpressionContext for expression evaluation.
"""
function build_expression_context(ctx::EntityContext)::ExpressionContext
    fields = Dict{String, Float64}()
    entity = ctx.entity
    
    # Copy globals
    for (k, v) in ctx.globals
        if v isa Number
            fields[k] = Float64(v)
        elseif v isa Bool
            fields[k] = v ? 1.0 : 0.0
        end
    end
    
    # Extract fields from entity
    for fname in fieldnames(typeof(entity))
        val = getfield(entity, fname)
        if val isa Number
            fields[string(fname)] = Float64(val)
        elseif val isa Bool
            fields[string(fname)] = val ? 1.0 : 0.0
        end
    end
    
    # Add computed fields based on entity type
    if ctx.entity_type == :firm
        add_firm_computed_fields!(fields, entity)
    elseif ctx.entity_type == :household
        add_household_computed_fields!(fields, entity)
    end
    
    return ExpressionContext(fields)
end

"""
Add computed fields for firms to the expression context.
"""
function add_firm_computed_fields!(fields::Dict{String, Float64}, firm)
    # Employee count
    if hasproperty(firm, :employees)
        fields["employee_count"] = Float64(length(firm.employees))
    end
    
    # Labor gap
    if hasproperty(firm, :expected_demand) && hasproperty(firm, :productivity) && hasproperty(firm, :employees)
        target = firm.expected_demand / max(firm.productivity, 0.01)
        fields["labor_gap"] = target - length(firm.employees)
    end
    
    # Inventory months
    if hasproperty(firm, :inventory) && hasproperty(firm, :sales_history) && hasproperty(firm, :expected_demand)
        avg_sales = !isempty(firm.sales_history) ? 
            sum(firm.sales_history) / length(firm.sales_history) : 
            max(firm.expected_demand, 1.0)
        fields["inventory_months"] = firm.inventory / max(avg_sales, 0.01)
    end
    
    # Wage bill
    if hasproperty(firm, :employees) && hasproperty(firm, :wage_offer)
        fields["wage_bill"] = length(firm.employees) * firm.wage_offer
    end
    
    # Target price
    if hasproperty(firm, :wage_offer) && hasproperty(firm, :productivity) && hasproperty(firm, :markup)
        marginal_cost = firm.wage_offer / max(firm.productivity, 0.01)
        fields["target_price"] = marginal_cost * (1 + firm.markup)
        fields["unit_cost"] = marginal_cost
    end
end

"""
Add computed fields for households to the expression context.
"""
function add_household_computed_fields!(fields::Dict{String, Float64}, household)
    # Previous wage (fallback to current wage)
    if hasproperty(household, :wage)
        fields["previous_wage"] = household.wage
    end
end

"""
    apply_operator(op::Symbol, left, right) -> Bool

Apply a comparison operator to two values.
"""
function apply_operator(op::Symbol, left, right)::Bool
    if op == :gt
        return left > right
    elseif op == :gte
        return left >= right
    elseif op == :lt
        return left < right
    elseif op == :lte
        return left <= right
    elseif op == :eq
        return left == right
    elseif op == :neq
        return left != right
    else
        @warn "Unknown operator: $op"
        return false
    end
end

"""
    evaluate_conditions(conditions::Vector{RuleCondition}, ctx::EntityContext) -> Bool

Evaluate all conditions (AND logic). All must be true.
"""
function evaluate_conditions(conditions::Vector{RuleCondition}, ctx::EntityContext)::Bool
    # Empty conditions = always fires
    if isempty(conditions)
        return true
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
    execute_action(action::RuleAction, ctx::EntityContext) -> Bool

Execute a single action on an entity.
Returns true if successful.
"""
function execute_action(action::RuleAction, ctx::EntityContext)::Bool
    # Get current value of target field
    current_value = get_field(ctx, action.target)
    
    # Resolve the action value
    action_value = resolve_value(action.value, ctx)
    
    if action_value === nothing
        @warn "Could not resolve action value: $(action.value)"
        return false
    end
    
    # Calculate new value based on operation
    new_value = apply_operation(action.operation, current_value, action_value)
    
    # Set the new value
    return set_field!(ctx, action.target, new_value)
end

"""
    apply_operation(op::Symbol, current, value) -> Any

Apply an operation to compute a new value.
"""
function apply_operation(op::Symbol, current, value)
    if op == :set
        return value
    elseif op == :multiply
        return current * value
    elseif op == :add
        return current + value
    elseif op == :subtract
        return current - value
    else
        @warn "Unknown operation: $op, defaulting to set"
        return value
    end
end

"""
    execute_actions(actions::Vector{RuleAction}, ctx::EntityContext) -> Int

Execute all actions on an entity.
Returns count of successful actions.
"""
function execute_actions(actions::Vector{RuleAction}, ctx::EntityContext)::Int
    success_count = 0
    
    for action in actions
        if execute_action(action, ctx)
            success_count += 1
        end
    end
    
    return success_count
end

#==============================================================================#
# Rule Execution
#==============================================================================#

"""
    execute_rule(rule::Rule, ctx::EntityContext) -> Bool

Execute a single rule on an entity.
Returns true if the rule fired (conditions met and actions executed).
"""
function execute_rule(rule::Rule, ctx::EntityContext)::Bool
    # Skip disabled rules
    if !rule.enabled
        return false
    end
    
    # Check if rule applies to this entity type
    if rule.applies_to != ctx.entity_type
        return false
    end
    
    # Evaluate conditions
    if !evaluate_conditions(rule.conditions, ctx)
        return false
    end
    
    # Execute actions
    execute_actions(rule.actions, ctx)
    
    return true
end

#==============================================================================#
# Phase Runner
#==============================================================================#

"""
    RuleExecutionStats

Statistics from running rules for a phase.
"""
struct RuleExecutionStats
    phase::Symbol
    rules_checked::Int
    rules_fired::Int
    entities_processed::Int
    actions_executed::Int
end

"""
    run_rules_for_phase(
        rules::Vector{Rule},
        phase::Symbol,
        entities::Dict{Symbol, Vector},
        globals::Dict{String, Any} = Dict{String, Any}()
    ) -> RuleExecutionStats

Run all rules for a given phase across all applicable entities.

# Arguments
- `rules`: All loaded rules (will be filtered by phase)
- `phase`: The phase to run (:morning, :midday, :afternoon, :evening)
- `entities`: Dict mapping entity type to vector of entities
  e.g., Dict(:household => households, :firm => firms)
- `globals`: Global values available to all rules

# Returns
`RuleExecutionStats` with execution counts.

# Example
```julia
rules = load_rules("config/rules.yaml")
entities = Dict(
    :household => economy.households,
    :firm => filter(f -> f.is_active, economy.firms)
)
stats = run_rules_for_phase(rules, :morning, entities)
```
"""
function run_rules_for_phase(
    rules::Vector{Rule},
    phase::Symbol,
    entities::Dict{Symbol, Vector},
    globals::Dict{String, Any} = Dict{String, Any}()
)::RuleExecutionStats
    
    # Filter rules for this phase (already sorted by priority from parser)
    phase_rules = filter(r -> r.phase == phase && r.enabled, rules)
    
    rules_checked = 0
    rules_fired = 0
    entities_processed = 0
    actions_executed = 0
    
    # For each rule in priority order
    for rule in phase_rules
        entity_type = rule.applies_to
        
        # Get entities of this type
        if !haskey(entities, entity_type)
            continue
        end
        
        entity_list = entities[entity_type]
        
        # Run rule on each entity
        for entity in entity_list
            rules_checked += 1
            ctx = EntityContext(entity, entity_type, globals)
            
            if evaluate_conditions(rule.conditions, ctx)
                rules_fired += 1
                n_actions = execute_actions(rule.actions, ctx)
                actions_executed += n_actions
            end
            
            entities_processed += 1
        end
    end
    
    return RuleExecutionStats(
        phase,
        rules_checked,
        rules_fired,
        entities_processed,
        actions_executed
    )
end

"""
    run_all_phases(
        rules::Vector{Rule},
        entities::Dict{Symbol, Vector},
        globals::Dict{String, Any} = Dict{String, Any}()
    ) -> Dict{Symbol, RuleExecutionStats}

Run all phases in order: morning → midday → afternoon → evening.
Returns stats for each phase.
"""
function run_all_phases(
    rules::Vector{Rule},
    entities::Dict{Symbol, Vector},
    globals::Dict{String, Any} = Dict{String, Any}()
)::Dict{Symbol, RuleExecutionStats}
    
    phases = [:morning, :midday, :afternoon, :evening]
    stats = Dict{Symbol, RuleExecutionStats}()
    
    for phase in phases
        stats[phase] = run_rules_for_phase(rules, phase, entities, globals)
    end
    
    return stats
end

#==============================================================================#
# Debug/Tracing
#==============================================================================#

"""
    trace_rule(rule::Rule, ctx::EntityContext; verbose::Bool = true) -> NamedTuple

Trace rule execution for debugging.
Returns detailed info about condition evaluation and action execution.
"""
function trace_rule(rule::Rule, ctx::EntityContext; verbose::Bool = true)
    condition_results = []
    
    for cond in rule.conditions
        field_val = get_field(ctx, cond.field)
        compare_val = resolve_value(cond.value, ctx)
        result = evaluate_condition(cond, ctx)
        
        push!(condition_results, (
            field = cond.field,
            operator = cond.operator,
            expected = cond.value,
            actual_field = field_val,
            actual_compare = compare_val,
            passed = result
        ))
        
        if verbose
            status = result ? "✓" : "✗"
            println("  $status $(cond.field) $(cond.operator) $(cond.value)")
            println("    actual: $field_val $(cond.operator) $compare_val = $result")
        end
    end
    
    all_passed = all(r -> r.passed, condition_results)
    
    if verbose
        if all_passed
            println("  → Rule FIRES")
        else
            println("  → Rule does not fire")
        end
    end
    
    return (
        rule_name = rule.name,
        conditions = condition_results,
        would_fire = all_passed
    )
end

end # module
