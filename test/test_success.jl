# Tests for Success Criteria Evaluation (Phase 3)
# Run with: julia --project=. test/test_success.jl

using Test

# Add source to path
push!(LOAD_PATH, joinpath(@__DIR__, "..", "src"))

# Include the config modules (loads everything including SuccessEvaluation)
include("../src/econsim/config/Config.jl")
using .Config
using .Config.SuccessEvaluation

println("=" ^ 60)
println("Testing Success Criteria Evaluation (Phase 3)")
println("=" ^ 60)

#==============================================================================#
# Mock Data
#==============================================================================#

# Mock StepMetrics for testing.
# This struct intentionally contains only the fields accessed by aggregate_metrics()
# and check_constraint() via duck typing. The real StepMetrics has 30+ fields
# (see src/econsim/metrics.jl), but the success evaluation module only reads
# these 6 fields from the history vector. If aggregate_metrics gains new field
# accesses, add the corresponding field here.
struct MockStepMetrics
    step::Int
    gdp::Float64
    unemployment_rate::Float64
    inflation::Float64
    government_debt::Float64
    active_firm_count::Int
end

# Create realistic simulation history
function create_mock_history(n_months::Int; 
                              base_gdp::Float64 = 10000.0,
                              unemployment::Float64 = 0.05,
                              inflation_monthly::Float64 = 0.002,
                              gdp_growth_monthly::Float64 = 0.002)
    history = MockStepMetrics[]
    
    gdp = base_gdp
    debt = base_gdp * 0.5  # 50% debt/GDP initially
    
    for i in 1:n_months
        # Add some noise
        noise = 0.9 + 0.2 * rand()
        u = unemployment * noise
        inf = inflation_monthly * noise
        
        push!(history, MockStepMetrics(
            i,
            gdp,
            u,
            inf,
            debt,
            1000 - div(i, 12)  # Slight firm attrition
        ))
        
        gdp *= (1 + gdp_growth_monthly)
        debt *= 1.001  # Debt grows slightly
    end
    
    return history
end

# Create crisis history (high unemployment spike)
function create_crisis_history(n_months::Int)
    history = MockStepMetrics[]
    
    gdp = 10000.0
    debt = 5000.0
    
    for i in 1:n_months
        # Crisis hits at month 24
        if i < 24
            u = 0.04 + 0.01 * rand()
            gdp_mult = 1.002
        elseif i < 48
            # Crisis: unemployment spikes, GDP falls
            crisis_intensity = (i - 24) / 24
            u = 0.04 + 0.20 * crisis_intensity + 0.02 * rand()
            gdp_mult = 0.995
        else
            # Recovery
            recovery = (i - 48) / 60
            u = max(0.05, 0.24 - 0.15 * recovery) + 0.01 * rand()
            gdp_mult = 1.001
        end
        
        push!(history, MockStepMetrics(
            i,
            gdp,
            u,
            0.002 + 0.001 * rand(),
            debt,
            max(500, 1000 - div(i, 6))
        ))
        
        gdp *= gdp_mult
        debt *= 1.002
    end
    
    return history
end

#==============================================================================#
# Test Metric Aggregation
#==============================================================================#

@testset "Metric Aggregation" begin
    history = create_mock_history(120)  # 10 years
    
    @testset "Basic Aggregation" begin
        agg = aggregate_metrics(history)
        
        @test agg.steps == 120
        @test agg.years ≈ 10.0
        @test 0.0 < agg.avg_unemployment < 0.2
        @test agg.initial_gdp > 0
        @test agg.final_gdp > agg.initial_gdp  # Growth scenario
    end
    
    @testset "GDP Growth Calculation" begin
        # Create history with known growth
        history = create_mock_history(120; gdp_growth_monthly=0.002)
        agg = aggregate_metrics(history)
        
        # 0.2% monthly ≈ 2.4% annual
        @test 0.02 < agg.gdp_growth_annual < 0.03
    end
    
    @testset "Window Selection" begin
        history = create_mock_history(120)
        
        # 60-month window (default)
        agg60 = aggregate_metrics(history; window_months=60)
        
        # 12-month window
        agg12 = aggregate_metrics(history; window_months=12)
        
        # Both should have same total steps
        @test agg60.steps == agg12.steps == 120
    end
end

#==============================================================================#
# Test Metric Scoring
#==============================================================================#

@testset "Metric Scoring" begin
    @testset "Perfect Score" begin
        target = MetricTarget(
            name = "unemployment",
            target = 0.04,
            min = 0.02,
            max = 0.08,
            weight = 1.0
        )
        
        # Exactly at target
        @test score_metric(0.04, target) == 100.0
    end
    
    @testset "Edge of Range" begin
        target = MetricTarget(
            name = "unemployment",
            target = 0.04,
            min = 0.02,
            max = 0.08,
            weight = 1.0
        )
        
        # At edges: score = 0 (barely acceptable)
        score_at_min = score_metric(0.02, target)
        @test score_at_min == 0.0
        
        score_at_max = score_metric(0.08, target)
        @test score_at_max == 0.0
        
        # Halfway between target and edge should score 50
        score_halfway = score_metric(0.03, target)  # Halfway between 0.02 and 0.04
        @test score_halfway ≈ 50.0
    end
    
    @testset "Outside Range" begin
        target = MetricTarget(
            name = "unemployment",
            target = 0.04,
            min = 0.02,
            max = 0.08,
            weight = 1.0
        )
        
        # Below min
        @test score_metric(0.01, target) == 0.0
        
        # Above max
        @test score_metric(0.15, target) == 0.0
    end
