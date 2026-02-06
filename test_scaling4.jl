#!/usr/bin/env julia
# Track capital accumulation over time

using Pkg
Pkg.activate(".")

include("src/econsim/EconSim.jl")
using .EconSim
using Statistics: mean
using Random

println("Capital stock tracking over time")

params = EconomyParams(n_households = 1000, n_firms = 80)
rng = Random.MersenneTwister(42)
eco = EconSim.initialize_economy(params, rng)

# Check initial capital
private_firms = filter(f -> f.is_active && f.sector in (:private, :contractor, :self_employed), eco.firms)
init_cap = sum(f.capital_stock for f in private_firms; init=0.0)
init_emp = sum(length(f.employees) for f in private_firms; init=0)
println("Month 0: total capital=$(round(init_cap, digits=0)), total emp=$init_emp, cap/emp=$(round(init_cap/max(init_emp,1), digits=1))")

# Run step by step and track
last_metrics = EconSim.collect_metrics(eco, nothing)
for step in 1:240
    metrics = EconSim.step!(eco, params; rng=rng, last_metrics=last_metrics)
    global last_metrics = metrics
    
    if step % 12 == 0
        pf = filter(f -> f.is_active && f.sector in (:private, :contractor, :self_employed), eco.firms)
        tc = sum(f.capital_stock for f in pf; init=0.0)
        te = sum(length(f.employees) for f in pf; init=0)
        ti = sum(f.investment for f in pf; init=0.0)
        avg_profit = mean([f.profit for f in pf])
        nf = length(pf)
        println("Month $step: firms=$nf, total_cap=$(round(tc, digits=0)), " *
                "emp=$te, cap/emp=$(round(tc/max(te,1), digits=1)), " *
                "invest=$(round(ti, digits=0)), avg_profit=$(round(avg_profit, digits=1))")
    end
end
