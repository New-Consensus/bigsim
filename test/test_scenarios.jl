# Tests for Scenario Runner (Phase 4)
# Run with: julia --project=. test/test_scenarios.jl

using Test
using Random

# Add source to path
push!(LOAD_PATH, joinpath(@__DIR__, "..", "src"))

# Include the config modules (loads everything including ScenarioRunner)
include("../src/econsim/config/Config.jl")
using .Config
using .Config.ScenarioRunner

println("=" ^ 60)
println("Testing Scenario Runner (Phase 4)")
println("=" ^ 60)

#==============================================================================#
# Mock Economy
#==============================================================================#

# Mock firm for testing
mutable struct MockFirm
    id::Int
    is_active::Bool
    productivity::Float64
    revenue::Float64
    profit::Float64
    employees::Vector{Int}
end

MockFirm(id::Int) = MockFirm(id, true, 1.0, 1000.0, 100.0, [1,2,3])

# Mock household for testing
mutable struct MockHousehold
    id::Int
    wealth::Float64
    income::Float64
    mpc::Float64
    employed::Bool
    employer_id::Int
    wage::Float64
    months_unemployed::Int
end

MockHousehold(id::Int; employed=true) = MockHousehold(
    id, 1000.0, 100.0, 0.75, employed, employed ? 1 : 0, employed ? 50.0 : 0.0, employed ? 0 : 3
)

# Mock government
mutable struct MockGovernment
    income_tax_rate::Float64
    corporate_tax_rate::Float64
    spending::Float64
    debt::Float64
end

MockGovernment() = MockGovernment(0.16, 0.10, 1000.0, 5000.0)

# Mock bank
mutable struct MockBank
    capital::Float64
    reserves::Float64
end

MockBank() = MockBank(10000.0, 5000.0)

# Mock economy
mutable struct MockEconomy
    firms::Vector{MockFirm}
    households::Vector{MockHousehold}
    government::MockGovernment
    commercial_bank::MockBank
end

function create_mock_economy(; n_firms=100, n_households=1000, unemployment_rate=0.05)
    firms = [MockFirm(i) for i in 1:n_firms]
    
    n_unemployed = round(Int, n_households * unemployment_rate)
    households = vcat(
        [MockHousehold(i; employed=true) for i in 1:n_households-n_unemployed],
        [MockHousehold(i; employed=false) for i in n_households-n_unemployed+1:n_households]
    )
    
    MockEconomy(firms, households, MockGovernment(), MockBank())
end

#==============================================================================#
# Test Scenario Runner Creation
#==============================================================================#

@testset "Scenario Runner Creation" begin
    scenario = Scenario(
        name = "test_scenario",
        description = "Test",
        shocks = [
            Shock(type=:productivity, start_period=12, magnitude=2.0, affected_fraction=0.5)
        ],
        policies = [
            Policy(type=:ubi, start_period=24, params=Dict{String,Any}("amount_per_household" => 500.0))
        ],
        duration_years = 5
    )
    
    @testset "Basic Creation" begin
        state = create_runner(scenario)
        
        @test state.scenario === scenario
        @test length(state.shock_states) == 1
        @test length(state.policy_states) == 1
        @test state.current_step == 0
    end
    
    @testset "Seeded RNG" begin
        state1 = create_runner(scenario; seed=42)
        state2 = create_runner(scenario; seed=42)
        
        # Both should produce same random sequence
        @test rand(state1.rng) == rand(state2.rng)
    end
    
    @testset "Reset" begin
        state = create_runner(scenario)
        state.current_step = 100
        state.shock_states[1].started = true
        
        reset_runner!(state)
        
        @test state.current_step == 0
        @test state.shock_states[1].started == false
    end
end

#==============================================================================#
# Test Shock Timing
#==============================================================================#

