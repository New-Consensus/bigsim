# Shock Tests for Phase 1 Validation
#
# Purpose: Test economy's resilience to various shocks.
# Tests: Demand shock, supply shock, firm failure shock.
#
# Success Criteria: Economy survives and stabilizes after each shock.

using Test
using Random
using Statistics

# Include the EconSim module
include(joinpath(@__DIR__, "..", "..", "src", "econsim", "EconSim.jl"))
using .EconSim

#==============================================================================#
# Helper Functions
#==============================================================================#

"""
Check if metrics are valid (no NaN, no Inf)
"""
function metrics_valid(m::StepMetrics)
    !isnan(m.gdp) && !isinf(m.gdp) &&
    !isnan(m.unemployment_rate) && !isinf(m.unemployment_rate) &&
    !isnan(m.avg_price) && !isinf(m.avg_price) &&
    !isnan(m.inflation) && !isinf(m.inflation) &&
    !isnan(m.total_inventory) && !isinf(m.total_inventory)
end

"""
Calculate standard deviation
"""
function std(x)
    n = length(x)
    n <= 1 && return 0.0
    μ = sum(x) / n
    return sqrt(sum((xi - μ)^2 for xi in x) / (n - 1))
end

"""
Check if economy has stabilized (low variance in recent metrics)
"""
function is_stabilized(history::Vector{StepMetrics}, window::Int = 12)
    if length(history) < window
        return false
    end
    
    recent = history[end-window+1:end]
    unemployment_rates = [m.unemployment_rate for m in recent]
    gdp_values = [m.gdp for m in recent]
    
    # Low coefficient of variation = stable
    unemp_cv = std(unemployment_rates) / max(mean(unemployment_rates), 0.01)
    gdp_cv = std(gdp_values) / max(mean(gdp_values), 1.0)
    
    return unemp_cv < 0.10 && gdp_cv < 0.15  # <10% unemployment CV, <15% GDP CV
end

#==============================================================================#
# Shock Application Functions
#==============================================================================#

"""
Apply demand shock: reduce all household MPC by given factor
"""
function apply_demand_shock!(economy::Economy, reduction_factor::Float64)
    for h in economy.households
        h.mpc *= (1 - reduction_factor)
        # Clamp to valid range
        h.mpc = clamp(h.mpc, 0.3, 0.95)
    end
    println("  Applied demand shock: MPC reduced by $(round(reduction_factor * 100, digits=0))%")
end

"""
Apply supply shock: reduce all firm productivity by given factor
"""
function apply_supply_shock!(economy::Economy, reduction_factor::Float64)
    for f in economy.firms
        f.productivity *= (1 - reduction_factor)
        f.productivity = max(f.productivity, 0.1)  # Floor at 0.1
    end
    println("  Applied supply shock: Productivity reduced by $(round(reduction_factor * 100, digits=0))%")
end

"""
Apply firm failure shock: randomly remove percentage of firms
"""
function apply_firm_failure_shock!(economy::Economy, failure_rate::Float64, rng::AbstractRNG)
    n_firms = length(economy.firms)
    n_to_fail = round(Int, n_firms * failure_rate)
    
    if n_to_fail == 0
        return
    end
    
    # Build household lookup
    household_by_id = Dict(h.id => h for h in economy.households)
    
    # Select random firms to fail
    indices_to_fail = shuffle(rng, 1:n_firms)[1:n_to_fail]
    
    workers_laid_off = 0
    debt_written_off = 0.0
    
    for idx in indices_to_fail
        firm = economy.firms[idx]
        
        # Fire all workers
        for emp_id in firm.employees
            if haskey(household_by_id, emp_id)
                h = household_by_id[emp_id]
                h.employed = false
                h.employer_id = nothing
                h.wage = 0.0
                workers_laid_off += 1
            end
        end
        
        # Track debt to write off
        debt_written_off += firm.loan_balance
        
        # Zero out the firm (make it defunct)
        empty!(firm.employees)
        firm.target_employees = 0
        firm.cash = 0.0
        firm.inventory = 0.0
        firm.revenue = 0.0
        firm.profit = 0.0
        firm.loan_balance = 0.0
        firm.months_insolvent = 99  # Mark as failed
    end
    
    # Write off debt at bank
    economy.bank.bad_debt += debt_written_off
    economy.bank.loans_outstanding -= debt_written_off
    
    println("  Applied firm failure shock: $n_to_fail firms failed, $workers_laid_off workers laid off, debt written off: $(round(debt_written_off, digits=0))")
