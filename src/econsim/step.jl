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
- caregiver → unemployed (re-enters labor force, starts looking)
- unemployed → discouraged (gives up after long unemployment)
- discouraged → unemployed (starts looking again, economy-dependent)

When someone becomes a caregiver: removed from firm, becomes non-participant.
When someone re-enters (caregiver/discouraged → unemployed): joins labor force,
the existing job search mechanism finds them work.
"""
function process_labor_transitions!(households, firms, labor_params::LaborForceParams, 
                                     unemployment_rate_u3::Float64, rng)
    # Build firm lookup for removing employees from firms
    firm_by_id = Dict{Int, Firm}()
    for f in firms
        firm_by_id[f.id] = f
    end
    
    for h in households
        if h.labor_status == :employed
            # employed → caregiver (income-neutral random chance)
            # KEY DESIGN: The household stays employed (partner works).
            # We only change labor_status for reporting purposes.
            # This models a dual-adult household where one person stays home
            # but the household still earns income and works at a firm.
            # The "caregiver" is not the whole household — just one member.
            if rand(rng) < labor_params.employed_to_caregiver
                h.labor_status = :caregiver
                # employed stays true — partner still works
                # wage stays same — household income from partner
                # employer_id stays same — partner's employer
                h.prior_wage = h.wage  # Record for stats
            end
            
        elseif h.labor_status == :caregiver
            # caregiver → unemployed (re-enters labor force)
            if rand(rng) < labor_params.caregiver_to_unemployed
                h.labor_status = :unemployed
                # Caregiver returns to being "just employed" — the person who was
                # staying home is now also looking for work or has re-entered.
                # Household was already employed (partner), status just changes back.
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
            if rand(rng) < discouraged_rate
                h.labor_status = :discouraged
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
            
            if rand(rng) < reentry_rate
                h.labor_status = :unemployed
                h.months_unemployed = 0  # Fresh start looking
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
        firm_dynamics_params, banking_params, params, rng)
    
    # Phase 15-17: Stabilizer and Accounting (UI, stimulus, bank accounting, Fed, metrics)
    return stabilizer_and_accounting_phase!(economy, ctx,
        stimulus_params, wage_params, fed_params, qe_params,
        bailout_params, foreclosure_params, housing_market_params,
        params, last_metrics, rng)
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
    "checkpoints",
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
