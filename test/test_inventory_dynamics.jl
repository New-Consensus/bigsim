# Tests for inventory dynamics module

using Test

# Include the EconSim module
include(joinpath(@__DIR__, "..", "src", "econsim", "EconSim.jl"))
using .EconSim

# Include the inventory dynamics (not yet exported)
include(joinpath(@__DIR__, "..", "src", "econsim", "dynamics", "inventory_dynamics.jl"))

@testset "Inventory Dynamics" begin
    
    @testset "calculate_avg_sales" begin
        # Test with sales_history
        firm = Firm(
            id = 1,
            sales_history = [10.0, 12.0, 8.0],
            expected_demand = 5.0
        )
        @test calculate_avg_sales(firm) == 10.0  # Mean of [10, 12, 8]
        
        # Test with empty sales_history, uses expected_demand
        firm2 = Firm(
            id = 2,
            sales_history = Float64[],
            expected_demand = 15.0
        )
        @test calculate_avg_sales(firm2) == 15.0
        
        # Test with zero sales_history, uses expected_demand
        firm3 = Firm(
            id = 3,
            sales_history = [0.0, 0.0],
            expected_demand = 7.0
        )
        @test calculate_avg_sales(firm3) == 7.0
        
        # Test with nothing available, uses MIN_AVG_SALES
        firm4 = Firm(
            id = 4,
            sales_history = Float64[],
            expected_demand = 0.0
        )
        @test calculate_avg_sales(firm4) == 0.001
    end
    
    @testset "calculate_production_adjustment" begin
        params = InventoryParams()  # defaults: target=2.0, min=0.5, max=4.0, speed=0.2
        
        # At target: no adjustment
        @test calculate_production_adjustment(2.0, params) == 0.0
        
        # Urgent low (coverage < 0.5): +30%
        adj_urgent_low = calculate_production_adjustment(0.3, params)
        @test adj_urgent_low ≈ 0.3  # 0.2 * 1.5 = 0.3
        
        # Edge case: exactly at min_months
        adj_at_min = calculate_production_adjustment(0.5, params)
        @test adj_at_min > 0.0  # Still needs increase (below target)
        
        # Gradual low (0.5 < coverage < 2.0)
        # coverage = 1.0, gap_ratio = (2-1)/2 = 0.5, adjustment = 0.2 * 0.5 = 0.1
        adj_gradual_low = calculate_production_adjustment(1.0, params)
        @test adj_gradual_low ≈ 0.1
        
        # Gradual low near target
        # coverage = 1.8, gap_ratio = (2-1.8)/2 = 0.1, adjustment = 0.2 * 0.1 = 0.02
        adj_near_target = calculate_production_adjustment(1.8, params)
        @test adj_near_target ≈ 0.02
        
        # Urgent high (coverage > 4.0): -30%
        adj_urgent_high = calculate_production_adjustment(5.0, params)
        @test adj_urgent_high ≈ -0.3  # -0.2 * 1.5 = -0.3
        
        # Gradual high (2.0 < coverage < 4.0)
        # coverage = 3.0, gap_ratio = (3-2)/2 = 0.5, adjustment = -0.2 * 0.5 = -0.1
        adj_gradual_high = calculate_production_adjustment(3.0, params)
        @test adj_gradual_high ≈ -0.1
        
        # Test boundary: exactly at max_months
        adj_at_max = calculate_production_adjustment(4.0, params)
        @test adj_at_max < 0.0  # Should decrease (above target)
        @test adj_at_max > -0.3  # Not urgent yet
    end
    
    @testset "update_production_target! - Low Inventory" begin
        params = InventoryParams()
        
        # Scenario: Very low inventory triggers urgent increase
        firm = Firm(
            id = 1,
            inventory = 5.0,
            sales_history = [20.0, 20.0, 20.0],  # avg = 20
            target_employees = 10
        )
        # coverage = 5/20 = 0.25 months (< 0.5, urgent)
        
        initial_target = firm.target_employees
        adjustment = update_production_target!(firm, params)
        
        @test adjustment ≈ 0.3  # Urgent +30%
        @test firm.target_employees > initial_target
        @test firm.target_employees == 13  # 10 * 1.3 = 13
    end
    
    @testset "update_production_target! - High Inventory" begin
        params = InventoryParams()
        
        # Scenario: Very high inventory triggers urgent decrease
        firm = Firm(
            id = 1,
            inventory = 100.0,
            sales_history = [10.0, 10.0, 10.0],  # avg = 10
            target_employees = 20
        )
        # coverage = 100/10 = 10 months (> 4.0, urgent)
        
        initial_target = firm.target_employees
        adjustment = update_production_target!(firm, params)
        
        @test adjustment ≈ -0.3  # Urgent -30%
        @test firm.target_employees < initial_target
        @test firm.target_employees == 14  # 20 * 0.7 = 14
    end
    
    @testset "update_production_target! - At Target" begin
        params = InventoryParams()
        
        # Scenario: Inventory at target level
        firm = Firm(
            id = 1,
            inventory = 40.0,
            sales_history = [20.0, 20.0, 20.0],  # avg = 20
            target_employees = 15
        )
        # coverage = 40/20 = 2.0 months (exactly at target)
        
        initial_target = firm.target_employees
        adjustment = update_production_target!(firm, params)
        
        @test adjustment == 0.0  # No adjustment needed
        @test firm.target_employees == initial_target
    end
    
    @testset "update_production_target! - Gradual Adjustments" begin
        params = InventoryParams()
        
        # Below target (gradual increase)
        firm_low = Firm(
            id = 1,
            inventory = 10.0,
            sales_history = [10.0, 10.0, 10.0],  # avg = 10
            target_employees = 10
        )
        # coverage = 10/10 = 1.0 month (gradual increase zone)
        
        adjustment_low = update_production_target!(firm_low, params)
        @test adjustment_low ≈ 0.1  # (2-1)/2 * 0.2 = 0.1
        @test firm_low.target_employees == 11  # 10 * 1.1 = 11
        
        # Above target (gradual decrease)
        firm_high = Firm(
            id = 2,
            inventory = 30.0,
            sales_history = [10.0, 10.0, 10.0],  # avg = 10
            target_employees = 10
        )
        # coverage = 30/10 = 3.0 months (gradual decrease zone)
        
        adjustment_high = update_production_target!(firm_high, params)
        @test adjustment_high ≈ -0.1  # (3-2)/2 * 0.2 = -0.1
        @test firm_high.target_employees == 9  # 10 * 0.9 = 9
    end
    
    @testset "update_production_target! - Minimum Bound" begin
        params = InventoryParams()
        
        # Scenario: Prevent target from going below 1
        firm = Firm(
            id = 1,
            inventory = 1000.0,
            sales_history = [10.0],
            target_employees = 1  # Already at minimum
        )
        # coverage = 1000/10 = 100 months (extremely high)
        
        update_production_target!(firm, params)
        
        @test firm.target_employees >= 1  # Can't go below 1
    end
    
    @testset "update_production_target! - Adjustment Speed Limits" begin
        params = InventoryParams(production_adjustment_speed = 0.2)
        
        # Gradual adjustments should not exceed 20% (non-urgent)
        firm = Firm(
            id = 1,
            inventory = 5.0,  # Very low but not critical
            sales_history = [5.0, 5.0, 5.0],  # avg = 5, coverage = 1.0
            target_employees = 100
        )
        # coverage = 5/5 = 1.0 month (below target, gradual)
        
        adjustment = update_production_target!(firm, params)
        
        # Gap ratio = (2-1)/2 = 0.5, adjustment = 0.2 * 0.5 = 0.1 (10%)
        @test adjustment ≈ 0.1
        @test abs(adjustment) <= params.production_adjustment_speed
        
        # Urgent adjustments can exceed normal speed (30% = 1.5x)
        firm_urgent = Firm(
            id = 2,
            inventory = 2.0,
            sales_history = [10.0, 10.0, 10.0],  # avg = 10
            target_employees = 100
        )
        # coverage = 2/10 = 0.2 months (critical, urgent)
        
        adjustment_urgent = update_production_target!(firm_urgent, params)
        @test adjustment_urgent ≈ 0.3  # Urgent: 0.2 * 1.5 = 0.3
        @test adjustment_urgent > params.production_adjustment_speed  # Exceeds normal limit
    end
    
    @testset "apply_inventory_depreciation! - Single Firm" begin
        params = InventoryParams(depreciation_rate = 0.02)
        
        firm = Firm(id = 1, inventory = 100.0)
        
        apply_inventory_depreciation!(firm, params)
        
        @test firm.inventory ≈ 98.0  # 100 * (1 - 0.02) = 98
    end
    
    @testset "apply_inventory_depreciation! - Multiple Firms" begin
        params = InventoryParams(depreciation_rate = 0.02)
        
        firms = [
            Firm(id = 1, inventory = 100.0),
            Firm(id = 2, inventory = 50.0),
            Firm(id = 3, inventory = 200.0)
        ]
        
        apply_inventory_depreciation!(firms, params)
        
        @test firms[1].inventory ≈ 98.0
        @test firms[2].inventory ≈ 49.0
        @test firms[3].inventory ≈ 196.0
    end
    
    @testset "apply_inventory_depreciation! - Over Multiple Periods" begin
        params = InventoryParams(depreciation_rate = 0.02)
        
        firm = Firm(id = 1, inventory = 100.0)
        
        # Apply depreciation for 12 months
        for _ in 1:12
            apply_inventory_depreciation!(firm, params)
        end
        
        # Expected: 100 * (0.98)^12 ≈ 78.49
        expected = 100.0 * (1.0 - 0.02)^12
        @test firm.inventory ≈ expected atol=0.01
    end
    
    @testset "apply_inventory_depreciation! - Zero Inventory" begin
        params = InventoryParams(depreciation_rate = 0.02)
        
        firm = Firm(id = 1, inventory = 0.0)
        
        apply_inventory_depreciation!(firm, params)
        
        @test firm.inventory == 0.0  # Stays at zero
    end
    
    @testset "apply_inventory_depreciation! - Non-negative Enforcement" begin
        params = InventoryParams(depreciation_rate = 0.5)  # Aggressive 50%
        
        firm = Firm(id = 1, inventory = 1.0)
        
        # Apply many times
        for _ in 1:100
            apply_inventory_depreciation!(firm, params)
        end
        
        @test firm.inventory >= 0.0  # Never negative
    end
    
    @testset "calculate_inventory_coverage" begin
        firm = Firm(
            id = 1,
            inventory = 30.0,
            sales_history = [10.0, 10.0, 10.0]
        )
        
        coverage = calculate_inventory_coverage(firm)
        @test coverage ≈ 3.0  # 30 / 10 = 3 months
        
        # With zero sales, should use MIN_AVG_SALES
        firm_zero = Firm(
            id = 2,
            inventory = 10.0,
            sales_history = Float64[],
            expected_demand = 0.0
        )
        
        coverage_zero = calculate_inventory_coverage(firm_zero)
        @test coverage_zero ≈ 10.0 / 0.001  # Uses minimum
    end
    
    @testset "update_all_production_targets!" begin
        params = InventoryParams()
        
        firms = [
            Firm(id = 1, inventory = 4.0, sales_history = [10.0, 10.0], target_employees = 10),   # Low: urgent increase (coverage = 0.4 < 0.5)
            Firm(id = 2, inventory = 40.0, sales_history = [20.0, 20.0], target_employees = 15), # At target (coverage = 2.0)
            Firm(id = 3, inventory = 100.0, sales_history = [10.0, 10.0], target_employees = 20) # High: urgent decrease (coverage = 10.0)
        ]
        
        adjustments = update_all_production_targets!(firms, params)
        
        @test length(adjustments) == 3
        @test adjustments[1] ≈ 0.3   # Urgent increase (coverage = 0.4 < 0.5)
        @test adjustments[2] == 0.0  # At target (coverage = 2.0)
        @test adjustments[3] ≈ -0.3  # Urgent decrease (coverage = 10.0 > 4.0)
        
        @test firms[1].target_employees == 13  # 10 * 1.3 = 13
        @test firms[2].target_employees == 15  # No change
        @test firms[3].target_employees == 14  # 20 * 0.7 = 14
    end
    
    @testset "inventory_statistics" begin
        firms = [
            Firm(id = 1, inventory = 100.0, sales_history = [50.0, 50.0]),  # coverage = 2.0
            Firm(id = 2, inventory = 25.0, sales_history = [50.0, 50.0]),   # coverage = 0.5 (low)
            Firm(id = 3, inventory = 200.0, sales_history = [50.0, 50.0])   # coverage = 4.0 (high)
        ]
        
        stats = inventory_statistics(firms)
        
        @test stats.total_inventory == 325.0
        @test stats.avg_inventory ≈ 325.0 / 3
        @test stats.avg_coverage ≈ (2.0 + 0.5 + 4.0) / 3
        @test stats.low_coverage_count == 1   # firm 2 with coverage 0.5
        @test stats.high_coverage_count == 1  # firm 3 with coverage 4.0
    end
    
    @testset "inventory_statistics - Empty Firms" begin
        stats = inventory_statistics(Firm[])
        
        @test stats.total_inventory == 0.0
        @test stats.avg_inventory == 0.0
        @test stats.avg_coverage == 0.0
        @test stats.low_coverage_count == 0
        @test stats.high_coverage_count == 0
    end
    
    @testset "Integration: Full Cycle" begin
        params = InventoryParams()
        
        # Create a firm with moderate inventory
        firm = Firm(
            id = 1,
            inventory = 50.0,
            sales_history = [20.0, 25.0, 22.0],  # avg ≈ 22.33
            target_employees = 10
        )
        
        # Initial coverage ≈ 50 / 22.33 ≈ 2.24 months (slightly above target)
        initial_coverage = calculate_inventory_coverage(firm)
        @test initial_coverage > 2.0
        @test initial_coverage < 4.0
        
        # Should gradually decrease production
        adjustment = update_production_target!(firm, params)
        @test adjustment < 0.0  # Decrease
        @test adjustment > -0.3  # Not urgent
        
        # Apply depreciation
        apply_inventory_depreciation!(firm, params)
        @test firm.inventory < 50.0  # Decreased
        
        # Re-calculate coverage (lower due to depreciation)
        new_coverage = calculate_inventory_coverage(firm)
        @test new_coverage < initial_coverage
    end
    
    @testset "Edge Cases: Custom Parameters" begin
        # Test with very aggressive parameters
        aggressive_params = InventoryParams(
            target_months = 1.0,
            min_months = 0.25,
            max_months = 2.0,
            depreciation_rate = 0.10,  # 10% depreciation
            production_adjustment_speed = 0.5  # 50% max adjustment
        )
        
        firm = Firm(
            id = 1,
            inventory = 10.0,
            sales_history = [100.0],  # coverage = 0.1 months (critical)
            target_employees = 10
        )
        
        # Should trigger urgent increase with 50% * 1.5 = 75%
        adjustment = update_production_target!(firm, aggressive_params)
        @test adjustment ≈ 0.75
        @test firm.target_employees == 18  # 10 * 1.75 = 17.5 → 18
        
        # Test aggressive depreciation
        firm2 = Firm(id = 2, inventory = 100.0)
        apply_inventory_depreciation!(firm2, aggressive_params)
        @test firm2.inventory ≈ 90.0  # 100 * 0.9
    end
    
    @testset "Boundary: Coverage Exactly at Thresholds" begin
        params = InventoryParams()
        
        # Exactly at min_months boundary (0.5)
        firm_at_min = Firm(
            id = 1,
            inventory = 5.0,
            sales_history = [10.0],  # coverage = 0.5 exactly
            target_employees = 10
        )
        
        adj_at_min = update_production_target!(firm_at_min, params)
        # At exactly 0.5, it's NOT < 0.5, so it falls into gradual zone
        # gap_ratio = (2 - 0.5) / 2 = 0.75, adjustment = 0.2 * 0.75 = 0.15
        @test adj_at_min ≈ 0.15
        
        # Exactly at max_months boundary (4.0)
        firm_at_max = Firm(
            id = 2,
            inventory = 40.0,
            sales_history = [10.0],  # coverage = 4.0 exactly
            target_employees = 10
        )
        
        adj_at_max = update_production_target!(firm_at_max, params)
        # At exactly 4.0, it's NOT > 4.0, so it falls into gradual zone
        # gap_ratio = (4 - 2) / 2 = 1.0, adjustment = -0.2 * 1.0 = -0.2
        @test adj_at_max ≈ -0.2
    end
    
end

println("\n✅ All inventory dynamics tests completed!")
