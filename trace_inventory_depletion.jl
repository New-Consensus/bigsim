# Trace inventory depletion in first few months
using Pkg
Pkg.activate(".")
include("src/econsim/EconSim.jl")
using .EconSim
using Random, Statistics, Printf

params = EconomyParams()
rng = Random.MersenneTwister(42)
economy = initialize_economy(params, rng)

# Check initial state
firms = filter(f -> f.is_active, economy.firms)
total_inv = sum(f.inventory for f in firms)
total_exp_demand = sum(f.expected_demand for f in firms)
@printf("INITIAL: total_inventory=%.1f, total_expected_demand=%.1f, inv_months=%.1f\n", 
    total_inv, total_exp_demand, total_inv / total_exp_demand)

global last_metrics = nothing
for step_num in 1:24
    # snapshot pre-step inventory
    firms_pre = filter(f -> f.is_active, economy.firms)
    inv_before = sum(f.inventory for f in firms_pre)
    
    metrics = step!(economy, params; rng=rng, last_metrics=last_metrics)
    global last_metrics = metrics
    
    firms_post = filter(f -> f.is_active, economy.firms)
    inv_after = sum(f.inventory for f in firms_post)
    total_sales = sum(f.sales for f in firms_post)
    total_production = metrics.total_production
    total_revenue = sum(f.revenue for f in firms_post)
    
    # Government spending from metrics
    govt_spend = metrics.government_spending
    
    @printf("Step %3d: inv_before=%.0f → production=%.0f → sales=%.0f → inv_after=%.0f (%.1f months) | cap_util=%.0f%% | unemp=%.1f%% | govt_spend=%.0f | revenue=%.0f\n",
        step_num, inv_before, total_production, total_sales, inv_after,
        metrics.inventory_months, metrics.avg_capacity_utilization * 100,
        metrics.unemployment_rate * 100, govt_spend, total_revenue)
end
