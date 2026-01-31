#!/usr/bin/env julia
# Stability test script for EconSim
# Runs multiple simulations and reports aggregate metrics

using Random
using Statistics
using Distributions

# Add the project to path
push!(LOAD_PATH, joinpath(@__DIR__, "src", "econsim"))
include(joinpath(@__DIR__, "src", "econsim", "EconSim.jl"))
using .EconSim

function run_stability_test(n_sims::Int=100, n_years::Int=50; verbose::Bool=true)
    n_steps = n_years * 12  # 12 months per year
    
    # Collect results
    all_unemployment = Float64[]
    all_max_unemployment = Float64[]
    all_min_unemployment = Float64[]
    all_gdp_growth = Float64[]
    all_inflation = Float64[]
    all_recessions = Int[]
    all_final_gdp = Float64[]
    
    params = EconomyParams()
    
    if verbose
        println("Running $n_sims simulations of $n_years years each...")
        println("Parameters: $(params.n_households) households, $(params.n_firms) firms")
        println()
    end
    
    for sim in 1:n_sims
        try
            history = run_simulation(params, n_steps; seed=sim, verbose=false)
            
            # Extract annual metrics
            annual_unemployment = Float64[]
            annual_gdp = Float64[]
            
            for year in 1:n_years
                start_month = (year - 1) * 12 + 1
                end_month = min(year * 12, n_steps)
                year_data = history[start_month:end_month]
                
                # Average unemployment for the year
                avg_unemp = mean([m.unemployment_rate for m in year_data])
                push!(annual_unemployment, avg_unemp)
                
                # GDP (sum of all firms' revenue)
                avg_gdp = mean([m.gdp for m in year_data])
                push!(annual_gdp, avg_gdp)
            end
            
            # Calculate metrics
            avg_unemp = mean(annual_unemployment)
            max_unemp = maximum(annual_unemployment)
            min_unemp = minimum(annual_unemployment)
            
            # GDP growth rates (year over year)
            gdp_growth = Float64[]
            for i in 2:length(annual_gdp)
                if annual_gdp[i-1] > 0
                    growth = (annual_gdp[i] - annual_gdp[i-1]) / annual_gdp[i-1]
                    push!(gdp_growth, growth)
                end
            end
            avg_gdp_growth = isempty(gdp_growth) ? 0.0 : mean(gdp_growth)
            
            # Inflation (from monthly data)
            monthly_inflation = [m.inflation for m in history]
            avg_inflation = mean(filter(!isnan, monthly_inflation))
            if isnan(avg_inflation)
                avg_inflation = 0.0
            end
            
            # Count recessions (2+ consecutive quarters of negative GDP growth)
            n_recessions = 0
            consecutive_negative = 0
            for i in 2:length(annual_gdp)
                if annual_gdp[i] < annual_gdp[i-1]
                    consecutive_negative += 1
                    if consecutive_negative >= 2
                        n_recessions += 1
                        consecutive_negative = 0
                    end
                else
                    consecutive_negative = 0
                end
            end
            
            push!(all_unemployment, avg_unemp)
            push!(all_max_unemployment, max_unemp)
            push!(all_min_unemployment, min_unemp)
            push!(all_gdp_growth, avg_gdp_growth)
            push!(all_inflation, avg_inflation)
            push!(all_recessions, n_recessions)
            push!(all_final_gdp, annual_gdp[end])
            
            if verbose && sim % 10 == 0
                println("  Sim $sim: avg_unemp=$(round(avg_unemp*100, digits=1))%, max=$(round(max_unemp*100, digits=1))%")
            end
            
        catch e
            if verbose
                println("  Sim $sim FAILED: $e")
            end
        end
    end
    
    # Aggregate results
    println("\n" * "="^60)
    println("STABILITY TEST RESULTS ($n_sims simulations, $n_years years each)")
    println("="^60)
    
    if isempty(all_unemployment)
        println("ERROR: All simulations failed!")
        return
    end
    
    println("\n📊 UNEMPLOYMENT:")
    println("  Average: $(round(mean(all_unemployment)*100, digits=2))%")
    println("  Std Dev: $(round(std(all_unemployment)*100, digits=2))%")
    println("  Max (worst sim): $(round(maximum(all_max_unemployment)*100, digits=2))%")
    println("  Min (best sim): $(round(minimum(all_min_unemployment)*100, digits=2))%")
    println("  Sims with >15% sustained: $(count(u -> u > 0.15, all_max_unemployment))")
    
    println("\n📈 GDP GROWTH (annual):")
    println("  Average: $(round(mean(all_gdp_growth)*100, digits=2))%")
    println("  Std Dev: $(round(std(all_gdp_growth)*100, digits=2))%")
    
    println("\n💰 INFLATION (monthly annualized):")
    println("  Average: $(round(mean(all_inflation)*100, digits=2))%")
    println("  Std Dev: $(round(std(all_inflation)*100, digits=2))%")
    
    println("\n📉 RECESSIONS:")
    println("  Average per sim: $(round(mean(all_recessions), digits=1))")
    println("  Max: $(maximum(all_recessions))")
    
    # Success criteria check
    println("\n" * "="^60)
    println("SUCCESS CRITERIA CHECK:")
    println("="^60)
    
    unemp_pass = 0.03 <= mean(all_unemployment) <= 0.08
    unemp_max_pass = maximum(all_max_unemployment) <= 0.15
    gdp_pass = 0.01 <= mean(all_gdp_growth) <= 0.06
    inflation_pass = 0.01 <= mean(all_inflation)*12 <= 0.04
    recession_pass = mean(all_recessions) <= 4
    
    println("  Unemployment 3-8% avg: $(unemp_pass ? "✅" : "❌") ($(round(mean(all_unemployment)*100, digits=2))%)")
    println("  Unemployment <15% max: $(unemp_max_pass ? "✅" : "❌") ($(round(maximum(all_max_unemployment)*100, digits=2))%)")
    println("  GDP growth 1-6%: $(gdp_pass ? "✅" : "❌") ($(round(mean(all_gdp_growth)*100, digits=2))%)")
    println("  Inflation 1-4%: $(inflation_pass ? "✅" : "❌") ($(round(mean(all_inflation)*12*100, digits=2))% annual)")
    println("  Recessions ≤4: $(recession_pass ? "✅" : "❌") ($(round(mean(all_recessions), digits=1)) avg)")
    
    all_pass = unemp_pass && unemp_max_pass && gdp_pass && inflation_pass && recession_pass
    println("\n🎯 OVERALL: $(all_pass ? "✅ SUCCESS!" : "❌ NEEDS WORK")")
    
    return (
        avg_unemployment = mean(all_unemployment),
        max_unemployment = maximum(all_max_unemployment),
        avg_gdp_growth = mean(all_gdp_growth),
        avg_inflation = mean(all_inflation),
        avg_recessions = mean(all_recessions),
        success = all_pass
    )
end

# Run the test
run_stability_test(100, 50)
