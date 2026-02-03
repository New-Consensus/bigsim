# Quick multi-seed check
using Pkg; Pkg.activate(".")
include("src/econsim/EconSim.jl"); using .EconSim
using Random, Statistics, Printf

println("MULTI-SEED ROBUSTNESS CHECK")
println("=" ^ 70)
@printf("%-6s %6s %6s %6s %6s %6s %6s %6s\n", 
    "Seed", "AvgUn", "MinUn", "MaxUn", "Debt%", "MinInf", "MaxInf", "RealGr")
println("-" ^ 70)

all_pass = true
for seed in [42, 123, 456, 789, 2024]
    h = run_simulation(EconomyParams(), 240; seed=seed)
    
    unemp = [m.unemployment_rate for m in h]
    
    # Real GDP growth
    y1 = mean(m.total_production for m in h[1:12])
    y20 = mean(m.total_production for m in h[229:240])
    real_gr = ((y20/y1)^(1/19) - 1) * 100
    
    debt = h[240].government_debt / (h[240].gdp * 12) * 100
    
    annual_inf = Float64[]
    for y in 1:20
        p1 = h[(y-1)*12+1].avg_price
        p2 = h[y*12].avg_price
        push!(annual_inf, (p2/p1-1)*100)
    end
    
    min_u = minimum(unemp)*100
    max_u = maximum(unemp)*100
    min_i = minimum(annual_inf)
    
    pass = min_u >= 3.0 && max_u <= 15.0 && debt <= 200.0 && min_i >= -2.0
    if !pass; global all_pass = false; end
    
    flags = String[]
    if min_u < 3.0; push!(flags, "min_un<3%"); end
    if max_u > 15.0; push!(flags, "max_un>15%"); end
    if debt > 200.0; push!(flags, "debt>200%"); end
    if debt > 100.0; push!(flags, "debt>100%⚠"); end
    if min_i < -2.0; push!(flags, "inf<-2%"); end
    
    flag_str = isempty(flags) ? "✅" : join(flags, ", ")
    
    @printf("%-6d %5.1f%% %5.1f%% %5.1f%% %5.0f%% %5.1f%% %5.1f%% %+5.1f%%  %s\n",
        seed, mean(unemp)*100, min_u, max_u, debt, min_i, maximum(annual_inf), real_gr, flag_str)
end

println("\nALL HARD LIMITS PASS: $all_pass")
