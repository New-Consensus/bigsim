# Reproducibility regression tests for seeded simulation paths.
# Run with: julia --project=. test/test_seed_reproducibility.jl

using Test

include(joinpath(@__DIR__, "..", "src", "econsim", "EconSim.jl"))
using .EconSim

function build_repro_runtime()
    resolve_runtime_parameter_set(
        preset = active_baseline_preset(),
        parameters_path = default_parameters_yaml_path(),
        explicit_overrides = Dict(
            "economy" => Dict(
                "n_households" => 1000,
                "n_firms" => 46,
            ),
            # Force entry activity so create_new_firm randomness is exercised.
            "firm_dynamics" => Dict(
                "entry_rate" => 0.20,
                "min_entry_credit" => 1.0,
                "min_unemployment_for_entry" => 0.0,
                "max_firms" => 300,
            ),
        ),
    )
end

function run_signature(runtime, seed::Int)
    history, _economy = run_simulation_with_economy(
        runtime.params,
        72;
        init_mode = :scratch,
        seed = seed,
        warmup_months = 0,
        runtime.step_kwargs...,
    )

    # Include both labor and firm-stock signatures to catch RNG drift in entry paths.
    return [
        (
            step = m.step,
            u3 = m.unemployment_rate_u3,
            lfpr = m.labor_force_participation,
            active_firms = m.active_firm_count,
            total_firm_debt = m.total_firm_debt,
            bank_loans = m.bank_loans,
        )
        for m in history
    ]
end

@testset "Seeded simulation reproducibility" begin
    runtime = build_repro_runtime()

    sig_a = run_signature(runtime, 789)
    sig_b = run_signature(runtime, 789)
    @test sig_a == sig_b

    sig_c = run_signature(runtime, 42)
    @test sig_c != sig_a
end
