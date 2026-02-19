#!/usr/bin/env julia
"""
Adjust 1986 Anchor Checkpoints (Phase 5)

Applies small, bounded macro-stock/level adjustments to top anchor candidates,
runs a short settle period, re-scores against the 1986 anchor contract, and
persists adjusted `AnchorCheckpointV1` artifacts.

Usage:
    julia --project=. scripts/scenarios/adjust_1986_anchor_checkpoint.jl

Environment variables:
    USE_RANKING=true                     Use ranking JSON from Phase 4
    RANKING_FILE=data/checkpoints/anchor_1986/anchor_1986_ranking.json
    TOP_K=3                              Number of ranked candidates to adjust
    CANDIDATES=<comma paths>             Explicit candidate paths (overrides ranking)
    CHECKPOINT=<path>                    Single candidate fallback path

    TARGET_FILE=config/anchors/anchor_1986.yaml
    OUTPUT_DIR=data/checkpoints/anchor_1986/adjusted
    SETTLE_MONTHS=12
    ADJUST_INTENSITIES=0.0,0.35,0.7,1.0

    MAX_DEBT_ADJUST_FRAC=0.20
    MAX_WAGE_ADJUST_FRAC=0.04
    MAX_PRICE_ADJUST_FRAC=0.05
    MAX_STOCK_PE_ADJUST_FRAC=0.10
    MAX_HOUSING_RATIO_ADJUST_FRAC=0.10
"""

include(joinpath(@__DIR__, "..", "..", "src", "econsim", "EconSim.jl"))
using .EconSim
using Dates
using JSON3
using Printf
using Random

const PROFILE_DIR = joinpath(@__DIR__, "..", "..", "config", "parameter_profiles")
const DEFAULT_RANKING_FILE = joinpath(@__DIR__, "..", "..", "data", "checkpoints", "anchor_1986", "anchor_1986_ranking.json")
const DEFAULT_OUTPUT_DIR = joinpath(@__DIR__, "..", "..", "data", "checkpoints", "anchor_1986", "adjusted")
const DEFAULT_ADJUSTED_CANONICAL = abspath(joinpath(@__DIR__, "..", "..", "data", "checkpoints", "anchor_1986_default_adjusted.jls"))

const PROFIT_HISTORY_REQUIRED_MAX = 12
const STOCK_HISTORY_REQUIRED_MIN = 12
const HOUSING_HISTORY_REQUIRED_MIN = 36

parse_bool(raw::String, default::Bool) = begin
    token = lowercase(strip(raw))
    token in ("1", "true", "yes", "on") && return true
    token in ("0", "false", "no", "off") && return false
    default
end

function parse_intensities(raw::String)
    values = Float64[]
    for chunk in split(raw, ",")
        token = strip(chunk)
        isempty(token) && continue
        push!(values, parse(Float64, token))
    end
    isempty(values) && push!(values, 0.0)
    if !(0.0 in values)
        pushfirst!(values, 0.0)
    end
    seen = Set{Float64}()
    deduped = Float64[]
    for v in values
        if !(v in seen)
            push!(deduped, v)
            push!(seen, v)
        end
    end
    return deduped
end

function parse_candidate_list(raw::String)
    paths = String[]
    for chunk in split(raw, ",")
        token = strip(chunk)
        isempty(token) && continue
        push!(paths, abspath(token))
    end
    return paths
end

function resolve_candidate_paths()
    explicit = strip(get(ENV, "CANDIDATES", ""))
    !isempty(explicit) && return parse_candidate_list(explicit)

    use_ranking = parse_bool(get(ENV, "USE_RANKING", "true"), true)
    ranking_file = abspath(get(ENV, "RANKING_FILE", DEFAULT_RANKING_FILE))
    top_k = parse(Int, get(ENV, "TOP_K", "3"))

    if use_ranking && isfile(ranking_file)
        payload = JSON3.read(read(ranking_file, String), Dict{String, Any})
        rows = get(payload, "top_candidates", Any[])
        if isempty(rows)
            rows = get(payload, "all_candidates", Any[])
        end

        candidates = String[]
        for row in rows[1:min(top_k, length(rows))]
            path = abspath(string(row["checkpoint_path"]))
            push!(candidates, path)
        end
        !isempty(candidates) && return candidates
    end

    fallback = abspath(get(ENV, "CHECKPOINT", default_anchor_checkpoint_path()))
    return [fallback]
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

