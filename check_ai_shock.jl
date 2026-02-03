# Check if AI shock is actually being applied

using Pkg
Pkg.activate(".")

include("src/econsim/EconSim.jl")
using .EconSim

include("src/econsim/scenario_simulation.jl")

using Printf
using Random
using Statistics

# Load AI displacement scenario
scenarios = load_scenarios("config/scenarios.yaml")
ai_scenario = filter(s -> s.name == "ai_displacement", scenarios)[1]

println("AI Displacement Scenario:")
println("  Shocks: $(length(ai_scenario.shocks))")
for shock in ai_scenario.shocks
    println("    Type: $(shock.type)")
    println("    Start: period $(shock.start_period)")
    println("    Duration: $(shock.duration) months")
    println("    Magnitude: $(shock.magnitude)")
    println("    Affected fraction: $(shock.affected_fraction)")
    println("    Params: $(shock.params)")
end

println("")
println("Running simulation with detailed shock tracking...")
println("")

# Initialize
params = EconomyParams()
rng = Random.MersenneTwister(42)
economy = initialize_economy(params, rng)

# Create scenario runner
state = create_runner(ai_scenario; seed=42)

# Track productivity changes
initial_productivities = [f.productivity for f in economy.firms if f.is_active]
println("Initial avg productivity: $(mean(initial_productivities))")
println("Initial active firms: $(count(f -> f.is_active, economy.firms))")

# Run 36 months (through the shock period)
for step in 1:36
    # Apply scenario
    apply_scenario_step!(state, economy, step)
    
    # Step the economy
    metrics = step!(economy, params; rng=rng)
    
    # Check shock state
    if step % 12 == 0 || step == 1 || step == 13  # Year boundaries and shock start
        n_active = count(f -> f.is_active, economy.firms)
        active_firms = filter(f -> f.is_active, economy.firms)
        avg_prod = isempty(active_firms) ? 0.0 : mean(f.productivity for f in active_firms)
        
        # Count employed
        n_employed = count(h -> h.employed, economy.households)
        n_total = length(economy.households)
        unemp_rate = 1.0 - n_employed / n_total
        
        println("Month $step:")
        println("  Unemployment: $(round(unemp_rate * 100, digits=1))%")
        println("  Active firms: $n_active")
        println("  Avg productivity: $(round(avg_prod, digits=3))")
        
        # Check shock states
        for (i, ss) in enumerate(state.shock_states)
            println("  Shock $i: started=$(ss.started), intensity=$(round(ss.current_intensity, digits=2)), affected=$(length(ss.affected_ids))")
        end
        println("")
    end
end
