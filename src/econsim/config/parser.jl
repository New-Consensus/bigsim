# YAML configuration parser for declarative model definitions
# Part of Phase 1: Config Parser implementation

module ConfigParser

using YAML
using ..ConfigSchema

#==============================================================================#
# Operator Mapping
#==============================================================================#

const OPERATOR_MAP = Dict(
    ">" => :gt,
    ">=" => :gte,
    "<" => :lt,
    "<=" => :lte,
    "==" => :eq,
    "=" => :eq,
    "!=" => :neq,
    "gt" => :gt,
    "gte" => :gte,
    "lt" => :lt,
    "lte" => :lte,
    "eq" => :eq,
    "neq" => :neq,
)

const ACTION_OP_MAP = Dict(
    "set" => :set,
    "=" => :set,
    "multiply" => :multiply,
    "*" => :multiply,
    "*=" => :multiply,
    "add" => :add,
    "+" => :add,
    "+=" => :add,
    "subtract" => :subtract,
    "-" => :subtract,
    "-=" => :subtract,
)

#==============================================================================#
# Rule Parsing
#==============================================================================#

"""
    parse_condition(cond::Dict) -> RuleCondition

Parse a YAML condition dictionary into a RuleCondition struct.
"""
function parse_condition(cond::Dict)::RuleCondition
    field = get(cond, "field", "")
    op_str = string(get(cond, "operator", "=="))
    operator = get(OPERATOR_MAP, op_str, :eq)
    value = get(cond, "value", 0)
    
    RuleCondition(
        field = field,
        operator = operator,
        value = value
    )
end

"""
    parse_action(act::Dict) -> RuleAction

Parse a YAML action dictionary into a RuleAction struct.
"""
function parse_action(act::Dict)::RuleAction
    target = get(act, "target", "")
    op_str = string(get(act, "operation", "set"))
    operation = get(ACTION_OP_MAP, op_str, :set)
    value = get(act, "value", 0)
    
    RuleAction(
        target = target,
        operation = operation,
        value = value
    )
end

"""
    parse_rule(name::String, rule::Dict) -> Rule

Parse a YAML rule dictionary into a Rule struct.
"""
function parse_rule(name::String, rule::Dict)::Rule
    conditions = RuleCondition[]
    if haskey(rule, "conditions")
        for cond in rule["conditions"]
            push!(conditions, parse_condition(cond))
        end
    end
    
    actions = RuleAction[]
    if haskey(rule, "actions")
        for act in rule["actions"]
            push!(actions, parse_action(act))
        end
    elseif haskey(rule, "action")
        # Single action shorthand
        push!(actions, parse_action(rule["action"]))
    end
    
    Rule(
        name = name,
        description = get(rule, "description", ""),
        phase = Symbol(get(rule, "phase", "evening")),
        applies_to = Symbol(get(rule, "applies_to", "household")),
        conditions = conditions,
        actions = actions,
        priority = get(rule, "priority", 100),
        enabled = get(rule, "enabled", true)
    )
end

"""
    load_rules(path::String) -> Vector{Rule}

Load rules from a YAML file.
"""
function load_rules(path::String)::Vector{Rule}
    if !isfile(path)
        @warn "Rules file not found: $path"
        return Rule[]
    end
    
    data = YAML.load_file(path)
    rules = Rule[]
    
    if haskey(data, "rules")
        for (name, rule) in data["rules"]
            push!(rules, parse_rule(string(name), rule))
        end
    end
    
    # Sort by phase and priority
    phase_order = Dict(:morning => 1, :midday => 2, :afternoon => 3, :evening => 4)
    sort!(rules, by = r -> (get(phase_order, r.phase, 5), r.priority))
    
    rules
end

#==============================================================================#
# Entity Parsing
#==============================================================================#

"""
    parse_property(name::String, prop::Dict) -> PropertyDef

Parse a YAML property dictionary into a PropertyDef struct.
"""
function parse_property(name::String, prop::Dict)::PropertyDef
    PropertyDef(
        name = name,
        type = Symbol(get(prop, "type", "float")),
        init = get(prop, "init", 0.0),
        min = get(prop, "min", nothing),
        max = get(prop, "max", nothing),
        description = get(prop, "description", "")
    )
end

"""
    parse_entity(name::String, entity::Dict) -> EntityDef

Parse a YAML entity dictionary into an EntityDef struct.
"""
function parse_entity(name::String, entity::Dict)::EntityDef
    properties = PropertyDef[]
    if haskey(entity, "properties")
        for (pname, prop) in entity["properties"]
            push!(properties, parse_property(string(pname), prop))
        end
    end
    
    EntityDef(
        name = name,
        count = get(entity, "count", 1),
        properties = properties
    )
end

"""
    load_entities(path::String) -> Vector{EntityDef}

Load entity definitions from a YAML file.
"""
function load_entities(path::String)::Vector{EntityDef}
    if !isfile(path)
        @warn "Entities file not found: $path"
        return EntityDef[]
    end
    
    data = YAML.load_file(path)
    entities = EntityDef[]
    
    if haskey(data, "entities")
        for (name, entity) in data["entities"]
            push!(entities, parse_entity(string(name), entity))
        end
    end
    
    entities
end

#==============================================================================#
# Success Criteria Parsing
#==============================================================================#