function score_anchor_candidate(target_spec::AnchorTargetSpec, observed::Dict{String, Float64})
    rows = NamedTuple[]
    total_score = 0.0
    total_weight = 0.0
    pass_count = 0

    for metric_name in sort!(collect(keys(target_spec.metrics)))
        haskey(observed, metric_name) || throw(ArgumentError("Missing observed metric '$metric_name'."))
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

function resolve_runtime_for_checkpoint(checkpoint::AnchorCheckpointV1)
    md = checkpoint.metadata
    params_file_raw = get(md, "parameters_file", default_parameters_yaml_path())
    params_file = begin
        token = lowercase(strip(string(params_file_raw)))
        token in ("", "none", "off", "false") ? default_parameters_yaml_path() : abspath(string(params_file_raw))
    end

    preset_raw = get(md, "preset", active_baseline_preset())
    preset = begin
        token = lowercase(strip(string(preset_raw)))
        if token in ("", "none", "off", "false")
            nothing
        else
            available = Set{String}(list_presets())
            candidate = replace(replace(token, " " => "_"), "-" => "_")
            if candidate in available
                candidate
            elseif token in available
                token
            elseif active_baseline_preset() in available
                # Backward compatibility for checkpoints that stored display labels.
                active_baseline_preset()
            else
                token
            end
        end
    end

    return resolve_runtime_parameter_set(
        preset = preset,
        parameters_path = params_file,
        explicit_overrides = Dict(
            "economy" => Dict(
                "n_households" => checkpoint.params.n_households,
                "n_firms" => checkpoint.params.n_firms,
            ),
        ),
    )
end

function _scale_employed_wages!(economy::Economy, factor::Float64)
    for h in economy.households
        if h.wage > 0
            h.wage *= factor
            h.prior_wage *= factor
            h.previous_wage *= factor
        end
        if h.reservation_wage > 0
            h.reservation_wage *= factor
        end
    end
    for f in economy.firms
        f.wage_offer *= factor
        f.posted_wage *= factor
    end
end

function _scale_firm_prices!(economy::Economy, factor::Float64)
    for f in economy.firms
        if f.is_active
            f.price *= factor
        end
    end
end

function _adjust_stock_pe!(economy::Economy, new_pe::Float64)
    sm = economy.stock_market
    old_index = sm.price_index
    sm.pe_ratio = new_pe
    sm.total_market_cap = sm.total_earnings * sm.pe_ratio
    if sm.initial_market_cap > 0
        sm.price_index = max(1.0, sm.total_market_cap / sm.initial_market_cap * 100)
    end
    sm.last_index = sm.price_index
    if old_index > 0
        factor = sm.price_index / old_index
        sm.index_history = [v * factor for v in sm.index_history]
    end
end

function _adjust_housing_ratio!(economy::Economy, new_ratio::Float64)
    hm = economy.housing_market
    old_ratio = hm.price_to_income
    old_ratio <= 0 && return

    factor = new_ratio / old_ratio
    hm.price_to_income = new_ratio
    hm.median_home_value *= factor
    hm.price_index *= factor
    hm.last_index = hm.price_index
    hm.index_history = [v * factor for v in hm.index_history]
end

