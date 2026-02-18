#!/usr/bin/env julia
"""Diagnose WHY firms are dying after base_wage scale change."""

include(joinpath(@__DIR__, "..", "..", "src", "econsim", "EconSim.jl"))
using .EconSim
using Random
using Printf
using Statistics

seed = 2
n_households = 10000
n_firms = 1000

params = EconomyParams(n_households=n_households, n_firms=n_firms)
rng = Random.MersenneTwister(seed)
economy = initialize_economy(params, rng)

prev_metrics = collect_metrics(economy, nothing)

# Track firm stats monthly for first 36 months
for step in 1:36
    global prev_metrics
    
    # Pre-step snapshot
    active_firms = filter(f -> f.is_active, economy.firms)
    
    metrics = step!(economy, params; rng=rng, last_metrics=prev_metrics)
    prev_metrics = metrics
    
    # Post-step analysis
    new_active = filter(f -> f.is_active, economy.firms)
    died = length(active_firms) - length(new_active)
    
    if step <= 12 || step % 6 == 0
        avg_cash = mean(f.cash for f in new_active)
        avg_revenue = mean(f.revenue for f in new_active)
        avg_costs = mean(f.costs for f in new_active)
        avg_profit = mean(f.profit for f in new_active)
        avg_employees = mean(length(f.employees) for f in new_active)
        pct_negative_cash = count(f -> f.cash < 0, new_active) / length(new_active) * 100
        pct_negative_profit = count(f -> f.profit < 0, new_active) / length(new_active) * 100
        avg_insolvent_months = mean(f.months_insolvent for f in new_active)
        avg_inventory = mean(f.inventory for f in new_active)
        avg_sales = mean(f.sales for f in new_active)
        
        @printf("Mo %2d | Firms: %4d (-%d) | AvgCash: %8.0f | AvgRev: %6.0f | AvgCost: %6.0f | AvgProfit: %7.0f | NegCash: %4.1f%% | NegProfit: %4.1f%% | AvgEmp: %.1f | Insol: %.1f | Inv: %.1f | Sales: %.1f\n",
            step, length(new_active), died, avg_cash, avg_revenue, avg_costs, avg_profit,
            pct_negative_cash, pct_negative_profit, avg_employees, avg_insolvent_months,
            avg_inventory, avg_sales)
    end
end

# Detailed look at a few firms that died
println("\n--- SAMPLE DEAD FIRMS ---")
dead_firms = filter(f -> !f.is_active, economy.firms)
for f in dead_firms[1:min(5, length(dead_firms))]
    @printf("Firm %d: cash=%.0f, revenue=%.0f, costs=%.0f, profit=%.0f, employees=%d, months_insol=%d, loan=%.0f, inv_loan=%.0f, capital=%.1f, sector=%s\n",
        f.id, f.cash, f.revenue, f.costs, f.profit, length(f.employees), f.months_insolvent, f.loan_balance, f.investment_loan, f.capital_stock, f.sector)
end

# Check: what do household wages look like vs firm wage offers?
employed = filter(h -> h.employed, economy.households)
unemployed = filter(h -> !h.employed, economy.households)
active = filter(f -> f.is_active, economy.firms)
println("\n--- WAGE MISMATCH ANALYSIS ---")
println("Employed: $(length(employed)), Unemployed: $(length(unemployed))")
if !isempty(employed)
    println("  Employed wage range: $(round(minimum(h.wage for h in employed)))-$(round(maximum(h.wage for h in employed)))")
end
if !isempty(unemployed)
    res_wages = [h.reservation_wage for h in unemployed]
    println("  Unemployed reservation wage: mean=$(round(mean(res_wages))), median=$(round(median(res_wages))), min=$(round(minimum(res_wages))), max=$(round(maximum(res_wages)))")
end
if !isempty(active)
    wage_offers = [f.wage_offer for f in active]
    println("  Firm wage offers: mean=$(round(mean(wage_offers))), median=$(round(median(wage_offers))), min=$(round(minimum(wage_offers))), max=$(round(maximum(wage_offers)))")
end

println("\n--- DEMAND ANALYSIS ---")
println("Total consumption: $(round(sum(h.consumption for h in economy.households)))")
println("Total firm revenue: $(round(sum(f.revenue for f in active)))")
println("Total firm sales (units): $(round(sum(f.sales for f in active), digits=1))")
println("Total firm inventory (units): $(round(sum(f.inventory for f in active), digits=1))")
println("Avg price: $(round(mean(f.price for f in active), digits=1))")

println("\nDone!")
