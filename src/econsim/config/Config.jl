# CrashLab Declarative Configuration System
# 
# This module provides a declarative way to define economic model rules,
# scenarios, and success criteria using YAML configuration files.
#
# Usage:
#   using .Config
#   sim = load_simulation_config("config/")
#   # Rules are now available for use in simulation
#
# See docs/DECLARATIVE_MODEL_DESIGN.md for full documentation.

module Config

# Schema definitions (must come first)
include("schema.jl")
using .ConfigSchema
export RuleCondition, RuleAction, Rule
export PropertyDef, EntityDef
export MetricTarget, SuccessCriteria
export Shock, Policy, Scenario
export ModelConfig

# YAML parser
include("parser.jl")
using .ConfigParser
export load_rules, load_entities, load_criteria, load_scenarios, load_config

# Expression parser (Phase 2.5) - must come before rule_engine
include("expressions.jl")
using .Expressions
export parse_expression, evaluate_expression, ExpressionContext
export Expr, NumberLiteral, FieldRef, BinaryOp, UnaryOp, FunctionCall
export evaluate  # convenience function

# Rule engine (uses expressions)
include("rule_engine.jl")
using .RuleEngine
export evaluate_condition, execute_action, run_rules_for_phase, run_all_phases
export execute_rule, evaluate_conditions, execute_actions
export EntityContext, get_field, set_field!, trace_rule
export RuleExecutionStats

# Integration layer
include("integration.jl")
using .RuleIntegration
export RuleEnabledSimulation, load_simulation_config
export run_step_with_rules!, run_phase_rules!
export build_entity_dict, build_globals

# Success criteria evaluation (Phase 3)
include("success.jl")
using .SuccessEvaluation
export evaluate_criteria, evaluate_all_criteria, aggregate_metrics, score_metric
export CriteriaResult, AggregatedMetrics, EvaluationReport
export format_result, format_report, check_constraint, get_metric_value

# Scenario runner (Phase 4)
include("scenarios.jl")
using .ScenarioRunner
export create_runner, apply_scenario_step!, reset_runner!
export apply_shock!, apply_policy!, parse_param
export ScenarioState, ShockState, PolicyState, calculate_intensity

# Experiment runner (Phase 5)
include("runner.jl")
using .ExperimentRunner
export run_experiment, run_single_scenario
export ExperimentConfig, ExperimentResult, ScenarioResult
export format_results_table, format_results_markdown, save_results_json

end # module
