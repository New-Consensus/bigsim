# Firm Dynamics for economic simulation
# Implements firm entry, exit, and bankruptcy

using Random

@inline function _firm_age_bucket(age::Int)::Symbol
    if age <= 12
        return :bucket_0_12
    elseif age <= 60
        return :bucket_13_60
    end
    return :bucket_61_plus
end

function _count_firms_by_sector(firms::Vector{Firm}; active_only::Bool = false)
    private = 0
    contractor = 0
    nonprofit = 0
    government = 0
    religious = 0
    self_employed = 0
    for f in firms
        if active_only && !f.is_active
            continue
        end
        if f.sector == :private
            private += 1
        elseif f.sector == :contractor
            contractor += 1
        elseif f.sector == :nonprofit
            nonprofit += 1
        elseif f.sector == :government
            government += 1
        elseif f.sector == :religious
            religious += 1
        elseif f.sector == :self_employed
            self_employed += 1
        end
    end
    return (
        private = private,
        contractor = contractor,
        nonprofit = nonprofit,
        government = government,
        religious = religious,
        self_employed = self_employed,
    )
end

function _count_firms_by_age_bucket(firms::Vector{Firm}; active_only::Bool = false)
    bucket_0_12 = 0
    bucket_13_60 = 0
    bucket_61_plus = 0
    for f in firms
        if active_only && !f.is_active
            continue
        end
        bucket = _firm_age_bucket(f.age)
        if bucket == :bucket_0_12
            bucket_0_12 += 1
        elseif bucket == :bucket_13_60
            bucket_13_60 += 1
        else
            bucket_61_plus += 1
        end
    end
    return (
        bucket_0_12 = bucket_0_12,
        bucket_13_60 = bucket_13_60,
        bucket_61_plus = bucket_61_plus,
    )
end

function _allocate_entry_sector_budgets(
    max_new_firms::Int,
    active_counts,
    exits_by_sector,
    params::FirmDynamicsParams,
    econ_params::EconomyParams,
)
    max_new_firms <= 0 && return (
        private = 0,
        contractor = 0,
        nonprofit = 0,
        government = 0,
        religious = 0,
    )

    sp = econ_params.sector_params
    # Phase 7 Step 2 bounded rollout: start composition targeting on
    # dynamically-viable private/contractor cohorts only. Public/nonprofit/
    # religious replenishment will be introduced with dedicated financing rules.
    share_sum = max(
        sp.private_employment_share + sp.contractor_employment_share,
        1.0e-9,
    )

    target_private_share = sp.private_employment_share / share_sum
    target_contractor_share = sp.contractor_employment_share / share_sum
    target_nonprofit_share = 0.0
    target_government_share = 0.0
    target_religious_share = 0.0

    active_entry_eligible = max(
        active_counts.private +
        active_counts.contractor +
        active_counts.nonprofit +
        active_counts.government +
        active_counts.religious,
        1,
    )

    target_private = round(Int, active_entry_eligible * target_private_share)
    target_contractor = round(Int, active_entry_eligible * target_contractor_share)
    target_nonprofit = 0
    target_government = 0
    target_religious = 0

    # Preserve bounded entry with three channels:
    # replacement (recent exits), expansion (target-share deficits), and floor.
    private_score =
        params.entry_replacement_weight * exits_by_sector.private +
        params.entry_expansion_weight * max(0, target_private - active_counts.private) +
        params.entry_floor_weight * target_private_share
    contractor_score =
        params.entry_replacement_weight * exits_by_sector.contractor +
        params.entry_expansion_weight * max(0, target_contractor - active_counts.contractor) +
        params.entry_floor_weight * target_contractor_share
    nonprofit_score =
        params.entry_floor_weight * target_nonprofit_share
    government_score =
        params.entry_floor_weight * target_government_share
    religious_score =
        params.entry_floor_weight * target_religious_share

    scores = [private_score, contractor_score, nonprofit_score, government_score, religious_score]
    total_score = sum(scores)
    if total_score <= 0.0
        return (
            private = max_new_firms,
            contractor = 0,
            nonprofit = 0,
            government = 0,
            religious = 0,
        )
    end

    raw_budget = [max_new_firms * s / total_score for s in scores]
    budgets = [floor(Int, b) for b in raw_budget]
    used_budget = sum(budgets)
    remainder = max_new_firms - used_budget

    if remainder > 0
        order = sortperm([raw_budget[i] - budgets[i] for i in eachindex(raw_budget)], rev = true)
        for idx in order[1:remainder]
            budgets[idx] += 1
        end
    end

    # Keep at least one private-sector attempt when any entry is possible.
    if budgets[1] == 0 && max_new_firms > 0
        donor_idx = argmax(budgets)
        if budgets[donor_idx] > 0
            budgets[donor_idx] -= 1
            budgets[1] += 1
        else
            budgets[1] = 1
        end
    end

    # Bound contractor cohort expansion to avoid overshooting debt-sensitive
    # contractor/public-demand channels in one period.
    contractor_cap = max(1, round(Int, max_new_firms * 0.25))
    if budgets[2] > contractor_cap
        spill = budgets[2] - contractor_cap
        budgets[2] = contractor_cap
        budgets[1] += spill
    end

    return (
        private = budgets[1],
        contractor = budgets[2],
        nonprofit = budgets[3],
        government = budgets[4],
        religious = budgets[5],
    )
end

@inline function _bounded_relief_from_deficit(
    deficit_ratio::Float64,
    max_relief::Float64,
    half_saturation::Float64,
)::Float64
    max_relief <= 1.0 && return 1.0
    deficit = max(0.0, deficit_ratio)
    sat = max(half_saturation, 1.0e-9)
    return 1.0 + (max_relief - 1.0) * deficit / (deficit + sat)
end

function _sector_exit_relief_factors(
    firms::Vector{Firm},
    params::FirmDynamicsParams,
    econ_params::EconomyParams,
)
    active_counts = _count_firms_by_sector(firms; active_only = true)
    active_private_contractor = max(active_counts.private + active_counts.contractor, 1)
    sp = econ_params.sector_params
    target_share_sum = max(sp.private_employment_share + sp.contractor_employment_share, 1.0e-9)

    target_private_share = sp.private_employment_share / target_share_sum
    target_contractor_share = sp.contractor_employment_share / target_share_sum
    target_private = max(1, round(Int, active_private_contractor * target_private_share))
    target_contractor = max(1, round(Int, active_private_contractor * target_contractor_share))

    private_deficit_ratio = max(0, target_private - active_counts.private) / target_private
    contractor_deficit_ratio = max(0, target_contractor - active_counts.contractor) / target_contractor

    return (
        private = _bounded_relief_from_deficit(
            private_deficit_ratio,
            params.exit_relief_private_max,
            params.exit_relief_deficit_half_saturation,
        ),
        contractor = _bounded_relief_from_deficit(
            contractor_deficit_ratio,
            params.exit_relief_contractor_max,
            params.exit_relief_deficit_half_saturation,
        ),
    )
