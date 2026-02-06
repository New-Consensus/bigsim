#!/usr/bin/env julia
# Revenue breakdown: where does firm revenue come from?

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
    history, eco = run_simulation_with_economy(params, 60; seed=42)
    
    # Snapshot at month 60
    m = history[60]
    private_firms = filter(f -> f.is_active && f.sector in (:private, :contractor, :self_employed), eco.firms)
    all_firms = filter(f -> f.is_active, eco.firms)
    
    println("\n  --- Month 60 Summary ---")
    
    # Total wages (all sectors)
    total_wages_all = sum(length(f.employees) * f.wage_offer for f in all_firms; init=0.0)
    total_wages_private = sum(length(f.employees) * f.wage_offer for f in private_firms; init=0.0)
    total_emp = sum(length(f.employees) for f in all_firms; init=0)
    total_emp_private = sum(length(f.employees) for f in private_firms; init=0)
    
    # Revenue
    total_revenue = sum(f.revenue for f in private_firms; init=0.0)
    
    # Household info
    total_hh_wages = sum(h.wage for h in eco.households if h.employed; init=0.0)
    total_hh_income = sum(h.income for h in eco.households; init=0.0)
    total_hh_consumption = sum(h.consumption for h in eco.households; init=0.0)
    total_hh_wealth = sum(h.wealth for h in eco.households; init=0.0)
    
    # Government
    govt = eco.government
    gf = eco.govt_spending_flow
    
    println("  Employment: $total_emp (private: $total_emp_private)")
    println("  Total wages (all sectors): $(round(total_wages_all, digits=0))")
    println("  Total wages (private):     $(round(total_wages_private, digits=0))")
    println("  HH total wages:            $(round(total_hh_wages, digits=0))")
    println("  HH total income:           $(round(total_hh_income, digits=0))")
    println("  HH consumption:            $(round(total_hh_consumption, digits=0))")
    println("  HH total wealth:           $(round(total_hh_wealth, digits=0))")
    println()
    println("  Firm revenue (private):    $(round(total_revenue, digits=0))")
    println("  Revenue/wages ratio:       $(round(total_revenue / max(total_wages_private, 1) * 100, digits=1))%")
    println()
    println("  Govt spending:             $(round(govt.spending, digits=0))")
    println("  Govt spending flow total:  $(round(gf.total, digits=0))")
    println("  Govt flow - payroll:       $(round(gf.direct_payroll, digits=0))")
    println("  Govt flow - grants:        $(round(gf.grants, digits=0))")
    println("  Govt flow - contracts:     $(round(gf.contracts, digits=0))")
    println("  Govt flow - transfers:     $(round(gf.transfers, digits=0))")
    println("  Govt tax revenue:          $(round(govt.tax_revenue, digits=0))")
    println("  Govt deficit:              $(round(govt.deficit, digits=0))")
    println("  Govt potential GDP:        $(round(govt.potential_gdp, digits=0))")
    println()
    
    # Revenue sources breakdown
    # From goods market: HH consumption
    # From investment spending
    # From government contracts 
    # From housing maintenance
    
    # Compute income drains
    income_tax = total_hh_wages * govt.income_tax_rate
    n_employed = count(h -> h.employed, eco.households)
    
    # Mortgage payments
    total_mortgage_payments = sum(h.mortgage_payment for h in eco.households if h.home_value > 0; init=0.0)
    
    # Housing rent
    housing = eco.housing
    
    println("  Income drains:")
    println("    Income tax:      $(round(income_tax, digits=0)) ($(round(income_tax/max(total_hh_wages,1)*100, digits=1))%)")
    println("    Mortgage pmts:   $(round(total_mortgage_payments, digits=0)) ($(round(total_mortgage_payments/max(total_hh_wages,1)*100, digits=1))%)")
    println("    Consumption:     $(round(total_hh_consumption, digits=0)) ($(round(total_hh_consumption/max(total_hh_wages,1)*100, digits=1))%)")
    
    # Check if wages per employee differ between scales 
    avg_wage = total_hh_wages / max(n_employed, 1)
    println("\n  Avg wage per employee:     $(round(avg_wage, digits=2))")
    println("  Avg price (metric):        $(round(m.avg_price, digits=3))")
    println("  Real wage (wage/price):    $(round(avg_wage / max(m.avg_price, 0.01), digits=3))")
end
