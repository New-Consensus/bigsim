#!/usr/bin/env julia
"""
Generate 1986 Anchor Checkpoints

Runs warmup-based seed batches, scores each candidate against the 1986 anchor
target contract, and persists versioned `AnchorCheckpointV1` artifacts.

Usage:
    julia --project=. scripts/scenarios/generate_1986_anchor_checkpoint.jl

Environment variables:
    N_RUNS=12                  Number of seeds to evaluate
    BASE_SEED=1                First seed (inclusive)
    TOP_K=3                    Number of top candidates highlighted in reports
    WARMUP_MONTHS=240          Warmup duration (discarded months)
    N_HOUSEHOLDS=20000         Population scale
    N_FIRMS=<auto>             Firm count; auto-scales from 20k -> 920 if unset
    PRESET=real_us_economy     Preset layer (none/off disables)
    PROFILE=<name>             Optional profile name in config/parameter_profiles
    PARAMETERS_FILE=<path>     Optional explicit parameter file path
    OUTPUT_DIR=data/checkpoints/anchor_1986
    TARGET_FILE=config/anchors/anchor_1986.yaml
    VERBOSE=false
"""

include(joinpath(@__DIR__, "..", "..", "src", "econsim", "EconSim.jl"))
using .EconSim
using Dates
using JSON3
using Printf
using Random

const PROFILE_DIR = joinpath(@__DIR__, "..", "..", "config", "parameter_profiles")
const FIRM_SCALE_BASE_HOUSEHOLDS = 20_000
const FIRM_SCALE_BASE_FIRMS = 920
const DEFAULT_OUTPUT_DIR = joinpath(@__DIR__, "..", "..", "data", "checkpoints", "anchor_1986")

scaled_default_firms(n_households::Int) = max(1, round(Int, n_households * FIRM_SCALE_BASE_FIRMS / FIRM_SCALE_BASE_HOUSEHOLDS))

function parse_bool(raw::String, default::Bool)
    token = lowercase(strip(raw))
    token in ("1", "true", "yes", "on") && return true
    token in ("0", "false", "no", "off") && return false
    return default
end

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

function _metric_extractors(last_metrics::StepMetrics, params::EconomyParams)
    return Dict{String, Float64}(
        "unemployment_rate" => Float64(last_metrics.unemployment_rate),
        "inflation" => Float64(last_metrics.inflation),
        "debt_to_gdp" => last_metrics.gdp > 0 ? Float64(last_metrics.government_debt / (last_metrics.gdp * 12)) : Inf,
        "avg_wage" => Float64(last_metrics.avg_wage),
        "avg_price" => Float64(last_metrics.avg_price),
        "active_firm_ratio" => params.n_firms > 0 ? Float64(last_metrics.active_firm_count / params.n_firms) : 0.0,
        "home_price_to_income" => Float64(last_metrics.home_price_to_income),
        "stock_pe_ratio" => Float64(last_metrics.stock_pe_ratio),
        "homeownership_rate" => Float64(last_metrics.homeownership_rate),
    )
end

function score_anchor_candidate(
    target_spec::AnchorTargetSpec,
    observed::Dict{String, Float64},
)
    rows = NamedTuple[]
    total_score = 0.0
    total_weight = 0.0
    pass_count = 0

    for metric_name in sort!(collect(keys(target_spec.metrics)))
        haskey(observed, metric_name) || throw(ArgumentError(
            "No extractor is defined for anchor metric '$metric_name'."
        ))

        target = target_spec.metrics[metric_name]
        actual = observed[metric_name]
        finite_real = isfinite(actual)

        normalized_distance = finite_real ? abs(actual - target.target) / target.tolerance : Inf
        weighted_distance = finite_real ? target.weight * normalized_distance : Inf
        within_tolerance = finite_real && abs(actual - target.target) <= target.tolerance

        if !isfinite(weighted_distance)
            total_score = Inf
        elseif isfinite(total_score)
            total_score += weighted_distance
        end

        total_weight += target.weight
        within_tolerance && (pass_count += 1)

        push!(rows, (
            metric = metric_name,
            target = target.target,
            tolerance = target.tolerance,
            weight = target.weight,
            actual = actual,
            normalized_distance = normalized_distance,
            weighted_distance = weighted_distance,
            within_tolerance = within_tolerance,
        ))
    end

    weighted_rmse = if total_weight > 0 && isfinite(total_score)
        sum(r.weight * (r.normalized_distance^2) for r in rows) / total_weight |> sqrt
    else
        Inf
    end

    return (
        score = total_score,
        weighted_rmse = weighted_rmse,
        pass_count = pass_count,
        total_metrics = length(rows),
        rows = rows,
    )
