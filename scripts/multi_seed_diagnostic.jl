#!/usr/bin/env julia
#=
Multi-Seed Diagnostic for CrashLab Economic Simulator
======================================================
Runs N seeds in a single Julia process using threads for parallelism.
Computes per-metric deviation scoring and cross-run aggregate statistics.

Usage:
  julia --threads=8 scripts/multi_seed_diagnostic.jl [N_SEEDS]
  
  N_SEEDS: number of seeds to run (default 10, uses predefined list)
=#

include(joinpath(@__DIR__, "..", "src", "econsim", "EconSim.jl"))
using .EconSim
using Statistics
using Dates

# ── Seed list ──────────────────────────────────────────────────────────
const DEFAULT_SEEDS = [42, 123, 456, 789, 1001, 2025, 3141, 4242, 5555, 9999]

n_seeds = length(ARGS) >= 1 ? parse(Int, ARGS[1]) : length(DEFAULT_SEEDS)
seeds = DEFAULT_SEEDS[1:min(n_seeds, length(DEFAULT_SEEDS))]
# If requested more than we have predefined, generate extras
if n_seeds > length(DEFAULT_SEEDS)
    for i in (length(DEFAULT_SEEDS)+1):n_seeds
        push!(seeds, 10000 + i * 7)
    end
end

function resolve_parameters_file()
    explicit_file = strip(get(ENV, "PARAMETERS_FILE", ""))
    if !isempty(explicit_file)
        return explicit_file
    end

    profile_name = strip(get(ENV, "PROFILE", ""))
    if !isempty(profile_name)
        return joinpath(@__DIR__, "..", "config", "parameter_profiles", "$(profile_name).yaml")
    end

    return default_parameters_yaml_path()
end

n_households = parse(Int, get(ENV, "N_HOUSEHOLDS", "20000"))
n_firms = parse(Int, get(ENV, "N_FIRMS", "920"))
n_steps = parse(Int, get(ENV, "N_STEPS", "720"))
warmup_months = parse(Int, get(ENV, "WARMUP_MONTHS", "240"))
parameters_file = resolve_parameters_file()

preset_env = String(strip(get(ENV, "PRESET", active_baseline_preset())))
preset_name = lowercase(preset_env) in ("", "none", "off", "false") ? nothing : preset_env
runtime = resolve_runtime_parameter_set(
    preset = preset_name,
    parameters_path = parameters_file,
    explicit_overrides = Dict(
        "economy" => Dict(
            "n_households" => n_households,
            "n_firms" => n_firms,
        ),
    ),
)

# ── Metric definitions ─────────────────────────────────────────────────
# Each metric: (name, category, lo, hi, is_pct, hard_lo, hard_hi)
struct MetricDef
    name::String
    category::String
    lo::Float64
    hi::Float64
    is_pct::Bool
    hard_lo::Union{Nothing,Float64}
    hard_hi::Union{Nothing,Float64}
end

struct MetricResult
    name::String
    category::String
    value::Float64
    lo::Float64
    hi::Float64
    is_pct::Bool
    in_range::Bool
    hard_fail::Bool
    deviation_pct::Float64  # 0 if in range, otherwise % distance from nearest boundary
end

function compute_deviation(val::Float64, lo::Float64, hi::Float64)::Float64
    if lo <= val <= hi
        return 0.0
    elseif val < lo
        return lo > 0 ? (lo - val) / lo * 100.0 : abs(lo - val) * 100.0
    else
        return hi > 0 ? (val - hi) / hi * 100.0 : abs(val - hi) * 100.0
    end
end

function evaluate_metric(name, category, val, lo, hi, is_pct; hard_lo=nothing, hard_hi=nothing)::MetricResult
    in_range = lo <= val <= hi
    hard_fail = false
    if hard_lo !== nothing && val < hard_lo; hard_fail = true; end
    if hard_hi !== nothing && val > hard_hi; hard_fail = true; end
    dev = compute_deviation(val, lo, hi)
    return MetricResult(name, category, val, lo, hi, is_pct, in_range, hard_fail, dev)
