include("src/econsim/EconSim.jl"); using .EconSim; using Statistics
params = EconomyParams(n_households=20000, n_firms=920)
history, eco = run_simulation_with_economy(params, 720; seed=42, warmup_months=240)
h = history
cap = [m.banking_avg_capital_ratio for m in h]

# Sample at various points
for t in [1, 60, 120, 240, 360, 480, 600, 720]
    if t <= length(h)
        m = h[t]
        println("Month $t: cap_ratio=$(round(m.banking_avg_capital_ratio*100,digits=1))% equity=$(round(m.banking_total_equity))")
    end
end

println("\nFinal stats:")
println("Banking cap ratio: avg=$(round(mean(cap)*100,digits=1))% min=$(round(minimum(cap)*100,digits=1))% max=$(round(maximum(cap)*100,digits=1))%")

# Find when it goes negative
neg_idx = findfirst(x -> x.banking_avg_capital_ratio < 0, h)
if neg_idx !== nothing
    println("Goes negative at month $neg_idx")
    # Check equity around that point
    for t in max(1, neg_idx-5):min(length(h), neg_idx+5)
        m = h[t]
        println("  Month $t: cap=$(round(m.banking_avg_capital_ratio*100,digits=1))% equity=$(round(m.banking_total_equity))")
    end
end
