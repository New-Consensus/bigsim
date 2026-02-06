#!/usr/bin/env julia
# Diagnostic script: compare 1K vs 10K households
# Goal: find what breaks at scale

cd(@__DIR__)
include("src/econsim/EconSim.jl")
using .EconSim
using Statistics, Random, Printf

function run_diagnostic(n_hh, n_firms, n_steps; seed=42)
    params = EconomyParams(n_households=n_hh, n_firms=n_firms)
    rng = Random.MersenneTwister(seed)
    economy = initialize_economy(params, rng)
    
    println("\n========== INITIALIZATION ($n_hh households, $n_firms firms) ==========")
    
    # Check initialization values
    hh = economy.households
    firms = economy.firms
    active = filter(f -> f.is_active, firms)
    private = filter(f -> f.sector in (:private, :contractor, :self_employed), active)
    
    n_employed = count(h -> h.employed, hh)
    total_wages = sum(h.wage for h in hh if h.employed)
    total_wealth = sum(h.wealth for h in hh)
    total_firm_cash = sum(f.cash for f in active)
    total_private_cash = sum(f.cash for f in private)
    avg_firm_emp = mean([length(f.employees) for f in active])
    avg_private_emp = mean([length(f.employees) for f in private])
    
    println("  Households: $n_hh, Employed: $n_employed ($(round(100*n_employed/n_hh, digits=1))%)")
    println("  Total firms: $(length(active)), Private: $(length(private))")
    println("  Avg employees/firm (all): $(round(avg_firm_emp, digits=1))")
    println("  Avg employees/firm (private): $(round(avg_private_emp, digits=1))")
    println("  Total wages/month: $(round(total_wages, digits=0))")
    println("  Per-capita wage: $(round(total_wages/max(n_employed,1), digits=2))")
    println("  Total HH wealth: $(round(total_wealth, digits=0))")
    println("  Per-capita wealth: $(round(total_wealth/n_hh, digits=2))")
    println("  Total firm cash (all): $(round(total_firm_cash, digits=0))")
    println("  Total firm cash (private): $(round(total_private_cash, digits=0))")
    println("  Avg private firm cash: $(round(total_private_cash/max(length(private),1), digits=0))")
    
    # Check firm cash vs wage bill
    for f in private[1:min(5, length(private))]
        wb = length(f.employees) * f.wage_offer
        months_cash = wb > 0 ? f.cash / wb : Inf
        println("  Firm $(f.id) [$(f.sector)]: $(length(f.employees)) emp, cash=$(round(f.cash, digits=0)), wage_bill=$(round(wb, digits=0)), months_cash=$(round(months_cash, digits=1))")
    end
    
    # Check hiring cap
    unemp_rate = 1.0 - n_employed/n_hh
    if unemp_rate > 0.09
        cap_rate = 0.025
    elseif unemp_rate > 0.07
        cap_rate = 0.020 + (unemp_rate - 0.07) / 0.02 * 0.005
    elseif unemp_rate < 0.025
        cap_rate = 0.010
    elseif unemp_rate < 0.035
        cap_rate = 0.012
    elseif unemp_rate < 0.045
        cap_rate = 0.015
    elseif unemp_rate < 0.06
        cap_rate = 0.018
    else
        cap_rate = 0.020
    end
    max_hires = max(12, round(Int, n_hh * cap_rate))
    
    # Separation rate: ~2% of employed per month (private), less for others
    est_separations = round(Int, n_employed * 0.015)  # blended rate
    
    println("  Hiring cap: $max_hires/month (rate=$(cap_rate))")
    println("  Est separations: ~$est_separations/month")
    println("  Net hiring capacity: $(max_hires - est_separations)/month")
    
    # --- Now run simulation ---
    println("\n--- Running $n_steps steps ---")
    
    history = Vector{Any}(undef, n_steps)
    last_metrics = collect_metrics(economy, nothing)
    
    for step in 1:n_steps
        metrics = step!(economy, params; rng=rng, last_metrics=last_metrics)
        history[step] = metrics
        last_metrics = metrics
        
        if step <= 6 || step % 12 == 0
            hh = economy.households
            firms_now = economy.firms
            active_now = filter(f -> f.is_active, firms_now)
            private_now = filter(f -> f.sector in (:private, :contractor, :self_employed), active_now)
            
            n_emp = count(h -> h.employed, hh)
            urate = 1.0 - n_emp/n_hh
            total_w = sum(h.wage for h in hh if h.employed)
            total_rev = sum(f.revenue for f in private_now)
            total_costs = sum(f.costs for f in private_now)
            total_profit = sum(f.profit for f in private_now)
            total_consumption = sum(h.consumption for h in hh)
            avg_markup = mean([f.markup for f in private_now])
            avg_price = mean([f.price for f in private_now])
            total_inventory = sum(f.inventory for f in private_now)
            avg_cap_util = mean([f.capacity_utilization for f in private_now])
            
            # Circular flow check
            flow_ratio = total_rev > 0 ? total_consumption / total_rev : 0.0
            
            @printf("  M%3d: unemp=%5.1f%%, wages=%7.0f, rev=%7.0f, costs=%7.0f, profit=%7.0f, cons=%7.0f, flow=%.2f, markup=%.3f, price=%.2f, inv=%.0f, cap_util=%.1f%%\n",
                step, 100*urate, total_w, total_rev, total_costs, total_profit, total_consumption,
                flow_ratio, avg_markup, avg_price, total_inventory, 100*avg_cap_util)
        end
    end
    
    return history, economy
end

# Run at 1K
println("="^80)
println("TEST 1: 1K households, 80 firms (should work)")
println("="^80)
h1, e1 = run_diagnostic(1000, 80, 60)

println("\n\n")

# Run at 10K
println("="^80)
println("TEST 2: 10K households, 800 firms (broken?)")
println("="^80)
h10, e10 = run_diagnostic(10000, 800, 60)