end

# ── Run single seed ────────────────────────────────────────────────────
function run_seed(seed::Int, runtime, n_steps::Int, warmup_months::Int)
    history, eco = run_simulation_with_economy(
        runtime.params,
        n_steps;
        seed = seed,
        warmup_months = warmup_months,
        runtime.step_kwargs...,
    )
    h = history
    n = length(h)
    
    # ── Compute all metrics (same as full_diagnostic.jl) ──
    results = MetricResult[]
    
    # MACRO
    gdp_base = mean([h[i].gdp for i in 48:72])
    gdp_cagr = (h[end].gdp / max(gdp_base, 1))^(1/35) - 1
    infl_annual = mean([m.inflation for m in h]) * 1200
    cons_rate = mean([m.consumption_rate for m in h])
    
    push!(results, evaluate_metric("GDP CAGR", "MACRO", gdp_cagr, 0.01, 0.04, true))
    push!(results, evaluate_metric("Inflation (annual)", "MACRO", infl_annual / 100, 0.01, 0.05, true))
    push!(results, evaluate_metric("Consumption rate", "MACRO", cons_rate, 0.85, 0.97, true))
    
    # LABOR
    unemp_avg = mean([m.unemployment_rate for m in h])
    unemp_peak = maximum([m.unemployment_rate for m in h])
    wage_start = mean([h[i].avg_wage for i in 1:12])
    wage_end = mean([h[i].avg_wage for i in (n-11):n])
    wage_cagr = wage_start > 0 ? (wage_end / wage_start)^(1/(n/12)) - 1 : 0.0
    price_start = mean([h[i].avg_price for i in 1:12])
    price_end = mean([h[i].avg_price for i in (n-11):n])
    real_wage_start = price_start > 0 ? wage_start / 1.0 : wage_start
    real_wage_end = price_start > 0 ? wage_end / (price_end / price_start) : wage_end
    real_wage_cagr = real_wage_start > 0 ? (real_wage_end / real_wage_start)^(1/(n/12)) - 1 : 0.0
    
    push!(results, evaluate_metric("Avg unemployment", "LABOR", unemp_avg, 0.03, 0.08, true; hard_hi=0.25))
    push!(results, evaluate_metric("Peak unemployment", "LABOR", unemp_peak, 0.0, 0.20, true; hard_hi=0.25))
    push!(results, evaluate_metric("Wage growth (annual)", "LABOR", wage_cagr, 0.01, 0.05, true))
    push!(results, evaluate_metric("Real wage growth (annual)", "LABOR", real_wage_cagr, 0.00, 0.03, true))
    
    # FIRMS
    margin = mean([m.avg_profit_margin for m in h])
    markup = mean([m.avg_markup for m in h])
    caputil = mean([m.avg_capacity_utilization for m in h])
    inv_mo = mean([m.inventory_months for m in h])
    firm_debt_gdp = mean([m.total_firm_debt / max(m.gdp * 12, 1) for m in h])
    
    push!(results, evaluate_metric("Avg margin", "FIRMS", margin, 0.05, 0.15, true))
    push!(results, evaluate_metric("Avg markup", "FIRMS", markup, 0.10, 0.30, true; hard_hi=0.40))
    push!(results, evaluate_metric("Capacity utilization", "FIRMS", caputil, 0.65, 0.85, true))
    push!(results, evaluate_metric("Inventory months", "FIRMS", inv_mo, 0.8, 2.5, false; hard_hi=6.0))
    push!(results, evaluate_metric("Firm debt / GDP", "FIRMS", firm_debt_gdp, 0.10, 0.80, true))
    
    # HOUSING
    homeown = mean([m.homeownership_rate for m in h])
    vacancy = mean([m.housing_vacancy for m in h])
    
    push!(results, evaluate_metric("Homeownership", "HOUSING", homeown, 0.60, 0.72, true))
    push!(results, evaluate_metric("Vacancy", "HOUSING", vacancy, 0.03, 0.10, true))
    
    # BANKING
    cap_ratio = mean([m.banking_avg_capital_ratio for m in h])
    credit = mean([m.banking_credit_multiplier for m in h])
    
    push!(results, evaluate_metric("Capital ratio", "BANKING", cap_ratio, 0.08, 0.14, true))
    push!(results, evaluate_metric("Credit multiplier", "BANKING", credit, 0.75, 1.0, true))
    
    # GOVERNMENT
    stock_crashes = count(i -> !h[max(1,i-1)].stock_is_crashing && h[i].stock_is_crashing, 2:n)
    housing_crashes = count(i -> !h[max(1,i-1)].home_is_crashing && h[i].home_is_crashing, 2:n)
    debt_gdp = h[end].government_debt / (h[end].gdp * 12)
    debt_gdp_limit = 1.00 + stock_crashes * 0.25 + housing_crashes * 0.15
    govt_spend_pct = mean([m.government_spending * 12 / max(m.gdp * 12, 1) for m in h])
    govt_rev_pct = mean([m.government_revenue * 12 / max(m.gdp * 12, 1) for m in h])
    
    push!(results, evaluate_metric("Debt/GDP (crash-adj)", "GOVERNMENT", debt_gdp, 0.0, debt_gdp_limit, true))
    push!(results, evaluate_metric("Govt spending / GDP", "GOVERNMENT", govt_spend_pct, 0.18, 0.30, true))
    push!(results, evaluate_metric("Govt revenue / GDP", "GOVERNMENT", govt_rev_pct, 0.15, 0.22, true))
    
    # FINANCIAL
    fed_rate = mean([m.fed_funds_rate for m in h])
    pe = mean([m.stock_pe_ratio for m in h])
    stock_cagr = h[1].stock_index > 0 ? (h[end].stock_index / h[1].stock_index)^(12/n) - 1 : 0.0
    
    push!(results, evaluate_metric("Avg Fed rate", "FINANCIAL", fed_rate, 0.0, 0.06, true))
    push!(results, evaluate_metric("Avg P/E ratio", "FINANCIAL", pe, 12.0, 25.0, false))
    push!(results, evaluate_metric("Stock index CAGR", "FINANCIAL", stock_cagr, 0.05, 0.12, true))
    
    # DYNAMICS (tracked but not scored the same way — we'll add them as metrics too)
    crisis_months = count(m -> m.fed_is_crisis_mode, h)
    crisis_pct = crisis_months / n
    
    push!(results, evaluate_metric("Stock crashes", "DYNAMICS", Float64(stock_crashes), 1.0, 4.0, false))
    push!(results, evaluate_metric("Housing crashes", "DYNAMICS", Float64(housing_crashes), 0.0, 2.0, false))
    push!(results, evaluate_metric("Crisis months %", "DYNAMICS", crisis_pct, 0.0, 0.50, true))
    
    return results