"""
    parse_metric(name::String, metric::Dict) -> MetricTarget

Parse a YAML metric dictionary into a MetricTarget struct.
"""
function parse_metric(name::String, metric::Dict)::MetricTarget
    MetricTarget(
        name = name,
        target = get(metric, "target", 0.0),
        min = get(metric, "min", -Inf),
        max = get(metric, "max", Inf),
        weight = get(metric, "weight", 1.0)
    )
end

"""
    parse_criteria(name::String, criteria::Dict) -> SuccessCriteria

Parse a YAML criteria dictionary into a SuccessCriteria struct.
"""
function parse_criteria(name::String, criteria::Dict)::SuccessCriteria
    metrics = MetricTarget[]
    if haskey(criteria, "metrics")
        for (mname, metric) in criteria["metrics"]
            push!(metrics, parse_metric(string(mname), metric))
        end
    end
    
    constraints = String[]
    if haskey(criteria, "hard_constraints")
        for c in criteria["hard_constraints"]
            push!(constraints, string(c))
        end
    end
    
    SuccessCriteria(
        name = name,
        description = get(criteria, "description", ""),
        metrics = metrics,
        hard_constraints = constraints
    )
end

"""
    load_criteria(path::String) -> Vector{SuccessCriteria}

Load success criteria from a YAML file.
"""
function load_criteria(path::String)::Vector{SuccessCriteria}
    if !isfile(path)
        @warn "Criteria file not found: $path"
        return SuccessCriteria[]
    end
    
    data = YAML.load_file(path)
    criteria = SuccessCriteria[]
    
    if haskey(data, "criteria")
        for (name, crit) in data["criteria"]
            push!(criteria, parse_criteria(string(name), crit))
        end
    end
    
    criteria
end

#==============================================================================#
# Scenario Parsing
#==============================================================================#

"""
    parse_shock(shock::Dict) -> Shock

Parse a YAML shock dictionary into a Shock struct.
"""
function parse_shock(shock::Dict)::Shock
    Shock(
        type = Symbol(get(shock, "type", "demand")),
        start_period = get(shock, "start_period", 1),
        duration = get(shock, "duration", 0),
        magnitude = get(shock, "magnitude", 1.0),
        affected_fraction = get(shock, "affected_fraction", 1.0),
        params = get(shock, "params", Dict{String, Any}())
    )
end

"""
    parse_policy(policy::Dict) -> Policy

Parse a YAML policy dictionary into a Policy struct.
"""
function parse_policy(policy::Dict)::Policy
    Policy(
        type = Symbol(get(policy, "type", "none")),
        start_period = get(policy, "start_period", 1),
        params = get(policy, "params", Dict{String, Any}())
    )
end

"""
    parse_scenario(name::String, scenario::Dict) -> Scenario

Parse a YAML scenario dictionary into a Scenario struct.
"""
function parse_scenario(name::String, scenario::Dict)::Scenario
    shocks = Shock[]
    if haskey(scenario, "shocks")
        for s in scenario["shocks"]
            push!(shocks, parse_shock(s))
        end
    end
    
    policies = Policy[]
    if haskey(scenario, "policies")
        for p in scenario["policies"]
            push!(policies, parse_policy(p))
        end
    end
    
    criteria = String[]
    if haskey(scenario, "success_criteria")
        criteria = [string(c) for c in scenario["success_criteria"]]
    end
    
    Scenario(
        name = name,
        description = get(scenario, "description", ""),
        base_rules = get(scenario, "base_rules", "default"),
        shocks = shocks,
        policies = policies,
        duration_years = get(scenario, "duration_years", 10),
        success_criteria = criteria
    )
end

"""
    load_scenarios(path::String) -> Vector{Scenario}

Load scenarios from a YAML file.
"""
function load_scenarios(path::String)::Vector{Scenario}
    if !isfile(path)
        @warn "Scenarios file not found: $path"
        return Scenario[]
    end
    
    data = YAML.load_file(path)
    scenarios = Scenario[]
    
    if haskey(data, "scenarios")
        for (name, scenario) in data["scenarios"]
            push!(scenarios, parse_scenario(string(name), scenario))
        end
    end
    
    scenarios
end

#==============================================================================#
# Complete Config Loading
#==============================================================================#

"""
    load_config(config_dir::String) -> ModelConfig

Load complete model configuration from a directory.

Expected structure:
- config_dir/model.yaml       - Entity definitions
- config_dir/rules.yaml       - Rule definitions  
- config_dir/scenarios.yaml   - Scenario definitions
- config_dir/scenario_criteria.yaml - Scenario outcome criteria
- config_dir/parameters.yaml  - Global parameters (optional)
"""
function load_config(config_dir::String)::ModelConfig
    entities = load_entities(joinpath(config_dir, "model.yaml"))
    rules = load_rules(joinpath(config_dir, "rules.yaml"))
    scenarios = load_scenarios(joinpath(config_dir, "scenarios.yaml"))
    criteria = load_criteria(joinpath(config_dir, "scenario_criteria.yaml"))
    
    # Load parameters if file exists
    params_path = joinpath(config_dir, "parameters.yaml")
    parameters = if isfile(params_path)
        YAML.load_file(params_path)
    else
        Dict{String, Any}()
    end
    
    ModelConfig(
        entities = entities,
        rules = rules,
        scenarios = scenarios,
        criteria = criteria,
        parameters = parameters
    )
end

export load_rules, load_entities, load_criteria, load_scenarios, load_config

end # module
