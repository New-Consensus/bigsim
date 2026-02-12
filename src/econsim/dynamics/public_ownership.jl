# Public Ownership Dynamics
# Implements nationalization triggers, hours reduction, and public firm behavior

"""
    run_nationalization_phase!(firms, govt, cbank, po_params, sector_params, current_step)

Check for firms meeting nationalization criteria and convert them to public ownership.
Called as Phase 14b in step.jl, after firm dynamics.

Criteria: high AI adoption AND high profit margin (firm has become highly automated
and highly profitable — a candidate for public conversion).
"""
function run_nationalization_phase!(
    firms::Vector{Firm},
    govt,  # Government struct
    cbank, # CommercialBank — to handle loan conversion
    po_params::PublicOwnershipParams,
    sector_params::SectorParams,
    current_step::Int
)
    !po_params.enabled && return 0

    nationalized_count = 0
    active_private = filter(f -> f.is_active && f.owner == :private, firms)

    for f in active_private
        nationalized_count >= po_params.nationalization_rate && break

        # Check triggers: high AI adoption AND high profit margin
        adoption_ok = f.ai_adoption_level >= po_params.nationalization_adoption_threshold
        revenue = max(f.revenue, 1.0)
        profit_margin = f.profit / revenue
        profit_ok = profit_margin >= po_params.nationalization_profit_threshold

        if adoption_ok && profit_ok
            # Nationalize this firm
            f.owner = :public

            # Set markup to near-cost
            f.markup = po_params.public_markup

            # Convert existing commercial bank loans to government debt
            total_firm_debt = f.loan_balance + f.investment_loan
            if total_firm_debt > 0
                write_off_loan!(cbank, total_firm_debt)
                f.loan_balance = 0.0
                f.investment_loan = 0.0
                govt.debt += total_firm_debt
            end

            nationalized_count += 1
        end
    end

    return nationalized_count
end

"""
    update_public_firm_hours!(firms, po_params)

Public firms reduce hours_per_worker instead of firing workers when
productivity increases from AI adoption. Called during Phase 7 override.
"""
function update_public_firm_hours!(firms::Vector{Firm}, po_params::PublicOwnershipParams)
    !po_params.enabled && return

    for f in firms
        f.owner != :public && continue
        !f.is_active && continue

        # Target hours: inversely proportional to AI-driven productivity
        if f.ai_adoption_level > 0
            # Pre-AI baseline: 1.0 hours
            # With AI: hours = 1.0 / effective_productivity_boost
            # But capped at min_hours
            effective_boost = 1.0 + (f.ai_adoption_level * 3.0)
            f.target_hours = max(po_params.min_hours, 1.0 / effective_boost)
        end

        # Gradually move toward target hours
        hours_gap = f.target_hours - f.hours_per_worker
        f.hours_per_worker += hours_gap * po_params.hours_reduction_speed
        f.hours_per_worker = clamp(f.hours_per_worker, po_params.min_hours, 1.0)
    end
end
