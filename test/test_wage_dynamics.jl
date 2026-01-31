# Tests for wage dynamics
# Run with: julia --project=. test/test_wage_dynamics.jl

using Test
using Random

# Include the module
include("../src/econsim/EconSim.jl")
using .EconSim

println("Running wage dynamics tests...")
println("=" ^ 60)

#==============================================================================#
# Test Fixtures
#==============================================================================#

"""Create a test economy with specified employment state."""
function create_test_economy(;
    n_firms::Int = 10,
    n_households::Int = 100,
    employed_fraction::Float64 = 0.9,
    base_wage::Float64 = 10.0,
    vacancy_per_firm::Int = 0
)
    firms = [Firm(
        id = i,
        wage_offer = base_wage,
        target_employees = 0,  # Will set after assigning workers
        employees = Int[],
        price = 15.0,
        productivity = 1.0
    ) for i in 1:n_firms]
    
    households = [Household(
        id = i,
        employed = false,
        wage = 0.0,
        reservation_wage = base_wage * 0.9,
        months_unemployed = 0
    ) for i in 1:n_households]
    
    # Assign workers to firms
    n_employed = round(Int, n_households * employed_fraction)
    workers_per_firm = n_employed ÷ n_firms
    
    worker_idx = 1
    for f in firms
        for _ in 1:workers_per_firm
            if worker_idx > n_households
                break
            end
            h = households[worker_idx]
            h.employed = true
            h.employer_id = f.id
            h.wage = f.wage_offer
            push!(f.employees, h.id)
            worker_idx += 1
        end
        # Set target = current employees + vacancy_per_firm
        f.target_employees = length(f.employees) + vacancy_per_firm
    end
    
    return firms, households
end

#==============================================================================#
# Test: Labor Market Tightness Calculation
#==============================================================================#

@testset "Labor Market Tightness" begin
    println("\n📊 Testing labor market tightness calculation...")
    
    # Test 1: Tight market (more vacancies than unemployed)
    @testset "Tight market (vacancies > unemployed)" begin
        firms, households = create_test_economy(
            n_firms = 10,
            n_households = 100,
            employed_fraction = 0.95,  # ~95 employed, ~5-10 unemployed (depends on rounding)
            vacancy_per_firm = 3       # 30 total vacancies
        )
        
        tightness = calculate_labor_market_tightness(firms, households)
        
        # With 10 unemployed and 30 vacancies: tightness = 3.0
        @test tightness > 1.0
        @test tightness >= 2.0  # More vacancies than workers
    end
    
    # Test 2: Slack market (more unemployed than vacancies)
    @testset "Slack market (unemployed > vacancies)" begin
        firms, households = create_test_economy(
            n_firms = 10,
            n_households = 100,
            employed_fraction = 0.8,   # 20 unemployed
            vacancy_per_firm = 0       # 0 vacancies (target = current)
        )
        
        # Manually set target to match current employees (no vacancies)
        for f in firms
            f.target_employees = length(f.employees)
        end
        
        tightness = calculate_labor_market_tightness(firms, households)
        
        # 0 vacancies / 20 unemployed = 0.0
        @test tightness < 0.5
        @test tightness ≈ 0.0 atol=0.1
    end
    
    # Test 3: Balanced market
    @testset "Balanced market" begin
        firms, households = create_test_economy(
            n_firms = 10,
            n_households = 100,
            employed_fraction = 0.9,   # 10 unemployed
            vacancy_per_firm = 1       # 10 vacancies
        )
        
        tightness = calculate_labor_market_tightness(firms, households)
        
        # 10 vacancies / 10 unemployed = 1.0
        @test tightness ≈ 1.0 atol=0.2  # Slight tolerance for rounding
    end
    
    # Test 4: Edge case - no unemployed (avoid division by zero)
    @testset "No unemployed (edge case)" begin
        firms, households = create_test_economy(
            n_firms = 10,
            n_households = 100,
            employed_fraction = 1.0,   # Everyone employed
            vacancy_per_firm = 5       # But still vacancies
        )
        
        tightness = calculate_labor_market_tightness(firms, households)
        
        # 50 vacancies / max(0, 1) = 50.0
        @test tightness >= 50.0
        @test !isnan(tightness)
        @test !isinf(tightness)
    end
    
    println("   ✅ Labor market tightness tests passed")
end

#==============================================================================#
# Test: Tight Market → Wages Rise
#==============================================================================#

