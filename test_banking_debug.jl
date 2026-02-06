include("src/econsim/EconSim.jl"); using .EconSim; using Statistics
params = EconomyParams(n_households=20000, n_firms=920)

# Run just 12 months to see what's happening
history, eco = run_simulation_with_economy(params, 12; seed=42, warmup_months=6)
h = history
bs = eco.banking_sector
b = bs.banks[1]  # JPMorgan
println("After 12 months:")
println("  Bank 1 ($(b.name)): assets=$(round(b.assets)) equity=$(round(b.equity)) ratio=$(round(b.capital_ratio*100,digits=2))%")
println("  interest_income=$(round(b.interest_income,digits=2)) operating_costs=$(round(b.operating_costs,digits=2)) net_income=$(round(b.net_income,digits=2)) dividends=$(round(b.dividends_paid,digits=2))")
println("  Sector: total_assets=$(round(bs.total_assets)) total_equity=$(round(bs.total_equity)) avg_cap=$(round(bs.avg_capital_ratio*100,digits=2))%")
println("  total_bank_dividends=$(round(bs.total_bank_dividends, digits=2))")