function apply_anchor_adjustments!(
    economy::Economy,
    params::EconomyParams,
    observed::Dict{String, Float64},
    target_spec::AnchorTargetSpec;
    intensity::Float64,
    max_debt_adjust_frac::Float64,
    max_wage_adjust_frac::Float64,
    max_price_adjust_frac::Float64,
    max_stock_pe_adjust_frac::Float64,
    max_housing_ratio_adjust_frac::Float64,
)
    actions = Dict{String, Any}()
    intensity <= 0 && return actions

    # Government debt stock nudge
    if haskey(target_spec.metrics, "debt_to_gdp")
        annual_gdp = max(observed["avg_wage"], 1.0)  # fallback guard, replaced below when possible
        if observed["debt_to_gdp"] < Inf
            # Prefer GDP from economy state, avoids relying on derived observed metrics.
            gdp_monthly = sum(h.consumption for h in economy.households; init = 0.0)
            annual_gdp = max(gdp_monthly * 12, 1.0)
            current_debt = economy.government.debt
            target_ratio = target_spec.metrics["debt_to_gdp"].target
            desired_debt = target_ratio * annual_gdp
            blended_debt = current_debt + intensity * 0.5 * (desired_debt - current_debt)
            max_delta = abs(current_debt) * max_debt_adjust_frac
            if max_delta < 1.0
                max_delta = max_debt_adjust_frac * annual_gdp
            end
            delta = clamp(blended_debt - current_debt, -max_delta, max_delta)
            economy.government.debt = max(0.0, current_debt + delta)

            actions["debt"] = Dict(
                "before" => current_debt,
                "after" => economy.government.debt,
                "target_ratio" => target_ratio,
                "annual_gdp_proxy" => annual_gdp,
            )
        end
    end

    # Wage level nudge
    if haskey(target_spec.metrics, "avg_wage") && observed["avg_wage"] > 0
        target_wage = target_spec.metrics["avg_wage"].target
        rel_gap = (target_wage - observed["avg_wage"]) / observed["avg_wage"]
        frac = clamp(intensity * 0.5 * rel_gap, -max_wage_adjust_frac, max_wage_adjust_frac)
        factor = 1.0 + frac
        _scale_employed_wages!(economy, factor)
        actions["wages"] = Dict(
            "before_avg_wage" => observed["avg_wage"],
            "target_avg_wage" => target_wage,
            "factor" => factor,
        )
    end

    # Price level nudge
    if haskey(target_spec.metrics, "avg_price") && observed["avg_price"] > 0
        target_price = target_spec.metrics["avg_price"].target
        rel_gap = (target_price - observed["avg_price"]) / observed["avg_price"]
        frac = clamp(intensity * 0.5 * rel_gap, -max_price_adjust_frac, max_price_adjust_frac)
        factor = 1.0 + frac
        _scale_firm_prices!(economy, factor)
        actions["prices"] = Dict(
            "before_avg_price" => observed["avg_price"],
            "target_avg_price" => target_price,
            "factor" => factor,
        )
    end

    # Stock valuation nudge
    if haskey(target_spec.metrics, "stock_pe_ratio")
        current_pe = economy.stock_market.pe_ratio
        if current_pe > 0
            target_pe = target_spec.metrics["stock_pe_ratio"].target
            rel_gap = (target_pe - current_pe) / current_pe
            frac = clamp(intensity * 0.5 * rel_gap, -max_stock_pe_adjust_frac, max_stock_pe_adjust_frac)
            new_pe = max(1.0, current_pe * (1.0 + frac))
            _adjust_stock_pe!(economy, new_pe)
            actions["stock_pe"] = Dict(
                "before" => current_pe,
                "after" => new_pe,
                "target" => target_pe,
            )
        end
    end

    # Housing valuation nudge
    if haskey(target_spec.metrics, "home_price_to_income")
        current_ratio = economy.housing_market.price_to_income
        if current_ratio > 0
            target_ratio = target_spec.metrics["home_price_to_income"].target
            rel_gap = (target_ratio - current_ratio) / current_ratio
            frac = clamp(intensity * 0.5 * rel_gap, -max_housing_ratio_adjust_frac, max_housing_ratio_adjust_frac)
            new_ratio = max(0.5, current_ratio * (1.0 + frac))
            _adjust_housing_ratio!(economy, new_ratio)
            actions["housing_ratio"] = Dict(
                "before" => current_ratio,
                "after" => new_ratio,
                "target" => target_ratio,
            )
        end
    end

    return actions