@testset "Tight Market → Wages Rise" begin
    println("\n📈 Testing wage increases in tight market...")
    
    params = WageParams(
        base_wage = 10.0,
        min_wage = 5.0,
        wage_adjustment_speed = 0.05,
        max_wage_increase = 0.10,
        max_wage_decrease = 0.03,
        downward_stickiness = 0.3
    )
    
    # Create tight labor market
    firms, households = create_test_economy(
        n_firms = 10,
        n_households = 100,
        employed_fraction = 0.98,  # Only 2 unemployed
        vacancy_per_firm = 3       # 30 vacancies (tightness = 30/2 = 15)
    )
    
    # Record initial wages
    initial_wages = [f.wage_offer for f in firms]
    
    # Apply wage dynamics
    update_wages!(firms, households, params)
    
    # Check wages increased
    new_wages = [f.wage_offer for f in firms]
    
    @testset "All firms raise wages" begin
        for i in 1:length(firms)
            @test new_wages[i] > initial_wages[i]
        end
    end
    
    @testset "Wage increase respects max cap" begin
        for i in 1:length(firms)
            max_allowed = initial_wages[i] * (1.0 + params.max_wage_increase)
            @test new_wages[i] <= max_allowed * 1.001  # Small tolerance
        end
    end
    
    println("   ✅ Tight market wage increase tests passed")
end

#==============================================================================#
# Test: Slack Market → Wages Fall Slowly (Sticky)
#==============================================================================#

@testset "Slack Market → Wages Fall Slowly" begin
    println("\n📉 Testing sticky wage decreases in slack market...")
    
    params = WageParams(
        base_wage = 10.0,
        min_wage = 5.0,
        wage_adjustment_speed = 0.05,
        max_wage_increase = 0.10,
        max_wage_decrease = 0.03,
        downward_stickiness = 0.3
    )
    
    # Create slack labor market
    firms, households = create_test_economy(
        n_firms = 10,
        n_households = 100,
        employed_fraction = 0.7,  # 30 unemployed
        vacancy_per_firm = 0      # 0 vacancies (tightness = 0)
    )
    
    # Set targets to match current (no vacancies)
    for f in firms
        f.target_employees = length(f.employees)
    end
    
    # Record initial wages
    initial_wages = [f.wage_offer for f in firms]
    
    # Apply wage dynamics
    update_wages!(firms, households, params)
    
    new_wages = [f.wage_offer for f in firms]
    
    @testset "Wages decrease in slack market" begin
        for i in 1:length(firms)
            @test new_wages[i] < initial_wages[i]
        end
    end
    
    @testset "Downward stickiness limits decrease" begin
        for i in 1:length(firms)
            decrease_pct = (initial_wages[i] - new_wages[i]) / initial_wages[i]
            @test decrease_pct <= params.max_wage_decrease * 1.001
        end
    end
    
    @testset "Wages fall slower than they rise (stickiness)" begin
        # Compare adjustment rates:
        # Tight market: adjustment = speed * (tightness - 1.0)
        # Slack market: adjustment = speed * (0.5 - tightness) * stickiness
        # When both have same gap, slack adjustment should be ~0.3x of tight adjustment
        
        # Create tight scenario: many vacancies, few unemployed
        firms_tight, hh_tight = create_test_economy(
            n_firms = 1, n_households = 20,
            employed_fraction = 0.85,   # 3 unemployed
            vacancy_per_firm = 6        # 6 vacancies → tightness = 2.0
        )
        
        # Create slack scenario: no vacancies, many unemployed
        firms_slack, hh_slack = create_test_economy(
            n_firms = 1, n_households = 20,
            employed_fraction = 0.5,    # 10 unemployed
            vacancy_per_firm = 0        # 0 vacancies → tightness = 0.0
        )
        
        # Both start at same wage
        firms_tight[1].wage_offer = 10.0
        firms_slack[1].wage_offer = 10.0
        
        # Check tightness values are as expected
        tightness_tight = calculate_labor_market_tightness(firms_tight, hh_tight)
        tightness_slack = calculate_labor_market_tightness(firms_slack, hh_slack)
        
        @test tightness_tight > 1.0   # Tight market
        @test tightness_slack < 0.5   # Slack market
        
        update_wages!(firms_tight, hh_tight, params)
        update_wages!(firms_slack, hh_slack, params)
        
        wage_increase = firms_tight[1].wage_offer - 10.0
        wage_decrease = 10.0 - firms_slack[1].wage_offer
        
        # Both should have non-zero adjustments
        @test wage_increase > 0.0
        @test wage_decrease > 0.0
        
        # Wage decrease should be smaller due to stickiness
        # stickiness = 0.3 means decrease is ~30% of what increase would be
        @test wage_decrease < wage_increase
    end
    
    println("   ✅ Slack market sticky wage tests passed")
end

#==============================================================================#
# Test: Long-Term Unemployed Lower Reservation Wage
#==============================================================================#

