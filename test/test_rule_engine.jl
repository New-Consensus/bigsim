# Tests for the Rule Engine (Phase 2)
# Run with: julia --project=. test/test_rule_engine.jl

using Test

# Add source to path
push!(LOAD_PATH, joinpath(@__DIR__, "..", "src"))

# Include the config module
include("../src/econsim/config/Config.jl")
using .Config

println("=" ^ 60)
println("Testing Rule Engine (Phase 2)")
println("=" ^ 60)

#==============================================================================#
# Test Data Structures
#==============================================================================#

# Mock entity structs for testing
mutable struct MockFirm
    id::Int
    price::Float64
    markup::Float64
    wage_offer::Float64
    productivity::Float64
    inventory::Float64
    cash::Float64
    posted_wage::Float64
    employees::Vector{Int}
    expected_demand::Float64
    sales_history::Vector{Float64}
    is_active::Bool
end

mutable struct MockHousehold
    id::Int
    wealth::Float64
    income::Float64
    mpc::Float64
    consumption::Float64
    employed::Bool
    wage::Float64
    months_unemployed::Int
end

# Create test entities
function create_test_firm(; id=1, price=10.0, markup=0.2, wage_offer=5.0, 
                           productivity=2.0, inventory=100.0, cash=500.0,
                           posted_wage=5.0, employees=[1,2,3], 
                           expected_demand=50.0, is_active=true)
    MockFirm(id, price, markup, wage_offer, productivity, inventory, cash,
             posted_wage, employees, expected_demand, [40.0, 50.0, 60.0], is_active)
end

function create_test_household(; id=1, wealth=100.0, income=10.0, mpc=0.8,
                                 consumption=0.0, employed=true, wage=10.0,
                                 months_unemployed=0)
    MockHousehold(id, wealth, income, mpc, consumption, employed, wage, months_unemployed)
end

#==============================================================================#
# Test Condition Evaluation
#==============================================================================#

@testset "Condition Evaluation" begin
    firm = create_test_firm(markup=0.25, inventory=50.0)
    ctx = EntityContext(firm, :firm)
    
    @testset "Basic Comparisons" begin
        # Greater than
        cond_gt = RuleCondition(field="markup", operator=:gt, value=0.2)
        @test evaluate_condition(cond_gt, ctx) == true
        
        cond_gt_fail = RuleCondition(field="markup", operator=:gt, value=0.3)
        @test evaluate_condition(cond_gt_fail, ctx) == false
        
        # Less than
        cond_lt = RuleCondition(field="markup", operator=:lt, value=0.3)
        @test evaluate_condition(cond_lt, ctx) == true
        
        # Equal
        cond_eq = RuleCondition(field="markup", operator=:eq, value=0.25)
        @test evaluate_condition(cond_eq, ctx) == true
        
        # Not equal
        cond_neq = RuleCondition(field="markup", operator=:neq, value=0.2)
        @test evaluate_condition(cond_neq, ctx) == true
    end
    
    @testset "Computed Fields" begin
        # employee_count is computed from employees vector
        cond_emp = RuleCondition(field="employee_count", operator=:eq, value=3)
        @test evaluate_condition(cond_emp, ctx) == true
        
        # inventory_months = inventory / avg_sales = 50 / 50 = 1.0
        cond_inv = RuleCondition(field="inventory_months", operator=:lt, value=1.5)
        @test evaluate_condition(cond_inv, ctx) == true
    end
    
    @testset "Unknown Fields" begin
        # Unknown field should return false (can't evaluate)
        cond_unknown = RuleCondition(field="nonexistent_field", operator=:eq, value=1)
        @test evaluate_condition(cond_unknown, ctx) == false
    end
end

#==============================================================================#
# Test Action Execution
#==============================================================================#

@testset "Action Execution" begin
    @testset "Set Operation" begin
        firm = create_test_firm(markup=0.2)
        ctx = EntityContext(firm, :firm)
        
        action = RuleAction(target="markup", operation=:set, value=0.3)
        @test execute_action(action, ctx) == true
        @test firm.markup == 0.3
    end
    
    @testset "Multiply Operation" begin
        firm = create_test_firm(posted_wage=10.0)
        ctx = EntityContext(firm, :firm)
        
        action = RuleAction(target="posted_wage", operation=:multiply, value=1.05)
        @test execute_action(action, ctx) == true
        @test firm.posted_wage ≈ 10.5
    end
    
    @testset "Add Operation" begin
        household = create_test_household(wealth=100.0)
        ctx = EntityContext(household, :household)
        
        action = RuleAction(target="wealth", operation=:add, value=50.0)
        @test execute_action(action, ctx) == true
        @test household.wealth == 150.0
    end
    
    @testset "Subtract Operation" begin
        household = create_test_household(wealth=100.0)
        ctx = EntityContext(household, :household)
        
        action = RuleAction(target="wealth", operation=:subtract, value=25.0)
        @test execute_action(action, ctx) == true
        @test household.wealth == 75.0
    end
end

#==============================================================================#
# Test Rule Execution
#==============================================================================#