end

# ── Main execution ─────────────────────────────────────────────────────
println("=" ^ 70)
println("  MULTI-SEED DIAGNOSTIC — CrashLab Economic Simulator")
println("=" ^ 70)
println()
println("Preset layer: $(isnothing(runtime.applied_preset) ? "none" : runtime.applied_preset)")
println("Parameters file: $(isnothing(runtime.parameters_path) ? "none" : runtime.parameters_path)")
println("Households/Firms: $n_households / $n_firms")
println("Steps/Warmup: $n_steps / $warmup_months")
println("Seeds: $(length(seeds))  |  Threads: $(Threads.nthreads())  |  Seeds: $seeds")
println()

# Run all seeds with threading
all_results = Vector{Vector{MetricResult}}(undef, length(seeds))
elapsed = Vector{Float64}(undef, length(seeds))
errors = Vector{String}(undef, length(seeds))
fill!(errors, "")

t_total = time()

println("Running simulations...")
Threads.@threads for i in eachindex(seeds)
    t0 = time()
    try
        all_results[i] = run_seed(seeds[i], runtime, n_steps, warmup_months)
        elapsed[i] = time() - t0
        println("  ✅ Seed $(seeds[i]) completed in $(round(elapsed[i], digits=1))s (thread $(Threads.threadid()))")
    catch e
        elapsed[i] = time() - t0
        errors[i] = string(e)
        all_results[i] = MetricResult[]
        println("  ❌ Seed $(seeds[i]) FAILED in $(round(elapsed[i], digits=1))s: $(errors[i])")
    end
