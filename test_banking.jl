include("src/econsim/EconSim.jl"); using .EconSim; using Statistics
params = EconomyParams(n_households=20000, n_firms=920)
history, eco = run_simulation_with_economy(params, 720; seed=42, warmup_months=240)
h = history
cap = [m.banking_avg_capital_ratio for m in h]
println("Banking cap ratio: avg=$(round(mean(cap)*100,digits=1))% min=$(round(minimum(cap)*100,digits=1))% max=$(round(maximum(cap)*100,digits=1))%")
println("Target: 8-14%")
# Also check bank equity vs assets
bs = eco.banking_sector
for (i,b) in enumerate(bs.banks[1:min(3,length(bs.banks))])
    println("Bank $i: assets=$(round(b.assets)) equity=$(round(b.equity)) ratio=$(round(b.capital_ratio*100,digits=1))%")
end