@testset "Shock Timing" begin
    @testset "Intensity Calculation" begin
        # Basic shock with no ramp
        shock = Shock(type=:productivity, start_period=10, duration=20, magnitude=2.0)
        
        # Before start
        @test calculate_intensity(shock, 5) == 1.0  # Not started, but function returns 1.0 for simplicity
        
        # During shock
        @test calculate_intensity(shock, 15) == 1.0
        @test calculate_intensity(shock, 25) == 1.0
    end
    
    @testset "Ramp Up" begin
        shock = Shock(
            type=:productivity, 
            start_period=10, 
            duration=30, 
            magnitude=2.0,
            params=Dict{String,Any}("ramp_up" => 10)
        )
        
        # At start: 0
        @test calculate_intensity(shock, 10) == 0.0
        
        # Halfway through ramp: 0.5
        @test calculate_intensity(shock, 15) == 0.5
        
        # End of ramp: 1.0
        @test calculate_intensity(shock, 20) == 1.0
        
        # After ramp
        @test calculate_intensity(shock, 30) == 1.0
    end
    
    @testset "Ramp Down" begin
        shock = Shock(
            type=:productivity, 
            start_period=10, 
            duration=30, 
            magnitude=2.0,
            params=Dict{String,Any}("ramp_down" => 10)
        )
        
        # Before ramp down
        @test calculate_intensity(shock, 20) == 1.0
        
        # During ramp down (remaining = 10, ramp_down = 10)
        @test calculate_intensity(shock, 30) == 1.0  # At boundary
        
        # End of shock (remaining = 5)
        @test calculate_intensity(shock, 35) == 0.5
    end
    
    @testset "Permanent Shock" begin
        shock = Shock(type=:productivity, start_period=10, duration=0, magnitude=2.0)
        
        # Always full intensity once started
        @test calculate_intensity(shock, 100) == 1.0
        @test calculate_intensity(shock, 1000) == 1.0
    end
end

#==============================================================================#
# Test Productivity Shock
#==============================================================================#

@testset "Productivity Shock" begin
    economy = create_mock_economy(n_firms=100)
    
    scenario = Scenario(
        name = "ai_shock",
        shocks = [
            Shock(
                type=:productivity, 
                start_period=1, 
                duration=60,
                magnitude=3.0,
                affected_fraction=0.5,
                params=Dict{String,Any}(
                    "productivity_multiplier" => 3.0,
                    "labor_requirement_multiplier" => 0.33
                )
            )
        ],
        policies = [],
        duration_years = 5
    )
    
    state = create_runner(scenario; seed=42)
    
    # Record initial productivity
    initial_prod = [f.productivity for f in economy.firms]
    
    # Apply shock
    apply_scenario_step!(state, economy, 1)
    
    @testset "Shock Initialization" begin
        ss = state.shock_states[1]
        
        @test ss.started == true
        @test length(ss.affected_ids) == 50  # 50% of 100 firms
    end
    
    @testset "Productivity Change" begin
        # Some firms should have increased productivity
        new_prod = [f.productivity for f in economy.firms]
        
        # At least some should be higher
        @test any(new_prod .> initial_prod)
        
        # Only affected firms should change
        ss = state.shock_states[1]
        for f in economy.firms
            if f.id in ss.affected_ids
                @test f.productivity >= initial_prod[f.id]
            else
                @test f.productivity == initial_prod[f.id]
            end
        end
    end
end

#==============================================================================#
# Test UBI Policy
#==============================================================================#

@testset "UBI Policy" begin
    economy = create_mock_economy(n_households=100)
    
    scenario = Scenario(
        name = "ubi_test",
        shocks = [],
        policies = [
            Policy(
                type=:ubi, 
                start_period=1,
                params=Dict{String,Any}(
                    "amount_per_household" => 1000.0,
                    "funding" => "deficit"
                )
            )
        ],
        duration_years = 1
    )
    
    state = create_runner(scenario)
    
    # Record initial wealth
    initial_wealth = sum(h.wealth for h in economy.households)
    initial_debt = economy.government.debt
    
    # Apply policy
    apply_scenario_step!(state, economy, 1)
    
    @testset "Wealth Distribution" begin
        new_wealth = sum(h.wealth for h in economy.households)
        
        # Total wealth should increase by 100 * 1000 = 100,000
        @test new_wealth - initial_wealth ≈ 100 * 1000.0
    end
    
    @testset "Deficit Funding" begin
        # Government debt should increase
        @test economy.government.debt > initial_debt
        @test economy.government.debt - initial_debt ≈ 100 * 1000.0
    end
    
    @testset "Cost Tracking" begin
        ps = state.policy_states[1]
        @test ps.cumulative_cost ≈ 100 * 1000.0
    end
end

#==============================================================================#
# Test Job Guarantee Policy
#==============================================================================#