end

function apply_post_warmup_resets!(economy::Economy, last_metrics::StepMetrics)
    annual_gdp = last_metrics.gdp * 12
    economy.government.debt = annual_gdp * economy.government.post_warmup_debt_ratio

    # Keep this synchronized with run_simulation_with_economy warmup reset behavior.
    fed = economy.federal_reserve
    fed.is_crisis_mode = false
    fed.months_in_crisis = 0
    fed.consecutive_normal_months = 0
    fed.cumulative_qe_purchases = 0.0
    fed.total_bank_bailout_cost = 0.0
    fed.total_homeowner_bailout_cost = 0.0
    fed.banks_bailed_out = 0
    fed.homeowners_helped = 0
    fed.fed_funds_rate = fed.target_rate

    for bank in economy.banking_sector.banks
        bank.cumulative_bad_debt = 0.0
    end

    for f in economy.firms
        f.months_debt_distress = 0
    end

    economy.housing_market.total_foreclosures = 0
end

function run_seed_anchor_candidate(
    seed::Int;
    runtime,
    warmup_months::Int,
    verbose::Bool,
)
    Random.seed!(seed)  # deterministic global RNG side-effects
    rng = Random.MersenneTwister(seed)

    params = runtime.params
    economy = initialize_economy(params, rng)
    last_metrics = collect_metrics(economy, nothing)

    step_kwargs = (; runtime.step_kwargs..., rng = rng)
    for step in 1:warmup_months
        metrics = step!(economy, params; step_kwargs..., last_metrics = last_metrics)
        last_metrics = metrics

        if verbose && step % 120 == 0
            println("    [seed $seed warmup] $step/$warmup_months")
        end
    end

    if warmup_months > 0
        apply_post_warmup_resets!(economy, last_metrics)
    end

    # Snapshot right at the checkpoint start state (post-reset economy + prior-step dependency).
    anchor_snapshot = collect_metrics(economy, last_metrics)
    return economy, rng, params, last_metrics, anchor_snapshot
end

function checkpoint_summary_dict(
    seed::Int,
    score_result,
    observed::Dict{String, Float64},
    warmup_months::Int,
)
    metric_rows = Vector{Dict{String, Any}}()
    for row in score_result.rows
        push!(metric_rows, Dict(
            "metric" => row.metric,
            "actual" => row.actual,
            "target" => row.target,
            "tolerance" => row.tolerance,
            "weight" => row.weight,
            "normalized_distance" => row.normalized_distance,
            "weighted_distance" => row.weighted_distance,
            "within_tolerance" => row.within_tolerance,
        ))
    end

    return Dict{String, Any}(
        "seed" => seed,
        "warmup_months" => warmup_months,
        "score" => score_result.score,
        "weighted_rmse" => score_result.weighted_rmse,
        "pass_count" => score_result.pass_count,
        "total_metrics" => score_result.total_metrics,
        "observed_metrics" => Dict{String, Any}(k => v for (k, v) in observed),
        "metric_rows" => metric_rows,
    )
end

