# Tests for scorecard proxy-quality audit surface.
# Run with: julia --project=. test/test_proxy_quality_audit.jl

using Test

include(joinpath(@__DIR__, "..", "scripts", "realism_scorecard", "audit_proxy_quality.jl"))
using .ProxyQualityAudit

@testset "Proxy quality audit report" begin
    mktempdir() do tmp
        cfg = ProxyQualityAudit.AuditConfig(
            output_dir = tmp,
            strict = true,
        )

        payload = ProxyQualityAudit.run_audit(cfg)

        json_path = joinpath(tmp, "proxy_quality_report.json")
        md_path = joinpath(tmp, "proxy_quality_report.md")
        @test isfile(json_path)
        @test isfile(md_path)

        rows_any = get(payload, "rows", Any[])
        rows = Dict{String, Any}[Dict{String, Any}(string(k) => v for (k, v) in pairs(row)) for row in rows_any if row isa AbstractDict]
        @test !isempty(rows)
        @test all(haskey(row, "id") for row in rows)
        @test all(haskey(row, "risk_score") for row in rows)

        top_ids = Set(String(get(row, "id", "")) for row in rows[1:min(length(rows), 10)])
        @test "anchor.labor.unemployment_u6_like" in top_ids
        @test "anchor.housing.price_to_income_proxy" in top_ids

        u6_row = only(filter(row -> String(get(row, "id", "")) == "anchor.labor.unemployment_u6_like", rows))
        u6_reasons = Set(String(reason) for reason in get(u6_row, "risk_reasons", Any[]))
        @test "confidence_medium" in u6_reasons
        @test "derived_source_mapping" in u6_reasons
        @test "backcast_mapping" ∉ u6_reasons

        estab_row = only(filter(row -> String(get(row, "id", "")) == "anchor.firm.establishment_count_proxy", rows))
        estab_reasons = Set(String(reason) for reason in get(estab_row, "risk_reasons", Any[]))
        @test "annual_source_frequency" in estab_reasons
        @test "proxy_mapping" ∉ estab_reasons

        apps_row = only(filter(row -> String(get(row, "id", "")) == "path.firm.business_applications_mean", rows))
        apps_reasons = Set(String(reason) for reason in get(apps_row, "risk_reasons", Any[]))
        @test "annual_source_frequency" in apps_reasons
        @test "proxy_mapping" in apps_reasons
    end
end
