# Master test runner for CrashLab / EconSim
# Run with: julia --project=. test/runtests.jl
#
# Each test file handles its own module loading (push!(LOAD_PATH, ...) or include()),
# so we just include() each one wrapped in a @testset.

using Test

const TEST_DIR = @__DIR__

@testset "EconSim" begin
    # Core type definitions
    @testset "Types" begin
        include(joinpath(TEST_DIR, "test_types.jl"))
    end

    # Initialization
    @testset "Initialization" begin
        include(joinpath(TEST_DIR, "test_initialization.jl"))
    end

    # Step function (the heart of the simulation)
    @testset "Step" begin
        include(joinpath(TEST_DIR, "test_step.jl"))
    end

    # Markets
    @testset "Goods Market" begin
        include(joinpath(TEST_DIR, "test_goods_market.jl"))
    end

    @testset "Labor Market" begin
        include(joinpath(TEST_DIR, "test_labor_market.jl"))
    end

    # Dynamics
    @testset "Wage Dynamics" begin
        include(joinpath(TEST_DIR, "test_wage_dynamics.jl"))
    end

    @testset "Inventory Dynamics" begin
        include(joinpath(TEST_DIR, "test_inventory_dynamics.jl"))
    end

    # Credit system
    @testset "Credit" begin
        include(joinpath(TEST_DIR, "test_credit.jl"))
    end

    # Full simulation runs
    @testset "Simulation" begin
        include(joinpath(TEST_DIR, "test_simulation.jl"))
    end

    # Config system
    @testset "Expressions" begin
        include(joinpath(TEST_DIR, "test_expressions.jl"))
    end

    @testset "Rule Engine" begin
        include(joinpath(TEST_DIR, "test_rule_engine.jl"))
    end

    @testset "Scenarios" begin
        include(joinpath(TEST_DIR, "test_scenarios.jl"))
    end

    @testset "Success Criteria" begin
        include(joinpath(TEST_DIR, "test_success.jl"))
    end

    @testset "Experiment Runner" begin
        include(joinpath(TEST_DIR, "test_runner.jl"))
    end

    # Regression tests for recent bug fixes
    @testset "Recent Fixes" begin
        include(joinpath(TEST_DIR, "test_recent_fixes.jl"))
    end

    # Accounting identity invariants
    @testset "Accounting" begin
        include(joinpath(TEST_DIR, "test_accounting.jl"))
    end

    # Sector infrastructure (Phase B1)
    @testset "Sectors" begin
        include(joinpath(TEST_DIR, "test_sectors.jl"))
    end

    # AI Adoption (Phase B2)
    @testset "AI Adoption" begin
        include(joinpath(TEST_DIR, "test_ai_adoption.jl"))
    end

    # Public Ownership (Phase B3)
    @testset "Public Ownership" begin
        include(joinpath(TEST_DIR, "test_public_ownership.jl"))
    end

    # UBI Failure + Tax Decomposition (Phase B4)
    @testset "UBI Failure" begin
        include(joinpath(TEST_DIR, "test_ubi_failure.jl"))
    end

    # Wage Polarization (Phase B5)
    @testset "Wage Polarization" begin
        include(joinpath(TEST_DIR, "test_wage_polarization.jl"))
    end

    # Validation (heavier tests)
    @testset "Validation" begin
        @testset "Batch Stability" begin
            include(joinpath(TEST_DIR, "validation", "test_batch_stability.jl"))
        end

        @testset "Shocks" begin
            include(joinpath(TEST_DIR, "validation", "test_shocks.jl"))
        end
    end
end
