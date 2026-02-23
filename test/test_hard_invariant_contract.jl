# Tests for shared hard-invariant contract evaluator.
# Run with: julia --project=. test/test_hard_invariant_contract.jl

using Test
using Dates

include(joinpath(@__DIR__, "..", "scripts", "realism_scorecard", "hard_invariant_contract.jl"))
using .HardInvariantContract

struct MockMetrics
    unemployment_rate_u3::Float64
    labor_force_participation::Float64
    government_debt::Float64
    gdp::Float64
end

function _rows(values::Vector{MockMetrics})
    return [(date = Date(1986, 1, 1) + Month(i - 1), metrics = value) for (i, value) in enumerate(values)]
end

function test_hard_invariant_labor_state_possible()
    rows = _rows([MockMetrics(0.08, 0.62, 1.0, 1.0), MockMetrics(0.40, 0.62, 1.0, 1.0)])
    return evaluate_hard_invariant("inv.hard_invariant.labor_state_possible", rows)
end

function test_hard_invariant_participation_state_possible()
    rows = _rows([MockMetrics(0.08, 0.39, 1.0, 1.0), MockMetrics(0.08, 0.62, 1.0, 1.0)])
    return evaluate_hard_invariant("inv.hard_invariant.participation_state_possible", rows)
end

function test_hard_invariant_debt_explosion_absent()
    rows = _rows([MockMetrics(0.08, 0.62, 25.0, 1.0) for _ in 1:12])
    return evaluate_hard_invariant("inv.hard_invariant.debt_explosion_absent", rows)
end

@testset "Hard invariant contract evaluator" begin
    @test test_hard_invariant_labor_state_possible() == true
    @test test_hard_invariant_participation_state_possible() == true
    @test test_hard_invariant_debt_explosion_absent() == true

    supported = supported_hard_invariant_ids()
    @test "inv.hard_invariant.labor_state_possible" in supported
    @test "inv.hard_invariant.participation_state_possible" in supported
    @test "inv.hard_invariant.debt_explosion_absent" in supported
end

@testset "Hard invariant contract validation" begin
    good_conditions = load_seed_policy_hard_fail_conditions()
    @test isempty(validate_hard_invariant_contract(good_conditions))

    bad_conditions = Any[
        Dict{String, Any}(
            "id" => "unknown_hard_fail",
            "invariant_id" => "inv.hard_invariant.unknown",
            "label" => "Unknown mapping",
        ),
    ]
    bad_errors = validate_hard_invariant_contract(bad_conditions)
    @test !isempty(bad_errors)
    @test any(occursin("unsupported invariant", err) for err in bad_errors)
    @test any(occursin("non-registry invariant", err) for err in bad_errors)
end
