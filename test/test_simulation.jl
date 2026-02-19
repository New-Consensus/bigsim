# Tests for full simulation runs

using Test
using Random

# Include the EconSim module
include(joinpath(@__DIR__, "..", "src", "econsim", "EconSim.jl"))
using .EconSim

# Standard deviation helper (not included by default)
function std(x)
    n = length(x)
    n <= 1 && return 0.0
    μ = sum(x) / n
    return sqrt(sum((xi - μ)^2 for xi in x) / (n - 1))
end

function build_runtime_for_checkpoint(checkpoint::AnchorCheckpointV1)
    return resolve_runtime_parameter_set(
        preset = active_baseline_preset(),
        parameters_path = default_parameters_yaml_path(),
        explicit_overrides = Dict(
            "economy" => Dict(
                "n_households" => checkpoint.params.n_households,
                "n_firms" => checkpoint.params.n_firms,
            ),
        ),
    )
end

function run_checkpoint_segment(
    checkpoint::AnchorCheckpointV1,
    runtime,
    n_steps::Int,
)
    segment_checkpoint = deepcopy(checkpoint)
    economy = segment_checkpoint.economy
    rng = segment_checkpoint.rng
    last_metrics = segment_checkpoint.last_metrics
    history = Vector{StepMetrics}(undef, n_steps)
    identity_residuals = Vector{Float64}(undef, n_steps)

    prev_debt = economy.government.debt

    for step in 1:n_steps
        metrics = step!(economy, runtime.params; runtime.step_kwargs..., rng = rng, last_metrics = last_metrics)
        history[step] = metrics

        actual_debt_change = economy.government.debt - prev_debt
        implied_debt_change = metrics.government_spending - metrics.government_revenue
        identity_residuals[step] = actual_debt_change - implied_debt_change

        prev_debt = economy.government.debt
        last_metrics = metrics
    end

    resumed_checkpoint = create_anchor_checkpoint(
        anchor_id = segment_checkpoint.anchor_id,
        source_mode = "adjusted",
        generator = "test_simulation.run_checkpoint_segment",
        economy = economy,
        rng = rng,
        params = runtime.params,
        last_metrics = last_metrics,
        summary = segment_checkpoint.summary,
        metadata = segment_checkpoint.metadata,
    )

    return history, resumed_checkpoint, identity_residuals
end

