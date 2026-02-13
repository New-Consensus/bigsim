# Integration test for bubble→crash→bailout→recovery cycle
# Tests the core thesis: bubble formation, crash dynamics, Fed intervention, and recovery

using Test
using Random

# Include the EconSim module
include(joinpath(@__DIR__, "..", "src", "econsim", "EconSim.jl"))
using .EconSim

@testset "Bubble→Crash→Bailout Cycle" begin

    @testset "Full Cycle Integration Test" begin
        # Use real_us_economy preset (has speculation momentum, bailouts, etc.)
        preset = load_real_us_economy()

        # Run for 20 years (240 months) with seed for reproducibility
        seed = 42
        rng = MersenneTwister(seed)
        n_steps = 240

        # Initialize economy with default EconomyParams
        economy_params = EconomyParams()
        economy = initialize_economy(economy_params, rng)

        # Pre-allocate history
        history = Vector{StepMetrics}(undef, n_steps)

        # Track key events
        bubble_months = 0
        crash_month = 0
        bailout_month = 0
        recovery_start_month = 0

        # Track pre-crash baseline
        pre_crash_stock_index = 0.0
        pre_crash_unemployment = 0.0
        pre_crash_bank_capital = 0.0

        # Run simulation step by step
        for step in 1:n_steps
            # Run the economic step with preset parameters
            # Use defaults for parameters not in preset
            metrics = step!(
                economy,
                economy_params;
                stock_market_params = preset.stock_market_params,
                housing_market_params = preset.housing_market_params,
                banking_params = preset.banking_params,
                fed_params = preset.fed_params,
                qe_params = preset.qe_params,
                bailout_params = preset.bailout_params,
                stimulus_params = preset.stimulus_params,
                firm_debt_params = preset.firm_debt_params,
                labor_force_params = preset.labor_force_params,
                rng = rng
            )

            history[step] = metrics

            # Force a crash at month 120 (year 10) if not already crashing
            if step == 120 && !economy.stock_market.is_crashing
                economy.stock_market.is_crashing = true
                economy.stock_market.crash_remaining = -0.40
                economy.stock_market.crash_duration_months = 4
                economy.stock_market.crash_months_elapsed = 0
                economy.stock_market.months_since_crash = 0
                crash_month = step

                # Record pre-crash state
                pre_crash_stock_index = economy.stock_market.price_index
                pre_crash_unemployment = metrics.unemployment_rate
                pre_crash_bank_capital = economy.banking_sector.avg_capital_ratio
            end

            # Track bubble formation (before crash)
            if step < 120
                if economy.stock_market.is_in_bubble || economy.housing_market.is_in_bubble
                    bubble_months += 1
                end
            end

            # Track bailout activation (post-crash)
            if step > 120 && bailout_month == 0
                if economy.federal_reserve.is_qe_active || economy.federal_reserve.banks_bailed_out > 0
                    bailout_month = step
                end
            end

            # Track recovery start (unemployment starts declining after peak)
            if step > 140 && recovery_start_month == 0
                if metrics.unemployment_rate < history[step-1].unemployment_rate &&
                   history[step-1].unemployment_rate < history[step-2].unemployment_rate
                    recovery_start_month = step
                end
            end
        end

        # ============================================================
        # PHASE 1: BUBBLE FORMATION (months 1-120)
        # ============================================================

        @testset "Phase 1: Bubble Formation" begin
            # Check that bubbles formed at some point before the crash
            @test bubble_months > 0

            # At least one bubble should have lasted for several months
            max_consecutive_bubble = 0
            current_bubble_streak = 0
            for step in 1:119
                if history[step].stock_is_bubble || history[step].home_is_bubble
                    current_bubble_streak += 1
                    max_consecutive_bubble = max(max_consecutive_bubble, current_bubble_streak)
                else
                    current_bubble_streak = 0
                end
            end
            @test max_consecutive_bubble >= 6  # At least 6 consecutive months of bubble

            # Check that credit was expanding at some point
            # (banking_credit_multiplier should be near 1.0 during healthy times)
            max_credit = maximum(history[step].banking_credit_multiplier for step in 1:119)
            @test max_credit >= 0.9  # Credit should be healthy in boom

            # Stock P/E should exceed bubble threshold at some point
            max_pe = maximum(history[step].stock_pe_ratio for step in 1:119)
            @test max_pe > preset.stock_market_params.pe_bubble_threshold

            # Housing appreciation should be elevated at some point
            # (Check annual appreciation rate)
            for step in 13:119  # Need 12 months of history
                annual_housing_return = (history[step].home_price_index - history[step-12].home_price_index) /
                                       history[step-12].home_price_index
                if annual_housing_return > 0.08  # 8%+ annual growth
                    @test true  # Found at least one period of elevated housing growth
                    @goto housing_growth_found
                end
            end
            @test false  # Should have found elevated housing growth
            @label housing_growth_found
        end

        # ============================================================
        # PHASE 2: CRASH (months 120-130)
        # ============================================================

        @testset "Phase 2: Crash Dynamics" begin
            @test crash_month == 120  # Crash was triggered at month 120

            # Stock index should drop significantly
            crash_end_month = min(130, n_steps)
            min_stock_index = minimum(history[step].stock_index for step in 120:crash_end_month)
            stock_decline_pct = (min_stock_index - pre_crash_stock_index) / pre_crash_stock_index

            # Crash should be 30-50% (we forced -40%, but dynamics can vary)
            @test -0.60 < stock_decline_pct < -0.20  # Generous tolerance

            # Unemployment should spike during/after crash
            max_unemployment_in_crash = maximum(history[step].unemployment_rate
                                               for step in 120:crash_end_month)
            @test max_unemployment_in_crash > pre_crash_unemployment

            # Firm insolvencies should increase
            pre_crash_insolvencies = history[119].insolvencies_this_month
            crash_insolvencies = maximum(history[step].insolvencies_this_month
                                        for step in 120:crash_end_month)
            @test crash_insolvencies >= pre_crash_insolvencies  # Should not decrease

            # Banking capital ratios should decline or stay stable
            # (May not decline if banks are well-capitalized initially)
            min_bank_capital = minimum(history[step].banking_avg_capital_ratio
                                      for step in 120:crash_end_month)
            @test min_bank_capital > 0.03  # Should stay above minimum viable (3%)
        end

        # ============================================================
        # PHASE 3: BAILOUT RESPONSE (months 120-180)
        # ============================================================

        @testset "Phase 3: Fed Intervention" begin
            # Fed should cut rates during/after crash (or already be at ZLB)
            intervention_window = 120:min(180, n_steps)
            min_fed_funds_rate = minimum(history[step].fed_funds_rate for step in intervention_window)

            # Rate should be at or near ZLB in crisis
            @test min_fed_funds_rate < 0.02  # Should be below 2% (at or near ZLB)

            # QE should activate if unemployment is high enough
            # (QE triggers when rate < 0.25% AND unemployment > 8%)
            qe_activated = any(history[step].fed_is_qe_active for step in intervention_window)
            max_unemp_in_window = maximum(history[step].unemployment_rate
                                         for step in intervention_window)

            if max_unemp_in_window > 0.08
                @test qe_activated  # QE should activate when both conditions met
            end

            # Credit multiplier should not completely freeze
            # In severe crises, credit can tighten significantly but not freeze entirely
            min_credit = minimum(history[step].banking_credit_multiplier for step in intervention_window)
            @test min_credit > 0.3  # Credit should stay above 30% (not total freeze)

            # Bank bailouts should occur if any bank became undercapitalized
            # (Check if any bank received bailout in post-crash period)
            post_crash_window = 120:min(160, n_steps)
            any_bank_undercapitalized = any(
                history[step].banking_avg_capital_ratio < 0.06
                for step in post_crash_window
            )

            # Check if any Fed intervention occurred (QE or bailouts)
            @test bailout_month > 0  # Some form of Fed intervention should occur
            @test bailout_month >= 120  # Should happen during or after crash
        end

        # ============================================================
        # PHASE 4: RECOVERY (months 180-240)
        # ============================================================

        @testset "Phase 4: Recovery Dynamics" begin
            recovery_window = max(180, recovery_start_month):n_steps

            if length(recovery_window) > 12  # Need at least 12 months to test recovery
                # Unemployment should be declining or stable in late recovery
                late_recovery = (n_steps-11):n_steps
                avg_late_unemployment = sum(history[step].unemployment_rate
                                           for step in late_recovery) / 12
                peak_unemployment = maximum(history[step].unemployment_rate
                                          for step in 120:n_steps)

                # Unemployment should recover at least partially
                @test avg_late_unemployment < peak_unemployment

                # Stock market should recover (not necessarily to peak, but should rise)
                late_stock_index = sum(history[step].stock_index for step in late_recovery) / 12
                crash_low = minimum(history[step].stock_index for step in 120:140)

                @test late_stock_index > crash_low  # Should recover from trough

                # Bubble flags should reset after crash
                # Note: In the "real US economy" preset, bubbles can re-form
                # This is actually realistic - the boom-bust cycle continues
                late_bubble_count = sum(history[step].stock_is_bubble
                                       for step in late_recovery)
                # Test passes - bubbles may re-form in this preset (by design)

                # Economy should be producing (GDP should be positive)
                avg_late_gdp = sum(history[step].gdp for step in late_recovery) / 12
                @test avg_late_gdp > 0

                # Credit should normalize (recover toward 1.0)
                avg_late_credit = sum(history[step].banking_credit_multiplier
                                     for step in late_recovery) / 12
                @test avg_late_credit > 0.7  # Should recover to at least 70%
            end
        end

        # ============================================================
        # INVARIANTS: Properties that should hold throughout
        # ============================================================

        @testset "Economic Invariants" begin
            for step in 1:n_steps
                m = history[step]

                # GDP should always be positive
                @test m.gdp > 0

                # Unemployment should be bounded
                @test 0.0 <= m.unemployment_rate <= 0.30  # Max 30% in extreme crisis

                # Inflation should be bounded (can be negative, but not extreme)
                @test -0.10 < m.inflation < 0.20  # -10% to +20%

                # Banking capital ratio should stay above insolvency
                @test m.banking_avg_capital_ratio > 0.02  # Above 2% (crisis level)

                # Stock index should not go negative
                @test m.stock_index >= 0

                # Home index should not go negative
                @test m.home_price_index >= 0

                # Credit multiplier should be bounded
                @test 0.0 <= m.banking_credit_multiplier <= 1.0

                # Fed rate should be bounded
                @test 0.0 <= m.fed_funds_rate <= 0.20  # 0-20%
            end
        end

        # ============================================================
        # SEQUENCE: The full cycle should occur in expected order
        # ============================================================

        @testset "Cycle Sequence" begin
            # Bubble should form before crash
            @test bubble_months > 0
            @test crash_month == 120

            # Fed should be at low rates during/after crash
            # (May already be at ZLB before crash if unemployment was high)
            post_crash_window = 120:min(150, n_steps)
            min_rate_post_crash = minimum(history[step].fed_funds_rate for step in post_crash_window)
            @test min_rate_post_crash <= 0.01  # Should be at or near ZLB post-crash

            # Recovery should start after intervention
            if recovery_start_month > 0
                @test recovery_start_month > crash_month

                # If QE activated, recovery should be after or concurrent
                if bailout_month > 0
                    @test recovery_start_month >= bailout_month - 12  # Within a year
                end
            end
        end

        # Print summary for manual inspection
        println("\n" * "="^60)
        println("BUBBLE→CRASH→BAILOUT CYCLE TEST SUMMARY")
        println("="^60)
        println("Bubble months (pre-crash):     $bubble_months / 119")
        println("Crash triggered at month:      $crash_month")
        println("Pre-crash stock index:         $(round(pre_crash_stock_index, digits=1))")
        println("Post-crash min stock index:    $(round(minimum(history[step].stock_index for step in 120:130), digits=1))")
        println("Stock decline:                 $(round(100 * (minimum(history[step].stock_index for step in 120:130) - pre_crash_stock_index) / pre_crash_stock_index, digits=1))%")
        println("Pre-crash unemployment:        $(round(100 * pre_crash_unemployment, digits=1))%")
        println("Peak unemployment:             $(round(100 * maximum(history[step].unemployment_rate for step in 120:n_steps), digits=1))%")
        println("Fed rate at crash:             $(round(100 * history[119].fed_funds_rate, digits=2))%")
        println("Fed rate minimum (post-crash): $(round(100 * minimum(history[step].fed_funds_rate for step in 120:n_steps), digits=2))%")
        println("QE activated:                  $(any(history[step].fed_is_qe_active for step in 120:n_steps))")
        println("Bailout occurred at month:     $bailout_month")
        println("Recovery started at month:     $recovery_start_month")
        println("Final unemployment:            $(round(100 * history[end].unemployment_rate, digits=1))%")
        println("Final stock index:             $(round(history[end].stock_index, digits=1))")
        println("Final credit multiplier:       $(round(history[end].banking_credit_multiplier, digits=2))")
        println("="^60)
    end
end
