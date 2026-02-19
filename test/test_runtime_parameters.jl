# Tests for runtime parameter resolution workflow

using Test

include(joinpath(@__DIR__, "..", "src", "econsim", "EconSim.jl"))
using .EconSim

@testset "Runtime Parameter Resolution" begin
    @testset "Active preset registry and archived compatibility" begin
        @test list_presets() == ["real_us_economy"]

        @test_logs (:warn, r"archived") begin
            preset = load_preset("neolib_utopia")
            @test preset.name == "Neolib Utopia"
        end

        @test_logs (:warn, r"archived") begin
            preset = load_preset("homeowner_bailout")
            @test preset.name == "Homeowner Bailout"
        end
    end

    @testset "Merge precedence: defaults -> preset -> YAML -> explicit" begin
        mktempdir() do tmp
            yaml_path = joinpath(tmp, "parameters.yaml")
            write(yaml_path, """
economy:
  base_markup: 0.33
stock_market:
  speculation_momentum: 0.11
""")

            from_defaults = resolve_runtime_parameter_set(
                preset = "none",
                use_parameters_file = false,
            )
            @test from_defaults.step_kwargs.stock_market_params.speculation_momentum == 0.0

            from_preset = resolve_runtime_parameter_set(
                preset = "real_us_economy",
                use_parameters_file = false,
            )
            @test from_preset.step_kwargs.stock_market_params.speculation_momentum == 0.30

            from_yaml = resolve_runtime_parameter_set(
                preset = "real_us_economy",
                parameters_path = yaml_path,
            )
            @test from_yaml.params.base_markup == 0.33
            @test from_yaml.step_kwargs.stock_market_params.speculation_momentum == 0.11

            from_explicit = resolve_runtime_parameter_set(
                preset = "real_us_economy",
                parameters_path = yaml_path,
                explicit_overrides = Dict(
                    "economy" => Dict("base_markup" => 0.37),
                    "stock_market" => Dict("speculation_momentum" => 0.21),
                ),
            )
            @test from_explicit.params.base_markup == 0.37
            @test from_explicit.step_kwargs.stock_market_params.speculation_momentum == 0.21
        end
    end

    @testset "Override validation" begin
        @test_throws ArgumentError resolve_runtime_parameter_set(
            use_parameters_file = false,
            explicit_overrides = Dict("not_a_group" => Dict("x" => 1)),
        )

        @test_throws ArgumentError resolve_runtime_parameter_set(
            use_parameters_file = false,
            explicit_overrides = Dict("economy" => Dict("not_a_field" => 1)),
        )

        @test_throws ArgumentError resolve_runtime_parameter_set(
            use_parameters_file = false,
            explicit_overrides = Dict("economy" => Dict("n_households" => "many")),
        )

        @test_throws ArgumentError resolve_runtime_parameter_set(
            use_parameters_file = false,
            explicit_overrides = Dict("economy" => Dict("init_employment_rate" => 1.25)),
        )

        @test_throws ArgumentError resolve_runtime_parameter_set(
            use_parameters_file = false,
            explicit_overrides = Dict("stock_market" => Dict("crash_prob_base" => -0.1)),
        )

        @test_throws ArgumentError resolve_runtime_parameter_set(
            use_parameters_file = false,
            explicit_overrides = Dict("economy" => Dict("base_markup" => NaN)),
        )

        nested = resolve_runtime_parameter_set(
            use_parameters_file = false,
            explicit_overrides = Dict(
                "economy" => Dict(
                    "sector_params" => Dict(
                        "government_employment_share" => 0.20,
                        "private_employment_share" => 0.635,
                    ),
                ),
            ),
        )
        @test nested.params.sector_params.government_employment_share == 0.20
    end
end
