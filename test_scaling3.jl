#!/usr/bin/env julia
# Deep dive into depreciation and capital stock

using Pkg
Pkg.activate(".")

include("src/econsim/EconSim.jl")
using .EconSim
using Statistics: mean

for (nh, nf) in [(1000, 80), (10000, 800)]
    println("\n" * "=" ^ 60)
    println("Testing: $nh households, $nf firms")
    println("=" ^ 60)
    
    params = EconomyParams(n_households = nh, n_firms = nf)
    history, eco = run_simulation_with_economy(params, 240; seed=42)
    
    private_firms = filter(f -> f.is_active && f.sector in (:private, :contractor, :self_employed), eco.firms)
    
    for f in private_firms[1:min(5, length(private_firms))]
        emp = length(f.employees)
        dep = f.capital_stock * 0.01 * 10.0
        wage_bill = emp * f.wage_offer
        println("  Firm $(f.id) ($(f.sector)): emp=$(emp), capital=$(round(f.capital_stock, digits=1)), " *
                "wage_bill=$(round(wage_bill, digits=1)), depr=$(round(dep, digits=1)), " *
                "rev=$(round(f.revenue, digits=1)), cost=$(round(f.costs, digits=1)), " *
                "profit=$(round(f.profit, digits=1))")
    end
    
    # Averages
    avg_capital = mean([f.capital_stock for f in private_firms])
    avg_emp = mean([Float64(length(f.employees)) for f in private_firms])
    avg_revenue = mean([f.revenue for f in private_firms])
    avg_depr = mean([f.capital_stock * 0.01 * 10.0 for f in private_firms])
    avg_wage_bill = mean([length(f.employees) * f.wage_offer for f in private_firms])
    
    println("\n  AVERAGES:")
    println("    Capital stock:  $(round(avg_capital, digits=1))")
    println("    Employees:      $(round(avg_emp, digits=1))")
    println("    Revenue:        $(round(avg_revenue, digits=1))")
    println("    Wage bill:      $(round(avg_wage_bill, digits=1))")
    println("    Depreciation:   $(round(avg_depr, digits=1))")
    println("    Depr/Revenue:   $(round(avg_depr / max(avg_revenue, 1) * 100, digits=1))%")
    
    # What margin would be without depreciation?
    total_rev = sum(f.revenue for f in private_firms; init=0.0)
    total_costs_no_dep = sum(length(f.employees) * f.wage_offer + f.interest_due + f.investment_loan * (0.05/12) for f in private_firms; init=0.0)
    total_dep = sum(f.capital_stock * 0.01 * 10.0 for f in private_firms; init=0.0)
    println("    Margin WITHOUT depr: $(round((total_rev - total_costs_no_dep) / max(total_rev, 1) * 100, digits=1))%")
    println("    Margin WITH depr:    $(round((total_rev - total_costs_no_dep - total_dep) / max(total_rev, 1) * 100, digits=1))%")
    
    # Check initial capital stock vs what theory says it should be
    # From initialize: capital = target_emp * base_productivity / 0.5 * 1.2
    # So for 10 employees: 10 * 1.0 / 0.5 * 1.2 = 24
    # Depreciation: 24 * 0.01 * 10 = 2.4/month, wage bill for 10: ~100/month
    # So 2.4% of wage bill - seems OK
    # But if capital GROWS through investment, the ratio could get worse
    println("    Avg capital/employee: $(round(avg_capital / max(avg_emp, 1), digits=1))")
    println("    Theory initial capital/emp: $(1.0 / 0.5 * 1.2)")
end
