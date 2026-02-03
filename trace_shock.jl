# Trace exactly what the shock does

using Pkg
Pkg.activate(".")

include("src/econsim/EconSim.jl")
using .EconSim

include("src/econsim/scenario_simulation.jl")

using Random
using Statistics

# Initialize economy
params = EconomyParams()
rng = Random.MersenneTwister(42)
economy = initialize_economy(params, rng)

# Run to month 11 (just before shock)
for step in 1:11
    step!(economy, params; rng=rng)
end

println("=== Month 11 (before shock) ===")
employed = count(h -> h.employed, economy.households)
println("Employed: $employed / $(length(economy.households))")
println("Unemployment: $(round((1 - employed/length(economy.households)) * 100, digits=1))%")

# Get firm employee counts
active_firms = filter(f -> f.is_active, economy.firms)
println("Active firms: $(length(active_firms))")

# Pick a firm to trace
firm1 = active_firms[1]
firm1_employees = count(h -> h.employer_id == firm1.id && h.employed, economy.households)
println("Firm 1 employees: $firm1_employees")
println("Firm 1 productivity: $(firm1.productivity)")

# Now manually apply the shock
println("")
println("=== Applying shock manually ===")

# Mark 50 firms as affected (simulating 50% affected)
affected_ids = [f.id for f in active_firms[1:50]]
println("Affected firms: $(length(affected_ids))")

# Apply labor reduction to affected firms
labor_mult = 0.25  # Need only 25% of workers
total_fired = 0

for firm in active_firms
    if firm.id in affected_ids
        current_employees = count(h -> h.employer_id == firm.id && h.employed, economy.households)
        target_employees = round(Int, current_employees * labor_mult)
        excess = current_employees - target_employees
        
        if firm.id == firm1.id
            println("")
            println("Firm 1 before: $current_employees employees")
            println("Firm 1 target: $target_employees (labor_mult=$labor_mult)")
            println("Firm 1 excess: $excess")
        end
        
        if excess > 0
            # Fire excess workers
            firm_employees = filter(h -> h.employer_id == firm.id && h.employed, economy.households)
            for i in 1:min(excess, length(firm_employees))
                h = firm_employees[i]
                h.employed = false
                h.employer_id = 0
                h.wage = 0.0
                global total_fired += 1
            end
        end
    end
end

println("")
println("Total fired: $total_fired")

# Check new employment
employed_after = count(h -> h.employed, economy.households)
println("Employed after: $employed_after / $(length(economy.households))")
println("Unemployment after: $(round((1 - employed_after/length(economy.households)) * 100, digits=1))%")