@testset "Job Guarantee Policy" begin
    # Create economy with 20% unemployment
    economy = create_mock_economy(n_households=100, unemployment_rate=0.20)
    
    initial_unemployed = count(h -> !h.employed, economy.households)
    @test initial_unemployed == 20
    
    scenario = Scenario(
        name = "jg_test",
        shocks = [],
        policies = [
            Policy(
                type=:job_guarantee, 
                start_period=1,
                params=Dict{String,Any}(
                    "wage" => 15.0,
                    "max_enrollment" => 0.10  # Max 10% of workforce
                )
            )
        ],
        duration_years = 1
    )
    
    state = create_runner(scenario)
    
    # Apply policy
    apply_scenario_step!(state, economy, 1)
    
    @testset "Job Creation" begin
        # Should hire up to 10 people (10% of 100)
        govt_employed = count(h -> h.employer_id == -1 && h.employed, economy.households)
        @test govt_employed == 10
        
        # Total unemployment should decrease
        new_unemployed = count(h -> !h.employed, economy.households)
        @test new_unemployed == 10  # Was 20, hired 10
    end
    
    @testset "Wage Payment" begin
        # Government employees should have the JG wage
        for h in economy.households
            if h.employer_id == -1 && h.employed
                @test h.wage == 15.0
            end
        end
    end
end

#==============================================================================#
# Test Tax Change Policy
#==============================================================================#

@testset "Tax Change Policy" begin
    economy = create_mock_economy()
    
    initial_income_tax = economy.government.income_tax_rate
    initial_corp_tax = economy.government.corporate_tax_rate
    
    scenario = Scenario(
        name = "tax_test",
        shocks = [],
        policies = [
            Policy(
                type=:tax_change, 
                start_period=1,
                params=Dict{String,Any}(
                    "income_tax_delta" => 0.05,
                    "corporate_tax_delta" => 0.10
                )
            )
        ],
        duration_years = 1
    )
    
    state = create_runner(scenario)
    
    # Apply multiple steps (gradual change)
    for step in 1:100
        apply_scenario_step!(state, economy, step)
    end
    
    @testset "Gradual Tax Increase" begin
        # Taxes should have moved toward targets
        @test economy.government.income_tax_rate > initial_income_tax
        @test economy.government.corporate_tax_rate > initial_corp_tax
    end
end

#==============================================================================#
# Test Multiple Shocks and Policies
#==============================================================================#

@testset "Combined Scenario" begin
    economy = create_mock_economy(n_firms=50, n_households=200, unemployment_rate=0.10)
    
    scenario = Scenario(
        name = "ai_with_ubi",
        shocks = [
            Shock(
                type=:productivity, 
                start_period=12,
                duration=60,
                magnitude=2.0,
                affected_fraction=0.5
            )
        ],
        policies = [
            Policy(
                type=:ubi, 
                start_period=24,
                params=Dict{String,Any}("amount_per_household" => 500.0, "funding" => "deficit")
            )
        ],
        duration_years = 5
    )
    
    state = create_runner(scenario; seed=123)
    
    @testset "Pre-Shock Period" begin
        for step in 1:11
            apply_scenario_step!(state, economy, step)
        end
        
        # Nothing should have changed yet
        @test state.shock_states[1].started == false
        @test state.policy_states[1].started == false
    end
    
    @testset "Shock Starts" begin
        apply_scenario_step!(state, economy, 12)
        
        @test state.shock_states[1].started == true
        @test state.policy_states[1].started == false
    end
    
    @testset "Policy Starts" begin
        for step in 13:24
            apply_scenario_step!(state, economy, step)
        end
        
        @test state.shock_states[1].started == true
        @test state.policy_states[1].started == true
    end
end

#==============================================================================#
# Test YAML Loading
#==============================================================================#

@testset "YAML Integration" begin
    config_dir = joinpath(@__DIR__, "..", "config")
    
    if isfile(joinpath(config_dir, "scenarios.yaml"))
        scenarios = load_scenarios(joinpath(config_dir, "scenarios.yaml"))
        
        @test length(scenarios) > 0
        println("  Loaded $(length(scenarios)) scenarios from YAML")
        
        for s in scenarios
            @test s isa Scenario
            println("    - $(s.name): $(length(s.shocks)) shocks, $(length(s.policies)) policies")
        end
    else
        @warn "scenarios.yaml not found, skipping YAML integration test"
    end
end

#==============================================================================#
# Summary
#==============================================================================#

println("\n" * "=" ^ 60)
println("All scenario tests completed!")
println("=" ^ 60)