function write_reports(
    output_dir::String,
    candidates,
    best,
    top_k::Int,
    target_spec::AnchorTargetSpec,
    context::Dict{String, Any},
)
    ranking_json_path = joinpath(output_dir, "anchor_1986_ranking.json")
    ranking_txt_path = joinpath(output_dir, "anchor_1986_ranking.txt")

    top_count = min(top_k, length(candidates))
    top_candidates = candidates[1:top_count]

    ranking_payload = Dict(
        "schema_version" => "anchor-ranking-v1",
        "generated_at_utc" => Dates.format(Dates.now(Dates.UTC), dateformat"yyyy-mm-ddTHH:MM:SS") * "Z",
        "anchor_id" => target_spec.anchor_id,
        "context" => context,
        "best_seed" => best.seed,
        "best_checkpoint_path" => best.checkpoint_path,
        "top_k" => top_count,
        "top_candidates" => [
            Dict(
                "rank" => idx,
                "seed" => c.seed,
                "score" => c.score,
                "weighted_rmse" => c.weighted_rmse,
                "pass_count" => c.pass_count,
                "total_metrics" => c.total_metrics,
                "elapsed_seconds" => c.elapsed_seconds,
                "checkpoint_path" => c.checkpoint_path,
            ) for (idx, c) in enumerate(top_candidates)
        ],
        "all_candidates" => [
            Dict(
                "rank" => idx,
                "seed" => c.seed,
                "score" => c.score,
                "weighted_rmse" => c.weighted_rmse,
                "pass_count" => c.pass_count,
                "total_metrics" => c.total_metrics,
                "elapsed_seconds" => c.elapsed_seconds,
                "checkpoint_path" => c.checkpoint_path,
                "summary_path" => c.summary_path,
            ) for (idx, c) in enumerate(candidates)
        ],
    )

    open(ranking_json_path, "w") do io
        write(io, JSON3.write(ranking_payload))
    end

    open(ranking_txt_path, "w") do io
        println(io, "1986 Anchor Candidate Ranking")
        println(io, "Generated: $(Dates.now())")
        println(io, "Anchor: $(target_spec.anchor_id)")
        println(io, "Warmup months: $(context["warmup_months"])")
        println(io, "Households/Firms: $(context["n_households"]) / $(context["n_firms"])")
        println(io, "Seed range: $(context["base_seed"])..$(context["base_seed"] + context["n_runs"] - 1)")
        println(io, "=" ^ 120)
        @printf(io, "%6s | %5s | %11s | %10s | %8s | %9s | %s\n",
            "Rank", "Seed", "Score", "WRMSE", "Pass", "Elapsed", "Checkpoint")
        println(io, "-" ^ 120)
        for (idx, c) in enumerate(candidates)
            marker = idx <= top_count ? " <- TOP" : ""
            @printf(io, "%6d | %5d | %11.4f | %10.4f | %2d/%-5d | %8.1fs | %s%s\n",
                idx, c.seed, c.score, c.weighted_rmse, c.pass_count, c.total_metrics,
                c.elapsed_seconds, c.checkpoint_path, marker)
        end
        println(io, "-" ^ 120)
        println(io, "Selected default seed: $(best.seed)")
        println(io, "Default checkpoint: $(context["default_checkpoint_path"])")
    end

    return ranking_json_path, ranking_txt_path
end

