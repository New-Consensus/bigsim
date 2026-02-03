# Tests for Expression Parser (Phase 2.5)
# Run with: julia --project=. test/test_expressions.jl

using Test

# Add source to path
push!(LOAD_PATH, joinpath(@__DIR__, "..", "src"))

# Include the expressions module
include("../src/econsim/config/expressions.jl")
using .Expressions

println("=" ^ 60)
println("Testing Expression Parser (Phase 2.5)")
println("=" ^ 60)

#==============================================================================#
# Test Parsing
#==============================================================================#

@testset "Parsing" begin
    @testset "Numbers" begin
        expr = parse_expression("42")
        @test expr isa NumberLiteral
        @test expr.value == 42.0
        
        expr = parse_expression("3.14")
        @test expr isa NumberLiteral
        @test expr.value ≈ 3.14
        
        expr = parse_expression("0.5")
        @test expr isa NumberLiteral
        @test expr.value == 0.5
    end
    
    @testset "Field References" begin
        expr = parse_expression("income")
        @test expr isa FieldRef
        @test expr.name == "income"
        
        expr = parse_expression("wage_offer")
        @test expr isa FieldRef
        @test expr.name == "wage_offer"
    end
    
    @testset "Binary Operations" begin
        expr = parse_expression("a + b")
        @test expr isa BinaryOp
        @test expr.op == :add
        @test expr.left isa FieldRef
        @test expr.right isa FieldRef
        
        expr = parse_expression("x * y")
        @test expr isa BinaryOp
        @test expr.op == :mul
        
        expr = parse_expression("10 / 2")
        @test expr isa BinaryOp
        @test expr.op == :div
        
        expr = parse_expression("5 - 3")
        @test expr isa BinaryOp
        @test expr.op == :sub
    end
    
    @testset "Operator Precedence" begin
        # Multiplication before addition
        expr = parse_expression("a + b * c")
        @test expr isa BinaryOp
        @test expr.op == :add
        @test expr.right isa BinaryOp
        @test expr.right.op == :mul
        
        # Parentheses override precedence
        expr = parse_expression("(a + b) * c")
        @test expr isa BinaryOp
        @test expr.op == :mul
        @test expr.left isa BinaryOp
        @test expr.left.op == :add
    end
    
    @testset "Unary Minus" begin
        expr = parse_expression("-x")
        @test expr isa UnaryOp
        @test expr.op == :neg
        @test expr.operand isa FieldRef
        
        # "-5" gets optimized to NumberLiteral(-5.0) by the fast path
        expr = parse_expression("-5")
        @test expr isa NumberLiteral
        @test expr.value == -5.0
    end
    
    @testset "Function Calls" begin
        expr = parse_expression("min(a, b)")
        @test expr isa FunctionCall
        @test expr.name == "min"
        @test length(expr.args) == 2
        
        expr = parse_expression("abs(x)")
        @test expr isa FunctionCall
        @test expr.name == "abs"
        @test length(expr.args) == 1
        
        expr = parse_expression("clamp(value, 0, 100)")
        @test expr isa FunctionCall
        @test expr.name == "clamp"
        @test length(expr.args) == 3
    end
    
    @testset "Complex Expressions" begin
        expr = parse_expression("mpc * income + 0.02 * wealth")
        @test expr isa BinaryOp
        @test expr.op == :add
        
        expr = parse_expression("min(labor_gap * 0.15, employee_count * 0.15)")
        @test expr isa FunctionCall
        @test length(expr.args) == 2
        @test expr.args[1] isa BinaryOp
        @test expr.args[2] isa BinaryOp
    end
end

#==============================================================================#
# Test Evaluation
#==============================================================================#

@testset "Evaluation" begin
    @testset "Numbers" begin
        ctx = ExpressionContext()
        @test evaluate("42", ctx) == 42.0
        @test evaluate("3.14", ctx) ≈ 3.14
        @test evaluate("-5", ctx) == -5.0
    end
    
    @testset "Field References" begin
        fields = Dict("income" => 100.0, "wealth" => 1000.0, "mpc" => 0.8)
        
        @test evaluate("income", fields) == 100.0
        @test evaluate("wealth", fields) == 1000.0
        @test evaluate("mpc", fields) == 0.8
    end
    
    @testset "Arithmetic" begin
        fields = Dict("a" => 10.0, "b" => 3.0)
        
        @test evaluate("a + b", fields) == 13.0
        @test evaluate("a - b", fields) == 7.0
        @test evaluate("a * b", fields) == 30.0
        @test evaluate("a / b", fields) ≈ 10.0/3.0
    end
    
    @testset "Precedence" begin
        fields = Dict("a" => 2.0, "b" => 3.0, "c" => 4.0)
        
        # 2 + 3 * 4 = 2 + 12 = 14
        @test evaluate("a + b * c", fields) == 14.0
        
        # (2 + 3) * 4 = 5 * 4 = 20
        @test evaluate("(a + b) * c", fields) == 20.0
    end
    
    @testset "Built-in Functions" begin
        fields = Dict("x" => 5.0, "y" => 10.0)
        
        @test evaluate("min(x, y)", fields) == 5.0
        @test evaluate("max(x, y)", fields) == 10.0
        @test evaluate("abs(-10)", fields) == 10.0
        @test evaluate("sqrt(16)", fields) == 4.0
        @test evaluate("clamp(15, 0, 10)", fields) == 10.0
        @test evaluate("clamp(-5, 0, 10)", fields) == 0.0
        @test evaluate("floor(3.7)", fields) == 3.0
        @test evaluate("ceil(3.2)", fields) == 4.0
        @test evaluate("round(3.5)", fields) == 4.0
    end
    
    @testset "Complex Expressions" begin
        # Household consumption formula
        fields = Dict("mpc" => 0.8, "income" => 100.0, "wealth" => 1000.0)
        
        # consumption = mpc * income + 0.02 * wealth
        # = 0.8 * 100 + 0.02 * 1000 = 80 + 20 = 100
        @test evaluate("mpc * income + 0.02 * wealth", fields) == 100.0
    end
    
    @testset "Edge Cases" begin
        fields = Dict{String, Float64}()
        
        # Division by zero returns 0 with warning
        @test evaluate("10 / 0", fields) == 0.0
        
        # Unknown field returns 0 with warning
        @test evaluate("unknown_field", fields) == 0.0
        
        # Empty expression returns 0
        @test evaluate("", fields) == 0.0
        @test evaluate("   ", fields) == 0.0
    end
