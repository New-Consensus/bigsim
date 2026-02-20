# 40-year baseline regression checks with checkpoint-start default.
#
# Verifies:
# 1) Year-1 remains close to the 1986 anchor contract after starting from the
#    baseline direct checkpoint.
# 2) Year-40 remains macro-stable (no collapse).

using Test
using Statistics
using Random

include(joinpath(@__DIR__, "..", "src", "econsim", "EconSim.jl"))
using .EconSim

const BASELINE_N_HOUSEHOLDS = 20_000
const BASELINE_N_FIRMS = 920
const BASELINE_STEPS = 480
const YEAR1_STEP = 12
const BASELINE_SEED = 42

function build_baseline_runtime()
    return resolve_runtime_parameter_set(
        preset = active_baseline_preset(),
        parameters_path = default_parameters_yaml_path(),
        explicit_overrides = Dict(
            "economy" => Dict(
                "n_households" => BASELINE_N_HOUSEHOLDS,
                "n_firms" => BASELINE_N_FIRMS,
            ),
        ),
    )
end

function run_baseline_history(runtime; init_mode::Symbol = :checkpoint)
    Random.seed!(BASELINE_SEED)

    if init_mode == :checkpoint
        history, _economy = run_simulation_with_economy(
            runtime.params,
            BASELINE_STEPS;
            init_mode = :checkpoint,
            checkpoint_path = default_runtime_checkpoint_path(),
            warmup_months = 0,
            runtime.step_kwargs...,
        )
    else
        history, _economy = run_simulation_with_economy(
            runtime.params,
            BASELINE_STEPS;
            init_mode = :scratch,
            seed = BASELINE_SEED,
            warmup_months = 0,
            runtime.step_kwargs...,
        )
    end

    return history
end

function anchor_observed_metrics(m::StepMetrics, params::EconomyParams)
    return Dict{String, Float64}(
        "unemployment_rate" => Float64(m.unemployment_rate),
        "inflation" => Float64(m.inflation),
        "debt_to_gdp" => m.gdp > 0 ? Float64(m.government_debt / (m.gdp * 12)) : Inf,
        "avg_wage" => Float64(m.avg_wage),
        "avg_price" => Float64(m.avg_price),
        "active_firm_ratio" => params.n_firms > 0 ? Float64(m.active_firm_count / params.n_firms) : 0.0,
        "home_price_to_income" => Float64(m.home_price_to_income),
        "stock_pe_ratio" => Float64(m.stock_pe_ratio),
        "homeownership_rate" => Float64(m.homeownership_rate),
    )
end

function score_anchor_closeness(spec::AnchorTargetSpec, observed::Dict{String, Float64})
    total_score = 0.0
    pass_count = 0
    rows = NamedTuple[]

    for metric_name in sort!(collect(keys(spec.metrics)))
        target = spec.metrics[metric_name]
        actual = get(observed, metric_name, Inf)
        finite = isfinite(actual)
        normalized_distance = finite ? abs(actual - target.target) / target.tolerance : Inf
        weighted_distance = finite ? target.weight * normalized_distance : Inf

        if !isfinite(weighted_distance)
            total_score = Inf
        elseif isfinite(total_score)
            total_score += weighted_distance
        end

        within_tolerance = finite && abs(actual - target.target) <= target.tolerance
        within_tolerance && (pass_count += 1)

        push!(rows, (
            metric = metric_name,
            normalized_distance = normalized_distance,
            within_tolerance = within_tolerance,
        ))
    end

    return (
        score = total_score,
        pass_count = pass_count,
        total_metrics = length(rows),
        rows = rows,
    )
end

@testset "Baseline 40-year Regression Bands" begin
    runtime = build_baseline_runtime()
    checkpoint_path = default_runtime_checkpoint_path()
    @test isfile(checkpoint_path)

    history = run_baseline_history(runtime; init_mode = :checkpoint)
    @test length(history) == BASELINE_STEPS

    @testset "Year-1 Anchor Closeness" begin
        spec = load_anchor_target()
        year1 = history[YEAR1_STEP]
        observed = anchor_observed_metrics(year1, runtime.params)
        score = score_anchor_closeness(spec, observed)

        normalized = Dict(row.metric => row.normalized_distance for row in score.rows)

        @test score.pass_count >= 5
        @test isfinite(score.score)
        @test score.score <= 25.0

        # Keep key Year-1 anchors close to contract tolerance bands.
        @test normalized["unemployment_rate"] <= 1.5
        @test normalized["inflation"] <= 2.0
        @test normalized["debt_to_gdp"] <= 3.5
        @test normalized["avg_wage"] <= 0.5
        @test normalized["active_firm_ratio"] <= 1.0
    end

    @testset "Year-40 Stability" begin
        final = history[end]
        debt_gdp = final.gdp > 0 ? final.government_debt / (final.gdp * 12) : Inf
        trailing_window = history[(end - 119):end]
        trailing_avg_unemp_u3 = mean(m.unemployment_rate_u3 for m in trailing_window)
        trailing_avg_unemp_u6 = mean(m.unemployment_rate_u6 for m in trailing_window)

        # Use official-style U3 for stability gating. The legacy unemployment_rate field is
        # U6-like (includes discouraged workers), which can remain elevated after a recession
        # due to labor-force reentry dynamics even when active joblessness has normalized.
        @test 0.02 <= final.unemployment_rate_u3 <= 0.20
        @test final.active_firm_count >= 150
        @test final.gdp > 1_000_000
        @test 0.0 <= debt_gdp <= 2.0
        @test abs(final.inflation) <= 0.08
        @test 0.02 <= trailing_avg_unemp_u3 <= 0.20
        @test trailing_avg_unemp_u6 <= 0.55
        @test 5.0 <= final.stock_pe_ratio <= 60.0
        @test 1.5 <= final.home_price_to_income <= 8.0
    end
end