end

function run_settle_with_checks!(
    economy::Economy,
    params::EconomyParams,
    runtime_step_kwargs,
    rng::Random.AbstractRNG,
    settle_months::Int,
)
    last_metrics = collect_metrics(economy, nothing)
    prev_debt = economy.government.debt
    max_identity_gap = 0.0

    for _ in 1:settle_months
        metrics = step!(economy, params; runtime_step_kwargs..., rng = rng, last_metrics = last_metrics)
        actual_debt_change = economy.government.debt - prev_debt
        implied_debt_change = metrics.government_spending - metrics.government_revenue
        gap = abs(actual_debt_change - implied_debt_change)
        if isfinite(gap)
            max_identity_gap = max(max_identity_gap, gap)
        else
            max_identity_gap = Inf
        end
        prev_debt = economy.government.debt
        last_metrics = metrics
    end

    tolerance = max(1.0, abs(last_metrics.gdp) * 1e-6)
    return last_metrics, max_identity_gap, tolerance
end

function in_memory_manifest_ok(economy::Economy, last_metrics::StepMetrics)
    failures = String[]

    if !(last_metrics.step >= 0)
        push!(failures, "last_metrics.step")
    end
    if !(isfinite(last_metrics.avg_price) && last_metrics.avg_price > 0)
        push!(failures, "last_metrics.avg_price")
    end
    if !(isfinite(last_metrics.inflation))
        push!(failures, "last_metrics.inflation")
    end
    if !(isfinite(last_metrics.gdp) && last_metrics.gdp >= 0)
        push!(failures, "last_metrics.gdp")
    end

    firms = economy.firms
    if !all(length(f.sales_history) <= SALES_HISTORY_LENGTH for f in firms)
        push!(failures, "firms.sales_history.length")
    end
    if !all(length(f.profit_history) <= PROFIT_HISTORY_REQUIRED_MAX for f in firms)
        push!(failures, "firms.profit_history.length")
    end
    if !all(all(isfinite, f.sales_history) for f in firms)
        push!(failures, "firms.sales_history.values")
    end
    if !all(all(isfinite, f.profit_history) for f in firms)
        push!(failures, "firms.profit_history.values")
    end
    if !all(isfinite(f.expected_demand) for f in firms)
        push!(failures, "firms.expected_demand")
    end
    if !all(f.months_debt_distress >= 0 for f in firms)
        push!(failures, "firms.months_debt_distress")
    end

    sm = economy.stock_market
    if length(sm.index_history) < STOCK_HISTORY_REQUIRED_MIN || !all(isfinite, sm.index_history)
        push!(failures, "stock.index_history")
    end

    hm = economy.housing_market
    if length(hm.index_history) < HOUSING_HISTORY_REQUIRED_MIN || !all(isfinite, hm.index_history)
        push!(failures, "housing.index_history")
    end
    if !(hm.total_foreclosures >= 0)
        push!(failures, "housing.total_foreclosures")
    end

    return isempty(failures), failures
end

function _candidate_seed(path::String, checkpoint::AnchorCheckpointV1)
    if haskey(checkpoint.metadata, "seed")
        try
            return Int(checkpoint.metadata["seed"])
        catch
        end
    end
    m = match(r"seed_(\d+)", basename(path))
    if !isnothing(m)
        return parse(Int, m.captures[1])
    end
    return -1
end