end

#==============================================================================#
# Firm Exit (Bankruptcy)
#==============================================================================#

"""
    identify_bankrupt_firms(
        firms::Vector{Firm},
        params::FirmDynamicsParams,
        econ_params::EconomyParams,
    ) -> Vector{Firm}

Identify firms that should exit the economy.

# Exit Criteria
1. Negative net worth for 6+ consecutive months
2. No employees and no cash
3. Explicitly marked as inactive
"""
function identify_bankrupt_firms(
    firms::Vector{Firm},
    params::FirmDynamicsParams,
    econ_params::EconomyParams,
)
    bankrupt = Firm[]
    exit_relief = _sector_exit_relief_factors(firms, params, econ_params)

    for f in firms
        # Already inactive
        !f.is_active && continue

        sector_relief = if f.sector == :private
            exit_relief.private
        elseif f.sector == :contractor
            exit_relief.contractor
        else
            1.0
        end
        insolvency_relief_mult = max(
            1.0,
            1.0 + (sector_relief - 1.0) * params.exit_relief_insolvency_weight,
        )
        zero_emp_relief_mult = max(
            1.0,
            1.0 + (sector_relief - 1.0) * params.exit_relief_zero_employee_weight,
        )
        micro_relief_mult = max(
            1.0,
            1.0 + (sector_relief - 1.0) * params.exit_relief_micro_weight,
        )
        
        # === Phase 8: DEBT INSOLVENCY (highest priority) ===
        # Firms marked as insolvent from debt distress are immediately bankrupt
        if f.is_insolvent
            push!(bankrupt, f)
            continue
        end
        
        # === Phase 4: SECTOR-BASED BANKRUPTCY PROTECTION ===
        # Government firms: cannot go bankrupt (publicly funded, essential services)
        if f.sector == :government
            continue
        end
        
        # Religious orgs: cannot go bankrupt (community-sustained institutions)
        # They may shrink but never close entirely
        if f.sector == :religious
            continue
        end
        
        # Nonprofits: extremely hard to bankrupt
        # Only if zero employees AND zero cash for 12+ consecutive months
        if f.sector == :nonprofit
            if length(f.employees) == 0 && f.cash <= 0 && f.months_insolvent >= 12
                push!(bankrupt, f)
            end
            continue  # Skip all other bankruptcy checks for nonprofits
        end
        
        # === Phase 5: Contractor bankruptcy protection ===
        # Contractors with >40% govt contract share get extra time (9 months vs standard)
        # Government contracts come with obligations — can't just shut down mid-contract
        if f.sector == :contractor && f.govt_contract_share > 0.4
            contractor_threshold = max(9, round(Int, 9 * insolvency_relief_mult))
            if f.months_insolvent >= contractor_threshold && firm_net_worth(f) < 0
                push!(bankrupt, f)
            end
            # Skip standard checks — contractor has its own threshold above
            if f.months_insolvent < contractor_threshold
                continue
            end
        end
        
        # === Standard bankruptcy checks (private, contractor, self_employed) ===
        
        # Check bankruptcy conditions
        effective_loss_months = max(
            params.exit_loss_months,
            round(Int, params.exit_loss_months * insolvency_relief_mult),
        )
        if f.months_insolvent >= effective_loss_months
            if firm_net_worth(f) < 0
                push!(bankrupt, f)
            end
        end
        
        # Zombie firms: no employees, no cash, no activity
        if length(f.employees) == 0 && f.cash <= 0 && f.capital_stock <= 0
            push!(bankrupt, f)
            continue
        end
        
        # BUG 29 FIX: Zero-employee firms that persist as passive inventory sellers.
        # A firm with 0 employees has no productive capacity — it can't produce,
        # can't hire (it has no revenue from production to fund wages), and will
        # slowly sell off remaining inventory until it's a shell with just cash.
        # These firms show up as "profitable" (revenue from old inventory, zero
        # costs) and "solvent" (positive cash + net worth), so they never trigger
        # any other exit condition. In reality, a firm without workers either
        # hires people quickly or liquidates.
        #
        # Phase 5 FIX: Self-employed firms get 12 months (not 6) since they are
        # sole proprietorships that take time to re-establish.
        # Regular firms get 6 months.
        base_zero_emp_threshold = f.sector == :self_employed ? 12 : 6
        zero_emp_threshold = max(
            base_zero_emp_threshold,
            round(Int, base_zero_emp_threshold * zero_emp_relief_mult),
        )
        if length(f.employees) == 0 && f.age > zero_emp_threshold
            push!(bankrupt, f)
            continue
        end
        
        # Chronically unviable firms: too small to sustain themselves
        # If a firm has fewer than 3 workers for 24+ months AND is losing money,
        # it should close. Prevents indefinite market fragmentation.
        # Phase 5 FIX: Self-employed are DESIGNED to be 1-person firms.
        # Only apply this check to private/contractor sectors.
        if f.sector in (:private, :contractor)
            micro_unviable_age_threshold = max(24, round(Int, 24 * micro_relief_mult))
            if length(f.employees) <= 2 && f.age > micro_unviable_age_threshold && avg_profit(f) < 0
                push!(bankrupt, f)
            end
        end
    end

    return bankrupt
end