function main()
    n_runs = parse(Int, get(ENV, "N_RUNS", "12"))
    base_seed = parse(Int, get(ENV, "BASE_SEED", "1"))
    top_k = parse(Int, get(ENV, "TOP_K", "3"))
    warmup_months = parse(Int, get(ENV, "WARMUP_MONTHS", "240"))
    verbose = parse_bool(get(ENV, "VERBOSE", "false"), false)

    n_households = resolve_households()
    n_firms = resolve_firms(n_households)

    target_file = abspath(get(ENV, "TARGET_FILE", default_anchor_target_path()))
    output_dir = abspath(get(ENV, "OUTPUT_DIR", DEFAULT_OUTPUT_DIR))
    mkpath(output_dir)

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
    target_spec = load_anchor_target(target_file)

    println("=" ^ 100)
    println("1986 Anchor Checkpoint Generator (Phase 4)")
    println("=" ^ 100)
    println("Anchor target: $target_file")
    println("Preset layer: $(isnothing(runtime.applied_preset) ? "none" : runtime.applied_preset)")
    println("Parameters file: $(isnothing(runtime.parameters_path) ? "none" : runtime.parameters_path)")
    println("Runs/Seeds: $n_runs (from $base_seed to $(base_seed + n_runs - 1))")
    println("Scale: $n_households households, $n_firms firms")
    println("Warmup months: $warmup_months")
    println("Top-K: $top_k")
    println("Output dir: $output_dir")
    println("=" ^ 100)

    candidates = NamedTuple[]

    for i in 1:n_runs
        seed = base_seed + i - 1
        @printf("[%2d/%2d] Seed %d ... ", i, n_runs, seed)
        t0 = time()

        economy, rng, params, last_metrics, anchor_snapshot = run_seed_anchor_candidate(
            seed;
            runtime = runtime,
            warmup_months = warmup_months,
            verbose = verbose,
        )

        observed = _metric_extractors(anchor_snapshot, params)
        score_result = score_anchor_candidate(target_spec, observed)

        checkpoint_summary = checkpoint_summary_dict(seed, score_result, observed, warmup_months)
        checkpoint_metadata = Dict{String, Any}(
            "seed" => seed,
            "n_households" => n_households,
            "n_firms" => n_firms,
            "warmup_months" => warmup_months,
            "anchor_target_file" => target_file,
            "parameters_file" => isnothing(runtime.parameters_path) ? "none" : runtime.parameters_path,
            "preset" => isnothing(runtime.applied_preset) ? "none" : runtime.applied_preset,
        )

        source_mode = warmup_months > 0 ? "warmup" : "scratch"
        checkpoint = create_anchor_checkpoint(
            economy = economy,
            rng = rng,
            params = params,
            last_metrics = last_metrics,
            anchor_id = target_spec.anchor_id,
            source_mode = source_mode,
            generator = "generate_1986_anchor_checkpoint.jl",
            summary = checkpoint_summary,
            metadata = checkpoint_metadata,
        )

        checkpoint_path = joinpath(output_dir, "anchor_1986_seed_$(seed).jls")
        save_anchor_checkpoint(checkpoint_path, checkpoint)

        summary_path = joinpath(output_dir, "anchor_1986_seed_$(seed)_summary.json")
        open(summary_path, "w") do io
            write(io, JSON3.write(checkpoint_summary))
        end

        elapsed = time() - t0
        @printf(
            "score=%8.4f | pass=%d/%d | unemp=%5.2f%% | debt/GDP=%6.1f%% | firms=%6.1f%% | %.1fs\n",
            score_result.score,
            score_result.pass_count,
            score_result.total_metrics,
            observed["unemployment_rate"] * 100,
            observed["debt_to_gdp"] * 100,
            observed["active_firm_ratio"] * 100,
            elapsed,
        )

        push!(candidates, (
            seed = seed,
            score = score_result.score,
            weighted_rmse = score_result.weighted_rmse,
            pass_count = score_result.pass_count,
            total_metrics = score_result.total_metrics,
            checkpoint_path = checkpoint_path,
            summary_path = summary_path,
            elapsed_seconds = elapsed,
        ))
    end

    isempty(candidates) && error("No candidates were generated.")

    ranked = sort(candidates; by = c -> (-c.pass_count, c.score, c.seed))
    best = ranked[1]

    output_default = joinpath(output_dir, "anchor_1986_default.jls")
    cp(best.checkpoint_path, output_default; force = true)

    canonical_default = default_anchor_checkpoint_path()
    mkpath(dirname(canonical_default))
    cp(best.checkpoint_path, canonical_default; force = true)

    context = Dict{String, Any}(
        "n_runs" => n_runs,
        "base_seed" => base_seed,
        "warmup_months" => warmup_months,
        "n_households" => n_households,
        "n_firms" => n_firms,
        "top_k" => top_k,
        "target_file" => target_file,
        "preset" => isnothing(runtime.applied_preset) ? "none" : runtime.applied_preset,
        "parameters_file" => isnothing(runtime.parameters_path) ? "none" : runtime.parameters_path,
        "default_checkpoint_path" => canonical_default,
        "output_default_checkpoint_path" => output_default,
    )

    ranking_json_path, ranking_txt_path = write_reports(
        output_dir,
        ranked,
        best,
        top_k,
        target_spec,
        context,
    )

    println("-" ^ 100)
    println("Selection complete.")
    println("Best seed: $(best.seed)")
    @printf("Best score: %.4f (%d/%d metrics within tolerance)\n", best.score, best.pass_count, best.total_metrics)
    println("Default checkpoint (output dir): $output_default")
    println("Default checkpoint (canonical):  $canonical_default")
    println("Ranking report (txt): $ranking_txt_path")
    println("Ranking report (json): $ranking_json_path")
    println("=" ^ 100)
end

main()
