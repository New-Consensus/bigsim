# Simulation step orchestration for economic simulation
# Implements the 27-phase step sequence (see docstring below for full list)

using Random

#==============================================================================#
# Sub-functions extracted from step!()
#==============================================================================#

"""
    distribute_produced_to_order_demand!(active_firms, spending_amount)

Distribute spending across firms proportional to their production capacity.
Used for investment spending, government procurement, and housing maintenance —
all of which are "produced to order" (revenue flows but inventory is NOT depleted).

BUG 24 FIX: These demand channels represent orders for custom goods/services
(capital equipment, government contracts, maintenance work), not retail purchases.
Revenue and sales are tracked for demand signals and money flow, but physical
inventory is not consumed.
"""
function distribute_produced_to_order_demand!(active_firms::Vector{Firm}, spending_amount::Float64)
    spending_amount <= 0 && return
    isempty(active_firms) && return

    total_capacity = sum(length(f.employees) * f.productivity for f in active_firms; init=1.0)

    for f in active_firms
        firm_capacity = length(f.employees) * f.productivity
        firm_share = firm_capacity / total_capacity
        spending_on_firm = spending_amount * firm_share

        units_demanded = spending_on_firm / max(f.price, 0.01)
        f.sales += units_demanded
        f.revenue += spending_on_firm
        # NOTE: inventory NOT depleted (produced to order)
    end
end

"""
    manage_bank_health!(cbank, govt, fiscal_params)

Phase 16b: Ensure commercial bank solvency and adequate lending capacity.

Three-tier intervention:
1. Emergency recapitalization if capital goes negative (insolvent bank)
2. Proactive capital injection if below target or lending capacity insufficient
3. Bad debt writeoff and reserve floor maintenance

This is equivalent to FDIC backstop + central bank lender of last resort.
Most injections are central bank money creation (not government debt).
"""
function manage_bank_health!(cbank, govt, fiscal_params::FiscalPolicyParams)
    # HARD FLOOR: Bank capital can NEVER be allowed to go negative
    # A negative capital bank cannot function - it's insolvent
    if cbank.capital < 0
        # Emergency recapitalization - this is like a central bank backstop
        # It's "printed money" in the sense that it creates reserves
        emergency_injection = -cbank.capital + fiscal_params.bank_emergency_min_capital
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
    target_capital = max(cbank.loans_outstanding * fiscal_params.bank_min_capital_ratio, fiscal_params.bank_min_target_capital)

    current_lending_capacity = lending_capacity(cbank)

    if cbank.capital < target_capital || current_lending_capacity < fiscal_params.bank_min_lending_capacity
        # Only inject the actual gap — no arbitrary minimum
        capital_gap = max(0.0, target_capital - cbank.capital)
        capacity_gap = current_lending_capacity < fiscal_params.bank_min_lending_capacity ?
                       (fiscal_params.bank_min_lending_capacity - current_lending_capacity) : 0.0

        proactive_injection = max(capital_gap, capacity_gap)
        proactive_injection = min(proactive_injection, fiscal_params.bank_max_injection_per_period)

        if proactive_injection > 0
            cbank.capital += proactive_injection
            cbank.reserves += proactive_injection * fiscal_params.bank_reserve_injection_ratio

            # Central bank money creation — does NOT add to government debt.
            # This is monetary policy (like QE), not fiscal policy.
            # The central bank's balance sheet expands, but government debt doesn't.
        end
    end

    # Bad debt forgiveness: slowly clear loan loss provisions
    if cbank.loan_loss_provision > 0
        writeoff = cbank.loan_loss_provision * fiscal_params.bank_bad_debt_writeoff_rate
        cbank.loan_loss_provision -= writeoff
    end

    # Also inject reserves directly if needed for lending
    if cbank.reserves < cbank.deposits * fiscal_params.bank_reserve_floor_ratio
        reserve_injection = cbank.deposits * fiscal_params.bank_reserve_floor_ratio - cbank.reserves
        cbank.reserves += reserve_injection
        # This is central bank money creation - not government debt
    end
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
        productivity_params::ProductivityParams = ProductivityParams(),
        pricing_params::PricingParams = PricingParams(),
        job_search_params::JobSearchParams = JobSearchParams(),
        rng::AbstractRNG = Random.default_rng(),
        last_metrics::Union{StepMetrics, Nothing} = nothing
    ) -> StepMetrics

Execute one simulation step (1 month) with 27-phase sequence.