@testset "Long-Term Unemployed Lower Reservation Wage" begin
    println("\n⏱️ Testing reservation wage decay for unemployed...")
    
    params = WageParams(
        base_wage = 10.0,
        min_wage = 5.0,
        reservation_decay_rate = 0.02,  # 2% per month
        reservation_premium = 1.05
    )
    
    # Create a single unemployed worker
    household = Household(
        id = 1,
        employed = false,
        wage = 0.0,
        reservation_wage = 10.0,
        months_unemployed = 0
    )
    
    households = [household]
    firms = [Firm(id = 1, target_employees = 0, employees = Int[])]
    
    initial_reservation = household.reservation_wage
    
    # Simulate multiple months of unemployment
    reservation_history = [initial_reservation]
    unemployment_history = [0]
    
    for month in 1:24
        update_wages!(firms, households, params)
        push!(reservation_history, household.reservation_wage)
        push!(unemployment_history, household.months_unemployed)
    end
    
    @testset "months_unemployed increments" begin
        @test household.months_unemployed == 24
        for i in 2:25
            @test unemployment_history[i] == i - 1
        end
    end
    
    @testset "Reservation wage decays over time" begin
        # Each month should be lower than previous
        for i in 2:length(reservation_history)
            @test reservation_history[i] <= reservation_history[i-1]
        end
    end
    
    @testset "Long-term decay is significant" begin
        # After 24 months, reservation wage should be notably lower
        @test household.reservation_wage < initial_reservation * 0.8
    end
    
    @testset "Reservation wage has a floor" begin
        # Floor = min_wage * 0.8 = 5.0 * 0.8 = 4.0
        floor = params.min_wage * 0.8
        @test household.reservation_wage >= floor
        
        # Simulate many more months to ensure floor holds
        for _ in 1:100
            update_wages!(firms, households, params)
        end
        @test household.reservation_wage >= floor - 0.001  # Small tolerance
    end
    
    println("   ✅ Reservation wage decay tests passed")
end

#==============================================================================#
# Test: Employed Workers Maintain Reservation Premium
#==============================================================================#

@testset "Employed Workers Reservation Premium" begin
    println("\n💼 Testing employed worker reservation wage...")
    
    params = WageParams(
        reservation_premium = 1.05
    )
    
    # Create employed worker
    household = Household(
        id = 1,
        employed = true,
        wage = 12.0,
        reservation_wage = 10.0,  # Old value, should update
        months_unemployed = 0
    )
    
    households = [household]
    firms = [Firm(id = 1, target_employees = 1, employees = [1], wage_offer = 12.0)]
    
    update_wages!(firms, households, params)
    
    @test household.reservation_wage ≈ 12.0 * 1.05 atol=0.001
    @test household.months_unemployed == 0  # Should stay at 0
    
    println("   ✅ Employed worker reservation tests passed")
end

#==============================================================================#
# Test: Wages Bounded by Productivity
#==============================================================================#

@testset "Wages Bounded by Productivity" begin
    println("\n🔒 Testing productivity-based wage bounds...")
    
    params = WageParams(
        base_wage = 10.0,
        min_wage = 5.0,
        max_wage_increase = 0.50  # Allow large increase to test bound
    )
    
    # Create firm with low productivity (can't afford high wages)
    firm = Firm(
        id = 1,
        wage_offer = 10.0,
        price = 12.0,           # $12 per unit
        productivity = 0.5,     # 0.5 units per worker
        target_employees = 5,
        employees = [1, 2, 3]   # 3 employees, 2 vacancies
    )
    
    # Max wage = 12.0 * 0.5 * 0.9 = 5.4
    # Current wage 10.0 exceeds this!
    
    households = [
        Household(id = 1, employed = true, wage = 10.0),
        Household(id = 2, employed = true, wage = 10.0),
        Household(id = 3, employed = true, wage = 10.0),
        Household(id = 4, employed = false),
        Household(id = 5, employed = false)
    ]
    
    update_wages!([firm], households, params)
    
    @testset "Wage clamped to productivity bound" begin
        max_productivity_wage = firm.price * firm.productivity * 0.9
        @test firm.wage_offer <= max_productivity_wage + 0.001
        @test firm.wage_offer ≈ 5.4 atol=0.01
    end
    
    @testset "Wage respects minimum" begin
        # Even with low productivity, can't go below min_wage
        # (in this case productivity bound > min_wage, so min doesn't bind)
        @test firm.wage_offer >= params.min_wage
    end
    
    # Test minimum wage binding
    @testset "Minimum wage binds when productivity bound is lower" begin
        low_prod_firm = Firm(
            id = 2,
            wage_offer = 6.0,
            price = 5.0,        # $5 per unit
            productivity = 0.5, # 0.5 units per worker
            target_employees = 2,
            employees = [1]
        )
        # Max productivity wage = 5.0 * 0.5 * 0.9 = 2.25 < min_wage = 5.0
        
        update_wages!([low_prod_firm], households, params)
        
        # Wage should be clamped to min_wage (5.0), not productivity (2.25)
        @test low_prod_firm.wage_offer ≈ params.min_wage atol=0.01
    end
    
    println("   ✅ Productivity bound tests passed")
