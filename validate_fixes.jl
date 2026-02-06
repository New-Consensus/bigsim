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
    
    println("$(nh) HH: unemp=$(round(mean(unemp)*100,digits=1))% peak=$(round(maximum(unemp)*100,digits=1))% margin=$(round(mean(margin)*100,digits=1))% CAGR=$(round(cagr*100,digits=2))% debt/GDP=$(round(debt_gdp,digits=0))%")
end
