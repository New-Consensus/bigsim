# Simulation step orchestration for economic simulation
# Implements the 7-phase step sequence (refactored from original 14+ phases)

using Random

#==============================================================================#
# Helper Functions
#==============================================================================#

"""
    is_govt_worker(h::Household, firms::Vector{Firm}) -> Bool

Check if a household works for a government-sector firm.
"""
function is_govt_worker(h::Household, firms::Vector{Firm})
    !h.employed && return false
    h.employer_id === nothing && return false
    # Legacy check
    h.employer_id == -1 && return true
    # New sector-based check
    for f in firms
        if f.id == h.employer_id && f.sector == :government
            return true
        end
    end
    return false
end

#==============================================================================#
# Labor Force Transitions (Phase 13: Labor Force Participation)
#==============================================================================#

"""
    process_labor_transitions!(households, firms, labor_params::LaborForceParams, 
                                unemployment_rate_u3::Float64, rng)

Process monthly labor force status transitions:
- employed → caregiver (small random chance, income-neutral)
- caregiver → employed (re-enters active participation)
- unemployed → discouraged (gives up after long unemployment)
- discouraged → unemployed (starts looking again, economy-dependent)

When someone becomes a caregiver: household remains income-continuous under
the partner-income abstraction, but exits labor-force participation metrics.
Discouraged re-entry still joins labor force through `:unemployed`.
"""
function process_labor_transitions!(households, firms, labor_params::LaborForceParams, 
                                     unemployment_rate_u3::Float64, rng)
    # Track current status stocks so transition probabilities can be damped
    # near feasibility boundaries (LFPR/U3), avoiding open-loop drift.
    n_employed = 0
    n_unemployed = 0
    n_caregivers = 0
    n_discouraged = 0
    for h in households
        if h.labor_status == :employed
            n_employed += 1
        elseif h.labor_status == :unemployed
            n_unemployed += 1
        elseif h.labor_status == :caregiver
            n_caregivers += 1
        elseif h.labor_status == :discouraged
            n_discouraged += 1
        end
    end
    n_households = max(length(households), 1)

    function _state_rates()
        labor_force = n_employed + n_unemployed
        lfpr = labor_force / n_households
        # Use current in-function stocks for feedback; external U3 is only fallback.
        u3 = labor_force > 0 ? (n_unemployed / labor_force) : unemployment_rate_u3
        return lfpr, u3
    end

    function _feedback_scale(
        base_prob::Float64;
        adds_labor_force::Bool,
        subtracts_labor_force::Bool,
        raises_u3::Bool,
        improves_u3::Bool = false,
    )
        lfpr, u3 = _state_rates()
        gain = max(labor_params.feasibility_feedback_gain, 0.0)
        nonparticipant_share = (n_caregivers + n_discouraged) / n_households
        low_gap = max(0.0, labor_params.feasible_lfpr_floor - lfpr)
        high_gap = max(0.0, lfpr - labor_params.feasible_lfpr_ceiling)
        u3_gap = max(0.0, u3 - labor_params.feasible_u3_ceiling)

        # Allow temporary LFPR floor relaxation when U3 is far above its
        # feasibility ceiling. This prevents getting trapped at the soft LFPR
        # floor with persistently impossible U3.
        u3_pressure = clamp(
            u3_gap / max(labor_params.feasible_u3_ceiling, 1.0e-9),
            0.0,
            1.0,
        )
        floor_gap = max(0.0, labor_params.feasible_lfpr_floor - labor_params.feasible_lfpr_floor_emergency)
        effective_lfpr_floor = labor_params.feasible_lfpr_floor - floor_gap * u3_pressure

        nonparticipant_floor = max(0.0, 1.0 - labor_params.feasible_lfpr_ceiling)
        nonparticipant_ceiling = min(1.0, 1.0 - effective_lfpr_floor)
        low_gap = max(0.0, effective_lfpr_floor - lfpr)

        if adds_labor_force && nonparticipant_share <= nonparticipant_floor
            return 0.0
        elseif subtracts_labor_force && nonparticipant_share >= nonparticipant_ceiling
            return 0.0
        end

        scale = 1.0
        if adds_labor_force
            scale *= (1.0 + gain * low_gap)
            scale *= 1.0 / (1.0 + gain * high_gap)
        end
        if subtracts_labor_force
            scale *= (1.0 + gain * high_gap)
            scale *= 1.0 / (1.0 + gain * low_gap)
        end
        if raises_u3
            # Use stronger-than-linear dampening so U3-worsening flows
            # collapse quickly once slack breaches the feasibility ceiling.
            scale *= 1.0 / (1.0 + gain * u3_gap)^2
        end
        if improves_u3
            # Symmetric strong boost for U3-relieving transitions.
            scale *= (1.0 + gain * u3_gap)^2
        end

        return clamp(base_prob * scale, 0.0, 1.0)
    end
    
    for h in households
        if h.labor_status == :employed
            # employed → caregiver (income-neutral random chance)
            # KEY DESIGN: The household stays employed (partner works).
            # We only change labor_status for reporting purposes.
            # This models a dual-adult household where one person stays home
            # but the household still earns income and works at a firm.
            # The "caregiver" is not the whole household — just one member.
            p = _feedback_scale(
                labor_params.employed_to_caregiver;
                adds_labor_force = false,
                subtracts_labor_force = true,
                raises_u3 = true,
            )
            lfpr_now, u3_now = _state_rates()
            # Phase 3 frontier guard: near hard U3 ceiling and close to the
            # emergency LFPR floor, do not allow employed->caregiver churn to
            # erode the employed stock.
            if u3_now > labor_params.feasible_u3_ceiling &&
               lfpr_now < (labor_params.feasible_lfpr_floor_emergency + 0.02)
                p = 0.0
            end
            if rand(rng) < p
                h.labor_status = :caregiver
                # employed stays true — partner still works
                # wage stays same — household income from partner
                # employer_id stays same — partner's employer
                h.prior_wage = h.wage  # Record for stats
                n_employed = max(0, n_employed - 1)
                n_caregivers += 1
            end
            
        elseif h.labor_status == :caregiver
            # caregiver → employed (re-enters active participation while household
            # remains income-continuous under the partner-income abstraction)
            p = _feedback_scale(
                labor_params.caregiver_to_unemployed;
                adds_labor_force = true,
                subtracts_labor_force = false,
                raises_u3 = false,
                improves_u3 = true,
            )
            lfpr_now, u3_now = _state_rates()
            if u3_now > labor_params.feasible_u3_ceiling &&
               lfpr_now < (labor_params.feasible_lfpr_floor_emergency + 0.03)
                # Restore employed stock in collapse branches where LFPR has
                # little downside headroom but U3 exceeds feasibility.
                u3_pressure = clamp(
                    (u3_now - labor_params.feasible_u3_ceiling) /
                    max(0.35 - labor_params.feasible_u3_ceiling, 1.0e-9),
                    0.0,
                    1.0,
                )
                lfpr_safety = clamp(
                    (lfpr_now - labor_params.feasible_lfpr_floor_emergency) / 0.03,
                    0.0,
                    1.0,
                )
                emergency_reentry_prob = 0.05 + 0.55 * u3_pressure * (1.0 - lfpr_safety)
                p = max(p, clamp(emergency_reentry_prob, 0.0, 0.9))
            end
            if rand(rng) < p
                h.labor_status = :employed
                n_caregivers = max(0, n_caregivers - 1)
                n_employed += 1
            end
            
        elseif h.labor_status == :unemployed
            # unemployed → discouraged (gives up)
            # Rate depends on duration: longer unemployment → higher chance of giving up
            discouraged_rate = labor_params.unemployed_to_discouraged_base
            if h.months_unemployed >= 12
                discouraged_rate = labor_params.unemployed_to_discouraged_12mo
            elseif h.months_unemployed >= 6
                discouraged_rate = labor_params.unemployed_to_discouraged_6mo
            end
            p = _feedback_scale(
                discouraged_rate;
                adds_labor_force = false,
                subtracts_labor_force = true,
                raises_u3 = false,
                improves_u3 = true,
            )
            lfpr_now, u3_now = _state_rates()
            if u3_now > labor_params.feasible_u3_ceiling && lfpr_now > labor_params.feasible_lfpr_floor_emergency
                # Emergency U3 relief: compute how much unemployment stock is
                # above the soft U3 ceiling and convert that excess into a
                # bounded discouraged-flow probability, clipped by LFPR floor
                # headroom so we never force participation below emergency floor.
                labor_force_now = n_employed + n_unemployed
                target_unemployed = floor(Int, labor_params.feasible_u3_ceiling * labor_force_now)
                excess_unemployed = max(0, n_unemployed - target_unemployed)
                max_lf_exit = floor(Int, max(0.0, (lfpr_now - labor_params.feasible_lfpr_floor_emergency) * n_households))
                required_discouragement = min(excess_unemployed, max_lf_exit)
                if n_unemployed > 0 && required_discouragement > 0
                    emergency_prob = clamp(required_discouragement / n_unemployed, 0.0, 1.0)
                    p = max(p, emergency_prob)
                end
            end
            if rand(rng) < p
                h.labor_status = :discouraged
                n_unemployed = max(0, n_unemployed - 1)
                n_discouraged += 1
            end
            
        elseif h.labor_status == :discouraged
            # discouraged → unemployed (starts looking again)
            # Rate depends on economy: higher re-entry when unemployment is low
            reentry_rate = if unemployment_rate_u3 < 0.04
                labor_params.discouraged_to_unemployed_boom
            else
                labor_params.discouraged_to_unemployed_base
            end
            # Also a small random chance regardless of conditions
            reentry_rate = max(reentry_rate, labor_params.discouraged_to_unemployed_random)
            
            p = _feedback_scale(
                reentry_rate;
                adds_labor_force = true,
                subtracts_labor_force = false,
                raises_u3 = true,
            )
            lfpr_now, u3_now = _state_rates()
            if u3_now > labor_params.feasible_u3_ceiling &&
               lfpr_now < (labor_params.feasible_lfpr_floor_emergency + 0.03)
                # Suppress discouraged re-entry into unemployment while U3 is
                # already above feasibility in low-headroom participation states.
                u3_pressure = clamp(
                    (u3_now - labor_params.feasible_u3_ceiling) /
                    max(0.35 - labor_params.feasible_u3_ceiling, 1.0e-9),
                    0.0,
                    1.0,
                )
                p *= (1.0 - 0.98 * u3_pressure)
            end
            if rand(rng) < p
                h.labor_status = :unemployed
                h.months_unemployed = 0  # Fresh start looking
                n_discouraged = max(0, n_discouraged - 1)
                n_unemployed += 1
            end
        end
    end