end

#==============================================================================#
# Test Entity Context
#==============================================================================#

@testset "Entity Context" begin
    # Mock entity
    mutable struct MockEntity
        wealth::Float64
        income::Float64
        mpc::Float64
        employed::Bool
        age::Int
    end
    
    entity = MockEntity(1000.0, 100.0, 0.8, true, 35)
    
    @testset "Field Extraction" begin
        ctx = ExpressionContext(entity)
        
        @test ctx.fields["wealth"] == 1000.0
        @test ctx.fields["income"] == 100.0
        @test ctx.fields["mpc"] == 0.8
        @test ctx.fields["employed"] == 1.0  # Bool converted to Float64
        @test ctx.fields["age"] == 35.0       # Int converted to Float64
    end
    
    @testset "Computed Fields" begin
        computed = Dict("labor_gap" => 5.0, "inventory_months" => 1.5)
        ctx = ExpressionContext(entity, computed)
        
        @test ctx.fields["labor_gap"] == 5.0
        @test ctx.fields["inventory_months"] == 1.5
        # Entity fields still accessible
        @test ctx.fields["wealth"] == 1000.0
    end
    
    @testset "Direct Entity Evaluation" begin
        result = evaluate("wealth * mpc", entity)
        @test result == 800.0
    end
end

#==============================================================================#
# Test Real-World Rules
#==============================================================================#

@testset "Real-World Rule Expressions" begin
    @testset "Household Consumption" begin
        # Rule: consumption = mpc * income + 0.02 * wealth
        fields = Dict(
            "mpc" => 0.75,
            "income" => 2000.0,
            "wealth" => 50000.0
        )
        
        result = evaluate("mpc * income + 0.02 * wealth", fields)
        @test result == 0.75 * 2000 + 0.02 * 50000  # 1500 + 1000 = 2500
    end
    
    @testset "Firm Hiring" begin
        # Rule: hire_count = min(labor_gap * 0.15, employee_count * 0.15)
        fields = Dict(
            "labor_gap" => 20.0,
            "employee_count" => 100.0
        )
        
        result = evaluate("min(labor_gap * 0.15, employee_count * 0.15)", fields)
        @test result == min(20 * 0.15, 100 * 0.15)  # min(3, 15) = 3
    end
    
    @testset "Price Adjustment" begin
        # Rule: price = price + 0.03 * (target_price - price)
        fields = Dict(
            "price" => 10.0,
            "target_price" => 12.0
        )
        
        result = evaluate("price + 0.03 * (target_price - price)", fields)
        @test result ≈ 10.0 + 0.03 * (12.0 - 10.0)  # 10 + 0.06 = 10.06
    end
    
    @testset "Markup Clamping" begin
        # Rule: markup = clamp(markup * 1.02, 0.05, 0.50)
        fields_low = Dict("markup" => 0.04)
        fields_mid = Dict("markup" => 0.20)
        fields_high = Dict("markup" => 0.50)
        
        @test evaluate("clamp(markup * 1.02, 0.05, 0.50)", fields_low) == 0.05
        @test evaluate("clamp(markup * 1.02, 0.05, 0.50)", fields_mid) ≈ 0.204
        @test evaluate("clamp(markup * 1.02, 0.05, 0.50)", fields_high) == 0.50
    end
    
    @testset "Unemployment Benefits" begin
        # Rule: benefit = previous_wage * 0.50
        fields = Dict("previous_wage" => 3000.0)
        
        result = evaluate("previous_wage * 0.50", fields)
        @test result == 1500.0
    end
end

#==============================================================================#
# Summary
#==============================================================================#

println("\n" * "=" ^ 60)
println("All expression tests completed!")
println("=" ^ 60)
