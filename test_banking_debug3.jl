include("src/econsim/EconSim.jl"); using .EconSim; using Statistics

# Check asset/equity dynamics carefully
params = EconomyParams(n_households=20000, n_firms=920)
history, eco = run_simulation_with_economy(params, 240; seed=42, warmup_months=60)
h = history

println("Month | Assets | Equity | Cap% | BadDebt")
for t in [1, 12, 24, 60, 120, 180, 240]
    if t <= length(h)
        m = h[t]
        println("  $t | $(round(m.banking_total_equity + 0)) | $(round(m.banking_total_equity)) | $(round(m.banking_avg_capital_ratio*100,digits=1))%")
    end
end

# Check individual bank after 120 months
bs = eco.banking_sector
b = bs.banks[1]
println("\nBank 1 final: assets=$(round(b.assets)) equity=$(round(b.equity)) cap=$(round(b.capital_ratio*100,digits=1))%")
println("  cumulative_bad_debt=$(round(b.cumulative_bad_debt)) loan_loss_reserves=$(round(b.loan_loss_reserves))")
println("  Last period: interest=$(round(b.interest_income,digits=1)) opcost=$(round(b.operating_costs,digits=1)) net=$(round(b.net_income,digits=1)) div=$(round(b.dividends_paid,digits=1))")

# Also compute: what's the NIM income vs the equity change over time
# If equity starts at X and NIM compounds, what should equity be?
println("\nSector totals:")
println("  Total assets: $(round(bs.total_assets))")
println("  Total equity: $(round(bs.total_equity))")
println("  Avg capital: $(round(bs.avg_capital_ratio*100,digits=1))%")
println("  Total bank dividends this period: $(round(bs.total_bank_dividends,digits=1))")
