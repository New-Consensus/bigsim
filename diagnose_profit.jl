#!/usr/bin/env julia
# Diagnose: Why are costs > revenue?

cd(@__DIR__)
include("src/econsim/EconSim.jl")
using .EconSim
using Statistics, Random, Printf

n_hh = 10000
n_firms = 800
params = EconomyParams(n_households=n_hh, n_firms=n_firms)
rng = Random.MersenneTwister(42)
economy = initialize_economy(params, rng)
last_metrics = collect_metrics(economy, nothing)

for step in 1:36
    global last_metrics
    metrics = step!(economy, params; rng=rng, last_metrics=last_metrics)
    last_metrics = metrics
    
    if step in [1, 3, 6, 12, 24, 36]
        hh = economy.households
        firms_all = economy.firms
        active = filter(f -> f.is_active, firms_all)
        private = filter(f -> f.sector in (:private, :contractor, :self_employed), active)
        
        n_emp = count(h -> h.employed, hh)
        total_wages = sum(h.wage for h in hh if h.employed)
        total_revenue = sum(f.revenue for f in private)
        total_wage_bill = sum(length(f.employees) * f.wage_offer for f in private)
        
        # Break down costs
        inv_params = InvestmentParams()
        total_depreciation = 0.0
        total_wc_interest = 0.0
        total_inv_interest = 0.0
        for f in private
            depreciation_units = f.capital_stock * inv_params.depreciation_rate
            capital_cost_per_unit = max(f.productivity * 10, 10.0)
            total_depreciation += depreciation_units * capital_cost_per_unit
            total_wc_interest += f.interest_due
            total_inv_interest += f.investment_loan * (inv_params.investment_loan_rate / 12)
        end
        
        total_costs = sum(f.costs for f in private)
        total_profit = sum(f.profit for f in private)
        total_consumption = sum(h.consumption for h in hh)
        
        # Revenue breakdown (approximate)
        total_hh_consumption_spend = total_consumption
        govt_spend = economy.government.spending
        total_investment_spend = sum(f.investment for f in private; init=0.0)
        
        @printf("\n--- Month %d ---\n", step)
        @printf("  Employment: %d/%d (%.1f%%)\n", n_emp, n_hh, 100*n_emp/n_hh)
        @printf("  REVENUE BREAKDOWN:\n")
        @printf("    Total revenue:      %8.0f\n", total_revenue)
        @printf("    HH consumption:     %8.0f\n", total_hh_consumption_spend)
        @printf("    Govt spending:      %8.0f\n", govt_spend)
        @printf("    Investment:         %8.0f\n", total_investment_spend)
        @printf("  COST BREAKDOWN:\n")
        @printf("    Total costs:        %8.0f\n", total_costs)
        @printf("    Wage bill:          %8.0f\n", total_wage_bill)
        @printf("    Depreciation:       %8.0f\n", total_depreciation)
        @printf("    WC interest:        %8.0f\n", total_wc_interest)
        @printf("    Inv interest:       %8.0f\n", total_inv_interest)
        @printf("  PROFIT = revenue - costs = %.0f\n", total_profit)
        @printf("  Depreciation as %% of costs: %.1f%%\n", 100*total_depreciation/max(total_costs,1))
        @printf("  Wage bill as %% of revenue: %.1f%%\n", 100*total_wage_bill/max(total_revenue,1))
        
        # Check: avg capital stock per firm 
        avg_capital = mean([f.capital_stock for f in private])
        avg_emp = mean([Float64(length(f.employees)) for f in private])
        @printf("  Avg capital/firm: %.1f, Avg emp/firm: %.1f\n", avg_capital, avg_emp)
        @printf("  Total capital stock: %.0f\n", sum(f.capital_stock for f in private))
    end
end