end

total_time = time() - t_total
println()
println("Total wall time: $(round(total_time, digits=1))s")
println()

# Filter to successful runs
valid_indices = findall(i -> !isempty(all_results[i]), 1:length(seeds))
valid_seeds = seeds[valid_indices]
valid_results = all_results[valid_indices]

if isempty(valid_results)
    println("❌ All runs failed! Cannot produce summary.")
    exit(1)
end

n_valid = length(valid_results)
metric_names = [r.name for r in valid_results[1]]
n_metrics = length(metric_names)

# ── Per-run summaries ──────────────────────────────────────────────────
println("=" ^ 70)
println("  PER-RUN SUMMARIES")
println("=" ^ 70)

per_run_data = []

for (idx, seed) in enumerate(valid_seeds)
    results = valid_results[idx]
    pass_count = count(r -> r.in_range, results)
    max_dev = maximum(r -> r.deviation_pct, results)
    hard_fails = count(r -> r.hard_fail, results)
    failing = filter(r -> !r.in_range, results)
    
    println()
    println("  Seed $seed: $(pass_count)/$(n_metrics) pass | max deviation $(round(max_dev, digits=1))% | $(hard_fails) hard fails")
    
    if !isempty(failing)
        sorted_fails = sort(failing, by=r -> -r.deviation_pct)
        for r in sorted_fails[1:min(5, length(sorted_fails))]
            v = r.is_pct ? "$(round(r.value * 100, digits=1))%" : "$(round(r.value, digits=2))"
            lo = r.is_pct ? "$(round(r.lo * 100, digits=1))%" : "$(round(r.lo, digits=1))"
            hi = r.is_pct ? "$(round(r.hi * 100, digits=1))%" : "$(round(r.hi, digits=1))"
            tag = r.hard_fail ? " 💥" : ""
            println("    ↳ $(rpad(r.name, 28)) $v  [$lo-$hi]  dev=$(round(r.deviation_pct, digits=1))%$tag")
        end
        if length(sorted_fails) > 5
            println("    ↳ ... and $(length(sorted_fails) - 5) more")
        end
    end
    
    push!(per_run_data, Dict(
        "seed" => seed,
        "pass_count" => pass_count,
        "total_metrics" => n_metrics,
        "max_deviation_pct" => round(max_dev, digits=2),
        "hard_fails" => hard_fails,
        "elapsed_s" => round(elapsed[valid_indices[idx]], digits=1),
        "metrics" => [Dict(
            "name" => r.name,
            "category" => r.category,
            "value" => round(r.value, digits=6),
            "lo" => r.lo,
            "hi" => r.hi,
            "in_range" => r.in_range,
            "hard_fail" => r.hard_fail,
            "deviation_pct" => round(r.deviation_pct, digits=2)
        ) for r in results]
    ))
end

# ── Cross-run aggregate ───────────────────────────────────────────────
println()
println("=" ^ 70)
println("  CROSS-RUN AGGREGATE ($(n_valid) seeds)")
println("=" ^ 70)
println()

pass_counts = [count(r -> r.in_range, res) for res in valid_results]
max_devs = [maximum(r -> r.deviation_pct, res) for res in valid_results]

