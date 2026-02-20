# Tests for realism registry schema validation.
# Run with: julia --project=. test/test_registry_schema.jl

using Test
using JSON3

include(joinpath(@__DIR__, "..", "scripts", "registry", "validate_registries.jl"))
using .RegistryValidator

const EXPECTED_SCHEMA_FILES = [
    "parameter_registry.schema.json",
    "rule_registry.schema.json",
    "entity_registry.schema.json",
    "flow_registry.schema.json",
    "invariant_registry.schema.json",
    "evidence_registry.schema.json",
]

function write_json(path::AbstractString, payload)
    write(path, JSON3.write(payload))
end

@testset "Registry Schema Validation" begin
    schema_dir = joinpath(@__DIR__, "..", "docs", "registry", "schemas")

    @test isdir(schema_dir)
    for file_name in EXPECTED_SCHEMA_FILES
        @test isfile(joinpath(schema_dir, file_name))
    end

    @testset "Valid fixtures pass all registries" begin
        mktempdir() do tmp
            tmp_schema_dir = joinpath(tmp, "schemas")
            tmp_data_dir = joinpath(tmp, "data")
            mkpath(tmp_schema_dir)
            mkpath(tmp_data_dir)

            for file_name in EXPECTED_SCHEMA_FILES
                cp(joinpath(schema_dir, file_name), joinpath(tmp_schema_dir, file_name); force = true)
            end

            write_json(joinpath(tmp_data_dir, "parameters.json"), [
                Dict(
                    "id" => "param.economy.base_markup",
                    "runtime_group" => "economy",
                    "runtime_path" => "economy.base_markup",
                    "type" => "Float64",
                    "default_source" => "code_generated",
                    "units" => "ratio",
                    "scaling_class" => "dimensionless",
                    "plausible_min" => 0.0,
                    "plausible_max" => 1.0,
                    "owner" => "core-model",
                    "status" => "active",
                    "linked_rule_ids" => ["rule.goods_market.pricing"],
                    "linked_invariant_ids" => ["inv.accounting.non_negative_prices"],
                    "evidence_ids" => ["ev.prices.1986.cpi_proxy"],
                    "last_reviewed" => "2026-02-20",
                ),
            ])

            write_json(joinpath(tmp_data_dir, "rules.json"), [
                Dict(
                    "id" => "rule.goods_market.pricing",
                    "phase" => "Phase 3",
                    "function_path" => "src/econsim/markets/goods_market.jl::process_market_matching!",
                    "intent" => "Clears goods market using household demand and firm inventory.",
                    "inputs" => ["param.economy.base_markup", "state.firms.inventory"],
                    "outputs" => ["metric.avg_price", "state.firms.revenue"],
                    "touched_entities" => ["entity.private.firm"],
                    "touched_flows" => ["flow.household_to_firm.goods_payment"],
                    "expected_directions" => ["param.economy.base_markup -> metric.avg_price (+)"],
                    "failure_modes" => ["Price feedback oscillation under severe shortages."],
                    "owner" => "core-model",
                ),
            ])

            write_json(joinpath(tmp_data_dir, "entities.json"), [
                Dict(
                    "id" => "entity.private.firm",
                    "class" => "firm",
                    "state_struct_paths" => ["src/econsim/types/firm.jl::Firm"],
                    "stocks" => ["cash", "inventory", "capital_stock"],
                    "allowed_inflows" => ["flow.household_to_firm.goods_payment"],
                    "allowed_outflows" => ["flow.firm_to_household.wage"],
                    "constraints" => ["stocks_non_negative"],
                    "objective" => "profit",
                    "notes" => "Private production entity used for schema fixture coverage.",
                ),
                Dict(
                    "id" => "entity.household.representative",
                    "class" => "household",
                    "state_struct_paths" => ["src/econsim/types/household.jl::Household"],
                    "stocks" => ["cash", "wealth"],
                    "allowed_inflows" => ["flow.firm_to_household.wage"],
                    "allowed_outflows" => ["flow.household_to_firm.goods_payment"],
                    "constraints" => ["cash_non_negative"],
                    "objective" => "utility",
                    "notes" => "Representative household fixture entity.",
                ),
            ])

            write_json(joinpath(tmp_data_dir, "flows.json"), [
                Dict(
                    "id" => "flow.household_to_firm.goods_payment",
                    "source_entity_id" => "entity.household.representative",
                    "sink_entity_id" => "entity.private.firm",
                    "phase" => "Phase 3",
                    "instrument" => "contract",
                    "formula_summary" => "Household consumption budgets are allocated across active firms.",
                    "function_path" => "src/econsim/markets/goods_market.jl::process_market_matching!",
                    "conservation_treatment" => "redistribution",
                    "gdp_treatment" => "included",
                    "linked_param_ids" => ["param.economy.base_markup"],
                    "linked_rule_ids" => ["rule.goods_market.pricing"],
                ),
                Dict(
                    "id" => "flow.firm_to_household.wage",
                    "source_entity_id" => "entity.private.firm",
                    "sink_entity_id" => "entity.household.representative",
                    "phase" => "Phase 2",
                    "instrument" => "wage",
                    "formula_summary" => "Firms pay wages based on employment contracts.",
                    "function_path" => "src/econsim/markets/labor_market.jl::process_firm_labor_decisions!",
                    "conservation_treatment" => "redistribution",
                    "gdp_treatment" => "included",
                    "linked_param_ids" => ["param.economy.base_markup"],
                    "linked_rule_ids" => ["rule.goods_market.pricing"],
                ),
            ])

            write_json(joinpath(tmp_data_dir, "invariants.json"), [
                Dict(
                    "id" => "inv.accounting.non_negative_prices",
                    "scope" => "step",
                    "severity" => "P1",
                    "expression_description" => "Average market price must remain non-negative.",
                    "test_path" => "test/test_simulation.jl::test_market_price_non_negative",
                    "tolerance" => 0.0,
                    "failure_message" => "Negative price detected.",
                    "linked_entity_ids" => ["entity.private.firm"],
                    "linked_flow_ids" => ["flow.household_to_firm.goods_payment"],
                    "linked_rule_ids" => ["rule.goods_market.pricing"],
                ),
            ])

            write_json(joinpath(tmp_data_dir, "evidence.json"), [
                Dict(
                    "id" => "ev.prices.1986.cpi_proxy",
                    "title" => "Consumer Price Index proxy for 1986 baseline",
                    "source_type" => "historical_series",
                    "geography" => "US",
                    "era_start" => 1986,
                    "era_end" => 1986,
                    "measurement_definition" => "Annual CPI-U level used as a baseline anchor proxy.",
                    "value_or_range" => "CPI-U index 109.6",
                    "confidence" => "medium",
                    "citation" => "U.S. Bureau of Labor Statistics CPI-U annual table.",
                    "mapped_param_ids" => ["param.economy.base_markup"],
                    "mapped_rule_ids" => ["rule.goods_market.pricing"],
                    "notes" => "Fixture evidence row for schema tests.",
                ),
            ])

            summary = validate_all_registries(
                schema_dir = tmp_schema_dir,
                data_dir = tmp_data_dir,
                strict_data = true,
            )

            @test summary.total_errors == 0
            @test summary.total_warnings == 0
        end
    end

    @testset "Invalid fixtures return actionable errors" begin
        schema_path = joinpath(schema_dir, "parameter_registry.schema.json")

        mktempdir() do tmp
            bad_data_path = joinpath(tmp, "bad_parameters.json")
            write_json(bad_data_path, [
                Dict(
                    "id" => "param.economy.base_markup",
                    "runtime_group" => "economy",
                    "runtime_path" => "economy.base_markup",
                    "type" => "Float64",
                    "default_source" => "code_generated",
                    "units" => "",
                    "scaling_class" => "dimensionless",
                    "plausible_min" => "low",
                    "plausible_max" => 1.0,
                    "owner" => "core-model",
                    "status" => "active",
                    "linked_rule_ids" => ["rule.goods_market.pricing"],
                    "linked_invariant_ids" => ["inv.accounting.non_negative_prices"],
                    "evidence_ids" => String[],
                    "last_reviewed" => "2026-02-20",
                ),
            ])

            report = validate_registry_file("parameter_registry", bad_data_path, schema_path)

            @test !isempty(report.errors)
            @test any(occursin("\$[1].plausible_min", err) for err in report.errors)
            @test any(occursin("\$[1].units", err) for err in report.errors)
            @test any(occursin("assumption_note", err) for err in report.errors)
        end
    end
end