end

#==============================================================================#
# Government Transfer Programs (EITC, SNAP, Medicaid)
#==============================================================================#

"""
    process_government_transfers!(households, govt, transfer_params, median_wage, unemployment_rate)

Apply government transfer programs to eligible households:
- **EITC**: Work-conditioned credit for low-wage employed households
- **SNAP**: Food assistance with recession-responsive automatic stabilizer
- **Medicaid**: Consumption boost for low-income households (models reduced medical costs)

Called AFTER tax collection, BEFORE consumption. All transfers are funded by
government (deducted from govt.revenue, contributing to deficit).
"""
function process_government_transfers!(
    households, govt::Government, transfer_params::TransferParams,
    median_wage::Float64, unemployment_rate::Float64;
    transfer_uplift_multiplier::Float64 = 1.0
)
    total_eitc = 0.0
    total_snap = 0.0
    total_medicaid_value = 0.0

    for h in households
        # BUG 01/02 FIX: Snapshot pre-transfer income for eligibility checks.
        # In real US policy, EITC is not counted as income for SNAP/Medicaid eligibility.
        # Previously, h.income was mutated by EITC before SNAP/Medicaid checked it,
        # causing cascading eligibility distortion.
        pre_transfer_income = h.income  # Snapshot BEFORE any transfers
        monthly_income = pre_transfer_income

        # === EITC + CTC ===
        # Must have earned income (employed). This is a work incentive, not welfare.
        if transfer_params.eitc_enabled && h.employed
            threshold = median_wage * transfer_params.eitc_income_threshold
            phase_out_start = median_wage * transfer_params.eitc_phase_out_start
            max_benefit = median_wage * transfer_params.eitc_max_benefit_rate * transfer_uplift_multiplier

            if h.wage < threshold
                if h.wage <= phase_out_start
                    # Phase-in: benefit increases with income (incentivizes work)
                    benefit = min(h.wage * transfer_params.eitc_phase_in_rate, max_benefit)
                else
                    # Phase-out: benefit decreases above phase_out_start
                    reduction = (h.wage - phase_out_start) * transfer_params.eitc_phase_out_rate
                    benefit = max(0.0, max_benefit - reduction)
                end

                h.income += benefit
                h.wealth += benefit
                total_eitc += benefit
                govt.tax_revenue -= benefit  # Cost to government
            end
        end

        # === SNAP (food assistance) ===
        # Strong automatic stabilizer: expands when unemployment is high
        if transfer_params.snap_enabled
            snap_threshold = median_wage * transfer_params.snap_income_threshold
            snap_max = median_wage * transfer_params.snap_max_benefit

            # Recession boost: SNAP expands when unemployment is high
            # +15% per 1 percentage point above baseline
            # e.g., baseline=5%, current=10% → excess=5pp → boost=1.75 (75% more)
            recession_boost = 1.0
            if unemployment_rate > transfer_params.snap_baseline_unemployment
                excess_unemp = unemployment_rate - transfer_params.snap_baseline_unemployment
                recession_boost = 1.0 + (excess_unemp / 0.01) * transfer_params.snap_recession_multiplier
                recession_boost = min(recession_boost, 3.0)  # Cap at 3× (pandemic-level)
            end

            effective_max = snap_max * recession_boost * transfer_uplift_multiplier

            if monthly_income < snap_threshold
                # Benefit = max - 30% of income (standard SNAP formula)
                benefit = max(0.0, effective_max - monthly_income * transfer_params.snap_benefit_reduction_rate)
                h.income += benefit
                h.wealth += benefit
                total_snap += benefit
                govt.tax_revenue -= benefit  # Cost to government
            end
        end

        # === Medicaid (as consumption boost) ===
        # Reduces medical cost burden for low-income households
        if transfer_params.medicaid_enabled
            medicaid_threshold = median_wage * transfer_params.medicaid_income_threshold
            if monthly_income < medicaid_threshold
                boost = monthly_income * transfer_params.medicaid_consumption_boost * transfer_uplift_multiplier
                h.income += boost
                h.wealth += boost
                total_medicaid_value += boost
                govt.tax_revenue -= boost  # Cost to government
            end
        end
    end

    # Store in Government struct for metrics collection
    govt.monthly_eitc_spending = total_eitc
    govt.monthly_snap_spending = total_snap
    govt.monthly_medicaid_spending = total_medicaid_value

    return (eitc=total_eitc, snap=total_snap, medicaid=total_medicaid_value)