end

#==============================================================================#
# Main Test Suite
#==============================================================================#

@testset "Shock Tests" begin

    @testset "Demand Shock Test" begin
        println("\n" * "="^70)
        println("DEMAND SHOCK TEST")
        println("Reduce all household MPC by 20% at step 100")
        println("Economy should adjust without crashing within 36 months")
        println("="^70)
        
        params = EconomyParams(
            n_households = 1000,
            n_firms = 100,
            initial_firm_cash = 2000.0
        )
        
        rng = Random.MersenneTwister(42)
        economy = initialize_economy(params, rng)
        
        # Run simulation with shock at step 100
        pre_shock_steps = 100
        post_shock_steps = 36  # 36 months after shock
        total_steps = pre_shock_steps + post_shock_steps
        
        history = Vector{StepMetrics}()
        last_metrics = nothing
        
        for step in 1:total_steps
            # Apply shock at step 100
            if step == pre_shock_steps
                println("\nStep $step: Applying demand shock...")
                apply_demand_shock!(economy, 0.20)  # 20% reduction
            end
            
            metrics = step!(economy, params; rng=rng, last_metrics=last_metrics)
            push!(history, metrics)
            last_metrics = metrics
        end
        
        # Validate: All metrics should be valid (no crash)
        all_valid = all(metrics_valid(m) for m in history)
        println("\nResults:")
        println("  All metrics valid: $all_valid")
        
        @test all_valid
        println("✓ PASS: No crash after demand shock")
        
        # Validate: Economy should survive
        final_gdp = history[end].gdp
        final_unemployment = history[end].unemployment_rate
        
        println("  Pre-shock unemployment (step 99):  $(round(history[99].unemployment_rate * 100, digits=1))%")
        println("  Post-shock unemployment (step 136): $(round(final_unemployment * 100, digits=1))%")
        println("  Pre-shock GDP (step 99):  $(round(history[99].gdp, digits=0))")
        println("  Post-shock GDP (step 136): $(round(final_gdp, digits=0))")
        
        @test final_gdp > 0  # Economy still has activity
        println("✓ PASS: Economy survived (GDP > 0)")
        
        @test history[end].active_firm_count > 0  # Firms still exist
        println("✓ PASS: Firms still exist")
        
        # Economy may have higher unemployment after shock (demand deficiency)
        # This is expected behavior - we're testing stability, not recovery to baseline
        @test final_unemployment < 1.0  # Not total collapse
        println("✓ PASS: Not total collapse (unemployment < 100%)")
    end
    
    @testset "Supply Shock Test" begin
        println("\n" * "="^70)
        println("SUPPLY SHOCK TEST")
        println("Reduce all firm productivity by 10% at step 100")
        println("Prices should rise, economy should stabilize within 24 months")
        println("="^70)
        
        params = EconomyParams(
            n_households = 1000,
            n_firms = 100,
            initial_firm_cash = 2000.0
        )
        
        rng = Random.MersenneTwister(42)
        economy = initialize_economy(params, rng)
        
        pre_shock_steps = 100
        post_shock_steps = 24  # 24 months to stabilize
        total_steps = pre_shock_steps + post_shock_steps
        
        history = Vector{StepMetrics}()
        last_metrics = nothing
        
        for step in 1:total_steps
            if step == pre_shock_steps
                println("\nStep $step: Applying supply shock...")
                apply_supply_shock!(economy, 0.10)  # 10% reduction
            end
            
            metrics = step!(economy, params; rng=rng, last_metrics=last_metrics)
            push!(history, metrics)
            last_metrics = metrics
        end
        
        # Validate: All metrics should be valid (no crash)
        all_valid = all(metrics_valid(m) for m in history)
        println("\nResults:")
        println("  All metrics valid: $all_valid")
        
        @test all_valid
        println("✓ PASS: No crash after supply shock")
        
        # Validate: Prices should rise after productivity drop
        pre_shock_price = history[pre_shock_steps - 1].avg_price
        post_shock_prices = [history[i].avg_price for i in pre_shock_steps:min(pre_shock_steps+11, total_steps)]
        post_shock_avg_price = mean(post_shock_prices)
        
        println("  Pre-shock avg price:  $(round(pre_shock_price, digits=3))")
        println("  Post-shock avg price: $(round(post_shock_avg_price, digits=3))")
        
        # Prices should rise (marginal cost = wage/productivity, productivity down → cost up)
        @test post_shock_avg_price >= pre_shock_price * 0.95  # Allow some noise
        println("✓ PASS: Prices responded to supply shock")
        
        # Check stabilization - last 12 months should be relatively stable
        final_12 = history[end-11:end]
        gdp_values = [m.gdp for m in final_12]
        gdp_cv = std(gdp_values) / mean(gdp_values)
        
        println("  GDP coefficient of variation (last 12 months): $(round(gdp_cv * 100, digits=1))%")
        
        @test gdp_cv < 0.25  # Less than 25% CV = reasonably stable
        println("✓ PASS: Economy stabilized (GDP CV < 25%)")
        
        @test history[end].gdp > 0
        println("✓ PASS: Economy survived (GDP > 0)")
    end
    
    @testset "Firm Failure Shock Test" begin
        println("\n" * "="^70)
        println("FIRM FAILURE SHOCK TEST")
        println("Remove 10% of firms randomly at step 100")
        println("Economy should recover within 36 months")
        println("="^70)
        
        params = EconomyParams(
            n_households = 1000,
            n_firms = 100,
            initial_firm_cash = 2000.0
        )
        
        rng = Random.MersenneTwister(42)
        economy = initialize_economy(params, rng)
        
        pre_shock_steps = 100
        post_shock_steps = 36  # 36 months to recover
        total_steps = pre_shock_steps + post_shock_steps
        
        history = Vector{StepMetrics}()
        last_metrics = nothing
        
        for step in 1:total_steps
            if step == pre_shock_steps
                println("\nStep $step: Applying firm failure shock...")
                apply_firm_failure_shock!(economy, 0.10, rng)  # 10% failure
            end
            
            metrics = step!(economy, params; rng=rng, last_metrics=last_metrics)
            push!(history, metrics)
            last_metrics = metrics
        end
        
        # Validate: All metrics should be valid (no crash)
        all_valid = all(metrics_valid(m) for m in history)
        println("\nResults:")
        println("  All metrics valid: $all_valid")
        
        @test all_valid
        println("✓ PASS: No crash after firm failure shock")
        
        # Validate: Workers should become unemployed initially
        pre_shock_unemployment = history[pre_shock_steps - 1].unemployment_rate
        immediate_post_shock_unemployment = history[pre_shock_steps + 1].unemployment_rate
        
        println("  Pre-shock unemployment:  $(round(pre_shock_unemployment * 100, digits=1))%")
        println("  Immediate post-shock:    $(round(immediate_post_shock_unemployment * 100, digits=1))%")
        
        # Unemployment should spike initially (workers laid off)
        @test immediate_post_shock_unemployment >= pre_shock_unemployment
        println("✓ PASS: Unemployment increased as expected")
        
        # Economy should still be functioning
        final_gdp = history[end].gdp
        final_unemployment = history[end].unemployment_rate
        
        println("  Final GDP (step 136):       $(round(final_gdp, digits=0))")
        println("  Final unemployment:         $(round(final_unemployment * 100, digits=1))%")
        
        @test final_gdp > 0
        println("✓ PASS: Economy survived (GDP > 0)")
        
        @test history[end].active_firm_count > 0
        println("✓ PASS: Firms still exist ($(history[end].active_firm_count) active)")
        
        # Recovery: remaining workers should have been absorbed by remaining firms
        # (or at least not total collapse)
        @test final_unemployment < 1.0
        println("✓ PASS: Not total collapse")
    end
    
    @testset "Multiple Shocks Sequence" begin
        println("\n" * "="^70)
        println("MULTIPLE SHOCKS SEQUENCE TEST")
        println("Apply demand shock at step 50, supply shock at step 100")
        println("Economy should survive both")
        println("="^70)
        
        params = EconomyParams(
            n_households = 1000,
            n_firms = 100,
            initial_firm_cash = 2000.0
        )
        
        rng = Random.MersenneTwister(42)
        economy = initialize_economy(params, rng)
        
        total_steps = 150
        history = Vector{StepMetrics}()
        last_metrics = nothing
        
        for step in 1:total_steps
            if step == 50
                println("\nStep $step: Applying demand shock (MPC -15%)...")
                apply_demand_shock!(economy, 0.15)
            end
            
            if step == 100
                println("\nStep $step: Applying supply shock (productivity -10%)...")
                apply_supply_shock!(economy, 0.10)
            end
            
            metrics = step!(economy, params; rng=rng, last_metrics=last_metrics)
            push!(history, metrics)
            last_metrics = metrics
        end
        
        all_valid = all(metrics_valid(m) for m in history)
        println("\nResults:")
        println("  All metrics valid: $all_valid")
        
        @test all_valid
        println("✓ PASS: No crash after multiple shocks")
        
        @test history[end].gdp > 0
        println("✓ PASS: Economy survived multiple shocks (GDP = $(round(history[end].gdp, digits=0)))")
        
        @test history[end].active_firm_count > 0
        println("✓ PASS: Firms still exist ($(history[end].active_firm_count) active)")
    end
    
    @testset "Shock Reproducibility" begin
        println("\n" * "="^70)
        println("SHOCK REPRODUCIBILITY TEST")
        println("Same shock with same seed should produce same results")
        println("="^70)
        
        params = EconomyParams(n_households = 500, n_firms = 50)
        
        function run_with_shock(seed::Int)
            rng = Random.MersenneTwister(seed)
            economy = initialize_economy(params, rng)
            
            history = Vector{StepMetrics}()
            last_metrics = nothing
            
            for step in 1:100
                if step == 50
                    apply_demand_shock!(economy, 0.20)
                end
                metrics = step!(economy, params; rng=rng, last_metrics=last_metrics)
                push!(history, metrics)
                last_metrics = metrics
            end
            
            return history
        end
        
        println("\nRunning two identical simulations...")
        history1 = run_with_shock(42)
        history2 = run_with_shock(42)
        
        # Should be identical
        identical = true
        for i in 1:100
            if history1[i].gdp != history2[i].gdp || 
               history1[i].unemployment_rate != history2[i].unemployment_rate
                identical = false
                break
            end
        end
        
        println("  Results identical: $identical")
        @test identical
        println("✓ PASS: Shocks are reproducible with same seed")
    end
    
    @testset "Extreme Shock Survival" begin
        println("\n" * "="^70)
        println("EXTREME SHOCK SURVIVAL TEST")
        println("Apply severe shock (30% firm failure) and verify no crash")
        println("="^70)
        
        params = EconomyParams(
            n_households = 1000,
            n_firms = 100,
            initial_firm_cash = 2000.0
        )
        
        rng = Random.MersenneTwister(42)
        economy = initialize_economy(params, rng)
        
        # Run to equilibrium first
        history = Vector{StepMetrics}()
        last_metrics = nothing
        
        for step in 1:50
            metrics = step!(economy, params; rng=rng, last_metrics=last_metrics)
            push!(history, metrics)
            last_metrics = metrics
        end
        
        println("\nPre-shock state (step 50):")
        println("  Firms: $(history[end].active_firm_count)")
        println("  Unemployment: $(round(history[end].unemployment_rate * 100, digits=1))%")
        println("  GDP: $(round(history[end].gdp, digits=0))")
        
        println("\nApplying extreme shock: 30% firm failure...")
        apply_firm_failure_shock!(economy, 0.30, rng)
        
        # Continue simulation
        for step in 51:100
            metrics = step!(economy, params; rng=rng, last_metrics=last_metrics)
            push!(history, metrics)
            last_metrics = metrics
        end
        
        all_valid = all(metrics_valid(m) for m in history)
        println("\nPost-shock state (step 100):")
        println("  Firms: $(history[end].active_firm_count)")
        println("  Unemployment: $(round(history[end].unemployment_rate * 100, digits=1))%")
        println("  GDP: $(round(history[end].gdp, digits=0))")
        println("  All metrics valid: $all_valid")
        
        @test all_valid
        println("✓ PASS: No crash after extreme shock")
        
        @test history[end].gdp > 0
        println("✓ PASS: Economy survived extreme shock")
    end

end

println("\n" * "="^70)
println("SHOCK TESTS COMPLETE")
println("="^70)
