# Tests for hard-invariant contract surface in scorecard snapshots.
# Run with: julia --project=. test/test_scorecard_snapshot_contract.jl

using Test

include(joinpath(@__DIR__, "..", "scripts", "realism_scorecard", "hard_invariant_contract.jl"))
using .HardInvariantContract

include(joinpath(@__DIR__, "..", "scripts", "realism_scorecard", "build_scorecard_snapshot.jl"))
using .ScorecardSnapshotBuilder

@testset "Scorecard snapshot hard-invariant surface" begin
    surface, validation_errors = ScorecardSnapshotBuilder._build_hard_invariant_surface()
    @test isempty(validation_errors)
    @test String(get(surface, "status", "")) == "not_evaluated_in_snapshot"
    @test Int(get(surface, "validation_error_count", -1)) == 0

    invariant_ids = Set(String(id) for id in get(surface, "invariant_ids", Any[]))
    @test invariant_ids == supported_hard_invariant_ids()

    rows = get(surface, "results", Any[])
    @test length(rows) == length(invariant_ids)

    row_ids = Set{String}()
    for row_raw in rows
        row_raw isa AbstractDict || continue
        row = Dict{String, Any}(string(k) => v for (k, v) in pairs(row_raw))
        push!(row_ids, String(get(row, "invariant_id", "")))
        @test String(get(row, "status", "")) == "not_evaluated_in_snapshot"
        @test get(row, "triggered", "non-null") === nothing
        @test get(row, "pass", "non-null") === nothing
    end
    @test row_ids == invariant_ids
end

@testset "Hard-invariant contract validation catches drift" begin
    bad_conditions = Any[
        Dict{String, Any}(
            "id" => "bad_condition",
            "invariant_id" => "inv.hard_invariant.unknown",
            "label" => "Bad mapping",
        ),
    ]
    errors = ScorecardSnapshotBuilder._validate_hard_invariant_contract(bad_conditions)
    @test !isempty(errors)
    @test any(occursin("unsupported invariant", err) for err in errors)
end