@testset "Rule Execution" begin
    @testset "Rule with Conditions" begin
        firm = create_test_firm(markup=0.15)  # Low markup
        ctx = EntityContext(firm, :firm)
        
        # Rule: if markup < 0.20, set it to 0.20
        rule = Rule(
            name = "floor_markup",
            description = "Ensure minimum markup",
            phase = :morning,
            applies_to = :firm,
            conditions = [RuleCondition(field="markup", operator=:lt, value=0.2)],
            actions = [RuleAction(target="markup", operation=:set, value=0.2)]
        )
        
        @test execute_rule(rule, ctx) == true
        @test firm.markup == 0.2
    end
    
    @testset "Rule Conditions Not Met" begin
        firm = create_test_firm(markup=0.25)  # Already above threshold
        ctx = EntityContext(firm, :firm)
        
        rule = Rule(
            name = "floor_markup",
            phase = :morning,
            applies_to = :firm,
            conditions = [RuleCondition(field="markup", operator=:lt, value=0.2)],
            actions = [RuleAction(target="markup", operation=:set, value=0.2)]
        )
        
        original_markup = firm.markup
        @test execute_rule(rule, ctx) == false
        @test firm.markup == original_markup  # Unchanged
    end
    
    @testset "Disabled Rule" begin
        firm = create_test_firm(markup=0.15)
        ctx = EntityContext(firm, :firm)
        
        rule = Rule(
            name = "disabled_rule",
            phase = :morning,
            applies_to = :firm,
            conditions = [],
            actions = [RuleAction(target="markup", operation=:set, value=0.5)],
            enabled = false
        )
        
        original_markup = firm.markup
        @test execute_rule(rule, ctx) == false
        @test firm.markup == original_markup
    end
    
    @testset "Rule Type Mismatch" begin
        household = create_test_household()
        ctx = EntityContext(household, :household)
        
        # Firm rule should not apply to household
        rule = Rule(
            name = "firm_rule",
            phase = :morning,
            applies_to = :firm,
            conditions = [],
            actions = [RuleAction(target="wealth", operation=:set, value=0.0)]
        )
        
        @test execute_rule(rule, ctx) == false
    end
end

#==============================================================================#
# Test Phase Runner
#==============================================================================#

@testset "Phase Runner" begin
    # Create test entities
    firms = [
        create_test_firm(id=1, inventory=30.0),  # Low inventory
        create_test_firm(id=2, inventory=100.0), # Normal inventory
        create_test_firm(id=3, inventory=200.0)  # High inventory
    ]
    
    # Create rules
    rules = [
        Rule(
            name = "low_inventory_markup",
            description = "Raise markup when inventory low",
            phase = :morning,
            applies_to = :firm,
            priority = 10,
            conditions = [RuleCondition(field="inventory", operator=:lt, value=50.0)],
            actions = [RuleAction(target="markup", operation=:multiply, value=1.05)]
        ),
        Rule(
            name = "high_inventory_markup",
            description = "Lower markup when inventory high",
            phase = :morning,
            applies_to = :firm,
            priority = 11,
            conditions = [RuleCondition(field="inventory", operator=:gt, value=150.0)],
            actions = [RuleAction(target="markup", operation=:multiply, value=0.95)]
        )
    ]
    
    entities = Dict{Symbol, Vector}(
        :firm => firms
    )
    
    # Run morning phase
    stats = run_rules_for_phase(rules, :morning, entities)
    
    @test stats.phase == :morning
    @test stats.rules_checked == 6  # 2 rules × 3 firms
    @test stats.rules_fired == 2    # 1 low inventory, 1 high inventory
    @test stats.entities_processed == 6
    
    # Check markup changes
    @test firms[1].markup ≈ 0.2 * 1.05  # Increased (low inventory)
    @test firms[2].markup == 0.2         # Unchanged (normal)
    @test firms[3].markup ≈ 0.2 * 0.95  # Decreased (high inventory)
end

#==============================================================================#
# Test YAML Loading (if config exists)
#==============================================================================#

@testset "YAML Loading" begin
    config_dir = joinpath(@__DIR__, "..", "config")
    
    if isdir(config_dir)
        @testset "Load Rules" begin
            rules = load_rules(joinpath(config_dir, "rules.yaml"))
            @test length(rules) > 0
            @test all(r -> r isa Rule, rules)
            println("  Loaded $(length(rules)) rules from YAML")
        end
        
        @testset "Load Full Config" begin
            config = load_config(config_dir)
            @test config isa ModelConfig
            println("  Full config loaded successfully")
        end
    else
        @warn "Config directory not found, skipping YAML tests"
    end
end

#==============================================================================#
# Test Rule Tracing (Debug Feature)
#==============================================================================#

@testset "Rule Tracing" begin
    firm = create_test_firm(markup=0.15, inventory=30.0)
    ctx = EntityContext(firm, :firm)
    
    rule = Rule(
        name = "complex_rule",
        phase = :morning,
        applies_to = :firm,
        conditions = [
            RuleCondition(field="markup", operator=:lt, value=0.2),
            RuleCondition(field="inventory", operator=:lt, value=50.0)
        ],
        actions = [RuleAction(target="markup", operation=:set, value=0.25)]
    )
    
    println("\nTracing rule execution:")
    result = trace_rule(rule, ctx)
    
    @test result.rule_name == "complex_rule"
    @test length(result.conditions) == 2
    @test result.would_fire == true
end

#==============================================================================#
# Summary
#==============================================================================#

println("\n" * "=" ^ 60)
println("All tests completed!")
println("=" ^ 60)