"""
    process_bankruptcy!(
        firm::Firm,
        households::Vector{Household},
        cbank::CommercialBank,
        central_bank::CentralBank
    )

Handle a single firm bankruptcy.

# Actions
1. Fire all employees
2. Apply available cash to creditor repayment (senior to equity)
3. Apply configured collateral recovery on residual defaults
4. Write off only remaining principal shortfall
5. Mark firm as inactive and distribute residual equity cash
"""
function process_bankruptcy!(
    firm::Firm,
    households::Vector{Household},
    cbank::CommercialBank,
    central_bank::CentralBank;
    labor_params::LaborForceParams = LaborForceParams(),
    firm_default_recovery_rate::Float64 = 0.0,
    rng::AbstractRNG = Random.default_rng(),
)
    # PERFORMANCE: Use direct vector indexing (h.id == vector index)
    n_hh = length(households)
    # Phase 3: Align bankruptcy displacement feedback with labor-state contract
    # semantics; caregiver households are non-participants for U3/LFPR.
    n_employed_now = count(h -> h.labor_status == :employed, households)
    n_unemployed_now = count(h -> h.labor_status == :unemployed, households)
    labor_force_now = n_employed_now + n_unemployed_now
    u3_now = labor_force_now > 0 ? n_unemployed_now / labor_force_now : 0.0
    lfpr_now = labor_force_now / max(n_hh, 1)
    u3_gap = max(0.0, u3_now - labor_params.feasible_u3_ceiling)
    caregiver_unemployment_risk = 1.0 / (1.0 + labor_params.feasibility_feedback_gain * u3_gap)^2
    lfpr_headroom = max(0.0, lfpr_now - labor_params.feasible_lfpr_floor_emergency)
    lfpr_headroom_scale = clamp(lfpr_headroom / 0.05, 0.0, 1.0)
    displacement_to_discouraged_prob = clamp(
        (1.0 - caregiver_unemployment_risk) * lfpr_headroom_scale,
        0.0,
        0.95,
    )
    _route_discouraged(worker_id::Int, p::Float64) = begin
        p <= 0.0 && return false
        p >= 1.0 && return true
        bucket = mod(worker_id * 7919 + 104729, 10_000) / 10_000
        return bucket < p
    end
    
    # Fire all employees
    for emp_id in firm.employees
        if 1 <= emp_id <= n_hh
            h = households[emp_id]
            h.employed = false
            # Under severe U3 stress, route part of bankruptcy displacement to
            # discouraged (bounded by LFPR emergency-floor headroom) to avoid
            # unemployment-stock blowups from concentrated exit events.
            if h.labor_status == :caregiver
                if _route_discouraged(h.id, displacement_to_discouraged_prob)
                    h.labor_status = :discouraged
                else
                    h.labor_status = _route_discouraged(h.id + 17, 1.0 - caregiver_unemployment_risk) ? :discouraged : :unemployed
                end
            else
                h.labor_status = _route_discouraged(h.id, displacement_to_discouraged_prob) ? :discouraged : :unemployed
            end
            h.employer_id = nothing
            h.wage = 0.0
            # Don't reset months_unemployed - they just became unemployed
        end
    end
    empty!(firm.employees)
    
    # BUG 14 FIX + Phase 6 credit-depth repair:
    # Creditors are senior to shareholders. Use available firm cash to repay
    # bank principal first, then write off only the residual debt shortfall.
    # Writing off full balances before applying cash overstates bank losses,
    # erodes bank capital, and can mechanically shut down lending capacity.
    available_cash = max(0.0, firm.cash)
    wc_debt = max(0.0, firm.loan_balance)
    inv_debt = max(0.0, firm.investment_loan)
    total_debt = wc_debt + inv_debt
    
    if total_debt > 0 && available_cash > 0
        debt_repayment = min(available_cash, total_debt)
        wc_share = wc_debt / total_debt
        wc_principal_paid = debt_repayment * wc_share
        inv_principal_paid = debt_repayment - wc_principal_paid

        if wc_principal_paid > 0
            firm.loan_balance = max(0.0, firm.loan_balance - wc_principal_paid)
            receive_segmented_loan_payment!(cbank, wc_principal_paid, 0.0, :working_capital)
        end
        if inv_principal_paid > 0
            firm.investment_loan = max(0.0, firm.investment_loan - inv_principal_paid)
            receive_segmented_loan_payment!(cbank, inv_principal_paid, 0.0, :investment)
        end

        firm.cash = max(0.0, firm.cash - debt_repayment)
    end

    # Apply residual collateral recovery before loss recognition. Recovery only
    # affects defaulted principal resolution; remaining shortfall is written off.
    recovery_rate = clamp(firm_default_recovery_rate, 0.0, 1.0)
    if recovery_rate > 0.0
        if firm.loan_balance > 0
            wc_recovered = recover_segmented_loan!(
                cbank,
                firm.loan_balance * recovery_rate,
                :working_capital
            )
            firm.loan_balance = max(0.0, firm.loan_balance - wc_recovered)
        end
        if firm.investment_loan > 0
            inv_recovered = recover_segmented_loan!(
                cbank,
                firm.investment_loan * recovery_rate,
                :investment
            )
            firm.investment_loan = max(0.0, firm.investment_loan - inv_recovered)
        end
    end

    # Write off residual balances through CommercialBank.
    if firm.loan_balance > 0
        write_off_segmented_loan!(cbank, firm.loan_balance, :working_capital)
        firm.loan_balance = 0.0
    end
    if firm.investment_loan > 0
        write_off_segmented_loan!(cbank, firm.investment_loan, :investment)
        firm.investment_loan = 0.0
    end

    # Any cash left after senior creditor repayment goes to shareholders.
    liquidation_value = max(0.0, firm.cash)
    
    # Liquidate remaining assets to shareholders (households).
    # After debt repayment, any remaining cash goes to shareholders.
    # This prevents money destruction and keeps the circular flow intact.
    if liquidation_value > 0 && !isempty(households)
        # Distribute to all households proportionally to wealth (shareholders)
        total_hh_wealth = sum((max(h.wealth, 1.0) for h in households); init=1.0)
        for h in households
            share = max(h.wealth, 1.0) / total_hh_wealth
            payout = liquidation_value * share
            h.wealth += payout
        end
    end
    
    # Zero out firm
    firm.cash = 0.0
    firm.inventory = 0.0
    firm.capital_stock = 0.0
    firm.revenue = 0.0
    firm.profit = 0.0
    firm.is_active = false
    firm.target_employees = 0
end

