# Schema definitions for declarative model configuration
# Part of Phase 1: Config Parser implementation

module ConfigSchema

using Base: @kwdef

#==============================================================================#
# Rule Schema
#==============================================================================#

"""
    RuleCondition

A single condition in a rule.
Conditions are combined with AND logic within a rule.

# Fields
- `field::String`: The field to check (e.g., "turnover_rate", "inventory_months")
- `operator::Symbol`: Comparison operator (:gt, :gte, :lt, :lte, :eq, :neq)
- `value::Any`: The value to compare against (can be number, string, or expression)
"""
@kwdef struct RuleCondition
    field::String
    operator::Symbol
    value::Any
end

"""
    RuleAction

An action to execute when rule conditions are met.

# Fields
- `target::String`: What to modify (e.g., "posted_wage", "markup")
- `operation::Symbol`: How to modify (:set, :multiply, :add, :subtract)
- `value::Any`: The value or expression to apply
"""
@kwdef struct RuleAction
    target::String
    operation::Symbol = :set
    value::Any
end

"""
    Rule

A declarative rule definition.

# Fields
- `name::String`: Unique identifier for the rule
- `description::String`: Human-readable description
- `phase::Symbol`: When to execute (:morning, :midday, :afternoon, :evening)
- `applies_to::Symbol`: Entity type (:household, :firm, :bank, :government)
- `conditions::Vector{RuleCondition}`: All must be true to fire (AND logic)
- `actions::Vector{RuleAction}`: What to do when conditions are met
- `priority::Int`: Order within phase (lower = earlier, default 100)
- `enabled::Bool`: Whether rule is active
"""
@kwdef struct Rule
    name::String
    description::String = ""
    phase::Symbol = :evening
    applies_to::Symbol
    conditions::Vector{RuleCondition} = RuleCondition[]
    actions::Vector{RuleAction}
    priority::Int = 100
    enabled::Bool = true
end

#==============================================================================#
# Entity Schema
#==============================================================================#

"""
    PropertyDef

Definition of an entity property.

# Fields
- `name::String`: Property name
- `type::Symbol`: Data type (:float, :int, :bool, :string, :reference, :list)
- `init::Any`: Initial value or distribution specification
- `min::Union{Nothing, Float64}`: Minimum allowed value
- `max::Union{Nothing, Float64}`: Maximum allowed value
- `description::String`: Human-readable description
"""
@kwdef struct PropertyDef
    name::String
    type::Symbol = :float
    init::Any = 0.0
    min::Union{Nothing, Float64} = nothing
    max::Union{Nothing, Float64} = nothing
    description::String = ""
end

"""
    EntityDef

Definition of an entity type.

# Fields
- `name::String`: Entity type name (e.g., "household", "firm")
- `count::Int`: Number of instances to create
- `properties::Vector{PropertyDef}`: Properties of this entity
"""
@kwdef struct EntityDef
    name::String
    count::Int = 1
    properties::Vector{PropertyDef} = PropertyDef[]
end

#==============================================================================#
# Success Criteria Schema
#==============================================================================#

"""
    MetricTarget

A target value for a success metric.

# Fields
- `name::String`: Metric name (e.g., "unemployment", "gdp_growth")
- `target::Float64`: Ideal value
- `min::Float64`: Minimum acceptable value
- `max::Float64`: Maximum acceptable value
- `weight::Float64`: Importance weight (0-1)
"""
@kwdef struct MetricTarget
    name::String
    target::Float64
    min::Float64 = -Inf
    max::Float64 = Inf
    weight::Float64 = 1.0
end

"""
    SuccessCriteria

Definition of what constitutes a successful simulation outcome.

# Fields
- `name::String`: Criteria name
- `description::String`: Human-readable description
- `metrics::Vector{MetricTarget}`: Metrics to evaluate
- `hard_constraints::Vector{String}`: Must-pass conditions (expressions)
"""
@kwdef struct SuccessCriteria
    name::String
    description::String = ""
    metrics::Vector{MetricTarget} = MetricTarget[]
    hard_constraints::Vector{String} = String[]
end

#==============================================================================#
# Scenario Schema
#==============================================================================#

"""
    Shock

A shock to apply during simulation.

# Fields
- `type::Symbol`: Shock type (:productivity, :demand, :labor_supply, etc.)
- `start_period::Int`: When shock begins (in months)
- `duration::Int`: How long shock lasts (in months, 0 = permanent)
- `magnitude::Float64`: Shock intensity
- `affected_fraction::Float64`: Fraction of entities affected (0-1)
- `params::Dict{String, Any}`: Additional shock-specific parameters
"""
@kwdef struct Shock
    type::Symbol
    start_period::Int = 1
    duration::Int = 0
    magnitude::Float64 = 1.0
    affected_fraction::Float64 = 1.0
    params::Dict{String, Any} = Dict{String, Any}()
end

"""
    Policy

A policy intervention to apply.

# Fields
- `type::Symbol`: Policy type (:ubi, :job_guarantee, :tax_change, etc.)
- `start_period::Int`: When policy begins
- `params::Dict{String, Any}`: Policy-specific parameters
"""
@kwdef struct Policy
    type::Symbol
    start_period::Int = 1
    params::Dict{String, Any} = Dict{String, Any}()
end

"""
    Scenario

A complete scenario definition.

# Fields
- `name::String`: Scenario identifier
- `description::String`: Human-readable description
- `base_rules::String`: Path to base rules file (or "default")
- `shocks::Vector{Shock}`: Shocks to apply
- `policies::Vector{Policy}`: Policies to implement
- `duration_years::Int`: How long to run (in years)
- `success_criteria::Vector{String}`: Names of criteria to evaluate
"""
@kwdef struct Scenario
    name::String
    description::String = ""
    base_rules::String = "default"
    shocks::Vector{Shock} = Shock[]
    policies::Vector{Policy} = Policy[]
    duration_years::Int = 10
    success_criteria::Vector{String} = ["stable_economy"]
end

#==============================================================================#
# Complete Config
#==============================================================================#

"""
    ModelConfig

Complete model configuration combining all schemas.

# Fields
- `entities::Vector{EntityDef}`: Entity definitions
- `rules::Vector{Rule}`: Rule definitions
- `scenarios::Vector{Scenario}`: Scenario definitions
- `criteria::Vector{SuccessCriteria}`: Success criteria definitions
- `parameters::Dict{String, Any}`: Global parameters
"""
@kwdef struct ModelConfig
    entities::Vector{EntityDef} = EntityDef[]
    rules::Vector{Rule} = Rule[]
    scenarios::Vector{Scenario} = Scenario[]
    criteria::Vector{SuccessCriteria} = SuccessCriteria[]
    parameters::Dict{String, Any} = Dict{String, Any}()
end

export RuleCondition, RuleAction, Rule
export PropertyDef, EntityDef
export MetricTarget, SuccessCriteria
export Shock, Policy, Scenario
export ModelConfig

end # module
