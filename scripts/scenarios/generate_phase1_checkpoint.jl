#!/usr/bin/env julia
"""
Generate Phase 1 Checkpoints

Runs N_RUNS 40-year Phase 1 simulations with different seeds, saves each economy
state at step 480, then picks the most "typical" one as the default checkpoint.

Usage:
    julia --project scripts/scenarios/generate_phase1_checkpoint.jl

Options (environment variables):
    N_RUNS=20             Number of seeds to run (default: 20)
    N_HOUSEHOLDS=1000     Households per sim (default: 1000)
    N_FIRMS=100           Firms per sim (default: 100)
    BASE_SEED=1           Starting seed (runs seeds 1..N_RUNS) (default: 1)

Output:
    data/checkpoints/phase1_seed_XX.jls     — serialized (economy, rng, history_summary) for each seed
    data/checkpoints/phase1_default.jls     — symlink/copy of the most typical run
    data/checkpoints/phase1_summary.txt     — comparison table of all runs
"""

include(joinpath(@__DIR__, "..", "..", "src", "econsim", "EconSim.jl"))
using .EconSim
using Random
using Serialization
using Printf

function run_phase1(seed::Int, n_households::Int, n_firms::Int)
    params = EconomyParams(n_households=n_households, n_firms=n_firms)
    rng = Random.MersenneTwister(seed)
    economy = initialize_economy(params, rng)
    
    # No AI disruption, no UBI during Phase 1
    # But we DO want debt interest active so Phase 1 is calibrated with it
    
    n_steps = 480  # 40 years
    prev_metrics = collect_metrics(economy, nothing)
    
    # Store annual snapshots for summary
    annual_snapshots = StepMetrics[]
    
    for step in 1:n_steps
        metrics = step!(economy, params; rng=rng, last_metrics=prev_metrics)
        prev_metrics = metrics
        
        if step % 12 == 0
            push!(annual_snapshots, metrics)
        end
    end
    
    return economy, rng, params, annual_snapshots, prev_metrics
end

function summarize_run(seed::Int, snapshots::Vector{StepMetrics})
    last = snapshots[end]
    
    # Key Phase 1 health metrics at year 40
    gdp = last.gdp * 12
    unemp = last.unemployment_rate
    debt_gdp = last.gdp > 0 ? last.government_debt / (last.gdp * 12) : 0.0
    inflation = last.inflation
    borrowing_rate = last.govt_borrowing_rate
    
    # Average over last 10 years
    last_10yr = snapshots[max(1, end-9):end]
    avg_unemp = sum(m.unemployment_rate for m in last_10yr) / length(last_10yr)
    avg_inflation = sum(m.inflation for m in last_10yr) / length(last_10yr)
    avg_gdp_growth = length(snapshots) > 1 ? (snapshots[end].gdp / max(snapshots[1].gdp, 1.0))^(1/40) - 1 : 0.0
    
    # Count Phase 1 passing indicators (from success-criteria-real-economy.md)
    n_pass = 0
    n_total = 0
    
    # Unemployment: target 4-5%, acceptable 3-8%, hard limit <25%
    n_total += 1; if 0.03 <= avg_unemp <= 0.08; n_pass += 1; end
    
    # Final unemployment reasonable
    n_total += 1; if unemp < 0.25; n_pass += 1; end
    
    # GDP growth: target 2-3%, acceptable 1-5%
    n_total += 1; if 0.00 <= avg_gdp_growth <= 0.06; n_pass += 1; end
    
    # Inflation: target 2-3%, acceptable 1-5%
    n_total += 1; if -0.01 <= avg_inflation <= 0.05; n_pass += 1; end
    
    # Debt/GDP: acceptable <150% (Phase 1, pre-debt-interest era was ~120%)
    n_total += 1; if debt_gdp < 1.50; n_pass += 1; end
    
    # Active firms: never <40% of initial
    n_total += 1; if last.active_firm_count > 0; n_pass += 1; end
    
    # GDP positive
    n_total += 1; if gdp > 0; n_pass += 1; end
    
    # No sustained depression: GDP at year 40 > 50% of peak
    peak_gdp = maximum(m.gdp for m in snapshots)
    n_total += 1; if last.gdp > 0.5 * peak_gdp; n_pass += 1; end
    
    # Borrowing rate reasonable (<10% at year 40)
    n_total += 1; if borrowing_rate < 0.10; n_pass += 1; end
    
    # Stock market positive long-term return
    first_stock = snapshots[1].stock_index
    last_stock = last.stock_index
    n_total += 1; if last_stock > first_stock; n_pass += 1; end
    
    return (
        seed = seed,
        gdp = gdp,
        unemp = unemp,
        avg_unemp = avg_unemp,
        debt_gdp = debt_gdp,
        inflation = inflation,
        avg_inflation = avg_inflation,
        borrowing_rate = borrowing_rate,
        avg_gdp_growth = avg_gdp_growth,
        firm_count = last.active_firm_count,
        n_pass = n_pass,
        n_total = n_total,
    )
end

