#!/usr/bin/env julia
using Printf
cd(@__DIR__)
include("src/econsim/EconSim.jl")
using .EconSim
using Statistics, Random

params = EconomyParams(n_households = 10000, n_firms = 800)
rng = Random.MersenneTwister(42)
economy = initialize_economy(params, rng)
last_metrics = collect_metrics(economy, nothing)

println("Month | Unemp | Priv Margin | Priv WB/Rev | Priv Rev | Priv Cost | NP Margin | Govt Margin | Firms")
println("-"^110)

for step in 1:120
    global last_metrics
    metrics = step!(economy, params; rng=rng, last_metrics=last_metrics)
    last_metrics = metrics
    
    if step <= 6 || step % 12 == 0
        hh = economy.households
        firms_all = economy.firms
        active = filter(f -> f.is_active, firms_all)
        private = filter(f -> f.sector in (:private, :contractor, :self_employed), active)
        np = filter(f -> f.sector == :nonprofit, active)
        govt_f = filter(f -> f.sector == :government, active)
        
        n_emp = count(h -> h.employed, hh)
        urate = 1.0 - n_emp/10000
        
        priv_rev = sum(f.revenue for f in private; init=0.0)
        priv_cost = sum(f.costs for f in private; init=0.0)
        priv_wb = sum(length(f.employees) * f.wage_offer for f in private; init=0.0)
        priv_margin = priv_rev > 0 ? (priv_rev - priv_cost) / priv_rev : 0.0
        priv_wb_rev = priv_rev > 0 ? priv_wb / priv_rev : 0.0
        
        np_rev = sum(f.revenue for f in np; init=0.0)
        np_cost = sum(f.costs for f in np; init=0.0)
        np_margin = np_rev > 0 ? (np_rev - np_cost) / np_rev : 0.0
        
        govt_rev = sum(f.revenue for f in govt_f; init=0.0)
        govt_cost = sum(f.costs for f in govt_f; init=0.0)
        govt_margin = govt_rev > 0 ? (govt_rev - govt_cost) / govt_rev : 0.0
        
        @printf("  %3d  | %5.1f%% | %+7.1f%%    | %5.1f%%      | %7.0f  | %7.0f  | %+7.1f%%  | %+7.1f%%    | %4d\n",
            step, urate*100, priv_margin*100, priv_wb_rev*100, priv_rev, priv_cost,
            np_margin*100, govt_margin*100, length(active))
    end
end
