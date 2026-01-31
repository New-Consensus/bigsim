# Tests for EconSim type definitions (Chunk 1)
# Run with: julia --project test/test_types.jl

# Find the project root and include the module
const PROJECT_ROOT = dirname(@__DIR__)
include(joinpath(PROJECT_ROOT, "src", "econsim", "EconSim.jl"))
using .EconSim

using Test

@testset "EconSim Types" begin
    
    @testset "Household struct" begin
        # Test default construction
        h = Household()
        @test h.id == 0
        @test h.wealth == 100.0
        @test h.deposits == 50.0
        @test h.income == 0.0
        @test h.consumption == 0.0
        @test h.employed == false
        @test h.employer_id === nothing
        @test h.wage == 0.0
        @test h.reservation_wage == 8.0
        @test h.mpc == 0.75
        @test h.sector_skills == [:general]
        @test h.months_unemployed == 0
        
        # Test keyword construction with custom values
        h2 = Household(
            id = 42,
            wealth = 500.0,
            employed = true,
            employer_id = 5,
            wage = 15.0,
            mpc = 0.8
        )
        @test h2.id == 42
        @test h2.wealth == 500.0
        @test h2.employed == true
        @test h2.employer_id == 5
        @test h2.wage == 15.0
        @test h2.mpc == 0.8
        
        # Test mutability
        h.wealth = 200.0
        @test h.wealth == 200.0
        h.employed = true
        @test h.employed == true
    end
    
    @testset "Firm struct" begin
        # Test default construction
        f = Firm()
        @test f.id == 0
        @test f.cash == 1000.0
        @test f.revenue == 0.0
        @test f.costs == 0.0
        @test f.profit == 0.0
        @test f.employees == Int[]
        @test f.target_employees == 10
        @test f.wage_offer == 10.0
        @test f.price == 1.0
        @test f.productivity == 1.0
        @test f.markup == 0.20
        @test f.inventory == 0.0
        @test f.sales == 0.0
        @test f.sales_history == Float64[]
        @test f.expected_demand == 0.0
        @test f.age == 0
        @test f.months_insolvent == 0
        @test f.loan_balance == 0.0
        @test f.interest_due == 0.0
        
        # Test keyword construction with custom values
        f2 = Firm(
            id = 10,
            cash = 5000.0,
            employees = [1, 2, 3],
            wage_offer = 12.0,
            productivity = 1.5
        )
        @test f2.id == 10
        @test f2.cash == 5000.0
        @test f2.employees == [1, 2, 3]
        @test f2.wage_offer == 12.0
        @test f2.productivity == 1.5
        
        # Test mutability
        push!(f.employees, 1)
        @test f.employees == [1]
        f.cash -= 100.0
        @test f.cash == 900.0
    end
    
    @testset "CentralBank struct" begin
        # Test default construction
        b = CentralBank()
        @test b.reserves == 100_000.0
        @test b.loans_outstanding == 0.0
        @test b.base_interest_rate == 0.05
        @test b.deposit_rate == 0.04
        @test b.lending_rate == 0.07
        @test b.bad_debt == 0.0
        @test b.money_supply == 100_000.0
        
        # Test keyword construction
        b2 = CentralBank(
            base_interest_rate = 0.03,
            lending_rate = 0.05
        )
        @test b2.base_interest_rate == 0.03
        @test b2.lending_rate == 0.05
        
        # Test mutability
        b.loans_outstanding = 5000.0
        @test b.loans_outstanding == 5000.0
    end
    
    @testset "UnemploymentFund struct" begin
        # Test default construction
        uf = UnemploymentFund()
        @test uf.balance == 10_000.0
        @test uf.benefit_rate == 0.40
        @test uf.contribution_rate == 0.02
        
        # Test keyword construction
        uf2 = UnemploymentFund(
            balance = 20_000.0,
            benefit_rate = 0.50
        )
        @test uf2.balance == 20_000.0
        @test uf2.benefit_rate == 0.50
        
        # Test mutability
        uf.balance -= 1000.0
        @test uf.balance == 9_000.0
    end
    
    @testset "Economy container" begin
        # Test default construction
        e = Economy()
        @test e.households == Household[]
        @test e.firms == Firm[]
        @test e.bank isa CentralBank
        @test e.unemployment_fund isa UnemploymentFund
        @test e.step == 0
        
        # Test construction with entities
        households = [Household(id=i) for i in 1:10]
        firms = [Firm(id=i) for i in 1:5]
        
        e2 = Economy(
            households = households,
            firms = firms,
            step = 100
        )
        @test length(e2.households) == 10
        @test length(e2.firms) == 5
        @test e2.step == 100
        @test e2.households[1].id == 1
        @test e2.firms[3].id == 3
        
        # Test mutability and reference semantics
        e2.step += 1
        @test e2.step == 101
        
        push!(e2.households, Household(id=11))
        @test length(e2.households) == 11
    end
    
    @testset "EconomyParams struct" begin
        # Test default construction
        p = EconomyParams()
        @test p.n_households == 1000
        @test p.n_firms == 100
        @test p.base_wage == 10.0
        @test p.base_productivity == 1.0
        @test p.base_markup == 0.20
        @test p.initial_wealth == 100.0
        @test p.wealth_inequality == 0.5
        @test p.initial_firm_cash == 1000.0
        @test p.output_buffer == 0.1
        
        # Test keyword construction
        p2 = EconomyParams(
            n_households = 500,
            n_firms = 50
        )
        @test p2.n_households == 500
        @test p2.n_firms == 50
    end
    
    @testset "WageParams struct" begin
        wp = WageParams()
        @test wp.base_wage == 10.0
        @test wp.min_wage == 5.0
        @test wp.wage_adjustment_speed == 0.05
        @test wp.max_wage_increase == 0.10
        @test wp.max_wage_decrease == 0.03
        @test wp.downward_stickiness == 0.3
        @test wp.reservation_premium == 1.05
        @test wp.reservation_decay_rate == 0.02
    end
    
    @testset "InventoryParams struct" begin
        ip = InventoryParams()
        @test ip.target_months == 2.0
        @test ip.min_months == 0.5
        @test ip.max_months == 4.0
        @test ip.depreciation_rate == 0.02
        @test ip.production_adjustment_speed == 0.2
    end
    
    @testset "MarketParams struct" begin
        mp = MarketParams()
        @test mp.price_sensitivity == 2.0
        @test mp.rationing_threshold == 1.01
    end
    
    @testset "CreditParams struct" begin
        cp = CreditParams()
        @test cp.max_single_loan == 10_000.0
        @test cp.max_loan_to_value == 0.8
        @test cp.spread == 0.02
        @test cp.deposit_spread == 0.01
    end
    
    @testset "Economy with vectors of entities" begin
        # Create a realistic economy setup
        n_households = 100
        n_firms = 10
        
        # Create households
        households = [Household(
            id = i,
            wealth = 50.0 + rand() * 100.0,
            mpc = 0.6 + rand() * 0.3
        ) for i in 1:n_households]
        
        # Create firms
        firms = [Firm(
            id = i,
            cash = 500.0 + rand() * 1000.0,
            productivity = 0.8 + rand() * 0.4
        ) for i in 1:n_firms]
        
        # Assign some workers to firms
        workers_per_firm = n_households ÷ n_firms
        for (i, firm) in enumerate(firms)
            start_idx = (i - 1) * workers_per_firm + 1
            end_idx = i * workers_per_firm
            for j in start_idx:end_idx
                households[j].employed = true
                households[j].employer_id = firm.id
                households[j].wage = firm.wage_offer
                push!(firm.employees, j)
            end
        end
        
        # Create economy
        economy = Economy(
            households = households,
            firms = firms
        )
        
        # Verify relationships
        @test length(economy.households) == n_households
        @test length(economy.firms) == n_firms
        
        employed_count = count(h -> h.employed, economy.households)
        @test employed_count == n_households  # All workers assigned
        
        total_employees = sum(length(f.employees) for f in economy.firms)
        @test total_employees == n_households
        
        # Verify bidirectional references work
        for firm in economy.firms
            for emp_id in firm.employees
                h = economy.households[emp_id]
                @test h.employer_id == firm.id
                @test h.employed == true
            end
        end
    end
    
end

println("\n✅ All type tests passed!")