"""
    process_firm_exits!(
        firms::Vector{Firm},
        households::Vector{Household},
        cbank::CommercialBank,
        central_bank::CentralBank,
        params::FirmDynamicsParams
    ) -> Int

Process all firm bankruptcies this period.

Returns exit totals with sector and age-bucket decomposition for diagnostics.
"""
function process_firm_exits!(
    firms::Vector{Firm},
    households::Vector{Household},
    cbank::CommercialBank,
    central_bank::CentralBank,
    params::FirmDynamicsParams,
    econ_params::EconomyParams;
    labor_params::LaborForceParams = LaborForceParams(),
    firm_default_recovery_rate::Float64 = 0.0,
    rng::AbstractRNG = Random.default_rng(),
)
    bankrupt_firms = identify_bankrupt_firms(firms, params, econ_params)
    # Phase 3: Near the U3/LFPR hard-feasibility frontier, smooth concentrated
    # bankruptcy waves so one-period displacement spikes do not push U3 above
    # the hard contract ceiling while LFPR headroom is nearly exhausted.
    if !isempty(bankrupt_firms)
        n_hh = max(length(households), 1)
        n_employed_status = count(h -> h.labor_status == :employed, households)
        n_unemployed_status = count(h -> h.labor_status == :unemployed, households)
        labor_force_now = n_employed_status + n_unemployed_status
        u3_now = labor_force_now > 0 ? n_unemployed_status / labor_force_now : 0.0
        lfpr_now = labor_force_now / n_hh
        u3_gap = max(0.0, u3_now - labor_params.feasible_u3_ceiling)
        u3_emergency_pressure = clamp(
            u3_gap / max(0.35 - labor_params.feasible_u3_ceiling, 1.0e-9),
            0.0,
            1.0,
        )
        if u3_emergency_pressure > 0.0 &&
           lfpr_now < (labor_params.feasible_lfpr_floor_emergency + 0.03)
            lfpr_safety = clamp(
                (lfpr_now - labor_params.feasible_lfpr_floor_emergency) / 0.03,
                0.0,
                1.0,
            )
            execution_share = 1.0 - 1.20 * u3_emergency_pressure * (1.0 - lfpr_safety)
            n_to_process = clamp(
                floor(Int, length(bankrupt_firms) * execution_share),
                0,
                length(bankrupt_firms),
            )
            if n_to_process < length(bankrupt_firms)
                sort!(bankrupt_firms; by = f -> (-f.months_insolvent, f.id))
                bankrupt_firms = bankrupt_firms[1:n_to_process]
            end
        end
    end
    
    for firm in bankrupt_firms
        process_bankruptcy!(
            firm,
            households,
            cbank,
            central_bank;
            labor_params = labor_params,
            firm_default_recovery_rate = firm_default_recovery_rate,
            rng = rng,
        )
    end
    
    exits_by_sector = _count_firms_by_sector(bankrupt_firms)
    exits_by_age_bucket = _count_firms_by_age_bucket(bankrupt_firms)
    return (
        n_exits = length(bankrupt_firms),
        exits_by_sector = exits_by_sector,
        exits_by_age_bucket = exits_by_age_bucket,
    )
end

#==============================================================================#
# Firm Entry
#==============================================================================#

"""
    calculate_industry_profit_rate(firms::Vector{Firm}) -> Float64

Calculate average profit rate across active firms.
This signals opportunity for new entrants.
"""
function calculate_industry_profit_rate(firms::Vector{Firm})
    active = filter(f -> f.is_active && f.capital_stock > 0, firms)
    isempty(active) && return 0.0
    
    total_profit = sum(avg_profit(f) for f in active)
    total_capital = sum(f.capital_stock for f in active)
    
    total_capital <= 0 && return 0.0
    return total_profit / total_capital
end

"""
    can_create_new_firm(
        firms::Vector{Firm},
        households::Vector{Household},
        cbank::CommercialBank,
        params::FirmDynamicsParams;
        govt_debt_ratio::Float64 = 0.0  # Pass current debt ratio for emergency lending
    ) -> Tuple{Bool, Symbol}  # Returns (can_create, financing_type)

Check if conditions are favorable for new firm entry.

# Entry Conditions (ANY of these trigger entry opportunity)
A) Traditional: Industry profit rate above threshold (lagged signal)
B) Supply shortage: High capacity utilization + low inventory (immediate signal)
C) Crisis response: Firm count critically low (ecosystem collapse prevention)

# Financing Types
- :bank - Normal commercial bank lending
- :emergency - Government-backed emergency lending (when bank weak but economy needs firms)
- :none - No financing available

PLUS these must all be true:
1. Credit available (bank OR government emergency)
2. Unemployment above minimum (labor available)
3. Not at firm population cap
"""
function can_create_new_firm(
    firms::Vector{Firm},
    households::Vector{Household},
    cbank::CommercialBank,
    params::FirmDynamicsParams;
    govt_debt_ratio::Float64 = 0.0
)
    # Check firm count (hard cap)
    active_count = count(f -> f.is_active, firms)
    # max_firms=0 means auto: scale with household count.
    # Target: ~12 households per firm (avg firm size). Allow 50% headroom.
    # This prevents runaway firm creation while scaling properly.
    n_hh = length(households)
    effective_max = params.max_firms > 0 ? params.max_firms : max(120, round(Int, n_hh / 8))
    active_count >= effective_max && return (false, :none)
    
    # Check labor availability — need enough unemployed to staff a new firm
    n_unemployed = count(h -> !h.employed, households)
    unemployment_rate = n_unemployed / max(length(households), 1)
    unemployment_rate < params.min_unemployment_for_entry && return (false, :none)
    
    # Must have enough actual unemployed workers to fill the firm
    n_unemployed < params.min_firm_employees && return (false, :none)
    
    # === CREDIT AVAILABILITY ===
    credit_available = lending_capacity(cbank)
    has_bank_credit = credit_available >= params.min_entry_credit
    
    # Emergency government-backed lending only for genuine crises
    # Scale thresholds with firm population
    total_firms_for_crisis = length(firms)
    critical_firm_shortage = active_count < max(40, round(Int, total_firms_for_crisis * 0.4))
    severe_crisis = active_count < max(20, round(Int, total_firms_for_crisis * 0.2))
    emergency_available = severe_crisis || (critical_firm_shortage && govt_debt_ratio < 3.0)
    
    if !has_bank_credit && !emergency_available
        return (false, :none)
    end
    
    financing_type = has_bank_credit ? :bank : :emergency
    
    # === OPPORTUNITY SIGNALS (need at least one) ===
    
    # Signal A: Industry profitability (lagged, traditional)
    profit_rate = calculate_industry_profit_rate(firms)
    profit_signal = profit_rate >= params.entry_profit_threshold
    
    # Signal B: Supply shortage (immediate) — TIGHTENED
    # Requires STRONG supply shortage, not just marginal
    active_firms = filter(f -> f.is_active, firms)
    if !isempty(active_firms)
        avg_util = sum(f.capacity_utilization for f in active_firms) / length(active_firms)
        total_inventory = sum(f.inventory for f in active_firms; init=0.0)
        total_sales = sum(f.sales for f in active_firms; init=1.0)
        inventory_months = total_inventory / max(total_sales, 1.0)
        supply_shortage_signal = avg_util > 0.95 && inventory_months < 0.5
    else
        supply_shortage_signal = true  # No firms = definitely need entry!
    end
    
    # Signal C: High unemployment + few firms
    # Only when unemployment is genuinely high AND firm count is low
    # Scale with firm population size (was hardcoded 70).
    high_unemployment_signal = unemployment_rate > 0.12 && active_count < max(70, round(Int, length(firms) * 0.7))
    
    # Signal D: CRITICAL - firm count is dangerously low (ecosystem collapse)
    # Scale threshold with initial firm population (was hardcoded 30).
    min_healthy_firms = max(30, round(Int, length(firms) * 0.3))
    ecosystem_crisis = active_count < min_healthy_firms
    
    # Signal E: Phase 5 — Moderate unemployment creates entrepreneurship opportunity
    # When unemployment is above frictional AND industry is profitable, new firms enter.
    # Requires BOTH conditions: labor available + profitable opportunity.
    # Without profit check, firms enter during recessions and fragment demand further.
    moderate_unemployment_signal = unemployment_rate > 0.05 && profit_rate > 0.01 && active_count < effective_max
    
    # Need at least one signal
    if !profit_signal && !supply_shortage_signal && !high_unemployment_signal && !ecosystem_crisis && !moderate_unemployment_signal
        return (false, :none)
    end
    
    return (true, financing_type)
