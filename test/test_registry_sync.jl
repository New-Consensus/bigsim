# Tests for parameter registry sync and coverage.
# Run with: julia --project=. test/test_registry_sync.jl

using Test

include(joinpath(@__DIR__, "..", "scripts", "registry", "validate_registries.jl"))
using .RegistryValidator

include(joinpath(@__DIR__, "..", "scripts", "registry", "sync_parameters.jl"))
using .ParameterRegistrySync

include(joinpath(@__DIR__, "..", "scripts", "registry", "check_registry_coverage.jl"))
using .RegistryCoverage

@testset "Registry Parameter Sync" begin
    runtime_rows = collect_runtime_parameter_rows()

    @test !isempty(runtime_rows)
    @test length(runtime_rows) >= 250
    @test any(row -> row.runtime_path == "economy.base_markup", runtime_rows)

    @testset "Sync produces schema-valid file with full runtime coverage" begin
        mktempdir() do tmp
            output_path = joinpath(tmp, "parameters.yaml")
            schema_path = joinpath(@__DIR__, "..", "docs", "registry", "schemas", "parameter_registry.schema.json")

            result = sync_parameter_registry(
                output_path = output_path,
                schema_path = schema_path,
                check = false,
            )

            @test isfile(output_path)
            @test length(result.rows) == length(runtime_rows)

            report = validate_registry_file("parameter_registry", output_path, schema_path)
            @test isempty(report.errors)

            coverage = check_parameter_registry_coverage(
                data_path = output_path,
                schema_path = schema_path,
                validate_schema = true,
            )

            @test coverage.ok
            @test isempty(coverage.missing_runtime_paths)
            @test isempty(coverage.extra_registry_paths)
            @test isempty(coverage.id_mismatches)
            @test isempty(coverage.runtime_group_mismatches)
        end
    end

    @testset "Check mode detects in-sync output" begin
        mktempdir() do tmp
            output_path = joinpath(tmp, "parameters.yaml")
            schema_path = joinpath(@__DIR__, "..", "docs", "registry", "schemas", "parameter_registry.schema.json")

            _ = sync_parameter_registry(
                output_path = output_path,
                schema_path = schema_path,
                check = false,
            )

            check_result = sync_parameter_registry(
                output_path = output_path,
                schema_path = schema_path,
                check = true,
            )

            @test check_result.changed == false
            @test length(check_result.rows) == length(runtime_rows)
        end
    end
end
