# cloud_runner.jl — Placeholder cloud simulation runner
# This script is called by the cloud compute infrastructure to run individual seed simulations.
# It will be customized later to hook into the actual simulation code.
#
# Usage: julia --project=. src/cloud_runner.jl --seed 1 --households 20000
#
# Output: results/seed_<N>.json (one file per seed)

using Dates
using Random

# ── Parse command-line arguments ────────────────────────────────────────────
function parse_args(args)
    seed = nothing
    households = nothing

    i = 1
    while i <= length(args)
        if args[i] == "--seed"
            seed = parse(Int, args[i+1])
            i += 2
        elseif args[i] == "--households"
            households = parse(Int, args[i+1])
            i += 2
        else
            error("Unknown argument: $(args[i])")
        end
    end

    isnothing(seed) && error("--seed is required")
    isnothing(households) && error("--households is required")

    return (; seed, households)
end

# ── Main simulation entry point ────────────────────────────────────────────
function run_simulation(; seed::Int, households::Int)
    println("=" ^ 60)
    println("CrashLab Cloud Runner")
    println("  Seed:       $seed")
    println("  Households: $households")
    println("  Started:    $(now())")
    println("  Host:       $(gethostname())")
    println("  Threads:    $(Threads.nthreads())")
    println("=" ^ 60)

    start_time = time()
    rng = MersenneTwister(seed)

    # ──────────────────────────────────────────────────────────────────────
    # TODO: Replace this placeholder with actual simulation call, e.g.:
    #
    #   using EconSim
    #   model = EconSim.init(; n_households=households, seed=seed)
    #   results = EconSim.run!(model)
    #
    # For now, just simulate some work and produce placeholder output
    # ──────────────────────────────────────────────────────────────────────

    println("\n[$(Dates.format(now(), "HH:MM:SS"))] Running placeholder simulation...")
    println("  (Replace this with actual EconSim call)")

    # Simulate computation time proportional to household count
    # Remove this sleep when real sim is connected
    sleep_time = min(5.0, households / 100000.0)
    sleep(sleep_time)

    # Placeholder results
    results = Dict(
        "seed" => seed,
        "households" => households,
        "status" => "complete",
        "start_time" => string(now()),
        "hostname" => gethostname(),
        "elapsed_seconds" => round(time() - start_time, digits=2),
        "placeholder" => true,
        "metrics" => Dict(
            "gdp_growth" => round(randn(rng) * 0.02 + 0.03, digits=4),
            "unemployment" => round(rand(rng) * 0.05 + 0.03, digits=4),
            "inflation" => round(randn(rng) * 0.01 + 0.02, digits=4),
        )
    )

    # Write results
    results_dir = joinpath(dirname(@__DIR__), "results")
    mkpath(results_dir)
    output_file = joinpath(results_dir, "seed_$(seed).json")

    # Simple JSON serialization (no JSON dependency needed)
    open(output_file, "w") do io
        write_json(io, results)
    end

    elapsed = round(time() - start_time, digits=2)
    println("\n[$(Dates.format(now(), "HH:MM:SS"))] Seed $seed complete in $(elapsed)s")
    println("  Output: $output_file")

    return results
end

# ── Minimal JSON writer (no dependencies) ──────────────────────────────────
function write_json(io::IO, val::Dict, indent::Int=0)
    prefix = "  " ^ indent
    inner = "  " ^ (indent + 1)
    println(io, "{")
    pairs = collect(val)
    for (i, (k, v)) in enumerate(pairs)
        print(io, inner, "\"$k\": ")
        write_json_val(io, v, indent + 1)
        println(io, i < length(pairs) ? "," : "")
    end
    print(io, prefix, "}")
end

function write_json_val(io::IO, val::Dict, indent::Int)
    write_json(io, val, indent)
end

function write_json_val(io::IO, val::AbstractString, ::Int)
    print(io, "\"$(escape_string(val))\"")
end

function write_json_val(io::IO, val::Number, ::Int)
    print(io, val)
end

function write_json_val(io::IO, val::Bool, ::Int)
    print(io, val ? "true" : "false")
end

function write_json_val(io::IO, val, ::Int)
    print(io, "\"$(string(val))\"")
end

# ── Run ─────────────────────────────────────────────────────────────────────
if abspath(PROGRAM_FILE) == @__FILE__
    args = parse_args(ARGS)
    run_simulation(; args...)
end
