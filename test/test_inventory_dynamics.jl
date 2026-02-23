# Tests for inventory dynamics module

using Test

include(joinpath(@__DIR__, "..", "src", "econsim", "EconSim.jl"))
using .EconSim

# Include non-exported inventory helpers
include(joinpath(@__DIR__, "..", "src", "econsim", "dynamics", "inventory_dynamics.jl"))

@testset "Inventory Dynamics" begin
    @testset "calculate_avg_sales" begin
        @test calculate_avg_sales(Firm(id=1, sales_history=[10.0, 12.0, 8.0], expected_demand=5.0)) == 10.0
        @test calculate_avg_sales(Firm(id=2, sales_history=Float64[], expected_demand=15.0)) == 15.0
        @test calculate_avg_sales(Firm(id=3, sales_history=[0.0, 0.0], expected_demand=7.0)) == 7.0
        @test calculate_avg_sales(Firm(id=4, sales_history=Float64[], expected_demand=0.0)) == 0.001
    end

    @testset "calculate_production_adjustment" begin
        params = InventoryParams() # target_months = 1.5 by default

        @test calculate_production_adjustment(1.5, params) == 0.0
        @test calculate_production_adjustment(0.3, params) ≈ 0.3
        @test calculate_production_adjustment(1.0, params) ≈ 0.0666666667 atol=1e-8
        @test calculate_production_adjustment(1.8, params) ≈ -0.04 atol=1e-8
        @test calculate_production_adjustment(5.0, params) ≈ -0.3
    end

    @testset "update_production_target! adjusts expected_demand (not staffing)" begin
        params = InventoryParams()
        firm = Firm(
            id = 1,
            inventory = 5.0,
            sales_history = [20.0, 20.0, 20.0],
            expected_demand = 100.0,
            target_employees = 10,
        )

        adjustment = update_production_target!(firm, params)

        @test adjustment ≈ 0.3 # urgent low inventory signal
        @test firm.target_employees == 10
        @test firm.expected_demand ≈ 105.0 # inventory adjustment capped at +5%
    end

    @testset "demand pressure input is capped and blended" begin
        params = InventoryParams(
            target_months = 1.5,
            demand_pressure_cap = 0.15,
            demand_pressure_inventory_weight = 0.2,
            expected_demand_adjustment_cap = 0.06,
        )

        # At-target inventory => no inventory adjustment, only pressure signal.
        base = Firm(
            id = 1,
            inventory = 150.0,
            sales_history = [100.0],
            expected_demand = 100.0,
        )
        update_production_target!(base, params; demand_pressure=2.0)
        @test base.expected_demand ≈ 103.0 # pressure_gap capped to +0.15 => +3%

        # Combined inventory and pressure update is capped by expected_demand_adjustment_cap.
        capped = Firm(
            id = 2,
            inventory = 10.0,
            sales_history = [50.0],
            expected_demand = 100.0,
        )
        update_production_target!(capped, params; demand_pressure=2.0)
        @test capped.expected_demand ≈ 106.0 # 5% + 3% would be 8%, capped to 6%

        weak = Firm(
            id = 3,
            inventory = 150.0,
            sales_history = [100.0],
            expected_demand = 100.0,
        )
        update_production_target!(weak, params; demand_pressure=0.0)
        @test weak.expected_demand ≈ 97.0 # pressure_gap capped to -0.15 => -3%
    end

    @testset "update_all_production_targets!" begin
        params = InventoryParams()

        firms = [
            Firm(id=1, inventory=4.0, sales_history=[10.0, 10.0], expected_demand=100.0),  # urgent increase
            Firm(id=2, inventory=15.0, sales_history=[10.0, 10.0], expected_demand=100.0), # at target
            Firm(id=3, inventory=100.0, sales_history=[10.0, 10.0], expected_demand=100.0),# urgent decrease
        ]

        adjustments = update_all_production_targets!(firms, params)

        @test length(adjustments) == 3
        @test adjustments[1] ≈ 0.3
        @test adjustments[2] == 0.0
        @test adjustments[3] ≈ -0.3

        @test firms[1].expected_demand > 100.0
        @test firms[2].expected_demand == 100.0
        @test firms[3].expected_demand < 100.0
    end

    @testset "depreciation" begin
        params = InventoryParams(depreciation_rate = 0.02)
        firm = Firm(id = 1, inventory = 100.0)

        apply_inventory_depreciation!(firm, params)
        @test firm.inventory ≈ 98.0

        for _ in 1:12
            apply_inventory_depreciation!(firm, params)
        end
        @test firm.inventory > 0.0

        firms = [Firm(id=1, inventory=100.0), Firm(id=2, inventory=50.0)]
        apply_inventory_depreciation!(firms, params)
        @test firms[1].inventory ≈ 98.0
        @test firms[2].inventory ≈ 49.0
    end

    @testset "coverage and stats" begin
        firm = Firm(id=1, inventory=30.0, sales_history=[10.0, 10.0, 10.0])
        @test calculate_inventory_coverage(firm) ≈ 3.0

        firms = [
            Firm(id=1, inventory=100.0, sales_history=[50.0, 50.0]),
            Firm(id=2, inventory=25.0, sales_history=[50.0, 50.0]),
            Firm(id=3, inventory=200.0, sales_history=[50.0, 50.0]),
        ]
        stats = inventory_statistics(firms)

        @test stats.total_inventory == 325.0
        @test stats.avg_inventory ≈ 325.0 / 3
        @test stats.avg_coverage ≈ (2.0 + 0.5 + 4.0) / 3
        @test stats.low_coverage_count == 1
        @test stats.high_coverage_count == 1
    end
end

println("\n✅ All inventory dynamics tests completed!")
