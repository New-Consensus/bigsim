#!/usr/bin/env julia
"""
Run a policy regime scenario from YAML.

This supports multiple scenario/policy regimes without reintroducing preset
architecture. A regime file defines:
- baseline runtime config (preset/profile/defaults),
- simulation horizon/size,
- scheduled intervention events.

Events can:
1) apply runtime parameter overrides from that step onward, and/or
2) update AI disruption parameters on the live economy.

No macro outcomes are forced. Interventions only change policy/rule parameters.

Usage:
  julia --project=. scripts/scenarios/run_regime_scenario.jl
  REGIME_FILE=config/regimes/ai_transition_example.yaml julia --project=. scripts/scenarios/run_regime_scenario.jl
  REGIME_FILE=... PRESET=none PARAMETERS_FILE=config/parameter_profiles/template.yaml julia --project=. scripts/scenarios/run_regime_scenario.jl
"""

include(joinpath(@__DIR__, "..", "..", "src", "econsim", "EconSim.jl"))
using .EconSim
using YAML
using Random
using Statistics
using Printf

const DEFAULT_REGIME_FILE = joinpath(@__DIR__, "..", "..", "config", "regimes", "baseline_real_us.yaml")
const FIRM_SCALE_BASE_HOUSEHOLDS = 20_000
const FIRM_SCALE_BASE_FIRMS = 920
const DYNAMICS_MIN_HOUSEHOLDS = 1_000

function normalize_dict(value, context::String)::Dict{String, Any}
    if value isa AbstractDict
        return Dict{String, Any}(string(k) => v for (k, v) in pairs(value))
    end
    throw(ArgumentError("Expected dictionary at $context, got $(typeof(value))."))
end

function normalize_optional_dict(value, context::String)::Dict{String, Any}
    if value === nothing
        return Dict{String, Any}()
    end
    return normalize_dict(value, context)
end

function deep_merge!(dest::Dict{String, Any}, src::Dict{String, Any})
    for (k, v) in src
        if haskey(dest, k) && dest[k] isa AbstractDict && v isa AbstractDict
            nested = Dict{String, Any}(string(kk) => vv for (kk, vv) in pairs(dest[k]))
            deep_merge!(nested, Dict{String, Any}(string(kk) => vv for (kk, vv) in pairs(v)))
            dest[k] = nested
        else
            dest[k] = v
        end
    end
    return dest
end

function parse_bool(val, default::Bool)
    if val === nothing
        return default
    elseif val isa Bool
        return val
    elseif val isa AbstractString
        token = lowercase(strip(val))
        token in ("1", "true", "yes", "on") && return true
        token in ("0", "false", "no", "off") && return false
    end
    throw(ArgumentError("Invalid boolean value: $val"))
end

function coerce_value(raw, ::Type{Bool}, path::String)
    raw isa Bool || throw(ArgumentError("Type mismatch at '$path': expected Bool, got $(typeof(raw))."))
    return raw
end

function coerce_value(raw, ::Type{T}, path::String) where {T <: Integer}
    if raw isa Integer
        return convert(T, raw)
    elseif raw isa AbstractFloat && isinteger(raw)
        return convert(T, round(Int, raw))
    end
    throw(ArgumentError("Type mismatch at '$path': expected $T, got $(typeof(raw))."))
end

function coerce_value(raw, ::Type{T}, path::String) where {T <: AbstractFloat}
    raw isa Real || throw(ArgumentError("Type mismatch at '$path': expected $T, got $(typeof(raw))."))
    return convert(T, raw)
end

function coerce_value(raw, ::Type{T}, path::String) where {T <: AbstractString}
    raw isa AbstractString || throw(ArgumentError("Type mismatch at '$path': expected $T, got $(typeof(raw))."))
    return convert(T, raw)
end

function coerce_value(raw, ::Type{T}, path::String) where {T}
    if raw isa T
        return raw
    end
    try
        return convert(T, raw)
    catch
        throw(ArgumentError("Type mismatch at '$path': expected $T, got $(typeof(raw))."))
    end
end

function patch_struct(base::T, patch::Dict{String, Any}, path::String)::T where {T}
    field_syms = fieldnames(T)
    valid_keys = Set{String}(string(f) for f in field_syms)
    for key in keys(patch)
        key in valid_keys || throw(ArgumentError("Unknown key '$key' at '$path'."))
    end

    kwargs = Dict{Symbol, Any}()
    for (idx, field_sym) in enumerate(field_syms)
        key = string(field_sym)
        current = getfield(base, field_sym)
        if haskey(patch, key)
            kwargs[field_sym] = coerce_value(patch[key], fieldtype(T, idx), "$path.$key")
        else
            kwargs[field_sym] = current
        end
    end

    return T(; kwargs...)
end

