#!/usr/bin/env julia
# Phase 13.5: Scenario Comparison Dashboard
# Runs all GFC scenarios and outputs comparison table

println("="^70)
println("CRASHLAB v2 - CRISIS CASCADE COMPARISON")
println("Phase 13: Crisis Cascade Integration")
println("="^70)
println()

# Load EconSim module first
using Pkg
Pkg.activate(joinpath(@__DIR__, "..", ".."))

include(joinpath(@__DIR__, "..", "..", "src", "econsim", "EconSim.jl"))
using .EconSim

# Load scenario utilities (won't re-include EconSim since it's defined)
include(joinpath(@__DIR__, "scenario_utils.jl"))

# Load scenario functions (they also include scenario_utils, but it will skip re-loading)
include(joinpath(@__DIR__, "baseline_stable.jl"))
include(joinpath(@__DIR__, "gfc_replay.jl"))
include(joinpath(@__DIR__, "gfc_homeowner_bailout.jl"))
include(joinpath(@__DIR__, "gfc_no_intervention.jl"))

"""
Run all scenarios and compare results.
"""
function run_all_comparisons(;
    seed::Int = 2008,
    verbose::Bool = false
)
    results = ScenarioResult[]
    
    println("\n" * "="^70)
    println("RUNNING ALL SCENARIOS")
    println("="^70)
    
    # 1. Baseline stable (20 years)
    println("\n[1/4] Running Baseline Stable...")
    baseline_result, _, _ = run_baseline_stable(n_years=20, seed=seed, verbose=verbose)
    push!(results, baseline_result)
    
    # 2. GFC Replay (bank bailout only - what actually happened)
    println("\n[2/4] Running GFC Replay (Bank Bailout)...")
    gfc_result, _, _ = run_gfc_replay(n_years=15, seed=seed, verbose=verbose)
    push!(results, gfc_result)
    
    # 3. GFC + Homeowner Bailout (counterfactual)
    println("\n[3/4] Running GFC + Homeowner Bailout...")
    homeowner_result, _, _ = run_gfc_homeowner_bailout(n_years=15, seed=seed, verbose=verbose)
    push!(results, homeowner_result)
    
    # 4. GFC No Intervention (counterfactual)
    println("\n[4/4] Running GFC No Intervention...")
    no_intervention_result, _, _ = run_gfc_no_intervention(n_years=15, seed=seed, verbose=verbose)
    push!(results, no_intervention_result)
    
    # Print comparison table
    println("\n\n")
    print_comparison_table(results)
    
    # Print hypothesis validation
    println("\n" * "="^70)
    println("HYPOTHESIS VALIDATION: Homeowner Bailout vs Bank Bailout")
    println("="^70)
    
    bank_bailout = gfc_result
    homeowner_bailout = homeowner_result
    
    println("\n| Metric                  | Bank Bailout | Homeowner Bailout | Better? |")
    println("|-------------------------|--------------|-------------------|---------|")
    
    # Peak unemployment
    unemp_better = homeowner_bailout.peak_unemployment < bank_bailout.peak_unemployment ? "HO ✓" : "Bank"
    @printf("| Peak Unemployment       | %11.1f%% | %16.1f%% | %7s |\n", 
            bank_bailout.peak_unemployment * 100, 
            homeowner_bailout.peak_unemployment * 100,
            unemp_better)
    
    # Recovery time
    recovery_better = homeowner_bailout.recovery_months < bank_bailout.recovery_months ? "HO ✓" : "Bank"
    @printf("| Recovery Time (months)  | %12d | %17d | %7s |\n",
            bank_bailout.recovery_months,
            homeowner_bailout.recovery_months,
            recovery_better)
    
    # Total foreclosures
    foreclosure_better = homeowner_bailout.total_foreclosures < bank_bailout.total_foreclosures ? "HO ✓" : "Bank"
    @printf("| Total Foreclosures      | %12d | %17d | %7s |\n",
            bank_bailout.total_foreclosures,
            homeowner_bailout.total_foreclosures,
            foreclosure_better)
    
    # Total bailout cost
    cost_better = homeowner_bailout.total_bailout_cost < bank_bailout.total_bailout_cost ? "HO ✓" : "Bank"
    @printf("| Total Bailout Cost      | %12.0f | %17.0f | %7s |\n",
            bank_bailout.total_bailout_cost,
            homeowner_bailout.total_bailout_cost,
            cost_better)
    
    # Final debt/GDP
    debt_better = homeowner_bailout.final_debt_to_gdp < bank_bailout.final_debt_to_gdp ? "HO ✓" : "Bank"
    @printf("| Final Debt/GDP          | %11.1f%% | %16.1f%% | %7s |\n",
            bank_bailout.final_debt_to_gdp * 100,
            homeowner_bailout.final_debt_to_gdp * 100,
            debt_better)
    
    println()
    
    # Validation against 2008 GFC targets
    println("\n" * "="^70)
    println("VALIDATION AGAINST 2008 GFC TARGETS")
    println("="^70)
    
    println("\n| Metric            | Target  | Simulated | Match? |")
    println("|-------------------|---------|-----------|--------|")
    
    stock_match = abs(gfc_result.stock_decline + 0.57) < 0.15 ? "✓" : "✗"
    @printf("| Stock Decline     | %6.0f%% | %8.1f%% | %6s |\n", -57.0, gfc_result.stock_decline * 100, stock_match)
    
    housing_match = abs(gfc_result.housing_decline + 0.27) < 0.10 ? "✓" : "✗"
    @printf("| Housing Decline   | %6.0f%% | %8.1f%% | %6s |\n", -27.0, gfc_result.housing_decline * 100, housing_match)
    
    unemp_match = abs(gfc_result.peak_unemployment - 0.10) < 0.05 ? "✓" : "✗"
    @printf("| Peak Unemployment | %6.0f%% | %8.1f%% | %6s |\n", 10.0, gfc_result.peak_unemployment * 100, unemp_match)
    
    gdp_match = abs(gfc_result.gdp_decline + 0.043) < 0.03 ? "✓" : "✗"
    @printf("| GDP Decline       | %6.1f%% | %8.1f%% | %6s |\n", -4.3, gfc_result.gdp_decline * 100, gdp_match)
    
    println()
    println("="^70)
    
    # Save combined results
    output_path = joinpath(@__DIR__, "..", "..", "data", "scenario_results")
    mkpath(output_path)
    
    combined_data = [
        Dict(
            "name" => r.name,
            "peak_unemployment" => r.peak_unemployment,
            "gdp_decline" => r.gdp_decline,
            "stock_decline" => r.stock_decline,
            "housing_decline" => r.housing_decline,
            "recovery_months" => r.recovery_months,
            "total_bailout_cost" => r.total_bailout_cost,
            "bank_bailout_cost" => r.bank_bailout_cost,
            "homeowner_bailout_cost" => r.homeowner_bailout_cost,
            "total_foreclosures" => r.total_foreclosures,
            "total_insolvencies" => r.total_insolvencies,
            "final_debt_to_gdp" => r.final_debt_to_gdp
        ) for r in results
    ]
    
    open(joinpath(output_path, "comparison_results.json"), "w") do io
        JSON.print(io, combined_data, 2)
    end
    println("Saved comparison results to $(joinpath(output_path, "comparison_results.json"))")
    
    return results
end

# Run if executed directly
if abspath(PROGRAM_FILE) == @__FILE__
    results = run_all_comparisons(seed=2008, verbose=false)
end
