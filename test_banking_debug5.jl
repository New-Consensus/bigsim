include("src/econsim/EconSim.jl"); using .EconSim; using Statistics
params = EconomyParams(n_households=20000, n_firms=920)
# Run 960 months (240 warmup + 720 recording) as a single run without warmup
history, eco = run_simulation_with_economy(params, 960; seed=42, warmup_months=0)
h = history

println("Sampling capital ratio over 960 months:")
for t in [1, 60, 120, 240, 360, 480, 600, 720, 840, 960]
    if t <= length(h)
        m = h[t]
        println("  Month $t: cap=$(round(m.banking_avg_capital_ratio*100,digits=1))% equity=$(round(m.banking_total_equity))")
    end
end

cap = [m.banking_avg_capital_ratio for m in h]
println("\nOverall: avg=$(round(mean(cap)*100,digits=1))% min=$(round(minimum(cap)*100,digits=1))% max=$(round(maximum(cap)*100,digits=1))%")

neg_idx = findfirst(x -> x.banking_avg_capital_ratio < 0, h)
if neg_idx !== nothing
    println("Goes negative at month $neg_idx")
else
    println("Never goes negative!")
end
