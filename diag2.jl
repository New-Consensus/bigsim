include("src/econsim/EconSim.jl"); using .EconSim; using Statistics

for (nh, nf) in [(1000, 80)]
    params = EconomyParams(n_households = nh, n_firms = nf)
    history, eco = run_simulation_with_economy(params, 480; seed=42)
    
    margin = [m.avg_profit_margin for m in history]
    unemp = [m.unemployment_rate for m in history]
    
    # Print margin trajectory 
    println("=== $(nh) HH margin trajectory ===")
    for i in [1,3,6,12,24,36,48,60,120,180,240,360,480]
        if i <= length(margin)
            println("  Month $i: margin=$(round(margin[i]*100, digits=1))% unemp=$(round(unemp[i]*100, digits=1))%")
        end
    end
    
    # What fraction of time is margin negative?
    neg_months = count(m -> m < 0, margin)
    println("\nNegative margin months: $neg_months / $(length(margin)) ($(round(neg_months/length(margin)*100, digits=0))%)")
    
    # Average margin by decade
    for (label, rng) in [("Y1-5", 1:60), ("Y5-10", 61:120), ("Y10-20", 121:240), ("Y20-40", 241:480)]
        r = intersect(rng, 1:length(margin))
        isempty(r) && continue
        println("  $label: avg margin=$(round(mean(margin[r])*100, digits=1))% avg unemp=$(round(mean(unemp[r])*100, digits=1))%")
    end
end