# Phase Sequence (27 phases including sub-phases from bug fixes)
1.  **OBSERVATION** — collect metrics from last period (implicit via last_metrics)
1b. **RESET HOUSEHOLD INCOME** — zero out all household income to prevent accumulation (BUG 18)
2.  **BANKING** — reset bank accounting, sync deposits to wealth, pay deposit interest
3.  **CREDIT** — process loan payments, then new loan requests via CommercialBank
4.  **INVESTMENT** — profitable firms invest to expand capacity (bank-financed)
4b. **AI ADOPTION** — firms decide to adopt AI based on profitability + peer pressure (Phase B2)
5.  **PRODUCTION** — productivity growth (5a), dynamic markup (5b), inventory-aware output (5c), sticky price update (5d)
5e. **JOB SEARCH** — employed workers search for better offers, quit if significantly better
5f. **WAGE POSTING** — firms adjust posted wages based on turnover, applicants, and labor tightness
6.  **WAGE DYNAMICS** — firms adjust wage_offer by tightness, workers adjust reservation_wage
6b. **COLA** — cost-of-living adjustment scaled by labor market conditions (BUG 21)
7.  **LABOR MARKET** — update expected demand (EMA), calculate targets, layoffs, hiring
8.  **WAGE PAYMENT** — firms pay employees, deduct wage bill from firm cash
8b. **GOVERNMENT WORKER WAGES** — pay existing govt workers before consumption (BUG 33)
9.  **GOVERNMENT FISCAL** — income + corporate taxes, counter-cyclical spending, debt ceiling enforcement
9b. **HOUSING** — collect rent, distribute landlord profits, housing construction
10. **CONSUMPTION** — calculate desired consumption (computed inside market clearing)
11. **MARKET CLEARING** — household demand + investment spending + govt procurement + housing maintenance
12. **INVENTORY MANAGEMENT** — update production targets, apply depreciation (2% spoilage)
13. **PROFIT CALCULATION** — revenue minus costs (incl. depreciation), update retained earnings and insolvency
13b.**DIVIDEND DISTRIBUTION** — dynamic dividends to households proportional to wealth
14. **FIRM DYNAMICS** — bankruptcies and new firm entry
15. **STABILIZER** — UI fund contributions (payroll tax) and benefit payments
15b.**GOVERNMENT EMPLOYMENT** — direct hiring when unemployment >10%, downsizing when <7%
16. **BANK ACCOUNTING** — calculate commercial bank period profit
16b.**BANK HEALTH** — emergency recapitalization, proactive capital maintenance, reserve injections
16c.**DEBT CEILING CHECK** — hard cap at 300% debt/GDP, debt restructuring if exceeded
17. **DATA COLLECTION** — collect all metrics, return StepMetrics

