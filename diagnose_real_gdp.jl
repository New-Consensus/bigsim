# Diagnose the nominal vs real GDP gap
# GDP (revenue) barely grows because productivity gains lower prices
# Need to understand if real output IS growing and how to fix the metric

using Pkg
Pkg.activate(".")

include("src/econsim/EconSim.jl")
using .EconSim

using Random
using Statistics
using Printf

function run_and_decompose(growth_rate::Float64; seed::Int=42)
    params = EconomyParams()
    productivity_params = ProductivityParams(base_growth_rate=growth_rate)
    
    rng = Random.MersenneTwister(seed)
    economy = initialize_economy(params, rng)
    
    history = []
    last_metrics = nothing
    
    for step in 1:240
        metrics = step!(economy, params; 
            rng=rng, 
            last_metrics=last_metrics,
            productivity_params=productivity_params)
        push!(history, metrics)
        last_metrics = metrics
    end
    
    return history, economy
end

for (rate, label) in [(0.0005, "CURRENT (0.6%/yr)"), (0.0010, "TEST (1.2%/yr)")]
    println("\n" * "=" ^ 70)
    println("  $label — Productivity growth = $rate/month")
    println("=" ^ 70)
    
    h, _ = run_and_decompose(rate)
    
    # Nominal GDP (revenue)
    println("\n  NOMINAL GDP (firm revenue):")
    for year in [1, 5, 10, 15, 20]
        idx = year * 12
        yr = h[max(1,(year-1)*12+1):idx]
        avg_gdp = mean(m.gdp for m in yr)
        @printf("    Year %2d: %8.0f\n", year, avg_gdp)
    end
    
    y1_nom = mean(m.gdp for m in h[1:12])
    y20_nom = mean(m.gdp for m in h[229:240])
    nom_growth = (y20_nom/y1_nom)^(1/19) - 1
    @printf("    Annual nominal growth: %+.2f%%\n", nom_growth * 100)
    
    # Real GDP (total production = sum of employees * productivity)
    println("\n  REAL GDP (output units = Σ workers × productivity):")
    for year in [1, 5, 10, 15, 20]
        idx = year * 12
        yr = h[max(1,(year-1)*12+1):idx]
        avg_prod = mean(m.total_production for m in yr)
        @printf("    Year %2d: %8.1f\n", year, avg_prod)
    end
    
    y1_real = mean(m.total_production for m in h[1:12])
    y20_real = mean(m.total_production for m in h[229:240])
    real_growth = (y20_real/y1_real)^(1/19) - 1
    @printf("    Annual real growth: %+.2f%%\n", real_growth * 100)
    
    # Price level
    println("\n  PRICE LEVEL:")
    for year in [1, 5, 10, 15, 20]
        idx = year * 12
        yr = h[max(1,(year-1)*12+1):idx]
        avg_price = mean(m.avg_price for m in yr)
        @printf("    Year %2d: %8.2f\n", year, avg_price)
    end
    
    y1_price = mean(m.avg_price for m in h[1:12])
    y20_price = mean(m.avg_price for m in h[229:240])
    price_growth = (y20_price/y1_price)^(1/19) - 1
    @printf("    Annual price change (inflation): %+.2f%%\n", price_growth * 100)
    
    # Wage level
    println("\n  WAGE LEVEL:")
    y1_wage = mean(m.avg_wage for m in h[1:12])
    y20_wage = mean(m.avg_wage for m in h[229:240])
    wage_growth = (y20_wage/y1_wage)^(1/19) - 1
    @printf("    Year 1: %.2f → Year 20: %.2f\n", y1_wage, y20_wage)
    @printf("    Annual wage growth: %+.2f%%\n", wage_growth * 100)
    
    # Employment
    println("\n  EMPLOYMENT:")
    for year in [1, 5, 10, 15, 20]
        idx = year * 12
        yr = h[max(1,(year-1)*12+1):idx]
        avg_emp = mean(1000 * (1 - m.unemployment_rate) for m in yr)
        @printf("    Year %2d: %6.0f employed\n", year, avg_emp)
    end
    
    # GDP Decomposition: nominal GDP ≈ price × real_output
    println("\n  DECOMPOSITION:")
    @printf("    Nominal GDP growth:  %+.2f%%/yr\n", nom_growth * 100)
    @printf("    = Real growth:       %+.2f%%/yr\n", real_growth * 100)
    @printf("    + Inflation:         %+.2f%%/yr\n", price_growth * 100)
    @printf("    (Wage growth:        %+.2f%%/yr for reference)\n", wage_growth * 100)
end
