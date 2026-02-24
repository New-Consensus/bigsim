# Tests for step function and metrics collection

using Test
using Random

# Include the EconSim module
include(joinpath(@__DIR__, "..", "src", "econsim", "EconSim.jl"))
using .EconSim

@testset "Step Function & Metrics" begin
    
    @testset "StepMetrics struct" begin
        # Default construction
        metrics = StepMetrics()
        @test metrics.step == 0
        @test metrics.gdp == 0.0
        @test metrics.unemployment_rate == 0.0
        @test metrics.avg_price == 1.0
        @test metrics.inflation == 0.0
        @test metrics.active_firm_count == 0
        
        # Custom construction
        metrics = StepMetrics(
            step = 10,
            gdp = 5000.0,
            unemployment_rate = 0.05,
            avg_wage = 10.0,
            avg_price = 1.2,
            inflation = 0.02,
            avg_profit_margin = 0.15,
            total_inventory = 1000.0,
            active_firm_count = 50,
            bank_loans = 500.0,
            bad_debt = 10.0,
            total_consumption = 4500.0,
            total_production = 5000.0
        )
        @test metrics.step == 10
        @test metrics.gdp == 5000.0
        @test metrics.unemployment_rate == 0.05
        @test metrics.inflation == 0.02
    end
    
    @testset "validate_metrics" begin
        # Valid metrics
        valid = StepMetrics(
            step = 1,
            gdp = 1000.0,
            unemployment_rate = 0.05,
            avg_wage = 10.0,
            avg_price = 1.0,
            inflation = 0.01,
            avg_profit_margin = 0.10,
            total_inventory = 100.0,
            active_firm_count = 10
        )
        @test validate_metrics(valid) == true
        
        # NaN is invalid
        nan_metrics = StepMetrics(gdp = NaN)
        @test validate_metrics(nan_metrics) == false
        
        # Inf is invalid
        inf_metrics = StepMetrics(avg_price = Inf)
        @test validate_metrics(inf_metrics) == false
        
        # Negative GDP is invalid
        neg_gdp = StepMetrics(gdp = -100.0)
        @test validate_metrics(neg_gdp) == false
        
        # Unemployment > 1 is invalid
        high_unemp = StepMetrics(unemployment_rate = 1.5)
        @test validate_metrics(high_unemp) == false
        
        # Unemployment < 0 is invalid
        neg_unemp = StepMetrics(unemployment_rate = -0.1)
        @test validate_metrics(neg_unemp) == false
    end

    @testset "fiscal debt revenue stabilizer activation" begin
        params = FiscalLaborStabilizerParams(
            debt_revenue_stabilizer_enabled = true,
            debt_revenue_start = 1.0,
            debt_revenue_full = 2.0,
            debt_revenue_max_surtax = 0.25,
            debt_revenue_relief_u3_start = 0.07,
            debt_revenue_relief_u3_full = 0.11,
            debt_revenue_relief_floor = 0.35,
        )

        # Below debt threshold: no surcharge.
        @test EconSim._fiscal_debt_revenue_surtax_rate(params, 0.05, 0.95) == 0.0

        # At full debt pressure and low unemployment: full surcharge rate applies.
        full_rate = EconSim._fiscal_debt_revenue_surtax_rate(params, 0.05, 2.0)
        @test full_rate ≈ 0.25 atol = 1e-6

        # High unemployment should taper surcharge down to the configured floor.
        tapered = EconSim._fiscal_debt_revenue_surtax_rate(params, 0.09, 2.0)
        @test 0.0 < tapered < 0.25
        @test EconSim._fiscal_debt_revenue_surtax_rate(params, 0.11, 2.0) ≈ 0.0875 atol = 1e-6
    end

    @testset "fiscal debt primary-balance guardrail activation" begin
        params = FiscalLaborStabilizerParams(
            debt_primary_balance_enabled = true,
            debt_primary_balance_start = 1.0,
            debt_primary_balance_full = 2.0,
            debt_primary_balance_max_cut = 0.30,
            debt_primary_balance_u3_relief_start = 0.07,
            debt_primary_balance_u3_relief_full = 0.12,
            debt_primary_balance_u3_relief_floor = 0.40,
        )

        # Below debt threshold: no spending cut.
        @test EconSim._fiscal_debt_primary_balance_cut_share(params, 0.05, 0.95) == 0.0

        # At full debt pressure and low unemployment: full cut share applies.
        full_cut = EconSim._fiscal_debt_primary_balance_cut_share(params, 0.05, 2.0)
        @test full_cut ≈ 0.30 atol = 1e-6

        # High unemployment tapers cut pressure down to configured floor.
        tapered_cut = EconSim._fiscal_debt_primary_balance_cut_share(params, 0.10, 2.0)
        @test 0.0 < tapered_cut < 0.30
        @test EconSim._fiscal_debt_primary_balance_cut_share(params, 0.12, 2.0) ≈ 0.12 atol = 1e-6
    end

    @testset "fiscal debt stock levy activation" begin
        params = FiscalLaborStabilizerParams(
            debt_stock_levy_enabled = true,
            debt_stock_levy_start = 1.0,
            debt_stock_levy_full = 2.0,
            debt_stock_levy_max_rate = 0.02,
            debt_stock_levy_u3_relief_start = 0.07,
            debt_stock_levy_u3_relief_full = 0.12,
            debt_stock_levy_u3_relief_floor = 0.30,
        )

        # Below debt threshold: no levy.
        @test EconSim._fiscal_debt_stock_levy_rate(params, 0.05, 0.95) == 0.0

        # At full debt pressure and low unemployment: full levy rate applies.
        full_levy_rate = EconSim._fiscal_debt_stock_levy_rate(params, 0.05, 2.0)
        @test full_levy_rate ≈ 0.02 atol = 1e-6

        # High unemployment should taper levy down to configured floor.
        tapered_levy = EconSim._fiscal_debt_stock_levy_rate(params, 0.10, 2.0)
        @test 0.0 < tapered_levy < 0.02
        @test EconSim._fiscal_debt_stock_levy_rate(params, 0.12, 2.0) ≈ 0.006 atol = 1e-6
    end

    @testset "fiscal debt surplus target activation" begin
        params = FiscalLaborStabilizerParams(
            debt_surplus_target_enabled = true,
            debt_surplus_target_start = 1.0,
            debt_surplus_target_full = 2.0,
            debt_surplus_target_max_annual_gdp_share = 0.04,
            debt_surplus_target_u3_relief_start = 0.07,
            debt_surplus_target_u3_relief_full = 0.12,
            debt_surplus_target_u3_relief_floor = 0.20,
        )

        # Below debt threshold: no surplus target pressure.
        @test EconSim._fiscal_debt_surplus_target_share(params, 0.05, 0.95) == 0.0

        # At full debt pressure and low unemployment: full target applies.
        full_target = EconSim._fiscal_debt_surplus_target_share(params, 0.05, 2.0)
        @test full_target ≈ 0.04 atol = 1e-6

        # High unemployment tapers target down to configured floor.
        tapered_target = EconSim._fiscal_debt_surplus_target_share(params, 0.10, 2.0)
        @test 0.0 < tapered_target < 0.04
        @test EconSim._fiscal_debt_surplus_target_share(params, 0.12, 2.0) ≈ 0.008 atol = 1e-6
    end

    @testset "phase 5 weak-demand damping is bounded and monotonic" begin
        threshold = 0.98
        floor = 0.40

        no_damp = EconSim._phase5_weak_demand_damping(1.02, threshold, floor)
        mild_damp = EconSim._phase5_weak_demand_damping(0.95, threshold, floor)
        deep_damp = EconSim._phase5_weak_demand_damping(0.70, threshold, floor)

        @test no_damp == 1.0
        @test floor <= mild_damp < 1.0
        @test deep_damp >= floor
        @test deep_damp <= mild_damp
    end

    @testset "is_economy_stable" begin
        # Stable economy
        stable = StepMetrics(
            unemployment_rate = 0.05,
            gdp = 1000.0,
            active_firm_count = 50,
            inflation = 0.02
        )
        @test is_economy_stable(stable) == true
        
        # Collapsed economy (high unemployment)
        collapsed = StepMetrics(
            unemployment_rate = 0.60,  # 60% unemployment
            gdp = 1000.0,
            active_firm_count = 50,
            inflation = 0.02
        )
        @test is_economy_stable(collapsed) == false
        
        # No GDP
        no_gdp = StepMetrics(
            unemployment_rate = 0.05,
            gdp = 0.0,
            active_firm_count = 50,
            inflation = 0.02
        )
        @test is_economy_stable(no_gdp) == false
        
        # No firms
        no_firms = StepMetrics(
            unemployment_rate = 0.05,
            gdp = 1000.0,
            active_firm_count = 0,
            inflation = 0.02
        )
        @test is_economy_stable(no_firms) == false
        
        # Hyperinflation
        hyperinflation = StepMetrics(
            unemployment_rate = 0.05,
            gdp = 1000.0,
            active_firm_count = 50,
            inflation = 0.60  # 60% inflation in one month!
        )
        @test is_economy_stable(hyperinflation) == false
    end
    
    @testset "collect_metrics - basic" begin
        # Create a minimal economy
        rng = Random.MersenneTwister(42)
        params = EconomyParams(n_households = 100, n_firms = 10)
        economy = initialize_economy(params, rng)
        
        # Collect initial metrics
        metrics = collect_metrics(economy)
        
        @test metrics.step == 0
        @test metrics.gdp >= 0
        @test 0.0 <= metrics.unemployment_rate <= 1.0
        @test metrics.avg_wage >= 0
        @test metrics.avg_price > 0
        @test metrics.active_firm_count > 0
        @test validate_metrics(metrics)
    end
    
    @testset "collect_metrics - inflation calculation" begin
        rng = Random.MersenneTwister(42)
        params = EconomyParams(n_households = 100, n_firms = 10)
        economy = initialize_economy(params, rng)
        
        # First metrics (no last_metrics)
        m1 = collect_metrics(economy)
        @test m1.inflation == 0.0  # No previous period
        
        # Manually adjust prices and recollect
        original_avg_price = m1.avg_price
        for f in economy.firms
            f.price *= 1.05  # 5% price increase
        end
        
        # Second metrics with last_metrics
        m2 = collect_metrics(economy, m1)
        @test m2.inflation ≈ 0.05 atol=0.01  # Should be ~5% inflation
    end
    
    @testset "single step runs without error" begin
        rng = Random.MersenneTwister(42)
        params = EconomyParams(n_households = 100, n_firms = 10)
        economy = initialize_economy(params, rng)
        
        # Run single step
        metrics = step!(economy, params; rng=rng)
        
        # Check it worked
        @test metrics.step == 1
        @test validate_metrics(metrics)
        @test economy.step == 1
        
        # Basic sanity checks
        @test metrics.gdp > 0  # Some economic activity
        @test metrics.unemployment_rate >= 0
        @test metrics.unemployment_rate <= 1
    end

    @testset "firm composition diagnostics are internally consistent" begin
        rng = Random.MersenneTwister(42)
        params = EconomyParams(n_households = 150, n_firms = 15)
        economy = initialize_economy(params, rng)

        # Diagnostics are runtime-populated by firm_dynamics; defaults should be zero.
        baseline_metrics = collect_metrics(economy)
        @test baseline_metrics.firm_churn_entries_total == 0
        @test baseline_metrics.firm_churn_exits_total == 0
        @test baseline_metrics.firm_churn_entry_attempts_total == 0

        metrics = step!(economy, params; rng = rng)
        active_is_active = count(f -> f.is_active, economy.firms)

        @test metrics.firm_churn_active_after == active_is_active
        @test metrics.firm_churn_net_change == metrics.firm_churn_entries_total - metrics.firm_churn_exits_total
        @test metrics.firm_churn_entry_attempts_total >= metrics.firm_churn_entries_total
        @test metrics.firm_churn_reconcile_pass
        @test metrics.firm_churn_reconcile_total_stock_flow_residual == 0
        @test metrics.firm_churn_reconcile_entry_attempts_total_residual == 0
        @test metrics.firm_churn_reconcile_entries_total_residual == 0
        @test metrics.firm_churn_reconcile_exits_total_residual == 0
        @test metrics.firm_churn_reconcile_sector_before_total_residual == 0
        @test metrics.firm_churn_reconcile_sector_after_total_residual == 0
        @test metrics.firm_churn_reconcile_sector_exits_total_residual == 0
        @test metrics.firm_churn_reconcile_sector_flow_private_residual == 0
        @test metrics.firm_churn_reconcile_sector_flow_contractor_residual == 0
        @test metrics.firm_churn_reconcile_sector_flow_nonprofit_residual == 0
        @test metrics.firm_churn_reconcile_sector_flow_government_residual == 0
        @test metrics.firm_churn_reconcile_sector_flow_religious_residual == 0
        @test metrics.firm_churn_reconcile_sector_flow_self_employed_residual == 0
        @test metrics.firm_churn_reconcile_age_before_total_residual == 0
        @test metrics.firm_churn_reconcile_age_after_total_residual == 0
        @test metrics.firm_churn_reconcile_age_exits_total_residual == 0

        @test 0.0 <= metrics.firm_churn_age_survival_0_12 <= 1.0
        @test 0.0 <= metrics.firm_churn_age_survival_13_60 <= 1.0
        @test 0.0 <= metrics.firm_churn_age_survival_61_plus <= 1.0

        if metrics.firm_churn_active_after > 0
            @test isapprox(
                metrics.firm_churn_age_share_after_0_12 +
                metrics.firm_churn_age_share_after_13_60 +
                metrics.firm_churn_age_share_after_61_plus,
                1.0;
                atol = 1e-9
            )
        end
    end

    @testset "firm entry allocation budgets are bounded and composition-aware" begin
        params = EconomyParams(n_households = 1000, n_firms = 80)
        firm_params = FirmDynamicsParams()
        active_counts = (
            private = 40,
            contractor = 3,
            nonprofit = 1,
            government = 1,
            religious = 1,
            self_employed = 0,
        )
        exits_by_sector = (
            private = 0,
            contractor = 0,
            nonprofit = 3,
            government = 2,
            religious = 1,
            self_employed = 0,
        )

        budgets = EconSim._allocate_entry_sector_budgets(
            8,
            active_counts,
            exits_by_sector,
            firm_params,
            params,
        )

        @test budgets.private + budgets.contractor + budgets.nonprofit +
              budgets.government + budgets.religious == 8
        @test budgets.private >= 1
        @test budgets.contractor <= 2
        @test budgets.nonprofit == 0
        @test budgets.government == 0
        @test budgets.religious == 0
    end

    @testset "firm exit relief factors are bounded and composition-aware" begin
        params = EconomyParams(n_households = 200, n_firms = 20)
        firm_params = FirmDynamicsParams(
            exit_relief_private_max = 1.3,
            exit_relief_contractor_max = 1.5,
            exit_relief_deficit_half_saturation = 0.20,
        )
        firms = Firm[]
        for id in 1:19
            push!(firms, Firm(id = id, is_active = true, sector = :private))
        end
        push!(firms, Firm(id = 20, is_active = false, sector = :contractor))

        relief = EconSim._sector_exit_relief_factors(firms, firm_params, params)
        @test 1.0 <= relief.private <= firm_params.exit_relief_private_max
        @test 1.0 <= relief.contractor <= firm_params.exit_relief_contractor_max
        @test relief.contractor > relief.private
    end

    @testset "identify_bankrupt_firms preserves immediate insolvency and softens non-terminal exits" begin
        params = EconomyParams(n_households = 200, n_firms = 20)
        firm_params = FirmDynamicsParams(
            exit_loss_months = 24,
            exit_relief_private_max = 1.30,
            exit_relief_contractor_max = 1.60,
            exit_relief_deficit_half_saturation = 0.20,
            exit_relief_insolvency_weight = 1.0,
            exit_relief_zero_employee_weight = 1.0,
            exit_relief_micro_weight = 1.0,
        )

        # Contractor is underweight, so non-terminal exit thresholds are softened.
        firms = Firm[
            Firm(id = 1, sector = :contractor, is_active = true, months_insolvent = 24, loan_balance = 10.0, capital_stock = 5.0, inventory = 0.0, cash = 0.0),
            Firm(id = 2, sector = :contractor, is_active = true, is_insolvent = true),
        ]
        for id in 3:42
            push!(firms, Firm(id = id, sector = :private, is_active = true))
        end

        bankrupt = EconSim.identify_bankrupt_firms(firms, firm_params, params)
        bankrupt_ids = Set(f.id for f in bankrupt)
        @test 2 in bankrupt_ids
        @test !(1 in bankrupt_ids)
    end
    
    @testset "step increments economy.step" begin
        rng = Random.MersenneTwister(42)
        params = EconomyParams(n_households = 100, n_firms = 10)
        economy = initialize_economy(params, rng)
        
        @test economy.step == 0
        
        step!(economy, params; rng=rng)
        @test economy.step == 1
        
        step!(economy, params; rng=rng)
        @test economy.step == 2
        
        step!(economy, params; rng=rng)
        @test economy.step == 3
    end
    
    @testset "10 steps run without error" begin
        rng = Random.MersenneTwister(42)
        params = EconomyParams(n_households = 200, n_firms = 20)
        economy = initialize_economy(params, rng)
        
        last_metrics = nothing
        for i in 1:10
            metrics = step!(economy, params; rng=rng, last_metrics=last_metrics)
            
            @test metrics.step == i
            @test validate_metrics(metrics)
            
            last_metrics = metrics
        end
        
        @test economy.step == 10
    end
    
    @testset "100 steps run without error" begin
        rng = Random.MersenneTwister(42)
        params = EconomyParams(n_households = 500, n_firms = 50)
        economy = initialize_economy(params, rng)
        
        last_metrics = nothing
        for i in 1:100
            metrics = step!(economy, params; rng=rng, last_metrics=last_metrics)
            
            @test metrics.step == i
            @test validate_metrics(metrics)
            
            last_metrics = metrics
        end
        
        @test economy.step == 100
        
        # Check economy is still running
        @test is_economy_stable(last_metrics) || last_metrics.active_firm_count > 0
    end
    
    @testset "step phases execute in order" begin
        rng = Random.MersenneTwister(42)
        params = EconomyParams(n_households = 100, n_firms = 10)
        economy = initialize_economy(params, rng)
        
        # Record initial state
        initial_firm_cash = [f.cash for f in economy.firms]
        initial_household_wealth = [h.wealth for h in economy.households]
        
        # Run one step
        metrics = step!(economy, params; rng=rng)
        
        # Verify production happened (firm ages should increment)
        for f in economy.firms
            @test f.age == 1
        end
        
        # Verify wages were paid (household wealth should change)
        employed_count = count(h -> h.employed, economy.households)
        @test employed_count > 0  # Should have employed workers
        
        # Verify market cleared (firms should have revenue or sales)
        total_sales = sum(f.sales for f in economy.firms)
        @test total_sales > 0  # Some goods should be sold
        
        # Verify metrics are consistent
        @test metrics.total_production > 0
        @test metrics.active_firm_count > 0
    end
    
    @testset "wage payment phase" begin
        rng = Random.MersenneTwister(42)
        params = EconomyParams(n_households = 100, n_firms = 10)
        economy = initialize_economy(params, rng)
        
        # Record initial wealth of employed households
        employed_before = filter(h -> h.employed, economy.households)
        initial_wealth = sum(h.wealth for h in employed_before)
        
        # Run step
        step!(economy, params; rng=rng)
        
        # Employed households should have received wages
        employed_after = filter(h -> h.employed, economy.households)
        final_wealth = sum(h.wealth for h in employed_after)
        
        # Wealth should have increased by wage payments (minus consumption)
        # Note: Some wealth went to consumption, but income was added
        @test length(employed_after) > 0
    end
    
    @testset "production phase" begin
        rng = Random.MersenneTwister(42)
        params = EconomyParams(n_households = 100, n_firms = 10)
        economy = initialize_economy(params, rng)
        
        # Record initial inventory
        initial_inventory = sum(f.inventory for f in economy.firms)
        
        # Run step
        metrics = step!(economy, params; rng=rng)
        
        # Production should have added to inventory (even if some was sold)
        @test metrics.total_production > 0
        
        # Each firm with employees should have produced
        for f in economy.firms
            if length(f.employees) > 0
                expected_output = length(f.employees) * f.productivity
                @test expected_output > 0
            end
        end
    end
    
    @testset "market clearing phase" begin
        rng = Random.MersenneTwister(42)
        params = EconomyParams(n_households = 100, n_firms = 10)
        economy = initialize_economy(params, rng)
        
        # Run step
        metrics = step!(economy, params; rng=rng)
        
        # Households should have consumed
        @test metrics.total_consumption > 0
        
        # Firms should have revenue
        total_revenue = sum(f.revenue for f in economy.firms)
        @test total_revenue > 0
        
        # Consumption should approximately equal revenue (money flows)
        @test isapprox(metrics.total_consumption, total_revenue, rtol=0.1)
    end
    
    @testset "unemployment fund collects and pays" begin
        rng = Random.MersenneTwister(42)
        params = EconomyParams(n_households = 100, n_firms = 10)
        economy = initialize_economy(params, rng)
        
        initial_balance = economy.unemployment_fund.balance
        
        # Run step
        step!(economy, params; rng=rng)
        
        # Fund balance should have changed (contributions - benefits)
        # With low unemployment, should have net positive inflow
        n_unemployed = count(h -> !h.employed, economy.households)
        n_employed = count(h -> h.employed, economy.households)
        
        # If more employed than unemployed, fund should grow or stay stable
        if n_employed > n_unemployed * 10  # Heavily employed
            @test economy.unemployment_fund.balance >= 0
        end
    end
    
    @testset "profit calculation" begin
        rng = Random.MersenneTwister(42)
        params = EconomyParams(n_households = 100, n_firms = 10)
        economy = initialize_economy(params, rng)
        
        # Run step
        step!(economy, params; rng=rng)
        
        # Check profit calculation for each firm
        for f in economy.firms
            # Profit = revenue - costs
            calculated_profit = f.revenue - f.costs
            @test f.profit ≈ calculated_profit atol=0.01
            
            # Costs should be wage_bill + interest
            wage_bill = length(f.employees) * f.wage_offer
            expected_costs = wage_bill + f.interest_due
            @test f.costs ≈ expected_costs atol=0.01
        end
    end
    
    @testset "metrics are reasonable (no NaN, no Inf)" begin
        rng = Random.MersenneTwister(42)
        params = EconomyParams(n_households = 500, n_firms = 50)
        economy = initialize_economy(params, rng)
        
        last_metrics = nothing
        for i in 1:50
            metrics = step!(economy, params; rng=rng, last_metrics=last_metrics)
            
            # All metrics should be valid
            @test validate_metrics(metrics)
            
            # Specific checks
            @test !isnan(metrics.gdp)
            @test !isinf(metrics.gdp)
            @test !isnan(metrics.unemployment_rate)
            @test !isinf(metrics.unemployment_rate)
            @test !isnan(metrics.inflation)
            @test !isinf(metrics.inflation)
            @test !isnan(metrics.avg_wage)
            @test !isinf(metrics.avg_wage)
            @test !isnan(metrics.avg_price)
            @test !isinf(metrics.avg_price)
            
            last_metrics = metrics
        end
    end
    
    @testset "bankruptcy handling preserves creditor seniority" begin
        rng = Random.MersenneTwister(42)
        params = EconomyParams(n_households = 100, n_firms = 10)
        economy = initialize_economy(params, rng)

        firm = economy.firms[1]
        firm.cash = 200.0
        firm.loan_balance = 500.0
        firm.investment_loan = 100.0
        firm.months_insolvent = 3
        firm.is_active = true

        # Ensure outstanding loan stock can absorb repayment + writeoff.
        economy.commercial_bank.loans_outstanding += 600.0

        initial_bad_debt = economy.commercial_bank.total_bad_debt
        initial_loans = economy.commercial_bank.loans_outstanding
        bankrupt_employees = copy(firm.employees)

        EconSim.process_bankruptcy!(
            firm,
            economy.households,
            economy.commercial_bank,
            economy.bank;
            rng = rng,
        )

        # Firm should be fully cleaned up.
        @test length(firm.employees) == 0
        @test firm.cash == 0.0
        @test firm.inventory == 0.0
        @test firm.loan_balance == 0.0
        @test firm.investment_loan == 0.0

        # Debt resolution should be: 200 principal repaid, 400 written off.
        @test economy.commercial_bank.total_bad_debt ≈ initial_bad_debt + 400.0 atol = 1e-6
        @test economy.commercial_bank.loans_outstanding ≈ initial_loans - 600.0 atol = 1e-6

        # Former employees should be detached from employer.
        for emp_id in bankrupt_employees
            h = findfirst(h -> h.id == emp_id, economy.households)
            if !isnothing(h)
                @test economy.households[h].employed == false
                @test economy.households[h].employer_id === nothing
            end
        end
    end
    
    @testset "summarize_history" begin
        # Create some fake history
        history = [
            StepMetrics(step=1, unemployment_rate=0.05, gdp=1000.0, inflation=0.01, bad_debt=0.0),
            StepMetrics(step=2, unemployment_rate=0.06, gdp=1010.0, inflation=0.02, bad_debt=0.0),
            StepMetrics(step=3, unemployment_rate=0.04, gdp=1020.0, inflation=0.01, bad_debt=10.0),
        ]
        
        summary = summarize_history(history)
        
        @test summary.n_steps == 3
        @test summary.avg_unemployment ≈ 0.05 atol=0.01
        @test summary.max_unemployment == 0.06
        @test summary.min_gdp == 1000.0
        @test summary.total_bad_debt == 10.0
        
        # GDP growth
        expected_growth = (1020.0 - 1000.0) / 1000.0
        @test summary.gdp_growth ≈ expected_growth atol=0.001
        
        # Empty history
        empty_summary = summarize_history(StepMetrics[])
        @test empty_summary.n_steps == 0
    end

end