# Arguments
- `economy`: The economy to step forward
- `params`: Core economy parameters
- `wage_params`: Wage dynamics parameters
- `inventory_params`: Inventory management parameters
- `market_params`: Goods market parameters
- `credit_params`: Credit system parameters
- `investment_params`: Investment dynamics parameters
- `firm_dynamics_params`: Firm entry/exit parameters
- `productivity_params`: TFP growth and investment-linked productivity parameters
- `pricing_params`: Dynamic markup and price adjustment parameters
- `job_search_params`: On-the-job search and wage posting parameters
- `sector_params`: Sectoral heterogeneity parameters (Phase B)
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
    fiscal_params::FiscalPolicyParams = FiscalPolicyParams(),
    production_params::ProductionParams = ProductionParams(),
    labor_market_params::LaborMarketParams = LaborMarketParams(),
    sector_params::SectorParams = SectorParams(),
    ai_params::AIAdoptionParams = AIAdoptionParams(),
    po_params::PublicOwnershipParams = PublicOwnershipParams(),
    ubi_params::UBIParams = UBIParams(),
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
    
    # Filter to active firms for most operations
    active_firms = filter(f -> f.is_active, firms)
    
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
    for h in households
        h.income = 0.0
    end
    
    #==========================================================================
    # Phase 2: BANKING PHASE
    # - Reset commercial bank period accounting
    # - Transfer household savings to commercial bank deposits
    # - Pay deposit interest to households
    # - This makes savings available as loanable funds
    ==========================================================================#
    
    # Reset bank period accounting
    reset_period_accounting!(cbank)
    
    # Note: Deposits are a SUBSET of wealth, not separate
    # Households keep part of their wealth as bank deposits
    # We don't need to transfer - just track that deposits <= wealth
    
    # Ensure deposits don't exceed wealth
    # BUG 32 FIX: When household wealth drops below deposits (from consumption,
    # tax, rent, etc.), the excess deposits must be withdrawn. Previously, only
    # h.deposits was capped but cbank.deposits was NOT reduced, creating a
    # growing desynchronization (~11% over 20 years). In reality, when a customer
    # spends from their bank account, the bank's deposit liability decreases.
    for h in households
        if h.deposits > h.wealth
            withdrawal = h.deposits - h.wealth
            h.deposits = h.wealth
            cbank.deposits -= withdrawal
        end
    end
    
    # Pay deposit interest to households (from commercial bank)
    # BUG 30 FIX: Previously, deposit interest was added to household wealth
    # but NOT deducted from the bank. This created money from nothing —
    # ~165/month ≈ 0.9% of GDP. Over 20 years, 39,658 in phantom money.
    # In reality, deposit interest is paid from the bank's net interest margin
    # (loan interest earned minus deposit interest paid). The bank's reserves
    # must be decremented, and interest_expense tracked for P&L.
    deposit_rate_monthly = cbank.deposit_rate / 12
    total_deposit_interest = 0.0
    for h in households
        interest_earned = h.deposits * deposit_rate_monthly
        # Interest adds to both wealth and deposits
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
    
    investment_results = run_investment_phase!(active_firms, cbank, investment_params; rng=rng)
    
    # Investment spending becomes demand - track for GDP
    total_investment = investment_results.total_investment

    #==========================================================================
    # Phase 4b: AI ADOPTION (when enabled)
    # - Firms decide whether to adopt AI based on profitability and peer pressure
    # - Adoption is gradual (learning curve over 12 months)
    # - Productivity increases with adoption level * sector susceptibility
    # - Worker displacement happens naturally via Phase 7 (labor market)
    #   as reduced labor needs lower target_employees
    ==========================================================================#
    ai_results = run_ai_adoption_phase!(
        active_firms, households, cbank, sector_params, ai_params, economy.step; rng=rng
    )

    #==========================================================================
    # Phase 5: PRODUCTION PHASE
    # - Apply productivity growth (TFP + investment-linked)
    # - Calculate output = min(labor_output, capital_output, demand-based cap)
    # - Adjust markup based on inventory coverage (dynamic pricing)
    # - Add output to inventory (actual sales happen in market clearing)
    ==========================================================================#
    
    for firm in active_firms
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
        # Public firms: fixed near-cost markup (skip normal dynamics)
        if firm.owner == :public && po_params.enabled
            firm.markup = po_params.public_markup
        else
            # Key fix: markup must mean-revert to prevent the "markup ratchet"
            # where chronically low inventory pushes markup to max and kills real wages
            avg_sales = !isempty(firm.sales_history) ?
                sum(firm.sales_history; init=0.0) / length(firm.sales_history) :
                max(firm.expected_demand, 1.0)

            inventory_coverage = firm.inventory / max(avg_sales, 0.01)

            # Inventory-based adjustment (only at extremes)
            if inventory_coverage > pricing_params.high_inventory_threshold
                # Too much inventory → cut prices (reduce markup)
                firm.markup -= pricing_params.markup_adjustment_speed
            elseif inventory_coverage < pricing_params.low_inventory_threshold
                # Very low inventory → raise prices (increase markup)
                firm.markup += pricing_params.markup_adjustment_speed
            end

            # Mean-reversion: always pull markup toward the natural/target level
            # This prevents the ratchet effect where markup drifts to max and stays
            # D5: When sectors+AI enabled, competition from AI-adopting firms lowers
            # the effective target markup for the sector
            effective_target = pricing_params.target_markup
            if sector_params.enabled && firm.ai_adoption_level > 0
                sector_firms = filter(f -> f.is_active && f.sector == firm.sector, active_firms)
                sector_avg_adoption = isempty(sector_firms) ? 0.0 :
                    sum(f.ai_adoption_level for f in sector_firms) / length(sector_firms)
                effective_target *= (1.0 - sector_avg_adoption * pricing_params.markup_target_competition_sensitivity)
                effective_target = max(effective_target, pricing_params.competition_markup_floor)
            end
            markup_gap = effective_target - firm.markup
            firm.markup += markup_gap * pricing_params.markup_reversion_speed

            # Clamp markup to valid range
            firm.markup = clamp(firm.markup, pricing_params.min_markup, pricing_params.max_markup)
        end
        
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
        # Public firms with reduced hours produce proportionally less
        if firm.owner == :public && firm.hours_per_worker < 1.0
            labor_output *= firm.hours_per_worker
        end
        capital_output = firm.capital_stock * investment_params.capital_productivity
        
        # Leontief production: output limited by scarcest factor
        potential_output = min(labor_output, capital_output)
        
        # Inventory-aware production targeting
        target_inventory = firm.expected_demand * inventory_params.target_months
        inventory_gap = target_inventory - firm.inventory
        
        # Replenishment: rebuild inventory toward target (fraction of gap per period)
        # Positive gap = need more inventory → produce extra
        # Negative gap = too much inventory → produce less
        replenishment = inventory_gap * production_params.inventory_replenishment_speed

        # Production target = expected demand + inventory replenishment + small buffer
        # Note: total expected_demand used for production (serves all demand types)
        production_target = firm.expected_demand + replenishment + firm.expected_demand * production_params.production_buffer

        # Don't produce below minimum fraction of expected demand (keep factory running)
        production_target = max(production_target, firm.expected_demand * production_params.min_production_rate)
        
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
            
            if firm.price <= 0
                firm.price = cost_based_price  # Initialize if needed
            else
                firm.price = firm.price * (1 - production_params.price_adjustment_speed) +
                             cost_based_price * production_params.price_adjustment_speed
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
    
    run_job_search!(households, active_firms, job_search_params; rng=rng, sector_params=sector_params)
    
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
    # Phase 5g: CROSS-SECTOR RETRAINING (Phase B — when sectors enabled)
    # Unemployed workers in high-unemployment sectors can slowly gain
    # skills in lower-unemployment sectors. This is the "structural
    # unemployment" mechanism — displaced knowledge workers can't instantly
    # become physical service workers.
    ==========================================================================#
    if sector_params.enabled
        for h in households
            if !h.employed && h.months_unemployed >= sector_params.retraining_months
                if rand(rng) < sector_params.cross_sector_search_prob
                    # Pick a random sector the worker doesn't have skills in
                    all_sector_names = [sc.name for sc in sector_params.sectors]
                    new_sectors = filter(s -> !(s in h.sector_skills), all_sector_names)
                    if !isempty(new_sectors)
                        new_sector = new_sectors[rand(rng, 1:length(new_sectors))]
                        if rand(rng) < sector_params.retraining_success_prob
                            push!(h.sector_skills, new_sector)
                            h.retraining_months_completed = 0
                        end
                    end
                end
            end
        end
    end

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
    
    # Inflation expectations: anchored at ~1.75%/year ≈ 0.00145/month
    # In a credible monetary regime, expectations stay near target
    # even when actual inflation temporarily deviates.
    # BUG 24 FIX: Reduced from 2.0% (0.00165) to 1.75% (0.00145).
    # With inventory-aware production, markup is stable at target (18%)
    # instead of being eroded. The higher markup pass-through means
    # COLA of 2% pushed inflation to 3.3% (above target). 1.75% COLA
    # brings inflation to ~2.5-3.0%, within target range.
    target_cola_monthly = fiscal_params.cola_target_annual

    # Scale COLA by labor market conditions
    cola_rate = target_cola_monthly
    if current_unemp > fiscal_params.cola_severe_slack_threshold
        # Severe slack: employers largely eliminate COLA (retained fraction —
        # reflects union contracts, minimum wage adjustments, and some
        # firms still competing for scarce skilled workers)
        cola_rate *= fiscal_params.cola_severe_slack_multiplier
    elseif current_unemp > fiscal_params.cola_moderate_slack_threshold
        # Moderate slack: linear reduction from 100% to severe multiplier
        slack_range = fiscal_params.cola_severe_slack_threshold - fiscal_params.cola_moderate_slack_threshold
        cola_rate *= 1.0 - (1.0 - fiscal_params.cola_severe_slack_multiplier) * (current_unemp - fiscal_params.cola_moderate_slack_threshold) / slack_range
    elseif current_unemp < fiscal_params.cola_tight_labor_threshold
        # Very tight labor: COLA + catch-up
        cola_rate *= fiscal_params.cola_tight_labor_multiplier
    end
    
    # Apply COLA to all firm wages
    for f in active_firms
        f.wage_offer *= (1.0 + cola_rate)
        f.posted_wage *= (1.0 + cola_rate)
    end
    
    #==========================================================================
    # Phase 7: LABOR MARKET PHASE
    # - Update expected demand (EMA of sales history)
    # - Calculate target employees
    # - Process layoffs (gradual)
    # - Process hiring (match unemployed to vacancies)
    ==========================================================================#
    
    # Public firms: update hours instead of reducing headcount
    update_public_firm_hours!(active_firms, po_params)

    # Public firms maintain their current headcount (no layoffs)
    if po_params.enabled
        for f in active_firms
            if f.owner == :public
                f.target_employees = max(f.target_employees, length(f.employees))
            end
        end
    end

    run_labor_market!(active_firms, households, params; rng=rng, labor_market_params=labor_market_params, sector_params=sector_params)
    
    #==========================================================================
    # Phase 8: WAGE PAYMENT PHASE
    # - Firms pay wages to employees
    # - Update household income and wealth
    ==========================================================================#
    
    # Build household lookup for efficient access
    household_by_id = Dict(h.id => h for h in households)
    
    for firm in active_firms
        wage_bill = 0.0
        
        # Pay each employee
        for emp_id in firm.employees
            if haskey(household_by_id, emp_id)
                h = household_by_id[emp_id]

                # Public firms: prorate wages by hours_per_worker
                # Workers still get at least min_hours fraction of full wage
                effective_wage = firm.wage_offer
                if firm.owner == :public && po_params.enabled && firm.hours_per_worker < 1.0
                    effective_wage = firm.wage_offer * max(firm.hours_per_worker, po_params.min_hours)
                end

                # Pay wage (income already reset to 0 at step start — BUG 18 FIX)
                h.income += effective_wage
                h.wealth += effective_wage
                h.wage = effective_wage

                # Increment job tenure
                h.months_at_job += 1

                wage_bill += effective_wage
            end
        end
        
        # Deduct wage bill from firm cash
        firm.cash -= wage_bill
    end
    
    # Note: Deposit interest already paid in Banking Phase
    
    #==========================================================================
    # Phase 8b: GOVERNMENT WORKER WAGE PAYMENT (BUG 33 FIX)
    # 
    # Previously, government workers were paid in Phase 15b — AFTER the
    # goods market (Phase 10/11). At consumption time, their h.income was
    # just deposit_interest - rent (near zero or negative), despite being
    # marked h.employed = true. This caused them to consume 58% less than
    # private workers, undermining the demand impact of government employment.
    #
    # Fix: Pay EXISTING government workers here (Phase 8b), before taxes and
    # consumption. New hiring still happens in Phase 15b (after unemployment
    # is computed), but newly hired workers are unemployed at consumption
    # time and correctly use the unemployed consumption path.
    #
    # The government wage bill is tracked here and added to govt.spending
    # later in Phase 15b (where the fiscal accounting happens).
    ==========================================================================#
    
    # Calculate avg_wage for government pay (80% of private sector average)
    employed_private_wages = [h.wage for h in households if h.employed && h.employer_id != -1]
    avg_wage_for_govt = isempty(employed_private_wages) ? wage_params.base_wage :
                        sum(employed_private_wages) / length(employed_private_wages)
    govt_wage_rate_early = avg_wage_for_govt * fiscal_params.govt_wage_multiplier
    
    # Pay existing government workers (hired in previous periods)
    govt_wage_bill_early = 0.0
    for h in households
        if h.employer_id == -1 && h.employed
            h.wage = govt_wage_rate_early
            h.income += govt_wage_rate_early
            h.wealth += govt_wage_rate_early
            govt_wage_bill_early += govt_wage_rate_early
        end
    end
    
    #==========================================================================
    # Phase 9: GOVERNMENT FISCAL PHASE
    # - Collect income taxes from wages
    # - Collect corporate taxes from profits
    # - Calculate counter-cyclical spending
    ==========================================================================#
    
    # Calculate unemployment rate for counter-cyclical spending
    n_employed = count(h -> h.employed, households)
    n_total = length(households)
    current_unemployment = n_total > 0 ? 1.0 - (n_employed / n_total) : 0.0
    
    # Collect income taxes
    total_wages_paid = sum((h.wage for h in households if h.employed); init=0.0)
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
    govt.last_income_tax = income_tax
    govt.last_corporate_tax = corporate_tax
    govt.ubi_cost_this_period = 0.0  # Reset each period (apply_ubi! may set later)
    
    # Update potential GDP estimate (structural capacity of the economy)
    # CRITICAL: Potential GDP must be ASYMMETRIC — fast up, very slow down.
    # If it tracks actual GDP downward, government spending becomes pro-cyclical:
    # recession → lower potential → lower base spending → deeper recession → death spiral.
    # In reality, potential GDP represents max output at full employment, which doesn't
    # shrink just because of a demand shortfall.
    if last_metrics !== nothing
        actual_gdp = last_metrics.gdp
        if actual_gdp > govt.potential_gdp
            # Economy growing beyond potential: adjust up quickly
            govt.potential_gdp = govt.potential_gdp * (1.0 - fiscal_params.potential_gdp_up_speed) + actual_gdp * fiscal_params.potential_gdp_up_speed
        else
            # Economy below potential (recession): adjust down VERY slowly
            # Potential GDP represents structural capacity, not current output
            govt.potential_gdp = govt.potential_gdp * (1.0 - fiscal_params.potential_gdp_down_speed) + actual_gdp * fiscal_params.potential_gdp_down_speed
        end
    end

    # Calculate counter-cyclical government spending
    base_spending = govt.potential_gdp * govt.base_spending

    # Counter-cyclical adjustment
    unemployment_gap = current_unemployment - govt.target_unemployment

    if unemployment_gap > 0
        # High unemployment: increase spending counter-cyclically
        spending_multiplier = 1.0 + govt.spending_response * unemployment_gap
        spending_multiplier = min(spending_multiplier, fiscal_params.spending_multiplier_cap)
    else
        # Low unemployment: reduce spending to build fiscal surplus
        spending_multiplier = 1.0 + unemployment_gap * fiscal_params.boom_surplus_multiplier
        spending_multiplier = max(fiscal_params.spending_multiplier_floor, spending_multiplier)
    end

    # Max spending cap scales with MONTHLY potential GDP
    max_spending = govt.potential_gdp * fiscal_params.max_spending_gdp_fraction
    govt.spending = min(base_spending * spending_multiplier, max_spending)

    # ========== DEBT CEILING ENFORCEMENT (CRITICAL) ==========
    # NOTE: potential_gdp is MONTHLY. Debt ratios are conventionally measured
    # against ANNUAL GDP, so we multiply by 12.

    annual_potential_gdp = govt.potential_gdp * 12
    debt_ratio = govt.debt / max(annual_potential_gdp, 1.0)

    # Fiscal consolidation when debt is elevated.
    if debt_ratio > fiscal_params.moderate_consolidation_threshold
        # Moderate fiscal consolidation
        consolidation = min(fiscal_params.moderate_consolidation_cap, (debt_ratio - fiscal_params.moderate_consolidation_threshold) * fiscal_params.moderate_consolidation_rate)
        govt.spending *= (1.0 - consolidation)
    elseif debt_ratio > fiscal_params.mild_consolidation_threshold
        # Mild consolidation
        consolidation = min(fiscal_params.mild_consolidation_cap, (debt_ratio - fiscal_params.mild_consolidation_threshold) * fiscal_params.mild_consolidation_rate)
        govt.spending *= (1.0 - consolidation)
    end
    
    # Hard brake only at extreme levels (sovereign debt crisis):
    if debt_ratio > fiscal_params.crisis_debt_threshold
        govt.spending = min(govt.spending, govt.tax_revenue * 1.10)
    elseif debt_ratio > fiscal_params.severe_debt_threshold
        govt.spending *= 0.90
    end
    
    # Prevent debt from going negative (would be a surplus), floor at 0
    # Note: debt CAN decrease if spending < revenue
    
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
    # Phase 9c: UBI DISTRIBUTION (when enabled via UBIParams)
    # - Monthly UBI payment to every household
    # - Funded via deficit (govt debt) or corporate tax increase
    # - Must happen BEFORE consumption so households can spend UBI income
    ==========================================================================#
    if ubi_params.enabled && economy.step >= ubi_params.start_period
        ubi_total = 0.0
        for h in households
            h.income += ubi_params.amount_per_household
            h.wealth += ubi_params.amount_per_household
            ubi_total += ubi_params.amount_per_household
        end
        if ubi_params.funding_source == :corporate_tax
            # Gradually increase corporate tax rate
            target_rate = govt.corporate_tax_rate + ubi_params.corporate_tax_increase
            govt.corporate_tax_rate += (target_rate - govt.corporate_tax_rate) * 0.02
        end
        govt.spending += ubi_total
        govt.debt += ubi_total  # Always debt-fund initially; tax revenue offsets next period
        govt.ubi_cost_this_period = ubi_total
    end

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
    
    # Reset revenue and sales for this period
    for firm in active_firms
        firm.revenue = 0.0
        firm.sales = 0.0
    end
    
    # Clear the goods market (household demand)
    clear_goods_market!(
        active_firms, 
        households, 
        market_params;
        unemployment_benefit_rate = fund.benefit_rate
    )
    
    # ========== PRODUCED-TO-ORDER DEMAND CHANNELS ==========
    # Investment, government, and housing maintenance spending all follow the same
    # pattern: spending is distributed across firms proportional to capacity,
    # generating revenue/sales but NOT depleting retail inventory (BUG 24 FIX).

    # Investment spending — capital goods produced to order
    distribute_produced_to_order_demand!(active_firms, total_investment)

    # Government procurement — contracts, infrastructure, services
    distribute_produced_to_order_demand!(active_firms, govt.spending)

    # Housing maintenance — repairs, property services
    housing_maintenance = housing.operating_costs_this_period
    distribute_produced_to_order_demand!(active_firms, housing_maintenance)
    
    # Add revenue to firm cash (money flows from households, government, inter-firm, and housing)
    for firm in active_firms
        firm.cash += firm.revenue
    end
    
    #==========================================================================
    # Phase 12: INVENTORY MANAGEMENT PHASE
    # - Update production targets based on inventory coverage
    # - Apply inventory depreciation (2% spoilage)
    ==========================================================================#
    
    # Update production targets based on inventory levels
    update_all_production_targets!(active_firms, inventory_params)
    
    # Apply depreciation
    apply_inventory_depreciation!(active_firms, inventory_params)
    
    #==========================================================================
    # Phase 13: PROFIT CALCULATION PHASE
    # - Calculate firm profits
    # - Update retained earnings
    # - Track insolvency
    ==========================================================================#
    
    for firm in active_firms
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
        # Depreciation charge = physical depreciation × current replacement cost
        # This is "replacement cost depreciation" — appropriate for ABM where
        # we don't track historical cost per unit of capital.
        depreciation_units = firm.capital_stock * investment_params.depreciation_rate
        capital_cost_per_unit = max(firm.wage_offer * production_params.depreciation_cost_wage_multiplier, production_params.depreciation_cost_floor)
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
    
    # Public firm profit/loss → government (Phase B3)
    if po_params.enabled
        for firm in active_firms
            firm.owner != :public && continue
            if firm.profit > 0
                # Surplus goes to government revenue
                govt.tax_revenue += firm.profit
                firm.cash -= firm.profit
            elseif firm.profit < 0
                # Government covers losses
                govt.spending += abs(firm.profit)
                firm.cash += abs(firm.profit)
            end
            # Public firms never go insolvent (government backstop)
            firm.months_insolvent = 0
        end
    end

    # Note: deficit/debt calculated at end after all spending is tallied
    # (including government wages from Phase 15b)

    #==========================================================================
    # Phase 13b: DIVIDEND DISTRIBUTION (DYNAMIC)
    # Distribute firm profits to households (closes profit leak)
    # Dividend rate adjusts based on profitability and cash position
    ==========================================================================#
    
    # Calculate dynamic dividends for each firm
    total_dividends = 0.0
    
    for f in active_firms
        if f.profit <= 0 || (f.owner == :public && po_params.enabled)
            continue  # No dividends if not profitable or if public firm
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
        # Distribute dividends proportionally to household wealth (shareholders)
        total_hh_wealth = sum((max(h.wealth, 1.0) for h in households); init=1.0)
        
        for h in households
            # Dividend share proportional to wealth
            wealth_share = max(h.wealth, 1.0) / total_hh_wealth
            dividend = total_dividends * wealth_share
            
            # Dividends go to wealth only (consumption will happen next period)
            h.income += dividend
            h.wealth += dividend
            # Don't double-add to deposits - wealth includes deposits
        end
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
        rng = rng,
        sector_params = sector_params
    )
    
    # Refresh active_firms after dynamics (some may have exited)
    active_firms = filter(f -> f.is_active, firms)

    #==========================================================================
    # Phase 14b: NATIONALIZATION (when public ownership enabled)
    # - Check private firms for nationalization criteria
    # - Convert qualifying firms to public ownership
    # - Transfer bank loans to government debt
    ==========================================================================#
    if po_params.enabled
        nationalized = run_nationalization_phase!(
            firms, govt, cbank, po_params, sector_params, economy.step
        )
        # Refresh active_firms after nationalization
        active_firms = filter(f -> f.is_active, firms)
    end

    #==========================================================================
    # Phase 15: STABILIZER PHASE
    # - Collect contributions from employed workers (payroll tax)
    # - Pay benefits to unemployed
    # - DIRECT GOVERNMENT EMPLOYMENT when unemployment is high
    ==========================================================================#
    
    # Calculate average wage for benefit calculation
    employed_wages = [h.wage for h in households if h.employed]
    avg_wage = isempty(employed_wages) ? wage_params.base_wage : 
               sum(employed_wages) / length(employed_wages)
    
    # Collect contributions from employed (payroll tax)
    # BUG 27 FIX: UI contributions must be deducted from household wealth.
    # Previously, contributions were added to the fund but NOT deducted from
    # households — the payroll tax was "free money" appearing from nowhere.
    total_wages_for_ui = sum(employed_wages; init=0.0)
    contributions = total_wages_for_ui * fund.contribution_rate
    fund.balance += contributions
    
    # Deduct UI contributions from each employed household
    for h in households
        if h.employed
            ui_tax = h.wage * fund.contribution_rate
            h.wealth -= ui_tax
            h.wealth = max(0.0, h.wealth)
        end
    end
    
    # Pay benefits to unemployed
    benefit_per_person = avg_wage * fund.benefit_rate
    unemployed_households = filter(h -> !h.employed, households)
    total_benefits_needed = benefit_per_person * length(unemployed_households)
    
    # Pay from fund, with government transfer if depleted
    # BUG 28 FIX: Previously, when the fund was depleted, a "central bank 
    # backstop" created money from nothing to pay benefits. This was hidden
    # money creation — the fund was depleted 84% of the time, creating ~0.3%
    # of GDP per month in new money. In reality, when UI trust funds are
    # depleted, the GOVERNMENT covers the shortfall through borrowing (e.g.,
    # US states borrow from the federal UI trust fund, which borrows from
    # Treasury). This must be an explicit fiscal cost, not money printing.
    if fund.balance >= total_benefits_needed
        actual_benefits_paid = total_benefits_needed
        fund.balance -= total_benefits_needed
    else
        # Fund depleted — government transfers the shortfall
        actual_benefits_paid = total_benefits_needed
        govt_ui_transfer = total_benefits_needed - fund.balance
        fund.balance = 0.0
        # Government covers the gap: adds to spending and debt
        govt.spending += govt_ui_transfer
    end
    
    # Distribute benefits to unemployed
    if length(unemployed_households) > 0
        benefit_per_person_actual = actual_benefits_paid / length(unemployed_households)
        for h in unemployed_households
            h.income += benefit_per_person_actual
            h.wealth += benefit_per_person_actual
        end
    end
    
    #==========================================================================
    # Phase 15b: GOVERNMENT DIRECT EMPLOYMENT (minimal)
    # Only intervene if unemployment is critically high (>15%)
    # Banking/investment should handle normal stabilization
    ==========================================================================#
    
    n_employed_now = count(h -> h.employed, households)
    n_total = length(households)
    current_unemp_rate = 1.0 - (n_employed_now / n_total)
    
    # BUG 33 FIX: Existing government workers are now paid in Phase 8b
    # (before consumption), so they consume at normal levels.
    # We use the wage bill from Phase 8b for fiscal accounting.
    govt_wage_rate = avg_wage * 0.80  # Government pays 80% of market wage (realistic public sector)
    govt_wage_bill = govt_wage_bill_early  # From Phase 8b
    
    # Hire NEW workers when unemployment is elevated (>10%)
    # Government acts as employer of last resort to prevent death spirals
    # Cap is higher (30%) to provide genuine safety net, but still limits crowding out
    
    current_govt_employees = count(h -> h.employer_id == -1 && h.employed, households)
    max_govt_employees = round(Int, n_total * fiscal_params.max_govt_employment_fraction)

    if current_unemp_rate > fiscal_params.govt_hiring_threshold && current_govt_employees < max_govt_employees
        # Intervention based on unemployment severity
        excess_unemp = current_unemp_rate - fiscal_params.govt_hiring_target_unemp
        n_to_hire = round(Int, n_total * excess_unemp * fiscal_params.govt_hiring_rate)
        n_to_hire = min(n_to_hire, length(unemployed_households), fiscal_params.govt_max_hires_per_period)
        n_to_hire = min(n_to_hire, max_govt_employees - current_govt_employees)
        
        for i in 1:n_to_hire
            if i <= length(unemployed_households)
                h = unemployed_households[i]
                h.employed = true
                h.employer_id = -1  # Government employer
                h.wage = govt_wage_rate
                h.income += govt_wage_rate
                h.wealth += govt_wage_rate
                h.months_unemployed = 0
                govt_wage_bill += govt_wage_rate
            end
        end
    end
    
    # ========== GOVERNMENT DOWNSIZING (BUG 15 FIX) ==========
    # When unemployment drops, government should release workers back to
    # the private sector. Without this, government employment ratchets up
    # permanently after each recession — 150 workers hired during a crisis
    # stay forever, costing ~11% of GDP in perpetual wages.
    # In reality, government programs are temporary (WPA ended, CARES expired).
    # Release workers gradually when unemployment is below 7%.
    if current_unemp_rate < fiscal_params.govt_release_threshold && current_govt_employees > 0
        # Gradual release of government workers back to private sector
        n_to_release = max(1, round(Int, current_govt_employees * fiscal_params.govt_release_rate))

        # More aggressive release when unemployment is very low
        if current_unemp_rate < fiscal_params.govt_aggressive_release_threshold
            n_to_release = max(2, round(Int, current_govt_employees * fiscal_params.govt_aggressive_release_rate))
        end
        
        released = 0
        for h in households
            if released >= n_to_release
                break
            end
            if h.employer_id == -1 && h.employed
                h.employed = false
                h.employer_id = nothing
                h.wage = 0.0
                h.months_unemployed = 0  # Fresh start for job search
                released += 1
            end
        end
    end
    
    # Government wage bill is additional spending beyond goods purchases
    govt.spending += govt_wage_bill
    
    # Calculate final deficit and accumulate debt (after all spending tallied)
    govt.deficit = govt.spending - govt.tax_revenue
    govt.debt += govt.deficit
    
    #==========================================================================
    # Phase 16: COMMERCIAL BANK ACCOUNTING
    # - Calculate bank period profit
    # - Update bank capital
    ==========================================================================#
    
    calculate_period_profit!(cbank)
    
    #==========================================================================
    # Phase 16b: BANK HEALTH MANAGEMENT (CRITICAL)
    #
    # Key insight: A functioning banking system is essential for the economy.
    # Bank failures cause cascading firm failures (credit crunch).
    # Government MUST maintain bank solvency - this is non-negotiable.
    #
    # This is equivalent to: FDIC, TARP, ECB bank backstop, etc.
    ==========================================================================#

    manage_bank_health!(cbank, govt, fiscal_params)
    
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
    
    # Hard cap at debt/GDP ratio
    if actual_debt_ratio > fiscal_params.debt_hard_cap
        # Debt restructuring: write down debt to target ratio
        target_debt = current_annual_gdp * fiscal_params.debt_restructuring_target
        debt_writedown = govt.debt - target_debt
        govt.debt = target_debt
        
        # The writedown is absorbed by the central bank (monetary financing)
        # This is inflationary but prevents total fiscal collapse
        bank.bad_debt += debt_writedown * 0.5  # Half goes to "bad debt"
    end
    
    # Ensure debt is never negative (surplus would reduce debt)
    govt.debt = max(0.0, govt.debt)
    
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
    fiscal_params::FiscalPolicyParams = FiscalPolicyParams(),
    production_params::ProductionParams = ProductionParams(),
    labor_market_params::LaborMarketParams = LaborMarketParams(),
    sector_params::SectorParams = SectorParams(),
    ai_params::AIAdoptionParams = AIAdoptionParams(),
    po_params::PublicOwnershipParams = PublicOwnershipParams(),
    ubi_params::UBIParams = UBIParams(),
    seed::Union{Int, Nothing} = nothing,
    verbose::Bool = false
)
    # Initialize RNG
    rng = isnothing(seed) ? Random.default_rng() : Random.MersenneTwister(seed)

    # Initialize economy
    economy = initialize_economy(params, rng; sector_params=sector_params)

    # Pre-allocate history
    history = Vector{StepMetrics}(undef, n_steps)

    # Run simulation
    last_metrics = nothing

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
            fiscal_params = fiscal_params,
            production_params = production_params,
            labor_market_params = labor_market_params,
            sector_params = sector_params,
            ai_params = ai_params,
            po_params = po_params,
            ubi_params = ubi_params,
            rng = rng,
            last_metrics = last_metrics
        )
        
        history[step] = metrics
        last_metrics = metrics
        
        # Progress reporting
        if verbose && step % 100 == 0
            println("Step $step: unemployment=$(round(metrics.unemployment_rate * 100, digits=1))%, " *
                   "GDP=$(round(metrics.gdp, digits=0)), " *
                   "inflation=$(round(metrics.inflation * 100, digits=2))%")
        end
    end
    
    return history
