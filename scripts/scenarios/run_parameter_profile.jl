#!/usr/bin/env julia
"""
Run baseline simulations using a parameter profile (YAML-first workflow).

Usage examples:
  julia --project=. scripts/scenarios/run_parameter_profile.jl
  PROFILE=high_markup julia --project=. scripts/scenarios/run_parameter_profile.jl
  PARAMETERS_FILE=config/parameter_profiles/high_markup.yaml julia --project=. scripts/scenarios/run_parameter_profile.jl
  PRESET=none SEEDS=42,123 N_HOUSEHOLDS=1000 julia --project=. scripts/scenarios/run_parameter_profile.jl
"""

include(joinpath(@__DIR__, "..", "..", "src", "econsim", "EconSim.jl"))
using .EconSim
using Statistics
using Printf
using Random

const PROFILE_DIR = joinpath(@__DIR__, "..", "..", "config", "parameter_profiles")
const FIRM_SCALE_BASE_HOUSEHOLDS = 20_000
const FIRM_SCALE_BASE_FIRMS = 920
const DYNAMICS_MIN_HOUSEHOLDS = 1_000

scaled_default_firms(n_households::Int) = max(1, round(Int, n_households * FIRM_SCALE_BASE_FIRMS / FIRM_SCALE_BASE_HOUSEHOLDS))

function resolve_households()
    return parse(Int, get(ENV, "N_HOUSEHOLDS", "1000"))
end

function resolve_firms(n_households::Int)
    explicit = strip(get(ENV, "N_FIRMS", ""))
    if !isempty(explicit)
        return parse(Int, explicit)
    end
    return scaled_default_firms(n_households)
end

function warn_small_household_sample(n_households::Int)
    if n_households < DYNAMICS_MIN_HOUSEHOLDS
        println(stderr,
            "WARNING: N_HOUSEHOLDS=$n_households is below 1000. Use only for smoke checks; " *
            "for dynamics realism run N_HOUSEHOLDS=20000.")
    end
end

"""
    resolve_parameters_file() -> String

Resolve parameter file path from env vars:
1) `PARAMETERS_FILE` (exact path)
2) `PROFILE` (maps to `config/parameter_profiles/<name>.yaml`)
3) default `config/parameters.yaml`
"""
function resolve_parameters_file()
    explicit = get(ENV, "PARAMETERS_FILE", "")
    if !isempty(strip(explicit))
        return abspath(explicit)
    end

    profile = strip(get(ENV, "PROFILE", ""))
    if !isempty(profile)
        return abspath(joinpath(PROFILE_DIR, "$(profile).yaml"))
    end

    return default_parameters_yaml_path()
end

function parse_seed_list(raw::String)
    chunks = split(raw, ",")
    seeds = Int[]
    for chunk in chunks
        token = strip(chunk)
        isempty(token) && continue
        push!(seeds, parse(Int, token))
    end
    isempty(seeds) && push!(seeds, 42)
    return seeds
end

function env_has_value(key::String)::Bool
    return haskey(ENV, key) && !isempty(strip(ENV[key]))
end

function resolve_init_mode()::Symbol
    raw = lowercase(strip(get(ENV, "INIT_MODE", "checkpoint")))
    if raw in ("", "checkpoint")
        return :checkpoint
    elseif raw == "scratch"
        return :scratch
    end
    throw(ArgumentError("Invalid INIT_MODE='$raw'. Use 'scratch' or 'checkpoint'."))
end

function run_seed(
    seed::Int;
    runtime,
    n_steps::Int,
    warmup_months::Int,
    init_mode::Symbol,
    checkpoint_path::Union{String, Nothing},
)
    # Keep seeded runs deterministic even where model code touches global RNG.
    Random.seed!(seed)
    history, _economy = run_simulation_with_economy(
        runtime.params,
        n_steps;
        init_mode = init_mode,
        checkpoint_path = checkpoint_path,
        seed = seed,
        warmup_months = warmup_months,
        runtime.step_kwargs...,
    )
    final = history[end]
    return (
        seed = seed,
        unemployment = final.unemployment_rate,
        active_firms = final.active_firm_count,
        annual_gdp = final.gdp * 12,
        debt_gdp = final.gdp > 0 ? final.government_debt / (final.gdp * 12) : NaN,
    )
