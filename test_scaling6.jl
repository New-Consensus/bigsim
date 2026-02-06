#!/usr/bin/env julia
# Early dynamics comparison at 1K vs 10K

using Pkg
Pkg.activate(".")

include("src/econsim/EconSim.jl")
using .EconSim
using Statistics: mean
using Random

for (nh, nf) in [(1000, 80), (10000, 800)]
    println("\n" * "=" ^ 60)
    println("Testing: $nh households, $nf firms")
    println("=" ^ 60)
    
    params = EconomyParams(n_households = nh, n_firms = nf)
    rng = Random.MersenneTwister(42)
    eco = EconSim.initialize_economy(params, rng)
    
    # Check initialization
    private_firms = filter(f -> f.is_active && f.sector in (:private, :contractor, :self_employed), eco.firms)
    n_priv_emp = sum(length(f.employees) for f in private_firms; init=0)
    total_exp_demand = sum(f.expected_demand for f in private_firms; init=0.0)
    total_inventory = sum(f.inventory for f in private_firms; init=0.0)
    avg_price = mean([f.price for f in private_firms])
    total_init_revenue = sum(f.revenue for f in private_firms; init=0.0)
    
    println("  INIT:")
    println("    Private firms: $(length(private_firms)), emp: $n_priv_emp")
    println("    Total expected demand (units): $(round(total_exp_demand, digits=0))")
    println("    Total inventory: $(round(total_inventory, digits=0))")
    println("    Avg price: $(round(avg_price, digits=3))")
    println("    Total init revenue: $(round(total_init_revenue, digits=0))")
    println("    Revenue per emp: $(round(total_init_revenue / max(n_priv_emp, 1), digits=2))")
    
    # Run 12 months
    local last_metrics = EconSim.collect_metrics(eco, nothing)
    for step in 1:12
        metrics = EconSim.step!(eco, params; rng=rng, last_metrics=last_metrics)
        last_metrics = metrics
        
        pf = filter(f -> f.is_active && f.sector in (:private, :contractor, :self_employed), eco.firms)
        pe = sum(length(f.employees) for f in pf; init=0)
        pr = sum(f.revenue for f in pf; init=0.0)
        pc = sum(f.costs for f in pf; init=0.0)
        pw = sum(length(f.employees) * f.wage_offer for f in pf; init=0.0)
        margin = pr > 0 ? (pr - pc) / pr * 100 : -999.0
        
        println("  M$(lpad(step,2)): unemp=$(round(metrics.unemployment_rate*100,digits=1))%, " *
                "priv_emp=$pe, rev=$(round(pr,digits=0)), costs=$(round(pc,digits=0)), " *
                "wages=$(round(pw,digits=0)), margin=$(round(margin,digits=1))%")
    end
end