end

"""
    create_new_firm(
        firms::Vector{Firm},
        cbank::CommercialBank,
        params::FirmDynamicsParams,
        econ_params::EconomyParams;
        financing_type::Symbol = :bank
    ) -> Firm

Create a new firm with startup loan.

New firms:
- Get modest startup capital
- Receive a startup loan (from bank or government emergency fund)
- Start small (target employees = min_firm_employees)
- Copy average industry characteristics

# Financing Types
- :bank - Normal commercial bank loan
- :emergency - Government emergency fund (direct cash injection, no loan)
"""
function create_new_firm(
    firms::Vector{Firm},
    cbank::CommercialBank,
    params::FirmDynamicsParams,
    econ_params::EconomyParams;
    financing_type::Symbol = :bank,
    entry_sector::Symbol = :private,
    rng::AbstractRNG = Random.default_rng(),
)
    active = filter(f -> f.is_active, firms)
    
    # Calculate industry averages for new firm parameters
    if !isempty(active)
        avg_wage = sum(f.wage_offer for f in active) / length(active)
        avg_price = sum(f.price for f in active) / length(active)
        avg_productivity = sum(f.productivity for f in active) / length(active)
        avg_markup = sum(f.markup for f in active) / length(active)
    else
        avg_wage = econ_params.base_wage
        avg_price = (econ_params.base_wage / max(econ_params.base_productivity, 1e-6)) * (1.0 + econ_params.base_markup)
        avg_productivity = econ_params.base_productivity
        avg_markup = econ_params.base_markup
    end
    
    # Generate new firm ID
    max_id = maximum(f.id for f in firms; init=0)
    new_id = max_id + 1
    
    # Financing depends on type
    actual_loan = 0.0
    starting_cash = params.startup_cash

    if financing_type == :bank
        # Normal bank loan
        startup_loan = params.startup_cash * 2
        actual_loan = make_segmented_loan!(cbank, startup_loan, :investment)
        starting_cash += actual_loan
    else  # :emergency
        # Government emergency fund - direct capital injection, no debt
        # Firm gets 2x startup cash as equity, not debt
        starting_cash = params.startup_cash * 2.0
        actual_loan = 0.0  # No debt burden
    end
    
    # Create new firm
    new_firm = Firm(
        id = new_id,
        cash = starting_cash,
        age = 0,
        employees = Int[],
        target_employees = params.min_firm_employees,
        wage_offer = avg_wage * 0.95,  # Slightly below market to start
        price = avg_price,
        productivity = avg_productivity * (0.9 + 0.2 * rand(rng)),  # Some variation
        markup = avg_markup,
        capital_stock = params.startup_capital,
        capital_utilization = 0.0,
        investment = 0.0,
        investment_loan = actual_loan,  # Only set if bank loan
        retained_earnings = financing_type == :emergency ? params.startup_cash : 0.0,  # Emergency = equity
        production_capacity = 0.0,
        capacity_utilization = 0.0,
        inventory = 0.0,
        sales = 0.0,
        sales_history = Float64[],
        expected_demand = avg_productivity * params.min_firm_employees,  # Initial estimate
        revenue = 0.0,
        costs = 0.0,
        profit = 0.0,
        profit_history = Float64[],
        loan_balance = 0.0,
        interest_due = 0.0,
        months_insolvent = 0,
        sector = entry_sector,  # Phase 5: sector-aware entry
        is_contractor = entry_sector == :contractor,
        is_active = true
    )
    
    # Self-employed firms are single-person operations
    if entry_sector == :self_employed
        new_firm.target_employees = 1
        new_firm.markup = 0.10
    end
    
    return new_firm
end

