# Tests for sectoral heterogeneity (Phase B — Task B1)
# Run with: julia --project=. test/test_sectors.jl

push!(LOAD_PATH, joinpath(@__DIR__, "..", "src", "econsim"))
using EconSim
using Test
using Random

@testset "Sectoral Heterogeneity (B1)" begin

    @testset "Default behavior (sectors disabled)" begin
        # With SectorParams disabled, simulation must produce identical results
        rng1 = MersenneTwister(42)
        params = EconomyParams()
        economy1 = initialize_economy(params, rng1)

        rng2 = MersenneTwister(42)
        economy2 = initialize_economy(params, rng2; sector_params=SectorParams())

        # Same number of employed
        n1 = count(h -> h.employed, economy1.households)
        n2 = count(h -> h.employed, economy2.households)
        @test n1 == n2

        # All firms should be :general
        @test all(f -> f.sector == :general, economy1.firms)
        @test all(f -> f.sector == :general, economy2.firms)

        # All workers should have [:general] skills
        @test all(h -> h.sector_skills == [:general], economy1.households)
        @test all(h -> h.sector_skills == [:general], economy2.households)

        # Run a short simulation — results should be identical
        h1 = run_simulation(params, 24; seed=42)
        h2 = run_simulation(params, 24; seed=42, sector_params=SectorParams())
        @test h1[end].unemployment_rate == h2[end].unemployment_rate
        @test h1[end].gdp == h2[end].gdp
    end

    @testset "Sector assignment" begin
        sp = SectorParams(enabled=true, sectors=default_ai_sectors())
        params = EconomyParams(n_firms=80, n_households=1000)
        rng = MersenneTwister(42)
        economy = initialize_economy(params, rng; sector_params=sp)

        # Check firm sector distribution
        for sc in sp.sectors
            n_firms = count(f -> f.sector == sc.name, economy.firms)
            expected = round(Int, params.n_firms * sc.initial_firm_fraction)
            # Allow ±2 rounding tolerance
            @test abs(n_firms - expected) <= 2
        end

        # Check worker sector skill distribution
        for sc in sp.sectors
            n_workers = count(h -> sc.name in h.sector_skills, economy.households)
            expected = round(Int, params.n_households * sc.initial_worker_fraction)
            @test abs(n_workers - expected) <= 2
        end

        # Check that knowledge firms have higher productivity
        knowledge_firms = filter(f -> f.sector == :knowledge, economy.firms)
        physical_firms = filter(f -> f.sector == :physical, economy.firms)
        if !isempty(knowledge_firms) && !isempty(physical_firms)
            avg_k = sum(f.productivity for f in knowledge_firms) / length(knowledge_firms)
            avg_p = sum(f.productivity for f in physical_firms) / length(physical_firms)
            @test avg_k > avg_p
        end

        # Check that knowledge firms have higher wages
        if !isempty(knowledge_firms) && !isempty(physical_firms)
            avg_wk = sum(f.wage_offer for f in knowledge_firms) / length(knowledge_firms)
            avg_wp = sum(f.wage_offer for f in physical_firms) / length(physical_firms)
            @test avg_wk > avg_wp
        end
    end

    @testset "Sector-aware hiring" begin
        # Create a minimal economy with sectors and verify workers can only be hired
        # into compatible sectors
        sp = SectorParams(enabled=true, sectors=[
            SectorConfig(name=:alpha, initial_firm_fraction=0.5, initial_worker_fraction=0.5, wage_premium=1.0),
            SectorConfig(name=:beta,  initial_firm_fraction=0.5, initial_worker_fraction=0.5, wage_premium=1.0),
        ])
        params = EconomyParams(n_firms=20, n_households=200)
        rng = MersenneTwister(42)
        economy = initialize_economy(params, rng; sector_params=sp)

        # All employed workers should be at firms in their sector
        firm_by_id = Dict(f.id => f for f in economy.firms)
        for h in economy.households
            if h.employed && h.employer_id !== nothing
                f = firm_by_id[h.employer_id]
                # Worker's sector skills should include the firm's sector
                @test f.sector in h.sector_skills || :general in h.sector_skills
            end
        end

        # Run a few steps and verify the invariant holds
        last_m = nothing
        for _ in 1:12
            last_m = step!(economy, params; sector_params=sp, rng=rng, last_metrics=last_m)
        end

        # Recheck after simulation
        firm_by_id2 = Dict(f.id => f for f in economy.firms if f.is_active)
        for h in economy.households
            if h.employed && h.employer_id !== nothing && haskey(firm_by_id2, h.employer_id)
                f = firm_by_id2[h.employer_id]
                @test f.sector in h.sector_skills || :general in h.sector_skills
            end
        end
    end

    @testset "Cross-sector retraining" begin
        # Create worker with only :knowledge skills, make them unemployed for long enough,
        # and verify they eventually gain new sector skills
        sp = SectorParams(
            enabled=true,
            sectors=default_ai_sectors(),
            retraining_months=3,           # Faster for testing
            cross_sector_search_prob=0.50,  # High probability for testing
            retraining_success_prob=0.50    # High success rate for testing
        )
        params = EconomyParams()
        rng = MersenneTwister(42)
        economy = initialize_economy(params, rng; sector_params=sp)

        # Find an unemployed knowledge worker
        knowledge_workers = filter(h -> h.sector_skills == [:knowledge] && !h.employed, economy.households)
        if !isempty(knowledge_workers)
            worker = knowledge_workers[1]
            worker.months_unemployed = 10  # Long enough to be eligible

            # Run many steps to give retraining a chance
            last_m = nothing
            for _ in 1:24
                last_m = step!(economy, params; sector_params=sp, rng=rng, last_metrics=last_m)
            end

            # With high probabilities, worker should have gained at least one new skill
            # (there's still randomness, but with prob=0.5 over 24 months, very likely)
            retrained_workers = filter(h -> length(h.sector_skills) > 1 && :knowledge in h.sector_skills, economy.households)
            @test length(retrained_workers) > 0
        end
    end

    @testset "Baseline stability with sectors enabled" begin
        # Run 240 steps (20 years) with sectors enabled, all ai_susceptibility=0.
        # Verify all baseline success criteria still pass.
        sp = SectorParams(enabled=true, sectors=default_ai_sectors())
        params = EconomyParams()
        history = run_simulation(params, 240; seed=42, sector_params=sp)

        # Skip first 24 months (warm-up) for metric checks
        stable_history = history[25:end]

        # Check unemployment stays in range
        avg_unemp = sum(m.unemployment_rate for m in stable_history) / length(stable_history)
        max_unemp = maximum(m.unemployment_rate for m in stable_history)
        @test avg_unemp < 0.15  # Average under 15%
        @test max_unemp < 0.25  # Peak under 25%

        # Check GDP is positive throughout
        @test all(m -> m.gdp > 0, stable_history)

        # Check no hyperinflation
        @test all(m -> abs(m.inflation) < 0.10, stable_history)

        # Check firm count is reasonable
        @test all(m -> m.active_firm_count >= 30, stable_history)
    end

    @testset "Per-sector metrics" begin
        sp = SectorParams(enabled=true, sectors=default_ai_sectors())
        params = EconomyParams()
        history = run_simulation(params, 12; seed=42, sector_params=sp)
        m = history[12]

        # Should have sector metrics populated
        @test !isempty(m.sector_names)
        @test length(m.sector_names) == length(sp.sectors)
        @test length(m.sector_unemployment) == length(sp.sectors)
        @test length(m.sector_avg_wage) == length(sp.sectors)
        @test length(m.sector_firm_count) == length(sp.sectors)
        @test length(m.sector_employment) == length(sp.sectors)

        # Sum of sector employment should be reasonable
        total_sector_employed = sum(m.sector_employment)
        @test total_sector_employed > 0
        @test total_sector_employed <= params.n_households

        # All sector unemployment rates should be between 0 and 1
        @test all(u -> 0.0 <= u <= 1.0, m.sector_unemployment)

        # Sector firm counts should sum to approximately the total active firms
        @test sum(m.sector_firm_count) >= m.active_firm_count - 5  # Allow small tolerance
    end

    @testset "default_ai_sectors() helper" begin
        sectors = default_ai_sectors()
        @test length(sectors) == 4

        # Check names
        names = [s.name for s in sectors]
        @test :knowledge in names
        @test :physical in names
        @test :hybrid in names
        @test :ai_native in names

        # Check fractions sum to approximately 1.0
        firm_sum = sum(s.initial_firm_fraction for s in sectors)
        worker_sum = sum(s.initial_worker_fraction for s in sectors)
        @test abs(firm_sum - 1.0) < 0.01
        @test abs(worker_sum - 1.0) < 0.01

        # Knowledge should have highest ai_susceptibility
        knowledge = first(filter(s -> s.name == :knowledge, sectors))
        @test knowledge.ai_susceptibility == 0.95

        # AI native should have zero ai_susceptibility (born automated)
        ai_native = first(filter(s -> s.name == :ai_native, sectors))
        @test ai_native.ai_susceptibility == 0.0
    end
end
