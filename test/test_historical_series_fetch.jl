# Tests for historical source fetch quality and provider contract.
# Run with: julia --project=. test/test_historical_series_fetch.jl

using Dates
using Test

include(joinpath(@__DIR__, "..", "scripts", "realism_scorecard", "fetch_historical_series.jl"))
using .HistoricalSeriesFetcher

@testset "Census BDS parser" begin
    raw = """
    [["YEAR","ESTAB","NAICS","us"],["1986","5112726","00","1"],["1987","5224469","00","1"]]
    """
    obs = HistoricalSeriesFetcher._parse_census_metric_json(raw, "ESTAB")
    @test length(obs) == 2
    @test obs[1]["date"] == "1986-01-01"
    @test obs[1]["value"] == 5112726.0
end

@testset "Source quality freshness and history checks" begin
    defaults = Dict{String, Any}(
        "annual_max_staleness_days" => 100,
    )
    source = Dict{String, Any}(
        "frequency" => "annual",
        "min_history_start" => "1980-01-01",
    )
    observations = Dict{String, Any}[
        Dict("date" => "1985-01-01", "value" => 1.0),
        Dict("date" => "2023-01-01", "value" => 2.0),
    ]
    quality = HistoricalSeriesFetcher._build_quality_report(source, observations, defaults)
    violations = Set(String(v) for v in quality["violations"])
    @test "stale_series" in violations
    @test "insufficient_history" in violations
end
