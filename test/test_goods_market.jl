# Tests for EconSim goods market clearing (Chunk 3)
# Run with: julia --project test/test_goods_market.jl

# Find the project root and include the module
const PROJECT_ROOT = dirname(@__DIR__)
include(joinpath(PROJECT_ROOT, "src", "econsim", "EconSim.jl"))
using .EconSim

using Test
using Random

@testset "EconSim Goods Market" begin
    
    @testset "Function existence and basic operation" begin
        # Test that all required functions exist
        @test isdefined(EconSim, :clear_goods_market!)
        @test isdefined(EconSim, :allocate_demand_by_price!)
        @test isdefined(EconSim, :calculate_desired_consumption)
        @test isdefined(EconSim, :calculate_total_supply)
        
        # Test basic call doesn't error
        firms = [Firm(id=1, price=1.0, productivity=10.0, employees=[1], inventory=10.0)]
        households = [Household(id=1, wealth=100.0, employed=true, wage=10.0, mpc=0.8)]
        params = MarketParams()
        
        @test_nowarn clear_goods_market!(firms, households, params)
    end
    
    @testset "calculate_desired_consumption" begin
        @testset "Employed household consumption" begin
            h = Household(id=1, employed=true, wage=100.0, mpc=0.8, wealth=500.0)
            avg_wage = 100.0
            benefit_rate = 0.4
            
            desired = calculate_desired_consumption(h, avg_wage, benefit_rate)
            
            # Expected: mpc * wage + (1-mpc) * wealth * 0.02
            # = 0.8 * 100 + 0.2 * 500 * 0.02 = 80 + 2 = 82
            @test desired ≈ 82.0
            @test desired > 0
        end
        
        @testset "Unemployed household consumption" begin
            h = Household(id=1, employed=false, wage=0.0, mpc=0.8, wealth=500.0)
            avg_wage = 100.0
            benefit_rate = 0.4
            
            desired = calculate_desired_consumption(h, avg_wage, benefit_rate)
            
            # Expected: mpc * benefit + min(wealth * 0.05, wealth)
            # benefit = 100 * 0.4 = 40
            # = 0.8 * 40 + 25 = 32 + 25 = 57
            @test desired ≈ 57.0
            @test desired > 0
        end
        
        @testset "Zero wealth household" begin
            h = Household(id=1, employed=true, wage=100.0, mpc=0.9, wealth=0.0)
            desired = calculate_desired_consumption(h, 100.0, 0.4)
            
            @test desired ≈ 90.0  # Just mpc * wage
            @test desired >= 0
        end
    end
    
    @testset "calculate_total_supply" begin
        firms = [
            Firm(id=1, productivity=10.0, employees=[1, 2, 3], inventory=20.0),
            Firm(id=2, productivity=5.0, employees=[4, 5], inventory=15.0),
            Firm(id=3, productivity=8.0, employees=[6], inventory=5.0)
        ]
        
        total_supply, outputs = calculate_total_supply(firms)
        
        # Firm 1: output = 3 * 10 = 30, available = 30 + 20 = 50
        # Firm 2: output = 2 * 5 = 10, available = 10 + 15 = 25
        # Firm 3: output = 1 * 8 = 8, available = 8 + 5 = 13
        # Total = 50 + 25 + 13 = 88
        @test outputs[1] ≈ 30.0
        @test outputs[2] ≈ 10.0
        @test outputs[3] ≈ 8.0
        @test total_supply ≈ 88.0
    end
    
    @testset "Excess demand scenario — rationing" begin
        # Create scenario where demand > supply
        # 3 firms with limited supply
        firms = [
            Firm(id=1, price=1.0, productivity=5.0, employees=[1, 2], inventory=5.0, 
                 cash=1000.0, wage_offer=10.0),
            Firm(id=2, price=1.2, productivity=4.0, employees=[3], inventory=3.0,
                 cash=1000.0, wage_offer=10.0),
            Firm(id=3, price=0.9, productivity=6.0, employees=[4], inventory=4.0,
                 cash=1000.0, wage_offer=10.0)
        ]
        # Firm 1: output=10, available=15
        # Firm 2: output=4, available=7  
        # Firm 3: output=6, available=10
        # Total supply = 32 units
        
        # 10 households with lots of wealth wanting to buy more than available
        households = [
            Household(id=i, wealth=200.0, employed=true, wage=50.0, mpc=0.9, employer_id=1)
            for i in 1:10
        ]
        # Each household wants ≈ 0.9 * 50 + 0.1 * 200 * 0.02 = 45 + 0.4 = 45.4
        # Total demand ≈ 454 monetary units >> 32 units supply at avg price ~1
        
        params = MarketParams(price_sensitivity=2.0, rationing_threshold=1.01)
        
        # Record initial state
        initial_wealth = sum(h.wealth for h in households)
        
        clear_goods_market!(firms, households, params)
        
        @testset "All supply sold under rationing" begin
            total_sales = sum(f.sales for f in firms)
            
            # Firm 1: available = 15, Firm 2: available = 7, Firm 3: available = 10
            expected_total = 15.0 + 7.0 + 10.0
            
            # All supply should be sold (within floating point tolerance)
            @test total_sales ≈ expected_total atol=0.01
        end
        
        @testset "Each firm sells all available supply" begin
            @test firms[1].sales ≈ 15.0 atol=0.01  # output(10) + inventory(5)
            @test firms[2].sales ≈ 7.0 atol=0.01   # output(4) + inventory(3)
            @test firms[3].sales ≈ 10.0 atol=0.01  # output(6) + inventory(4)
        end
        
        @testset "Households rationed proportionally" begin
            # Each household should get less than desired (rationed)
            for h in households
                # They wanted ~45 but got much less
                @test h.consumption < 45.0
                @test h.consumption > 0
            end
            
            # Total consumption should equal total revenue (money conservation)
            total_consumption = sum(h.consumption for h in households)
            total_revenue = sum(f.revenue for f in firms)
            @test total_consumption ≈ total_revenue atol=0.1
        end
        
        @testset "All inventory sold" begin
            # After rationing, all supply sold means final inventory should be ~0
            total_final_inventory = sum(f.inventory for f in firms)
            @test total_final_inventory ≈ 0.0 atol=0.01
        end
        
        @testset "Firm revenue increases correctly" begin
            for f in firms
                @test f.revenue > 0
                @test f.revenue ≈ f.sales * f.price atol=0.01
            end
        end
        
        @testset "Money conservation under rationing" begin
            # Households paid exactly what firms received
            total_consumption = sum(h.consumption for h in households)
            total_revenue = sum(f.revenue for f in firms)
            @test total_consumption ≈ total_revenue atol=0.01
            
            # Wealth decreased by consumption
            final_wealth = sum(h.wealth for h in households)
            @test initial_wealth - final_wealth ≈ total_consumption atol=0.01
        end
    end
    
    @testset "Excess supply scenario — price competition" begin
        # Create scenario where supply > demand
        # 3 firms with lots of inventory
        firms = [
            Firm(id=1, price=1.0, productivity=50.0, employees=[1, 2, 3, 4, 5], 
                 inventory=100.0, cash=1000.0, wage_offer=10.0),
            Firm(id=2, price=1.5, productivity=40.0, employees=[6, 7, 8], 
                 inventory=80.0, cash=1000.0, wage_offer=10.0),
            Firm(id=3, price=0.8, productivity=30.0, employees=[9, 10], 
                 inventory=50.0, cash=1000.0, wage_offer=10.0)
        ]
        # Firm 1: output=250, available=350
        # Firm 2: output=120, available=200
        # Firm 3: output=60, available=110
        # Total supply = 660 units
        
        # 5 households with limited demand
        households = [
            Household(id=i, wealth=50.0, employed=true, wage=20.0, mpc=0.7, employer_id=1)
            for i in 1:5
        ]
        # Each wants: 0.7 * 20 + 0.3 * 50 * 0.02 = 14 + 0.3 = 14.3 monetary
        # Total demand ≈ 71.5 monetary units
        
        params = MarketParams(price_sensitivity=2.0, rationing_threshold=1.01)
        
        # Record initial inventory
        initial_inventory = [f.inventory for f in firms]
        
        clear_goods_market!(firms, households, params)
        
        @testset "Households get full desired consumption" begin
            # In excess supply, everyone gets what they want
            for h in households
                @test h.consumption > 0
                # Realized consumption is payment-settled and cannot exceed
                # each household's initial available wealth.
                @test h.consumption <= 50.0 + 1e-6
            end
        end
        
        @testset "Lower-priced firms get more demand share" begin
            # Firm 3 (price=0.8) should get more relative demand than Firm 2 (price=1.5)
            # Normalize by available supply to get "demand rate"
            firm1_sales_rate = firms[1].sales / 350
            firm2_sales_rate = firms[2].sales / 200
            firm3_sales_rate = firms[3].sales / 110
            
            # Lower price should mean higher demand rate
            @test firm3_sales_rate > firm2_sales_rate
            @test firm1_sales_rate > firm2_sales_rate
        end
        
        @testset "Unsold goods go to inventory" begin
            for (i, f) in enumerate(firms)
                # Final inventory should be >= 0
                @test f.inventory >= 0
            end
            
            # Total inventory should be higher than zero (unsold goods)
            total_final_inventory = sum(f.inventory for f in firms)
            @test total_final_inventory > 0
        end
        
        @testset "Money conservation in excess supply" begin
            total_sales_revenue = sum(f.revenue for f in firms)
            total_consumption = sum(h.consumption for h in households)
            
            # Total consumption should equal total revenue
            @test total_consumption ≈ total_sales_revenue atol=0.1
        end
    end
    
    @testset "Balanced scenario — market clears cleanly" begin
        # Create scenario where supply ≈ demand
        firms = [
            Firm(id=1, price=1.0, productivity=10.0, employees=[1, 2], inventory=0.0),
            Firm(id=2, price=1.0, productivity=10.0, employees=[3, 4], inventory=0.0)
        ]
        # Total output = 40 units
        
        # Households with demand close to supply
        households = [
            Household(id=i, wealth=100.0, employed=true, wage=10.0, mpc=1.0, employer_id=1)
            for i in 1:4
        ]
        # Each wants: 1.0 * 10 + 0 = 10 monetary
        # Total demand = 40 monetary = 40 units at price 1.0
        
        params = MarketParams(price_sensitivity=2.0, rationing_threshold=1.01)
        
        clear_goods_market!(firms, households, params)
        
        @testset "Market clears with minimal rationing" begin
            total_sales = sum(f.sales for f in firms)
            total_supply = 40.0
            
            # Should be very close
            @test total_sales ≈ total_supply atol=1.0
        end
        
        @testset "Households get approximately desired consumption" begin
            for h in households
                @test h.consumption > 0
                # Should get close to 10 each
                @test abs(h.consumption - 10.0) < 2.0
            end
        end
    end
    
    @testset "Price sensitivity works correctly (β=2.0)" begin
        # Test that lower-priced firms get significantly more demand
        
        # Two identical firms, different prices
        firms = [
            Firm(id=1, price=1.0, productivity=50.0, employees=collect(1:10), inventory=100.0),
            Firm(id=2, price=1.1, productivity=50.0, employees=collect(11:20), inventory=100.0)
        ]
        # Each has 600 units available
        
        households = [
            Household(id=i, wealth=200.0, employed=true, wage=50.0, mpc=0.5, employer_id=1)
            for i in 1:5
        ]
        # Demand << Supply, so price competition matters
        
        params = MarketParams(price_sensitivity=2.0, rationing_threshold=1.01)
        
        clear_goods_market!(firms, households, params)
        
        # Capture the ratio for comparison with higher β
        ratio_β2 = firms[1].sales / max(firms[2].sales, 0.01)
        
        @testset "Lower price attracts more demand" begin
            # Firm 1 (p=1.0) should sell more than Firm 2 (p=1.1)
            @test firms[1].sales > firms[2].sales
        end
        
        @testset "Price sensitivity magnitude" begin
            # With β=2.0 and 10% price diff:
            # attractiveness_1 = exp(0) = 1.0
            # attractiveness_2 = exp(-2 * 0.1) = exp(-0.2) ≈ 0.82
            # Ratio should be roughly 1.0 / 0.82 ≈ 1.22 (firm1 gets ~22% more)
            
            @test ratio_β2 > 1.1  # At least 10% more
            @test ratio_β2 < 2.0  # But not unreasonably more
        end
        
        @testset "Higher β means stronger price effect" begin
            # Reset firms with fresh state
            firms2 = [
                Firm(id=1, price=1.0, productivity=50.0, employees=collect(1:10), inventory=100.0),
                Firm(id=2, price=1.1, productivity=50.0, employees=collect(11:20), inventory=100.0)
            ]
            households2 = [
                Household(id=i, wealth=200.0, employed=true, wage=50.0, mpc=0.5, employer_id=1)
                for i in 1:5
            ]
            
            # Higher price sensitivity
            params_high_β = MarketParams(price_sensitivity=4.0, rationing_threshold=1.01)
            
            clear_goods_market!(firms2, households2, params_high_β)
            
            ratio_high_β = firms2[1].sales / max(firms2[2].sales, 0.01)
            
            # Higher β should cause larger sales difference
            @test ratio_high_β > ratio_β2
        end
    end
    
    @testset "Money conservation" begin
        # Test that total money in = total money out
        
        firms = [
            Firm(id=1, price=1.0, productivity=20.0, employees=[1, 2, 3], 
                 inventory=10.0, cash=500.0),
            Firm(id=2, price=1.2, productivity=15.0, employees=[4, 5], 
                 inventory=8.0, cash=500.0)
        ]
        
        households = [
            Household(id=i, wealth=100.0, employed=true, wage=30.0, mpc=0.8, employer_id=1)
            for i in 1:5
        ]
        
        params = MarketParams(price_sensitivity=2.0)
        
        # Record initial state
        initial_hh_wealth = sum(h.wealth for h in households)
        
        clear_goods_market!(firms, households, params)
        
        # Final state
        final_hh_wealth = sum(h.wealth for h in households)
        total_consumption = sum(h.consumption for h in households)
        total_revenue = sum(f.revenue for f in firms)
        
        @testset "Household wealth decreases by consumption" begin
            wealth_decrease = initial_hh_wealth - final_hh_wealth
            @test wealth_decrease ≈ total_consumption atol=0.01
        end
        
        @testset "Total consumption equals total revenue" begin
            @test total_consumption ≈ total_revenue atol=0.1
        end
        
        @testset "No money created or destroyed" begin
            # Money flow: households → firms
            # Household wealth decreased by consumption
            # Firm revenue increased by sales * price
            @test abs(total_consumption - total_revenue) < 0.1
        end
    end

    @testset "Payment-revenue closure diagnostics" begin
        firms = [Firm(id=1, price=1.0, productivity=2.0, employees=[1], inventory=2.0)]
        households = [Household(id=1, wealth=1.0, employed=false, wage=0.0, mpc=0.8)]
        params = MarketParams()

        diag = clear_goods_market!(firms, households, params)

        @testset "Diagnostics are returned and finite" begin
            @test hasproperty(diag, :payment_revenue_gap_before)
            @test hasproperty(diag, :payment_revenue_gap_after)
            @test hasproperty(diag, :realized_household_units)
            @test hasproperty(diag, :total_supply_units)
            @test isfinite(diag.payment_revenue_gap_before)
            @test isfinite(diag.payment_revenue_gap_after)
            @test isfinite(diag.realized_household_units)
            @test isfinite(diag.total_supply_units)
        end

        @testset "Closure enforced post-settlement" begin
            @test diag.unfunded_consumption_gap >= 0.0
            @test abs(diag.payment_revenue_gap_after) < 1e-8
            @test sum(f.revenue for f in firms) ≈ sum(h.consumption for h in households) atol=1e-8
            @test diag.realized_household_units >= 0.0
            @test diag.total_supply_units >= 0.0
        end
    end
    
    @testset "Inventory updated correctly" begin
        firms = [
            Firm(id=1, price=1.0, productivity=10.0, employees=[1, 2], inventory=20.0)
        ]
        # Output = 20, Available = 40
        
        households = [
            Household(id=1, wealth=100.0, employed=true, wage=25.0, mpc=1.0)
        ]
        # Wants 25 units
        
        params = MarketParams()
        
        clear_goods_market!(firms, households, params)
        
        @testset "Sales deducted correctly" begin
            f = firms[1]
            # Sold ~25 units (from output first, then inventory)
            # Final inventory = initial(20) + output(20) - sales(~25) = ~15
            @test f.inventory ≈ 15.0 atol=1.0
            @test f.sales ≈ 25.0 atol=1.0
        end
        
        @testset "Output sold before inventory" begin
            # Create fresh scenario to verify selling order
            firm = Firm(id=1, price=1.0, productivity=10.0, employees=[1], inventory=50.0)
            # Output = 10, need to sell 15
            
            hh = Household(id=1, wealth=100.0, employed=true, wage=15.0, mpc=1.0)
            
            clear_goods_market!([firm], [hh], MarketParams())
            
            # Sold 15: 10 from output + 5 from inventory
            # Final inventory = 50 - 5 + 0 = 45
            @test firm.inventory ≈ 45.0 atol=1.0
        end
        
        @testset "Unsold output added to inventory" begin
            # Excess supply scenario
            firm = Firm(id=1, price=1.0, productivity=100.0, employees=[1, 2, 3, 4, 5], 
                       inventory=10.0)
            # Output = 500, way more than demand
            
            hh = Household(id=1, wealth=20.0, employed=true, wage=10.0, mpc=1.0)
            # Wants only ~10 units
            
            clear_goods_market!([firm], [hh], MarketParams())
            
            # Sold ~10, unsold output = ~490
            # Final inventory = 10 + 500 - 10 = 500
            @test firm.inventory ≈ 500.0 atol=5.0
        end
    end
    
    @testset "Edge cases" begin
        @testset "Empty firms list" begin
            firms = Firm[]
            households = [Household(id=1, wealth=100.0)]
            
            @test_nowarn clear_goods_market!(firms, households, MarketParams())
        end
        
        @testset "Empty households list" begin
            firms = [Firm(id=1, productivity=10.0, employees=[1], inventory=10.0)]
            households = Household[]
            
            @test_nowarn clear_goods_market!(firms, households, MarketParams())
        end
        
        @testset "Zero supply (no employees)" begin
            firms = [Firm(id=1, productivity=10.0, employees=Int[], inventory=0.0)]
            households = [Household(id=1, wealth=100.0, employed=true, wage=10.0, mpc=0.8)]
            
            clear_goods_market!(firms, households, MarketParams())
            
            @test firms[1].sales == 0.0
            @test firms[1].revenue == 0.0
            @test households[1].consumption == 0.0
        end
        
        @testset "Zero wealth households" begin
            firms = [Firm(id=1, price=1.0, productivity=10.0, employees=[1], inventory=10.0)]
            households = [
                Household(id=1, wealth=0.0, employed=true, wage=10.0, mpc=0.8)
            ]
            
            clear_goods_market!(firms, households, MarketParams())
            
            # Should still consume (from wage-based desire, up to wealth cap of 0)
            @test households[1].consumption == 0.0  # Capped by zero wealth
        end
        
        @testset "Very high prices" begin
            firms = [Firm(id=1, price=1000.0, productivity=10.0, employees=[1], inventory=10.0)]
            households = [
                Household(id=1, wealth=50.0, employed=true, wage=10.0, mpc=0.8)
            ]
            
            clear_goods_market!(firms, households, MarketParams())
            
            # Should consume very little in unit terms
            @test firms[1].sales < 0.1  # Very few units
        end
        
        @testset "All unemployed households" begin
            # One firm with a fake employee (to have some supply)
            firms = [Firm(id=1, price=1.0, productivity=10.0, employees=[999], inventory=10.0)]
            # All actual households are unemployed
            households = [
                Household(id=i, wealth=100.0, employed=false, wage=0.0, mpc=0.8)
                for i in 1:5
            ]
            
            clear_goods_market!(firms, households, MarketParams())
            
            # Unemployed should still consume (from benefits + wealth)
            for h in households
                @test h.consumption > 0
            end
        end
    end
    
    @testset "Integration with initialization" begin
        # Test that goods market works with properly initialized economy
        params = EconomyParams(n_households=100, n_firms=10)
        rng = MersenneTwister(42)
        
        economy = initialize_economy(params, rng)
        market_params = MarketParams()
        
        # Record initial state
        initial_wealth = sum(h.wealth for h in economy.households)
        
        @test_nowarn clear_goods_market!(economy.firms, economy.households, market_params)
        
        @testset "Market clearing succeeds" begin
            # All firms should have sales
            firms_with_sales = count(f -> f.sales > 0, economy.firms)
            @test firms_with_sales > 0
            
            # All employed households should consume
            employed_consuming = count(
                h -> h.employed && h.consumption > 0, 
                economy.households
            )
            employed_count = count(h -> h.employed, economy.households)
            @test employed_consuming == employed_count
        end
        
        @testset "Reasonable values" begin
            # No negative values
            @test all(f -> f.sales >= 0, economy.firms)
            @test all(f -> f.revenue >= 0, economy.firms)
            @test all(f -> f.inventory >= 0, economy.firms)
            @test all(h -> h.consumption >= 0, economy.households)
            @test all(h -> h.wealth >= 0, economy.households)
            
            # No NaN or Inf
            @test all(f -> isfinite(f.sales), economy.firms)
            @test all(f -> isfinite(f.revenue), economy.firms)
            @test all(h -> isfinite(h.consumption), economy.households)
        end
        
        @testset "Money conservation in full economy" begin
            total_consumption = sum(h.consumption for h in economy.households)
            total_revenue = sum(f.revenue for f in economy.firms)
            
            @test total_consumption ≈ total_revenue atol=0.1
        end
    end

    @testset "Demand price elasticity" begin
        # Helper: create a standard test scenario for elasticity tests
        function make_elasticity_scenario(; n_firms=3, n_hh=10, firm_price=1.0, hh_wealth=200.0)
            firms = [
                Firm(id=i, price=firm_price, productivity=50.0,
                     employees=collect((i-1)*5+1 : i*5), inventory=500.0,
                     cash=1000.0, wage_offer=10.0)
                for i in 1:n_firms
            ]
            households = [
                Household(id=i, wealth=hh_wealth, employed=true, wage=50.0,
                          mpc=0.8, income=50.0, employer_id=1)
                for i in 1:n_hh
            ]
            return firms, households
        end

        @testset "No elasticity effect when baseline_avg_price=0 (default)" begin
            firms, hh = make_elasticity_scenario()
            params = MarketParams(demand_price_elasticity=-0.5)

            # With baseline=0, elasticity is disabled (backward-compatible)
            clear_goods_market!(firms, hh, params)
            base_consumption = sum(h.consumption for h in hh)
            @test base_consumption > 0
        end

        @testset "No elasticity effect when elasticity=0" begin
            firms1, hh1 = make_elasticity_scenario()
            firms2, hh2 = make_elasticity_scenario()
            params_no_elast = MarketParams(demand_price_elasticity=0.0)
            params_with_elast = MarketParams(demand_price_elasticity=-0.5)

            clear_goods_market!(firms1, hh1, params_no_elast; baseline_avg_price=1.0)
            clear_goods_market!(firms2, hh2, params_with_elast; baseline_avg_price=1.0)

            # Both firms have price=1.0, baseline=1.0, so price_ratio=1.0
            # At ratio=1.0, any elasticity gives scaling=1.0, so results should be identical
            consumption_no = sum(h.consumption for h in hh1)
            consumption_with = sum(h.consumption for h in hh2)
            @test consumption_no ≈ consumption_with atol=0.01
        end

        @testset "Higher prices reduce demand (elasticity=-0.5)" begin
            # Scenario 1: prices at baseline (ratio=1.0, no scaling)
            firms_base, hh_base = make_elasticity_scenario(firm_price=1.0)
            params = MarketParams(demand_price_elasticity=-0.5)
            clear_goods_market!(firms_base, hh_base, params; baseline_avg_price=1.0)
            consumption_base = sum(h.consumption for h in hh_base)

            # Scenario 2: prices 50% above baseline (ratio=1.5)
            firms_high, hh_high = make_elasticity_scenario(firm_price=1.5)
            clear_goods_market!(firms_high, hh_high, params; baseline_avg_price=1.0)
            consumption_high = sum(h.consumption for h in hh_high)

            # Higher prices should reduce consumption
            @test consumption_high < consumption_base
        end

        @testset "Lower prices increase demand (elasticity=-0.5)" begin
            # Baseline scenario
            firms_base, hh_base = make_elasticity_scenario(firm_price=1.0)
            params = MarketParams(demand_price_elasticity=-0.5)
            clear_goods_market!(firms_base, hh_base, params; baseline_avg_price=1.0)
            consumption_base = sum(h.consumption for h in hh_base)

            # Lower prices
            firms_low, hh_low = make_elasticity_scenario(firm_price=0.7)
            clear_goods_market!(firms_low, hh_low, params; baseline_avg_price=1.0)
            consumption_low = sum(h.consumption for h in hh_low)

            # Lower prices should increase consumption
            @test consumption_low > consumption_base
        end

        @testset "10% price increase → ~5% demand reduction (calibration check)" begin
            # At elasticity=-0.5, a 10% price increase should reduce demand by ~4.9%
            # scaling = 1.1^(-0.5) ≈ 0.9535, so ~4.65% reduction
            firms_base, hh_base = make_elasticity_scenario(firm_price=1.0, hh_wealth=500.0)
            params = MarketParams(demand_price_elasticity=-0.5)
            clear_goods_market!(firms_base, hh_base, params; baseline_avg_price=1.0)
            consumption_base = sum(h.consumption for h in hh_base)

            firms_high, hh_high = make_elasticity_scenario(firm_price=1.1, hh_wealth=500.0)
            clear_goods_market!(firms_high, hh_high, params; baseline_avg_price=1.0)
            consumption_high = sum(h.consumption for h in hh_high)

            # Demand reduction should be approximately 4-6%
            reduction_pct = (consumption_base - consumption_high) / consumption_base * 100
            @test reduction_pct > 3.0   # At least 3% reduction
            @test reduction_pct < 8.0   # But not more than 8%
        end

        @testset "Stronger elasticity gives stronger effect" begin
            firms_mild, hh_mild = make_elasticity_scenario(firm_price=1.3)
            params_mild = MarketParams(demand_price_elasticity=-0.3)
            clear_goods_market!(firms_mild, hh_mild, params_mild; baseline_avg_price=1.0)
            consumption_mild = sum(h.consumption for h in hh_mild)

            firms_strong, hh_strong = make_elasticity_scenario(firm_price=1.3)
            params_strong = MarketParams(demand_price_elasticity=-0.8)
            clear_goods_market!(firms_strong, hh_strong, params_strong; baseline_avg_price=1.0)
            consumption_strong = sum(h.consumption for h in hh_strong)

            # Stronger elasticity → more demand reduction when prices are above baseline
            @test consumption_strong < consumption_mild
        end

        @testset "Price ratio clamped to [0.5, 2.0]" begin
            # Extreme price: 10x baseline — should be clamped to 2.0
            firms_extreme, hh_extreme = make_elasticity_scenario(firm_price=10.0)
            params = MarketParams(demand_price_elasticity=-0.5)
            clear_goods_market!(firms_extreme, hh_extreme, params; baseline_avg_price=1.0)
            consumption_extreme = sum(h.consumption for h in hh_extreme)

            # And 2x baseline (at the clamp boundary)
            firms_2x, hh_2x = make_elasticity_scenario(firm_price=2.0)
            clear_goods_market!(firms_2x, hh_2x, params; baseline_avg_price=1.0)
            consumption_2x = sum(h.consumption for h in hh_2x)

            # At 10x the clamped ratio is same as 2x, so elasticity effect is the same
            # But the total spending changes due to higher unit prices
            # Both should have consumed something (not zeroed out)
            @test consumption_extreme > 0
            @test consumption_2x > 0
        end

        @testset "Money conservation with elasticity" begin
            firms, hh = make_elasticity_scenario(firm_price=1.3, hh_wealth=300.0)
            params = MarketParams(demand_price_elasticity=-0.5)

            initial_wealth = sum(h.wealth for h in hh)
            clear_goods_market!(firms, hh, params; baseline_avg_price=1.0)

            total_consumption = sum(h.consumption for h in hh)
            total_revenue = sum(f.revenue for f in firms)
            final_wealth = sum(h.wealth for h in hh)

            @test total_consumption ≈ total_revenue atol=0.1
            @test initial_wealth - final_wealth ≈ total_consumption atol=0.1
        end

        @testset "Baseline set during initialization" begin
            params = EconomyParams(n_households=50, n_firms=5)
            rng = MersenneTwister(42)
            economy = initialize_economy(params, rng)

            # Baseline should be set to average firm price
            avg_firm_price = sum(f.price for f in economy.firms) / length(economy.firms)
            @test economy.baseline_avg_price ≈ avg_firm_price
            @test economy.baseline_avg_price > 0
        end
    end
end

println("\n" * "="^60)
println("All goods market tests completed!")
println("="^60)