println("  Pass counts: $(pass_counts)")
println("  Mean pass count:   $(round(mean(pass_counts), digits=1)) / $n_metrics")
println("  Median pass count: $(round(median(pass_counts), digits=1)) / $n_metrics")
println("  Min pass count:    $(minimum(pass_counts)) / $n_metrics")
println("  Max pass count:    $(maximum(pass_counts)) / $n_metrics")
println()

# Compute per-metric pass rates
metric_pass_rates = Dict{String, Float64}()
metric_deviations = Dict{String, Vector{Float64}}()
metric_values = Dict{String, Vector{Float64}}()

for name in metric_names
    passes = 0
    devs = Float64[]
    vals = Float64[]
    for res in valid_results
        m = first(filter(r -> r.name == name, res))
        if m.in_range; passes += 1; end
        push!(devs, m.deviation_pct)
        push!(vals, m.value)
    end
    metric_pass_rates[name] = passes / n_valid
    metric_deviations[name] = devs
    metric_values[name] = vals
end

# Classify metrics
robust_pass = sort(filter(n -> metric_pass_rates[n] == 1.0, metric_names))
always_fail = sort(filter(n -> metric_pass_rates[n] == 0.0, metric_names))
fragile = sort(filter(n -> 0.0 < metric_pass_rates[n] < 1.0, metric_names), by=n -> metric_pass_rates[n])

println("  ROBUST PASS ($(length(robust_pass))/$n_metrics — pass on ALL seeds):")
for name in robust_pass
    vals = metric_values[name]
    r = valid_results[1][findfirst(r -> r.name == name, valid_results[1])]
    v_mean = mean(vals)
    v_std = length(vals) > 1 ? std(vals) : 0.0
    if r.is_pct
        println("    ✅ $(rpad(name, 28)) mean=$(round(v_mean*100, digits=1))%  std=$(round(v_std*100, digits=2))%")
    else
        println("    ✅ $(rpad(name, 28)) mean=$(round(v_mean, digits=2))  std=$(round(v_std, digits=3))")
    end
end
println()

if !isempty(fragile)
    println("  FRAGILE ($(length(fragile))/$n_metrics — pass on SOME seeds):")
    for name in fragile
        rate = metric_pass_rates[name]
        devs = metric_deviations[name]
        vals = metric_values[name]
        r = valid_results[1][findfirst(r -> r.name == name, valid_results[1])]
        v_mean = mean(vals)
        if r.is_pct
            println("    ⚠️  $(rpad(name, 28)) pass=$(round(rate*100, digits=0))%  mean=$(round(v_mean*100, digits=1))%  max_dev=$(round(maximum(devs), digits=1))%")
        else
            println("    ⚠️  $(rpad(name, 28)) pass=$(round(rate*100, digits=0))%  mean=$(round(v_mean, digits=2))  max_dev=$(round(maximum(devs), digits=1))%")
        end
    end
    println()
end

if !isempty(always_fail)
    println("  ALWAYS FAIL ($(length(always_fail))/$n_metrics — fail on ALL seeds):")
    for name in always_fail
        devs = metric_deviations[name]
        vals = metric_values[name]
        r = valid_results[1][findfirst(r -> r.name == name, valid_results[1])]
        v_mean = mean(vals)
        if r.is_pct
            println("    🔴 $(rpad(name, 28)) mean=$(round(v_mean*100, digits=1))%  mean_dev=$(round(mean(devs), digits=1))%  max_dev=$(round(maximum(devs), digits=1))%")
        else
            println("    🔴 $(rpad(name, 28)) mean=$(round(v_mean, digits=2))  mean_dev=$(round(mean(devs), digits=1))%  max_dev=$(round(maximum(devs), digits=1))%")
        end
    end
    println()
end

