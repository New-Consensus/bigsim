# Simulation step orchestration for economic simulation
# Implements the 14-phase step sequence from IMPLEMENTATION_PLAN_V2.md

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
                h.labor_status = :employed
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
    median_wage::Float64, unemployment_rate::Float64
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
            max_benefit = median_wage * transfer_params.eitc_max_benefit_rate

            if h.wage < threshold
                if h.wage <= phase_out_start
                    # Phase-in: benefit increases with income (incentivizes work)
                    benefit = min(h.wage * 0.30, max_benefit)  # 30% phase-in rate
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

            effective_max = snap_max * recession_boost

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
                boost = monthly_income * transfer_params.medicaid_consumption_boost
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

Execute one simulation step (1 month) with expanded phase sequence.

# Phase Sequence
1. **OBSERVATION** — collect metrics from last period
2. **BANKING** — deposit interest, transfer household savings to bank
3. **CREDIT** — process loan requests and payments (working capital)
4. **INVESTMENT** — firm investment decisions and financing
5. **PRODUCTION** — calculate output, add to inventory
6. **WAGE DYNAMICS** — update wages based on labor market
7. **LABOR MARKET** — hiring and firing
8. **WAGE PAYMENT** — pay wages, update household income
9. **CONSUMPTION** — calculate desired consumption
10. **MARKET CLEARING** — clear goods market + government contractor spending
11. **INVENTORY MANAGEMENT** — update production targets, apply depreciation
12. **PROFIT CALCULATION** — calculate firm profits, update retained earnings
13. **FIRM DYNAMICS** — handle bankruptcies, process new firm entry
14. **STABILIZER** — unemployment fund contributions and payments
15. **DATA COLLECTION** — collect and return metrics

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
    # Government Transfer Programs (EITC, SNAP, Medicaid)
    transfer_params::TransferParams = TransferParams(),
    rng::AbstractRNG = Random.default_rng(),
    last_metrics::Union{StepMetrics, Nothing} = nothing
)
    # Increment step counter
    economy.step += 1
    
    firms = economy.firms
    households = economy.households
    bank = economy.bank
    cbank = economy.commercial_bank
    fund = economy.unemployment_fund
    govt = economy.government
    
    # ===== PERFORMANCE: Pre-compute filtered collections once per step =====
    # Instead of calling filter() ~20 times throughout the step (each allocating
    # a new array), we compute all needed subsets once and reuse everywhere.
    
    # Active firms (reused ~15 times)
    active_firms = filter(f -> f.is_active, firms)
    
    # Sector-filtered firm lists (reused in multiple phases)
    private_firms = filter(f -> f.sector in (:private, :contractor, :self_employed), active_firms)
    govt_firms_cached = filter(f -> f.sector == :government, active_firms)
    nonprofit_firms_cached = filter(f -> f.sector == :nonprofit, active_firms)
    religious_firms_cached = filter(f -> f.sector == :religious, active_firms)
    contractor_firms_cached = filter(f -> f.sector == :contractor, active_firms)
    
    # Build firm lookup using the firms vector directly (firms[id] == firm with that id)
    # Since firm IDs may not match indices, use a Dict but build it once
    firm_by_id = Dict{Int, Firm}()
    sizehint!(firm_by_id, length(firms))
    for f in firms
        firm_by_id[f.id] = f
    end
    
    # Pre-allocate a reusable household sort buffer (avoids collect() + sort() allocs)
    _hh_sort_buf = Vector{Household}(undef, length(households))
    
    # (Pre-computed employment indices removed — inline checks proved simpler)
    
    # Helper: get sector for a household's employer
    function get_employer_sector(h::Household)
        h.employer_id === nothing && return :unemployed
        h.employer_id == -1 && return :government  # legacy
        f = get(firm_by_id, h.employer_id, nothing)
        f === nothing && return :unknown
        return f.sector
    end
    
    # Government spending flow tracker
    gf = economy.govt_spending_flow
    
    #==========================================================================
    # Phase 1: OBSERVATION (collect metrics from last period)
    # Note: We'll collect final metrics at the end, but we need last metrics
    # for inflation calculation. This phase is a placeholder for Phase 3+ 
    # when LLM policymakers will observe the economy.
    ==========================================================================#
    # (Observation is implicit - last_metrics passed in)
    
    #==========================================================================
    # Phase 1b: RESET HOUSEHOLD INCOME (BUG 18 FIX)
    # Income must be reset each period to avoid accumulation.
    # Previously, only firm employees got income reset (h.income = wage in Phase 8).
    # Government workers and unemployed never got reset, causing income to
    # accumulate across months — after 24 months, govt workers had income of 149
    # instead of ~8, inflating total income by 3x and making consumption/income
    # look like 30% instead of ~70%.
    ==========================================================================#
    # PERFORMANCE: Merged Phase 1b (income reset) + Phase 2 (deposit sync + interest)
    # into a single pass over households (was 3 separate loops).
    
    #==========================================================================
    # Phase 2: BANKING PHASE (merged with Phase 1b income reset)
    # - Reset household income (BUG 18 FIX)
    # - Reset commercial bank period accounting
    # - Ensure deposits don't exceed wealth (BUG 32 FIX)
    # - Pay deposit interest to households (BUG 30 FIX)
    ==========================================================================#
    
    # Reset bank period accounting
    reset_period_accounting!(cbank)
    
    # Phase 10: Reset banking sector period accounting
    reset_period_accounting!(economy.banking_sector)
    
    deposit_rate_monthly = cbank.deposit_rate / 12
    total_deposit_interest = 0.0
    for h in households
        # Phase 1b: Reset income each period (BUG 18 FIX)
        h.income = 0.0
        
        # Ensure deposits don't exceed wealth (BUG 32 FIX)
        if h.deposits > h.wealth
            withdrawal = h.deposits - h.wealth
            h.deposits = h.wealth
            cbank.deposits -= withdrawal
        end
        
        # Pay deposit interest (BUG 30 FIX)
        interest_earned = h.deposits * deposit_rate_monthly
        h.income += interest_earned
        h.wealth += interest_earned
        h.deposits += interest_earned
        total_deposit_interest += interest_earned
    end
    # Deduct from bank: interest paid comes from reserves
    cbank.reserves -= total_deposit_interest
    cbank.interest_expense += total_deposit_interest
    # Also update bank's aggregate deposit tracking
    cbank.deposits += total_deposit_interest
    
    # Phase 10: Process banking sector interest income, costs, and dividends
    # Banks earn net interest margin on their loan portfolios
    # BUG-001 FIX: Now includes operating costs (~60% of income) and dividend payouts
    # to prevent equity from compounding indefinitely
    bank_dividends = process_interest_income!(economy.banking_sector)
    
    # BUG-001: Distribute bank dividends to households (bank shareholders)
    # Bank stock ownership is concentrated among wealthy households,
    # so distribute proportionally to investment wealth (like firm dividends)
    if bank_dividends > 0 && !isempty(households)
        total_inv_wealth = sum((h.investment_wealth for h in households); init=0.0)
        
        if total_inv_wealth > 0
            for h in households
                if h.investment_wealth > 0
                    inv_share = h.investment_wealth / total_inv_wealth
                    dividend = bank_dividends * inv_share
                    h.investment_income += dividend
                    h.income += dividend
                    h.wealth += dividend
                end
            end
        else
            # Fallback: distribute by total wealth
            total_hh_wealth = sum((max(h.wealth, 1.0) for h in households); init=1.0)
            for h in households
                wealth_share = max(h.wealth, 1.0) / total_hh_wealth
                dividend = bank_dividends * wealth_share
                h.investment_income += dividend
                h.income += dividend
                h.wealth += dividend
            end
        end
    end
    
    #==========================================================================
    # Phase 2b: FED RATE FLOW-THROUGH (Phase 11: Fed & Crisis Mechanics)
    # - Update firm borrowing costs based on current Fed rate
    # - Firms with debt have their interest rate adjusted
    # - New loans will be originated at Fed rate + spread
    #
    # This implements the monetary transmission mechanism:
    # Fed rate changes → firm borrowing costs → investment decisions
    #
    # Note: Mortgages are fixed-rate, so existing mortgages keep their
    # origination rate. Only NEW mortgages use the current Fed rate.
    ==========================================================================#
    
    fed = economy.federal_reserve
    base_corporate_rate = get_corporate_rate(fed, fed_params, 0.0)
    
    for firm in active_firms
        if firm.sector in (:private, :contractor, :self_employed)
            # Firm's rate = Fed rate + base spread + firm-specific risk premium
            # Risk premium based on leverage and profitability
            leverage = total_debt(firm) / max(firm.revenue * 12, 1.0)  # Debt/annual revenue
            risk_premium = min(0.05, leverage * 0.02)  # Up to 5% extra for leverage
            
            # Unprofitable firms get higher rates
            if firm.profit < 0
                risk_premium += 0.01
            end
            
            # Update firm's borrowing rate (affects debt service calculations)
            firm.firm_interest_rate = base_corporate_rate + risk_premium
        end
    end
    
    #==========================================================================
    # Phase 3: CREDIT PHASE (Working Capital)
    # - Firms with cash < wage_bill can request loans from central bank
    # - Process interest and principal payments on existing loans
    ==========================================================================#
    
    # BUG 29 FIX: Route all lending through CommercialBank (was CentralBank).
    # CentralBank should be monetary policy / lender of last resort only.
    
    # Process loan payments first (so firms know their obligations)
    process_loan_payments!(cbank, active_firms)
    
    # Then process new loan requests from cash-strapped firms
    process_loan_requests!(cbank, active_firms, credit_params)
    
    #==========================================================================
    # Phase 4: INVESTMENT PHASE
    # - Profitable firms invest to expand capacity
    # - Investment financed by retained earnings + bank loans
    # - Investment spending creates demand (closes savings leak)
    ==========================================================================#
    
    investment_results = run_investment_phase!(private_firms, cbank, investment_params; rng=rng)
    
    # Investment spending becomes demand - track for GDP
    total_investment = investment_results.total_investment
    
    #==========================================================================
    # Phase 5: PRODUCTION PHASE
    # - Apply productivity growth (TFP + investment-linked)
    # - Calculate output = min(labor_output, capital_output, demand-based cap)
    # - Adjust markup based on inventory coverage (dynamic pricing)
    # - Add output to inventory (actual sales happen in market clearing)
    ==========================================================================#
    
    for firm in active_firms
        # Non-private firms: skip goods production (they provide services, not goods)
        if firm.sector ∉ (:private, :contractor, :self_employed)
            # Still age the firm and grow productivity
            firm.age += 1
            firm.productivity *= (1.0 + productivity_params.base_growth_rate)
            firm.productivity = min(firm.productivity, productivity_params.max_productivity)
            # Capacity tracking for metrics
            labor_output = length(firm.employees) * firm.productivity
            capital_output = firm.capital_stock * investment_params.capital_productivity
            firm.production_capacity = min(labor_output, capital_output)
            firm.capacity_utilization = firm.production_capacity > 0 ? 0.72 : 0.0
            continue
        end
        
        # --- 5a: PRODUCTIVITY GROWTH ---
        # Baseline productivity growth (0.05%/month ≈ 0.6%/year)
        firm.productivity *= (1.0 + productivity_params.base_growth_rate)
        
        # Investment-linked productivity boost (learning by doing)
        if firm.capital_stock > 0 && firm.investment > 0
            investment_ratio = firm.investment / firm.capital_stock
            productivity_boost = investment_ratio * productivity_params.investment_boost
            firm.productivity *= (1.0 + productivity_boost)
        end
        
        # Cap productivity to prevent runaway
        firm.productivity = min(firm.productivity, productivity_params.max_productivity)
        
        # --- 5b: DYNAMIC MARKUP (inventory-responsive + mean-reverting) ---
        # Key fix: markup must mean-revert to prevent the "markup ratchet"
        # where chronically low inventory pushes markup to max and kills real wages
        avg_sales = !isempty(firm.sales_history) ? 
            sum(firm.sales_history; init=0.0) / length(firm.sales_history) : 
            max(firm.expected_demand, 1.0)
        
        inventory_coverage = firm.inventory / max(avg_sales, 0.01)
        
        # Inventory-based adjustment (only at extremes, asymmetric)
        # Downward price stickiness: firms cut prices reluctantly (0.5× speed)
        # Upward adjustment: firms raise prices readily (1× speed)
        if inventory_coverage > pricing_params.high_inventory_threshold
            # Too much inventory → cut prices SLOWLY (downward stickiness)
            firm.markup -= pricing_params.markup_adjustment_speed * 0.5
        elseif inventory_coverage < pricing_params.low_inventory_threshold
            # Very low inventory → raise prices readily
            firm.markup += pricing_params.markup_adjustment_speed
        end
        
        # Mean-reversion: always pull markup toward the natural/target level
        # This prevents the ratchet effect where markup drifts to max and stays
        markup_gap = pricing_params.target_markup - firm.markup
        firm.markup += markup_gap * pricing_params.markup_reversion_speed
        
        # Clamp markup to valid range
        firm.markup = clamp(firm.markup, pricing_params.min_markup, pricing_params.max_markup)
        
        # --- 5c: PRODUCTION (inventory-aware, demand-responsive) ---
        # BUG 24 FIX: Production must account for current inventory level.
        # Previously: output = min(capacity, 1.2 * expected_demand)
        # Since expected_demand tracked sales ≈ production ≈ capacity,
        # firms ALWAYS produced at full capacity → 99% utilization, zero inventory.
        #
        # In reality, firms produce to meet expected demand AND maintain a
        # target inventory buffer. If inventory is already at target, they
        # only need to replace what they expect to sell, creating natural slack.
        #
        # Production target = expected_demand + inventory_replenishment
        # Where replenishment = (target_inventory - current_inventory) * speed
        #
        # This creates:
        # - Capacity utilization 75-85% in normal times (healthy slack)
        # - Positive inventory (1-3 months of sales as buffer)
        # - Natural inventory cycle (build in downturns, deplete in upturns)
        
        # Calculate production capacity (limited by labor OR capital)
        labor_output = length(firm.employees) * firm.productivity
        capital_output = firm.capital_stock * investment_params.capital_productivity
        
        # Leontief production: output limited by scarcest factor
        potential_output = min(labor_output, capital_output)
        
        # Inventory-aware production targeting
        target_inventory = firm.expected_demand * inventory_params.target_months
        inventory_gap = target_inventory - firm.inventory
        
        # Replenishment: rebuild inventory toward target (30% of gap per period)
        # Positive gap = need more inventory → produce extra
        # Negative gap = too much inventory → produce less  
        replenishment = inventory_gap * 0.30
        
        # Production target = expected demand + inventory replenishment + small buffer
        # Note: total expected_demand used for production (serves all demand types)
        production_target = firm.expected_demand + replenishment + firm.expected_demand * 0.05
        
        # Don't produce below 50% of expected demand (keep factory running)
        production_target = max(production_target, firm.expected_demand * 0.50)
        
        # Can't exceed capacity
        output = min(potential_output, production_target)
        output = max(output, 0.0)  # Non-negative
        
        # Update capacity metrics
        firm.production_capacity = potential_output
        firm.capacity_utilization = potential_output > 0 ? output / potential_output : 0.0
        
        # Add to inventory
        firm.inventory += output
        
        # --- 5d: UPDATE PRICE (Stability-First Approach) ---
        # Key insight: In reality, prices are sticky and quality improves.
        # A Mac costs the same every year, it just gets better.
        # 
        # OLD (broken): price = marginal_cost * (1 + markup)
        #   → As productivity rises, price falls → deflation spiral
        #
        # NEW: Prices adjust slowly toward a wage-anchored target
        #   → Productivity gains become quality, not price cuts
        #   → Wages anchor prices, preventing deflation
        
        if firm.productivity > 0
            # Price = cost-based with moderate adjustment speed
            # Prices should track costs within a few months, not years.
            # In reality, firms re-price quarterly. At 10%/month, price reaches
            # ~72% of target within a year — realistic stickiness without death spiral.
            marginal_cost = firm.wage_offer / firm.productivity
            cost_based_price = marginal_cost * (1 + firm.markup)
            
            # Asymmetric price adjustment: prices are "sticky downward" in real economies.
            # Firms raise prices quickly to track rising costs but resist cutting prices
            # (menu costs, money illusion, loss aversion). This is well-documented in
            # empirical price-setting literature and creates mild baseline inflation.
            if cost_based_price >= firm.price
                price_adjustment_speed = 0.50  # 50% per period — fast repricing upward
            else
                price_adjustment_speed = 0.25  # 25% per period — sticky downward (menu costs, loss aversion)
            end
            
            if firm.price <= 0
                firm.price = cost_based_price  # Initialize if needed
            else
                firm.price = firm.price * (1 - price_adjustment_speed) + 
                             cost_based_price * price_adjustment_speed
            end
        end
        
        # Increment firm age
        firm.age += 1
    end
    
    #==========================================================================
    # Phase 5e: JOB SEARCH PHASE (Agent-Based)
    # - Employed workers search for better offers
    # - Workers quit if they find significantly better wages
    # - Creates turnover and vacancies that drive wage competition
    ==========================================================================#
    
    run_job_search!(households, active_firms, job_search_params; rng=rng)
    
    #==========================================================================
    # Phase 5f: WAGE POSTING UPDATE
    # - Firms adjust posted wages based on turnover and applicants
    # - High turnover → raise wages to retain
    # - Low applicants → raise wages to attract
    # - Tight labor market → preemptive raises
    ==========================================================================#
    
    # Calculate current unemployment for wage pressure
    n_employed = count(h -> h.employed, households)
    n_total = length(households)
    current_unemp = n_total > 0 ? 1.0 - (n_employed / n_total) : 0.0
    
    update_posted_wages!(active_firms, job_search_params; unemployment_rate=current_unemp)
    
    #==========================================================================
    # Phase 6: WAGE DYNAMICS PHASE
    # - Calculate labor market tightness
    # - Firms adjust wage_offer based on tightness
    # - Workers adjust reservation_wage based on unemployment duration
    # NOTE: This is now secondary to job search wage dynamics
    ==========================================================================#
    
    update_wages!(active_firms, households, wage_params)
    
    #==========================================================================
    # Phase 6b: COST-OF-LIVING ADJUSTMENT (COLA) — BUG 21 FIX
    # 
    # Missing mechanism: In real economies, workers expect and receive
    # cost-of-living adjustments based on inflation expectations. This
    # creates a self-fulfilling baseline inflation rate (~2%/year).
    # It's the expectations-augmented Phillips curve: even at equilibrium
    # unemployment, wages grow by productivity + expected_inflation.
    #
    # Without COLA, our model converges to ~0.4% inflation because
    # productivity growth (~0.9%/yr) almost exactly offsets wage growth
    # (~1.1%/yr), yielding negligible unit labor cost increases.
    #
    # Impact of missing COLA:
    #   - Inflation 0.4% instead of target 1-3%
    #   - Low nominal GDP growth → low tax revenue growth
    #   - Persistent structural deficit (revenue/GDP stuck at 17%)
    #
    # Implementation: All firms adjust wages upward by expected inflation.
    # COLA scales with labor market conditions — full at equilibrium,
    # reduced during high unemployment (employers have bargaining power),
    # enhanced during tight labor markets.
    ==========================================================================#
    
    # COLA: Cost-of-living adjustment for institutional wage stickiness.
    # NOTE: Main wage dynamics come from update_posted_wages! (job search mechanism),
    # which already implements Phillips-curve labor market pressure. COLA is an
    # ADDITIONAL institutional mechanism (union contracts, minimum wage indexing).
    # It must be small enough that combined wage growth (COLA + posted wage adjustment)
    # doesn't consistently exceed price growth, which would crush margins.
    # 
    # Target: 1.0%/year (0.00083/month) — a mild institutional floor on wage growth.
    # Combined with posted wage dynamics (~3-5%/yr in tight markets), total wage 
    # growth is ~4-6%/yr, which matches historical US nominal wage growth.
    target_cola_monthly = wage_params.target_cola_monthly
    
    cola_rate = target_cola_monthly
    
    # Scale by labor market conditions
    if current_unemp > wage_params.cola_severe_slack_threshold
        cola_rate *= wage_params.cola_severe_slack_rate  # Severe slack: minimal COLA
    elseif current_unemp > wage_params.cola_scaling_threshold
        cola_rate *= 1.0 - wage_params.cola_scaling_coefficient * (current_unemp - wage_params.cola_scaling_threshold) / wage_params.cola_scaling_range
    end
    # No amplification for tight labor — posted wages handle that
    
    # Apply COLA to private-sector firm wages only
    # Non-private sectors (govt/nonprofit/religious) have wages set by sector anchoring
    # in Phase 6d, so COLA adjustments would be immediately overwritten.
    # MARGIN-GATED: Unprofitable firms skip COLA — they can't afford cost-of-living
    # adjustments and need to restore profitability first. Profitable firms with thin
    # margins get partial COLA. This prevents the init transient where COLA stacks
    # on top of market wage pressure to crush margins.
    for f in active_firms
        if f.sector in (:private, :contractor, :self_employed)
            f_revenue = max(f.revenue, 1.0)
            f_margin = f.profit / f_revenue
            if f_margin > 0.0
                # Graduated: full COLA at margin threshold+, partial below
                cola_scale = clamp(f_margin / wage_params.cola_margin_threshold, 0.0, 1.0)
                effective_cola = cola_rate * cola_scale
                f.wage_offer *= (1.0 + effective_cola)
                f.posted_wage *= (1.0 + effective_cola)
            end
        end
    end
    
    #==========================================================================
    # Phase 6d: SECTOR-AWARE WAGE ANCHORING (Phase 5 Fix)
    # Non-private sector wages are anchored to market rates with multipliers.
    # This prevents wage convergence across sectors from COLA/job search.
    ==========================================================================#
    
    apply_sector_wage_anchoring!(active_firms, households, economy.step)
    
    #==========================================================================
    # Phase 6c: NON-PRIVATE FIRM DEMAND SIGNALS
    # Non-private firms (nonprofit, government, religious) don't participate
    # in the goods market, so their sales are always 0. Without intervention,
    # the labor market would shrink them to minimum size. Set synthetic demand
    # signals so they maintain their mission-driven staffing levels.
    ==========================================================================#
    
    for f in active_firms
        if f.sector ∉ (:private, :contractor, :self_employed)
            # Synthetic sales = current workforce output (they "produce" services)
            synthetic_output = length(f.employees) * f.productivity
            f.sales = synthetic_output
            # Revenue from their sector funding (wages are paid from cash)
            f.revenue = length(f.employees) * f.wage_offer
        end
    end
    
    #==========================================================================
    # Phase 7: LABOR MARKET PHASE
    # - Update expected demand (EMA of sales history)
    # - Calculate target employees
    # - Process layoffs (gradual)
    # - Process hiring (match unemployed to vacancies)
    ==========================================================================#
    
    run_labor_market!(active_firms, households, params; rng=rng)
    
    #==========================================================================
    # Phase 7b: LABOR FORCE TRANSITIONS (Phase 13: Labor Force Participation)
    # Process transitions between employed/unemployed/caregiver/discouraged.
    # Runs AFTER labor market matching so new hires are already placed.
    # Caregivers and discouraged are non-participants — not counted in U-3.
    ==========================================================================#
    
    # Compute current U-3 for discouraged re-entry logic
    _n_emp_for_lf = 0
    _n_unemp_for_lf = 0
    for h in households
        if h.labor_status == :employed
            _n_emp_for_lf += 1
        elseif h.labor_status == :unemployed
            _n_unemp_for_lf += 1
        end
    end
    _lf_total = _n_emp_for_lf + _n_unemp_for_lf
    _current_u3 = _lf_total > 0 ? _n_unemp_for_lf / _lf_total : 0.0
    
    process_labor_transitions!(households, firms, labor_force_params, _current_u3, rng)
    
    # Ensure employed bool stays in sync with labor_status after transitions
    for h in households
        if h.labor_status == :employed || h.labor_status == :caregiver
            h.employed = true  # Caregivers stay employed (partner works)
        else
            h.employed = false
        end
    end
    
    #==========================================================================
    # Phase 8: WAGE PAYMENT PHASE
    # - Firms pay wages to employees
    # - Update household income and wealth
    ==========================================================================#
    
    # PERFORMANCE: Use households vector directly instead of building a Dict.
    # Since h.id == vector index (set in initialize_economy), households[id] == household.
    # This eliminates O(n) Dict allocation every step.
    # Keep the name for compatibility with code that uses haskey() — define a thin wrapper.
    # Actually, downstream code uses households[emp_id] directly via the vector.
    
    for firm in active_firms
        wage_bill = 0.0
        
        # BUG-12 FIX: Religious firms must not pay wages from negative cash.
        # They can never go bankrupt (hardcoded in firm_dynamics.jl), so negative
        # cash = money created from nothing. Cap wages at available cash.
        n_emps = length(firm.employees)
        full_wage_bill = firm.wage_offer * n_emps
        if firm.sector == :religious && firm.cash < full_wage_bill
            available_cash = max(0.0, firm.cash)
            # Scale wages proportionally: workers get partial pay
            wage_ratio = n_emps > 0 ? available_cash / max(full_wage_bill, 1.0) : 0.0
            actual_wage = firm.wage_offer * wage_ratio
        else
            actual_wage = firm.wage_offer
        end
        
        # Pay each employee
        for emp_id in firm.employees
            if 1 <= emp_id <= length(households)
                h = households[emp_id]
                
                # Pay wage (income already reset to 0 at step start — BUG 18 FIX)
                h.income += actual_wage
                h.wealth += actual_wage
                h.wage = actual_wage
                
                # Increment job tenure
                h.months_at_job += 1
                
                wage_bill += actual_wage
            end
        end
        
        # Deduct wage bill from firm cash
        firm.cash -= wage_bill
    end
    
    # Note: Deposit interest already paid in Banking Phase
    
    #==========================================================================
    # Phase 8b: NON-PRIVATE SECTOR WAGE PAYMENT (Sector Refactor)
    # 
    # Phase 8 now pays ALL workers through active_firms (including government,
    # nonprofit, and religious workers), since these are now real Firm objects.
    # No additional payment needed here.
    #
    # Government and nonprofit firm budgets are replenished in Phase 9a
    # (Government Spending Flow Allocation) from govt.spending channels.
    # The wage payment in Phase 8 deducts from firm.cash first; Phase 9a
    # then injects budget to cover those costs.
    ==========================================================================#
    
    # (No action needed — all workers paid in Phase 8 through their firms)
    
    #==========================================================================
    # Phase 9: GOVERNMENT FISCAL PHASE
    # - Collect income taxes from wages
    # - Collect corporate taxes from profits
    # - Calculate counter-cyclical spending
    ==========================================================================#
    
    # Must recompute after labor market (Phase 7) may have changed employment
    # PERFORMANCE: Single pass for employment count + total wages
    n_employed = 0
    total_wages_paid = 0.0
    n_total = length(households)
    for h in households
        if h.employed
            n_employed += 1
            total_wages_paid += h.wage
        end
    end
    # Use labor-force-based unemployment (U-3 style) for government spending decisions.
    # Discouraged workers are not in the labor force and shouldn't trigger stimulus.
    n_labor_force = n_employed + count(h -> h.labor_status == :unemployed, households)
    n_unemployed_active = count(h -> h.labor_status == :unemployed, households)
    current_unemployment = n_labor_force > 0 ? n_unemployed_active / n_labor_force : 0.0
    
    # Collect income taxes
    income_tax = total_wages_paid * govt.income_tax_rate
    
    # Deduct taxes from household wealth AND income
    # BUG 25 FIX: Income must reflect disposable income (after tax) for the
    # consumption function to work correctly. Previously, h.income = gross wage,
    # but tax and rent were deducted separately from h.wealth. The consumption
    # function used MPC × h.income = MPC × gross_wage for goods consumption.
    # With tax (22%) + rent (30%) + MPC × gross (75%) = 127% of wage,
    # households couldn't save anything — 75% had zero wealth by year 5.
    # Fix: deduct tax from h.income so consumption uses disposable income.
    for h in households
        if h.employed
            tax = h.wage * govt.income_tax_rate
            h.wealth -= tax
            h.income -= tax  # BUG 25: income is now post-tax (disposable)
            h.wealth = max(0.0, h.wealth)
        end
    end
    
    # NOTE: Investment income tax moved to Phase 16d (after all dividends distributed).
    # Firm dividends (Phase 13b) and CommercialBank dividends (Phase 16) are the main
    # sources — taxing here in Phase 9 would miss them entirely due to phase ordering.
    
    # Collect corporate taxes from profitable firms (use last period's profit)
    total_profits = sum((max(0.0, f.profit) for f in active_firms); init=0.0)
    corporate_tax = total_profits * govt.corporate_tax_rate
    
    # Deduct corporate taxes from firm cash
    for f in active_firms
        if f.profit > 0
            tax = f.profit * govt.corporate_tax_rate
            f.cash -= tax
        end
    end
    
    govt.tax_revenue = income_tax + corporate_tax
    
    #==========================================================================
    # Phase 9 (transfer programs): EITC, SNAP, Medicaid
    # Applied AFTER tax collection, BEFORE consumption.
    # These boost disposable income for eligible low-income households.
    # Median wage is the reference point for all thresholds.
    ==========================================================================#
    
    # Compute median wage from employed households for transfer thresholds
    # PERFORMANCE: Use partial sort (selection algorithm) — O(n) vs O(n log n)
    if n_employed > 0
        _wage_buf_transfers = [h.wage for h in households if h.employed]
        _mid_idx_transfers = max(1, length(_wage_buf_transfers) ÷ 2)
        partialsort!(_wage_buf_transfers, _mid_idx_transfers)
        _median_wage_transfers = _wage_buf_transfers[_mid_idx_transfers]
    else
        _median_wage_transfers = 10.0  # Fallback
    end
    
    # Reset transfer tracking
    govt.monthly_eitc_spending = 0.0
    govt.monthly_snap_spending = 0.0
    govt.monthly_medicaid_spending = 0.0
    
    process_government_transfers!(
        households, govt, transfer_params,
        _median_wage_transfers, current_unemployment
    )
    
    # Update potential GDP estimate (structural capacity of the economy)
    # CRITICAL: Potential GDP must be ASYMMETRIC — fast up, very slow down.
    # If it tracks actual GDP downward, government spending becomes pro-cyclical:
    # recession → lower potential → lower base spending → deeper recession → death spiral.
    # In reality, potential GDP represents max output at full employment, which doesn't
    # shrink just because of a demand shortfall.
    if last_metrics !== nothing
        # Use PRIVATE-SECTOR output only for potential GDP to avoid circularity:
        # govt spending → higher GDP → higher potential GDP → higher govt spending.
        # Private-sector revenue is demand-determined and independent of govt budget.
        private_sector_gdp = sum(f.revenue for f in private_firms; init=0.0)
        if private_sector_gdp > govt.potential_gdp
            # Economy growing beyond potential: adjust up quickly (10%/period)
            govt.potential_gdp = govt.potential_gdp * 0.9 + private_sector_gdp * 0.1
        else
            # Economy below potential (recession): adjust down VERY slowly (1%/period)
            # Potential GDP represents structural capacity, not current output
            govt.potential_gdp = govt.potential_gdp * 0.99 + private_sector_gdp * 0.01
        end
    end
    
    # Calculate counter-cyclical government spending
    base_spending = govt.potential_gdp * govt.base_spending
    
    # Counter-cyclical adjustment
    unemployment_gap = current_unemployment - govt.target_unemployment
    
    if unemployment_gap > 0
        # High unemployment: increase spending counter-cyclically
        # With spending_response=10, gap as decimal:
        #   5% unemp (target 5%): gap=0.0, no change
        #   8% unemp: gap=0.03, mult=1.30 (+30%)
        #   10% unemp: gap=0.05, mult=1.50 (+50%)
        #   15% unemp: gap=0.10, mult=2.00 (doubled)
        spending_multiplier = 1.0 + govt.spending_response * unemployment_gap
        spending_multiplier = min(spending_multiplier, govt.spending_multiplier_cap)
    else
        # Low unemployment: reduce spending to build fiscal surplus
        # This is crucial for debt sustainability — the government must save
        # during booms to fund spending during recessions.
        # BUG 18 FIX required stronger surplus: fixing income accumulation removed
        # artificial demand, making recessions deeper and debt higher. Stronger
        # boom surplus compensates by building larger fiscal buffers during expansions.
        # At 3% unemployment (2% below target): mult = 1.0 + (-0.02) × 5 = 0.90
        # At 0% unemployment (5% below target): mult = 1.0 + (-0.05) × 5 = 0.75
        spending_multiplier = 1.0 + unemployment_gap * govt.surplus_spending_response
        spending_multiplier = max(govt.surplus_spending_floor, spending_multiplier)
    end
    
    # Max spending cap scales with MONTHLY potential GDP
    # Allow up to 50% of monthly GDP during crisis
    max_spending = govt.potential_gdp * govt.max_spending_gdp_share
    govt.spending = min(base_spending * spending_multiplier, max_spending)
    
    # ========== DEBT CEILING ENFORCEMENT (CRITICAL) ==========
    # This is a HARD constraint - governments cannot borrow infinitely
    # Real-world examples: Greece 2015, Argentina, Zimbabwe
    # NOTE: potential_gdp is MONTHLY. Debt ratios are conventionally measured
    # against ANNUAL GDP, so we multiply by 12.
    
    annual_potential_gdp = govt.potential_gdp * 12
    debt_ratio = govt.debt / max(annual_potential_gdp, 1.0)
    
    # Fiscal consolidation: prevent debt from ratcheting up across business cycles.
    # Graduated approach: mild pressure at moderate debt, stronger at high debt.
    # Thresholds set generously (Japan operates at >250% for decades) to allow
    # sufficient counter-cyclical stimulus during the initial adjustment period.
    if debt_ratio > govt.fiscal_strong_threshold  # Above 150% of GDP — strong consolidation
        consolidation = min(govt.fiscal_strong_cap, (debt_ratio - govt.fiscal_strong_threshold) * govt.fiscal_strong_rate)
        govt.spending *= (1.0 - consolidation)
    elseif debt_ratio > govt.fiscal_moderate_threshold  # Above 100% of GDP — moderate
        consolidation = min(govt.fiscal_moderate_cap, (debt_ratio - govt.fiscal_moderate_threshold) * govt.fiscal_moderate_rate)
        govt.spending *= (1.0 - consolidation)
    elseif debt_ratio > govt.fiscal_mild_threshold  # Above 60% of GDP — mild
        consolidation = min(govt.fiscal_mild_cap, (debt_ratio - govt.fiscal_mild_threshold) * govt.fiscal_mild_rate)
        govt.spending *= (1.0 - consolidation)
    end
    
    # Hard brake at extreme levels (sovereign debt crisis):
    # Japan has operated above 250% for decades, so use 400% as the hard cap
    if debt_ratio > govt.sovereign_crisis_threshold  # Sovereign crisis
        govt.spending = min(govt.spending, govt.tax_revenue * govt.sovereign_crisis_spending_cap)
    elseif debt_ratio > govt.severe_stress_threshold  # Severe stress
        govt.spending *= govt.severe_stress_multiplier
    end
    
    # Prevent debt from going negative (would be a surplus), floor at 0
    # Note: debt CAN decrease if spending < revenue
    
    #==========================================================================
    # Phase 9a: GOVERNMENT SPENDING FLOW ALLOCATION
    # Split total government spending into channels per the proxy government model.
    # This is THE key mechanism for how government cuts become private-sector job losses.
    #
    # govt.spending (total)
    # ├── 40% → Direct payroll (government establishment wage bills)
    # ├── 25% → Grants (nonprofit establishment revenue)
    # ├── 20% → Contracts (contractor firm revenue — flows in Phase 11)
    # └── 15% → Transfer payments (direct to households)
    ==========================================================================#
    
    sp = params.sector_params
    
    # Total spending available for allocation
    total_govt_spend = govt.spending
    
    # Channel allocation
    gf.total = total_govt_spend
    gf.direct_payroll = total_govt_spend * sp.govt_direct_payroll_share    # 40%
    gf.grants = total_govt_spend * sp.govt_grants_share                    # 25%
    gf.contracts = total_govt_spend * sp.govt_contracts_share              # 20%
    gf.transfers = total_govt_spend * sp.govt_transfers_share              # 15%
    
    # --- Direct Payroll: Budget allocated to government establishments ---
    # PERFORMANCE: Use cached govt_firms instead of filter()
    total_govt_workers_9a = sum(length(f.employees) for f in govt_firms_cached; init=1)
    for f in govt_firms_cached
        worker_share = length(f.employees) / total_govt_workers_9a
        f.cash += gf.direct_payroll * worker_share  # Budget allocation
        
        # BUG-13 FIX: Cap government firm cash to prevent unbounded accumulation.
        # When firms lose workers, budget injection > wage bill, and slow hiring
        # means excess cash piles up for months. Cap at 3 months of full-staff wages.
        max_govt_cash = f.wage_offer * max(f.initial_employees, 1) * 3.0
        if f.cash > max_govt_cash
            excess = f.cash - max_govt_cash
            f.cash = max_govt_cash
            govt.tax_revenue += excess  # Return excess to government
        end
    end
    
    # --- Grants: Revenue allocated to nonprofit establishments ---
    # Phase 4 FIX: Grant sizing based on ACTUAL COSTS (wage bill x overhead factor).
    # Grants target 60% of nonprofit operating costs, scaling proportionally if 
    # the budget is insufficient. This tracks wage growth (from COLA) automatically,
    # preventing the slow cash drain where grants lag behind rising wages.
    # PERFORMANCE: Use cached nonprofit_firms instead of filter()
    nonprofit_firms_9a = nonprofit_firms_cached
    total_np_initial = sum(max(f.initial_employees, 1) for f in nonprofit_firms_9a; init=1)
    
    # Calculate actual costs for proper grant sizing
    total_np_costs = sum(max(f.initial_employees, length(f.employees)) * f.wage_offer * 1.3 for f in nonprofit_firms_9a; init=0.0)
    target_grants = total_np_costs * 0.60  # Grants should cover 60% of costs
    grant_budget_avail = gf.grants
    grant_scale = min(1.0, grant_budget_avail / max(target_grants, 1.0))
    
    for f in nonprofit_firms_9a
        # Grant sized to cover 60% of this firm's actual costs
        f_costs = max(f.initial_employees, length(f.employees)) * f.wage_offer * 1.3
        grant_amount = f_costs * 0.60 * grant_scale
        f.grant_budget = grant_amount  # Track for reference
        f.cash += grant_amount  # Budget allocation
        f.revenue += grant_amount  # Counts as revenue for metrics
    end
    
    # --- Contracts: Revenue to contractor firms ---
    # This flows through goods market in Phase 11 (replaces old govt spending distribution)
    
    # --- Transfers: Direct to households ---
    # Social Security analog, supplemental income, etc.
    # Distribute to unemployed + bottom 50% of wealth (progressive targeting)
    # PERFORMANCE: Use pre-allocated sort buffer instead of collect() + sort()
    # Must copy NOW (after wealth has been modified by tax/transfers above)
    copyto!(_hh_sort_buf, households)
    sort!(_hh_sort_buf, by=h->h.wealth)
    n_recipients = max(1, round(Int, length(households) * 0.50))  # bottom 50%
    # Also include all unemployed
    recipient_set = Set{Int}()
    sizehint!(recipient_set, n_recipients + count(h -> !h.employed, households))
    for h in households
        if !h.employed
            push!(recipient_set, h.id)
        end
    end
    for i in 1:n_recipients
        push!(recipient_set, _hh_sort_buf[i].id)
    end
    transfer_per_person = gf.transfers / max(length(recipient_set), 1)
    for h in households
        if h.id in recipient_set
            h.income += transfer_per_person
            h.wealth += transfer_per_person
        end
    end
    
    #==========================================================================
    # Phase 9a2: HOUSEHOLD DONATIONS (Phase 4: Nonprofit & Religious Funding)
    # - Employed households donate ~1.5% of disposable income to nonprofits
    # - ~40% of households donate ~3.5% to religious organizations (tithing)
    # - Donations are stable income that supplements grants/fees
    #
    # US charitable giving: ~2% of GDP total. Religious orgs receive ~31% of that.
    # Church-attending households (~40% of US) give 2-5% of income to their church.
    ==========================================================================#
    
    # PERFORMANCE: Replaced filter(h -> h.employed, households) with inline checks.
    # Avoids allocating a ~20K employed_hh array every step.
    _any_employed = n_employed > 0
    
    if _any_employed && !isempty(nonprofit_firms_9a)
        # --- Nonprofit donations: 1.5% of employed household disposable income ---
        total_np_donations = 0.0
        for h in households
            if !h.employed; continue; end
            donation = h.income * 0.015  # 1.5% of income
            donation = min(donation, h.wealth * 0.05)  # Safety: max 5% of wealth
            h.wealth -= donation
            h.income -= donation
            h.wealth = max(0.0, h.wealth)
            total_np_donations += donation
        end
        
        # Distribute to nonprofits proportional to initial size
        if total_np_donations > 0
            for f in nonprofit_firms_9a
                initial_share = max(f.initial_employees, 1) / total_np_initial
                donation_income = total_np_donations * initial_share
                f.cash += donation_income
                f.revenue += donation_income
            end
        end
    end
    
    # --- Religious donations: ~40% of households tithe ~3.5% of income ---
    # PERFORMANCE: Use cached religious_firms instead of filter()
    religious_firms_9a = religious_firms_cached
    if _any_employed && !isempty(religious_firms_9a)
        total_rel_donations = 0.0
        # ~40% of employed households are "congregation members"
        # Use household ID mod for stable, deterministic subset
        for h in households
            if !h.employed; continue; end
            if h.id % 5 <= 1  # ~40% of households (0 and 1 out of 0-4)
                donation = h.income * 0.035  # 3.5% of income (tithing)
                donation = min(donation, h.wealth * 0.05)  # Safety cap
                h.wealth -= donation
                h.income -= donation
                h.wealth = max(0.0, h.wealth)
                total_rel_donations += donation
            end
        end
        
        # Distribute evenly among religious organizations
        if total_rel_donations > 0
            per_org = total_rel_donations / length(religious_firms_9a)
            for f in religious_firms_9a
                f.cash += per_org
                f.revenue += per_org
            end
        end
    end
    
    #==========================================================================
    # Phase 9a3: NONPROFIT FEE INCOME (Phase 4: Service Fees)
    # Nonprofits earn fees for services: hospital charges, clinic co-pays,
    # tuition, counseling fees, etc. In reality, ~50% of nonprofit revenue
    # comes from fees/charges (hospitals especially). We model fees as 25%
    # of operating costs, deducted from household spending.
    ==========================================================================#
    
    # PERFORMANCE: replaced employed_hh references with inline checks
    if !isempty(nonprofit_firms_9a) && _any_employed
        total_np_fees = 0.0
        for f in nonprofit_firms_9a
            f_costs = length(f.employees) * f.wage_offer * 1.3  # Operating costs with overhead
            fee_income = f_costs * 0.25  # Fees cover ~25% of costs
            f.cash += fee_income
            f.revenue += fee_income
            total_np_fees += fee_income
        end
        
        # Deduct fee payments from employed households proportionally to income
        if total_np_fees > 0
            total_employed_income = 0.0
            for h in households
                if h.employed
                    total_employed_income += h.income
                end
            end
            total_employed_income = max(total_employed_income, 1.0)
            for h in households
                if h.employed
                    fee_share = h.income / total_employed_income
                    fee_payment = total_np_fees * fee_share
                    h.wealth -= fee_payment
                    h.income -= fee_payment  # Reduces disposable income
                    h.wealth = max(0.0, h.wealth)
                end
            end
        end
    end
    
    #==========================================================================
    # Phase 9b: HOUSING PHASE
    # - Collect rent from all households (non-tradable sector)
    # - Rent rises with wages (inflation anchor)
    # - Distribute landlord profits to wealthy households
    # 
    # This is crucial: housing absorbs ~30% of income with RISING prices,
    # preventing the deflation spiral from productivity gains in tradables.
    ==========================================================================#
    
    housing = economy.housing
    
    # Calculate average wage for rent adjustment
    avg_wage_for_rent = total_wages_paid / max(n_employed, 1)
    
    # Collect rent from all households
    total_rent = collect_rent!(housing, households, avg_wage_for_rent)
    
    # Distribute landlord profits to wealthy households
    distribute_landlord_profits!(housing, households)
    
    # Housing construction (creates investment demand)
    available_credit = lending_capacity(cbank)
    housing_construction = run_housing_construction!(housing, available_credit)
    
    #==========================================================================
    # Phase 9c: HOUSING MARKET UPDATE (Phase 7)
    # - Update home price index based on market conditions
    # - Scale household home values with market
    # - Process mortgage payments
    # - Check for foreclosures
    # - Calculate housing wealth effect on consumption
    #
    # Housing wealth is 60-70% of median household net worth.
    # Leverage amplification: 20% price drop = 100% equity loss at 80% LTV.
    ==========================================================================#
    
    housing_market = economy.housing_market
    
    # Calculate median income for housing market
    # PERFORMANCE: Approximate median with a partial sort (selection) instead of full sort.
    # nth! is O(n) vs O(n log n) for sort, and avoids allocating a sorted copy.
    median_income = if n_employed > 0
        _wage_buf = [h.wage for h in households if h.employed]
        mid_idx = max(1, length(_wage_buf) ÷ 2)
        partialsort!(_wage_buf, mid_idx)
        _wage_buf[mid_idx]
    else
        avg_wage_for_rent
    end
    
    # Update housing market (price index, bubble/crash dynamics)
    housing_price_change = update_housing_market!(
        housing_market,
        median_income,
        housing_market_params,
        rng
    )
    
    # Reset monthly foreclosure counter
    housing_market.foreclosures_this_month = 0
    
    # Process each homeowner
    for h in households
        if h.home_value > 0
            # --- 1. Scale home value with market ---
            update_household_housing!(h, housing_market, housing_market_params)
            
            # --- 2. Process mortgage payment ---
            # NOTE: Mortgage payments are already deducted from h.wealth in
            # process_mortgage_payment!. We do NOT deduct from h.income because
            # that would double-count the expense and crash consumption.
            # In reality, mortgage payments reduce disposable income, but our
            # consumption function uses income directly, so the wealth reduction
            # naturally limits consumption through the wealth channel.
            if h.mortgage_balance > 0
                payment_made = process_mortgage_payment!(h, housing_market_params)
            end
            
            # --- 3. Check for foreclosure ---
            if h.months_delinquent > 0
                # Phase 10: Capture mortgage info before foreclosure for bank loss calculation
                pre_foreclosure_mortgage = h.mortgage_balance
                pre_foreclosure_home_value = h.home_value
                
                foreclosed = process_foreclosure!(h, housing_market, housing_market_params)
                # Foreclosed household becomes renter (will pay rent in HousingSector)
                
                # Phase 10: Process bank loss from foreclosure
                if foreclosed
                    process_foreclosure_loss!(
                        economy.banking_sector,
                        pre_foreclosure_mortgage,
                        pre_foreclosure_home_value
                    )
                end
            end
        end
    end
    
    # --- 4. Renter home purchases (BUG-002 fix) ---
    # Without this, homeownership can only decrease via foreclosures.
    # Each month, a fraction of eligible renters buy homes.
    process_home_purchases!(
        households,
        housing_market,
        housing_market_params,
        economy.banking_sector,
        current_unemployment,
        rng
    )
    
    # --- 5. Housing turnover (sell & rebuy) ---
    # Homeowners periodically sell and buy new homes, refreshing the mortgage pool.
    # Without this, all mortgages amortize to zero and bank assets collapse.
    process_housing_turnover!(
        households,
        housing_market,
        housing_market_params,
        economy.banking_sector,
        rng
    )
    
    # Update housing market aggregate statistics
    # PERFORMANCE: Single pass instead of filter() + multiple sum() passes
    _total_home_equity = 0.0
    _total_mortgage_debt = 0.0
    _total_ltv = 0.0
    _n_homeowners = 0
    for h in households
        if h.home_value > 0
            _n_homeowners += 1
            _total_home_equity += h.home_equity
            _total_mortgage_debt += h.mortgage_balance
            _total_ltv += h.ltv
        end
    end
    housing_market.total_home_equity = _total_home_equity
    housing_market.total_mortgage_debt = _total_mortgage_debt
    housing_market.homeownership_rate = _n_homeowners / length(households)
    
    # === Sync bank mortgage assets to actual household mortgage balances ===
    # Without this, mortgage amortization reduces h.mortgage_balance but not bank.mortgage_loans,
    # causing bank assets and household debt to diverge over time.
    for bank in economy.banking_sector.banks
        bank.mortgage_loans = _total_mortgage_debt * bank.market_share
        bank.assets = bank.mortgage_loans + bank.firm_loans
    end
    if _n_homeowners > 0
        housing_market.avg_ltv = _total_ltv / _n_homeowners
    end
    
    # Calculate housing wealth effect (affects consumption)
    housing_wealth_effect = calculate_housing_wealth_effect(
        households,
        housing_market,
        housing_market_params
    )
    
    #==========================================================================
    # Phase 10: CONSUMPTION PHASE
    # - Calculate desired consumption for each household
    ==========================================================================#
    
    # (Consumption calculated inside clear_goods_market!)
    
    #==========================================================================
    # Phase 11: MARKET CLEARING PHASE
    # - Allocate household demand to firms
    # - Execute transactions
    # - Government buys from CONTRACTORS (not all firms)
    # - Contractors buy intermediate goods from suppliers (multiplier effect!)
    ==========================================================================#
    
    # PERFORMANCE: Merged revenue/sales reset + synthetic demand into single pass
    for firm in active_firms
        firm.revenue = 0.0
        firm.sales = 0.0
        # Re-establish synthetic demand signals for non-private firms AFTER reset.
        if firm.sector ∉ (:private, :contractor, :self_employed)
            synthetic_output = length(firm.employees) * firm.productivity
            firm.sales = synthetic_output
            firm.revenue = length(firm.employees) * firm.wage_offer
        end
    end
    
    # Clear the goods market (household demand)
    clear_goods_market!(
        private_firms, 
        households, 
        market_params;
        unemployment_benefit_rate = fund.benefit_rate
    )
    
    # ========== INVESTMENT SPENDING (Inter-firm demand) ==========
    # Investment creates demand for capital goods from other firms
    # This is the KEY mechanism that closes the savings→investment leak
    #
    # BUG 24 FIX: Investment spending represents ORDERS for capital goods,
    # which are produced to order, not drawn from retail inventory.
    # Revenue and sales are tracked (for demand signals and money flow),
    # but physical inventory is NOT depleted. This is consistent with how
    # capital goods work in reality: a factory orders a new machine, the
    # machine manufacturer builds it to spec, it doesn't sit on a shelf.
    
    if total_investment > 0 && !isempty(private_firms)
        total_capacity = sum(length(f.employees) * f.productivity for f in private_firms; init=1.0)
        
        for f in private_firms
            firm_capacity = length(f.employees) * f.productivity
            firm_share = firm_capacity / total_capacity
            inv_spending_on_firm = total_investment * firm_share
            
            units_demanded = inv_spending_on_firm / max(f.price, 0.01)
            # Capital goods are produced to order, not from retail inventory
            f.sales += units_demanded
            f.revenue += inv_spending_on_firm
            # NOTE: inventory NOT depleted (produced to order)
        end
    end
    
    # ========== GOVERNMENT CONTRACT SPENDING (Proxy Government Model) ==========
    # Government contracts flow to contractor firms (sector == :contractor).
    # These firms also sell on the private market, so contract revenue is additive.
    # When govt contracts shrink → contractor revenue drops → normal private-sector
    # firing dynamics kick in (fast). This is the key transmission mechanism.
    #
    # Only the CONTRACT portion (20%) of govt.spending flows here.
    # Direct payroll (40%) and grants (25%) were allocated in Phase 9a.
    # Transfers (15%) went directly to households in Phase 9a.
    
    # PERFORMANCE: Use cached contractor_firms instead of filter()
    contractor_firms = contractor_firms_cached
    if gf.contracts > 0 && !isempty(contractor_firms)
        # === Phase 5: Counter-cyclical stimulus ===
        # When unemployment is high, govt increases contract spending (Keynesian stimulus).
        # Extra money comes from deficit spending during downturns.
        # PERFORMANCE: Reuse unemployment rate computed earlier  
        unemp_rate_for_contracts = current_unemployment
        contract_multiplier = 1.0
        if unemp_rate_for_contracts > 0.06
            contract_multiplier = 1.0 + (unemp_rate_for_contracts - 0.06) * 2.0
            contract_multiplier = min(contract_multiplier, 1.3)  # Cap at 30% boost
        end
        adjusted_contracts = gf.contracts * contract_multiplier
        
        # Extra stimulus spending adds to government deficit
        if contract_multiplier > 1.0
            stimulus_extra = adjusted_contracts - gf.contracts
            govt.spending += stimulus_extra
        end
        
        # === Phase 5: Contract revenue stickiness ===
        # Contracts adjust slowly (15%/month toward target), not instantaneously.
        # This smooths the transmission of government spending changes to contractors.
        # Distribute based on initial_employees (stable, not current capacity which creates feedback loop)
        total_contractor_initial = sum(max(f.initial_employees, 1) for f in contractor_firms; init=1.0)
        
        # PERFORMANCE: Pre-compute avg private firm revenue outside contractor loop
        _avg_priv_rev_cached = 0.0
        _n_pure_private_cached = 0
        _sum_priv_rev_cached = 0.0
        for ff in active_firms
            if ff.sector == :private
                _n_pure_private_cached += 1
                _sum_priv_rev_cached += ff.revenue
            end
        end
        if _n_pure_private_cached > 0
            _avg_priv_rev_cached = _sum_priv_rev_cached / _n_pure_private_cached
        end
        
        for f in contractor_firms
            initial_share = max(f.initial_employees, 1) / total_contractor_initial
            target_contract_revenue = adjusted_contracts * initial_share
            
            # Smooth adjustment: 85% previous + 15% new target
            if f.prev_contract_revenue > 0
                actual_contract_revenue = f.prev_contract_revenue * 0.85 + target_contract_revenue * 0.15
            else
                actual_contract_revenue = target_contract_revenue  # First period: no smoothing
            end
            
            # Store for next period
            f.prev_contract_revenue = actual_contract_revenue
            
            # === Phase 5: Contract revenue cap ===
            # Cap contract revenue per firm at 1.5× average private firm revenue.
            # Prevents contracts from making contractor firms unrealistically large
            # relative to comparable private firms.
            # PERFORMANCE: Use pre-computed avg private firm revenue (hoisted outside loop)
            avg_priv_rev = _avg_priv_rev_cached
            if avg_priv_rev > 0
                max_contract_rev = avg_priv_rev * 1.5
                if actual_contract_revenue > max_contract_rev
                    excess = actual_contract_revenue - max_contract_rev
                    actual_contract_revenue = max_contract_rev
                    # Excess rolls to transfers (redistributed to households)
                    gf.transfers += excess
                end
            end
            
            units_demanded = actual_contract_revenue / max(f.price, 0.01)
            f.sales += units_demanded
            f.revenue += actual_contract_revenue
            # Contracts are produced to order, not from inventory
        end
    end
    
    # ========== HOUSING MAINTENANCE SPENDING (Demand Recirculation) ==========
    # Housing operating costs (maintenance, repairs, property services) flow to firms.
    # Without this, 30% of all rent is DESTROYED — a massive demand leak.
    #
    # BUG 24 FIX: Maintenance services are performed on-site, not drawn
    # from retail inventory. Revenue flows but no inventory depletion.
    housing_maintenance = housing.operating_costs_this_period
    if housing_maintenance > 0 && !isempty(private_firms)
        total_capacity = sum(length(f.employees) * f.productivity for f in private_firms; init=1.0)
        
        for f in private_firms
            firm_capacity = length(f.employees) * f.productivity
            firm_share = firm_capacity / total_capacity
            maint_on_firm = housing_maintenance * firm_share
            
            units_demanded = maint_on_firm / max(f.price, 0.01)
            # Services: no physical inventory consumed
            f.sales += units_demanded
            f.revenue += maint_on_firm
            # NOTE: inventory NOT depleted (services, not physical goods)
        end
    end
    
    # Add revenue to firm cash (money flows from households, government, inter-firm, and housing)
    # Non-private firms (government, nonprofit, religious) already receive cash
    # from Phase 9a budget allocations. Their "revenue" is synthetic (for demand signals)
    # and should NOT be added to cash again (that would create money from nothing).
    for firm in active_firms
        if firm.sector in (:private, :contractor, :self_employed)
            firm.cash += firm.revenue
        end
        
        # Safety bounds to prevent numerical explosion
        firm.cash = clamp(firm.cash, -1e9, 1e9)
        firm.inventory = clamp(firm.inventory, 0.0, 1e6)
        firm.revenue = clamp(firm.revenue, 0.0, 1e6)
    end
    
    #==========================================================================
    # Phase 12: INVENTORY MANAGEMENT PHASE
    # - Update production targets based on inventory coverage
    # - Apply inventory depreciation (2% spoilage)
    ==========================================================================#
    
    # Phase 5 FIX: Only private-sector firms have inventory to manage.
    # Nonprofits, government, and religious orgs provide services, not goods.
    update_all_production_targets!(private_firms, inventory_params)
    
    # Apply depreciation (private firms only — others have no inventory)
    apply_inventory_depreciation!(private_firms, inventory_params)
    
    #==========================================================================
    # Phase 13: PROFIT CALCULATION PHASE
    # - Calculate firm profits
    # - Update retained earnings
    # - Track insolvency
    ==========================================================================#
    
    for firm in active_firms
        # Non-private firms: sector-specific accounting (Phase 4)
        if firm.sector ∉ (:private, :contractor, :self_employed)
            wage_bill = length(firm.employees) * firm.wage_offer
            overhead = wage_bill * 0.3  # Operating overhead (rent, supplies, etc.)
            firm.costs = wage_bill + overhead
            
            if firm.sector == :nonprofit
                # Phase 4: Nonprofit surplus handling -- no dividends.
                # Surplus builds reserves (cash), deficit draws from reserves.
                firm.profit = 0.0
                firm.retained_earnings = max(0.0, firm.cash)  # Track reserves
                
                # Insolvency: only if cash depleted AND revenue collapsed
                if firm.cash <= 0 && firm.revenue < firm.costs * 0.5
                    firm.months_insolvent += 1
                else
                    firm.months_insolvent = max(0, firm.months_insolvent - 1)
                end
            elseif firm.sector == :religious
                # Religious: surplus builds reserves, deficit draws from reserves.
                firm.profit = 0.0
                firm.retained_earnings = max(0.0, firm.cash)
                # Insolvency only if cash deeply negative for extended period
                if firm.cash < -wage_bill * 3
                    firm.months_insolvent += 1
                else
                    firm.months_insolvent = max(0, firm.months_insolvent - 1)
                end
            else
                # Government: cannot go insolvent
                firm.profit = 0.0
                firm.retained_earnings = 0.0
                firm.months_insolvent = 0
            end
            update_profit_history!(firm)
            continue
        end
        
        # Calculate wage bill
        wage_bill = length(firm.employees) * firm.wage_offer
        
        # Total costs = wages + working capital interest + investment loan interest + depreciation
        wc_interest = firm.interest_due
        inv_interest = firm.investment_loan * (investment_params.investment_loan_rate / 12)
        
        # BUG 31 FIX: Include depreciation as a cost in profit calculation.
        # Previously, depreciation was only applied physically (capital_stock reduced)
        # but NOT counted as a cost. This overstated profits by ~75%, causing:
        # - Excess dividends (~5% of GDP/month flowing to households from thin air)
        # - Excess corporate taxes
        # - Insufficient cash for maintenance investment
        # - Capital stock declining 9% over 20 years
        #
        # In real accounting (GAAP/IFRS), depreciation is ALWAYS a cost. It's a
        # non-cash charge (the actual cash outflow is via maintenance investment
        # in the investment phase), but it reduces reported profit, which in turn
        # reduces dividends and corporate taxes — keeping more cash in the firm
        # for actual capital maintenance.
        #
        # Depreciation charge = physical depreciation × replacement cost
        # Uses wage-anchored replacement cost (0.30 × wage_offer) instead of fixed $10.
        # Previous fixed $10 caused depreciation to be 30-35% of revenue when capital
        # stock accumulated through maintenance+growth investment, causing persistent
        # negative margins (-12% to -15%) at all scales.
        # With 0.30 × wage ≈ $3 at base_wage=10, depreciation is ~10% of revenue,
        # matching real US corporate depreciation (10-15% of revenue).
        depreciation_units = firm.capital_stock * investment_params.depreciation_rate
        # Depreciation charge: use wage-anchored replacement cost instead of fixed constant.
        # Fixed 10.0 caused depreciation to be 30% of revenue when capital stock bloated.
        # Real US corporate depreciation is 10-15% of revenue.
        # Using firm's wage_offer as anchor keeps depreciation proportional to firm scale.
        capital_cost_per_unit = firm.wage_offer * investment_params.depreciation_cost_fraction  # ~$1.2 at base_wage=10 (depreciation ~4% of revenue, reduces cost burden)
        depreciation_charge = depreciation_units * capital_cost_per_unit
        
        firm.costs = wage_bill + wc_interest + inv_interest + depreciation_charge
        
        # Profit = revenue - costs (now includes depreciation)
        firm.profit = firm.revenue - firm.costs
        
        # Update profit history
        update_profit_history!(firm)
        
        # Update retained earnings (accumulate profits for future investment)
        if firm.profit > 0
            # Retain portion of profits, rest becomes dividends
            retention_rate = 1.0 - investment_params.dividend_rate
            firm.retained_earnings += firm.profit * retention_rate
        else
            # Losses reduce retained earnings
            firm.retained_earnings += firm.profit  # profit is negative
            firm.retained_earnings = max(0.0, firm.retained_earnings)
        end
        
        # Update insolvency tracking (nuanced to give recovering firms a chance)
        net_worth = firm_net_worth(firm)
        
        if net_worth < 0 && firm.profit < 0
            # Truly distressed: negative net worth AND currently losing money
            firm.months_insolvent += 1
        elseif net_worth < 0 && firm.profit >= 0
            # Recovering: still negative net worth but now profitable
            # Hold the counter steady - give them a chance
            # (Don't increase, don't reset - they're working their way out)
        elseif firm.cash < 0 && firm.profit < 0
            # Cash negative and losing money: count as distressed
            firm.months_insolvent += 1
        elseif firm.cash < 0 && firm.profit >= 0
            # Cash negative but profitable: recovering, reduce counter slowly
            firm.months_insolvent = max(0, firm.months_insolvent - 1)
        else
            # Fully solvent: positive cash and positive net worth
            # Reset counter (but gradually if it was high)
            if firm.months_insolvent > 6
                firm.months_insolvent = max(0, firm.months_insolvent - 2)
            else
                firm.months_insolvent = 0
            end
        end
    end
    
    # Note: deficit/debt calculated at end after all spending is tallied
    # (including government wages from Phase 15b)
    
    #==========================================================================
    # Phase 13a: DEBT SERVICE (Phase 8: Firm Debt & Insolvency)
    # - Calculate debt service (interest + principal) for each firm
    # - Pay debt service before dividends (seniority)
    # - Track debt distress (inability to service debt)
    # - Trigger insolvency after prolonged distress
    #
    # Debt service creates financial fragility: leveraged firms fail first
    # in downturns, even if underlying operations are viable.
    ==========================================================================#
    
    total_debt_service_paid = 0.0
    total_debt_defaults = 0.0
    firms_in_distress = 0
    new_insolvencies = 0
    
    for firm in active_firms
        # Skip non-private firms (funded by grants/taxes, not debt)
        if firm.sector ∉ (:private, :contractor, :self_employed)
            firm.debt_service_due = 0.0
            firm.months_debt_distress = 0
            continue
        end
        
        # Skip already insolvent firms
        if firm.is_insolvent
            continue
        end
        
        # Phase 13a handles WORKING CAPITAL loans only.
        # Investment loans are already serviced in Phase 4 via
        # process_investment_loan_payments!() — including them here
        # would cause double amortization (2%/month instead of 1%/month),
        # keeping firm debt/GDP artificially low (~7% vs target 25-80%).
        wc_debt = firm.loan_balance
        
        if wc_debt <= 0
            firm.debt_service_due = 0.0
            firm.months_debt_distress = max(0, firm.months_debt_distress - 1)
            continue
        end
        
        # Calculate debt service on working capital only:
        # 1. Interest = wc_debt × monthly rate
        # 2. Principal = wc_debt × repayment rate
        monthly_interest_rate = firm.firm_interest_rate / 12
        interest_payment = wc_debt * monthly_interest_rate
        principal_payment = wc_debt * firm_debt_params.principal_repayment_rate
        
        debt_service = interest_payment + principal_payment
        firm.debt_service_due = debt_service
        
        # Attempt to pay debt service from cash
        if firm.cash >= debt_service
            # Firm can fully service debt
            firm.cash -= debt_service
            total_debt_service_paid += debt_service
            
            # Pay down working capital principal only
            firm.loan_balance = max(0.0, firm.loan_balance - principal_payment)
            
            # Recover from distress (slowly)
            firm.months_debt_distress = max(0, firm.months_debt_distress - 1)
        else
            # Firm cannot fully service debt — enter/continue distress
            firms_in_distress += 1
            
            # Pay what we can (partial payment)
            partial_payment = max(0.0, firm.cash * 0.8)  # Keep 20% for minimal operations
            firm.cash -= partial_payment
            total_debt_service_paid += partial_payment
            
            # The shortfall becomes "distress" — unpaid interest accrues
            shortfall = debt_service - partial_payment
            
            # Check distress threshold: cash < X months of debt service
            cash_coverage = firm.cash / max(debt_service, 0.01)
            
            if cash_coverage < firm_debt_params.distress_cash_threshold
                firm.months_debt_distress += 1
                
                # Check for insolvency trigger
                if firm.months_debt_distress >= firm_debt_params.insolvency_months
                    # Firm becomes insolvent
                    firm.is_insolvent = true
                    new_insolvencies += 1
                    
                    # Track the default amount (remaining debt)
                    default_amount = total_debt(firm)
                    total_debt_defaults += default_amount
                    
                    # Record bad debt on commercial bank (legacy tracking)
                    cbank.total_bad_debt += default_amount
                    
                    # Phase 10: Process firm default through banking sector
                    # This distributes losses to individual banks by market share
                    process_firm_default!(economy.banking_sector, default_amount)
                end
            else
                # Has some cash buffer, reduce distress slowly
                firm.months_debt_distress = max(0, firm.months_debt_distress - 1)
            end
        end
    end
    
    #==========================================================================
    # Phase 13b: DIVIDEND DISTRIBUTION (DYNAMIC)
    # Distribute firm profits to households (closes profit leak)
    # Dividend rate adjusts based on profitability and cash position
    #
    # Phase 4/5: Dividends flow to INVESTMENT WEALTH holders (stockholders).
    # Top 20% owns 91% of stocks, so they receive 91% of dividends.
    # Investment income tracked separately for quintile-specific MPC.
    ==========================================================================#
    
    # Reset investment income for this period
    for h in households
        h.investment_income = 0.0
    end
    
    # Calculate dynamic dividends for each firm
    total_dividends = 0.0
    
    for f in active_firms
        if f.profit <= 0 || f.sector ∉ (:private, :contractor, :self_employed)
            continue  # No dividends if not profitable or not private sector
        end
        
        # Phase 8: No dividends for insolvent or distressed firms
        if f.is_insolvent || f.months_debt_distress > 0
            continue
        end
        
        # Calculate effective dividend rate based on firm health
        effective_rate = investment_params.dividend_rate  # Base: 50%
        
        # Reduce dividends if profit margin is low
        revenue = max(f.revenue, 1.0)
        profit_margin = f.profit / revenue
        
        if profit_margin < 0.02  # Less than 2% margin
            effective_rate *= 0.3  # Only pay 30% of normal
        elseif profit_margin < 0.05  # Less than 5% margin
            effective_rate *= 0.6  # Pay 60% of normal
        end
        
        # Reduce dividends if cash position is weak
        wage_bill = length(f.employees) * f.wage_offer
        months_of_wages = wage_bill > 0 ? f.cash / wage_bill : 10.0
        
        if months_of_wages < 1.0  # Less than 1 month cash
            effective_rate = 0.0  # No dividends - preserve cash
        elseif months_of_wages < 2.0  # Less than 2 months cash
            effective_rate *= 0.5  # Cut dividends in half
        end
        
        # Calculate and pay dividend
        dividend_paid = f.profit * effective_rate
        f.cash -= dividend_paid
        total_dividends += dividend_paid
    end
    
    if total_dividends > 0 && !isempty(households)
        # Phase 4/5: Distribute dividends proportionally to INVESTMENT WEALTH
        # This implements the research finding: top 10% owns 93% of stocks.
        # Only households with investment_wealth > 0 receive dividends.
        total_inv_wealth = sum((h.investment_wealth for h in households); init=0.0)
        
        if total_inv_wealth > 0
            for h in households
                if h.investment_wealth > 0
                    # Dividend share proportional to investment wealth
                    inv_share = h.investment_wealth / total_inv_wealth
                    dividend = total_dividends * inv_share
                    
                    # Track as investment income (separate from wage income)
                    h.investment_income += dividend
                    
                    # Also add to total income and wealth
                    h.income += dividend
                    h.wealth += dividend
                end
            end
        else
            # Fallback: if no investment wealth, distribute by wealth (shouldn't happen)
            total_hh_wealth = sum((max(h.wealth, 1.0) for h in households); init=1.0)
            for h in households
                wealth_share = max(h.wealth, 1.0) / total_hh_wealth
                dividend = total_dividends * wealth_share
                h.investment_income += dividend
                h.income += dividend
                h.wealth += dividend
            end
        end
    end
    
    #==========================================================================
    # Phase 13c: STOCK MARKET UPDATE (Phase 6: Financial Sector)
    # - Update stock index based on aggregate corporate earnings
    # - Check for bubble conditions and potential crashes
    # - Scale household investment_wealth with index
    # - Calculate wealth effect on consumption
    #
    # The stock market reflects aggregate corporate profitability. Bubbles form
    # when P/E exceeds 25 or annual returns exceed 15% for 3+ years. Crashes
    # occur stochastically when in bubble territory.
    ==========================================================================#
    
    stock_market = economy.stock_market
    
    # Calculate "earnings" proxy for stock market valuation
    # Note: Actual firm profits can be negative due to competition/margin squeeze.
    # For stock market, we use a stable proxy: private-sector revenue × assumed margin.
    # This makes the stock market track overall economic output, which is what matters
    # for wealth effects and the bubble/crash dynamics we want to model.
    private_revenue = sum(f.revenue for f in active_firms 
                         if f.sector in (:private, :contractor, :self_employed); init=0.0)
    
    # Use a fixed "normalized" profit margin for valuation purposes
    # Real S&P 500 margins average ~10-12% historically
    # This decouples stock valuation from noisy/negative accounting profits
    assumed_margin = stock_market_params.earnings_margin_proxy
    
    # Earnings proxy = revenue × assumed margin
    current_earnings = private_revenue * assumed_margin
    current_earnings = max(current_earnings, 1.0)  # Floor to prevent division issues
    
    # Update stock market (returns wealth effect)
    stock_wealth_effect = update_stock_market!(
        stock_market, 
        current_earnings, 
        stock_market_params, 
        rng
    )
    
    # Phase 9: Update unrealized gains based on share holdings
    # This replaces the old scale_investment_wealth! which just scaled existing wealth.
    # Now we track actual share ownership, so unrealized_gain = shares × price - cost_basis.
    # Long-term investors who bought when index was low are still up even after crashes.
    # Recent buyers at inflated prices can have negative unrealized gains.
    update_unrealized_gains!(households, stock_market)
    
    # Track total dividends for metrics
    stock_market.total_dividends_paid = total_dividends
    
    # Apply wealth effect to consumption (Phase 6.8)
    # Paper gains/losses affect spending through "wealth effect"
    # Gains → modest spending boost, Losses → larger pullback (loss aversion)
    if stock_wealth_effect != 0.0 && !isempty(households)
        total_inv_wealth = sum((h.investment_wealth for h in households); init=0.0)
        
        if total_inv_wealth > 0
            for h in households
                if h.investment_wealth > 0
                    # Wealth effect proportional to investment share
                    inv_share = h.investment_wealth / total_inv_wealth
                    wealth_effect_income = stock_wealth_effect * inv_share
                    
                    # This affects their "paper wealth" perception, not actual income
                    # We'll apply it through adjusted consumption in the goods market
                    # For now, track it on the household
                    # Note: This is already factored into consumption through 
                    # the updated investment_wealth values
                end
            end
        end
    end
    
    #==========================================================================
    # Phase 13d: HOUSEHOLD INVESTMENT (Phase 9: Individual Investment Tracking)
    # - Households invest portion of savings into stock market
    # - Rich households save more → buy more shares over time
    # - Share purchases track cost basis for unrealized gain calculation
    # - This creates differentiated crash impact: early investors still up,
    #   late investors wiped out even in modest 30% correction
    ==========================================================================#
    
    investment_results = run_household_investment_phase!(households, stock_market)
    
    #==========================================================================
    # Phase 13e: CREDIT CYCLE UPDATE (Phase 14: Scenario Presets)
    # - Update credit cycle state based on asset prices
    # - Adjust effective LTV limits and firm leverage limits
    # - This implements procyclical lending: banks loosen in booms, tighten in busts
    #
    # Only active when banking_params.credit_procyclicality > 0
    # (Real US Economy preset enables this, Neolib Utopia does not)
    ==========================================================================#
    
    if banking_params.credit_procyclicality > 0
        # Import the update function from Presets module
        update_credit_cycle!(
            economy.banking_sector,
            economy.stock_market,
            economy.housing_market,
            banking_params
        )
    end
    
    #==========================================================================
    # Phase 14: FIRM DYNAMICS PHASE
    # - Handle bankruptcies using new firm dynamics system
    # - Process new firm entry (when conditions favorable)
    ==========================================================================#
    
    firm_dynamics_results = run_firm_dynamics!(
        economy,
        firm_dynamics_params,
        params;
        rng = rng
    )
    
    # Refresh active_firms after dynamics (some may have exited)
    # PERFORMANCE: Must re-filter since firm dynamics changes is_active status
    active_firms = filter(f -> f.is_active, firms)
    private_firms = filter(f -> f.sector in (:private, :contractor, :self_employed), active_firms)
    # Also refresh sector caches (firms may have entered/exited)
    govt_firms_cached = filter(f -> f.sector == :government, active_firms)
    nonprofit_firms_cached = filter(f -> f.sector == :nonprofit, active_firms)
    religious_firms_cached = filter(f -> f.sector == :religious, active_firms)
    
    #==========================================================================
    # Phase 15: STABILIZER PHASE (Enhanced with Phase 12: Fiscal Stimulus)
    # - Collect contributions from employed workers (payroll tax)
    # - Pay UI benefits to unemployed (duration-limited, 26 weeks)
    # - Enhanced UI during crisis mode (bonus + extension)
    # - Check for discretionary stimulus triggers
    # - Process stimulus disbursements
    # - Process PPP firm support
    ==========================================================================#
    
    stimulus_state = economy.stimulus_state
    
    # Track prior wages when workers become unemployed
    for h in households
        if h.employed
            h.prior_wage = h.wage  # Update prior wage while employed
            h.ui_weeks_claimed = 0  # Reset UI counter while employed
            h.received_stimulus_check = false  # Reset for next stimulus round
        elseif h.labor_status == :unemployed || h.labor_status == :discouraged
            # Phase 13: Both unemployed and discouraged track time without work
            # (used for discouraged transition thresholds). Caregivers don't increment.
            h.months_unemployed += 1
        end
    end
    
    # PERFORMANCE: Calculate avg wage and total wages in one pass without array allocation
    _sum_employed_wages = 0.0
    _n_employed_for_ui = 0
    for h in households
        if h.employed
            _sum_employed_wages += h.wage
            _n_employed_for_ui += 1
        end
    end
    avg_wage = _n_employed_for_ui > 0 ? _sum_employed_wages / _n_employed_for_ui : wage_params.base_wage
    
    # Collect UI contributions from employed (payroll tax)
    # BUG 27 FIX: UI contributions must be deducted from household wealth.
    total_wages_for_ui = _sum_employed_wages
    ui_tax_rate = stimulus_params.ui_enabled ? stimulus_params.ui_payroll_tax_rate : fund.contribution_rate
    contributions = total_wages_for_ui * ui_tax_rate
    fund.balance += contributions
    
    # Deduct UI contributions from each employed household
    for h in households
        if h.employed
            ui_tax = h.wage * ui_tax_rate
            h.wealth -= ui_tax
            h.income -= ui_tax
            h.wealth = max(0.0, h.wealth)
        end
    end
    
    # === Phase 12a: Unemployment Insurance (Duration-Limited) ===
    # Pay benefits to unemployed based on prior wage and weeks claimed
    # PERFORMANCE: Iterate households directly instead of filter() (avoids allocation)
    
    total_base_ui_paid = 0.0
    total_enhanced_ui_paid = 0.0
    n_receiving_base_ui = 0
    n_receiving_enhanced_ui = 0
    _n_unemployed_for_stimulus = 0
    
    for h in households
        if h.employed; continue; end
        # Phase 13: Only :unemployed receive UI. Caregivers left voluntarily,
        # discouraged have exhausted benefits or are no longer actively seeking.
        if h.labor_status != :unemployed; continue; end
        _n_unemployed_for_stimulus += 1
        # Update weeks claimed (convert months to weeks: 1 month ≈ 4.33 weeks)
        h.ui_weeks_claimed += 4  # Approximate weekly increment per month
        
        # Calculate base UI benefit (if enabled and within duration)
        base_ui_benefit = 0.0
        if stimulus_params.ui_enabled
            base_ui_benefit = calculate_ui_benefit(
                h.prior_wage,
                h.months_unemployed,
                stimulus_params
            )
        else
            # Fallback to legacy fund.benefit_rate
            base_ui_benefit = avg_wage * fund.benefit_rate
        end
        
        # Calculate enhanced UI benefit (if crisis mode active)
        enhanced_ui_benefit = 0.0
        if stimulus_state.enhanced_ui_active
            enhanced_ui_benefit = calculate_enhanced_ui_benefit(
                h.prior_wage,
                h.months_unemployed,
                stimulus_params,
                stimulus_state
            )
            if enhanced_ui_benefit > 0
                n_receiving_enhanced_ui += 1
            end
        end
        
        # Total UI benefit for this household
        total_benefit = base_ui_benefit + enhanced_ui_benefit
        
        if total_benefit > 0
            h.income += total_benefit
            h.wealth += total_benefit
            h.wealth = clamp(h.wealth, 0.0, 1e6)
            
            total_base_ui_paid += base_ui_benefit
            total_enhanced_ui_paid += enhanced_ui_benefit
            
            if base_ui_benefit > 0
                n_receiving_base_ui += 1
            end
        end
    end
    
    # Pay UI from fund, with government backstop
    total_ui_needed = total_base_ui_paid + total_enhanced_ui_paid
    if fund.balance >= total_ui_needed
        fund.balance -= total_ui_needed
    else
        # Fund depleted — government covers shortfall
        govt_ui_transfer = total_ui_needed - fund.balance
        fund.balance = 0.0
        govt.spending += govt_ui_transfer
    end
    
    # Track UI payments in stimulus state
    stimulus_state.total_ui_paid += total_base_ui_paid
    stimulus_state.total_enhanced_ui_paid += total_enhanced_ui_paid
    
    # === Phase 12b: Discretionary Stimulus Check ===
    # Check if we should activate discretionary stimulus
    current_unemployment_for_stimulus = _n_unemployed_for_stimulus / length(households)
    gdp_growth_for_stimulus = if last_metrics !== nothing && last_metrics.gdp > 0
        # Approximate quarterly GDP growth from monthly
        monthly_gdp = sum(f.revenue for f in active_firms; init=0.0)
        (monthly_gdp - last_metrics.gdp) / last_metrics.gdp * 3  # Approximate quarterly
    else
        0.0
    end
    
    if should_activate_stimulus(current_unemployment_for_stimulus, gdp_growth_for_stimulus,
                                stimulus_params, stimulus_state)
        # Calculate annual GDP for package sizing
        annual_gdp = sum(f.revenue for f in active_firms; init=0.0) * 12
        activate_stimulus!(stimulus_state, annual_gdp, stimulus_params)
    end
    
    # Update cooldown counter
    if !stimulus_state.is_active
        stimulus_state.months_since_last_stimulus += 1
    end
    
    # Disburse monthly stimulus if active
    stimulus_disbursement = disburse_monthly_stimulus!(stimulus_state, stimulus_params)
    
    if stimulus_disbursement.tax_cuts > 0 || stimulus_disbursement.spending > 0 || 
       stimulus_disbursement.transfers > 0
        
        # --- Tax Cuts/Rebates: distribute to employed households ---
        if stimulus_disbursement.tax_cuts > 0
            total_employed_income = sum(h.income for h in households if h.employed; init=1.0)
            for h in households
                if h.employed && total_employed_income > 0
                    rebate_share = h.income / total_employed_income
                    rebate = stimulus_disbursement.tax_cuts * rebate_share
                    h.income += rebate
                    h.wealth += rebate
                end
            end
        end
        
        # --- Infrastructure Spending: add to government spending (flows to contractors) ---
        if stimulus_disbursement.spending > 0
            # This extra spending flows through the normal govt spending channels
            # to contractors and creates demand for private firms
            govt.spending += stimulus_disbursement.spending
        end
        
        # --- Safety Net Transfers: distribute to bottom 50% and unemployed ---
        if stimulus_disbursement.transfers > 0
            # PERFORMANCE: Count recipients first, then distribute (avoids filter allocation)
            _n_transfer_recipients = 0
            for h in households
                if !h.employed || h.wealth_quintile <= 2
                    _n_transfer_recipients += 1
                end
            end
            if _n_transfer_recipients > 0
                transfer_each = stimulus_disbursement.transfers / _n_transfer_recipients
                for h in households
                    if !h.employed || h.wealth_quintile <= 2
                        h.income += transfer_each
                        h.wealth += transfer_each
                    end
                end
            end
        end
        
        # Add stimulus spending to government fiscal cost
        govt.spending += stimulus_disbursement.tax_cuts + stimulus_disbursement.transfers
    end
    
    # === Stimulus Checks (one-time during crisis activation) ===
    if stimulus_state.is_active && stimulus_state.months_active == 1 && 
       stimulus_params.stimulus_check_amount > 0
        # First month of stimulus: send checks
        for h in households
            if !h.received_stimulus_check
                check_amount = calculate_stimulus_check(h.income, stimulus_params)
                if check_amount > 0
                    h.income += check_amount
                    h.wealth += check_amount
                    h.received_stimulus_check = true
                    stimulus_state.total_stimulus_checks_paid += check_amount
                    stimulus_state.n_stimulus_checks_sent += 1
                end
            end
        end
        # Add to government spending
        govt.spending += stimulus_state.total_stimulus_checks_paid
    end
    
    # === Phase 12c: PPP-Style Firm Support ===
    if stimulus_state.ppp_active && stimulus_params.ppp_enabled
        for f in active_firms
            if f.sector in (:private, :contractor, :self_employed)
                n_emp = length(f.employees)
                
                # Check if newly eligible (not already enrolled)
                if !(f.id in stimulus_state.ppp_firms_enrolled) &&
                   firm_eligible_for_ppp(n_emp, f.sector, stimulus_params)
                    
                    # Calculate and disburse grant
                    grant_amount = calculate_ppp_grant(n_emp, f.wage_offer, stimulus_params)
                    f.cash += grant_amount
                    
                    # Track enrollment and baseline headcount
                    push!(stimulus_state.ppp_firms_enrolled, f.id)
                    stimulus_state.ppp_baseline_headcount[f.id] = n_emp
                    stimulus_state.total_ppp_disbursed += grant_amount
                    stimulus_state.n_ppp_firms_helped += 1
                    
                    # Add to government spending
                    govt.spending += grant_amount
                end
            end
        end
        
        # Check forgiveness for enrolled firms (at end of PPP period)
        if stimulus_state.months_active >= stimulus_params.ppp_months_covered
            for firm_id in collect(stimulus_state.ppp_firms_enrolled)
                f = findfirst(ff -> ff.id == firm_id && ff.is_active, firms)
                if f !== nothing
                    firm = firms[f]
                    baseline = get(stimulus_state.ppp_baseline_headcount, firm_id, 0)
                    current = length(firm.employees)
                    
                    forgiveness_rate = check_ppp_forgiveness(current, baseline, stimulus_params)
                    grant_per_firm = stimulus_params.ppp_months_covered * baseline * firm.wage_offer
                    forgiven_amount = grant_per_firm * forgiveness_rate
                    stimulus_state.total_ppp_forgiven += forgiven_amount
                end
            end
            # Clear enrolled firms after processing
            empty!(stimulus_state.ppp_firms_enrolled)
            empty!(stimulus_state.ppp_baseline_headcount)
        end
    end
    
    #==========================================================================
    # Phase 15b: GOVERNMENT ESTABLISHMENT LABOR MANAGEMENT
    # Government firms adjust staffing based on budget allocation.
    # Hiring is VERY slow (bureaucratic inertia). Firing is VERY slow.
    # This is fundamentally different from private sector dynamics.
    #
    # Budget was allocated in Phase 9a from govt.spending channels.
    # Wages were already paid in Phase 8 (deducted from firm.cash).
    # So firm.cash now reflects: budget_injection - wage_bill + any prior cash.
    ==========================================================================#
    
    # PERFORMANCE: Pre-build unemployed list once for all non-private hiring phases (15b/c/d).
    # Was calling filter(h -> !h.employed, households) 3 separate times.
    # Phase 13: Only include :unemployed (not caregivers or discouraged — non-participants).
    _unemployed_for_hiring = Int[]  # Store indices for O(1) household access
    for i in eachindex(households)
        h = households[i]
        if !h.employed && h.labor_status == :unemployed
            push!(_unemployed_for_hiring, i)
        end
    end
    _unemp_hire_offset = Ref(1)  # Track position so each sector hires different workers
    
    # PERFORMANCE: Use cached govt_firms instead of filter()
    govt_firms_15b = govt_firms_cached
    sp_15b = params.sector_params
    
    for f in govt_firms_15b
        # Budget from Phase 9a allocation (cash already includes injection minus wages)
        budget = f.cash
        wage_bill = length(f.employees) * f.wage_offer
        
        # Can we afford current workforce?
        # Compare budget to wage_bill. Since Phase 8 already deducted wages,
        # budget > 0 means we had enough. budget < -wage_bill*0.1 means shortfall.
        if budget >= -wage_bill * 0.1  # 90% threshold — don't fire over small shortfalls
            # Budget sufficient — maybe hire if we have surplus
            # Phase 5 FIX: Strict cap at initial_employees to prevent government bloat.
            # Government establishments maintain mission-sized headcount, not grow unbounded.
            # Only hire to REPLACE separations, never above initial headcount.
            max_headcount = f.initial_employees
            headroom = max_headcount - length(f.employees)
            if budget > f.wage_offer * 2 && headroom > 0  # Can afford 2+ new workers AND below cap
                # Hire slowly (government hiring speed multiplier)
                n_can_hire = min(headroom, floor(Int, budget / f.wage_offer))
                n_to_hire = max(1, round(Int, n_can_hire * sp_15b.government_hiring_speed * 0.1))  # Very slow
                
                # PERFORMANCE: Use pre-built unemployed list instead of filter()
                _hired_count = 0
                while _unemp_hire_offset[] <= length(_unemployed_for_hiring) && _hired_count < n_to_hire
                    _idx = _unemployed_for_hiring[_unemp_hire_offset[]]
                    _unemp_hire_offset[] += 1
                    h = households[_idx]
                    if h.employed; continue; end  # May have been hired already
                    _hired_count += 1
                    h.employed = true
                    h.labor_status = :employed  # Phase 13: sync labor_status
                    h.employer_id = f.id
                    h.wage = f.wage_offer
                    h.months_unemployed = 0
                    push!(f.employees, h.id)
                end
            end
        else
            # Budget shortfall — very slow layoffs (government firing speed)
            shortfall_ratio = -budget / max(wage_bill, 1.0)
            if shortfall_ratio > 0.2 && length(f.employees) > 1  # Only fire if >20% underfunded
                n_to_fire = max(1, round(Int, length(f.employees) * shortfall_ratio * sp_15b.government_firing_speed * 0.1))
                for i in 1:min(n_to_fire, length(f.employees))
                    emp_id = pop!(f.employees)
                    h = households[emp_id]
                    h.employed = false
                    h.labor_status = :unemployed  # Phase 13: sync labor_status
                    h.employer_id = nothing
                    h.wage = 0.0
                    h.months_unemployed = 0
                end
            end
        end
        
        # Update target employees
        f.target_employees = length(f.employees)
    end
    
    # --- Legacy cleanup: release any remaining employer_id == -1 workers ---
    for h in households
        if h.employer_id == -1 && h.employed
            h.employed = false
            h.employer_id = nothing
            h.wage = 0.0
        end
    end
    
    #==========================================================================
    # Phase 15c: NONPROFIT ESTABLISHMENT LABOR MANAGEMENT (Phase 4)
    # Nonprofits adjust staffing based on budget (grants + donations + fees).
    # Similar to government establishments but with different funding sources.
    # Hiring and firing are slow (mission-driven, not market-driven).
    ==========================================================================#
    
    # PERFORMANCE: Use cached nonprofit_firms instead of filter()
    nonprofit_firms_15c = nonprofit_firms_cached
    sp_15c = params.sector_params
    
    for f in nonprofit_firms_15c
        budget = f.cash
        wage_bill = length(f.employees) * f.wage_offer
        
        if budget >= -wage_bill * 0.1  # 90% threshold
            # Budget sufficient — maybe hire if surplus but cap at initial headcount
            max_headcount = f.initial_employees
            headroom = max_headcount - length(f.employees)
            if budget > f.wage_offer * 2 && headroom > 0
                n_can_hire = min(headroom, floor(Int, budget / f.wage_offer))
                n_to_hire = max(1, round(Int, n_can_hire * sp_15c.nonprofit_hiring_speed * 0.15))
                
                # PERFORMANCE: Use pre-built unemployed list instead of filter()
                _hired_count_np = 0
                while _unemp_hire_offset[] <= length(_unemployed_for_hiring) && _hired_count_np < n_to_hire
                    _idx_np = _unemployed_for_hiring[_unemp_hire_offset[]]
                    _unemp_hire_offset[] += 1
                    h = households[_idx_np]
                    if h.employed; continue; end  # May have been hired already
                    _hired_count_np += 1
                    h.employed = true
                    h.labor_status = :employed  # Phase 13: sync labor_status
                    h.employer_id = f.id
                    h.wage = f.wage_offer
                    h.months_unemployed = 0
                    push!(f.employees, h.id)
                end
            end
        else
            # Budget shortfall — very slow layoffs
            shortfall_ratio = -budget / max(wage_bill, 1.0)
            if shortfall_ratio > 0.3 && length(f.employees) > 1
                n_to_fire = max(1, round(Int, length(f.employees) * shortfall_ratio * sp_15c.nonprofit_firing_speed * 0.05))
                for i in 1:min(n_to_fire, length(f.employees) - 1)  # Keep at least 1
                    emp_id = pop!(f.employees)
                    if 1 <= emp_id <= length(households)
                        h = households[emp_id]
                        h.employed = false
                        h.labor_status = :unemployed  # Phase 13: sync labor_status
                        h.employer_id = nothing
                        h.wage = 0.0
                        h.months_unemployed = 0
                    end
                end
            end
        end
        
        f.target_employees = length(f.employees)
    end
    
    #==========================================================================
    # Phase 15d: RELIGIOUS ESTABLISHMENT LABOR MANAGEMENT (Phase 4)
    # Religious orgs adjust staffing based on donations.
    # Very slow dynamics — community institutions are extremely stable.
    # Minimum 1 employee always maintained (pastor/priest).
    ==========================================================================#
    
    # PERFORMANCE: Use cached religious_firms instead of filter()
    religious_firms_15d = religious_firms_cached
    sp_15d = params.sector_params
    
    for f in religious_firms_15d
        budget = f.cash
        wage_bill = length(f.employees) * f.wage_offer
        
        if budget >= -wage_bill * 0.1
            # Budget OK — hire slowly if surplus and below initial size
            max_headcount = f.initial_employees
            headroom = max_headcount - length(f.employees)
            if budget > f.wage_offer * 2 && headroom > 0
                n_to_hire = 1  # Religious orgs hire very slowly
                
                # PERFORMANCE: Use pre-built unemployed list instead of filter()
                _hired_count_rel = 0
                while _unemp_hire_offset[] <= length(_unemployed_for_hiring) && _hired_count_rel < n_to_hire
                    _idx_rel = _unemployed_for_hiring[_unemp_hire_offset[]]
                    _unemp_hire_offset[] += 1
                    h = households[_idx_rel]
                    if h.employed; continue; end  # May have been hired already
                    _hired_count_rel += 1
                    h.employed = true
                    h.labor_status = :employed  # Phase 13: sync labor_status
                    h.employer_id = f.id
                    h.wage = f.wage_offer
                    h.months_unemployed = 0
                    push!(f.employees, h.id)
                end
            end
        else
            # Budget shortfall — extremely slow layoffs, minimum 1 employee
            shortfall_ratio = -budget / max(wage_bill, 1.0)
            if shortfall_ratio > 0.5 && length(f.employees) > 1
                # Fire at most 1 person per period (religious orgs are very sticky)
                emp_id = pop!(f.employees)
                if 1 <= emp_id <= length(households)
                    h = households[emp_id]
                    h.employed = false
                    h.labor_status = :unemployed  # Phase 13: sync labor_status
                    h.employer_id = nothing
                    h.wage = 0.0
                    h.months_unemployed = 0
                end
            end
        end
        
        f.target_employees = length(f.employees)
    end
    
    # NOTE: Government wages are NOT added to govt.spending here.
    # They are already included in the Phase 9 spending calculation,
    # allocated through channels in Phase 9a. No double-counting.
    
    # Calculate final deficit and accumulate debt (after all spending tallied)
    govt.deficit = govt.spending - govt.tax_revenue
    govt.debt += govt.deficit
    
    #==========================================================================
    # Phase 16: COMMERCIAL BANK ACCOUNTING
    # - Calculate bank period profit
    # - Update bank capital
    ==========================================================================#
    
    calculate_period_profit!(cbank)
    
    # Phase 16: CommercialBank dividend distribution (prevent money leak)
    # Interest income on working capital loans must flow back to households,
    # otherwise it accumulates in bank capital and exits circulation.
    # calculate_period_profit! retains 80% of profit in capital; remaining 20% vanishes.
    # We distribute 50% of profit as dividends, adjusting capital accordingly.
    if cbank.profit > 0
        cbank_dividend_rate = 0.50  # 50% payout ratio (matches firm dividend rate)
        cbank_dividends = cbank.profit * cbank_dividend_rate
        cbank.capital -= cbank_dividends
        
        # Distribute to households proportionally to investment wealth (like firm dividends)
        total_inv_wealth = sum((h.investment_wealth for h in households); init=0.0)
        if total_inv_wealth > 0
            for h in households
                if h.investment_wealth > 0
                    inv_share = h.investment_wealth / total_inv_wealth
                    dividend = cbank_dividends * inv_share
                    h.investment_income += dividend
                    h.income += dividend
                    h.wealth += dividend
                end
            end
        end
    end
    
    #==========================================================================
    # Phase 16b: BANK HEALTH MANAGEMENT (CRITICAL)
    # 
    # Key insight: A functioning banking system is essential for the economy.
    # Bank failures cause cascading firm failures (credit crunch).
    # Government MUST maintain bank solvency - this is non-negotiable.
    # 
    # This is equivalent to: FDIC, TARP, ECB bank backstop, etc.
    ==========================================================================#
    
    # HARD FLOOR: Bank capital can NEVER be allowed to go negative
    # A negative capital bank cannot function - it's insolvent
    if cbank.capital < 0
        # Emergency recapitalization - this is like a central bank backstop
        # It's "printed money" in the sense that it creates reserves
        emergency_injection = -cbank.capital + 2000.0  # Bring to +2000 minimum
        cbank.capital += emergency_injection
        cbank.reserves += emergency_injection * 0.5
        
        # BUG 16 FIX: Emergency bank recapitalization is CENTRAL BANK money creation,
        # not government fiscal spending. When the Fed bailed out banks in 2008-2009,
        # it created reserves on its own balance sheet — this did NOT add to the
        # national debt. The Treasury's TARP was separate and much smaller.
        # Only count half as government debt (the fiscal backstop portion).
        govt.debt += emergency_injection * 0.5
    end
    
    # PROACTIVE maintenance: ensure adequate lending capacity
    # BUG 16 FIX: Only inject what's ACTUALLY needed (removed 1000 minimum floor).
    # Previously, `max(capital_gap, capacity_gap, 1000.0)` meant at least 1000/month
    # was injected even when the bank was fine — 12,000/year = ~6% of GDP going
    # straight to government debt every month!
    min_capital_ratio = 0.10  # Target 10% capital ratio
    target_capital = max(cbank.loans_outstanding * min_capital_ratio, 3000.0)
    min_lending_capacity = 2000.0  # Minimum to allow firm entry
    
    current_lending_capacity = lending_capacity(cbank)
    
    if cbank.capital < target_capital || current_lending_capacity < min_lending_capacity
        # Only inject the actual gap — no arbitrary minimum
        capital_gap = max(0.0, target_capital - cbank.capital)
        capacity_gap = current_lending_capacity < min_lending_capacity ? 
                       (min_lending_capacity - current_lending_capacity) : 0.0
        
        proactive_injection = max(capital_gap, capacity_gap)
        proactive_injection = min(proactive_injection, 5000.0)  # Cap per period
        
        if proactive_injection > 0
            cbank.capital += proactive_injection
            cbank.reserves += proactive_injection * 0.3
            
            # Central bank money creation — does NOT add to government debt.
            # This is monetary policy (like QE), not fiscal policy.
            # The central bank's balance sheet expands, but government debt doesn't.
        end
    end
    
    # Bad debt forgiveness: slowly clear loan loss provisions
    if cbank.loan_loss_provision > 0
        writeoff = cbank.loan_loss_provision * 0.05  # 5% per month
        cbank.loan_loss_provision -= writeoff
    end
    
    # Also inject reserves directly if needed for lending
    if cbank.reserves < cbank.deposits * 0.15  # Below 15% reserve ratio
        reserve_injection = cbank.deposits * 0.15 - cbank.reserves
        cbank.reserves += reserve_injection
        # This is central bank money creation - not government debt
    end
    
    #==========================================================================
    # Phase 16c: FINAL DEBT CEILING CHECK (HARD CAP)
    # 
    # This is the ultimate backstop - government debt cannot exceed 300% of GDP.
    # If it does, we must write down the debt (equivalent to debt restructuring
    # or monetization - this is what happens in real sovereign debt crises).
    ==========================================================================#
    
    # Calculate actual debt ratio using CURRENT annual GDP, not potential
    current_monthly_gdp = sum(f.revenue for f in active_firms; init=1.0)
    current_annual_gdp = current_monthly_gdp * 12
    actual_debt_ratio = govt.debt / max(current_annual_gdp, 100.0)
    
    # Hard cap at debt_hard_cap × annual GDP
    if actual_debt_ratio > govt.debt_hard_cap
        # Debt restructuring: write down debt to restructure target × annual GDP
        # This is like what happened in Greece 2012 or Argentina 2020
        target_debt = current_annual_gdp * govt.debt_restructure_target
        debt_writedown = govt.debt - target_debt
        govt.debt = target_debt
        
        # The writedown is absorbed by the central bank (monetary financing)
        # This is inflationary but prevents total fiscal collapse
        bank.bad_debt += debt_writedown * 0.5  # Half goes to "bad debt"
    end
    
    # Ensure debt is never negative (surplus would reduce debt)
    govt.debt = max(0.0, govt.debt)
    
    #==========================================================================
    # Phase 16b: BANKING SECTOR SYNC (Phase 10)
    # - Sync loan portfolios to individual banks
    # - Update bank balance sheets with current loan totals
    # - Calculate credit multiplier (credit crunch effect)
    ==========================================================================#
    sync_loans_to_banks!(economy.banking_sector, households, active_firms)
    
    #==========================================================================
    # Phase 16c: FEDERAL RESERVE UPDATE (Phase 11)
    # - Update Fed funds rate based on economic conditions
    # - Execute QE if at zero lower bound
    # - Process bank bailouts (TARP-style)
    # - Process homeowner bailouts (counterfactual, if enabled)
    # - Apply fire sale dynamics from foreclosures
    # - Liquidate REO inventory
    #
    # The Fed's rate policy flows through to:
    # - Mortgage rates = fed_funds_rate + 1.5%
    # - Firm borrowing costs = fed_funds_rate + 2% + risk premium
    ==========================================================================#
    
    fed = economy.federal_reserve
    
    # Get current economic conditions for Fed decision
    current_inflation = last_metrics !== nothing ? last_metrics.inflation * 12 : 0.02  # Annualize
    # PERFORMANCE: Reuse employment count from Phase 9 or recount cheaply
    _n_unemp_fed = 0
    for h in households
        if !h.employed; _n_unemp_fed += 1; end
    end
    current_unemployment = _n_unemp_fed / length(households)
    stock_annual_return = economy.stock_market.annual_return
    housing_annual_return = economy.housing_market.annual_return
    
    # Update Fed rate policy
    update_fed_rate!(fed, current_inflation, current_unemployment, 
                     stock_annual_return, housing_annual_return, fed_params)
    
    # Update QE state and execute purchases
    update_qe_state!(fed, current_unemployment, qe_params)
    execute_qe_purchases!(fed, economy.banking_sector, qe_params)
    
    # === Mark-to-market losses during crashes ===
    # In reality, crashes don't just cause defaults — they immediately reduce the 
    # market value of bank assets (MBS, corporate loan portfolios). This is what 
    # makes crashes systemic: ALL banks lose simultaneously.
    #
    # Three channels, matching real US crisis patterns:
    # - 2008 (housing crash → MBS losses)  
    # - 2000 (stock crash → corporate loan losses)
    # - 202X AI bubble (stock crash → corporate loan losses from data center buildout)
    
    mtm_total_loss = 0.0
    
    # Channel 1: Housing crash → mortgage portfolio losses
    if economy.housing_market.is_crashing && economy.housing_market.monthly_return < 0
        mtm_loss_rate = abs(economy.housing_market.monthly_return) * 1.5  # Amplified by leverage/panic
        for bank in economy.banking_sector.banks
            if !bank.is_insolvent
                mtm_loss = bank.mortgage_loans * mtm_loss_rate
                bank.equity -= mtm_loss
                bank.new_bad_debt += mtm_loss
                mtm_total_loss += mtm_loss
            end
        end
    end
    
    # Channel 2: Stock crash → corporate loan portfolio losses
    # When stock markets crash, corporate borrowers lose access to capital markets,
    # revenues drop, and overleveraged firms default. Banks holding corporate loans
    # suffer losses. This was the dot-com channel (telecom defaults) and is the
    # AI bubble channel (data center/AI company defaults).
    if economy.stock_market.is_crashing && economy.stock_market.monthly_return < 0
        # Corporate loans are riskier than mortgages in a stock crash — firms go 
        # bankrupt faster than homeowners get foreclosed
        mtm_loss_rate = abs(economy.stock_market.monthly_return) * 1.2  # Moderate multiplier (corporate loans less levered than MBS)
        for bank in economy.banking_sector.banks
            if !bank.is_insolvent
                mtm_loss = bank.firm_loans * mtm_loss_rate
                bank.equity -= mtm_loss
                bank.new_bad_debt += mtm_loss
                mtm_total_loss += mtm_loss
            end
        end
    end
    
    # Update capital ratios after mark-to-market
    if mtm_total_loss > 0
        for bank in economy.banking_sector.banks
            if bank.assets > 0
                bank.capital_ratio = bank.equity / bank.assets
            end
        end
        update_banking_aggregates!(economy.banking_sector)
    end
    
    # Process bank bailouts (TARP-style)
    process_bank_bailouts!(fed, economy.banking_sector, govt, bailout_params)
    
    # Process homeowner bailouts (counterfactual, if enabled)
    mortgage_rate = get_mortgage_rate(fed, fed_params)
    process_homeowner_bailouts!(
        fed, households, govt, bailout_params,
        mortgage_rate, housing_market_params.mortgage_term_years
    )
    
    # Apply fire sale dynamics from foreclosures
    apply_fire_sale_impact!(economy.housing_market, 
                           economy.housing_market.foreclosures_this_month,
                           foreclosure_params)
    
    # Liquidate REO inventory
    liquidate_reo!(fed, economy.banking_sector, foreclosure_params)
    
    #==========================================================================
    # Phase 16d: INVESTMENT INCOME TAX
    # Tax dividends and investment income AFTER all sources have been distributed:
    # - Firm dividends (Phase 13b)
    # - Banking sector dividends (Phase 10)
    # - CommercialBank dividends (Phase 16)
    # Previously in Phase 9, this missed 90%+ of investment income due to ordering.
    ==========================================================================#
    investment_tax_rate = govt.investment_tax_rate
    investment_tax = 0.0
    for h in households
        if h.investment_income > 0
            tax = h.investment_income * investment_tax_rate
            h.wealth -= tax
            h.income -= tax
            h.wealth = max(0.0, h.wealth)
            investment_tax += tax
        end
    end
    govt.tax_revenue += investment_tax  # Add to revenue collected in Phase 9
    
    #==========================================================================
    # Phase 17: DATA COLLECTION PHASE
    # - Collect all metrics
    # - Return StepMetrics for this step
    ==========================================================================#
    
    return collect_metrics(economy, last_metrics)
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
    # Government Transfer Programs
    transfer_params::TransferParams = TransferParams(),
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
            # Transfer Programs
            transfer_params = transfer_params,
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

"""
    run_simulation_with_economy(
        params::EconomyParams, 
        n_steps::Int;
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
    # Government Transfer Programs
    transfer_params::TransferParams = TransferParams(),
    seed::Union{Int, Nothing} = nothing,
    verbose::Bool = false
)
    rng = isnothing(seed) ? Random.default_rng() : Random.MersenneTwister(seed)
    economy = initialize_economy(params, rng)
    
    total_steps = warmup_months + n_steps
    history = Vector{StepMetrics}(undef, n_steps)
    # Create step-0 metrics from initialized economy (complete lookback)
    last_metrics = collect_metrics(economy, nothing)
    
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
        transfer_params = transfer_params,
        rng = rng,
    )
    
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