function parse_events(raw_events)::Vector{NamedTuple}
    if raw_events === nothing
        return NamedTuple[]
    end
    raw_events isa AbstractVector || throw(ArgumentError("regime.events must be a list"))

    events = NamedTuple[]
    for (idx, raw_event) in enumerate(raw_events)
        event = normalize_dict(raw_event, "events[$idx]")
        step = Int(get(event, "step", 0))
        step >= 1 || throw(ArgumentError("events[$idx].step must be >= 1"))

        label = string(get(event, "label", "event_$idx"))
        overrides = normalize_optional_dict(get(event, "overrides", nothing), "events[$idx].overrides")
        ai_patch = normalize_optional_dict(get(event, "ai_disruption", nothing), "events[$idx].ai_disruption")

        push!(events, (step = step, label = label, overrides = overrides, ai_disruption = ai_patch))
    end

    sort!(events, by = e -> e.step)
    return events
end

function resolve_runtime(preset_name, parameters_path, cumulative_overrides)
    resolve_runtime_parameter_set(
        preset = preset_name,
        parameters_path = parameters_path,
        explicit_overrides = cumulative_overrides,
    )
end

function regime_file_path()
    from_env = strip(get(ENV, "REGIME_FILE", ""))
    return isempty(from_env) ? DEFAULT_REGIME_FILE : abspath(from_env)
end

function maybe_env_int(key::String, fallback::Int)
    raw = strip(get(ENV, key, ""))
    return isempty(raw) ? fallback : parse(Int, raw)
end

function env_has_value(key::String)::Bool
    return haskey(ENV, key) && !isempty(strip(ENV[key]))
end

function resolve_init_mode(simulation::Dict{String, Any})::Symbol
    default_mode = lowercase(strip(string(get(simulation, "init_mode", "checkpoint"))))
    raw = lowercase(strip(get(ENV, "INIT_MODE", default_mode)))
    if raw in ("", "checkpoint")
        return :checkpoint
    elseif raw == "scratch"
        return :scratch
    end
    throw(ArgumentError("Invalid INIT_MODE='$raw'. Use 'scratch' or 'checkpoint'."))
end

function resolve_checkpoint_path(simulation::Dict{String, Any}, init_mode::Symbol)
    if init_mode != :checkpoint
        return nothing
    end
    default_path = haskey(simulation, "checkpoint_path") ?
        string(simulation["checkpoint_path"]) :
        default_runtime_checkpoint_path()
    return abspath(get(ENV, "CHECKPOINT_PATH", default_path))
end

scaled_default_firms(n_households::Int) = max(1, round(Int, n_households * FIRM_SCALE_BASE_FIRMS / FIRM_SCALE_BASE_HOUSEHOLDS))

function resolve_firms(n_households::Int, simulation::Dict{String, Any})
    explicit = strip(get(ENV, "N_FIRMS", ""))
    if !isempty(explicit)
        return parse(Int, explicit)
    end
    if haskey(simulation, "n_firms")
        return coerce_value(simulation["n_firms"], Int, "simulation.n_firms")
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

