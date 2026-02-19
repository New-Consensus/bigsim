#!/usr/bin/env julia
"""
Phase 2: UBI Scenario Runner

Can run two ways:
1. FROM CHECKPOINT (fast): Load a pre-computed Phase 1 economy state and run only Phase 2
2. FROM SCRATCH (slow): Run full 60-year simulation including Phase 1 warm-up

Usage:
    # Fast (from checkpoint):
    julia --project scripts/scenarios/phase2_ubi.jl

    # Slow (from scratch):
    INIT_MODE=scratch SEED=42 julia --project scripts/scenarios/phase2_ubi.jl

Options (environment variables):
    INIT_MODE=checkpoint  Init mode: checkpoint or scratch (default: checkpoint)
    CHECKPOINT_PATH=data/checkpoints/anchor_1986_default_adjusted.jls   Path to checkpoint
    YEARS=20              Phase 2 duration in years (default: 20, use 10 for quick testing)
    UBI_PCT=0.80          UBI as fraction of lowest working-class wage (default: 0.80)
    UBI_FUNDING=deficit   Funding mode: deficit, monetization, tax_increase (default: deficit)
    SEED=42               Random seed (only used for scratch mode)
    N_HOUSEHOLDS=1000     Households (only used for scratch mode)
    N_FIRMS=100           Firms (only used for scratch mode)
    VERBOSE=false         Print verbose output

Legacy aliases (still supported):
    FROM_SCRATCH=true/false
    CHECKPOINT=<path>
"""

include(joinpath(@__DIR__, "..", "..", "src", "econsim", "EconSim.jl"))
using .EconSim
using Random
using Printf

function metric_or_default(metrics::StepMetrics, field::Symbol, default::Float64 = 0.0)::Float64
    if hasproperty(metrics, field)
        value = getproperty(metrics, field)
        return value isa Real ? Float64(value) : default
    end
    return default
end

function metric_or_fallback(
    metrics::StepMetrics,
    primary::Symbol,
    fallback::Symbol;
    default::Float64 = 0.0,
)::Float64
    if hasproperty(metrics, primary)
        value = getproperty(metrics, primary)
        return value isa Real ? Float64(value) : default
    elseif hasproperty(metrics, fallback)
        value = getproperty(metrics, fallback)
        return value isa Real ? Float64(value) : default
    end
    return default
end

function load_checkpoint(path::String)
    println("📂 Loading checkpoint: $path")
    checkpoint = load_anchor_checkpoint(path)
    economy = checkpoint.economy
    rng = checkpoint.rng
    params = checkpoint.params
    prev_metrics = checkpoint.last_metrics

    n_households = length(economy.households)
    n_firms = length(economy.firms)
    println("  Anchor: $(checkpoint.anchor_id) | Source: $(checkpoint.source_mode) | $(n_households) HH | $(n_firms) firms")
    debt_gdp = prev_metrics.gdp > 0 ? prev_metrics.government_debt / (prev_metrics.gdp * 12) * 100 : 0.0
    borrowing_rate = metric_or_fallback(prev_metrics, :govt_borrowing_rate, :fed_funds_rate)
    @printf("  Checkpoint state: GDP=%8.0f | Unemp=%.1f%% | Debt/GDP=%.1f%% | Rate=%.2f%%\n",
        prev_metrics.gdp * 12, prev_metrics.unemployment_rate * 100, debt_gdp, borrowing_rate * 100)
    return economy, rng, params, prev_metrics
end

function resolve_init_mode()::Symbol
    raw_init_mode = strip(get(ENV, "INIT_MODE", ""))
    if !isempty(raw_init_mode)
        token = lowercase(raw_init_mode)
        if token == "scratch"
            return :scratch
        elseif token == "checkpoint"
            return :checkpoint
        end
        throw(ArgumentError("Invalid INIT_MODE='$raw_init_mode'. Use 'scratch' or 'checkpoint'."))
    end

    # Backward compatibility with legacy env var.
    from_scratch = lowercase(strip(get(ENV, "FROM_SCRATCH", "false"))) == "true"
    return from_scratch ? :scratch : :checkpoint
end

function resolve_checkpoint_path()::String
    raw = strip(get(ENV, "CHECKPOINT_PATH", ""))
    if isempty(raw)
        raw = strip(get(ENV, "CHECKPOINT", default_runtime_checkpoint_path()))
    end
    return abspath(raw)
end