@testset "Simulation Tests" begin
    
    @testset "run_simulation - basic" begin
        params = EconomyParams(n_households = 100, n_firms = 10)
        
        # Run short simulation
        history = run_simulation(params, 10; seed=42)
        
        @test length(history) == 10
        @test all(h.step == i for (i, h) in enumerate(history))
        @test all(validate_metrics(h) for h in history)
    end
    
    @testset "run_simulation - reproducibility with seed" begin
        params = EconomyParams(n_households = 100, n_firms = 10)
        
        # Run twice with same seed
        history1 = run_simulation(params, 20; seed=42)
        history2 = run_simulation(params, 20; seed=42)
        
        # Should be identical
        for i in 1:20
            @test history1[i].gdp == history2[i].gdp
            @test history1[i].unemployment_rate == history2[i].unemployment_rate
            @test history1[i].avg_wage == history2[i].avg_wage
        end
    end
    
    @testset "run_simulation - different seeds give different results" begin
        params = EconomyParams(n_households = 100, n_firms = 10)
        
        history1 = run_simulation(params, 20; seed=42)
        history2 = run_simulation(params, 20; seed=12345)
        
        # Should differ (at least in some metrics after a few steps)
        different = false
        for i in 10:20
            if history1[i].gdp != history2[i].gdp
                different = true
                break
            end
        end
        @test different
    end
    
    @testset "run_simulation - 100 steps" begin
        params = EconomyParams(n_households = 500, n_firms = 50)
        
        history = run_simulation(params, 100; seed=42)
        
        @test length(history) == 100
        
        # All metrics should be valid
        for m in history
            @test validate_metrics(m)
        end
        
        # Summary stats
        summary = summarize_history(history)
        @test summary.n_steps == 100
        @test 0.0 <= summary.avg_unemployment <= 1.0
    end
    
    @testset "run_simulation - 600 steps (50 years) completes without crash" begin
        # This is THE BIG TEST - 50 years of simulation
        params = EconomyParams(
            n_households = 1000, 
            n_firms = 100,
            initial_firm_cash = 2000.0  # Give firms more starting cash
        )
        
        # Run 600 steps (50 years at 12 months/year)
        history = run_simulation(params, 600; seed=42)
        
        @test length(history) == 600
        
        # All metrics should be valid (no NaN, no Inf)
        invalid_count = 0
        for (i, m) in enumerate(history)
            if !validate_metrics(m)
                invalid_count += 1
                println("Invalid metrics at step $i: gdp=$(m.gdp), unemp=$(m.unemployment_rate)")
            end
        end
        @test invalid_count == 0
        
        # Economy should still be somewhat functional at the end
        final = history[end]
        @test final.active_firm_count > 0  # Some firms still exist
        @test final.gdp > 0  # Some economic activity
        
        # Summary
        summary = summarize_history(history)
        println("50-year simulation summary:")
        println("  Avg unemployment: $(round(summary.avg_unemployment * 100, digits=1))%")
        println("  Max unemployment: $(round(summary.max_unemployment * 100, digits=1))%")
        println("  GDP growth: $(round(summary.gdp_growth * 100, digits=1))%")
        println("  Total bad debt: $(round(summary.total_bad_debt, digits=0))")
    end
    
    @testset "run_simulation_with_economy returns economy" begin
        params = EconomyParams(n_households = 100, n_firms = 10)
        
        history, economy = run_simulation_with_economy(params, 10; seed=42)
        
        @test length(history) == 10
        @test economy.step == 10
        @test length(economy.households) == 100
        @test length(economy.firms) == 10
    end
    
    @testset "metrics stability over time" begin
        params = EconomyParams(n_households = 500, n_firms = 50)
        
        history = run_simulation(params, 200; seed=42)
        
        # Check unemployment stays reasonable (not total collapse)
        for m in history
            @test m.unemployment_rate <= 0.80  # Not total collapse
            @test m.unemployment_rate >= 0.00  # Non-negative
        end
        
        # Check prices don't explode
        for m in history
            @test m.avg_price > 0
            @test m.avg_price < 1000  # No hyperinflation
        end
        
        # Check GDP doesn't collapse to zero
        gdp_values = [m.gdp for m in history]
        @test minimum(gdp_values) > 0
        @test !any(isnan, gdp_values)
        @test !any(isinf, gdp_values)
    end
    
    @testset "inflation calculation over time" begin
        params = EconomyParams(n_households = 500, n_firms = 50)
        
        history = run_simulation(params, 100; seed=42)
        
        # First step should have 0 inflation (no prior period)
        @test history[1].inflation == 0.0
        
        # Subsequent steps should have calculated inflation
        for i in 2:100
            # Inflation should be finite and reasonable
            @test !isnan(history[i].inflation)
            @test !isinf(history[i].inflation)
            @test abs(history[i].inflation) < 1.0  # Not >100% per month
        end
        
        # Average inflation should be reasonable
        avg_inflation = sum(m.inflation for m in history) / length(history)
        @test abs(avg_inflation) < 0.10  # Average < 10% per month
    end
    
    @testset "employment dynamics" begin
        params = EconomyParams(n_households = 500, n_firms = 50)
        
        history = run_simulation(params, 100; seed=42)
        
        # Employment should fluctuate but not collapse
        unemployment_rates = [m.unemployment_rate for m in history]
        
        # Should start with low unemployment (near full employment init)
        @test unemployment_rates[1] < 0.10  # <10% at start
        
        # Check for variation (economy isn't frozen)
        unemp_std = std(unemployment_rates)
        @test unemp_std > 0  # Some variation
        
        # No instant collapses (unemployment shouldn't jump 50% in one step)
        for i in 2:length(unemployment_rates)
            change = abs(unemployment_rates[i] - unemployment_rates[i-1])
            @test change < 0.50  # No >50% jump in one step
        end
    end
    
    @testset "credit system dynamics" begin
        params = EconomyParams(n_households = 500, n_firms = 50)
        
        history = run_simulation(params, 100; seed=42)
        
        # Check loan metrics
        for m in history
            @test m.bank_loans >= 0
            @test m.bad_debt >= 0
            @test !isnan(m.bank_loans)
            @test !isinf(m.bank_loans)
        end
        
        # Bad debt should not be larger than total historical loans
        # (Simplified check: bad debt should be reasonable relative to GDP)
        final_bad_debt = history[end].bad_debt
        avg_gdp = sum(m.gdp for m in history) / length(history)
        @test final_bad_debt < avg_gdp * 10  # Bad debt < 10x annual GDP
    end
    
    @testset "inventory dynamics" begin
        params = EconomyParams(n_households = 500, n_firms = 50)
        
        history = run_simulation(params, 100; seed=42)
        
        # Check inventory metrics
        for m in history
            @test m.total_inventory >= 0
            @test !isnan(m.total_inventory)
            @test !isinf(m.total_inventory)
        end
        
        # Inventory shouldn't grow unboundedly (firms adjust production)
        inventory_values = [m.total_inventory for m in history]
        max_inv = maximum(inventory_values)
        min_inv = minimum(inventory_values)
        
        # Ratio shouldn't be extreme (no 100x swings)
        if min_inv > 0
            @test max_inv / min_inv < 100
        end
    end
    
    @testset "firm count stability" begin
        params = EconomyParams(n_households = 500, n_firms = 50)
        
        history = run_simulation(params, 200; seed=42)
        
        # Should start with all firms active
        @test history[1].active_firm_count == 50
        
        # Some firms may fail over time, but not all
        for m in history
            @test m.active_firm_count > 0  # Always have some firms
        end
        
        # Final state should still have firms
        @test history[end].active_firm_count > 0
    end
    
    @testset "parameter sensitivity - small economy" begin
        # Very small economy
        params = EconomyParams(n_households = 50, n_firms = 5)
        
        history = run_simulation(params, 50; seed=42)
        
        @test length(history) == 50
        @test all(validate_metrics(m) for m in history)
    end
    
    @testset "parameter sensitivity - large economy" begin
        # Larger economy (but not huge, for test speed)
        params = EconomyParams(n_households = 2000, n_firms = 200)
        
        history = run_simulation(params, 50; seed=42)
        
        @test length(history) == 50
        @test all(validate_metrics(m) for m in history)
    end
    
    @testset "multiple runs stability check" begin
        # Run several simulations with different seeds
        params = EconomyParams(n_households = 500, n_firms = 50)
        
        n_runs = 5
        n_steps = 100
        
        successful_runs = 0
        
        for seed in 1:n_runs
            history = run_simulation(params, n_steps; seed=seed)
            
            # Check if all metrics are valid
            if all(validate_metrics(m) for m in history)
                successful_runs += 1
            else
                println("Run $seed had invalid metrics")
            end
        end
        
        @test successful_runs == n_runs  # All runs should succeed
    end
    
    @testset "GDP and consumption relationship" begin
        params = EconomyParams(n_households = 500, n_firms = 50)
        
        history = run_simulation(params, 100; seed=42)
        
        # In Phase 1, GDP = total consumption (simplified)
        for m in history
            @test m.gdp ≈ m.total_consumption atol=0.01
        end
        
        # Consumption should be positive (people are buying things)
        for m in history
            @test m.total_consumption > 0
        end
    end
    
    @testset "production and firm activity" begin
        params = EconomyParams(n_households = 500, n_firms = 50)
        
        history = run_simulation(params, 100; seed=42)
        
        # Production should be positive when firms are active
        for m in history
            if m.active_firm_count > 0
                @test m.total_production > 0
            end
        end
    end

    @testset "checkpoint replay and resume determinism" begin
        checkpoint_path = default_runtime_checkpoint_path()
        @test isfile(checkpoint_path)

        checkpoint = load_anchor_checkpoint(checkpoint_path)
        runtime = build_runtime_for_checkpoint(checkpoint)

        # Full replay should be deterministic from the same checkpoint + RNG state.
        Random.seed!(2026)
        history_a, _next_a, residuals_a = run_checkpoint_segment(checkpoint, runtime, 24)
        Random.seed!(2026)
        history_b, _next_b, residuals_b = run_checkpoint_segment(checkpoint, runtime, 24)
        @test history_a == history_b

        # Resuming from a midpoint checkpoint should match a single continuous run.
        Random.seed!(2026)
        full_history, _full_next, residuals_full = run_checkpoint_segment(checkpoint, runtime, 24)
        Random.seed!(2026)
        first_half, mid_checkpoint, residuals_half1 = run_checkpoint_segment(checkpoint, runtime, 12)
        second_half, _end_checkpoint, residuals_half2 = run_checkpoint_segment(mid_checkpoint, runtime, 12)
        resumed_history = vcat(first_half, second_half)
        resumed_residuals = vcat(residuals_half1, residuals_half2)

        @test resumed_history == full_history

        # Accounting residual consistency across replay and resumed runs:
        # residual_t = Δgovernment_debt - (government_spending - government_revenue)
        @test residuals_a == residuals_b
        @test resumed_residuals == residuals_full
        @test all(isfinite, residuals_full)
    end

end
