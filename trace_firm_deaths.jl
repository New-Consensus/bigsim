# Trace firm deaths - why are they dying?

using Pkg
Pkg.activate(".")

include("src/econsim/EconSim.jl")
using .EconSim

using Random
using Statistics
using Printf

params = EconomyParams()
rng = Random.MersenneTwister(42)
economy = initialize_economy(params, rng)

# Track firm health over time
firm_states = Dict{Int, Vector{NamedTuple}}()

println("Tracking firms for 108 months...")

last_metrics = nothing
for step in 1:108
    # Capture pre-step state for all active firms
    for f in filter(f -> f.is_active, economy.firms)
        if !haskey(firm_states, f.id)
            firm_states[f.id] = NamedTuple[]
        end
        push!(firm_states[f.id], (
            step = step,
            cash = f.cash,
            profit = f.profit,
            employees = length(f.employees),
            inventory = f.inventory,
            months_insolvent = f.months_insolvent,
            is_active = f.is_active
        ))
    end
    
    global last_metrics
    metrics = step!(economy, params; rng=rng, last_metrics=last_metrics)
    last_metrics = metrics
end

# Find firms that died
died_firms = filter(f -> !f.is_active, economy.firms)
println("\n$(length(died_firms)) firms died during simulation")

println("\n" * "=" ^ 70)
println("AUTOPSY: Why Did Firms Die?")
println("=" ^ 70)

for f in died_firms[1:min(10, length(died_firms))]
    if !haskey(firm_states, f.id)
        continue
    end
    
    history = firm_states[f.id]
    if isempty(history)
        continue
    end
    
    # Find death moment (last active state)
    last_active_idx = findlast(s -> s.is_active, history)
    if last_active_idx === nothing
        continue
    end
    
    death_step = history[last_active_idx].step
    
    println("\nFirm $(f.id) - Died at month $death_step")
    println("-" ^ 40)
    
    # Show last 6 months before death
    start_idx = max(1, last_active_idx - 5)
    @printf("%-6s %8s %8s %8s %8s %8s\n", "Month", "Cash", "Profit", "Emps", "Inv", "Insolv")
    for i in start_idx:last_active_idx
        s = history[i]
        @printf("%-6d %8.0f %8.0f %8d %8.1f %8d\n",
            s.step, s.cash, s.profit, s.employees, s.inventory, s.months_insolvent)
    end
end

# Summary statistics
println("\n" * "=" ^ 70)
println("DEATH PATTERNS")
println("=" ^ 70)

death_months = Int[]
for f in died_firms
    if haskey(firm_states, f.id) && !isempty(firm_states[f.id])
        last_active_idx = findlast(s -> s.is_active, firm_states[f.id])
        if last_active_idx !== nothing
            push!(death_months, firm_states[f.id][last_active_idx].step)
        end
    end
end

if !isempty(death_months)
    println("Deaths by period:")
    for period in 1:9  # Years 1-9
        y_start = (period - 1) * 12 + 1
        y_end = period * 12
        n = count(m -> y_start <= m <= y_end, death_months)
        println("  Year $period: $n deaths")
    end
end