function adjust_candidate(
    candidate_path::String,
    target_spec::AnchorTargetSpec;
    settle_months::Int,
    intensities::Vector{Float64},
    max_debt_adjust_frac::Float64,
    max_wage_adjust_frac::Float64,
    max_price_adjust_frac::Float64,
    max_stock_pe_adjust_frac::Float64,
    max_housing_ratio_adjust_frac::Float64,
)
    checkpoint = load_anchor_checkpoint(candidate_path)
    runtime = resolve_runtime_for_checkpoint(checkpoint)
    params = checkpoint.params
    seed = _candidate_seed(candidate_path, checkpoint)

    base_snapshot = collect_metrics(checkpoint.economy, checkpoint.last_metrics)
    base_observed = _metric_extractors(base_snapshot, params)
    base_score = score_anchor_candidate(target_spec, base_observed)

    variants = NamedTuple[]

    for intensity in intensities
        econ = deepcopy(checkpoint.economy)
        rng = deepcopy(checkpoint.rng)

        adjustment_actions = apply_anchor_adjustments!(
            econ,
            params,
            base_observed,
            target_spec;
            intensity = intensity,
            max_debt_adjust_frac = max_debt_adjust_frac,
            max_wage_adjust_frac = max_wage_adjust_frac,
            max_price_adjust_frac = max_price_adjust_frac,
            max_stock_pe_adjust_frac = max_stock_pe_adjust_frac,
            max_housing_ratio_adjust_frac = max_housing_ratio_adjust_frac,
        )

        settled_metrics, identity_gap, identity_tolerance = run_settle_with_checks!(
            econ,
            params,
            runtime.step_kwargs,
            rng,
            settle_months,
        )
        observed = _metric_extractors(settled_metrics, params)
        score = score_anchor_candidate(target_spec, observed)
        manifest_ok, manifest_failures = in_memory_manifest_ok(econ, settled_metrics)
        identity_ok = isfinite(identity_gap) && identity_gap <= identity_tolerance
        ok = manifest_ok && identity_ok && isfinite(score.score)

        push!(variants, (
            intensity = intensity,
            economy = econ,
            rng = rng,
            last_metrics = settled_metrics,
            observed = observed,
            score = score,
            actions = adjustment_actions,
            manifest_ok = manifest_ok,
            manifest_failures = manifest_failures,
            identity_ok = identity_ok,
            identity_gap = identity_gap,
            identity_tolerance = identity_tolerance,
            ok = ok,
        ))
    end

    valid_variants = [v for v in variants if v.ok]
    selected = if !isempty(valid_variants)
        sort(valid_variants; by = v -> (-v.score.pass_count, v.score.score, abs(v.intensity)))[1]
    else
        sort(variants; by = v -> (v.score.score, abs(v.intensity)))[1]
    end

    control = let controls = [v for v in variants if v.intensity == 0.0]
        isempty(controls) ? variants[1] : controls[1]
    end

    return (
        seed = seed,
        source_path = candidate_path,
        checkpoint = checkpoint,
        base_observed = base_observed,
        base_score = base_score,
        control = control,
        selected = selected,
        variants = variants,
    )
end

function variant_to_dict(v)
    return Dict(
        "intensity" => v.intensity,
        "score" => v.score.score,
        "weighted_rmse" => v.score.weighted_rmse,
        "pass_count" => v.score.pass_count,
        "total_metrics" => v.score.total_metrics,
        "manifest_ok" => v.manifest_ok,
        "manifest_failures" => v.manifest_failures,
        "identity_ok" => v.identity_ok,
        "identity_gap" => v.identity_gap,
        "identity_tolerance" => v.identity_tolerance,
        "actions" => v.actions,
        "observed" => Dict(k => val for (k, val) in v.observed),
    )
end

