include("src/econsim/EconSim.jl"); using .EconSim; using Statistics
params = EconomyParams(n_households=20000, n_firms=920)
history, eco = run_simulation_with_economy(params, 960; seed=42, warmup_months=0)
h = history

# Track bad debt, equity changes, and NIM income over time
println("Per-100-month periods: NIM income estimate vs Bad Debt vs Equity change")
for period in 1:9
    start_m = (period-1)*100 + 1
    end_m = min(period*100, length(h))
    if start_m > length(h) break end
    
    # Bad debt in period  
    bad_debt_total = 0.0
    for t in start_m:end_m
        # banking_total_bad_debt not tracked in metrics... let's estimate
    end
    
    eq_start = h[start_m].banking_total_equity
    eq_end = h[end_m].banking_total_equity
    
    # Rough NIM estimate: avg assets * nim_rate * months
    avg_assets_est = mean(h[t].banking_total_equity / max(h[t].banking_avg_capital_ratio, 0.001) for t in start_m:end_m if h[t].banking_avg_capital_ratio > 0.001)
    if isnan(avg_assets_est) || isinf(avg_assets_est)
        avg_assets_est = 0.0
    end
    nim_est = avg_assets_est * 0.025/12 * (end_m - start_m + 1)
    
    println("  Months $(start_m)-$(end_m): equity $(round(eq_start)) → $(round(eq_end)) (Δ=$(round(eq_end-eq_start))) | est NIM=$(round(nim_est))")
end

# Total cumulative bad debt from final bank state
bs = eco.banking_sector
total_cum_bad = sum(b.cumulative_bad_debt for b in bs.banks)
println("\nTotal cumulative bad debt over 960 months: $(round(total_cum_bad))")
println("Total final assets: $(round(bs.total_assets))")
println("Total final equity: $(round(bs.total_equity))")
println("Estimated total gross NIM over 960 months (rough): $(round(bs.total_assets * 0.025/12 * 960))")
