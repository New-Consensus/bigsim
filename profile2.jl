#!/usr/bin/env julia
# Profile the simulation — get the caller tree

using Pkg
Pkg.activate(@__DIR__)

push!(LOAD_PATH, joinpath(@__DIR__, "src", "econsim"))
using EconSim
using Random
using Profile

params = EconomyParams(n_households=10_000, n_firms=1000)

# Warmup
println("Warmup...")
_ = run_simulation(EconomyParams(n_households=100, n_firms=10), 10; seed=1)

# Profile run
println("Profiling 100 steps...")
rng = Random.MersenneTwister(42)
economy = initialize_economy(params, rng)
last_metrics = collect_metrics(economy, nothing)

# Run 10 steps to warm JIT 
for step in 1:10
    global last_metrics
    m = step!(economy, params; rng=rng, last_metrics=last_metrics)
    last_metrics = m
end

# Profile next 100 steps
Profile.clear()
@profile for step in 1:100
    global last_metrics
    m = step!(economy, params; rng=rng, last_metrics=last_metrics)
    last_metrics = m
end

# Print tree profile — shows call stack  
println("\n\n=== FLAT PROFILE (by function) ===")
Profile.print(format=:flat, sortedby=:count, noisefloor=1.0, mincount=5)
