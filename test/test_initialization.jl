# Tests for EconSim initialization (Chunk 2)
# Run with: julia --project test/test_initialization.jl

# Find the project root and include the module
const PROJECT_ROOT = dirname(@__DIR__)
include(joinpath(PROJECT_ROOT, "src", "econsim", "EconSim.jl"))
using .EconSim

using Test
using Random

@testset "EconSim Initialization" begin
    
    @testset "initialize_economy returns valid Economy" begin
        params = EconomyParams()
        rng = MersenneTwister(42)
        
        economy = initialize_economy(params, rng)
        
        @test economy isa Economy
        @test length(economy.households) == params.n_households
        @test length(economy.firms) == params.n_firms
        @test economy.bank isa CentralBank
        @test economy.unemployment_fund isa UnemploymentFund
        @test economy.step == 0
    end
    
    @testset "Households initialized correctly" begin
        params = EconomyParams(n_households=500, n_firms=50)
        rng = MersenneTwister(123)
        
        economy = initialize_economy(params, rng)
        
        @testset "Log-normal wealth distribution" begin
            # Wealth should have significant variation (not all same value)
            wealth_values = [h.wealth for h in economy.households]
            @test minimum(wealth_values) > 0  # All positive
            @test maximum(wealth_values) / minimum(wealth_values) > 2.0  # Meaningful spread
            
            # Mean should be close to initial_wealth (within 2x due to log-normal)
            mean_wealth = sum(wealth_values) / length(wealth_values)
            @test 0.3 * params.initial_wealth < mean_wealth < 3.0 * params.initial_wealth
        end
        
        @testset "MPC inversely correlated with wealth" begin
            # Sort households by wealth
            sorted_households = sort(economy.households, by=h->h.wealth)
            
            # Take bottom and top quartile
            n = length(sorted_households)
            poor_households = sorted_households[1:n÷4]
            rich_households = sorted_households[3n÷4:end]
            
            avg_mpc_poor = sum(h.mpc for h in poor_households) / length(poor_households)
            avg_mpc_rich = sum(h.mpc for h in rich_households) / length(rich_households)
            
            # Poor should have higher MPC than rich (on average)
            @test avg_mpc_poor > avg_mpc_rich
            
            # All MPCs should be in valid range
            for h in economy.households
                @test 0.5 <= h.mpc <= 0.95
            end
        end
        
        @testset "Reservation wage set from base_wage" begin
            for h in economy.households
                # Reservation wage should be roughly in range 0.8-1.2 times base_wage
                @test h.reservation_wage > 0
                @test h.reservation_wage >= params.base_wage * 0.7  # Allow some margin
                @test h.reservation_wage <= params.base_wage * 1.3
            end
        end
    end
    
    @testset "Firms initialized correctly" begin
        params = EconomyParams(n_households=1000, n_firms=100)
        rng = MersenneTwister(456)
        
        economy = initialize_economy(params, rng)
        
        @testset "Productivity variation (±10%)" begin
            for f in economy.firms
                # Should be within ±10% of base (actually ±10% means 0.9 to 1.1)
                @test f.productivity >= params.base_productivity * 0.9
                @test f.productivity <= params.base_productivity * 1.1
            end
        end
        
        @testset "Markup variation (±20%)" begin
            for f in economy.firms
                # Should be within ±20% of base (0.8 to 1.2 times base)
                @test f.markup >= params.base_markup * 0.8
                @test f.markup <= params.base_markup * 1.2
            end
        end
        
        @testset "Starting cash = initial_firm_cash" begin
            for f in economy.firms
                @test f.cash == params.initial_firm_cash
            end
        end
        
        @testset "Price set from marginal cost and markup" begin
            for f in economy.firms
                marginal_cost = params.base_wage / f.productivity
                expected_price = marginal_cost * (1 + f.markup)
                @test isapprox(f.price, expected_price, rtol=0.01)
            end
        end
    end
    
    @testset "Worker assignment" begin
        params = EconomyParams(n_households=1000, n_firms=100)
        rng = MersenneTwister(789)
        
        economy = initialize_economy(params, rng)
        
        @testset "Near-full employment (>95%)" begin
            n_employed = count(h -> h.employed, economy.households)
            employment_rate = n_employed / params.n_households
            @test employment_rate >= 0.95
        end
        
        @testset "Even distribution across firms (±1 worker)" begin
            employees_per_firm = [length(f.employees) for f in economy.firms]
            min_employees = minimum(employees_per_firm)
            max_employees = maximum(employees_per_firm)
            
            # Should differ by at most 1
            @test max_employees - min_employees <= 1
        end
        
        @testset "Bidirectional references consistent" begin
            for f in economy.firms
                for emp_id in f.employees
                    h = economy.households[emp_id]
                    @test h.employed == true
                    @test h.employer_id == f.id
                    @test h.wage == f.wage_offer
                end
            end
            
            for h in economy.households
                if h.employed
                    @test h.employer_id !== nothing
                    @test h.employer_id in 1:params.n_firms
                    f = economy.firms[h.employer_id]
                    @test h.id in f.employees
                else
                    @test h.employer_id === nothing
                    @test h.wage == 0.0
                end
            end
        end
    end
    
    @testset "Sales history and inventory" begin
        params = EconomyParams(n_households=500, n_firms=50)
        rng = MersenneTwister(111)
        
        economy = initialize_economy(params, rng)
        
        @testset "Sales history populated (3 periods)" begin
            for f in economy.firms
                @test length(f.sales_history) == 3
                @test all(s -> s > 0, f.sales_history)
            end
        end
        
        @testset "Expected demand set" begin
            for f in economy.firms
                @test f.expected_demand > 0
                # Expected demand should be roughly mean of sales history
                @test isapprox(f.expected_demand, sum(f.sales_history)/3, rtol=0.05)
            end
        end
        
        @testset "Inventory = 2 months of expected sales" begin
            for f in economy.firms
                expected_inventory = f.expected_demand * 2.0
                @test isapprox(f.inventory, expected_inventory, rtol=0.01)
            end
        end
    end
    
    @testset "Central bank reserves match total deposits" begin
        params = EconomyParams(n_households=1000, n_firms=100)
        rng = MersenneTwister(222)
        
        economy = initialize_economy(params, rng)
        
        total_deposits = sum(h.deposits for h in economy.households)
        @test isapprox(economy.bank.reserves, total_deposits, rtol=0.01)
    end
    
    @testset "Unemployment fund has buffer" begin
        params = EconomyParams(n_households=1000, n_firms=100)
        rng = MersenneTwister(333)
        
        economy = initialize_economy(params, rng)
        
        # Buffer should be > 0
        @test economy.unemployment_fund.balance > 0
        
        # Should be about 10% of total wages
        total_wages = sum(length(f.employees) * f.wage_offer for f in economy.firms)
        expected_buffer = total_wages * 0.1
        @test isapprox(economy.unemployment_fund.balance, expected_buffer, rtol=0.01)
    end
    
    @testset "verify_initial_equilibrium passes" begin
        params = EconomyParams()
        rng = MersenneTwister(444)
        
        economy = initialize_economy(params, rng)
        
        # Should pass verification
        @test verify_initial_equilibrium(economy) == true
    end
    
    @testset "10 random initializations all pass verification" begin
        params = EconomyParams()
        
        for seed in 1:10
            rng = MersenneTwister(seed * 1000 + 7)
            economy = initialize_economy(params, rng)
            
            passed = verify_initial_equilibrium(economy)
            @test passed == true
            
            if !passed
                @warn "Failed at seed $seed"
            end
        end
    end
    
    @testset "Different parameters work" begin
        @testset "Small economy" begin
            params = EconomyParams(n_households=100, n_firms=10)
            rng = MersenneTwister(555)
            economy = initialize_economy(params, rng)
            @test verify_initial_equilibrium(economy)
        end
        
        @testset "Large economy" begin
            params = EconomyParams(n_households=5000, n_firms=500)
            rng = MersenneTwister(666)
            economy = initialize_economy(params, rng)
            @test verify_initial_equilibrium(economy)
        end
        
        @testset "High inequality" begin
            params = EconomyParams(wealth_inequality=1.0)
            rng = MersenneTwister(777)
            economy = initialize_economy(params, rng)
            @test verify_initial_equilibrium(economy)
        end
        
        @testset "Low inequality" begin
            params = EconomyParams(wealth_inequality=0.2)
            rng = MersenneTwister(888)
            economy = initialize_economy(params, rng)
            @test verify_initial_equilibrium(economy)
        end
    end
    
    @testset "Reproducibility with same seed" begin
        params = EconomyParams()
        
        rng1 = MersenneTwister(12345)
        economy1 = initialize_economy(params, rng1)
        
        rng2 = MersenneTwister(12345)
        economy2 = initialize_economy(params, rng2)
        
        # Should produce identical results
        for i in 1:length(economy1.households)
            @test economy1.households[i].wealth == economy2.households[i].wealth
            @test economy1.households[i].mpc == economy2.households[i].mpc
        end
        
        for i in 1:length(economy1.firms)
            @test economy1.firms[i].productivity == economy2.firms[i].productivity
            @test economy1.firms[i].markup == economy2.firms[i].markup
        end
    end
    
end

println("\n✅ All initialization tests passed!")
