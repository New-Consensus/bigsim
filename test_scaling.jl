#!/usr/bin/env julia
# Diagnostic: test economy at both 1K and 10K scale

using Pkg
Pkg.activate(".")

include("src/econsim/EconSim.jl")
using .EconSim
using Statistics: mean

println("=" ^ 80)
println("SCALING DIAGNOSTIC TEST")
println("=" ^ 80)

for (nh, nf) in [(1000, 80), (10000, 800)]
    println("\n" * "=" ^ 60)
    println("Testing: $nh households, $nf firms")
    println("=" ^ 60)
    
    params = EconomyParams(n_households = nh, n_firms = nf)
    
    # Run 480 steps (40 years)
    history, eco = run_simulation_with_economy(params, 480; seed=42, verbose=false)
    
    # Analyze results
    # Skip first 60 months (5 year warm-up)
    stable = history[61:end]
    
    avg_unemp = sum(m.unemployment_rate for m in stable) / length(stable)
    avg_inflation = sum(m.inflation for m in stable) / length(stable)
    
    # GDP growth (CAGR from year 5 to year 40)
    gdp_start = mean([m.gdp for m in history[49:60]])
    gdp_end = mean([m.gdp for m in history[469:480]])
    years = 35.0
    gdp_cagr = (gdp_end / gdp_start)^(1/years) - 1
    
    # Firm margins
    margins = Float64[]
    for m in stable
        if m.gdp > 0
            push!(margins, m.avg_profit_margin)
        end
    end
    avg_margin = isempty(margins) ? NaN : sum(margins) / length(margins)
    
    # Active firms at end
    n_active = count(f -> f.is_active, eco.firms)
    
    # Revenue per employee vs cost per employee
    private_firms = filter(f -> f.is_active && f.sector in (:private, :contractor, :self_employed), eco.firms)
    total_rev = sum(f.revenue for f in private_firms; init=0.0)
    total_emp = sum(length(f.employees) for f in private_firms; init=0)
    total_costs = sum(f.costs for f in private_firms; init=0.0)
    rev_per_emp = total_emp > 0 ? total_rev / total_emp : 0.0
    cost_per_emp = total_emp > 0 ? total_costs / total_emp : 0.0
    
    # Average markup at end
    avg_markup = sum(f.markup for f in private_firms; init=0.0) / max(length(private_firms), 1)
    
    # Print results
    println("\nResults (after 5yr warm-up):")
    println("  Avg unemployment:   $(round(avg_unemp * 100, digits=2))%")
    println("  Avg inflation:      $(round(avg_inflation * 100, digits=3))%/month")
    println("  GDP CAGR:           $(round(gdp_cagr * 100, digits=2))%")
    println("  Avg profit margin:  $(round(avg_margin * 100, digits=2))%")
    println("  Active firms (end): $n_active / $(length(eco.firms))")
    println("  Rev/employee (end): $(round(rev_per_emp, digits=2))")
    println("  Cost/employee (end):$(round(cost_per_emp, digits=2))")
    println("  Avg markup (end):   $(round(avg_markup * 100, digits=2))%")
    
    # Check unemployment trajectory (is it rising?)
    early_unemp = sum(m.unemployment_rate for m in history[61:120]) / 60
    late_unemp = sum(m.unemployment_rate for m in history[421:480]) / 60
    println("  Early unemp (yr5-10): $(round(early_unemp * 100, digits=2))%")
    println("  Late unemp (yr35-40): $(round(late_unemp * 100, digits=2))%")
    
    # Check if hitting success criteria
    ok_unemp = 0.03 <= avg_unemp <= 0.07
    ok_gdp = 0.01 <= gdp_cagr <= 0.04
    ok_margin = 0.05 <= avg_margin <= 0.12
    
    println("\n  SUCCESS CRITERIA:")
    println("    Unemployment 3-7%: $(ok_unemp ? "✅" : "❌") ($( round(avg_unemp*100, digits=1))%)")
    println("    GDP CAGR 1-4%:     $(ok_gdp ? "✅" : "❌") ($(round(gdp_cagr*100, digits=1))%)")
    println("    Margin 5-12%:      $(ok_margin ? "✅" : "❌") ($(round(avg_margin*100, digits=1))%)")
end

# end
