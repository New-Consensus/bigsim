include("src/econsim/EconSim.jl"); using .EconSim; using Statistics

for (nh, nf) in [(1000, 80), (10000, 800)]
    params = EconomyParams(n_households = nh, n_firms = nf)
    history, eco = run_simulation_with_economy(params, 480; seed=42)
    
    unemp = [m.unemployment_rate for m in history]
    margin = [m.avg_profit_margin for m in history]
    gdp_s = history[60].gdp; gdp_e = history[end].gdp
    cagr = (gdp_e / max(gdp_s,1))^(1/35) - 1
    
    # Debt-to-GDP
    govt = eco.government
    annual_gdp = history[end].gdp * 12
    debt_gdp = govt.debt / max(annual_gdp, 1.0) * 100
    
    println("\n=== $(nh) HH / $(nf) firms ===")
    println("Unemp: avg=$(round(mean(unemp)*100,digits=1))% peak=$(round(maximum(unemp)*100,digits=1))%")
    println("Margin: avg=$(round(mean(margin)*100,digits=1))% last=$(round(margin[end]*100,digits=1))%")
    println("GDP CAGR: $(round(cagr*100,digits=2))%")
    println("Govt debt/GDP: $(round(debt_gdp,digits=0))%")
    
    # Firm-level diagnostics at step 240 (year 20, steady state)
    # Look at a typical active private firm
    active = filter(f -> f.is_active && f.sector in (:private, :contractor, :self_employed), eco.firms)
    println("\nFirm diagnostics ($(length(active)) active private firms):")
    
    total_rev = 0.0; total_wage = 0.0; total_depr = 0.0; total_wc_int = 0.0
    total_inv_int = 0.0; total_profit = 0.0; total_costs = 0.0
    for f in active
        wage_bill = length(f.employees) * f.wage_offer
        inv_params = InvestmentParams()
        depr_units = f.capital_stock * inv_params.depreciation_rate
        capital_cost = f.wage_offer * 0.30
        depr_charge = depr_units * capital_cost
        wc_int = f.interest_due
        inv_int = f.investment_loan * (inv_params.investment_loan_rate / 12)
        
        total_rev += f.revenue
        total_wage += wage_bill
        total_depr += depr_charge
        total_wc_int += wc_int
        total_inv_int += inv_int
        total_profit += f.profit
        total_costs += f.costs
    end
    
    println("  Total revenue: $(round(total_rev, digits=1))")
    println("  Total wages:   $(round(total_wage, digits=1)) ($(round(total_wage/total_rev*100, digits=1))% of rev)")
    println("  Total depr:    $(round(total_depr, digits=1)) ($(round(total_depr/total_rev*100, digits=1))% of rev)")
    println("  Total WC int:  $(round(total_wc_int, digits=1)) ($(round(total_wc_int/total_rev*100, digits=1))% of rev)")
    println("  Total inv int: $(round(total_inv_int, digits=1)) ($(round(total_inv_int/total_rev*100, digits=1))% of rev)")
    println("  Total costs:   $(round(total_costs, digits=1)) ($(round(total_costs/total_rev*100, digits=1))% of rev)")
    println("  Total profit:  $(round(total_profit, digits=1)) ($(round(total_profit/total_rev*100, digits=1))% of rev)")
    
    # What's the actual markup vs effective cost ratio?
    println("\n  Avg markup: $(round(mean(f.markup for f in active)*100, digits=1))%")
    println("  Avg employees: $(round(mean(length(f.employees) for f in active), digits=1))")
    println("  Avg capital stock: $(round(mean(f.capital_stock for f in active), digits=1))")
    println("  Avg wage: $(round(mean(f.wage_offer for f in active), digits=2))")
    println("  Avg price: $(round(mean(f.price for f in active), digits=2))")
    println("  Avg productivity: $(round(mean(f.productivity for f in active), digits=3))")
    
    # capital stock / employee ratio
    avg_cap_per_emp = mean(f.capital_stock / max(length(f.employees), 1) for f in active)
    println("  Avg capital/employee: $(round(avg_cap_per_emp, digits=1))")
    
    # Check: revenue per employee vs wage
    avg_rev_per_emp = total_rev / sum(length(f.employees) for f in active; init=1)
    avg_wage_val = total_wage / sum(length(f.employees) for f in active; init=1)
    println("  Revenue/employee: $(round(avg_rev_per_emp, digits=2))")
    println("  Wage/employee: $(round(avg_wage_val, digits=2))")
    println("  Rev/Wage ratio: $(round(avg_rev_per_emp/avg_wage_val, digits=3))")
end
