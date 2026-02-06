include("src/econsim/EconSim.jl"); using .EconSim; using Statistics
params = EconomyParams(n_households=20000, n_firms=920)
history, eco = run_simulation_with_economy(params, 200; seed=42, warmup_months=0)
h = history

println("Month | Assets | Equity | Cap% | Period_BadDebt | Cum_BadDebt")
for t in [1, 12, 24, 60, 120, 150, 180, 200]
    if t <= length(h)
        m = h[t]
        # Need to get bad debt from banking sector - check metrics
        println("  $t | $(round(Int, m.banking_total_equity))")
    end
end

# Check cumulative bad debt
bs = eco.banking_sector
for (i,b) in enumerate(bs.banks[1:3])
    println("Bank $i: assets=$(round(b.assets)) equity=$(round(b.equity)) cap=$(round(b.capital_ratio*100,digits=1))% cum_bad_debt=$(round(b.cumulative_bad_debt)) reserves=$(round(b.loan_loss_reserves))")
end

# Calculate: how much NIM income vs bad debt total
total_cum_bad = sum(b.cumulative_bad_debt for b in bs.banks)
total_assets = bs.total_assets
total_equity = bs.total_equity
println("\nTotal cumulative bad debt: $(round(total_cum_bad))")
println("Total assets: $(round(total_assets))")
println("Total equity: $(round(total_equity))")
println("Estimated 200-month gross NIM income: $(round(total_assets * 0.025/12 * 200))")
println("  (rough estimate using final assets)")