end

#==============================================================================#
# Test: months_unemployed Increments Correctly
#==============================================================================#

@testset "months_unemployed Tracking" begin
    println("\n📅 Testing unemployment duration tracking...")
    
    params = WageParams()
    
    # Create mix of employed and unemployed
    households = [
        Household(id = 1, employed = true, wage = 10.0, months_unemployed = 0),
        Household(id = 2, employed = false, months_unemployed = 0),
        Household(id = 3, employed = false, months_unemployed = 5),
        Household(id = 4, employed = true, wage = 10.0, months_unemployed = 10)  # Was unemployed, now employed
    ]
    
    firms = [Firm(id = 1, target_employees = 2, employees = [1, 4], wage_offer = 10.0)]
    
    update_wages!(firms, households, params)
    
    @testset "Employed workers: months_unemployed unchanged" begin
        @test households[1].months_unemployed == 0  # Was 0, stays 0
        @test households[4].months_unemployed == 10 # Already employed, not reset by wage dynamics
        # Note: months_unemployed is reset to 0 during hiring in labor_market.jl
    end
    
    @testset "Unemployed workers: months_unemployed increments" begin
        @test households[2].months_unemployed == 1   # 0 → 1
        @test households[3].months_unemployed == 6   # 5 → 6
    end
    
    println("   ✅ Unemployment duration tracking tests passed")
end

#==============================================================================#
# Test: Neutral Market (No Change)
#==============================================================================#

@testset "Neutral Market → No Wage Change" begin
    println("\n⚖️ Testing stable wages in neutral market...")
    
    params = WageParams(
        wage_adjustment_speed = 0.05
    )
    
    # Create balanced market (tightness ≈ 0.75, which is in neutral zone)
    firms, households = create_test_economy(
        n_firms = 10,
        n_households = 100,
        employed_fraction = 0.9,  # 10 unemployed
        vacancy_per_firm = 0      # Start with no vacancies
    )
    
    # Set targets to create tightness of 0.75 (in neutral range 0.5-1.0)
    # Need 7-8 vacancies for 10 unemployed
    for (i, f) in enumerate(firms)
        if i <= 7
            f.target_employees = length(f.employees) + 1
        else
            f.target_employees = length(f.employees)
        end
    end
    
    initial_wages = [f.wage_offer for f in firms]
    
    update_wages!(firms, households, params)
    
    new_wages = [f.wage_offer for f in firms]
    
    @testset "Wages unchanged in neutral zone" begin
        for i in 1:length(firms)
            @test new_wages[i] ≈ initial_wages[i] atol=0.001
        end
    end
    
    println("   ✅ Neutral market stability tests passed")
end

#==============================================================================#
# Integration Test: Full Update Cycle
#==============================================================================#

@testset "Full Integration Test" begin
    println("\n🔄 Running full integration test...")
    
    rng = MersenneTwister(42)
    params = EconomyParams(n_households = 100, n_firms = 10)
    wage_params = WageParams()
    
    economy = initialize_economy(params, rng)
    
    # Run 12 months of wage dynamics
    initial_avg_wage = average_wage(economy.households)
    
    for month in 1:12
        update_wages!(economy.firms, economy.households, wage_params)
    end
    
    final_avg_wage = average_wage(economy.households)
    
    @testset "Economy remains stable" begin
        # Wages should be reasonable
        for f in economy.firms
            @test f.wage_offer >= wage_params.min_wage
            @test f.wage_offer <= f.price * f.productivity * 0.9
            @test !isnan(f.wage_offer)
            @test !isinf(f.wage_offer)
        end
        
        for h in economy.households
            @test h.reservation_wage > 0
            @test h.reservation_wage >= wage_params.min_wage * 0.8
            @test !isnan(h.reservation_wage)
            @test !isinf(h.reservation_wage)
            @test h.months_unemployed >= 0
        end
    end
    
    @testset "Employed workers have correct reservation" begin
        for h in economy.households
            if h.employed && h.wage > 0
                expected_reservation = h.wage * wage_params.reservation_premium
                @test h.reservation_wage ≈ expected_reservation atol=0.01
            end
        end
    end
    
    println("   ✅ Full integration test passed")
end

#==============================================================================#
# Summary
#==============================================================================#

println("\n" * "=" ^ 60)
println("All wage dynamics tests completed!")
println("=" ^ 60)
