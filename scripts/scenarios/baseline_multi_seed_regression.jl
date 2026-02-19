#!/usr/bin/env julia
"""
Baseline multi-seed regression checker (Year-40 target bands).

This script is YAML/profile-aware and uses the same runtime merge order:
defaults -> preset -> parameters/profile YAML -> explicit overrides.

Usage examples:
  julia --project=. scripts/scenarios/baseline_multi_seed_regression.jl
  PRESET=none PROFILE=my_trial SEEDS=42,123,456 julia --project=. scripts/scenarios/baseline_multi_seed_regression.jl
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

function resolve_parameters_file()
    explicit = strip(get(ENV, "PARAMETERS_FILE", ""))
    if !isempty(explicit)
        return abspath(explicit)
    end

    profile = strip(get(ENV, "PROFILE", ""))
    if !isempty(profile)
        return abspath(joinpath(PROFILE_DIR, "$(profile).yaml"))
    end

    return default_parameters_yaml_path()
end

function parse_seed_list(raw::String)
    seeds = Int[]
    for part in split(raw, ",")
        token = strip(part)
        isempty(token) && continue
        push!(seeds, parse(Int, token))
    end
    isempty(seeds) && push!(seeds, 42)
    return seeds
end

function main()
    seeds = parse_seed_list(get(ENV, "SEEDS", "42,123,456"))
    n_households = resolve_households()
    n_firms = resolve_firms(n_households)
    n_steps = parse(Int, get(ENV, "N_STEPS", "480"))
    warmup_months = parse(Int, get(ENV, "WARMUP_MONTHS", "0"))
    warn_small_household_sample(n_households)

    target_unemp_min = parse(Float64, get(ENV, "TARGET_UNEMP_MIN", "0.04"))
    target_unemp_max = parse(Float64, get(ENV, "TARGET_UNEMP_MAX", "0.08"))
    target_min_active_firms = parse(Int, get(ENV, "TARGET_MIN_ACTIVE_FIRMS", "1"))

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

    println("=" ^ 92)
    println("Baseline Multi-Seed Regression")
    println("=" ^ 92)
    println("Preset: $(isnothing(runtime.applied_preset) ? "none" : runtime.applied_preset)")
    println("Parameters file: $(isnothing(runtime.parameters_path) ? "none" : runtime.parameters_path)")
    println("Seeds: $(join(seeds, ", "))")
    println("Steps/Warmup: $n_steps / $warmup_months")
    println("Targets: unemployment $(target_unemp_min * 100)% - $(target_unemp_max * 100)%, active_firms >= $target_min_active_firms")
    println("-" ^ 92)

    failures = String[]
    final_unemps = Float64[]
    final_firms = Int[]

    for seed in seeds
        # Keep seeded runs deterministic even where model code touches global RNG.
        Random.seed!(seed)
        history, _ = run_simulation_with_economy(
            runtime.params,
            n_steps;
            seed = seed,
            warmup_months = warmup_months,
            runtime.step_kwargs...,
        )
        final = history[end]
        push!(final_unemps, final.unemployment_rate)
        push!(final_firms, final.active_firm_count)

        unemp_ok = target_unemp_min <= final.unemployment_rate <= target_unemp_max
        firms_ok = final.active_firm_count >= target_min_active_firms
        pass = unemp_ok && firms_ok

        @printf(
            "Seed %6d | Unemp: %6.2f%% | Active firms: %4d | Annual GDP: %12.0f | %s\n",
            seed,
            final.unemployment_rate * 100,
            final.active_firm_count,
            final.gdp * 12,
            pass ? "PASS" : "FAIL",
        )

        if !pass
            push!(failures,
                "seed=$seed (unemp=$(round(final.unemployment_rate * 100, digits = 2))%, firms=$(final.active_firm_count))")
        end
    end

    println("-" ^ 92)
    @printf("Average final unemployment: %.2f%%\n", mean(final_unemps) * 100)
    @printf("Average active firms: %.1f\n", mean(final_firms))

    if isempty(failures)
        println("Regression result: PASS")
        println("=" ^ 92)
        return
    end

    println("Regression result: FAIL")
    for msg in failures
        println("  - $msg")
    end
    println("=" ^ 92)
    error("Baseline multi-seed regression failed for $(length(failures)) seed(s).")
end

main()
