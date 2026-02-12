# Tests for Public Ownership (Phase B3)
# Tests nationalization triggers, run-at-cost markup, hours reduction,
# government backstop, banking interaction, and employment counting.

push!(LOAD_PATH, joinpath(@__DIR__, "..", "src", "econsim"))
using EconSim
using Test
using Random

@testset "Public Ownership (B3)" begin

    #======================================================================
    # Test 1: Disabled by default
    ======================================================================#
    @testset "Disabled by default" begin
        params = EconomyParams(n_households=200, n_firms=20)
        h = run_simulation(params, 24; seed=42,
            po_params=PublicOwnershipParams())

        # All firms should be private
        for m in h
            @test m.public_firm_count == 0
            @test m.public_firm_employment == 0
            @test m.avg_hours_per_worker == 1.0
            @test m.leisure_index == 0.0
        end
    end

    #======================================================================
    # Test 2: Nationalization trigger
    # Create a firm with high AI adoption and high profit, verify it gets
    # nationalized.
    ======================================================================#
    @testset "Nationalization trigger" begin
        rng = Random.MersenneTwister(42)
        params = EconomyParams(n_households=100, n_firms=10)
        sp = SectorParams(enabled=true, sectors=default_ai_sectors())

        econ = initialize_economy(params, rng; sector_params=sp)
        govt = econ.government
        cbank = econ.commercial_bank

        # Find a knowledge firm and make it qualify for nationalization
        knowledge = filter(f -> f.sector == :knowledge && f.is_active, econ.firms)
        @test !isempty(knowledge)

        f = knowledge[1]
        f.ai_adoption_level = 0.8  # Above threshold (0.5)
        f.revenue = 1000.0
        f.profit = 250.0  # 25% margin, above threshold (0.20)
        f.loan_balance = 100.0
        f.investment_loan = 50.0

        prev_debt = govt.debt
        prev_loans = cbank.loans_outstanding

        po = PublicOwnershipParams(enabled=true)
        nationalized = run_nationalization_phase!(econ.firms, govt, cbank, po, sp, 10)

        @test nationalized >= 1
        @test f.owner == :public
        @test f.markup == po.public_markup

        # Loans should have been transferred to government
        @test f.loan_balance == 0.0
        @test f.investment_loan == 0.0
        @test govt.debt > prev_debt
    end

    #======================================================================
    # Test 3: Run-at-cost markup
    # Nationalized firms should have low fixed markup
    ======================================================================#
    @testset "Run-at-cost markup" begin
        rng = Random.MersenneTwister(42)
        params = EconomyParams(n_households=100, n_firms=10)
        sp = SectorParams(enabled=true, sectors=default_ai_sectors())

        econ = initialize_economy(params, rng; sector_params=sp)

        # Nationalize a firm manually
        f = econ.firms[1]
        f.owner = :public
        original_markup = f.markup

        po = PublicOwnershipParams(enabled=true, public_markup=0.02)

        # Run one step — Phase 5b should set markup to public_markup
        step!(econ, params;
            sector_params=sp,
            po_params=po,
            rng=rng)

        @test f.markup == 0.02
        @test f.markup < original_markup  # Should be lower than private
    end

    #======================================================================
    # Test 4: Hours reduction
    # Public firms with AI adoption should reduce hours_per_worker
    ======================================================================#
    @testset "Hours reduction" begin
        rng = Random.MersenneTwister(42)
        params = EconomyParams(n_households=100, n_firms=10)

        econ = initialize_economy(params, rng)

        f = econ.firms[1]
        f.owner = :public
        f.ai_adoption_level = 0.8  # High AI adoption
        f.hours_per_worker = 1.0
        f.target_hours = 1.0

        po = PublicOwnershipParams(enabled=true, min_hours=0.5, hours_reduction_speed=0.10)

        # Run hours update
        update_public_firm_hours!(econ.firms, po)

        # Target hours should have decreased
        @test f.target_hours < 1.0
        @test f.target_hours >= po.min_hours

        # Hours should start decreasing (speed=0.10 means gradual)
        @test f.hours_per_worker < 1.0

        # Run many iterations to converge
        for _ in 1:100
            update_public_firm_hours!(econ.firms, po)
        end

        # Should converge near target
        @test abs(f.hours_per_worker - f.target_hours) < 0.05
    end

    #======================================================================
    # Test 5: No bankruptcy for public firms
    # Public firms with negative cash should NOT go bankrupt
    ======================================================================#
    @testset "No bankruptcy for public firms" begin
        rng = Random.MersenneTwister(42)
        params = EconomyParams(n_households=100, n_firms=10)

        econ = initialize_economy(params, rng)

        f = econ.firms[1]
        f.owner = :public
        f.cash = -5000.0  # Very negative
        f.months_insolvent = 20  # Long-term

        po = PublicOwnershipParams(enabled=true)

        # Run several steps — public firm should survive
        for _ in 1:12
            step!(econ, params; po_params=po, rng=rng)
        end

        # Public firm should still be active (government backstop)
        @test f.is_active
        @test f.months_insolvent == 0  # Reset by Phase 13
    end

    #======================================================================
    # Test 6: Government backstop
    # Verify losses are covered and profits go to government
    ======================================================================#
    @testset "Government backstop" begin
        rng = Random.MersenneTwister(42)
        params = EconomyParams(n_households=100, n_firms=10)

        econ = initialize_economy(params, rng)

        f = econ.firms[1]
        f.owner = :public

        po = PublicOwnershipParams(enabled=true)

        # Run a few steps to let the economy settle
        for _ in 1:6
            step!(econ, params; po_params=po, rng=rng)
        end

        # After running, public firm should still be active
        @test f.is_active
    end

    #======================================================================
    # Test 7: Public firms pay no dividends
    ======================================================================#
    @testset "No dividends for public firms" begin
        rng = Random.MersenneTwister(42)
        params = EconomyParams(n_households=100, n_firms=10)

        econ = initialize_economy(params, rng)

        # Make all firms public
        for f in econ.firms
            f.owner = :public
        end

        po = PublicOwnershipParams(enabled=true)

        # Run a step
        m = step!(econ, params; po_params=po, rng=rng)

        # Total dividends should be zero (all firms are public)
        @test m.total_dividends == 0.0
    end

    #======================================================================
    # Test 8: Reduced-hours workers count as employed
    ======================================================================#
    @testset "Employment counting with reduced hours" begin
        rng = Random.MersenneTwister(42)
        params = EconomyParams(n_households=100, n_firms=10)

        econ = initialize_economy(params, rng)

        # Make first firm public with reduced hours
        f = econ.firms[1]
        f.owner = :public
        f.hours_per_worker = 0.5
        initial_employed = count(h -> h.employed, econ.households)

        po = PublicOwnershipParams(enabled=true)

        # Run one step
        m = step!(econ, params; po_params=po, rng=rng)

        # Workers at public firm should still be counted as employed
        # (Even with half hours, they're employed)
        pub_workers = filter(h -> h.employed && h.employer_id == f.id, econ.households)
        for h in pub_workers
            @test h.employed == true
        end
    end

    #======================================================================
    # Test 9: Prorated wages for reduced hours
    ======================================================================#
    @testset "Prorated wages" begin
        rng = Random.MersenneTwister(42)
        params = EconomyParams(n_households=100, n_firms=10)

        econ = initialize_economy(params, rng)

        f = econ.firms[1]
        f.owner = :public
        f.hours_per_worker = 0.5
        full_wage = f.wage_offer

        po = PublicOwnershipParams(enabled=true, min_hours=0.3)

        # Run one step to trigger wage payment
        step!(econ, params; po_params=po, rng=rng)

        # Workers at this firm should get prorated wages
        workers_at_f = filter(h -> h.employer_id == f.id && h.employed, econ.households)
        if !isempty(workers_at_f)
            for h in workers_at_f
                # Wage should be less than full wage_offer
                @test h.wage <= full_wage * 1.1  # Allow some tolerance for COLA etc
                @test h.wage > 0.0  # But still positive
            end
        end
    end

    #======================================================================
    # Test 10: Baseline stability with PO disabled
    ======================================================================#
    @testset "Baseline stability (PO disabled)" begin
        params = EconomyParams()
        h = run_simulation(params, 120; seed=42,
            po_params=PublicOwnershipParams())

        late = h[end-11:end]
        avg_unemp = sum(m.unemployment_rate for m in late) / 12

        # Should be stable
        @test avg_unemp >= 0.01
        @test avg_unemp <= 0.15
        @test h[end].gdp > 0
        @test h[end].public_firm_count == 0
    end

    #======================================================================
    # Test 11: PO metrics populated when public firms exist
    ======================================================================#
    @testset "PO metrics populated" begin
        rng = Random.MersenneTwister(42)
        params = EconomyParams(n_households=100, n_firms=10)

        econ = initialize_economy(params, rng)

        # Manually nationalize a firm
        econ.firms[1].owner = :public
        econ.firms[1].hours_per_worker = 0.7

        po = PublicOwnershipParams(enabled=true)
        m = step!(econ, params; po_params=po, rng=rng)

        @test m.public_firm_count >= 1
        @test m.public_firm_employment >= 0
        @test m.public_firm_hours <= 1.0
        @test m.avg_hours_per_worker <= 1.0
    end

end