function write_adjustment_reports(output_dir::String, results, best, context::Dict{String, Any})
    ranking_txt = joinpath(output_dir, "anchor_1986_adjusted_ranking.txt")
    ranking_json = joinpath(output_dir, "anchor_1986_adjusted_ranking.json")

    payload = Dict(
        "schema_version" => "anchor-adjusted-ranking-v1",
        "generated_at_utc" => Dates.format(Dates.now(Dates.UTC), dateformat"yyyy-mm-ddTHH:MM:SS") * "Z",
        "context" => context,
        "best_seed" => best.seed,
        "best_checkpoint_path" => best.adjusted_path,
        "candidates" => [
            Dict(
                "rank" => idx,
                "seed" => r.seed,
                "source_path" => r.source_path,
                "adjusted_path" => r.adjusted_path,
                "selected_intensity" => r.selected_intensity,
                "base_score" => r.base_score,
                "control_score" => r.control_score,
                "selected_score" => r.selected_score,
                "selected_pass_count" => r.selected_pass_count,
                "total_metrics" => r.total_metrics,
                "improvement_vs_control" => r.improvement_vs_control,
                "manifest_ok" => r.manifest_ok,
                "identity_ok" => r.identity_ok,
            ) for (idx, r) in enumerate(results)
        ],
    )

    open(ranking_json, "w") do io
        write(io, JSON3.write(payload))
    end

    open(ranking_txt, "w") do io
        println(io, "1986 Anchor Adjustment Ranking")
        println(io, "Generated: $(Dates.now())")
        println(io, "Settle months: $(context["settle_months"])")
        println(io, "Intensities: $(join(context["intensities"], ", "))")
        println(io, "=" ^ 130)
        @printf(io, "%6s | %5s | %11s | %11s | %11s | %7s | %9s | %s\n",
            "Rank", "Seed", "Base", "Control", "Selected", "Pass", "Improved", "Adjusted")
        println(io, "-" ^ 130)
        for (idx, r) in enumerate(results)
            @printf(io, "%6d | %5d | %11.4f | %11.4f | %11.4f | %2d/%-4d | %8.4f | %s\n",
                idx,
                r.seed,
                r.base_score,
                r.control_score,
                r.selected_score,
                r.selected_pass_count,
                r.total_metrics,
                r.improvement_vs_control,
                r.adjusted_path,
            )
        end
        println(io, "-" ^ 130)
        println(io, "Selected adjusted default seed: $(best.seed)")
        println(io, "Adjusted default checkpoint: $(context["adjusted_default_path"])")
    end

    return ranking_txt, ranking_json
end

