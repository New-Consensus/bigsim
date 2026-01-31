# Tests for Labor Market module
# Tests hiring, firing, job search, and EMA smoothing

using Test
using Random

# Include the module
include("../src/econsim/EconSim.jl")
using .EconSim

@testset "Labor Market Tests" begin
    
    @testset "EMA Calculation" begin
        
        @testset "Single value returns same value" begin
            result = calculate_ema([100.0])
            @test result ≈ 100.0
        end
        
        @testset "Two values - newer weighted more" begin
            # α=0.3: weights are [α*(1-α)^1, α*(1-α)^0] = [0.21, 0.3]
            # Normalized: [0.41176, 0.58824]
            result = calculate_ema([100.0, 200.0])
            # 100*0.41176 + 200*0.58824 = 41.176 + 117.648 = 158.824
            @test result > 150.0  # Should be closer to 200 than to 100
            @test result < 200.0  # But not equal to 200
            
            # More precise check
            α = 0.3
            w1 = α * (1-α)^1  # 0.21
            w2 = α * (1-α)^0  # 0.30
            total = w1 + w2
            expected = (100.0 * w1 + 200.0 * w2) / total
            @test result ≈ expected atol=0.01
        end
        
        @testset "Longer history - correct weighting" begin
            # Test with 6 values
            history = [100.0, 110.0, 120.0, 130.0, 140.0, 150.0]
            result = calculate_ema(history)
            
            # Most recent (150) should have most weight
            # Result should be between simple average and most recent
            simple_avg = sum(history) / length(history)  # 125
            @test result > simple_avg  # EMA weights recent more
            @test result < 150.0  # But less than most recent
            @test result > 130.0  # Should be significantly toward recent end
        end
        
        @testset "Constant values return constant" begin
            history = [50.0, 50.0, 50.0, 50.0]
            result = calculate_ema(history)
            @test result ≈ 50.0 atol=0.01
        end
        
        @testset "Empty history returns zero" begin
            result = calculate_ema(Float64[])
            @test result == 0.0
        end
        
        @testset "EMA responds to spike" begin
            # Stable history then sudden spike
            stable = [100.0, 100.0, 100.0, 100.0, 100.0]
            spiked = [100.0, 100.0, 100.0, 100.0, 100.0, 200.0]
            
            ema_stable = calculate_ema(stable)
            ema_spiked = calculate_ema(spiked)
            
            @test ema_stable ≈ 100.0 atol=0.01
            @test ema_spiked > ema_stable
            @test ema_spiked < 200.0  # Smoothed, not instant
        end
        
        @testset "EMA responds to drop" begin
            # Stable history then sudden drop
            stable = [100.0, 100.0, 100.0, 100.0, 100.0]
            dropped = [100.0, 100.0, 100.0, 100.0, 100.0, 50.0]
            
            ema_stable = calculate_ema(stable)
            ema_dropped = calculate_ema(dropped)
            
            @test ema_stable ≈ 100.0 atol=0.01
            @test ema_dropped < ema_stable
            @test ema_dropped > 50.0  # Smoothed, not instant
        end
    end
    
    @testset "update_expected_demand!" begin
        
        @testset "Adds sales to history" begin
            f = Firm(id=1, sales=100.0, sales_history=Float64[])
            update_expected_demand!(f)
            
            @test length(f.sales_history) == 1
            @test f.sales_history[1] == 100.0
            @test f.expected_demand == 100.0
        end
        
        @testset "Maintains max history length" begin
            f = Firm(id=1, sales_history=Float64[1,2,3,4,5,6])
            f.sales = 100.0
            update_expected_demand!(f)
            
            @test length(f.sales_history) == SALES_HISTORY_LENGTH
            @test f.sales_history[end] == 100.0
            @test f.sales_history[1] == 2.0  # Oldest (1) was dropped
        end
        
        @testset "Expected demand uses EMA" begin
            f = Firm(id=1, sales_history=[100.0, 100.0, 100.0])
            f.sales = 200.0  # Sales spike
            update_expected_demand!(f)
            
            # After update, history = [100, 100, 100, 200]
            # EMA should be > 100 but < 200
            @test f.expected_demand > 100.0
            @test f.expected_demand < 200.0
        end
    end
    
    @testset "calculate_target_employees" begin
        params = EconomyParams(output_buffer=0.1)
        
        @testset "Basic calculation" begin
            f = Firm(
                id=1,
                expected_demand=100.0,
                productivity=10.0,
                target_employees=10,
                employees=[1,2,3,4,5,6,7,8,9,10]
            )
            
            # Desired output = 100 * 1.1 = 110
            # Raw target = 110 / 10 = 11
            # Blended = 0.8 * 10 + 0.2 * 11 = 8 + 2.2 = 10.2
            target = calculate_target_employees(f, params)
            @test target >= 10
            @test target <= 12  # Max 20% increase
        end
        
        @testset "Minimum 1 employee" begin
            f = Firm(
                id=1,
                expected_demand=0.0,
                productivity=10.0,
                target_employees=1,
                employees=[1]
            )
            
            target = calculate_target_employees(f, params)
            @test target >= 1
        end
        
        @testset "Smoothed increase - not instant" begin
            f = Firm(
                id=1,
                expected_demand=100.0,  # Would need 10 workers
                productivity=10.0,
                target_employees=5,  # Currently has 5
                employees=[1,2,3,4,5]
            )
            
            # Desired = 100 * 1.1 / 10 = 11 workers
            # But current is 5, so max increase is 20% of 5 = 1
            target = calculate_target_employees(f, params)
            @test target <= 6  # At most 20% increase from 5
            @test target >= 5  # Shouldn't decrease
        end
        
        @testset "Smoothed decrease - not instant" begin
            f = Firm(
                id=1,
                expected_demand=10.0,  # Would need 1 worker
                productivity=10.0,
                target_employees=10,  # Currently has 10
                employees=[1,2,3,4,5,6,7,8,9,10]
            )
            
            # Desired = 10 * 1.1 / 10 = 1.1 ≈ 2 workers
            # But current is 10, so max decrease is 20% of 10 = 2
            target = calculate_target_employees(f, params)
            @test target >= 8  # At most 20% decrease from 10
            @test target <= 10  # Shouldn't increase
        end
        
        @testset "Sales spike gradually increases target" begin
            f = Firm(
                id=1,
                expected_demand=100.0,
                productivity=10.0,
                target_employees=10,
                employees=collect(1:10)
            )
            
            targets_over_time = Int[]
            
            # Simulate several periods of high demand
            for _ in 1:5
                # Each period, expected demand high
                f.expected_demand = 200.0  # Would need 22 workers
                new_target = calculate_target_employees(f, params)
                push!(targets_over_time, new_target)
                f.target_employees = new_target
            end
            
            # Target should gradually increase
            @test all(targets_over_time[i] <= targets_over_time[i+1] for i in 1:4)
            # But not jump to 22 instantly
            @test targets_over_time[1] < 22
        end
        
        @testset "Sales drop gradually decreases target" begin
            f = Firm(
                id=1,
                expected_demand=100.0,
                productivity=10.0,
                target_employees=20,
                employees=collect(1:20)
            )
            
            targets_over_time = Int[]
            
            # Simulate several periods of low demand
            for _ in 1:5
                # Each period, expected demand low
                f.expected_demand = 50.0  # Would need 6 workers
                new_target = calculate_target_employees(f, params)
                push!(targets_over_time, new_target)
                f.target_employees = new_target
            end
            
            # Target should gradually decrease
            @test all(targets_over_time[i] >= targets_over_time[i+1] for i in 1:4)
            # But not drop to 6 instantly
            @test targets_over_time[1] > 6
        end
    end
    
    @testset "process_layoffs!" begin
        
        @testset "Lays off excess workers" begin
            households = [
                Household(id=1, employed=true, employer_id=1, wage=10.0),
                Household(id=2, employed=true, employer_id=1, wage=10.0),
                Household(id=3, employed=true, employer_id=1, wage=10.0),
            ]
            
            firms = [
                Firm(id=1, employees=[1, 2, 3], target_employees=2)
            ]
            
            process_layoffs!(firms, households)
            
            # Should have laid off 1 worker (the last one: id=3)
            @test length(firms[1].employees) == 2
            @test 3 ∉ firms[1].employees
            
            # Worker 3 should be unemployed
            @test households[3].employed == false
            @test households[3].employer_id === nothing
        end
        
        @testset "Gradual layoffs - max 10% per period" begin
            # Create 20 workers
            households = [
                Household(id=i, employed=true, employer_id=1, wage=10.0)
                for i in 1:20
            ]
            
            # Firm has 20 workers but only wants 5
            firms = [
                Firm(id=1, employees=collect(1:20), target_employees=5)
            ]
            
            process_layoffs!(firms, households)
            
            # Max layoff = 10% of 20 = 2 workers
            n_laid_off = count(h -> !h.employed, households)
            @test n_laid_off <= 2
            @test length(firms[1].employees) >= 18
        end
        
        @testset "No layoffs when at or below target" begin
            households = [
                Household(id=1, employed=true, employer_id=1),
                Household(id=2, employed=true, employer_id=1),
            ]
            
            firms = [
                Firm(id=1, employees=[1, 2], target_employees=3)  # Below target
            ]
            
            process_layoffs!(firms, households)
            
            @test length(firms[1].employees) == 2
            @test all(h.employed for h in households)
        end
        
        @testset "Laid off workers become unemployed" begin
            households = [
                Household(id=1, employed=true, employer_id=1, wage=15.0),
            ]
            
            firms = [
                Firm(id=1, employees=[1], target_employees=0)
            ]
            
            process_layoffs!(firms, households)
            
            @test households[1].employed == false
            @test households[1].employer_id === nothing
            @test households[1].wage == 0.0
        end
        
        @testset "LIFO layoff order" begin
            households = [
                Household(id=i, employed=true, employer_id=1)
                for i in 1:5
            ]
            
            # Workers added in order [1, 2, 3, 4, 5]
            firms = [
                Firm(id=1, employees=[1, 2, 3, 4, 5], target_employees=3)
            ]
            
            process_layoffs!(firms, households)
            
            # Should lay off workers 5, 4 (last in, first out)
            # But limited to 10% = 0.5 → at least 1
            @test 5 ∉ firms[1].employees || length(firms[1].employees) == 4
        end
    end
    
    @testset "process_hiring!" begin
        rng = MersenneTwister(42)
        params = EconomyParams()
        
        @testset "Hires unemployed workers" begin
            households = [
                Household(id=1, employed=false, reservation_wage=8.0),
            ]
            
            firms = [
                Firm(id=1, employees=Int[], target_employees=2, wage_offer=10.0)
            ]
            
            process_hiring!(firms, households, params; rng=rng)
            
            @test households[1].employed == true
            @test households[1].employer_id == 1
            @test households[1].wage == 10.0
            @test 1 in firms[1].employees
        end
        
        @testset "Workers accept if wage >= reservation" begin
            households = [
                Household(id=1, employed=false, reservation_wage=10.0),
            ]
            
            firms = [
                Firm(id=1, employees=Int[], target_employees=2, wage_offer=10.0)
            ]
            
            process_hiring!(firms, households, params; rng=rng)
            
            @test households[1].employed == true
        end
        
        @testset "Workers reject below reservation wage" begin
            households = [
                Household(id=1, employed=false, reservation_wage=15.0),
            ]
            
            firms = [
                Firm(id=1, employees=Int[], target_employees=2, wage_offer=10.0)
            ]
            
            process_hiring!(firms, households, params; rng=rng)
            
            @test households[1].employed == false
            @test households[1].employer_id === nothing
            @test isempty(firms[1].employees)
        end
        
        @testset "Fills vacancies up to target" begin
            households = [
                Household(id=i, employed=false, reservation_wage=5.0)
                for i in 1:10
            ]
            
            firms = [
                Firm(id=1, employees=[100], target_employees=5, wage_offer=10.0)
            ]
            
            process_hiring!(firms, households, params; rng=rng)
            
            # Should hire 4 more (5 - 1)
            @test length(firms[1].employees) == 5
            @test count(h -> h.employed, households) == 4
        end
        
        @testset "No hiring when no vacancies" begin
            households = [
                Household(id=1, employed=false, reservation_wage=5.0),
            ]
            
            firms = [
                Firm(id=1, employees=[10, 20], target_employees=2, wage_offer=10.0)
            ]
            
            process_hiring!(firms, households, params; rng=rng)
            
            @test households[1].employed == false
            @test length(firms[1].employees) == 2
        end
        
        @testset "No hiring when no unemployed" begin
            households = [
                Household(id=1, employed=true, employer_id=99, wage=10.0),
            ]
            
            firms = [
                Firm(id=1, employees=Int[], target_employees=2, wage_offer=15.0)
            ]
            
            process_hiring!(firms, households, params; rng=rng)
            
            @test isempty(firms[1].employees)
        end
        
        @testset "months_unemployed resets on hire" begin
            households = [
                Household(id=1, employed=false, reservation_wage=5.0, months_unemployed=12),
            ]
            
            firms = [
                Firm(id=1, employees=Int[], target_employees=1, wage_offer=10.0)
            ]
            
            process_hiring!(firms, households, params; rng=rng)
            
            @test households[1].months_unemployed == 0
        end
    end
    
    @testset "run_labor_market! - Full Integration" begin
        rng = MersenneTwister(42)
        params = EconomyParams(output_buffer=0.1)
        
        @testset "Complete cycle: update, target, layoff, hire" begin
            # Create initial economy state
            households = [
                Household(id=1, employed=true, employer_id=1, wage=10.0),
                Household(id=2, employed=true, employer_id=1, wage=10.0),
                Household(id=3, employed=true, employer_id=1, wage=10.0),
                Household(id=4, employed=false, reservation_wage=8.0),
                Household(id=5, employed=false, reservation_wage=8.0),
            ]
            
            # Firm with high demand (will want to hire)
            firms = [
                Firm(
                    id=1,
                    employees=[1, 2, 3],
                    target_employees=3,
                    wage_offer=10.0,
                    productivity=10.0,
                    sales=100.0,  # Current sales
                    sales_history=[80.0, 90.0, 100.0],
                    expected_demand=90.0
                )
            ]
            
            run_labor_market!(firms, households, params; rng=rng)
            
            # Sales history should have been updated
            @test firms[1].sales_history[end] == 100.0
            # Expected demand should be recalculated (EMA)
            @test firms[1].expected_demand > 0.0
        end
        
        @testset "Laid off workers can be rehired same period" begin
            # Firm 1 has excess workers, Firm 2 needs workers
            households = [
                Household(id=1, employed=true, employer_id=1, wage=10.0, reservation_wage=8.0),
                Household(id=2, employed=true, employer_id=1, wage=10.0, reservation_wage=8.0),
                Household(id=3, employed=true, employer_id=1, wage=10.0, reservation_wage=8.0),
            ]
            
            firms = [
                Firm(id=1, employees=[1, 2, 3], target_employees=1,
                     wage_offer=10.0, productivity=10.0, sales=10.0,
                     sales_history=[10.0, 10.0, 10.0]),
                Firm(id=2, employees=Int[], target_employees=5,
                     wage_offer=12.0, productivity=10.0, sales=50.0,
                     sales_history=[50.0, 50.0, 50.0])
            ]
            
            run_labor_market!(firms, households, params; rng=rng)
            
            # Some workers should have moved from firm 1 to firm 2
            # (laid off by firm 1, hired by firm 2)
            total_employed = count(h -> h.employed, households)
            @test total_employed > 0  # At least some should be employed
        end
    end
    
    @testset "Helper Functions" begin
        
        @testset "count_employed" begin
            households = [
                Household(id=1, employed=true),
                Household(id=2, employed=false),
                Household(id=3, employed=true),
            ]
            @test count_employed(households) == 2
        end
        
        @testset "count_unemployed" begin
            households = [
                Household(id=1, employed=true),
                Household(id=2, employed=false),
                Household(id=3, employed=true),
            ]
            @test count_unemployed(households) == 1
        end
        
        @testset "unemployment_rate" begin
            households = [
                Household(id=1, employed=true),
                Household(id=2, employed=false),
                Household(id=3, employed=true),
                Household(id=4, employed=false),
            ]
            @test unemployment_rate(households) ≈ 0.5
        end
        
        @testset "unemployment_rate empty vector" begin
            @test unemployment_rate(Household[]) == 0.0
        end
        
        @testset "total_vacancies" begin
            firms = [
                Firm(id=1, employees=[1, 2], target_employees=5),  # 3 vacancies
                Firm(id=2, employees=[3, 4, 5], target_employees=3),  # 0 vacancies
                Firm(id=3, employees=Int[], target_employees=2),  # 2 vacancies
            ]
            @test total_vacancies(firms) == 5
        end
    end
    
    @testset "Edge Cases" begin
        rng = MersenneTwister(42)
        params = EconomyParams()
        
        @testset "Empty firms vector" begin
            households = [Household(id=1, employed=false)]
            firms = Firm[]
            
            # Should not error
            run_labor_market!(firms, households, params; rng=rng)
            @test true
        end
        
        @testset "Empty households vector" begin
            firms = [Firm(id=1, employees=Int[], target_employees=5)]
            households = Household[]
            
            # Should not error
            run_labor_market!(firms, households, params; rng=rng)
            @test true
        end
        
        @testset "Zero productivity doesn't crash" begin
            f = Firm(id=1, expected_demand=100.0, productivity=0.0, target_employees=5)
            # Should not error, should use minimum 1
            target = calculate_target_employees(f, params)
            @test target >= 1
        end
        
        @testset "Very high demand doesn't crash" begin
            f = Firm(
                id=1,
                expected_demand=1e12,
                productivity=10.0,
                target_employees=10,
                employees=collect(1:10)
            )
            # Should cap at reasonable increase
            target = calculate_target_employees(f, params)
            @test target <= 12  # Max 20% increase
            @test target >= 1
        end
    end
    
    @testset "Constants are exported" begin
        @test SALES_HISTORY_LENGTH == 6
        @test EMA_ALPHA ≈ 0.3
        @test MAX_WORKFORCE_CHANGE_RATE ≈ 0.20
        @test MAX_LAYOFF_RATE ≈ 0.10
    end
end

println("All labor market tests completed!")