end

#==============================================================================#
# Step Function
#==============================================================================#

"""
    step!(
        economy::Economy, 
        params::EconomyParams;
        wage_params::WageParams = WageParams(),
        inventory_params::InventoryParams = InventoryParams(),
        market_params::MarketParams = MarketParams(),
        credit_params::CreditParams = CreditParams(),
        investment_params::InvestmentParams = InvestmentParams(),
        firm_dynamics_params::FirmDynamicsParams = FirmDynamicsParams(),
        rng::AbstractRNG = Random.default_rng(),
        last_metrics::Union{StepMetrics, Nothing} = nothing
    ) -> StepMetrics

Execute one simulation step (1 month) with 7-phase sequence.

# Phase Sequence
1. **BANKING PHASE** — deposit interest, savings transfer, Fed rate flow-through
2. **PRODUCTION PHASE** — credit, investment, production, job search, wage posting
3. **WAGE AND LABOR PHASE** — wage dynamics, COLA, labor market, labor force transitions
4. **FISCAL PHASE** — wage payment, government spending, transfers (EITC/SNAP/Medicaid), nonprofit funding
5. **HOUSING AND GOODS PHASE** — rent, mortgages, housing market, consumption, market clearing, inventory
6. **PROFIT AND INVESTMENT PHASE** — profit calculation, debt service, dividends, stock market, household investment, credit cycle, firm dynamics
7. **STABILIZER AND ACCOUNTING PHASE** — unemployment fund, government/nonprofit labor management, banking accounting, Fed updates, investment tax, data collection

# Arguments
- `economy`: The economy to step forward
- `params`: Core economy parameters
- `wage_params`: Wage dynamics parameters
- `inventory_params`: Inventory management parameters
- `market_params`: Goods market parameters
- `credit_params`: Credit system parameters
- `investment_params`: Investment dynamics parameters
- `firm_dynamics_params`: Firm entry/exit parameters
- `rng`: Random number generator
- `last_metrics`: Metrics from previous step (for inflation calculation)

# Returns
`StepMetrics` capturing the state after this step.

# Modifies
All mutable fields in economy entities.
"""
function step!(
    economy::Economy, 
    params::EconomyParams;
    wage_params::WageParams = WageParams(),
    inventory_params::InventoryParams = InventoryParams(),
    market_params::MarketParams = MarketParams(),
    credit_params::CreditParams = CreditParams(),
    investment_params::InvestmentParams = InvestmentParams(),
    firm_dynamics_params::FirmDynamicsParams = FirmDynamicsParams(),
    productivity_params::ProductivityParams = ProductivityParams(),
    pricing_params::PricingParams = PricingParams(),
    job_search_params::JobSearchParams = JobSearchParams(),
    stock_market_params::StockMarketParams = StockMarketParams(),
    housing_market_params::HousingMarketParams = HousingMarketParams(),
    firm_debt_params::FirmDebtParams = FirmDebtParams(),
    # Phase 10: Banking Sector
    banking_params::BankingParams = BankingParams(),
    # Phase 11: Federal Reserve & Crisis Mechanics
    fed_params::FedParams = FedParams(),
    qe_params::QEParams = QEParams(),
    bailout_params::BailoutParams = BailoutParams(),
    foreclosure_params::ForeclosureParams = ForeclosureParams(),
    # Phase 12: Fiscal Stimulus
    stimulus_params::StimulusParams = StimulusParams(),
    # Phase 13: Labor Force Participation
    labor_force_params::LaborForceParams = LaborForceParams(),
    # Phase 6 scaffold: fiscal-labor coupling stabilizer
    fiscal_labor_stabilizer_params::FiscalLaborStabilizerParams = FiscalLaborStabilizerParams(),
    # Government Transfer Programs (EITC, SNAP, Medicaid)
    transfer_params::TransferParams = TransferParams(),
    # Nonprofit & Religious Organization Funding
    nonprofit_params::NonprofitParams = NonprofitParams(),
    rng::AbstractRNG = Random.default_rng(),
    last_metrics::Union{StepMetrics, Nothing} = nothing
)
    # Increment step counter
    economy.step += 1
    
    firms = economy.firms
    households = economy.households

    # Ensure Phase 10 banking logic uses the active runtime/preset parameter surface.
    # BankingSector is initialized with defaults, so we rebind each step to preserve
    # merge order: defaults -> preset -> YAML -> explicit runtime overrides.
    economy.banking_sector.params = banking_params
    
    # ===== Pre-compute filtered collections once per step =====
    active_firms = filter(f -> f.is_active, firms)
    private_firms = filter(f -> f.sector in (:private, :contractor, :self_employed), active_firms)
    govt_firms = filter(f -> f.sector == :government, active_firms)
    nonprofit_firms = filter(f -> f.sector == :nonprofit, active_firms)
    religious_firms = filter(f -> f.sector == :religious, active_firms)
    contractor_firms = filter(f -> f.sector == :contractor, active_firms)
    
    # Build firm lookup
    firm_by_id = Dict{Int, Firm}()
    sizehint!(firm_by_id, length(firms))
    for f in firms
        firm_by_id[f.id] = f
    end
    
    # Pre-allocate a reusable household sort buffer
    _hh_sort_buf = Vector{Household}(undef, length(households))
    
    # Create step context with pre-computed collections
    ctx = StepContext(
        active_firms, private_firms, govt_firms, nonprofit_firms,
        religious_firms, contractor_firms, firm_by_id, _hh_sort_buf,
        0.0, 0.0, 0, 0.0, 0.0, 0.0  # cross-phase values initialized to zero
    )
    
    # Phase 1-2b: Banking (reset income, deposit interest, Fed rate flow-through)
    banking_phase!(economy, ctx, banking_params, fed_params)
    
    # Phase 3-5f: Production (credit, investment, production, job search, wage posting)
    production_phase!(economy, ctx,
        credit_params, investment_params, productivity_params,
        pricing_params, inventory_params, job_search_params,
        wage_params, rng)
    
    # Phase 6-7b: Wage and Labor (wage dynamics, COLA, labor market, transitions)
    wage_and_labor_phase!(economy, ctx,
        wage_params, labor_force_params, params, rng)
    
    # Phase 8-9a3: Fiscal (wage payment, taxes, government spending, donations)
    fiscal_phase!(
        economy, ctx, params, transfer_params, nonprofit_params,
        fiscal_labor_stabilizer_params, last_metrics,
    )
    
    # Phase 9b-12: Housing and Goods (housing, market clearing, inventory)
    housing_and_goods_phase!(economy, ctx,
        housing_market_params, foreclosure_params,
        market_params, inventory_params, params.sector_params, rng)
    
    # Phase 13-14: Profit and Investment (profits, dividends, stock market, firm dynamics)
    profit_and_investment_phase!(economy, ctx,
        investment_params, stock_market_params, firm_debt_params,
        firm_dynamics_params, banking_params, labor_force_params, params, rng)
    
    # Phase 15-17: Stabilizer and Accounting (UI, stimulus, bank accounting, Fed, metrics)
    return stabilizer_and_accounting_phase!(economy, ctx,
        stimulus_params, wage_params, fed_params, qe_params,
        bailout_params, foreclosure_params, housing_market_params,
        labor_force_params, params, last_metrics, rng)
