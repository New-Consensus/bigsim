#!/usr/bin/env julia
# More detailed diagnostic focused on profit margins

using Pkg
Pkg.activate(".")

include("src/econsim/EconSim.jl")
using .EconSim
using Statistics: mean

println("=" ^ 80)
println("DETAILED MARGIN DIAGNOSTIC")
println("=" ^ 80)

for (nh, nf) in [(1000, 80), (10000, 800)]
    println("\n" * "=" ^ 60)
    println("Testing: $nh households, $nf firms")
    println("=" ^ 60)
    
    params = EconomyParams(n_households = nh, n_firms = nf)
    
    # Run shorter - 120 steps (10 years) to focus on early dynamics
    history, eco = run_simulation_with_economy(params, 240; seed=42, verbose=false)
    
    # Look at month 12, 60, 120, 240
    for t in [12, 60, 120, 240]
        m = history[t]
        println("\n  --- Month $t (Year $(t÷12)) ---")
        println("  Unemployment: $(round(m.unemployment_rate * 100, digits=1))%")
        println("  GDP: $(round(m.gdp, digits=0))")
        println("  Inflation: $(round(m.inflation * 100, digits=3))%/mo")
        println("  Avg price: $(round(m.avg_price, digits=3))")
        println("  Avg profit margin (metric): $(round(m.avg_profit_margin * 100, digits=1))%")
    end
    
    # Deep dive into firm economics at end
    println("\n  --- Firm Economics at Month 240 ---")
    private_firms = filter(f -> f.is_active && f.sector in (:private, :contractor, :self_employed), eco.firms)
    np_firms = filter(f -> f.is_active && f.sector == :nonprofit, eco.firms)
    govt_firms = filter(f -> f.is_active && f.sector == :government, eco.firms)
    
    # Private sector margins
    priv_rev = sum(f.revenue for f in private_firms; init=0.0)
    priv_costs = sum(f.costs for f in private_firms; init=0.0)
    priv_emp = sum(length(f.employees) for f in private_firms; init=0)
    priv_profit = sum(f.profit for f in private_firms; init=0.0)
    
    println("  PRIVATE sector:")
    println("    Count: $(length(private_firms))")
    println("    Employees: $priv_emp")
    println("    Total revenue:  $(round(priv_rev, digits=0))")
    println("    Total costs:    $(round(priv_costs, digits=0))")
    println("    Total profit:   $(round(priv_profit, digits=0))")
    println("    Margin:         $(round(priv_profit / max(priv_rev, 1) * 100, digits=1))%")
    println("    Rev/emp:        $(round(priv_rev / max(priv_emp, 1), digits=2))")
    println("    Cost/emp:       $(round(priv_costs / max(priv_emp, 1), digits=2))")
    
    # Break down costs
    priv_wage_bill = sum(length(f.employees) * f.wage_offer for f in private_firms; init=0.0)
    priv_depreciation = sum(f.capital_stock * 0.01 * 10.0 for f in private_firms; init=0.0)
    priv_interest = sum(f.interest_due for f in private_firms; init=0.0) + 
                    sum(f.investment_loan * (0.05/12) for f in private_firms; init=0.0)
    
    println("    Wage bill:      $(round(priv_wage_bill, digits=0)) ($(round(priv_wage_bill/max(priv_costs,1)*100, digits=1))% of costs)")
    println("    Depreciation:   $(round(priv_depreciation, digits=0)) ($(round(priv_depreciation/max(priv_costs,1)*100, digits=1))% of costs)")
    println("    Interest:       $(round(priv_interest, digits=0))")
    println("    Avg wage:       $(round(priv_wage_bill / max(priv_emp, 1), digits=2))")
    println("    Avg markup:     $(round(mean([f.markup for f in private_firms]) * 100, digits=1))%")
    println("    Avg price:      $(round(mean([f.price for f in private_firms]), digits=3))")
    println("    Avg productivity: $(round(mean([f.productivity for f in private_firms]), digits=3))")
    
    # Compute marginal cost and theoretical price
    avg_wage = priv_wage_bill / max(priv_emp, 1)
    avg_prod = mean([f.productivity for f in private_firms])
    avg_markup = mean([f.markup for f in private_firms])
    mc = avg_wage / avg_prod
    theoretical_price = mc * (1 + avg_markup)
    println("    Marginal cost:  $(round(mc, digits=3))")
    println("    Theoretical price (mc*(1+markup)): $(round(theoretical_price, digits=3))")
    
    # NONPROFIT sector
    if !isempty(np_firms)
        np_rev = sum(f.revenue for f in np_firms; init=0.0)
        np_costs = sum(f.costs for f in np_firms; init=0.0)
        np_emp = sum(length(f.employees) for f in np_firms; init=0)
        println("\n  NONPROFIT sector:")
        println("    Count: $(length(np_firms)), Employees: $np_emp")
        println("    Revenue: $(round(np_rev, digits=0)), Costs: $(round(np_costs, digits=0))")
    end
    
    # GOVERNMENT sector
    if !isempty(govt_firms)
        govt_rev = sum(f.revenue for f in govt_firms; init=0.0)
        govt_costs = sum(f.costs for f in govt_firms; init=0.0)
        govt_emp = sum(length(f.employees) for f in govt_firms; init=0)
        println("\n  GOVERNMENT sector:")
        println("    Count: $(length(govt_firms)), Employees: $govt_emp")
        println("    Revenue: $(round(govt_rev, digits=0)), Costs: $(round(govt_costs, digits=0))")
    end
    
    # Revenue sources analysis
    println("\n  --- Revenue Source Analysis ---")
    total_hh_wages = sum(h.wage for h in eco.households if h.employed; init=0.0)
    total_hh_income = sum(h.income for h in eco.households; init=0.0)
    total_hh_consumption = sum(h.consumption for h in eco.households; init=0.0)
    println("    Total HH wages:       $(round(total_hh_wages, digits=0))")
    println("    Total HH income:      $(round(total_hh_income, digits=0))")
    println("    Total HH consumption: $(round(total_hh_consumption, digits=0))")
    println("    Consumption/income:   $(round(total_hh_consumption / max(total_hh_income, 1) * 100, digits=1))%")
    
    # Government spending
    println("    Govt spending:         $(round(eco.government.spending, digits=0))")
    println("    Govt tax revenue:      $(round(eco.government.tax_revenue, digits=0))")
end
