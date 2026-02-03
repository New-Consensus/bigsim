# Tests for Experiment Runner (Phase 5)
# Run with: julia --project=. test/test_runner.jl

using Test

# Add source to path
push!(LOAD_PATH, joinpath(@__DIR__, "..", "src"))

# Include the config modules
include("../src/econsim/config/Config.jl")
using .Config
using .Config.ExperimentRunner

println("=" ^ 60)
println("Testing Experiment Runner (Phase 5)")
println("=" ^ 60)

#==============================================================================#
# Test Configuration
#==============================================================================#

@testset "ExperimentConfig" begin
    @testset "Default Config" begin
        config = ExperimentConfig()
        
        @test config.n_runs == 1
        @test config.n_months == 120
        @test config.verbose == true
        @test isempty(config.scenarios)
        @test isempty(config.criteria)
    end
    
    @testset "Custom Config" begin
        config = ExperimentConfig(
            scenarios = ["baseline", "ai_displacement"],
            n_runs = 5,
            n_months = 60,
            seed = 42
        )
        
        @test config.scenarios == ["baseline", "ai_displacement"]
        @test config.n_runs == 5
        @test config.n_months == 60
        @test config.seed == 42
    end
end

#==============================================================================#
# Test Single Scenario Run
#==============================================================================#

@testset "Single Scenario" begin
    config_dir = joinpath(@__DIR__, "..", "config")
    
    scenarios = load_scenarios(joinpath(config_dir, "scenarios.yaml"))
    criteria = load_criteria(joinpath(config_dir, "success.yaml"))
    
    # Find baseline scenario
    baseline = filter(s -> s.name == "baseline", scenarios)
    
    if !isempty(baseline)
        @testset "Baseline Run" begin
            history, report = run_single_scenario(
                baseline[1],
                criteria,
                60,  # 5 years
                42;  # seed
                verbose = false,
                use_mock = true
            )
            
            @test length(history) == 60
            @test report.overall_score >= 0
            @test report.overall_score <= 100
        end
    end
end

#==============================================================================#
# Test Full Experiment
#==============================================================================#

@testset "Full Experiment" begin
    config = ExperimentConfig(
        config_dir = joinpath(@__DIR__, "..", "config"),
        scenarios = ["baseline"],
        n_runs = 2,
        n_months = 24,
        seed = 123,
        verbose = false
    )
    
    result = run_experiment(config; use_mock = true)
    
    @testset "Result Structure" begin
        @test length(result.scenario_results) == 1
        @test result.scenario_results[1].scenario_name == "baseline"
        @test result.scenario_results[1].n_runs == 2
    end
    
    @testset "Scores" begin
        sr = result.scenario_results[1]
        @test 0 <= sr.overall_score <= 100
        @test !isempty(sr.mean_scores)
    end
    
    @testset "Comparison" begin
        @test haskey(result.comparison, "best_overall")
        @test haskey(result.comparison, "overall_ranking")
    end
end

#==============================================================================#
# Test Output Formatting
#==============================================================================#

@testset "Output Formatting" begin
    config = ExperimentConfig(
        config_dir = joinpath(@__DIR__, "..", "config"),
        scenarios = ["baseline", "ai_displacement"],
        n_runs = 1,
        n_months = 24,
        seed = 42,
        verbose = false
    )
    
    result = run_experiment(config; use_mock = true)
    
    @testset "ASCII Table" begin
        table = format_results_table(result)
        @test occursin("baseline", table)
        @test occursin("ai_displacement", table)
        @test occursin("Overall", table)
    end
    
    @testset "Markdown" begin
        md = format_results_markdown(result)
        @test occursin("# CrashLab", md)
        @test occursin("baseline", md)
        @test occursin("**Best overall:**", md)
    end
end

#==============================================================================#
# Test Multi-Run Statistics
#==============================================================================#

@testset "Multi-Run Statistics" begin
    config = ExperimentConfig(
        config_dir = joinpath(@__DIR__, "..", "config"),
        scenarios = ["baseline"],
        n_runs = 5,
        n_months = 24,
        seed = 999,
        verbose = false
    )
    
    result = run_experiment(config; use_mock = true)
    sr = result.scenario_results[1]
    
    @testset "Standard Deviation" begin
        # With 5 runs, should have non-zero std for most metrics
        # (unless all runs are identical, which is unlikely)
        @test sr.n_runs == 5
        
        # Check that we computed std
        for (name, std_val) in sr.std_scores
            @test std_val >= 0
        end
    end
end

#==============================================================================#
# Test Scenario Comparison
#==============================================================================#

@testset "Scenario Comparison" begin
    config = ExperimentConfig(
        config_dir = joinpath(@__DIR__, "..", "config"),
        scenarios = ["baseline", "ai_displacement", "ai_with_ubi"],
        n_runs = 1,
        n_months = 60,
        seed = 42,
        verbose = false
    )
    
    result = run_experiment(config; use_mock = true)
    
    @testset "Ranking" begin
        ranking = result.comparison["overall_ranking"]
        @test length(ranking) == 3
        @test "baseline" in ranking
        @test "ai_displacement" in ranking
        @test "ai_with_ubi" in ranking
    end
    
    @testset "Best Scenario" begin
        best = result.comparison["best_overall"]
        @test best in ["baseline", "ai_displacement", "ai_with_ubi"]
    end
end

#==============================================================================#
# Summary
#==============================================================================#

println("\n" * "=" ^ 60)
println("All runner tests completed!")
println("=" ^ 60)