"""
    process_firm_entry!(
        firms::Vector{Firm},
        households::Vector{Household},
        cbank::CommercialBank,
        params::FirmDynamicsParams,
        econ_params::EconomyParams;
        rng::AbstractRNG = Random.default_rng(),
        govt_debt_ratio::Float64 = 0.0
    ) -> NamedTuple{(:new_firms, :emergency_spending), Tuple{Int, Float64}}

Process potential firm entry this period.

Returns creation counts plus composition diagnostics for entry attempts/successes.
"""
function process_firm_entry!(
    firms::Vector{Firm},
    households::Vector{Household},
    cbank::CommercialBank,
    params::FirmDynamicsParams,
    econ_params::EconomyParams;
    rng::AbstractRNG = Random.default_rng(),
    govt_debt_ratio::Float64 = 0.0,
    exits_by_sector = (
        private = 0,
        contractor = 0,
        nonprofit = 0,
        government = 0,
        religious = 0,
        self_employed = 0,
    ),
)
    active_count = count(f -> f.is_active, firms)
    
    # Base entry: at most 1-2 firms per period in normal times
    # Only crisis modes allow more. Scale thresholds with firm population.
    total_firms_count = length(firms)
    crisis_threshold = max(30, round(Int, total_firms_count * 0.3))
    recovery_threshold = max(60, round(Int, total_firms_count * 0.6))
    if active_count < crisis_threshold
        # Crisis mode: aggressive entry to rebuild
        max_new_firms = max(3, round(Int, active_count * params.entry_rate * 2))
    elseif active_count < recovery_threshold
        # Recovery mode
        max_new_firms = max(2, round(Int, active_count * params.entry_rate))
    else
        # Normal mode: slow, realistic entry (1-2 firms/month max)
        max_new_firms = max(1, round(Int, active_count * params.entry_rate))
    end

    # Diminishing returns as firm count approaches capacity
    # Harder to enter as market gets more crowded
    # Key insight: More firms don't create more demand — they fragment it.
    # Each new firm steals demand from existing ones, making all firms smaller.
    # Scale ideal firm count based on total (not just active) to match initialization.
    n_households = length(households)
    total_firm_count = length(firms)
    ideal_firm_count = max(total_firm_count, n_households ÷ 10)
    if active_count > ideal_firm_count * 0.9  # Start throttling at 90% of ideal
        # Strong crowding: quadratic penalty as firm count exceeds ideal
        excess_ratio = (active_count - ideal_firm_count * 0.9) / (ideal_firm_count * 0.5)
        crowding_factor = max(0.0, 1.0 - excess_ratio^2)
        max_new_firms = max(0, round(Int, max_new_firms * crowding_factor))
        if max_new_firms == 0
            return (
                new_firms = 0,
                emergency_spending = 0.0,
                entry_attempts_total = 0,
                entry_attempts_private = 0,
                entry_attempts_contractor = 0,
                entry_attempts_nonprofit = 0,
                entry_attempts_government = 0,
                entry_attempts_religious = 0,
                entry_attempts_self_employed = 0,
                entries_private = 0,
                entries_contractor = 0,
                entries_nonprofit = 0,
                entries_government = 0,
                entries_religious = 0,
                entries_self_employed = 0,
            )
        end
    end

    new_firms_created = 0
    emergency_spending = 0.0
    entry_attempts_total = 0
    entry_attempts_private = 0
    entry_attempts_contractor = 0
    entry_attempts_nonprofit = 0
    entry_attempts_government = 0
    entry_attempts_religious = 0
    entry_attempts_self_employed = 0
    entries_private = 0
    entries_contractor = 0
    entries_nonprofit = 0
    entries_government = 0
    entries_religious = 0
    entries_self_employed = 0
    
    active_counts = _count_firms_by_sector(firms; active_only = true)
    entry_budgets = _allocate_entry_sector_budgets(
        max_new_firms,
        active_counts,
        exits_by_sector,
        params,
        econ_params,
    )
    entry_attempt_plan = Symbol[]
    append!(entry_attempt_plan, fill(:private, entry_budgets.private))
    append!(entry_attempt_plan, fill(:contractor, entry_budgets.contractor))
    # Keep non-private cohorts out of dynamic entry until financing/flow
    # semantics are explicitly modeled for those sectors.
    shuffle!(rng, entry_attempt_plan)

    for entry_sector in entry_attempt_plan
        can_enter, financing_type = can_create_new_firm(
            firms, households, cbank, params;
            govt_debt_ratio = govt_debt_ratio
        )
        
        if !can_enter
            break
        end

        entry_attempts_total += 1
        if entry_sector == :private
            entry_attempts_private += 1
        elseif entry_sector == :contractor
            entry_attempts_contractor += 1
        elseif entry_sector == :nonprofit
            entry_attempts_nonprofit += 1
        elseif entry_sector == :government
            entry_attempts_government += 1
        elseif entry_sector == :religious
            entry_attempts_religious += 1
        end

        # Entry probability — lower in normal times, higher in crisis.
        base_entry_prob = if active_count < crisis_threshold
            0.8  # Crisis: most attempts succeed
        elseif active_count < recovery_threshold
            0.5  # Recovery: even odds
        else
            0.40  # Normal: 40% of attempts succeed
        end
        sector_prob_mult = if entry_sector == :private
            1.00
        elseif entry_sector == :contractor
            0.95
        elseif entry_sector == :nonprofit
            0.90
        elseif entry_sector == :government
            0.85
        else
            0.85
        end
        entry_prob = clamp(base_entry_prob * sector_prob_mult, 0.05, 0.90)

        if rand(rng) < entry_prob
            new_firm = create_new_firm(
                firms, cbank, params, econ_params;
                financing_type = financing_type,
                entry_sector = entry_sector,
                rng = rng,
            )
            push!(firms, new_firm)
            new_firms_created += 1
            if entry_sector == :private
                entries_private += 1
            elseif entry_sector == :contractor
                entries_contractor += 1
            elseif entry_sector == :nonprofit
                entries_nonprofit += 1
            elseif entry_sector == :government
                entries_government += 1
            elseif entry_sector == :religious
                entries_religious += 1
            end

            if financing_type == :emergency
                emergency_spending += params.startup_cash * 2.0
            end
        end
    end
    
    # === Phase 5: Self-employed entry from unemployment ===
    # When unemployment rises, more people become self-employed (freelancing).
    # This is a natural counter-cyclical mechanism.
    n_unemployed_entry = count(h -> !h.employed, households)
    unemp_rate_entry = n_unemployed_entry / max(length(households), 1)
    active_self_employed = count(f -> f.is_active && f.sector == :self_employed, firms)
    
    max_self_employed = max(20, round(Int, length(households) * 0.003))  # Scale with pop
    if unemp_rate_entry > 0.03 && active_self_employed < max_self_employed
        # Higher unemployment -> more self-employment creation
        # Base: 1 new self-employed per month when unemp > 5%
        # Extra: +1 for every 2% above 5%
        n_new_se = 1 + floor(Int, (unemp_rate_entry - 0.03) / 0.02)
        n_new_se = min(n_new_se, 3)  # Cap at 3 per month
        n_new_se = min(n_new_se, max_self_employed - active_self_employed)  # Don't exceed cap
        for _ in 1:n_new_se
            entry_attempts_total += 1
            entry_attempts_self_employed += 1
            if rand(rng) < 0.60  # 60% success rate for self-employment
                se_firm = create_new_firm(
                    firms, cbank, params, econ_params;
                    financing_type = :bank,
                    entry_sector = :self_employed,
                    rng = rng,
                )
                push!(firms, se_firm)
                new_firms_created += 1
                entries_self_employed += 1
            end
        end
    end
    
    return (
        new_firms = new_firms_created,
        emergency_spending = emergency_spending,
        entry_attempts_total = entry_attempts_total,
        entry_attempts_private = entry_attempts_private,
        entry_attempts_contractor = entry_attempts_contractor,
        entry_attempts_nonprofit = entry_attempts_nonprofit,
        entry_attempts_government = entry_attempts_government,
        entry_attempts_religious = entry_attempts_religious,
        entry_attempts_self_employed = entry_attempts_self_employed,
        entries_private = entries_private,
        entries_contractor = entries_contractor,
        entries_nonprofit = entries_nonprofit,
        entries_government = entries_government,
        entries_religious = entries_religious,
        entries_self_employed = entries_self_employed,
    )
