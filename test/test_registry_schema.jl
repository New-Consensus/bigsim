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

const EXPECTED_DATA_FILES = [
    "parameters.yaml",
    "rules.yaml",
    "entities.yaml",
    "flows.yaml",
    "invariants.yaml",
    "evidence.yaml",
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
                    "id" => "rule.backbone.banking_fixture",
                    "phase" => "Step 1-2b Banking",
                    "function_path" => "src/econsim/step_phases.jl::banking_phase!",
                    "intent" => "Fixture coverage for banking backbone phase.",
                    "inputs" => ["banking.*"],
                    "outputs" => ["metric.banking"],
                    "touched_entities" => String[],
                    "touched_flows" => String[],
                    "expected_directions" => ["banking controls -> bank outcomes"],
                    "failure_modes" => ["Fixture failure mode."],
                    "owner" => "core-model",
                ),
                Dict(
                    "id" => "rule.backbone.production_fixture",
                    "phase" => "Step 3-5f Production",
                    "function_path" => "src/econsim/step_phases.jl::production_phase!",
                    "intent" => "Fixture coverage for production backbone phase.",
                    "inputs" => ["production.*"],
                    "outputs" => ["metric.production"],
                    "touched_entities" => String[],
                    "touched_flows" => String[],
                    "expected_directions" => ["production controls -> output"],
                    "failure_modes" => ["Fixture failure mode."],
                    "owner" => "core-model",
                ),
                Dict(
                    "id" => "rule.backbone.wage_labor_fixture",
                    "phase" => "Step 6-7b Wage/Labor",
                    "function_path" => "src/econsim/step_phases.jl::wage_and_labor_phase!",
                    "intent" => "Fixture coverage for wage/labor backbone phase.",
                    "inputs" => ["wage.*"],
                    "outputs" => ["metric.unemployment_rate"],
                    "touched_entities" => String[],
                    "touched_flows" => String[],
                    "expected_directions" => ["wage controls -> unemployment path"],
                    "failure_modes" => ["Fixture failure mode."],
                    "owner" => "core-model",
                ),
                Dict(
                    "id" => "rule.backbone.fiscal_fixture",
                    "phase" => "Step 8-9a3 Fiscal",
                    "function_path" => "src/econsim/step_phases.jl::fiscal_phase!",
                    "intent" => "Fixture coverage for fiscal backbone phase.",
                    "inputs" => ["transfer.*"],
                    "outputs" => ["metric.fiscal_impulse"],
                    "touched_entities" => String[],
                    "touched_flows" => String[],
                    "expected_directions" => ["transfer controls -> household income"],
                    "failure_modes" => ["Fixture failure mode."],
                    "owner" => "core-model",
                ),
                Dict(
                    "id" => "rule.goods_market.pricing",
                    "phase" => "Step 9b-12 Housing/Goods",
                    "function_path" => "src/econsim/markets/goods_market.jl::clear_goods_market!",
                    "intent" => "Clears goods market using household demand and firm inventory.",
                    "inputs" => ["param.economy.base_markup", "state.firms.inventory"],
                    "outputs" => ["metric.avg_price", "state.firms.revenue"],
                    "touched_entities" => ["entity.private.firm"],
                    "touched_flows" => ["flow.household_to_firm.goods_payment"],
                    "expected_directions" => ["param.economy.base_markup -> metric.avg_price (+)"],
                    "failure_modes" => ["Price feedback oscillation under severe shortages."],
                    "owner" => "core-model",
                ),
                Dict(
                    "id" => "rule.backbone.profit_investment_fixture",
                    "phase" => "Step 13-14 Profit/Investment",
                    "function_path" => "src/econsim/step_phases.jl::profit_and_investment_phase!",
                    "intent" => "Fixture coverage for profit/investment backbone phase.",
                    "inputs" => ["investment.*"],
                    "outputs" => ["metric.active_firm_count"],
                    "touched_entities" => String[],
                    "touched_flows" => String[],
                    "expected_directions" => ["investment controls -> firm dynamics"],
                    "failure_modes" => ["Fixture failure mode."],
                    "owner" => "core-model",
                ),
                Dict(
                    "id" => "rule.backbone.stabilizer_fixture",
                    "phase" => "Step 15-17 Stabilizer/Accounting",
                    "function_path" => "src/econsim/step_phases.jl::stabilizer_and_accounting_phase!",
                    "intent" => "Fixture coverage for stabilizer/accounting backbone phase.",
                    "inputs" => ["stimulus.*"],
                    "outputs" => ["metric.inflation"],
                    "touched_entities" => String[],
                    "touched_flows" => String[],
                    "expected_directions" => ["stabilizers -> macro stabilization"],
                    "failure_modes" => ["Fixture failure mode."],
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
                    "function_path" => "src/econsim/markets/goods_market.jl::clear_goods_market!",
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
                    "function_path" => "src/econsim/markets/labor_market.jl::process_hiring!",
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

    @testset "Rule function-path resolver errors are actionable" begin
        schema_path = joinpath(schema_dir, "rule_registry.schema.json")

        mktempdir() do tmp
            bad_rules_path = joinpath(tmp, "bad_rules.json")
            write_json(bad_rules_path, [
                Dict(
                    "id" => "rule.backbone.banking_fixture",
                    "phase" => "Step 1-2b Banking",
                    "function_path" => "src/econsim/step_phases.jl::banking_phase!",
                    "intent" => "Fixture row.",
                    "inputs" => ["banking.*"],
                    "outputs" => ["metric.banking"],
                    "touched_entities" => String[],
                    "touched_flows" => String[],
                    "expected_directions" => ["banking.* -> outcomes"],
                    "failure_modes" => ["Fixture failure mode."],
                    "owner" => "core-model",
                ),
                Dict(
                    "id" => "rule.backbone.production_fixture",
                    "phase" => "Step 3-5f Production",
                    "function_path" => "src/econsim/step_phases.jl::production_phase!",
                    "intent" => "Fixture row.",
                    "inputs" => ["production.*"],
                    "outputs" => ["metric.production"],
                    "touched_entities" => String[],
                    "touched_flows" => String[],
                    "expected_directions" => ["production.* -> outcomes"],
                    "failure_modes" => ["Fixture failure mode."],
                    "owner" => "core-model",
                ),
                Dict(
                    "id" => "rule.backbone.wage_labor_fixture",
                    "phase" => "Step 6-7b Wage/Labor",
                    "function_path" => "src/econsim/step_phases.jl::wage_and_labor_phase!",
                    "intent" => "Fixture row.",
                    "inputs" => ["wage.*"],
                    "outputs" => ["metric.unemployment_rate"],
                    "touched_entities" => String[],
                    "touched_flows" => String[],
                    "expected_directions" => ["wage.* -> outcomes"],
                    "failure_modes" => ["Fixture failure mode."],
                    "owner" => "core-model",
                ),
                Dict(
                    "id" => "rule.backbone.fiscal_fixture",
                    "phase" => "Step 8-9a3 Fiscal",
                    "function_path" => "src/econsim/step_phases.jl::fiscal_phase!",
                    "intent" => "Fixture row.",
                    "inputs" => ["transfer.*"],
                    "outputs" => ["metric.fiscal_impulse"],
                    "touched_entities" => String[],
                    "touched_flows" => String[],
                    "expected_directions" => ["transfer.* -> outcomes"],
                    "failure_modes" => ["Fixture failure mode."],
                    "owner" => "core-model",
                ),
                Dict(
                    "id" => "rule.goods_market.pricing",
                    "phase" => "Step 9b-12 Housing/Goods",
                    "function_path" => "src/econsim/markets/goods_market.jl::not_a_real_function",
                    "intent" => "Fixture row with bad function path.",
                    "inputs" => ["market.*"],
                    "outputs" => ["metric.avg_price"],
                    "touched_entities" => String[],
                    "touched_flows" => String[],
                    "expected_directions" => ["market.* -> outcomes"],
                    "failure_modes" => ["Fixture failure mode."],
                    "owner" => "core-model",
                ),
                Dict(
                    "id" => "rule.backbone.profit_investment_fixture",
                    "phase" => "Step 13-14 Profit/Investment",
                    "function_path" => "src/econsim/step_phases.jl::profit_and_investment_phase!",
                    "intent" => "Fixture row.",
                    "inputs" => ["investment.*"],
                    "outputs" => ["metric.active_firm_count"],
                    "touched_entities" => String[],
                    "touched_flows" => String[],
                    "expected_directions" => ["investment.* -> outcomes"],
                    "failure_modes" => ["Fixture failure mode."],
                    "owner" => "core-model",
                ),
                Dict(
                    "id" => "rule.backbone.stabilizer_fixture",
                    "phase" => "Step 15-17 Stabilizer/Accounting",
                    "function_path" => "src/econsim/step_phases.jl::stabilizer_and_accounting_phase!",
                    "intent" => "Fixture row.",
                    "inputs" => ["stimulus.*"],
                    "outputs" => ["metric.inflation"],
                    "touched_entities" => String[],
                    "touched_flows" => String[],
                    "expected_directions" => ["stimulus.* -> outcomes"],
                    "failure_modes" => ["Fixture failure mode."],
                    "owner" => "core-model",
                ),
            ])

            report = validate_registry_file("rule_registry", bad_rules_path, schema_path)

            @test !isempty(report.errors)
            @test any(occursin("not_a_real_function", err) for err in report.errors)
            @test any(occursin("function `not_a_real_function` not found", err) for err in report.errors)
        end
    end

    @testset "Cross-registry orphan links fail validation" begin
        source_schema_dir = joinpath(@__DIR__, "..", "docs", "registry", "schemas")
        source_data_dir = joinpath(@__DIR__, "..", "docs", "registry", "data")

        mktempdir() do tmp
            tmp_schema_dir = joinpath(tmp, "schemas")
            tmp_data_dir = joinpath(tmp, "data")
            mkpath(tmp_schema_dir)
            mkpath(tmp_data_dir)

            for file_name in EXPECTED_SCHEMA_FILES
                cp(joinpath(source_schema_dir, file_name), joinpath(tmp_schema_dir, file_name); force = true)
            end

            for file_name in EXPECTED_DATA_FILES
                cp(joinpath(source_data_dir, file_name), joinpath(tmp_data_dir, file_name); force = true)
            end

            flows_path = joinpath(tmp_data_dir, "flows.yaml")
            flows_text = read(flows_path, String)
            broken_text = replace(
                flows_text,
                "entity.firm.contractor_establishment" => "entity.firm.missing_establishment",
                count = 1,
            )
            write(flows_path, broken_text)

            summary = validate_all_registries(
                schema_dir = tmp_schema_dir,
                data_dir = tmp_data_dir,
                strict_data = true,
            )

            @test summary.total_errors > 0
            flow_report = only([r for r in summary.reports if r.registry == "flow_registry"])
            @test any(occursin("unresolved entity id `entity.firm.missing_establishment`", err) for err in flow_report.errors)
        end
    end

    @testset "Rule evidence links fail validation when orphaned" begin
        source_schema_dir = joinpath(@__DIR__, "..", "docs", "registry", "schemas")
        source_data_dir = joinpath(@__DIR__, "..", "docs", "registry", "data")

        mktempdir() do tmp
            tmp_schema_dir = joinpath(tmp, "schemas")
            tmp_data_dir = joinpath(tmp, "data")
            mkpath(tmp_schema_dir)
            mkpath(tmp_data_dir)

            for file_name in EXPECTED_SCHEMA_FILES
                cp(joinpath(source_schema_dir, file_name), joinpath(tmp_schema_dir, file_name); force = true)
            end

            for file_name in EXPECTED_DATA_FILES
                cp(joinpath(source_data_dir, file_name), joinpath(tmp_data_dir, file_name); force = true)
            end

            rules_path = joinpath(tmp_data_dir, "rules.yaml")
            rules_text = read(rules_path, String)
            broken_text = replace(
                rules_text,
                "ev.fiscal.2024.sector_employment_shares" => "ev.fiscal.2024.missing_series",
                count = 1,
            )
            write(rules_path, broken_text)

            summary = validate_all_registries(
                schema_dir = tmp_schema_dir,
                data_dir = tmp_data_dir,
                strict_data = true,
            )

            @test summary.total_errors > 0
            rule_report = only([r for r in summary.reports if r.registry == "rule_registry"])
            @test any(occursin("unresolved evidence id `ev.fiscal.2024.missing_series`", err) for err in rule_report.errors)
        end
    end
end
