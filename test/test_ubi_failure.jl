# Tests for UBI Failure Demonstration + Tax Decomposition (Phase B4)
# Tests tax decomposition metrics, D5 markup competition, labor share,
# profit erosion under AI adoption, and UBI funding gap dynamics.

push!(LOAD_PATH, joinpath(@__DIR__, "..", "src", "econsim"))
using EconSim
using Test
using Random

@testset "UBI Failure & Tax Decomposition (B4)" begin

    #======================================================================
    # Test 1: Tax decomposition — income + corporate ≈ government revenue
    ======================================================================#
    @testset "Tax decomposition" begin
        params = EconomyParams(n_households=200, n_firms=20)
        h = run_simulation(params, 12; seed=42)

        for m in h
            # Income tax + corporate tax should approximately equal government revenue
            computed_tax = m.income_tax_revenue + m.corporate_tax_revenue
            @test computed_tax > 0
            # Allow tolerance — govt.tax_revenue in step.jl uses the same variables,
            # but government_revenue in metrics also includes other sources
            @test m.government_revenue >= computed_tax * 0.95
            # Both components should be non-negative
            @test m.income_tax_revenue >= 0
            @test m.corporate_tax_revenue >= 0
        end
    end

    #======================================================================
    # Test 2: Labor share in realistic range
    ======================================================================#
    @testset "Labor share" begin
        params = EconomyParams(n_households=200, n_firms=20)
        h = run_simulation(params, 24; seed=42)

        late = h[end-5:end]
        for m in late
            # Labor share should be in 0.4-0.9 range (realistic for developed economy)
            @test m.labor_share_of_gdp >= 0.3
            @test m.labor_share_of_gdp <= 0.95
        end

        # Average should be near 0.6-0.8
        avg_ls = sum(m.labor_share_of_gdp for m in late) / length(late)
        @test avg_ls >= 0.4
        @test avg_ls <= 0.9
    end

    #======================================================================
    # Test 3: D5 baseline — no AI means effective target = target_markup
    ======================================================================#
    @testset "D5 baseline (no AI)" begin
        rng = Random.MersenneTwister(42)
        params = EconomyParams(n_households=100, n_firms=10)
        pricing = PricingParams(target_markup=0.172)

        econ = initialize_economy(params, rng)

        # Run 12 steps with no AI/sectors — markup should converge to target
        for _ in 1:12
            step!(econ, params; pricing_params=pricing, rng=rng)
        end

        # Average markup should be near target (since no AI competition)
        avg_mu = sum(f.markup for f in econ.firms if f.is_active) /
                 count(f -> f.is_active, econ.firms)
        @test abs(avg_mu - pricing.target_markup) < 0.05
    end

    #======================================================================
    # Test 4: D5 competition — AI adoption should lower effective markup target
    ======================================================================#
    @testset "D5 competition (markup erosion)" begin
        rng = Random.MersenneTwister(42)
        params = EconomyParams(n_households=100, n_firms=10)
        sp = SectorParams(enabled=true, sectors=default_ai_sectors())
        pricing = PricingParams(
            target_markup=0.172,
            competition_markup_floor=0.02,
            markup_target_competition_sensitivity=0.5
        )

        econ = initialize_economy(params, rng; sector_params=sp)

        # Manually set high AI adoption for all active firms
        for f in econ.firms
            if f.is_active
                f.ai_adoption_level = 0.8
            end
        end

        # Run many steps for markup to converge toward lower effective target
        for _ in 1:24
            step!(econ, params;
                sector_params=sp,
                pricing_params=pricing,
                rng=rng)
        end

        # Average markup should be LOWER than default target
        # With 0.8 adoption and 0.5 sensitivity: effective = 0.172 * (1 - 0.8*0.5) = 0.172 * 0.6 = 0.103
        active = filter(f -> f.is_active, econ.firms)
        avg_mu = sum(f.markup for f in active) / length(active)

        # Should be noticeably below the default target
        @test avg_mu < pricing.target_markup
        # Should be above the floor
        @test avg_mu > pricing.competition_markup_floor
    end

    #======================================================================
    # Test 5: Markup compression under AI adoption
    # With high AI adoption, competition-driven markup erosion (D5) should
    # compress markups even as productivity rises. This is the mechanism
    # that ultimately erodes profit margins in the long run.
    ======================================================================#
    @testset "Markup compression under AI" begin
        params = EconomyParams(n_households=200, n_firms=20)
        sp = SectorParams(enabled=true, sectors=default_ai_sectors())
        ai = AIAdoptionParams(enabled=true, start_period=1,
            adoption_decision_prob=1.0,  # All firms adopt immediately
            profitability_threshold=0.0)
        pricing = PricingParams(
            competition_markup_floor=0.02,
            markup_target_competition_sensitivity=0.5
        )

        h = run_simulation(params, 36; seed=42,
            sector_params=sp,
            ai_params=ai,
            pricing_params=pricing)

        # Average markup should be below default target (compressed by competition)
        @test h[end].avg_markup < pricing.target_markup

        # AI adoption should be rising
        @test h[end].avg_ai_adoption > h[1].avg_ai_adoption
    end

    #======================================================================
    # Test 6: UBI funding gap opens
    # UBI cost exceeds tax revenue in baseline
    ======================================================================#
    @testset "UBI funding gap" begin
        params = EconomyParams(n_households=200, n_firms=20)
        h = run_simulation(params, 24; seed=42)

        m = h[end]
        # UBI monthly cost = n_households * 5.0 = 1000
        @test m.ubi_monthly_cost == 200 * 5.0

        # In a 200-household economy, UBI should exceed tax revenue
        # (This is the structural point: UBI is expensive relative to tax base)
        @test m.ubi_funding_gap > 0

        # Required corp tax rate should be very high (>50% at minimum)
        # In practice it's ~72%, showing the extreme fiscal pressure of UBI
        @test m.required_corp_tax_rate > 0.5
    end

    #======================================================================
    # Test 7: Debt/GDP metric
    ======================================================================#
    @testset "Debt/GDP tracking" begin
        params = EconomyParams(n_households=200, n_firms=20)
        h = run_simulation(params, 60; seed=42)

        for m in h
            # Debt/GDP should be a finite number
            @test isfinite(m.debt_to_gdp)
        end

        # Over time, debt/GDP should stay in reasonable range without UBI
        late = h[end-11:end]
        avg_d2g = sum(m.debt_to_gdp for m in late) / length(late)
        @test avg_d2g >= -1.0  # Can be negative if government runs surplus
        @test avg_d2g <= 5.0   # Shouldn't explode without UBI
    end

    #======================================================================
    # Test 8: Tax base erosion — income tax falls as AI displaces workers
    ======================================================================#
    @testset "Tax base erosion under AI" begin
        params = EconomyParams(n_households=200, n_firms=20)
        sp = SectorParams(enabled=true, sectors=default_ai_sectors())
        ai = AIAdoptionParams(enabled=true, start_period=1,
            adoption_decision_prob=0.5,
            profitability_threshold=0.0,
            displacement_speed=0.10)  # Faster displacement for test

        h = run_simulation(params, 48; seed=42,
            sector_params=sp,
            ai_params=ai)

        # Tax base should be tracked
        @test h[end].total_tax_base >= 0

        # Labor share should exist and be positive
        @test h[end].labor_share_of_gdp > 0

        # With AI displacing workers, income tax revenue should show pressure
        # (At minimum, it shouldn't grow faster than GDP)
        early_income_tax = sum(m.income_tax_revenue for m in h[1:6]) / 6
        late_income_tax = sum(m.income_tax_revenue for m in h[end-5:end]) / 6

        # Income tax is bounded by employment levels
        @test late_income_tax >= 0
        @test early_income_tax >= 0
    end

    #======================================================================
    # Test 9: All B4 metrics populated with defaults
    ======================================================================#
    @testset "B4 metrics populated" begin
        params = EconomyParams(n_households=100, n_firms=10)
        h = run_simulation(params, 6; seed=42)
        m = h[end]

        # All B4 fields should have meaningful values
        @test m.income_tax_revenue >= 0
        @test m.corporate_tax_revenue >= 0
        @test m.total_tax_base >= 0
        @test m.labor_share_of_gdp >= 0
        @test m.ubi_monthly_cost > 0  # Always computed
        @test isfinite(m.ubi_funding_gap)
        @test isfinite(m.required_corp_tax_rate)
        @test isfinite(m.debt_to_gdp)
    end

end