end

#==============================================================================#
# Simulation Runner
#==============================================================================#

"""
    run_simulation(
        params::EconomyParams, 
        n_steps::Int;
        wage_params::WageParams = WageParams(),
        inventory_params::InventoryParams = InventoryParams(),
        market_params::MarketParams = MarketParams(),
        credit_params::CreditParams = CreditParams(),
        investment_params::InvestmentParams = InvestmentParams(),
        firm_dynamics_params::FirmDynamicsParams = FirmDynamicsParams(),
        seed::Union{Int, Nothing} = nothing,
        verbose::Bool = false
    ) -> Vector{StepMetrics}

Run a complete simulation from initialization to n_steps.

# Arguments
- `params`: Economy parameters
- `n_steps`: Number of steps (months) to simulate
- `wage_params`: Wage dynamics parameters
- `inventory_params`: Inventory management parameters
- `market_params`: Goods market parameters
- `credit_params`: Credit system parameters
- `investment_params`: Investment dynamics parameters
- `firm_dynamics_params`: Firm entry/exit parameters
- `seed`: Random seed for reproducibility (nothing = non-deterministic)
- `verbose`: Print progress every 100 steps

# Returns
Vector of `StepMetrics`, one for each step.

# Example
```julia
params = EconomyParams(n_households=1000, n_firms=100)
history = run_simulation(params, 600; seed=42)  # 50 years

# Check stability
summary = summarize_history(history)
println("Average unemployment: \$(summary.avg_unemployment)")
```
"""
function run_simulation(
    params::EconomyParams, 
    n_steps::Int;
    wage_params::WageParams = WageParams(),
    inventory_params::InventoryParams = InventoryParams(),
    market_params::MarketParams = MarketParams(),
    credit_params::CreditParams = CreditParams(),
    investment_params::InvestmentParams = InvestmentParams(),
    firm_dynamics_params::FirmDynamicsParams = FirmDynamicsParams(),
    productivity_params::ProductivityParams = ProductivityParams(),
    pricing_params::PricingParams = PricingParams(),
    job_search_params::JobSearchParams = JobSearchParams(),
    stock_market_params::StockMarketParams = StockMarketParams(),
    housing_market_params::HousingMarketParams = HousingMarketParams(),
    firm_debt_params::FirmDebtParams = FirmDebtParams(),  # Phase 8
    # Phase 10: Banking Sector
    banking_params::BankingParams = BankingParams(),
    # Phase 11: Federal Reserve & Crisis Mechanics
    fed_params::FedParams = FedParams(),
    qe_params::QEParams = QEParams(),
    bailout_params::BailoutParams = BailoutParams(),
    foreclosure_params::ForeclosureParams = ForeclosureParams(),
    # Phase 12: Fiscal Stimulus
    stimulus_params::StimulusParams = StimulusParams(),
    # Phase 13: Labor Force Participation
    labor_force_params::LaborForceParams = LaborForceParams(),
    # Phase 6 scaffold: fiscal-labor coupling stabilizer
    fiscal_labor_stabilizer_params::FiscalLaborStabilizerParams = FiscalLaborStabilizerParams(),
    # Government Transfer Programs
    transfer_params::TransferParams = TransferParams(),
    # Nonprofit & Religious Organization Funding
    nonprofit_params::NonprofitParams = NonprofitParams(),
    seed::Union{Int, Nothing} = nothing,
    verbose::Bool = false
)
    # Initialize RNG
    rng = isnothing(seed) ? Random.default_rng() : Random.MersenneTwister(seed)
    
    # Initialize economy
    economy = initialize_economy(params, rng)
    
    # Pre-allocate history
    history = Vector{StepMetrics}(undef, n_steps)
    
    # Create step-0 metrics from initialized economy (complete lookback)
    # Without this, step 1 is the ONLY step where last_metrics is nothing,
    # causing: (a) inflation = 0.0 (no previous avg_price reference),
    # (b) govt.potential_gdp update skipped. This ensures step 1 behaves
    # exactly like any other step — it has equilibrium values for everything.
    last_metrics = collect_metrics(economy, nothing)
    
    for step in 1:n_steps
        metrics = step!(
            economy, 
            params;
            wage_params = wage_params,
            inventory_params = inventory_params,
            market_params = market_params,
            credit_params = credit_params,
            investment_params = investment_params,
            firm_dynamics_params = firm_dynamics_params,
            productivity_params = productivity_params,
            pricing_params = pricing_params,
            job_search_params = job_search_params,
            stock_market_params = stock_market_params,
            housing_market_params = housing_market_params,
            firm_debt_params = firm_debt_params,
            # Phase 10: Banking params
            banking_params = banking_params,
            # Phase 11: Fed params
            fed_params = fed_params,
            qe_params = qe_params,
            bailout_params = bailout_params,
            foreclosure_params = foreclosure_params,
            # Phase 12: Stimulus params
            stimulus_params = stimulus_params,
            # Phase 13: Labor Force Participation
            labor_force_params = labor_force_params,
            fiscal_labor_stabilizer_params = fiscal_labor_stabilizer_params,
            # Transfer Programs
            transfer_params = transfer_params,
            # Nonprofit & Religious Organization Funding
            nonprofit_params = nonprofit_params,
            rng = rng,
            last_metrics = last_metrics
        )
        
        history[step] = metrics
        last_metrics = metrics
        
        # Progress reporting
        if verbose && step % 100 == 0
            println("Step $step: unemployment=$(round(metrics.unemployment_rate * 100, digits=1))%, " *
                   "GDP=$(round(metrics.gdp, digits=0)), " *
                   "inflation=$(round(metrics.inflation * 100, digits=2))%, " *
                   "stock_index=$(round(metrics.stock_index, digits=1)), " *
                   "home_index=$(round(metrics.home_price_index, digits=1)), " *
                   "fed_rate=$(round(metrics.fed_funds_rate * 100, digits=2))%")
        end
    end
    
    return history
