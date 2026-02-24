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
            explicit_overrides = Dict(
                "fiscal_labor_stabilizer" => Dict(
                    "debt_revenue_start" => 1.5,
                    "debt_revenue_full" => 1.5,
                ),
            ),
        )

        @test_throws ArgumentError resolve_runtime_parameter_set(
            use_parameters_file = false,
            explicit_overrides = Dict(
                "fiscal_labor_stabilizer" => Dict(
                    "debt_revenue_relief_u3_start" => 0.10,
                    "debt_revenue_relief_u3_full" => 0.08,
                ),
            ),
        )

        @test_throws ArgumentError resolve_runtime_parameter_set(
            use_parameters_file = false,
            explicit_overrides = Dict(
                "fiscal_labor_stabilizer" => Dict(
                    "debt_revenue_relief_floor" => 1.10,
                ),
            ),
        )

        @test_throws ArgumentError resolve_runtime_parameter_set(
            use_parameters_file = false,
            explicit_overrides = Dict(
                "fiscal_labor_stabilizer" => Dict(
                    "debt_primary_balance_start" => 1.4,
                    "debt_primary_balance_full" => 1.2,
                ),
            ),
        )

        @test_throws ArgumentError resolve_runtime_parameter_set(
            use_parameters_file = false,
            explicit_overrides = Dict(
                "fiscal_labor_stabilizer" => Dict(
                    "debt_primary_balance_u3_relief_start" => 0.10,
                    "debt_primary_balance_u3_relief_full" => 0.09,
                ),
            ),
        )

        @test_throws ArgumentError resolve_runtime_parameter_set(
            use_parameters_file = false,
            explicit_overrides = Dict(
                "fiscal_labor_stabilizer" => Dict(
                    "debt_primary_balance_u3_relief_floor" => 1.20,
                ),
            ),
        )
        @test_throws ArgumentError resolve_runtime_parameter_set(
            use_parameters_file = false,
            explicit_overrides = Dict(
                "fiscal_labor_stabilizer" => Dict(
                    "debt_stock_levy_start" => 1.8,
                    "debt_stock_levy_full" => 1.6,
                ),
            ),
        )
        @test_throws ArgumentError resolve_runtime_parameter_set(
            use_parameters_file = false,
            explicit_overrides = Dict(
                "fiscal_labor_stabilizer" => Dict(
                    "debt_stock_levy_u3_relief_start" => 0.10,
                    "debt_stock_levy_u3_relief_full" => 0.09,
                ),
            ),
        )
        @test_throws ArgumentError resolve_runtime_parameter_set(
            use_parameters_file = false,
            explicit_overrides = Dict(
                "fiscal_labor_stabilizer" => Dict(
                    "debt_stock_levy_u3_relief_floor" => 1.05,
                ),
            ),
        )
        @test_throws ArgumentError resolve_runtime_parameter_set(
            use_parameters_file = false,
            explicit_overrides = Dict(
                "fiscal_labor_stabilizer" => Dict(
                    "debt_surplus_target_start" => 1.7,
                    "debt_surplus_target_full" => 1.5,
                ),
            ),
        )
        @test_throws ArgumentError resolve_runtime_parameter_set(
            use_parameters_file = false,
            explicit_overrides = Dict(
                "fiscal_labor_stabilizer" => Dict(
                    "debt_surplus_target_u3_relief_start" => 0.10,
                    "debt_surplus_target_u3_relief_full" => 0.09,
                ),
            ),
        )
        @test_throws ArgumentError resolve_runtime_parameter_set(
            use_parameters_file = false,
            explicit_overrides = Dict(
                "fiscal_labor_stabilizer" => Dict(
                    "debt_surplus_target_u3_relief_floor" => 1.10,
                ),
            ),
        )

        @test_throws ArgumentError resolve_runtime_parameter_set(
            use_parameters_file = false,
            explicit_overrides = Dict("economy" => Dict("base_markup" => NaN)),
        )

        @test_throws ArgumentError resolve_runtime_parameter_set(
            use_parameters_file = false,
            explicit_overrides = Dict(
                "investment" => Dict("investment_principal_repayment_rate" => 1.2),
            ),
        )

        @test_throws ArgumentError resolve_runtime_parameter_set(
            use_parameters_file = false,
            explicit_overrides = Dict(
                "firm_debt" => Dict("working_capital_principal_repayment_multiplier" => -0.1),
            ),
        )

        segmented_credit = resolve_runtime_parameter_set(
            use_parameters_file = false,
            explicit_overrides = Dict(
                "investment" => Dict("investment_principal_repayment_rate" => 0.004),
                "firm_debt" => Dict("working_capital_principal_repayment_multiplier" => 0.70),
            ),
        )
        @test segmented_credit.step_kwargs.investment_params.investment_principal_repayment_rate == 0.004
        @test segmented_credit.step_kwargs.firm_debt_params.working_capital_principal_repayment_multiplier == 0.70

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

        fiscal_nested = resolve_runtime_parameter_set(
            use_parameters_file = false,
            explicit_overrides = Dict(
                "fiscal_labor_stabilizer" => Dict(
                    "debt_revenue_start" => 0.95,
                    "debt_revenue_full" => 1.80,
                    "debt_revenue_max_surtax" => 0.30,
                    "debt_revenue_relief_floor" => 0.25,
                    "debt_primary_balance_start" => 1.05,
                    "debt_primary_balance_full" => 1.70,
                    "debt_primary_balance_max_cut" => 0.20,
                    "debt_stock_levy_start" => 1.20,
                    "debt_stock_levy_full" => 2.10,
                    "debt_stock_levy_max_rate" => 0.012,
                    "debt_surplus_target_start" => 1.10,
                    "debt_surplus_target_full" => 1.95,
                    "debt_surplus_target_max_annual_gdp_share" => 0.03,
                ),
            ),
        )
        @test fiscal_nested.step_kwargs.fiscal_labor_stabilizer_params.debt_revenue_start == 0.95
        @test fiscal_nested.step_kwargs.fiscal_labor_stabilizer_params.debt_revenue_full == 1.80
        @test fiscal_nested.step_kwargs.fiscal_labor_stabilizer_params.debt_revenue_max_surtax == 0.30
        @test fiscal_nested.step_kwargs.fiscal_labor_stabilizer_params.debt_revenue_relief_floor == 0.25
        @test fiscal_nested.step_kwargs.fiscal_labor_stabilizer_params.debt_primary_balance_start == 1.05
        @test fiscal_nested.step_kwargs.fiscal_labor_stabilizer_params.debt_primary_balance_full == 1.70
        @test fiscal_nested.step_kwargs.fiscal_labor_stabilizer_params.debt_primary_balance_max_cut == 0.20
        @test fiscal_nested.step_kwargs.fiscal_labor_stabilizer_params.debt_stock_levy_start == 1.20
        @test fiscal_nested.step_kwargs.fiscal_labor_stabilizer_params.debt_stock_levy_full == 2.10
        @test fiscal_nested.step_kwargs.fiscal_labor_stabilizer_params.debt_stock_levy_max_rate == 0.012
        @test fiscal_nested.step_kwargs.fiscal_labor_stabilizer_params.debt_surplus_target_start == 1.10
        @test fiscal_nested.step_kwargs.fiscal_labor_stabilizer_params.debt_surplus_target_full == 1.95
        @test fiscal_nested.step_kwargs.fiscal_labor_stabilizer_params.debt_surplus_target_max_annual_gdp_share == 0.03
    end
end