# Max deviation distribution
println("  MAX DEVIATION DISTRIBUTION:")
println("    Mean:   $(round(mean(max_devs), digits=1))%")
println("    Median: $(round(median(max_devs), digits=1))%")
println("    Min:    $(round(minimum(max_devs), digits=1))%")
println("    Max:    $(round(maximum(max_devs), digits=1))%")
println()

# Overall health score
good_runs = count(i -> pass_counts[i] >= 20 && max_devs[i] < 10.0, 1:n_valid)
ok_runs = count(i -> pass_counts[i] >= 18 && max_devs[i] < 25.0, 1:n_valid)

println("  OVERALL HEALTH:")
println("    Good runs (≥20 pass, <10% max dev):  $good_runs / $n_valid")
println("    OK runs   (≥18 pass, <25% max dev):  $ok_runs / $n_valid")
println("    Robust metrics:  $(length(robust_pass)) / $n_metrics")
println("    Fragile metrics: $(length(fragile)) / $n_metrics")
println("    Failing metrics: $(length(always_fail)) / $n_metrics")

health_pct = round(mean(pass_counts) / n_metrics * 100, digits=1)
println()
println("    🏥 HEALTH SCORE: $(health_pct)% (mean pass rate across seeds)")
println()

# ── Write JSON ─────────────────────────────────────────────────────────
# Simple JSON serialization without external packages
function to_json(obj, indent=0)
    pad = "  " ^ indent
    pad1 = "  " ^ (indent + 1)
    if obj isa Dict
        pairs = []
        for (k, v) in obj
            push!(pairs, "$(pad1)$(to_json(string(k))): $(to_json(v, indent + 1))")
        end
        return "{\n$(join(pairs, ",\n"))\n$(pad)}"
    elseif obj isa Vector
        if isempty(obj)
            return "[]"
        end
        items = [to_json(v, indent + 1) for v in obj]
        # For simple values, inline
        if all(v -> !(v isa Dict || v isa Vector), obj) && sum(length, items) < 80
            return "[$(join(items, ", "))]"
        end
        return "[\n$(join(["$(pad1)$item" for item in items], ",\n"))\n$(pad)]"
    elseif obj isa String
        escaped = replace(replace(obj, "\\" => "\\\\"), "\"" => "\\\"")
        return "\"$escaped\""
    elseif obj isa Bool
        return obj ? "true" : "false"
    elseif obj isa Number
        return isnan(obj) || isinf(obj) ? "null" : string(obj)
    elseif obj === nothing
        return "null"
    else
        return to_json(string(obj))
    end
end

json_output = Dict(
    "timestamp" => string(Dates.now()),
    "n_seeds" => n_valid,
    "n_threads" => Threads.nthreads(),
    "total_wall_time_s" => round(total_time, digits=1),
    "seeds" => valid_seeds,
    "per_run" => per_run_data,
    "aggregate" => Dict(
        "mean_pass_count" => round(mean(pass_counts), digits=1),
        "median_pass_count" => round(median(pass_counts), digits=1),
        "min_pass_count" => minimum(pass_counts),
        "max_pass_count" => maximum(pass_counts),
        "total_metrics" => n_metrics,
        "robust_pass" => robust_pass,
        "fragile" => [Dict("name" => n, "pass_rate" => round(metric_pass_rates[n], digits=2)) for n in fragile],
        "always_fail" => always_fail,
        "max_deviation_distribution" => Dict(
            "mean" => round(mean(max_devs), digits=1),
            "median" => round(median(max_devs), digits=1),
            "min" => round(minimum(max_devs), digits=1),
            "max" => round(maximum(max_devs), digits=1)
        ),
        "health_score_pct" => health_pct,
        "good_runs" => good_runs,
        "ok_runs" => ok_runs
    )
)

json_path = joinpath(@__DIR__, "..", "multi-seed-results.json")
open(json_path, "w") do f
    write(f, to_json(json_output))
end
println("Results written to: $json_path")
println()