end

const DEFAULT_RUNTIME_CHECKPOINT_PATH = joinpath(
    dirname(dirname(@__DIR__)),
    "data",
    ".archived/checkpoints-warmup-era",
    "anchor_1986_default_direct.jls",
)

default_runtime_checkpoint_path() = DEFAULT_RUNTIME_CHECKPOINT_PATH

function normalize_init_mode(init_mode)::Symbol
    mode = if init_mode isa Symbol
        init_mode
    elseif init_mode isa AbstractString
        Symbol(lowercase(strip(String(init_mode))))
    else
        throw(ArgumentError(
            "init_mode must be Symbol or String; got $(typeof(init_mode))."
        ))
    end

    if !(mode in (:scratch, :checkpoint))
        throw(ArgumentError(
            "Invalid init_mode '$mode'. Valid values are :scratch and :checkpoint."
        ))
    end
    return mode
end

"""
    run_simulation_with_economy(
        params::EconomyParams, 
        n_steps::Int;
        init_mode = :scratch,
        checkpoint_path = nothing,
        checkpoint_state = nothing,
        warmup_months::Int = 0,
        kwargs...
    ) -> Tuple{Vector{StepMetrics}, Economy}

Like `run_simulation`, but also returns the final economy state.

# Warm-Up Period
Standard practice in agent-based economic models (ABMs): run the simulation
for `warmup_months` months before recording metrics. The warm-up period
allows the economy to reach a quasi-equilibrium state, eliminating
initialization transients (e.g., wage-price overshoots from arbitrary
initial conditions).

Warm-up metrics are discarded; only `n_steps` months of post-warmup
history are returned. The economy state is continuous — the returned
history picks up right where the warm-up ended.

Useful for inspection or continuing simulation.
"""
function run_simulation_with_economy(
    params::EconomyParams, 
    n_steps::Int;
    init_mode::Union{Symbol, String} = :scratch,
    checkpoint_path::Union{String, Nothing} = nothing,
    checkpoint_state::Union{AnchorCheckpointV1, Nothing} = nothing,
    warmup_months::Int = 0,
    wage_params::WageParams = WageParams(),
    inventory_params::InventoryParams = InventoryParams(),
    market_params::MarketParams = MarketParams(),
    credit_params::CreditParams = CreditParams(),
    investment_params::InvestmentParams = InvestmentParams(),
    firm_dynamics_params::FirmDynamicsParams = FirmDynamicsParams(),
    productivity_params::ProductivityParams = ProductivityParams(),
    pricing_params::PricingParams = PricingParams(),
    job_search_params::JobSearchParams = JobSearchParams(),
    stock_market_params::StockMarketParams = StockMarketParams(),
    housing_market_params::HousingMarketParams = HousingMarketParams(),
    firm_debt_params::FirmDebtParams = FirmDebtParams(),  # Phase 8
    # Phase 10: Banking Sector
    banking_params::BankingParams = BankingParams(),
    # Phase 11: Federal Reserve & Crisis Mechanics
    fed_params::FedParams = FedParams(),
    qe_params::QEParams = QEParams(),
    bailout_params::BailoutParams = BailoutParams(),
    foreclosure_params::ForeclosureParams = ForeclosureParams(),
    # Phase 12: Fiscal Stimulus
    stimulus_params::StimulusParams = StimulusParams(),
    # Phase 13: Labor Force Participation
    labor_force_params::LaborForceParams = LaborForceParams(),
    # Phase 6 scaffold: fiscal-labor coupling stabilizer
    fiscal_labor_stabilizer_params::FiscalLaborStabilizerParams = FiscalLaborStabilizerParams(),
    # Government Transfer Programs
    transfer_params::TransferParams = TransferParams(),
    # Nonprofit & Religious Organization Funding
    nonprofit_params::NonprofitParams = NonprofitParams(),
    seed::Union{Int, Nothing} = nothing,
    verbose::Bool = false,
    # AI Disruption (optional, set before simulation runs)
    ai_disruption::Union{AIDisruptionParams, Nothing} = nothing,
)
    mode = normalize_init_mode(init_mode)

    if mode == :checkpoint
        checkpoint = if !isnothing(checkpoint_state)
            validate_anchor_checkpoint!(checkpoint_state)
            checkpoint_state
        else
            resolved_checkpoint_path = isnothing(checkpoint_path) ?
                default_runtime_checkpoint_path() : checkpoint_path
            load_anchor_checkpoint(resolved_checkpoint_path)
        end
        economy = checkpoint.economy
        rng = checkpoint.rng
        last_metrics = checkpoint.last_metrics
    else
        rng = isnothing(seed) ? Random.default_rng() : Random.MersenneTwister(seed)
        economy = initialize_economy(params, rng)
        # Create step-0 metrics from initialized economy (complete lookback)
        last_metrics = collect_metrics(economy, nothing)
    end

    # Set AI disruption params on economy before simulation starts/resumes
    if !isnothing(ai_disruption)
        economy.ai_disruption = ai_disruption
    end

    total_steps = (mode == :scratch ? warmup_months : 0) + n_steps
    history = Vector{StepMetrics}(undef, n_steps)
    
    step_kwargs = (
        wage_params = wage_params,
        inventory_params = inventory_params,
        market_params = market_params,
        credit_params = credit_params,
        investment_params = investment_params,
        firm_dynamics_params = firm_dynamics_params,
        productivity_params = productivity_params,
        pricing_params = pricing_params,
        job_search_params = job_search_params,
        stock_market_params = stock_market_params,
        housing_market_params = housing_market_params,
        firm_debt_params = firm_debt_params,
        banking_params = banking_params,
        fed_params = fed_params,
        qe_params = qe_params,
        bailout_params = bailout_params,
        foreclosure_params = foreclosure_params,
        stimulus_params = stimulus_params,
        labor_force_params = labor_force_params,
        fiscal_labor_stabilizer_params = fiscal_labor_stabilizer_params,
        transfer_params = transfer_params,
        nonprofit_params = nonprofit_params,
        rng = rng,
    )
    
    if mode == :scratch
        # === WARM-UP PHASE: Run and discard ===
        for step in 1:warmup_months
            metrics = step!(economy, params; step_kwargs..., last_metrics = last_metrics)
            last_metrics = metrics

            if verbose && step % 100 == 0
                println("[warmup] Step $step/$warmup_months: unemployment=$(round(metrics.unemployment_rate * 100, digits=1))%")
            end
        end

        # Reset government debt after warmup to avoid carrying transient deficit
        # into the recorded period. The warmup exists to reach equilibrium — the
        # debt accumulated during the adjustment phase is an artifact of initialization,
        # not a meaningful economic outcome. Set debt to a moderate starting level
        # (60% of annual GDP, roughly the pre-crisis OECD average).
        if warmup_months > 0
            annual_gdp = last_metrics.gdp * 12
            economy.government.debt = annual_gdp * economy.government.post_warmup_debt_ratio

            # Reset Fed accumulated state — warmup crisis/QE artifacts shouldn't carry over
            fed = economy.federal_reserve
            fed.is_crisis_mode = false
            fed.months_in_crisis = 0
            fed.consecutive_normal_months = 0
            fed.cumulative_qe_purchases = 0.0
            fed.total_bank_bailout_cost = 0.0
            fed.total_homeowner_bailout_cost = 0.0
            fed.banks_bailed_out = 0
            fed.homeowners_helped = 0
            fed.fed_funds_rate = fed.target_rate  # Start at Taylor rule target, not stuck at 0

            # Reset banking sector accumulated bad debt
            for bank in economy.banking_sector.banks
                bank.cumulative_bad_debt = 0.0
            end

            # Reset firm debt distress counters
            for f in economy.firms
                f.months_debt_distress = 0
            end

            # Reset cumulative housing metrics
            economy.housing_market.total_foreclosures = 0
        end
    elseif verbose && warmup_months > 0
        println("[checkpoint] init_mode=:checkpoint ignores warmup_months=$warmup_months")
    end
    
    # === RECORDING PHASE: Run and keep ===
    for step in 1:n_steps
        metrics = step!(economy, params; step_kwargs..., last_metrics = last_metrics)
        
        history[step] = metrics
        last_metrics = metrics
        
        if verbose && step % 100 == 0
            println("Step $step: unemployment=$(round(metrics.unemployment_rate * 100, digits=1))%, " *
                   "GDP=$(round(metrics.gdp, digits=0)), " *
                   "stock_index=$(round(metrics.stock_index, digits=1)), " *
                   "home_index=$(round(metrics.home_price_index, digits=1)), " *
                   "fed_rate=$(round(metrics.fed_funds_rate * 100, digits=2))%")
        end
    end
    
    return history, economy
end
