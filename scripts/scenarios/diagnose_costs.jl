#!/usr/bin/env julia
"""Diagnose WHY costs spike between month 1 and 2."""

include(joinpath(@__DIR__, "..", "..", "src", "econsim", "EconSim.jl"))
using .EconSim
using Random
using Printf
using Statistics

params = EconomyParams(n_households=10000, n_firms=1000)
rng = Random.MersenneTwister(2)
economy = initialize_economy(params, rng)

prev_metrics = collect_metrics(economy, nothing)

# Snapshot 5 firms before and after each step
sample_ids = [1, 6, 7, 8, 11]  # First 5 active firms

for step in 1:3
    global prev_metrics
    
    active = filter(f -> f.is_active, economy.firms)
    sample = filter(f -> f.id in sample_ids, active)
    
    println("\n=== BEFORE STEP $step ===")
    for f in sample
        wage_bill = length(f.employees) * f.wage_offer
        @printf("  Firm %3d: wage_offer=%6.0f, price=%6.0f, employees=%d, wage_bill=%8.0f, cash=%10.0f, revenue=%8.0f, costs=%8.0f, profit=%8.0f, capital=%.1f\n",
            f.id, f.wage_offer, f.price, length(f.employees), wage_bill, f.cash, f.revenue, f.costs, f.profit, f.capital_stock)
        # Show individual worker wages
        if !isempty(f.employees)
            worker_wages = [economy.households[eid].wage for eid in f.employees]
            @printf("    Worker wages: %s\n", join([@sprintf("%.0f", w) for w in worker_wages], ", "))
        end
    end
    
    metrics = step!(economy, params; rng=rng, last_metrics=prev_metrics)
    prev_metrics = metrics
    
    sample_after = filter(f -> f.id in sample_ids, filter(f -> f.is_active, economy.firms))
    println("\n=== AFTER STEP $step ===")
    for f in sample_after
        wage_bill = length(f.employees) * f.wage_offer
        actual_wage_bill = isempty(f.employees) ? 0.0 : sum(economy.households[eid].wage for eid in f.employees)
        @printf("  Firm %3d: wage_offer=%6.0f, price=%6.0f, employees=%d, offer_bill=%8.0f, actual_bill=%8.0f, cash=%10.0f, revenue=%8.0f, costs=%8.0f, profit=%8.0f\n",
            f.id, f.wage_offer, f.price, length(f.employees), wage_bill, actual_wage_bill, f.cash, f.revenue, f.costs, f.profit)
    end
end

println("\nDone!")