function main()
    candidate_paths = resolve_candidate_paths()
    target_file = abspath(get(ENV, "TARGET_FILE", default_anchor_target_path()))
    output_dir = abspath(get(ENV, "OUTPUT_DIR", DEFAULT_OUTPUT_DIR))
    settle_months = parse(Int, get(ENV, "SETTLE_MONTHS", "12"))
    intensities = parse_intensities(get(ENV, "ADJUST_INTENSITIES", "0.0,0.35,0.7,1.0"))

    max_debt_adjust_frac = parse(Float64, get(ENV, "MAX_DEBT_ADJUST_FRAC", "0.20"))
    max_wage_adjust_frac = parse(Float64, get(ENV, "MAX_WAGE_ADJUST_FRAC", "0.04"))
    max_price_adjust_frac = parse(Float64, get(ENV, "MAX_PRICE_ADJUST_FRAC", "0.05"))
    max_stock_pe_adjust_frac = parse(Float64, get(ENV, "MAX_STOCK_PE_ADJUST_FRAC", "0.10"))
    max_housing_ratio_adjust_frac = parse(Float64, get(ENV, "MAX_HOUSING_RATIO_ADJUST_FRAC", "0.10"))

    mkpath(output_dir)

    target_spec = load_anchor_target(target_file)

    println("=" ^ 110)
    println("1986 Anchor Adjustment Pass (Phase 5)")
    println("=" ^ 110)
    println("Target: $target_file")
    println("Candidates: $(length(candidate_paths))")
    println("Settle months: $settle_months")
    println("Intensities: $(join(intensities, ", "))")
    println("Output dir: $output_dir")
    println("=" ^ 110)

    adjusted_results = NamedTuple[]

    for (idx, candidate_path) in enumerate(candidate_paths)
        @printf("[%2d/%2d] Adjusting %s\n", idx, length(candidate_paths), candidate_path)
        if !isfile(candidate_path)
            println("  Skipping missing candidate: $candidate_path")
            continue
        end

        result = adjust_candidate(
            candidate_path,
            target_spec;
            settle_months = settle_months,
            intensities = intensities,
            max_debt_adjust_frac = max_debt_adjust_frac,
            max_wage_adjust_frac = max_wage_adjust_frac,
            max_price_adjust_frac = max_price_adjust_frac,
            max_stock_pe_adjust_frac = max_stock_pe_adjust_frac,
            max_housing_ratio_adjust_frac = max_housing_ratio_adjust_frac,
        )

        selected = result.selected
        metadata = Dict{String, Any}(
            "seed" => result.seed,
            "source_checkpoint_path" => result.source_path,
            "settle_months" => settle_months,
            "selected_intensity" => selected.intensity,
            "phase" => "phase5_adjustment",
        )

        summary = Dict{String, Any}(
            "base_score" => result.base_score.score,
            "base_weighted_rmse" => result.base_score.weighted_rmse,
            "base_pass_count" => result.base_score.pass_count,
            "base_total_metrics" => result.base_score.total_metrics,
            "control" => variant_to_dict(result.control),
            "selected" => variant_to_dict(result.selected),
            "variants" => [variant_to_dict(v) for v in result.variants],
        )

        adjusted_checkpoint = create_anchor_checkpoint(
            economy = selected.economy,
            rng = selected.rng,
            params = result.checkpoint.params,
            last_metrics = selected.last_metrics,
            anchor_id = target_spec.anchor_id,
            source_mode = "adjusted",
            generator = "adjust_1986_anchor_checkpoint.jl",
            summary = summary,
            metadata = metadata,
        )

        seed_label = result.seed >= 0 ? string(result.seed) : string(idx)
        adjusted_path = joinpath(output_dir, "anchor_1986_adjusted_seed_$(seed_label).jls")
        summary_path = joinpath(output_dir, "anchor_1986_adjusted_seed_$(seed_label)_summary.json")

        save_anchor_checkpoint(adjusted_path, adjusted_checkpoint)
        open(summary_path, "w") do io
            write(io, JSON3.write(summary))
        end

        improvement_vs_control = result.control.score.score - result.selected.score.score
        @printf(
            "  seed=%d | base=%.4f | control=%.4f | selected=%.4f | intensity=%.2f | pass=%d/%d | Δcontrol=%.4f\n",
            result.seed,
            result.base_score.score,
            result.control.score.score,
            result.selected.score.score,
            result.selected.intensity,
            result.selected.score.pass_count,
            result.selected.score.total_metrics,
            improvement_vs_control,
        )

        push!(adjusted_results, (
            seed = result.seed,
            source_path = result.source_path,
            adjusted_path = adjusted_path,
            summary_path = summary_path,
            selected_intensity = result.selected.intensity,
            base_score = result.base_score.score,
            control_score = result.control.score.score,
            selected_score = result.selected.score.score,
            selected_pass_count = result.selected.score.pass_count,
            total_metrics = result.selected.score.total_metrics,
            improvement_vs_control = improvement_vs_control,
            manifest_ok = result.selected.manifest_ok,
            identity_ok = result.selected.identity_ok,
        ))
    end

    isempty(adjusted_results) && error("No adjusted candidates were produced.")

    ranked = sort(adjusted_results; by = r -> (-r.selected_pass_count, r.selected_score, abs(r.selected_intensity), r.seed))
    best = ranked[1]

    adjusted_default_path = joinpath(output_dir, "anchor_1986_adjusted_default.jls")
    cp(best.adjusted_path, adjusted_default_path; force = true)
    cp(best.adjusted_path, DEFAULT_ADJUSTED_CANONICAL; force = true)

    context = Dict{String, Any}(
        "target_file" => target_file,
        "settle_months" => settle_months,
        "intensities" => intensities,
        "adjusted_default_path" => DEFAULT_ADJUSTED_CANONICAL,
        "output_default_path" => adjusted_default_path,
        "n_candidates" => length(adjusted_results),
    )

    ranking_txt, ranking_json = write_adjustment_reports(output_dir, ranked, best, context)

    println("-" ^ 110)
    println("Adjustment pass complete.")
    println("Adjusted default (output): $adjusted_default_path")
    println("Adjusted default (canonical): $DEFAULT_ADJUSTED_CANONICAL")
    println("Ranking report (txt): $ranking_txt")
    println("Ranking report (json): $ranking_json")
    println("=" ^ 110)
end

main()