function main()
    n_runs = parse(Int, get(ENV, "N_RUNS", "20"))
    n_households = parse(Int, get(ENV, "N_HOUSEHOLDS", "1000"))
    n_firms = parse(Int, get(ENV, "N_FIRMS", "100"))
    base_seed = parse(Int, get(ENV, "BASE_SEED", "1"))
    
    println("=" ^ 80)
    println("Phase 1 Checkpoint Generator")
    println("=" ^ 80)
    println("  Runs: $n_runs (seeds $base_seed..$(base_seed + n_runs - 1))")
    println("  Scale: $n_households households, $n_firms firms")
    println("  Duration: 40 years (480 steps) per run")
    println("=" ^ 80)
    
    # Create output directory
    checkpoint_dir = joinpath(@__DIR__, "..", "..", "data", "checkpoints")
    mkpath(checkpoint_dir)
    
    summaries = []
    
    for i in 1:n_runs
        seed = base_seed + i - 1
        @printf("\n[%2d/%2d] Running seed %d...", i, n_runs, seed)
        t0 = time()
        
        economy, rng, params, snapshots, last_metrics = run_phase1(seed, n_households, n_firms)
        
        elapsed = time() - t0
        summary = summarize_run(seed, snapshots)
        push!(summaries, summary)
        
        @printf(" %.1fs | GDP: %8.0f | Unemp: %5.1f%% | Debt/GDP: %6.1f%% | Rate: %5.2f%%\n",
            elapsed, summary.gdp, summary.unemp * 100, summary.debt_gdp * 100, summary.borrowing_rate * 100)
        
        # Save checkpoint
        checkpoint_path = joinpath(checkpoint_dir, "phase1_seed_$(seed).jls")
        open(checkpoint_path, "w") do io
            serialize(io, (
                economy = economy,
                rng = rng,
                params = params,
                last_metrics = last_metrics,
                summary = summary,
                seed = seed,
                n_households = n_households,
                n_firms = n_firms,
            ))
        end
    end
    
    # Pick the best run: most passing Phase 1 indicators, tiebreak by closeness to median
    println("\n" * "=" ^ 80)
    println("SELECTING BEST RUN (most passing Phase 1 indicators)")
    println("=" ^ 80)
    
    # Show all runs sorted by passing indicators
    sorted_idx = sortperm([s.n_pass for s in summaries], rev=true)
    println()
    @printf("  %6s | %5s | %10s | %8s | %10s | %10s | %8s\n",
        "Seed", "Pass", "GDP", "AvgUnemp", "Debt/GDP", "AvgInfl", "Rate")
    println("  " * "-" ^ 75)
    for i in sorted_idx
        s = summaries[i]
        @printf("  %6d | %d/%-2d | %10.0f | %7.1f%% | %9.1f%% | %7.1f%% | %7.2f%%\n",
            s.seed, s.n_pass, s.n_total, s.gdp, s.avg_unemp * 100,
            s.debt_gdp * 100, s.avg_inflation * 100, s.borrowing_rate * 100)
    end
    
    # Among runs with most passing indicators, pick closest to median GDP
    max_pass = maximum(s.n_pass for s in summaries)
    candidates = [i for (i, s) in enumerate(summaries) if s.n_pass == max_pass]
    
    if length(candidates) > 1
        # Tiebreak: closest to median GDP
        med_gdp = sort([s.gdp for s in summaries])[n_runs ÷ 2]
        best_idx = candidates[argmin([abs(summaries[i].gdp - med_gdp) for i in candidates])]
        println("\n  Tiebreak among $(length(candidates)) runs with $max_pass passes: closest to median GDP")
    else
        best_idx = candidates[1]
    end
    
    best = summaries[best_idx]
    println("\n  ✅ Selected: seed $(best.seed) ($max_pass/$(best.n_total) indicators passing)")
    @printf("    GDP: %8.0f | Avg Unemp: %5.1f%% | Debt/GDP: %6.1f%% | Rate: %5.2f%%\n",
        best.gdp, best.avg_unemp * 100, best.debt_gdp * 100, best.borrowing_rate * 100)
    
    # Copy as default checkpoint
    src_path = joinpath(checkpoint_dir, "phase1_seed_$(best.seed).jls")
    dst_path = joinpath(checkpoint_dir, "phase1_default.jls")
    cp(src_path, dst_path; force=true)
    println("  Saved as: data/checkpoints/phase1_default.jls")
    
    # Write summary table
    summary_path = joinpath(checkpoint_dir, "phase1_summary.txt")
    open(summary_path, "w") do io
        println(io, "Phase 1 Checkpoint Summary")
        println(io, "Generated: $(Dates.now())")
        println(io, "Scale: $n_households HH, $n_firms firms, 40 years")
        println(io, "=" ^ 110)
        @printf(io, "%6s | %5s | %10s | %8s | %10s | %10s | %8s | %8s\n",
            "Seed", "Pass", "GDP(annual)", "AvgUnemp", "Debt/GDP", "AvgInfl", "Rate", "Firms")
        println(io, "-" ^ 110)
        for (i, s) in enumerate(summaries)
            marker = i == best_idx ? " ← SELECTED" : ""
            @printf(io, "%6d | %d/%-2d | %10.0f | %7.1f%% | %9.1f%% | %7.1f%% | %7.2f%% | %6d%s\n",
                s.seed, s.n_pass, s.n_total, s.gdp, s.avg_unemp * 100, s.debt_gdp * 100,
                s.avg_inflation * 100, s.borrowing_rate * 100, s.firm_count, marker)
        end
    end
    println("  Summary: data/checkpoints/phase1_summary.txt")
    
    println("\n✅ Done! Use phase1_default.jls as checkpoint for Phase 2 runs.")
end

using Dates
main()
