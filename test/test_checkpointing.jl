using Test
using Random
using Serialization

include(joinpath(@__DIR__, "..", "src", "econsim", "EconSim.jl"))
using .EconSim

@testset "Anchor target contract loading" begin
    spec = load_anchor_target()
    @test spec.schema_version == "anchor-target-v1"
    @test spec.anchor_id == "1986_month_1"
    @test haskey(spec.metrics, "unemployment_rate")
    @test haskey(spec.metrics, "inflation")
    @test haskey(spec.metrics, "debt_to_gdp")
    @test haskey(spec.metrics, "avg_wage")
    @test haskey(spec.metrics, "avg_price")
    @test haskey(spec.metrics, "active_firm_ratio")
    @test haskey(spec.metrics, "home_price_to_income")
    @test haskey(spec.metrics, "stock_pe_ratio")
end

@testset "Anchor target contract rejects missing required metrics" begin
    mktempdir() do tmp
        path = joinpath(tmp, "bad_anchor.yaml")
        write(path, """
        schema_version: "anchor-target-v1"
        anchor_id: "1986_month_1"
        reference_date: "1986-01-01"
        metrics:
          unemployment_rate:
            target: 0.07
            tolerance: 0.01
        """)
        @test_throws ArgumentError load_anchor_target(path)
    end
end

@testset "Anchor checkpoint v1 roundtrip" begin
    params = EconomyParams(n_households = 300, n_firms = 30)
    rng = Random.MersenneTwister(123)
    economy = initialize_economy(params, rng)
    last_metrics = collect_metrics(economy, nothing)

    checkpoint = create_anchor_checkpoint(
        economy = economy,
        rng = rng,
        params = params,
        last_metrics = last_metrics,
        anchor_id = "1986_month_1",
        source_mode = "warmup",
        generator = "test_checkpointing",
        summary = Dict("score" => 1.23, "distance" => 0.42),
        metadata = Dict("seed" => 123),
    )

    mktempdir() do tmp
        path = joinpath(tmp, "anchor_checkpoint_v1.jls")
        save_anchor_checkpoint(path, checkpoint)

        loaded = load_anchor_checkpoint(path; allow_legacy = false)
        @test loaded isa AnchorCheckpointV1
        @test loaded.schema_version == "anchor-checkpoint-v1"
        @test loaded.anchor_id == checkpoint.anchor_id
        @test loaded.source_mode == "warmup"
        @test loaded.last_metrics.step == checkpoint.last_metrics.step
        @test loaded.summary["score"] == checkpoint.summary["score"]
        @test loaded.metadata["seed"] == checkpoint.metadata["seed"]
    end
end

@testset "Legacy checkpoint compatibility conversion" begin
    params = EconomyParams(n_households = 240, n_firms = 24)
    rng = Random.MersenneTwister(77)
    economy = initialize_economy(params, rng)
    last_metrics = collect_metrics(economy, nothing)

    legacy_checkpoint = (
        economy = economy,
        rng = rng,
        params = params,
        last_metrics = last_metrics,
        summary = (gdp = 123_000.0,),
        seed = 77,
        n_households = 240,
        n_firms = 24,
    )

    mktempdir() do tmp
        path = joinpath(tmp, "legacy_phase1_checkpoint.jls")
        open(path, "w") do io
            serialize(io, legacy_checkpoint)
        end

        loaded = load_anchor_checkpoint(path)
        @test loaded isa AnchorCheckpointV1
        @test loaded.source_mode == "legacy"
        @test loaded.generator == "legacy_phase1_checkpoint"
        @test loaded.metadata["legacy_format"] == true
        @test loaded.metadata["seed"] == 77
        @test loaded.summary["gdp"] == 123_000.0

        @test_throws ArgumentError load_anchor_checkpoint(path; allow_legacy = false)
    end
end

@testset "Runtime default checkpoint is loadable" begin
    checkpoint_path = default_runtime_checkpoint_path()
    @test isfile(checkpoint_path)

    checkpoint = load_anchor_checkpoint(checkpoint_path)
    @test checkpoint isa AnchorCheckpointV1
    @test checkpoint.schema_version == "anchor-checkpoint-v1"
    @test checkpoint.params.n_households > 0
    @test checkpoint.params.n_firms > 0
    @test checkpoint.last_metrics.step >= 0
end
