# Run REAL experiments (not mock)
# This uses the actual EconSim simulation

using Pkg
Pkg.activate(".")

include("src/econsim/EconSim.jl")
using .EconSim

include("src/econsim/scenario_simulation.jl")

using Printf

# Load scenarios
scenarios = load_scenarios("config/scenarios.yaml")
criteria = load_criteria("config/success.yaml")

# Default params
params = EconomyParams()

println("=" ^ 60)
println("REAL SCENARIO EXPERIMENT")
println("=" ^ 60)
println("")

# Run each scenario
results = Dict{String, Any}()

# Find specific scenarios
scenario_names = ["baseline", "ai_displacement", "ai_with_ubi", "ai_with_job_guarantee"]
target_scenarios = filter(s -> s.name in scenario_names, scenarios)

for scenario in target_scenarios
    println("Running: $(scenario.name)")
    
    history = run_scenario_simulation(
        scenario,
        params,
        120;  # 10 years
        seed = 42,
        verbose = false
    )
    
    report = evaluate_all_criteria(history, criteria)
    
    # Get final metrics
    final = history[end]
    y1 = history[12]
    
    results[scenario.name] = (
        score = report.overall_score,
        final_unemployment = final.unemployment_rate * 100,
        y1_unemployment = y1.unemployment_rate * 100,
        final_firms = final.active_firm_count,
        final_gdp = final.gdp
    )
    
    println("  Score: $(round(report.overall_score, digits=1))/100")
    println("  Year 1 unemployment: $(round(y1.unemployment_rate * 100, digits=1))%")
    println("  Year 10 unemployment: $(round(final.unemployment_rate * 100, digits=1))%")
    println("  Final firms: $(final.active_firm_count)")
    println("")
end

println("=" ^ 60)
println("COMPARISON")
println("=" ^ 60)
println("")

sorted = sort(collect(results), by=x -> x[2].score, rev=true)
for (name, data) in sorted
    @printf("%-25s %5.1f/100   Unemp: %5.1f%% → %5.1f%%   Firms: %d\n",
        name, data.score, data.y1_unemployment, data.final_unemployment, data.final_firms)
end
