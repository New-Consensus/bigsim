#!/usr/bin/env julia
"""
Baseline multi-seed regression checker (Year-40 batch pass/fail gates).

This script is YAML/profile-aware and uses the same runtime merge order:
defaults -> preset -> parameters/profile YAML -> explicit overrides.

Pass/fail policy (defaults):
- Target band: at least 80% of seeds must be in-range.
- Acceptable band: all but 1 seed must be in-range.
- Hard limits: 0 hard-limit violations allowed.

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
const DEFAULT_REAL_BATCH_SEEDS = [
    42, 123, 456, 789, 1001, 2025, 3141, 4242, 5555, 9999,
    11003, 12007, 13001, 14009, 15013, 16001, 17011, 18013, 19001, 20011,
]
const DEFAULT_REAL_BATCH_SEEDS_CSV = join(DEFAULT_REAL_BATCH_SEEDS, ",")

scaled_default_firms(n_households::Int) = max(1, round(Int, n_households * FIRM_SCALE_BASE_FIRMS / FIRM_SCALE_BASE_HOUSEHOLDS))

function resolve_households()
    return parse(Int, get(ENV, "N_HOUSEHOLDS", "20000"))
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

function classify_run_tier(n_households::Int, n_seeds::Int)
    if n_households >= 20_000 && n_seeds >= 20
        return "real-batch"
    elseif n_households >= 20_000 && n_seeds == 1
        return "scale-smoke"
    elseif n_households >= 1_000 && n_seeds == 1
        return "quick-smoke"
    end
    return "custom"
end

function main()
    seeds = parse_seed_list(get(ENV, "SEEDS", DEFAULT_REAL_BATCH_SEEDS_CSV))
    n_households = resolve_households()
    n_firms = resolve_firms(n_households)
    n_steps = parse(Int, get(ENV, "N_STEPS", "480"))
    warmup_months = parse(Int, get(ENV, "WARMUP_MONTHS", "240"))
    warn_small_household_sample(n_households)

    target_unemp_min = parse(Float64, get(ENV, "TARGET_UNEMP_MIN", "0.04"))
    target_unemp_max = parse(Float64, get(ENV, "TARGET_UNEMP_MAX", "0.08"))
    acceptable_unemp_min = parse(Float64, get(ENV, "ACCEPTABLE_UNEMP_MIN", "0.03"))
    acceptable_unemp_max = parse(Float64, get(ENV, "ACCEPTABLE_UNEMP_MAX", "0.15"))
    hard_unemp_max = parse(Float64, get(ENV, "HARD_UNEMP_MAX", "0.25"))

    min_target_pass_fraction = parse(Float64, get(ENV, "MIN_TARGET_PASS_FRACTION", "0.80"))
    max_acceptable_outliers = parse(Int, get(ENV, "MAX_ACCEPTABLE_OUTLIERS", "1"))
    max_hard_limit_violations = parse(Int, get(ENV, "MAX_HARD_LIMIT_VIOLATIONS", "0"))

    if !(0.0 <= min_target_pass_fraction <= 1.0)
        error("MIN_TARGET_PASS_FRACTION must be in [0, 1], got $min_target_pass_fraction")
    end
    if max_acceptable_outliers < 0
        error("MAX_ACCEPTABLE_OUTLIERS must be >= 0, got $max_acceptable_outliers")
    end
    if max_hard_limit_violations < 0
        error("MAX_HARD_LIMIT_VIOLATIONS must be >= 0, got $max_hard_limit_violations")
    end

    if !(target_unemp_min <= target_unemp_max)
        error("TARGET_UNEMP_MIN must be <= TARGET_UNEMP_MAX")
    end
    if !(acceptable_unemp_min <= acceptable_unemp_max)
        error("ACCEPTABLE_UNEMP_MIN must be <= ACCEPTABLE_UNEMP_MAX")
    end
    if target_unemp_min < acceptable_unemp_min || target_unemp_max > acceptable_unemp_max
        error("Target unemployment band must be inside acceptable band")
    end
    if acceptable_unemp_max > hard_unemp_max
        error("ACCEPTABLE_UNEMP_MAX must be <= HARD_UNEMP_MAX")
    end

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
    println("Run tier: $(classify_run_tier(n_households, length(seeds)))")
    println("Steps/Warmup: $n_steps / $warmup_months")
    println("Unemployment bands:")
    println("  target=$(round(target_unemp_min * 100, digits=1))%-$(round(target_unemp_max * 100, digits=1))%")
    println("  acceptable=$(round(acceptable_unemp_min * 100, digits=1))%-$(round(acceptable_unemp_max * 100, digits=1))%")
    println("  hard limit <= $(round(hard_unemp_max * 100, digits=1))%")
    println("Batch gates:")
    println("  target pass fraction >= $(round(min_target_pass_fraction * 100, digits=1))%")
    println("  acceptable outliers <= $max_acceptable_outliers")
    println("  hard-limit violations <= $max_hard_limit_violations")
    println("Structural hard checks: active_firms >= $target_min_active_firms, annual_gdp > 0")
    println("-" ^ 92)

    failures = String[]
    hard_violations = String[]
    final_unemps = Float64[]
    final_firms = Int[]

    n_target_pass = 0
    n_acceptable_pass = 0
    n_hard_violation = 0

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

        in_target = target_unemp_min <= final.unemployment_rate <= target_unemp_max
        in_acceptable = acceptable_unemp_min <= final.unemployment_rate <= acceptable_unemp_max
        hard_unemp_violation = final.unemployment_rate > hard_unemp_max

        firms_ok = final.active_firm_count >= target_min_active_firms
        gdp_ok = final.gdp > 0

        if in_target
            n_target_pass += 1
        end
        if in_acceptable
            n_acceptable_pass += 1
        end
        if hard_unemp_violation || !firms_ok || !gdp_ok
            n_hard_violation += 1
        end

        status = if hard_unemp_violation || !firms_ok || !gdp_ok
            "HARD_FAIL"
        elseif in_target
            "TARGET"
        elseif in_acceptable
            "ACCEPTABLE"
        else
            "OUTLIER"
        end

        @printf(
            "Seed %6d | Unemp: %6.2f%% | Active firms: %4d | Annual GDP: %12.0f | %s\n",
            seed,
            final.unemployment_rate * 100,
            final.active_firm_count,
            final.gdp * 12,
            status,
        )

        if !in_acceptable
            push!(failures,
                "seed=$seed (unemp=$(round(final.unemployment_rate * 100, digits = 2))%, outside acceptable range)")
        end
        if hard_unemp_violation || !firms_ok || !gdp_ok
            push!(hard_violations,
                "seed=$seed (unemp=$(round(final.unemployment_rate * 100, digits = 2))%, firms=$(final.active_firm_count), annual_gdp=$(round(final.gdp * 12, digits=0)))")
        end
    end

    n_seeds = length(seeds)
    required_target_pass = min(n_seeds, max(1, floor(Int, min_target_pass_fraction * n_seeds)))
    required_acceptable_pass = max(0, n_seeds - max_acceptable_outliers)

    target_ok = n_target_pass >= required_target_pass
    acceptable_ok = n_acceptable_pass >= required_acceptable_pass
    hard_ok = n_hard_violation <= max_hard_limit_violations

    println("-" ^ 92)
    @printf("Average final unemployment: %.2f%%\n", mean(final_unemps) * 100)
    @printf("Average active firms: %.1f\n", mean(final_firms))
    println("Seed counts:")
    println("  target:     $n_target_pass / $n_seeds (required >= $required_target_pass)")
    println("  acceptable: $n_acceptable_pass / $n_seeds (required >= $required_acceptable_pass)")
    println("  hard violations: $n_hard_violation / $n_seeds (allowed <= $max_hard_limit_violations)")

    if target_ok && acceptable_ok && hard_ok
        println("Regression result: PASS")
        println("=" ^ 92)
        return
    end

    println("Regression result: FAIL")
    if !target_ok
        println("  - Target band gate failed: $n_target_pass / $n_seeds < $required_target_pass")
    end
    if !acceptable_ok
        println("  - Acceptable band gate failed: $n_acceptable_pass / $n_seeds < $required_acceptable_pass")
    end
    if !hard_ok
        println("  - Hard-limit gate failed: $n_hard_violation / $n_seeds > $max_hard_limit_violations")
    end
    if !isempty(failures)
        println("  Acceptable-range misses:")
        for msg in failures
            println("    - $msg")
        end
    end
    if !isempty(hard_violations)
        println("  Hard-limit/structural violations:")
        for msg in hard_violations
            println("    - $msg")
        end
    end
    println("=" ^ 92)
    error(
        "Baseline multi-seed regression failed " *
        "(target=$n_target_pass/$n_seeds, acceptable=$n_acceptable_pass/$n_seeds, hard=$n_hard_violation/$n_seeds)."
    )
end

main()