end

"""
    run_simulation_with_economy(
        params::EconomyParams, 
        n_steps::Int;
        kwargs...
    ) -> Tuple{Vector{StepMetrics}, Economy}

Like `run_simulation`, but also returns the final economy state.

Useful for inspection or continuing simulation.
"""
function run_simulation_with_economy(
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
    fiscal_params::FiscalPolicyParams = FiscalPolicyParams(),
    production_params::ProductionParams = ProductionParams(),
    labor_market_params::LaborMarketParams = LaborMarketParams(),
    sector_params::SectorParams = SectorParams(),
    ai_params::AIAdoptionParams = AIAdoptionParams(),
    po_params::PublicOwnershipParams = PublicOwnershipParams(),
    ubi_params::UBIParams = UBIParams(),
    seed::Union{Int, Nothing} = nothing,
    verbose::Bool = false
)
    rng = isnothing(seed) ? Random.default_rng() : Random.MersenneTwister(seed)
    economy = initialize_economy(params, rng; sector_params=sector_params)

    history = Vector{StepMetrics}(undef, n_steps)
    last_metrics = nothing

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
            fiscal_params = fiscal_params,
            production_params = production_params,
            labor_market_params = labor_market_params,
            sector_params = sector_params,
            ai_params = ai_params,
            po_params = po_params,
            ubi_params = ubi_params,
            rng = rng,
            last_metrics = last_metrics
        )
        
        history[step] = metrics
        last_metrics = metrics
        
        if verbose && step % 100 == 0
            println("Step $step: unemployment=$(round(metrics.unemployment_rate * 100, digits=1))%, " *
                   "GDP=$(round(metrics.gdp, digits=0))")
        end
    end
    
    return history, economy
end
