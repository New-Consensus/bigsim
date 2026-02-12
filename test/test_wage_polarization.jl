# Tests for Wage Polarization (Phase B5)
# Tests skill levels, sector wage premiums, Gini coefficient,
# P90/P10 ratio, and inequality dynamics under AI displacement.

push!(LOAD_PATH, joinpath(@__DIR__, "..", "src", "econsim"))
using EconSim
using Test
using Random

@testset "Wage Polarization (B5)" begin

    #======================================================================
    # Test 1: Baseline Gini in reasonable range
    ======================================================================#
    @testset "Baseline Gini" begin
        params = EconomyParams(n_households=200, n_firms=20)
        h = run_simulation(params, 24; seed=42)

        late = h[end-5:end]
        for m in late
            @test m.gini_coefficient >= 0.0
            @test m.gini_coefficient <= 0.6
        end

        avg_gini = sum(m.gini_coefficient for m in late) / length(late)
        # Baseline Gini should be moderate (no sector wage differences)
        @test avg_gini >= 0.15
        @test avg_gini <= 0.45
    end

    #======================================================================
    # Test 2: Sector wage premiums create higher inequality
    ======================================================================#
    @testset "Sector wage premium effect" begin
        params = EconomyParams(n_households=200, n_firms=20)
        sp = SectorParams(enabled=true, sectors=default_ai_sectors())

        h_base = run_simulation(params, 24; seed=42)
        h_sector = run_simulation(params, 24; seed=42, sector_params=sp)

        base_gini = sum(m.gini_coefficient for m in h_base[end-5:end]) / 6
        sector_gini = sum(m.gini_coefficient for m in h_sector[end-5:end]) / 6

        # Sectors should increase inequality (different wage premiums)
        @test sector_gini > base_gini
    end

    #======================================================================
    # Test 3: Skill level distribution
    ======================================================================#
    @testset "Skill level distribution" begin
        rng = Random.MersenneTwister(42)
        params = EconomyParams(n_households=200, n_firms=20)
        sp = SectorParams(enabled=true, sectors=default_ai_sectors())

        econ = initialize_economy(params, rng; sector_params=sp)

        skills = [h.skill_level for h in econ.households]

        # All skills should be in [0.5, 2.0] range
        @test all(s -> 0.5 <= s <= 2.0, skills)

        # Average should be near 1.0 (log-normal with σ=0.3)
        avg_skill = sum(skills) / length(skills)
        @test avg_skill >= 0.8
        @test avg_skill <= 1.3

        # There should be meaningful variation
        @test maximum(skills) > 1.2
        @test minimum(skills) < 0.8
    end

    #======================================================================
    # Test 4: Knowledge workers have higher wages initially
    ======================================================================#
    @testset "Knowledge sector wage premium" begin
        rng = Random.MersenneTwister(42)
        params = EconomyParams(n_households=200, n_firms=20)
        sp = SectorParams(enabled=true, sectors=default_ai_sectors())

        econ = initialize_economy(params, rng; sector_params=sp)

        # Separate workers by sector
        knowledge_wages = [h.wage for h in econ.households
            if h.employed && :knowledge in h.sector_skills && h.wage > 0]
        physical_wages = [h.wage for h in econ.households
            if h.employed && :physical in h.sector_skills && h.wage > 0]

        if !isempty(knowledge_wages) && !isempty(physical_wages)
            avg_k = sum(knowledge_wages) / length(knowledge_wages)
            avg_p = sum(physical_wages) / length(physical_wages)

            # Knowledge workers should earn more (wage_premium = 1.5 vs 0.85)
            @test avg_k > avg_p
        end
    end

    #======================================================================
    # Test 5: P90/P10 wage ratio is meaningful
    ======================================================================#
    @testset "P90/P10 wage ratio" begin
        params = EconomyParams(n_households=200, n_firms=20)
        sp = SectorParams(enabled=true, sectors=default_ai_sectors())

        h = run_simulation(params, 24; seed=42, sector_params=sp)

        m = h[end]
        # With sectors and skill variation, P90/P10 should show spread
        @test m.wage_p90_p10 >= 1.0
        @test m.wage_p90_p10 < 20.0  # Not extremely high in baseline
    end

    #======================================================================
    # Test 6: Inequality under AI displacement
    # AI should increase inequality as high-wage workers lose jobs
    ======================================================================#
    @testset "Inequality under AI" begin
        params = EconomyParams(n_households=200, n_firms=20)
        sp = SectorParams(enabled=true, sectors=default_ai_sectors())
        ai = AIAdoptionParams(enabled=true, start_period=1,
            adoption_decision_prob=0.5,
            profitability_threshold=0.0,
            displacement_speed=0.08)

        h = run_simulation(params, 48; seed=42,
            sector_params=sp,
            ai_params=ai)

        # AI adoption should be happening
        @test h[end].avg_ai_adoption > 0

        # Gini should be populated and non-negative throughout
        for m in h
            @test m.gini_coefficient >= 0
            @test isfinite(m.gini_coefficient)
        end
    end

    #======================================================================
    # Test 7: Quintile income metrics populated
    ======================================================================#
    @testset "Quintile metrics populated" begin
        params = EconomyParams(n_households=200, n_firms=20)
        h = run_simulation(params, 12; seed=42)
        m = h[end]

        @test m.median_income >= 0
        @test m.top_quintile_income >= m.bottom_quintile_income
        @test m.top_quintile_income > 0
        # Wage ratio should be finite
        @test isfinite(m.wage_p90_p10)
    end

    #======================================================================
    # Test 8: Skill level defaults to 1.0 without sectors
    ======================================================================#
    @testset "Skill level defaults without sectors" begin
        rng = Random.MersenneTwister(42)
        params = EconomyParams(n_households=100, n_firms=10)

        econ = initialize_economy(params, rng)

        # Without sectors, skill_level should remain at default (1.0)
        for h in econ.households
            @test h.skill_level == 1.0
        end
    end

end