function main()
    regime_path = regime_file_path()
    isfile(regime_path) || error("Regime file not found: $regime_path")

    root = normalize_dict(YAML.load_file(regime_path), regime_path)
    name = string(get(root, "name", basename(regime_path)))
    description = string(get(root, "description", ""))

    baseline = normalize_optional_dict(get(root, "baseline", nothing), "baseline")
    simulation = normalize_optional_dict(get(root, "simulation", nothing), "simulation")
    events = parse_events(get(root, "events", nothing))

    preset_default = string(get(baseline, "preset", active_baseline_preset()))
    preset_env = strip(get(ENV, "PRESET", ""))
    preset_name = if !isempty(preset_env)
        lowercase(preset_env) in ("none", "off", "false", "") ? nothing : preset_env
    else
        lowercase(preset_default) in ("none", "off", "false", "") ? nothing : preset_default
    end

    default_parameters = string(get(baseline, "parameters_file", default_parameters_yaml_path()))
    parameters_path = let env_file = strip(get(ENV, "PARAMETERS_FILE", ""))
        isempty(env_file) ? default_parameters : env_file
    end

    seed = maybe_env_int("SEED", Int(get(simulation, "seed", 42)))
    n_steps = maybe_env_int("N_STEPS", Int(get(simulation, "n_steps", 480)))
    warmup_months = maybe_env_int("WARMUP_MONTHS", Int(get(simulation, "warmup_months", 0)))
    init_mode = resolve_init_mode(simulation)
    checkpoint_path = resolve_checkpoint_path(simulation, init_mode)
    checkpoint = init_mode == :checkpoint ? load_anchor_checkpoint(checkpoint_path) : nothing
    use_checkpoint_households = init_mode == :checkpoint && !env_has_value("N_HOUSEHOLDS")
    use_checkpoint_firms = init_mode == :checkpoint && !env_has_value("N_FIRMS")

    n_households = if !isnothing(checkpoint) && use_checkpoint_households
        checkpoint.params.n_households
    else
        maybe_env_int("N_HOUSEHOLDS", Int(get(simulation, "n_households", 1000)))
    end

    n_firms = if !isnothing(checkpoint) && use_checkpoint_firms
        checkpoint.params.n_firms
    else
        resolve_firms(n_households, simulation)
    end
    verbose = parse_bool(get(simulation, "verbose", true), true)
    warn_small_household_sample(n_households)

    cumulative_overrides = normalize_optional_dict(get(baseline, "overrides", nothing), "baseline.overrides")
    deep_merge!(
        cumulative_overrides,
        Dict{String, Any}(
            "economy" => Dict{String, Any}(
                "n_households" => n_households,
                "n_firms" => n_firms,
            ),
        ),
    )

    runtime = resolve_runtime(preset_name, parameters_path, cumulative_overrides)

    # Some model paths still consume global RNG; seed both global + local RNG
    # so repeated regime runs are reproducible for the same seed.
    Random.seed!(seed)
    if init_mode == :checkpoint
        @assert !isnothing(checkpoint)
        economy = checkpoint.economy
        rng = checkpoint.rng
        last_metrics = checkpoint.last_metrics
    else
        rng = Random.MersenneTwister(seed)
        economy = initialize_economy(runtime.params, rng)
        last_metrics = collect_metrics(economy, nothing)
    end

    # Optional baseline AI configuration before any steps run.
    baseline_ai_patch = normalize_optional_dict(get(baseline, "ai_disruption", nothing), "baseline.ai_disruption")
    if !isempty(baseline_ai_patch)
        base_ai = economy.ai_disruption === nothing ? AIDisruptionParams() : economy.ai_disruption
        economy.ai_disruption = patch_struct(base_ai, baseline_ai_patch, "baseline.ai_disruption")
    end

    println("=" ^ 92)
    println("Policy Regime Scenario Runner")
    println("=" ^ 92)
    println("Regime: $name")
    !isempty(description) && println("Description: $description")
    println("Regime file: $regime_path")
    println("Preset layer: $(isnothing(runtime.applied_preset) ? "none" : runtime.applied_preset)")
    println("Parameters file: $(isnothing(runtime.parameters_path) ? "none" : runtime.parameters_path)")
    println("Households/Firms: $n_households / $n_firms")
    println("Init mode: $init_mode")
    if init_mode == :checkpoint
        println("Checkpoint path: $checkpoint_path")
        if use_checkpoint_households || use_checkpoint_firms
            println("Checkpoint scale defaults: $(checkpoint.params.n_households) households, $(checkpoint.params.n_firms) firms")
        end
    end
    println("Steps/Warmup/Seed: $n_steps / $warmup_months / $seed")
    println("Scheduled events: $(length(events))")
    println("-" ^ 92)

    # Warmup (no scheduled regime events during warmup).
    if init_mode == :scratch && warmup_months > 0
        for _ in 1:warmup_months
            metrics = step!(economy, runtime.params; runtime.step_kwargs..., rng = rng, last_metrics = last_metrics)
            last_metrics = metrics
        end
        println("Warmup complete: $warmup_months months")
        println("-" ^ 92)
    elseif init_mode == :checkpoint && warmup_months > 0
        println("Checkpoint mode ignores warmup_months=$warmup_months")
        println("-" ^ 92)
    end

    history = Vector{StepMetrics}(undef, n_steps)
    event_idx = 1

    for step in 1:n_steps
        while event_idx <= length(events) && events[event_idx].step == step
            event = events[event_idx]
            println("Applying event @ step $step: $(event.label)")

            if !isempty(event.overrides)
                deep_merge!(cumulative_overrides, event.overrides)
                runtime = resolve_runtime(preset_name, parameters_path, cumulative_overrides)
            end

            if !isempty(event.ai_disruption)
                ai_patch = Dict{String, Any}(event.ai_disruption)
                if !haskey(ai_patch, "start_step") && (!haskey(ai_patch, "enabled") || Bool(ai_patch["enabled"]))
                    ai_patch["start_step"] = step
                end
                base_ai = economy.ai_disruption === nothing ? AIDisruptionParams() : economy.ai_disruption
                economy.ai_disruption = patch_struct(base_ai, ai_patch, "events[$event_idx].ai_disruption")
            end

            event_idx += 1
        end

        metrics = step!(economy, runtime.params; runtime.step_kwargs..., rng = rng, last_metrics = last_metrics)
        history[step] = metrics
        last_metrics = metrics

        if verbose && step % 12 == 0
            year = step ÷ 12
            debt_gdp = metrics.gdp > 0 ? metrics.government_debt / (metrics.gdp * 12) * 100 : 0.0
            @printf(
                "Year %3d | Unemp: %6.2f%% | Firms: %4d | Annual GDP: %12.0f | Debt/GDP: %7.1f%%\n",
                year,
                metrics.unemployment_rate * 100,
                metrics.active_firm_count,
                metrics.gdp * 12,
                debt_gdp,
            )
        end
    end

    final = history[end]
    avg_unemp = mean(m.unemployment_rate for m in history)
    println("-" ^ 92)
    @printf("Final unemployment: %.2f%%\n", final.unemployment_rate * 100)
    @printf("Average unemployment: %.2f%%\n", avg_unemp * 100)
    @printf("Final active firms: %d\n", final.active_firm_count)
    @printf("Final annual GDP: %.0f\n", final.gdp * 12)
    println("=" ^ 92)
end

main()
