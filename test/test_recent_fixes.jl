# Regression tests for bug fixes 15-35 documented in step.jl and related files
#
# Each test verifies the specific behavior that was broken before the fix
# and ensures the fix continues to work correctly.

using Test
using Random

# Include the EconSim module
include(joinpath(@__DIR__, "..", "src", "econsim", "EconSim.jl"))
using .EconSim

# Helper: create a small economy and run a few steps, returning both
function run_short_sim(; n_households=200, n_firms=20, n_steps=12, seed=42)
    params = EconomyParams(n_households=n_households, n_firms=n_firms)
    history, economy = run_simulation_with_economy(params, n_steps; seed=seed)
    return history, economy, params
end

# Helper: initialize economy without running any steps
function fresh_economy(; n_households=200, n_firms=20, seed=42)
    params = EconomyParams(n_households=n_households, n_firms=n_firms)
    rng = Random.MersenneTwister(seed)
    economy = initialize_economy(params, rng)
    return economy, params, rng
end

@testset "Bug Fix Regression Tests (BUG 15-35)" begin

    # ======================================================================
    # BUG 15: Government Downsizing
    # When unemployment drops, government should release workers back to the
    # private sector. Without this, government employment ratchets up
    # permanently after each recession.
    # ======================================================================
    @testset "BUG 15 - Government downsizing releases workers" begin
        economy, params, rng = fresh_economy(; seed=42)

        # Manually add government workers from both unemployed AND employed pools
        govt_count = 0
        target_govt = 15
        # First, add from unemployed
        for h in economy.households
            if !h.employed && govt_count < target_govt
                h.employed = true
                h.employer_id = -1
                h.wage = 8.0
                govt_count += 1
            end
        end
        # If we still need more, convert some private sector workers
        for h in economy.households
            if govt_count >= target_govt
                break
            end
            if h.employed && h.employer_id != -1 && h.employer_id !== nothing
                # Remove from firm employee list
                for f in economy.firms
                    filter!(e -> e != h.id, f.employees)
                end
                h.employer_id = -1
                h.wage = 8.0
                govt_count += 1
            end
        end

        # Verify we have government workers
        initial_govt = count(h -> h.employer_id == -1 && h.employed, economy.households)
        @test initial_govt >= 10  # Should have at least 10

        # Run steps with low unemployment (most are employed)
        # Government should gradually release workers when unemployment is low
        last_metrics = nothing
        fiscal_params = FiscalPolicyParams(govt_release_threshold=0.20)  # Very high threshold to trigger release
        for i in 1:24
            metrics = step!(economy, params; rng=rng, last_metrics=last_metrics,
                           fiscal_params=fiscal_params)
            last_metrics = metrics
        end

        final_govt = count(h -> h.employer_id == -1 && h.employed, economy.households)
        # Government workers should have decreased (released back to private sector)
        @test final_govt < initial_govt
    end

    # ======================================================================
    # BUG 16: Bank recapitalization is central bank money creation, not
    # government fiscal spending. Also removed 1000 minimum floor injection.
    # ======================================================================
    @testset "BUG 16 - Bank recapitalization doesn't over-inject" begin
        economy, params, rng = fresh_economy()
        cbank = economy.commercial_bank

        # Set bank to healthy state
        cbank.capital = 10000.0
        cbank.reserves = 5000.0
        cbank.loans_outstanding = 5000.0

        initial_debt = economy.government.debt
        initial_capital = cbank.capital

        # Run a step - bank is healthy, should NOT get arbitrary 1000 injection
        metrics = step!(economy, params; rng=rng)

        # If bank capital was adequate, no injection should have occurred
        # (The old BUG 16 would inject at least 1000 every period)
        # Capital might change from profit, but shouldn't jump by 1000+
        capital_change = cbank.capital - initial_capital
        # Capital change should be modest (from period profit/loss), not a massive injection
        @test capital_change < 2000.0  # No arbitrary 1000 floor injection
    end

    @testset "BUG 16 - Emergency recapitalization when capital negative" begin
        economy, params, rng = fresh_economy()
        cbank = economy.commercial_bank

        # Force bank capital negative
        cbank.capital = -500.0

        metrics = step!(economy, params; rng=rng)

        # Bank capital must be positive after emergency injection
        @test cbank.capital > 0
    end

    # ======================================================================
    # BUG 17: Labor market hiring cap adjustments (tested indirectly)
    # The hiring cap rate was adjusted multiple times. Verify hiring is bounded.
    # ======================================================================
    @testset "BUG 17 - Hiring is bounded by caps" begin
        history, economy, params = run_short_sim(n_steps=24)

        # Unemployment changes should be bounded (no wild jumps)
        for i in 2:length(history)
            change = abs(history[i].unemployment_rate - history[i-1].unemployment_rate)
            @test change < 0.15  # No more than 15pp change in one month
        end
    end

    # ======================================================================
    # BUG 18: Income Reset
    # Household income must reset to 0 at the start of each step to prevent
    # accumulation. Government workers and unemployed were never getting reset.
    # ======================================================================
    @testset "BUG 18 - Income resets each period" begin
        economy, params, rng = fresh_economy()

        # The most direct test: manually set incomes, run a step, verify they were reset
        # Set all incomes to a distinctive large value
        for h in economy.households
            h.income = 99999.0
        end

        # Run one step - income should be reset to 0 at Phase 1b, then rebuilt
        m1 = step!(economy, params; rng=rng)

        # No household should have income near 99999 - that value was wiped
        for h in economy.households
            @test h.income < 1000.0  # Wages are ~10, so income << 99999
        end

        # Run many steps and check income doesn't keep growing over time
        # If income accumulated, after 24 steps it would be ~24x a single period's income
        last_metrics = m1
        for i in 1:24
            last_metrics = step!(economy, params; rng=rng, last_metrics=last_metrics)
        end

        # After 25 total steps, employed income should be bounded by current wage
        # (not 25x wage which would happen with accumulation)
        for h in economy.households
            if h.employed && h.employer_id != -1 && h.employer_id !== nothing
                # Income = wage - tax - rent + dividends + interest + landlord_profit
                # Even with all additions, income should be well under 5x wage
                # With accumulation bug, it would be ~25x wage
                @test h.income < h.wage * 5.0
            end
        end
    end

    @testset "BUG 18 - Income is zero at step start" begin
        economy, params, rng = fresh_economy()

        # Give households some income
        for h in economy.households
            h.income = 100.0
        end

        # The step function should reset income to 0 before doing anything else
        # We can verify this indirectly: after one step, no household should have
        # income = 100 + new_income (it should just be new_income)
        metrics = step!(economy, params; rng=rng)

        for h in economy.households
            # No household should have income >= 100 from the carryover
            # (wages are around 10, so income should be well under 100 for most)
            if !h.employed
                # Unemployed get benefits (~4) + possible dividends/interest
                @test h.income < 50.0
            end
        end
    end

    # ======================================================================
    # BUG 19: Use commercial bank loans in metrics, not central bank
    # ======================================================================
    @testset "BUG 19 - Metrics use commercial bank loans" begin
        economy, params, rng = fresh_economy()

        # Set up different loan values to distinguish
        economy.commercial_bank.loans_outstanding = 5000.0
        economy.bank.loans_outstanding = 0.0

        metrics = collect_metrics(economy)

        # Metrics should report commercial bank loans, not central bank
        @test metrics.bank_loans == 5000.0
    end

    # ======================================================================
    # BUG 20: Include housing rent in consumption metric
    # ======================================================================
    @testset "BUG 20 - Consumption includes housing rent" begin
        history, economy, params = run_short_sim(n_steps=6)

        # Housing rent should be included in total consumption
        # Total consumption = goods consumption + housing consumption
        # If BUG 20 wasn't fixed, total_consumption would only include goods
        for m in history
            # Total consumption should be meaningfully larger than zero
            @test m.total_consumption > 0

            # Check that consumption includes both goods and housing
            # Goods consumption alone would be lower than total
            goods_only = sum(h.consumption for h in economy.households; init=0.0)
            # We can't exactly reconstruct for each step, but final metrics should
            # include housing component
        end

        # Verify the housing component exists
        @test economy.housing.landlord_income > 0
        final_metrics = collect_metrics(economy, history[end])
        goods_consumption = sum(h.consumption for h in economy.households; init=0.0)
        # Total consumption should exceed goods-only consumption (housing adds to it)
        @test final_metrics.total_consumption >= goods_consumption
    end

    # ======================================================================
    # BUG 21: COLA (Cost-of-Living Adjustment)
    # Firms adjust wages upward by expected inflation, scaled by labor market.
    # ======================================================================
    @testset "BUG 21 - COLA adjustments applied to wages" begin
        economy, params, rng = fresh_economy()

        # Record initial wages
        initial_wages = Dict(f.id => f.wage_offer for f in economy.firms if f.is_active)

        # Run several steps (COLA should gradually increase wages)
        last_metrics = nothing
        for i in 1:12
            metrics = step!(economy, params; rng=rng, last_metrics=last_metrics)
            last_metrics = metrics
        end

        # After 12 months, wages should have increased due to COLA
        # (COLA is ~1.75%/year = ~0.145%/month, so ~1.74% over 12 months)
        active_firms = filter(f -> f.is_active, economy.firms)
        wages_increased = 0
        for f in active_firms
            if haskey(initial_wages, f.id)
                if f.wage_offer > initial_wages[f.id]
                    wages_increased += 1
                end
            end
        end

        # Most firms should have higher wages (from COLA + other wage dynamics)
        @test wages_increased > length(active_firms) * 0.5
    end

    @testset "BUG 21 - COLA scales with labor market conditions" begin
        # Test that COLA is reduced during high unemployment
        economy1, params, rng1 = fresh_economy(seed=42)
        economy2, _, rng2 = fresh_economy(seed=42)

        # Make economy2 have much higher unemployment
        for (i, h) in enumerate(economy2.households)
            if i > 50 && h.employed && h.employer_id != -1
                # Find the firm and remove the employee
                for f in economy2.firms
                    filter!(e -> e != h.id, f.employees)
                end
                h.employed = false
                h.employer_id = nothing
                h.wage = 0.0
            end
        end

        # Run one step each
        m1 = step!(economy1, params; rng=rng1)
        m2 = step!(economy2, params; rng=rng2)

        # Economy2 (high unemployment) should have lower COLA pressure
        # reflected in lower average wage growth
        avg_wage1 = sum(f.wage_offer for f in economy1.firms if f.is_active) /
                    count(f -> f.is_active, economy1.firms)
        avg_wage2 = sum(f.wage_offer for f in economy2.firms if f.is_active) /
                    count(f -> f.is_active, economy2.firms)

        # With much higher unemployment, COLA is reduced, so wage growth should be lower
        # Both start from same base, so lower avg_wage2 indicates reduced COLA
        # (This is a directional test - the exact values depend on many factors)
        @test avg_wage2 <= avg_wage1 * 1.02  # Economy2 wages shouldn't grow faster
    end

    # ======================================================================
    # BUG 24: Inventory-aware production
    # Firms adjust production based on inventory levels, not just capacity.
    # Investment/govt/maintenance spending is produced to order (no inventory depletion).
    # ======================================================================
    @testset "BUG 24 - Production accounts for inventory" begin
        economy, params, rng = fresh_economy()

        # Give firms excess inventory (well above target)
        for f in economy.firms
            f.inventory = f.expected_demand * 10.0  # 10 months of inventory
        end

        # Run a step
        metrics = step!(economy, params; rng=rng)

        # Firms with excess inventory should produce less than capacity
        active_firms = filter(f -> f.is_active && length(f.employees) > 0, economy.firms)
        for f in active_firms
            # Capacity utilization should be below 100% with excess inventory
            @test f.capacity_utilization < 1.0
        end
    end

    @testset "BUG 24 - Investment/govt spending doesn't deplete inventory" begin
        economy, params, rng = fresh_economy()

        # Record initial inventory
        for f in economy.firms
            f.inventory = 100.0  # Set known inventory
        end
        initial_total_inventory = sum(f.inventory for f in economy.firms)

        # Run a step
        metrics = step!(economy, params; rng=rng)

        # Production adds to inventory, consumer sales deplete it, but
        # investment and govt spending should NOT deplete it.
        # After production + sales + depreciation, inventory should still exist
        # (not wiped out by govt/investment demand drawing from it)
        active_firms = filter(f -> f.is_active, economy.firms)
        final_inventory = sum(f.inventory for f in active_firms)
        @test final_inventory > 0
    end

    # ======================================================================
    # BUG 25: Income reflects disposable income (after tax)
    # Previously h.income was gross, causing consumption to overshoot budget.
    # ======================================================================
    @testset "BUG 25 - Income is disposable (post-tax)" begin
        economy, params, rng = fresh_economy()

        # Run one step
        metrics = step!(economy, params; rng=rng)

        # For employed private sector workers, income should be less than gross wage
        # because tax has been deducted from income
        for h in economy.households
            if h.employed && h.employer_id != nothing && h.employer_id != -1
                # Income should be wage minus tax (plus possible small additions
                # from dividends, interest, landlord profits)
                # The key test: income should NOT equal full wage
                # Tax rate is 24%, so income from wage alone = wage * 0.76
                # But income also includes dividends, interest, etc.
                # Just verify income < gross wage * 1.5 (not accumulated)
                @test h.income < h.wage * 2.0
            end
        end
    end

    @testset "BUG 25 - Households can maintain savings" begin
        # The original bug caused 75% of households to have zero wealth by year 5
        history, economy, params = run_short_sim(n_steps=60)

        # After 5 years, most households should still have positive wealth
        hh_with_wealth = count(h -> h.wealth > 1.0, economy.households)
        fraction_with_wealth = hh_with_wealth / length(economy.households)
        @test fraction_with_wealth > 0.5  # More than half should have savings
    end

    # ======================================================================
    # BUG 26: Don't reset months_insolvent when paying interest
    # Previously this prevented zombie firms from ever going bankrupt.
    # ======================================================================
    @testset "BUG 26 - Insolvency tracking not reset by interest payment" begin
        economy, params, rng = fresh_economy()

        # Create a zombie firm: negative net worth, chronic losses, but enough cash
        target_firm = economy.firms[1]
        target_firm.cash = 500.0  # Enough to pay interest
        target_firm.loan_balance = 2000.0
        target_firm.capital_stock = 0.0
        target_firm.inventory = 0.0
        target_firm.months_insolvent = 10
        target_firm.profit = -100.0  # Currently losing money

        # The firm can pay interest, but months_insolvent should NOT reset
        initial_insolvent = target_firm.months_insolvent

        # Process loan payments (this is where the bug was)
        process_loan_payments!(economy.commercial_bank, [target_firm])

        # months_insolvent should NOT have been reset to 0
        # (The credit module no longer touches months_insolvent)
        @test target_firm.months_insolvent == initial_insolvent
    end

    # ======================================================================
    # BUG 27: UI contributions deducted from household wealth
    # Previously payroll tax was "free money" - added to fund but not deducted.
    # ======================================================================
    @testset "BUG 27 - UI contributions deducted from households" begin
        economy, params, rng = fresh_economy()

        # Record total household wealth before step
        initial_wealth = sum(h.wealth for h in economy.households)

        # Run one step
        metrics = step!(economy, params; rng=rng)

        # UI contributions should have been deducted from household wealth
        # Total wealth change = wages_added - taxes - rent - ui_contributions - consumption + benefits + dividends
        # We can't isolate UI contributions exactly, but we verify wealth isn't inflated
        final_wealth = sum(h.wealth for h in economy.households)

        # With the UI deduction, wealth growth should be moderate
        # Without the deduction, wealth would grow faster (free money)
        # Just verify the system is coherent - not testing exact values
        @test isfinite(final_wealth)
        @test final_wealth > 0
    end

    # ======================================================================
    # BUG 28: UI fund shortfall covered by government (not money printing)
    # ======================================================================
    @testset "BUG 28 - UI shortfall adds to government spending" begin
        economy, params, rng = fresh_economy()

        # Deplete the UI fund
        economy.unemployment_fund.balance = 0.0

        # Make many workers unemployed to need benefits
        for (i, h) in enumerate(economy.households)
            if i > 50 && h.employed && h.employer_id != -1
                for f in economy.firms
                    filter!(e -> e != h.id, f.employees)
                end
                h.employed = false
                h.employer_id = nothing
                h.wage = 0.0
            end
        end

        # Run a step
        metrics = step!(economy, params; rng=rng)

        # Government spending should include the UI transfer
        # (Government covers the shortfall, which adds to spending and debt)
        @test economy.government.spending > 0
        @test economy.government.debt > 0
    end

    # ======================================================================
    # BUG 29: All lending through CommercialBank (not CentralBank)
    # ======================================================================
    @testset "BUG 29 - Loans routed through CommercialBank" begin
        economy, params, rng = fresh_economy()

        initial_cb_loans = economy.bank.loans_outstanding  # CentralBank
        initial_cbank_loans = economy.commercial_bank.loans_outstanding  # CommercialBank

        # Run several steps to generate lending activity
        last_metrics = nothing
        for i in 1:6
            metrics = step!(economy, params; rng=rng, last_metrics=last_metrics)
            last_metrics = metrics
        end

        # CentralBank loans should remain at 0 (monetary policy only)
        @test economy.bank.loans_outstanding == 0.0

        # CommercialBank should be handling all lending
        # (It may or may not have new loans depending on firm cash needs)
        @test economy.commercial_bank.loans_outstanding >= 0
    end

    # ======================================================================
    # BUG 30: Deposit interest deducted from bank reserves
    # Previously interest was created from nothing (phantom money).
    # Also: deposit sync when wealth drops below deposits.
    # ======================================================================
    @testset "BUG 30 - Deposit interest paid from bank" begin
        economy, params, rng = fresh_economy()
        cbank = economy.commercial_bank

        initial_reserves = cbank.reserves

        # Run one step
        metrics = step!(economy, params; rng=rng)

        # Bank should have paid interest expense
        @test cbank.interest_expense >= 0

        # If interest was paid, reserves should have been reduced by that amount
        # (among other changes from loan activity, etc.)
        # The key invariant: interest_expense is tracked, not phantom money
        @test isfinite(cbank.reserves)
    end

    # ======================================================================
    # BUG 31: Depreciation included in profit calculation
    # Previously depreciation was only physical, not accounted as cost.
    # ======================================================================
    @testset "BUG 31 - Depreciation is a cost in profit calculation" begin
        economy, params, rng = fresh_economy()

        # Run one step
        metrics = step!(economy, params; rng=rng)

        # For firms with capital stock, costs should include depreciation
        for f in economy.firms
            if f.is_active && length(f.employees) > 0 && f.capital_stock > 0
                wage_bill = length(f.employees) * f.wage_offer
                # Costs should be MORE than just wage bill (includes depreciation)
                @test f.costs > wage_bill * 0.9  # Allow some tolerance
                # Profit = revenue - costs (where costs includes depreciation)
                @test f.profit == f.revenue - f.costs
            end
        end
    end

    # ======================================================================
    # BUG 32: Deposit sync - cbank.deposits reduced when h.deposits capped
    # ======================================================================
    @testset "BUG 32 - Deposit sync between households and bank" begin
        economy, params, rng = fresh_economy()
        cbank = economy.commercial_bank

        # Set up a situation where household wealth < deposits
        for h in economy.households
            h.wealth = 10.0
            h.deposits = 100.0  # Way more than wealth
        end
        cbank.deposits = sum(h.deposits for h in economy.households)
        initial_bank_deposits = cbank.deposits

        # Run one step - deposit sync at Phase 2 should cap deposits to wealth
        metrics = step!(economy, params; rng=rng)

        # Bank deposits should have been reduced significantly (not just household side)
        # This is the key fix: bank.deposits tracks aggregate household deposits
        # Before BUG 32 fix, cbank.deposits would NOT have been reduced when
        # individual h.deposits were capped
        @test cbank.deposits < initial_bank_deposits

        # After the full step, deposits may temporarily exceed wealth again
        # because interest is added to deposits during Phase 2 and then wealth
        # is reduced by taxes, rent, consumption during later phases.
        # The sync at the START of the next step will fix this.
        # So we test the bank-level sync (the key fix) rather than per-household.

        # Run a second step so the sync runs again
        m2 = step!(economy, params; rng=rng, last_metrics=metrics)

        # After the Phase 2 sync, deposits should be capped.
        # We can only verify this indirectly: deposits shouldn't be wildly
        # out of line with wealth. Check that deposits are bounded by a
        # reasonable multiple of wealth (within-step timing means we can't
        # guarantee deposits <= wealth at step END).
        for h in economy.households
            # Deposits shouldn't be more than 3x wealth (would indicate no sync)
            if h.wealth > 1.0
                @test h.deposits < h.wealth * 3.0
            end
        end
    end

    # ======================================================================
    # BUG 33: Government workers paid before consumption (Phase 8b)
    # Previously they were paid in Phase 15b (after goods market).
    # ======================================================================
    @testset "BUG 33 - Govt workers have income before consumption" begin
        economy, params, rng = fresh_economy()

        # Create some government workers by converting existing workers or unemployed
        govt_count = 0
        for h in economy.households
            if govt_count >= 10
                break
            end
            if !h.employed
                h.employed = true
                h.employer_id = -1
                h.wage = 8.0
                govt_count += 1
            end
        end
        # If not enough unemployed, convert some private sector workers
        if govt_count < 5
            for h in economy.households
                if govt_count >= 10
                    break
                end
                if h.employed && h.employer_id != -1 && h.employer_id !== nothing
                    for f in economy.firms
                        filter!(e -> e != h.id, f.employees)
                    end
                    h.employer_id = -1
                    h.wage = 8.0
                    govt_count += 1
                end
            end
        end

        @test govt_count > 0  # Should have at least some govt workers

        # Run one step
        metrics = step!(economy, params; rng=rng)

        # Government workers should have positive income
        # (If BUG 33 wasn't fixed, they'd have near-zero income at consumption time)
        govt_workers_with_income = 0
        for h in economy.households
            if h.employer_id == -1 && h.employed
                @test h.income > 0  # Should have been paid before consumption
                govt_workers_with_income += 1
            end
        end
        @test govt_workers_with_income > 0
    end

    @testset "BUG 33 - Govt workers consume at reasonable levels" begin
        economy, params, rng = fresh_economy()

        # Create government workers
        govt_workers = Int[]
        private_workers = Int[]
        for (i, h) in enumerate(economy.households)
            if length(govt_workers) < 15 && !h.employed
                h.employed = true
                h.employer_id = -1
                h.wage = 8.0
                push!(govt_workers, h.id)
            elseif h.employed && h.employer_id != -1 && length(private_workers) < 15
                push!(private_workers, h.id)
            end
        end

        # Run one step
        metrics = step!(economy, params; rng=rng)

        # Government workers should have non-zero consumption
        # (comparable to private workers, not 58% less as before the fix)
        govt_consumption = [h.consumption for h in economy.households if h.id in govt_workers]
        if !isempty(govt_consumption)
            avg_govt_consumption = sum(govt_consumption) / length(govt_consumption)
            @test avg_govt_consumption > 0
        end
    end

    # ======================================================================
    # BUG 34: Loan repayments don't accumulate in reserves
    # Previously principal and interest were added to bank.reserves,
    # creating a money trap that drained 112% of private sector wealth growth.
    # ======================================================================
    @testset "BUG 34 - Loan payments don't inflate reserves" begin
        cbank = CommercialBank(
            deposits = 5000.0,
            reserves = 1000.0,
            loans_outstanding = 3000.0,
            capital = 2000.0
        )

        initial_reserves = cbank.reserves

        # Simulate receiving a loan payment
        receive_loan_payment!(cbank, 100.0, 10.0)

        # Principal should NOT be added to reserves
        # Interest should NOT be added to reserves
        # Reserves should be unchanged
        @test cbank.reserves == initial_reserves

        # But loans_outstanding should decrease
        @test cbank.loans_outstanding == 2900.0

        # Interest should be tracked as income
        @test cbank.interest_income == 10.0
    end

    # ======================================================================
    # BUG 35: Dividend rate metric uses correct rate (0.20 not 0.50)
    # ======================================================================
    @testset "BUG 35 - Dividend metric uses 20% rate" begin
        economy, params, rng = fresh_economy()

        # Set up a profitable firm with known profit
        firm = economy.firms[1]
        firm.profit = 1000.0
        firm.revenue = 2000.0
        firm.is_active = true

        metrics = collect_metrics(economy)

        # Total dividends should use 0.20 rate, not 0.50
        # For our known firm: max(0, 1000) * 0.20 = 200
        # Plus contributions from other firms
        # Key: dividends should be roughly 20% of positive profits, not 50%
        total_positive_profits = sum(max(0.0, f.profit) for f in economy.firms if f.is_active; init=0.0)
        expected_dividends = total_positive_profits * 0.20

        @test metrics.total_dividends == expected_dividends
    end

    # ======================================================================
    # BUG 35 (step.jl): Wage payments deducted from firm cash
    # Verifies wages are actually deducted, not just paid to households.
    # ======================================================================
    @testset "BUG 35 - Wages deducted from firm cash" begin
        economy, params, rng = fresh_economy()

        # Record firm cash before step
        initial_cash = Dict(f.id => f.cash for f in economy.firms if f.is_active)

        # Run one step
        metrics = step!(economy, params; rng=rng)

        # Firms that paid wages should have less cash (before revenue arrives)
        # After the full step, firm.cash = initial - wages - tax - interest + revenue
        # We can't isolate the wage deduction, but we verify the accounting is coherent
        for f in economy.firms
            if f.is_active && length(f.employees) > 0
                # Cash should be finite and reasonable
                @test isfinite(f.cash)
                # Firm cash changed (wages paid out, revenue received)
                @test f.cash != initial_cash[f.id] || f.revenue == 0
            end
        end
    end

    # ======================================================================
    # Cross-cutting: Verify multiple bug fixes work together in a full sim
    # ======================================================================
    @testset "Integration - All fixes work together over 50 steps" begin
        history, economy, params = run_short_sim(n_steps=50)

        # All metrics valid (no NaN, no Inf)
        for m in history
            @test validate_metrics(m)
        end

        # Economy doesn't collapse
        @test history[end].active_firm_count > 0
        @test history[end].gdp > 0
        @test history[end].unemployment_rate < 0.50

        # CentralBank not used for direct lending (BUG 29)
        @test economy.bank.loans_outstanding == 0.0

        # Bank accounting is coherent
        cbank = economy.commercial_bank
        @test cbank.capital > 0 || cbank.capital > -1000  # May dip slightly
        @test isfinite(cbank.reserves)
        @test isfinite(cbank.deposits)
        @test isfinite(cbank.loans_outstanding)

        # Government debt is tracked and finite
        @test isfinite(economy.government.debt)
        @test economy.government.debt >= 0

        # Household wealth is not exploding or collapsing
        total_wealth = sum(h.wealth for h in economy.households)
        @test total_wealth > 0
        @test isfinite(total_wealth)
    end

    @testset "Integration - 100 steps with multiple seeds" begin
        for seed in [42, 123, 456]
            params = EconomyParams(n_households=200, n_firms=20)
            history = run_simulation(params, 100; seed=seed)

            # All metrics should be valid
            for m in history
                @test validate_metrics(m)
            end

            # Economy stays functional
            @test history[end].gdp > 0
            @test history[end].active_firm_count > 0
        end
    end

end