end

function main()
    init_mode = resolve_init_mode()
    checkpoint_path = init_mode == :checkpoint ?
        abspath(get(ENV, "CHECKPOINT_PATH", default_runtime_checkpoint_path())) :
        nothing
    use_checkpoint_households = init_mode == :checkpoint && !env_has_value("N_HOUSEHOLDS")
    use_checkpoint_firms = init_mode == :checkpoint && !env_has_value("N_FIRMS")
    checkpoint_scale = if init_mode == :checkpoint && (use_checkpoint_households || use_checkpoint_firms)
        checkpoint = load_anchor_checkpoint(checkpoint_path)
        (
            n_households = checkpoint.params.n_households,
            n_firms = checkpoint.params.n_firms,
        )
    else
        nothing
    end

    n_households = if !isnothing(checkpoint_scale) && use_checkpoint_households
        checkpoint_scale.n_households
    else
        resolve_households()
    end
    n_firms = if !isnothing(checkpoint_scale) && use_checkpoint_firms
        checkpoint_scale.n_firms
    else
        resolve_firms(n_households)
    end
    n_steps = parse(Int, get(ENV, "N_STEPS", "480"))
    warmup_months = parse(Int, get(ENV, "WARMUP_MONTHS", "0"))
    seeds = parse_seed_list(get(ENV, "SEEDS", "42"))
    warn_small_household_sample(n_households)

    preset_env = String(strip(get(ENV, "PRESET", active_baseline_preset())))
    preset = lowercase(preset_env) in ("", "none", "off", "false") ? nothing : preset_env
    parameters_file = resolve_parameters_file()

    runtime = resolve_runtime_parameter_set(
        preset = preset,
        parameters_path = parameters_file,
        explicit_overrides = Dict(
            "economy" => Dict(
                "n_households" => n_households,
                "n_firms" => n_firms,
            ),
        ),
    )

    println("=" ^ 84)
    println("Parameter Profile Simulation Runner")
    println("=" ^ 84)
    println("Preset layer: $(isnothing(runtime.applied_preset) ? "none" : runtime.applied_preset)")
    println("Parameters file: $(isnothing(runtime.parameters_path) ? "none" : runtime.parameters_path)")
    println("Households/Firms: $n_households / $n_firms")
    println("Steps/Warmup: $n_steps / $warmup_months")
    println("Init mode: $init_mode")
    if init_mode == :checkpoint
        println("Checkpoint path: $checkpoint_path")
        if !isnothing(checkpoint_scale) && (use_checkpoint_households || use_checkpoint_firms)
            println("Checkpoint scale defaults: $(checkpoint_scale.n_households) households, $(checkpoint_scale.n_firms) firms")
        end
    end
    println("Seeds: $(join(seeds, ", "))")
    println("-" ^ 84)

    outcomes = [
        run_seed(
            seed;
            runtime = runtime,
            n_steps = n_steps,
            warmup_months = warmup_months,
            init_mode = init_mode,
            checkpoint_path = checkpoint_path,
        ) for seed in seeds
    ]

    for out in outcomes
        @printf(
            "Seed %6d | Unemp: %6.2f%% | Firms: %4d | Annual GDP: %12.0f | Debt/GDP: %7.1f%%\n",
            out.seed,
            out.unemployment * 100,
            out.active_firms,
            out.annual_gdp,
            out.debt_gdp * 100,
        )
    end

    avg_unemp = mean(o.unemployment for o in outcomes)
    avg_firms = mean(o.active_firms for o in outcomes)
    avg_gdp = mean(o.annual_gdp for o in outcomes)
    avg_debt_gdp = mean(o.debt_gdp for o in outcomes)

    println("-" ^ 84)
    @printf("Averages  | Unemp: %6.2f%% | Firms: %4.1f | Annual GDP: %12.0f | Debt/GDP: %7.1f%%\n",
        avg_unemp * 100, avg_firms, avg_gdp, avg_debt_gdp * 100)
    println("=" ^ 84)
end

main()
