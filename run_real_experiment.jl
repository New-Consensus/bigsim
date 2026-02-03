#!/usr/bin/env julia
#=
Run Real Economic Scenarios
===========================
Uses actual EconSim simulation with scenario shocks/policies.
=#

using Pkg
Pkg.activate(@__DIR__)

# Load EconSim
include("src/econsim/EconSim.jl")
using .EconSim

println("=" ^ 60)
println("CrashLab Real Simulation")
println("=" ^ 60)

# Create economy parameters  
params = EconomyParams(
    n_households = 10_000,    # 10K households
    n_firms = 500             # 500 firms
)

# Run experiment
results = run_scenario_experiment(
    "config",
    ["baseline", "ai_displacement", "ai_with_ubi", "ai_with_job_guarantee"],
    params;
    n_months = 120,  # 10 years
    n_runs = 1,
    seed = 42,
    verbose = true
)

println("\nDone!")