end

#==============================================================================#
# Firm Dynamics Orchestration
#==============================================================================#

"""
    run_firm_dynamics!(
        economy,
        params::FirmDynamicsParams,
        econ_params::EconomyParams;
        rng::AbstractRNG = Random.default_rng()
    ) -> NamedTuple

Run complete firm dynamics phase (exit then entry).

# Steps
1. Identify and process bankrupt firms
2. Check for and process new firm entry
3. Track emergency government spending for firm creation

Returns statistics about entries and exits plus emergency spending.
"""
function run_firm_dynamics!(
    economy,  # Can't type this as Economy due to circular dependency
    params::FirmDynamicsParams,
    econ_params::EconomyParams;
    labor_params::LaborForceParams = LaborForceParams(),
    firm_default_recovery_rate::Float64 = 0.0,
    rng::AbstractRNG = Random.default_rng()
)
    firms = economy.firms
    households = economy.households
    cbank = economy.commercial_bank
    central_bank = economy.bank
    govt = economy.government
    
    active_before_sector = _count_firms_by_sector(firms; active_only = true)
    active_before_age = _count_firms_by_age_bucket(firms; active_only = true)
    active_before_total = count(f -> f.is_active, firms)

    # Step 1: Process exits
    exit_result = process_firm_exits!(
        firms,
        households,
        cbank,
        central_bank,
        params,
        econ_params;
        labor_params = labor_params,
        firm_default_recovery_rate = firm_default_recovery_rate,
        rng = rng,
    )
    n_exits = exit_result.n_exits
    
    # Step 2: Process entries
    # Calculate debt ratio for emergency lending decisions
    govt_debt_ratio = govt.debt / max(govt.potential_gdp, 1.0)
    unemployment_rate = count(h -> !h.employed, households) / max(length(households), 1)
    active_count = count(f -> f.is_active, firms)

    # Allow entry in more conditions - entrepreneurship should always be possible
    should_allow_entry = true
    
    entry_result = (new_firms = 0, emergency_spending = 0.0)
    if should_allow_entry
        entry_result = process_firm_entry!(
            firms, households, cbank, params, econ_params;
            rng = rng,
            govt_debt_ratio = govt_debt_ratio,
            exits_by_sector = exit_result.exits_by_sector,
        )
    end
    
    n_entries = entry_result.new_firms
    emergency_spending = entry_result.emergency_spending
    
    # Record emergency support as fiscal outlay only.
    # Debt is updated once per step via the authoritative recurrence:
    #   debt_t = debt_{t-1} + (spending_t - revenue_t)
    # Direct debt mutation here would double-count the same flow.
    if emergency_spending > 0
        govt.spending += emergency_spending
    end
    
    # Calculate final statistics
    final_active_count = count(f -> f.is_active, firms)
    active_after_sector = _count_firms_by_sector(firms; active_only = true)
    active_after_age = _count_firms_by_age_bucket(firms; active_only = true)

    # Phase 7 Step 1 diagnostics only: capture composition churn with no behavior change.
    exits_by_sector = exit_result.exits_by_sector
    exits_by_age = exit_result.exits_by_age_bucket
    diag = economy.firm_composition_diagnostics
    diag.active_firms_before = active_before_total
    diag.active_firms_after = final_active_count
    diag.firms_entered_total = n_entries
    diag.firms_exited_total = n_exits
    diag.net_firm_change = n_entries - n_exits
    diag.entry_attempts_total = entry_result.entry_attempts_total

    diag.entry_attempts_private = entry_result.entry_attempts_private
    diag.entry_attempts_contractor = entry_result.entry_attempts_contractor
    diag.entry_attempts_nonprofit = entry_result.entry_attempts_nonprofit
    diag.entry_attempts_government = entry_result.entry_attempts_government
    diag.entry_attempts_religious = entry_result.entry_attempts_religious
    diag.entry_attempts_self_employed = entry_result.entry_attempts_self_employed

    diag.entries_private = entry_result.entries_private
    diag.entries_contractor = entry_result.entries_contractor
    diag.entries_nonprofit = entry_result.entries_nonprofit
    diag.entries_government = entry_result.entries_government
    diag.entries_religious = entry_result.entries_religious
    diag.entries_self_employed = entry_result.entries_self_employed

    diag.exits_private = exits_by_sector.private
    diag.exits_contractor = exits_by_sector.contractor
    diag.exits_nonprofit = exits_by_sector.nonprofit
    diag.exits_government = exits_by_sector.government
    diag.exits_religious = exits_by_sector.religious
    diag.exits_self_employed = exits_by_sector.self_employed

    diag.active_before_private = active_before_sector.private
    diag.active_before_contractor = active_before_sector.contractor
    diag.active_before_nonprofit = active_before_sector.nonprofit
    diag.active_before_government = active_before_sector.government
    diag.active_before_religious = active_before_sector.religious
    diag.active_before_self_employed = active_before_sector.self_employed
    diag.active_after_private = active_after_sector.private
    diag.active_after_contractor = active_after_sector.contractor
    diag.active_after_nonprofit = active_after_sector.nonprofit
    diag.active_after_government = active_after_sector.government
    diag.active_after_religious = active_after_sector.religious
    diag.active_after_self_employed = active_after_sector.self_employed

    diag.age_bucket_before_0_12 = active_before_age.bucket_0_12
    diag.age_bucket_before_13_60 = active_before_age.bucket_13_60
    diag.age_bucket_before_61_plus = active_before_age.bucket_61_plus
    diag.age_bucket_after_0_12 = active_after_age.bucket_0_12
    diag.age_bucket_after_13_60 = active_after_age.bucket_13_60
    diag.age_bucket_after_61_plus = active_after_age.bucket_61_plus
    diag.age_bucket_exits_0_12 = exits_by_age.bucket_0_12
    diag.age_bucket_exits_13_60 = exits_by_age.bucket_13_60
    diag.age_bucket_exits_61_plus = exits_by_age.bucket_61_plus

    before_0_12 = max(diag.age_bucket_before_0_12, 0)
    before_13_60 = max(diag.age_bucket_before_13_60, 0)
    before_61_plus = max(diag.age_bucket_before_61_plus, 0)
    diag.age_bucket_survival_0_12 = before_0_12 > 0 ? clamp((before_0_12 - diag.age_bucket_exits_0_12) / before_0_12, 0.0, 1.0) : 1.0
    diag.age_bucket_survival_13_60 = before_13_60 > 0 ? clamp((before_13_60 - diag.age_bucket_exits_13_60) / before_13_60, 0.0, 1.0) : 1.0
    diag.age_bucket_survival_61_plus = before_61_plus > 0 ? clamp((before_61_plus - diag.age_bucket_exits_61_plus) / before_61_plus, 0.0, 1.0) : 1.0

    denom_after = max(final_active_count, 1)
    diag.age_bucket_share_after_0_12 = diag.age_bucket_after_0_12 / denom_after
    diag.age_bucket_share_after_13_60 = diag.age_bucket_after_13_60 / denom_after
    diag.age_bucket_share_after_61_plus = diag.age_bucket_after_61_plus / denom_after

    # Phase 7 Step 4: explicit monthly reconciliation checks for composition
    # accounting. These are exact integer residuals and should remain zero.
    sector_before_total =
        diag.active_before_private +
        diag.active_before_contractor +
        diag.active_before_nonprofit +
        diag.active_before_government +
        diag.active_before_religious +
        diag.active_before_self_employed
    sector_after_total =
        diag.active_after_private +
        diag.active_after_contractor +
        diag.active_after_nonprofit +
        diag.active_after_government +
        diag.active_after_religious +
        diag.active_after_self_employed
    sector_exits_total =
        diag.exits_private +
        diag.exits_contractor +
        diag.exits_nonprofit +
        diag.exits_government +
        diag.exits_religious +
        diag.exits_self_employed
    entry_attempts_sector_total =
        diag.entry_attempts_private +
        diag.entry_attempts_contractor +
        diag.entry_attempts_nonprofit +
        diag.entry_attempts_government +
        diag.entry_attempts_religious +
        diag.entry_attempts_self_employed
    entries_sector_total =
        diag.entries_private +
        diag.entries_contractor +
        diag.entries_nonprofit +
        diag.entries_government +
        diag.entries_religious +
        diag.entries_self_employed
    age_before_total =
        diag.age_bucket_before_0_12 +
        diag.age_bucket_before_13_60 +
        diag.age_bucket_before_61_plus
    age_after_total =
        diag.age_bucket_after_0_12 +
        diag.age_bucket_after_13_60 +
        diag.age_bucket_after_61_plus
    age_exits_total =
        diag.age_bucket_exits_0_12 +
        diag.age_bucket_exits_13_60 +
        diag.age_bucket_exits_61_plus

    diag.reconcile_total_stock_flow_residual =
        final_active_count - (active_before_total + n_entries - n_exits)
    diag.reconcile_entry_attempts_total_residual =
        diag.entry_attempts_total - entry_attempts_sector_total
    diag.reconcile_entries_total_residual =
        diag.firms_entered_total - entries_sector_total
    diag.reconcile_exits_total_residual =
        diag.firms_exited_total - sector_exits_total
    diag.reconcile_sector_before_total_residual =
        sector_before_total - active_before_total
    diag.reconcile_sector_after_total_residual =
        sector_after_total - final_active_count
    diag.reconcile_sector_exits_total_residual =
        sector_exits_total - n_exits

    diag.reconcile_sector_flow_private_residual =
        diag.active_after_private - (diag.active_before_private + diag.entries_private - diag.exits_private)
    diag.reconcile_sector_flow_contractor_residual =
        diag.active_after_contractor - (diag.active_before_contractor + diag.entries_contractor - diag.exits_contractor)
    diag.reconcile_sector_flow_nonprofit_residual =
        diag.active_after_nonprofit - (diag.active_before_nonprofit + diag.entries_nonprofit - diag.exits_nonprofit)
    diag.reconcile_sector_flow_government_residual =
        diag.active_after_government - (diag.active_before_government + diag.entries_government - diag.exits_government)
    diag.reconcile_sector_flow_religious_residual =
        diag.active_after_religious - (diag.active_before_religious + diag.entries_religious - diag.exits_religious)
    diag.reconcile_sector_flow_self_employed_residual =
        diag.active_after_self_employed - (diag.active_before_self_employed + diag.entries_self_employed - diag.exits_self_employed)

    diag.reconcile_age_before_total_residual = age_before_total - active_before_total
    diag.reconcile_age_after_total_residual = age_after_total - final_active_count
    diag.reconcile_age_exits_total_residual = age_exits_total - n_exits
    diag.reconcile_pass =
        diag.reconcile_total_stock_flow_residual == 0 &&
        diag.reconcile_entry_attempts_total_residual == 0 &&
        diag.reconcile_entries_total_residual == 0 &&
        diag.reconcile_exits_total_residual == 0 &&
        diag.reconcile_sector_before_total_residual == 0 &&
        diag.reconcile_sector_after_total_residual == 0 &&
        diag.reconcile_sector_exits_total_residual == 0 &&
        diag.reconcile_sector_flow_private_residual == 0 &&
        diag.reconcile_sector_flow_contractor_residual == 0 &&
        diag.reconcile_sector_flow_nonprofit_residual == 0 &&
        diag.reconcile_sector_flow_government_residual == 0 &&
        diag.reconcile_sector_flow_religious_residual == 0 &&
        diag.reconcile_sector_flow_self_employed_residual == 0 &&
        diag.reconcile_age_before_total_residual == 0 &&
        diag.reconcile_age_after_total_residual == 0 &&
        diag.reconcile_age_exits_total_residual == 0
    
    return (
        firms_exited = n_exits,
        firms_entered = n_entries,
        net_change = n_entries - n_exits,
        active_firms = final_active_count,
        total_firms = length(firms),
        emergency_spending = emergency_spending
    )
end

#==============================================================================#
# Statistics
#==============================================================================#

"""
    firm_population_statistics(firms::Vector{Firm}) -> NamedTuple

Calculate statistics about the firm population.
"""
function firm_population_statistics(firms::Vector{Firm})
    active = filter(f -> f.is_active, firms)
    
    isempty(active) && return (
        active_firms = 0,
        total_firms = length(firms),
        avg_age = 0.0,
        avg_employees = 0.0,
        avg_capital = 0.0,
        total_employment = 0,
        profitable_firms = 0,
        insolvent_firms = 0
    )
    
    total_employees = sum(length(f.employees) for f in active)
    
    return (
        active_firms = length(active),
        total_firms = length(firms),
        avg_age = sum(f.age for f in active) / length(active),
        avg_employees = total_employees / length(active),
        avg_capital = sum(f.capital_stock for f in active) / length(active),
        total_employment = total_employees,
        profitable_firms = count(f -> avg_profit(f) > 0, active),
        insolvent_firms = count(f -> f.months_insolvent > 0, active)
    )
end