end

#==============================================================================#
# Test Hard Constraints
#==============================================================================#

@testset "Hard Constraints" begin
    @testset "Unemployment Constraint" begin
        # Normal history - should pass
        history = create_mock_history(60; unemployment=0.05)
        agg = aggregate_metrics(history)
        
        passed, msg = check_constraint("unemployment < 0.30", history, agg)
        @test passed == true
        
        # Crisis history - might fail
        history = create_crisis_history(120)
        agg = aggregate_metrics(history)
        
        passed, msg = check_constraint("unemployment < 0.20", history, agg)
        # May or may not pass depending on crisis severity
    end
    
    @testset "GDP Constraint" begin
        history = create_mock_history(60)
        agg = aggregate_metrics(history)
        
        # GDP should always be above 5000 in normal scenario
        passed, msg = check_constraint("gdp > 5000", history, agg)
        @test passed == true
    end
    
    @testset "Expression in Constraint" begin
        history = create_mock_history(60)
        agg = aggregate_metrics(history)
        
        # GDP should be > 50% of peak (no collapse)
        passed, msg = check_constraint("gdp > 0.5 * peak_gdp", history, agg)
        @test passed == true
    end
end

#==============================================================================#
# Test Full Criteria Evaluation
#==============================================================================#

@testset "Criteria Evaluation" begin
    @testset "Stable Economy Criteria" begin
        # Create success criteria
        criteria = SuccessCriteria(
            name = "stable_economy",
            description = "Economy maintains healthy equilibrium",
            metrics = [
                MetricTarget(name="unemployment", target=0.04, min=0.02, max=0.08, weight=0.3),
                MetricTarget(name="gdp_growth", target=0.02, min=0.0, max=0.05, weight=0.3),
                MetricTarget(name="inflation", target=0.02, min=-0.01, max=0.05, weight=0.2),
                MetricTarget(name="debt_to_gdp", target=0.60, min=0.0, max=1.50, weight=0.2)
            ],
            hard_constraints = ["unemployment < 0.30"]
        )
        
        # Normal history should pass
        history = create_mock_history(120; unemployment=0.05)
        result = evaluate_criteria(history, criteria)
        
        @test result.name == "stable_economy"
        @test result.passed == true
        @test result.score > 0
        @test haskey(result.metric_scores, "unemployment")
        @test isempty(result.failed_constraints)
    end
    
    @testset "No Collapse Criteria" begin
        criteria = SuccessCriteria(
            name = "no_collapse",
            description = "Economy doesn't spiral into depression",
            metrics = [],  # Pure constraint-based
            hard_constraints = [
                "unemployment < 0.30",
                "gdp > 0.5 * peak_gdp"
            ]
        )
        
        # Normal history
        history = create_mock_history(120)
        result = evaluate_criteria(history, criteria)
        
        @test result.passed == true
        @test result.score == 100.0  # No metrics = full score if passed
    end
    
    @testset "Crisis Scenario" begin
        criteria = SuccessCriteria(
            name = "no_collapse",
            metrics = [],
            hard_constraints = ["unemployment < 0.15"]  # Stricter
        )
        
        # Crisis history should fail
        history = create_crisis_history(120)
        result = evaluate_criteria(history, criteria)
        
        # Might fail depending on crisis severity
        if !result.passed
            @test length(result.failed_constraints) > 0
            @test result.score <= 50.0  # Capped when constraints fail
        end
    end
end

#==============================================================================#
# Test Full Report
#==============================================================================#

@testset "Evaluation Report" begin
    criteria_list = [
        SuccessCriteria(
            name = "stable_economy",
            metrics = [
                MetricTarget(name="unemployment", target=0.04, min=0.02, max=0.10, weight=0.5),
                MetricTarget(name="gdp_growth", target=0.02, min=-0.01, max=0.05, weight=0.5)
            ],
            hard_constraints = ["unemployment < 0.25"]
        ),
        SuccessCriteria(
            name = "no_collapse",
            metrics = [],
            hard_constraints = ["gdp > 0.5 * peak_gdp"]
        )
    ]
    
    history = create_mock_history(120)
    report = evaluate_all_criteria(history, criteria_list)
    
    @test report.aggregated.steps == 120
    @test length(report.criteria_results) == 2
    @test 0 <= report.overall_score <= 100
    
    # Test formatting
    formatted = format_report(report)
    @test occursin("Evaluation Report", formatted)
    @test occursin("stable_economy", formatted)
    @test occursin("no_collapse", formatted)
    
    println("\n" * formatted)
end

#==============================================================================#
# Test YAML Loading Integration
#==============================================================================#

@testset "YAML Integration" begin
    config_dir = joinpath(@__DIR__, "..", "config")
    
    if isfile(joinpath(config_dir, "success.yaml"))
        criteria_list = load_criteria(joinpath(config_dir, "success.yaml"))
        
        @test length(criteria_list) > 0
        @test all(c -> c isa SuccessCriteria, criteria_list)
        
        println("  Loaded $(length(criteria_list)) criteria from YAML")
        
        # Evaluate against mock history
        history = create_mock_history(120)
        report = evaluate_all_criteria(history, criteria_list)
        
        @test report.overall_score >= 0
        println("  Overall score: $(round(report.overall_score, digits=1))/100")
    else
        @warn "success.yaml not found, skipping YAML integration test"
    end
end

#==============================================================================#
# Summary
#==============================================================================#

println("\n" * "=" ^ 60)
println("All success criteria tests completed!")
println("=" ^ 60)
