#!/usr/bin/env julia
#=
CrashLab Scenario Runner
========================

Run economic simulations with configurable scenarios and evaluate outcomes.

Usage:
  julia --project=. run_scenario.jl [options]

Examples:
  julia --project=. run_scenario.jl --scenarios baseline,ai_displacement,ai_with_ubi
  julia --project=. run_scenario.jl --runs 5 --output results/exp001
=#

# Load modules at top level
push!(LOAD_PATH, joinpath(@__DIR__, "src"))
include(joinpath(@__DIR__, "src/econsim/config/Config.jl"))

using .Config
using .Config.ExperimentRunner

# Parse command line arguments
function parse_args(args)
    config = Dict{String, Any}(
        "scenarios" => String[],
        "criteria" => String[],
        "runs" => 1,
        "months" => 120,
        "seed" => nothing,
        "config" => "config",
        "output" => nothing,
        "verbose" => true,
        "help" => false
    )
    
    i = 1
    while i <= length(args)
        arg = args[i]
        
        if arg == "--help" || arg == "-h"
            config["help"] = true
        elseif arg == "--quiet" || arg == "-q"
            config["verbose"] = false
        elseif arg in ["--scenarios", "-s"] && i < length(args)
            i += 1
            config["scenarios"] = String.(split(args[i], ","))
        elseif arg in ["--criteria", "-c"] && i < length(args)
            i += 1
            config["criteria"] = String.(split(args[i], ","))
        elseif arg in ["--runs", "-r"] && i < length(args)
            i += 1
            config["runs"] = parse(Int, args[i])
        elseif arg in ["--months", "-m"] && i < length(args)
            i += 1
            config["months"] = parse(Int, args[i])
        elseif arg in ["--seed"] && i < length(args)
            i += 1
            config["seed"] = parse(Int, args[i])
        elseif arg in ["--config"] && i < length(args)
            i += 1
            config["config"] = args[i]
        elseif arg in ["--output", "-o"] && i < length(args)
            i += 1
            config["output"] = args[i]
        elseif !startswith(arg, "-")
            # Positional argument - treat as scenario name
            push!(config["scenarios"], arg)
        else
            println("Unknown argument: $arg")
            config["help"] = true
        end
        
        i += 1
    end
    
    return config
end

function print_help()
    println("""
CrashLab Scenario Runner
========================

Run economic simulations with configurable scenarios and evaluate outcomes.

Usage:
  julia --project=. run_scenario.jl [options]

Options:
  --scenarios, -s NAMES   Comma-separated scenario names (default: all)
  --criteria, -c NAMES    Comma-separated criteria names (default: all)
  --runs, -r N            Number of runs per scenario (default: 1)
  --months, -m N          Simulation length in months (default: 120)
  --seed N                Random seed for reproducibility
  --config DIR            Config directory (default: config)
  --output, -o DIR        Output directory for results
  --quiet, -q             Suppress progress output
  --help, -h              Show this help

Examples:
  # Run all scenarios
  julia --project=. run_scenario.jl

  # Compare AI scenarios
  julia --project=. run_scenario.jl -s baseline,ai_displacement,ai_with_ubi

  # Run with 5 samples per scenario and save
  julia --project=. run_scenario.jl -r 5 -o results/experiment_001
    """)
end

function main()
    args = parse_args(ARGS)
    
    if args["help"]
        print_help()
        return 0
    end
    
    # Create experiment config
    exp_config = ExperimentConfig(
        config_dir = args["config"],
        scenarios = args["scenarios"],
        criteria = args["criteria"],
        n_runs = args["runs"],
        n_months = args["months"],
        seed = args["seed"],
        verbose = args["verbose"],
        output_dir = args["output"]
    )
    
    # Run experiment
    result = run_experiment(exp_config; use_mock=true)
    
    # Print final summary if not verbose (verbose already prints it)
    if !args["verbose"]
        println(format_results_table(result))
    end
    
    # Return exit code based on results
    return all(r -> r.all_passed, result.scenario_results) ? 0 : 1
end

# Run main
exit(main())
