# 40-year baseline regression checks across multiple seeds.
#
# This is the automated counterpart to scripts/scenarios/baseline_multi_seed_regression.jl.
# It verifies the active baseline + YAML workflow remains within target Year-40 bands.

using Test
using Statistics
using Random

include(joinpath(@__DIR__, "..", "src", "econsim", "EconSim.jl"))
using .EconSim

function run_final_metrics(seed::Int, runtime)
    # Some paths still consume global RNG; seed it for stable seeded regressions.
    Random.seed!(seed)
    history, _ = run_simulation_with_economy(
        runtime.params,
        480;
        seed = seed,
        warmup_months = 0,
        runtime.step_kwargs...,
    )
    return history[end]
end

@testset "Baseline 40-year Regression Bands" begin
    runtime = resolve_runtime_parameter_set(
        preset = active_baseline_preset(),
        parameters_path = default_parameters_yaml_path(),
        explicit_overrides = Dict(
            "economy" => Dict(
                "n_households" => 200,
                "n_firms" => 20,
            ),
        ),
    )

    seeds = [42, 123, 456]
    target_unemp_min = 0.04
    target_unemp_max = 0.08
    acceptable_unemp_min = 0.03
    acceptable_unemp_max = 0.15
    hard_unemp_max = 0.25

    min_target_pass_fraction = 0.80
    max_acceptable_outliers = 1
    max_hard_limit_violations = 0

    target_min_active_firms = 1

    finals = [run_final_metrics(seed, runtime) for seed in seeds]

    n_target = 0
    n_acceptable = 0
    n_hard_violation = 0

    for final in finals
        in_target = target_unemp_min <= final.unemployment_rate <= target_unemp_max
        in_acceptable = acceptable_unemp_min <= final.unemployment_rate <= acceptable_unemp_max
        hard_unemp_violation = final.unemployment_rate > hard_unemp_max

        firms_ok = final.active_firm_count >= target_min_active_firms
        gdp_ok = final.gdp > 0

        n_target += in_target ? 1 : 0
        n_acceptable += in_acceptable ? 1 : 0
        n_hard_violation += (hard_unemp_violation || !firms_ok || !gdp_ok) ? 1 : 0
    end

    n = length(finals)
    required_target_pass = min(n, max(1, floor(Int, min_target_pass_fraction * n)))
    required_acceptable_pass = max(0, n - max_acceptable_outliers)

    @test n_target >= required_target_pass
    @test n_acceptable >= required_acceptable_pass
    @test n_hard_violation <= max_hard_limit_violations

    # Keep one aggregate sanity check so noisy seeds don't hide broad drift.
    avg_unemp = mean(f.unemployment_rate for f in finals)
    @test acceptable_unemp_min <= avg_unemp <= acceptable_unemp_max
end