function run_phase1_fresh(seed::Int, n_households::Int, n_firms::Int)
    println("🔄 Running Phase 1 from scratch (40 years)...")
    params = EconomyParams(n_households=n_households, n_firms=n_firms)
    rng = Random.MersenneTwister(seed)
    economy = initialize_economy(params, rng)

    prev_metrics = collect_metrics(economy, nothing)
    for step in 1:480
        metrics = step!(economy, params; rng=rng, last_metrics=prev_metrics)
        prev_metrics = metrics
        if step % 60 == 0
            yr = step ÷ 12
            @printf("  Year %2d | GDP: %8.0f | Unemp: %5.1f%% | Debt/GDP: %5.1f%%\n",
                yr, metrics.gdp * 12, metrics.unemployment_rate * 100,
                metrics.gdp > 0 ? metrics.government_debt / (metrics.gdp * 12) * 100 : 0.0)
        end
    end
    println("  ✓ Phase 1 complete")
    return economy, rng, params, prev_metrics
end

function run_phase2_ubi()
    # Parse options
    ubi_pct = parse(Float64, get(ENV, "UBI_PCT", "0.80"))
    ubi_funding = Symbol(get(ENV, "UBI_FUNDING", "deficit"))
    phase2_years = parse(Int, get(ENV, "YEARS", "20"))
    verbose = lowercase(get(ENV, "VERBOSE", "false")) == "true"
    init_mode = resolve_init_mode()
    checkpoint_path = resolve_checkpoint_path()

    println("=" ^ 80)
    println("CrashLab Phase 2: UBI Scenario")
    println("=" ^ 80)
    println("  UBI amount:     $(Int(ubi_pct * 100))% of lowest working-class wage")
    println("  UBI funding:    $ubi_funding")
    println("  UBI start:      Year 46 (step 541, 5 years after AI disruption)")
    println("  AI disruption:  Year 41 (step 481)")
    println("  Phase 2 years:  $phase2_years (steps 481-$(480 + phase2_years * 12))")
    println("  Init mode:      $init_mode")
    if init_mode == :checkpoint
        println("  Checkpoint:     $checkpoint_path")
    end
    println("=" ^ 80)

    # Load or generate Phase 1 state
    if init_mode == :scratch
        seed = parse(Int, get(ENV, "SEED", "42"))
        n_households = parse(Int, get(ENV, "N_HOUSEHOLDS", "1000"))
        n_firms = parse(Int, get(ENV, "N_FIRMS", "100"))
        economy, rng, params, prev_metrics = run_phase1_fresh(seed, n_households, n_firms)
    else
        if !isfile(checkpoint_path)
            println("❌ No checkpoint found at: $checkpoint_path")
            println("   Generate an anchor checkpoint first, or set INIT_MODE=scratch")
            return nothing, nothing
        end
        economy, rng, params, prev_metrics = load_checkpoint(checkpoint_path)
    end

    # Configure AI disruption (starts at step 481 = first step of Phase 2)
    economy.ai_disruption = AIDisruptionParams(
        enabled = true,
        start_step = 481,
        layoff_rate = 0.25,
        layoff_ramp_years = 5,
    )

    # Configure UBI (starts at step 541 = year 46)
    economy.government.ubi_enabled = true
    economy.government.ubi_start_step = 541
    economy.government.ubi_pct_of_lowest_wage = ubi_pct
    economy.government.ubi_funding_mode = ubi_funding

    # Enable Phase 2 mode — disable debt caps, allow extreme outcomes
    economy.government.phase2_mode = true

    # Phase 2: configurable duration
    phase2_steps = phase2_years * 12
    history = Vector{StepMetrics}(undef, phase2_steps)

    println("\n🔴 PHASE 2 BEGINS — AI disruption + policy response")
    println("-" ^ 80)

    ubi_started = false

    for i in 1:phase2_steps
        step = 480 + i  # Absolute step number

        metrics = step!(economy, params; rng=rng, last_metrics=prev_metrics)
        history[i] = metrics
        prev_metrics = metrics

        # Track UBI activation
        ubi_amount = metric_or_default(metrics, :ubi_amount_per_household)
        if step >= 541 && !ubi_started && ubi_amount > 0
            ubi_started = true
            println("💰 UBI ACTIVATED — \$$(round(ubi_amount, digits=2))/household/month")
        end

        # Annual summary
        if step % 12 == 0
            year = step ÷ 12
            m = metrics
            debt_gdp = m.gdp > 0 ? m.government_debt / (m.gdp * 12) * 100 : 0.0
            borrowing_rate = metric_or_fallback(m, :govt_borrowing_rate, :fed_funds_rate)
            ubi_amount = metric_or_default(m, :ubi_amount_per_household)
            ubi_total_cost = metric_or_default(m, :ubi_total_cost)
            phase = step <= 540 ? "P2a" : "P2b"

            @printf("Year %2d [%s] | GDP: %8.0f | Unemp: %5.1f%% | Infl: %5.1f%% | Debt/GDP: %6.1f%% | Rate: %5.2f%%",
                year, phase, m.gdp * 12, m.unemployment_rate * 100, m.inflation * 100,
                debt_gdp, borrowing_rate * 100)

            if ubi_amount > 0
                @printf(" | UBI: \$%.0f", ubi_amount)
            end
            if ubi_total_cost > 0
                @printf(" (cost: %.0f/mo)", ubi_total_cost)
            end
            println()

            if verbose
                debt_interest = metric_or_default(m, :govt_debt_interest)
                ubi_monetized_amount = metric_or_default(m, :ubi_monetized_amount)
                @printf("         Rev: %.0f | Spend: %.0f | Interest: %.0f | Monetized: %.0f\n",
                    m.government_revenue, m.government_spending, debt_interest, ubi_monetized_amount)
            end
        end
    end

    # Summary
    final_year = 40 + phase2_years
    println("\n" * "=" ^ 80)
    println("SIMULATION COMPLETE — Phase 2 Results (Years 41-$final_year)")
    println("=" ^ 80)

    m_start = history[1]                                    # Year 41 month 1
    m_pre_ubi = history[min(60, phase2_steps)]             # End of year 45 (or end if <5yr)
    m_end = history[phase2_steps]                           # Final step

    println("\n📊 KEY COMPARISONS:")
    println("-" ^ 80)
    @printf("  %-25s | %14s | %14s | %14s\n", "", "AI Start (Y41)", "Pre-UBI (Y45)", "Final (Y$final_year)")
    println("  " * "-" ^ 75)

    function fmt(label, getter; pct=false)
        v1, v2, v3 = getter(m_start), getter(m_pre_ubi), getter(m_end)
        if pct
            @printf("  %-25s | %13.1f%% | %13.1f%% | %13.1f%%\n", label, v1*100, v2*100, v3*100)
        else
            @printf("  %-25s | %14.0f | %14.0f | %14.0f\n", label, v1, v2, v3)
        end
    end

    fmt("GDP (annual)", m -> m.gdp * 12)
    fmt("Unemployment", m -> m.unemployment_rate, pct=true)
    fmt("Inflation", m -> m.inflation, pct=true)
    fmt("Debt/GDP", m -> m.gdp > 0 ? m.government_debt/(m.gdp*12) : 0, pct=true)
    fmt("Borrowing Rate", m -> metric_or_fallback(m, :govt_borrowing_rate, :fed_funds_rate), pct=true)
    fmt("Debt Interest/mo", m -> metric_or_default(m, :govt_debt_interest))
    fmt("Govt Revenue/mo", m -> m.government_revenue)
    fmt("Govt Spending/mo", m -> m.government_spending)
    fmt("UBI/household/mo", m -> metric_or_default(m, :ubi_amount_per_household))

    println("\n💰 UBI FISCAL SUMMARY:")
    ubi_cumulative_cost = metric_or_default(m_end, :ubi_cumulative_cost)
    ubi_amount_end = metric_or_default(m_end, :ubi_amount_per_household)
    ubi_total_cost_end = metric_or_default(m_end, :ubi_total_cost)
    println("  Total UBI spent:       \$$(round(Int, ubi_cumulative_cost))")
    println("  Final UBI/household:   \$$(round(ubi_amount_end, digits=2))/month")
    println("  Final monthly cost:    \$$(round(Int, ubi_total_cost_end))/month")
    println("  Funding mode:          $ubi_funding")
    if ubi_funding == :monetization
        println("  Total monetized:       \$$(round(Int, economy.government.ubi_cumulative_monetized))")
    end

    println("\n📈 PHASE 2 DYNAMICS:")
    peak_unemp = maximum(h.unemployment_rate for h in history)
    println("  Peak unemployment:     $(round(peak_unemp*100, digits=1))%")

    min_gdp = minimum(h.gdp for h in history)
    println("  Min GDP (annual):      $(round(Int, min_gdp * 12)) ($(round(min_gdp/m_start.gdp*100, digits=1))% of Y41)")

    peak_debt = maximum(h.gdp > 0 ? h.government_debt/(h.gdp*12) : 0 for h in history)
    println("  Peak Debt/GDP:         $(round(peak_debt*100, digits=1))%")

    peak_rate = maximum(metric_or_fallback(h, :govt_borrowing_rate, :fed_funds_rate) for h in history)
    println("  Peak borrowing rate:   $(round(peak_rate*100, digits=2))%")

    peak_infl = maximum(abs(h.inflation) for h in history)
    println("  Peak |inflation|:      $(round(peak_infl*100, digits=1))%")

    println("\n✅ Done!")
    return history, economy
end

run_phase2_ubi()
