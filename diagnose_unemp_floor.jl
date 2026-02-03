# Diagnose unemployment floor breach in seed 456
# Trace month-by-month unemployment to find when/why it dips below 3%

using Pkg
Pkg.activate(".")

include("src/econsim/EconSim.jl")
using .EconSim

using Random
using Statistics
using Printf

function run_traced(; seed=456)
    params = EconomyParams()
    rng = Random.MersenneTwister(seed)
    economy = initialize_economy(params, rng)
    
    history = []
    last_metrics = nothing
    
    println("Month | Unemp% | #Unemp | #Emp | #GovEmp | #Firms | AvgFirmSize | Separations(est)")
    println("-" ^ 100)
    
    for step in 1:240
        # Count state before step
        n_unemp_before = count(h -> !h.employed, economy.households)
        
        metrics = step!(economy, params; rng=rng, last_metrics=last_metrics)
        push!(history, metrics)
        last_metrics = metrics
        
        unemp_pct = metrics.unemployment_rate * 100
        n_unemp = count(h -> !h.employed, economy.households)
        n_emp = count(h -> h.employed, economy.households)
        n_govt = count(h -> h.employer_id == -1 && h.employed, economy.households)
        n_firms = metrics.active_firm_count
        avg_size = n_emp > 0 && n_firms > 0 ? (n_emp - n_govt) / n_firms : 0
        
        # Count workers in transition (recently separated, can't be hired yet)
        n_in_transition = count(h -> !h.employed && h.months_unemployed < 3, economy.households)
        
        # Print when unemployment is low or at cycle boundaries
        if unemp_pct < 4.5 || step % 12 == 0 || step <= 12
            @printf("  %3d  | %5.1f%% | %5d  | %4d |   %4d  |  %4d  |    %5.1f    | transition: %d\n",
                step, unemp_pct, n_unemp, n_emp, n_govt, n_firms, avg_size, n_in_transition)
        end
    end
    
    # Summary
    unemp_rates = [m.unemployment_rate for m in history]
    min_unemp = minimum(unemp_rates)
    min_idx = argmin(unemp_rates)
    println("\n=== SUMMARY ===")
    @printf("Min unemployment: %.1f%% at month %d\n", min_unemp * 100, min_idx)
    @printf("Avg unemployment: %.1f%%\n", mean(unemp_rates) * 100)
    @printf("Max unemployment: %.1f%%\n", maximum(unemp_rates) * 100)
    
    # Show distribution
    println("\nUnemployment distribution (months spent at each level):")
    for threshold in [3.0, 3.5, 4.0, 4.5, 5.0, 6.0, 7.0, 8.0, 9.0, 10.0]
        months_below = count(r -> r * 100 < threshold, unemp_rates)
        @printf("  Below %.1f%%: %d months\n", threshold, months_below)
    end
end

run_traced(seed=456)
