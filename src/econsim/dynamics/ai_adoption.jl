# AI Adoption Dynamics
# Implements endogenous firm-level AI adoption decisions

using Random

"""
    run_ai_adoption_phase!(
        firms, households, cbank, sector_params, ai_params, current_step;
        rng
    )

Phase 4b: Each firm decides whether to adopt/continue adopting AI.
Called between Phase 4 (Investment) and Phase 5 (Production) in step.jl.

# Decision Logic per firm:
1. Is AI available? (step >= start_period)
2. Has firm already fully adopted? (ai_adoption_level >= 1.0 -> skip)
3. Is firm considering adoption? (random draw against adoption_decision_prob)
4. Is it profitable? (profit_rate > profitability_threshold)
5. Competitor pressure: what fraction of firms in my sector have adopted?
6. If decision=adopt: invest in AI capital, begin/continue adoption ramp

# Adoption Ramp:
- ai_adoption_level increases by 1/learning_curve_months per period
- Productivity boost = base_productivity * (1 + (multiplier - 1) * adoption_level * susceptibility)
- Labor displacement happens naturally via Phase 7 (labor market) through reduced target_employees

# Returns
NamedTuple with (firms_adopting, total_ai_investment, total_displaced)
"""
function run_ai_adoption_phase!(
    firms::Vector{Firm},
    households::Vector{Household},
    cbank,  # CommercialBank
    sector_params::SectorParams,
    ai_params::AIAdoptionParams,
    current_step::Int;
    rng::AbstractRNG = Random.default_rng()
)
    !ai_params.enabled && return (firms_adopting=0, total_ai_investment=0.0, total_displaced=0)
    current_step < ai_params.start_period && return (firms_adopting=0, total_ai_investment=0.0, total_displaced=0)

    # Build sector config lookup
    sector_lookup = Dict(sc.name => sc for sc in sector_params.sectors)

    # Calculate per-sector adoption rates (for competitor pressure)
    sector_adoption = Dict{Symbol, Float64}()
    for sc in sector_params.sectors
        sector_firms = filter(f -> f.is_active && f.sector == sc.name, firms)
        if !isempty(sector_firms)
            sector_adoption[sc.name] = sum(f.ai_adoption_level for f in sector_firms) / length(sector_firms)
        else
            sector_adoption[sc.name] = 0.0
        end
    end

    firms_adopting = 0
    total_ai_investment = 0.0
    total_displaced = 0

    active_firms = filter(f -> f.is_active, firms)

    for f in active_firms
        sc = get(sector_lookup, f.sector, SectorConfig())

        # Already fully adopted — just pay maintenance
        if f.ai_adoption_level >= 1.0
            maintenance = f.ai_capital * ai_params.ai_maintenance_cost_rate
            f.cash -= maintenance
            continue
        end

        # Zero susceptibility = can't adopt (physical services, ai_native already automated)
        sc.ai_susceptibility <= 0.0 && continue

        # --- ADOPTION DECISION ---
        if f.ai_adoption_level == 0.0 && f.ai_adoption_start == 0
            # Not yet adopted and no prior decision — consider it
            rand(rng) > ai_params.adoption_decision_prob && continue

            # Check profitability
            capital = max(f.capital_stock + f.cash, 1.0)
            pr = avg_profit(f) / capital
            profit_ok = pr >= ai_params.profitability_threshold

            # Competitor pressure
            peer_adoption = get(sector_adoption, f.sector, 0.0)
            pressure_ok = peer_adoption > 0.3  # If >30% of sector adopted, pressure mounts

            # Need at least one signal to adopt
            if !profit_ok && !pressure_ok
                continue
            end

            # Weighted decision combining profit signal and competitive pressure
            adoption_score = (profit_ok ? 0.6 : 0.0) + peer_adoption * ai_params.competitor_pressure_weight
            if rand(rng) > adoption_score
                continue
            end

            # Begin adoption
            f.ai_adoption_start = current_step
        end

        # --- ADOPTION RAMP ---
        months_since_start = current_step - f.ai_adoption_start
        target_level = min(1.0, months_since_start / ai_params.learning_curve_months)
        prev_level = f.ai_adoption_level
        f.ai_adoption_level = target_level

        # AI capital investment (proportional to adoption increment)
        level_increment = f.ai_adoption_level - prev_level
        n_workers = length(f.employees)
        workers_to_automate = n_workers * sc.ai_susceptibility * level_increment
        ai_investment = workers_to_automate * ai_params.base_cost_per_worker
        f.ai_capital += ai_investment
        f.cash -= ai_investment
        total_ai_investment += ai_investment

        # Productivity boost (gradual, relative to previous level)
        # effective_boost = 1 + (multiplier - 1) * adoption_level * susceptibility
        prev_boost = 1.0 + (ai_params.ai_productivity_multiplier - 1.0) * prev_level * sc.ai_susceptibility
        new_boost = 1.0 + (ai_params.ai_productivity_multiplier - 1.0) * f.ai_adoption_level * sc.ai_susceptibility
        f.productivity *= new_boost / max(prev_boost, 1.0)

        # Maintenance cost on existing AI capital
        maintenance = f.ai_capital * ai_params.ai_maintenance_cost_rate
        f.cash -= maintenance

        firms_adopting += 1
    end

    # NOTE: Actual worker displacement happens in Phase 7 (labor market) through
    # the normal target_employees mechanism. The AI adoption phase only changes
    # productivity — the labor market responds to the productivity change by
    # reducing target_employees (since fewer workers needed for same output).

    return (firms_adopting=firms_adopting, total_ai_investment=total_ai_investment, total_displaced=total_displaced)
end
