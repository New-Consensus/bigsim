# Step Phase Functions — extracted from step!() for maintainability
# Each function implements a group of simulation phases.
# Called by step!() in src/econsim/step.jl

#==============================================================================#
# Step Context
#==============================================================================#

"""
    StepContext

Pre-computed firm collections and cross-phase intermediate values for a single simulation step.
Created at the start of each step!() call and passed to phase sub-functions.
"""
mutable struct StepContext
    # Pre-computed firm collections (refreshed after firm dynamics)
    active_firms::Vector{Firm}
    private_firms::Vector{Firm}
    govt_firms::Vector{Firm}
    nonprofit_firms::Vector{Firm}
    religious_firms::Vector{Firm}
    contractor_firms::Vector{Firm}
    firm_by_id::Dict{Int, Firm}
    
    # Pre-allocated buffers
    hh_sort_buf::Vector{Household}
    
    # Cross-phase intermediate values (set by earlier phases, read by later phases)
    total_investment::Float64       # production_phase! → housing_and_goods_phase!
    current_unemp::Float64          # production_phase! → wage_and_labor_phase!
    n_employed::Int                 # fiscal_phase! → housing_and_goods_phase!
    total_wages_paid::Float64       # fiscal_phase! → housing_and_goods_phase!
    current_unemployment::Float64   # fiscal_phase! → housing_and_goods_phase!
    nonprivate_overhead_spending::Float64  # fiscal_phase! → housing_and_goods_phase!
end

const _FISCAL_LABOR_MULTIPLIER_STATE = IdDict{Any, Float64}()

"""Refresh all firm collection caches after firm dynamics may have changed active status."""
function refresh_firm_caches!(ctx::StepContext, firms::Vector{Firm})
    ctx.active_firms = filter(f -> f.is_active, firms)
    ctx.private_firms = filter(f -> f.sector in (:private, :contractor, :self_employed), ctx.active_firms)
    ctx.govt_firms = filter(f -> f.sector == :government, ctx.active_firms)
    ctx.nonprofit_firms = filter(f -> f.sector == :nonprofit, ctx.active_firms)
    ctx.religious_firms = filter(f -> f.sector == :religious, ctx.active_firms)
    ctx.contractor_firms = filter(f -> f.sector == :contractor, ctx.active_firms)
end

"""
    debit_wealth!(h, amount::Float64) -> Float64

Safely debit `amount` from household wealth, capping at available wealth.
Returns the actual amount debited (≤ amount). Wealth never goes negative.

This is the single enforcement point for the non-negative wealth invariant.
All wealth deductions should go through this function rather than doing
`h.wealth -= x; h.wealth = max(0.0, h.wealth)` which silently destroys money.
"""
@inline function debit_wealth!(h, amount::Float64)
    actual = min(amount, h.wealth)
    h.wealth -= actual
    return actual
end

@inline function nonprivate_required_cash(
    firm::Firm,
    reserve_target_months::Float64,
    overhead_rate::Float64
)
    wage_bill = length(firm.employees) * firm.wage_offer
    overhead_bill = wage_bill * overhead_rate
    # Wages already paid in Phase 8, so pre-overhead requirement includes:
    # 1) this month's overhead payment, plus
    # 2) reserve target based on full monthly operating cost.
    reserve_target = (wage_bill + overhead_bill) * reserve_target_months
    return overhead_bill + reserve_target
end

function compute_funding_gaps(
    firms::Vector{Firm},
    reserve_target_months::Float64,
    overhead_rate::Float64
)
    gaps = Vector{Float64}(undef, length(firms))
    total_gap = 0.0
    for i in eachindex(firms)
        f = firms[i]
        gap = max(0.0, nonprivate_required_cash(f, reserve_target_months, overhead_rate) - f.cash)
        gaps[i] = gap
        total_gap += gap
    end
    return gaps, total_gap
end

function distribute_funding_by_gap!(
    firms::Vector{Firm},
    gaps::Vector{Float64},
    total_gap::Float64,
    amount::Float64;
    track_revenue::Bool = false
)
    if amount <= 0 || total_gap <= 0 || isempty(firms)
        return 0.0
    end

    allocated_total = min(amount, total_gap)
    for i in eachindex(firms)
        gap = gaps[i]
        if gap <= 0
            continue
        end
        f = firms[i]
        alloc = allocated_total * (gap / total_gap)
        f.cash += alloc
        if track_revenue
            f.revenue += alloc
        end
    end
    return allocated_total
end

"""
    _phase5_weak_demand_damping(pressure, threshold, floor) -> Float64

Compute a bounded damping multiplier in `[floor, 1.0]` when effective demand
pressure is below `threshold`. Used to avoid self-reinforcing deflationary
responses during broad nominal-demand weakness while preserving adjustment.
"""
@inline function _phase5_weak_demand_damping(
    pressure::Float64,
    threshold::Float64,
    floor::Float64
)
    if pressure >= threshold
        return 1.0
    end
    # Normalize gap to threshold so damping scales smoothly with weakness depth.
    weakness_gap = (threshold - pressure) / max(threshold, 1e-6)
    return clamp(1.0 - weakness_gap, floor, 1.0)
end

#==============================================================================#
# Phase 1: Banking Phase (Phases 1-2b)
#==============================================================================#

"""
    banking_phase!(economy, ctx, banking_params, fed_params)

Phase 1-2b: Reset income, process banking, Fed rate flow-through.
- Reset household income (BUG 18 FIX)
- Reset banking sector period accounting
- Pay deposit interest (BUG 30 FIX)
- Process banking sector interest income and dividends (BUG-001 FIX)
- Fed rate flow-through to firm borrowing costs
"""
function banking_phase!(
    economy::Economy, ctx::StepContext,
    banking_params::BankingParams, fed_params::FedParams
)
    households = economy.households
    cbank = economy.commercial_bank
    active_firms = ctx.active_firms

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
# BUG-001 FIX: Operating costs (55% of NIM) recirculate as bank-employee wages;
# capital-ratio-targeting distributes excess equity as dividends to wealthy HH.
bank_profit = process_interest_income!(economy.banking_sector)
bank_dividends = bank_profit.dividends
bank_operating_costs = bank_profit.operating_costs

# BUG-001: Distribute bank operating costs to ALL households as bank-employee income.
# In reality, ~55% of bank revenue goes to compensation & overhead. This money
# must recirculate to maintain aggregate demand. Distributed per-capita (bank
# employees span all income levels — tellers to executives).
if bank_operating_costs > 0 && !isempty(households)
    wage_per_hh = bank_operating_costs / length(households)
    for h in households
        h.income += wage_per_hh
        h.wealth += wage_per_hh
    end
end

# BUG-001: Distribute bank dividends to wealthy households (bank shareholders).
# Bank stock ownership is concentrated among wealthy households,
# so distribute proportionally to investment wealth (like firm dividends).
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

end

#==============================================================================#
# Phase 2: Production Phase (Phases 3-5f)
#==============================================================================#

"""
    production_phase!(economy, ctx, ...)

Phase 3-5f: Credit, investment, production, job search, wage posting.
- Process loan payments and requests (working capital)
- Firm investment decisions
- Production (productivity, markup, output, pricing)
- Agent-based job search
- Wage posting update

Sets `ctx.total_investment` and `ctx.current_unemp` for later phases.
"""
function production_phase!(
    economy::Economy, ctx::StepContext,
    credit_params::CreditParams, investment_params::InvestmentParams,
    productivity_params::ProductivityParams, pricing_params::PricingParams,
    inventory_params::InventoryParams, job_search_params::JobSearchParams,
    wage_params::WageParams, rng::AbstractRNG
)
    households = economy.households
    cbank = economy.commercial_bank
    active_firms = ctx.active_firms
    private_firms = ctx.private_firms

#==========================================================================
# Phase 3: CREDIT PHASE (Working Capital)
# - Firms with cash < wage_bill can request loans from central bank
# - Process interest and principal payments on existing loans
==========================================================================#

# BUG 29 FIX: Route all lending through CommercialBank (was CentralBank).
# CentralBank should be monetary policy / lender of last resort only.

# Phase 3 (P1): Wire runtime credit spread into working-capital debt servicing.
# Keep the servicing rate synced to current policy rate + configured spread.
cbank.lending_rate = max(0.0, economy.federal_reserve.fed_funds_rate + credit_params.spread)

# Working-capital debt service is handled in Phase 13a so that payment,
# distress tracking, and insolvency logic run from a single path.
# Do not service here; doing so would double-charge firms within one step.

# Then process new loan requests from cash-strapped firms
process_loan_requests!(cbank, active_firms, credit_params)

# Phase 5: carry forward last-step effective demand pressure into current
# production targeting to reduce one-step lag between realized demand and output.
prev_effective_demand_pressure = clamp(
    economy.goods_effective_demand_pressure > 0 ? economy.goods_effective_demand_pressure : 1.0,
    1.0 - inventory_params.demand_pressure_cap,
    1.0 + inventory_params.demand_pressure_cap
)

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
    upward_markup_damping = _phase5_weak_demand_damping(
        prev_effective_demand_pressure,
        pricing_params.weak_demand_pressure_threshold,
        pricing_params.weak_demand_markup_upshift_floor
    )
    markdown_damping = _phase5_weak_demand_damping(
        prev_effective_demand_pressure,
        pricing_params.weak_demand_pressure_threshold,
        pricing_params.weak_demand_markup_downshift_floor
    )

    if inventory_coverage > pricing_params.high_inventory_threshold
        # Too much inventory → cut prices SLOWLY (downward stickiness)
        firm.markup -= pricing_params.markup_adjustment_speed * 0.5 * markdown_damping
    elseif inventory_coverage < pricing_params.low_inventory_threshold
        # Very low inventory → raise prices readily
        firm.markup += pricing_params.markup_adjustment_speed * upward_markup_damping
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
    
    # Inventory-aware production targeting.
    # Phase 5: blend prior-step realized demand pressure into expected demand.
    pressure_multiplier = 1.0 + inventory_params.demand_pressure_blend_weight * (prev_effective_demand_pressure - 1.0)
    pressure_multiplier = max(0.1, pressure_multiplier)
    effective_expected_demand = max(1.0, firm.expected_demand * pressure_multiplier)

    target_inventory = effective_expected_demand * inventory_params.target_months
    inventory_gap = target_inventory - firm.inventory
    
    # Replenishment: rebuild inventory toward target
    # Positive gap = need more inventory → produce extra
    # Negative gap = too much inventory → produce less
    replenishment = inventory_gap * inventory_params.replenishment_speed

    # Production target = expected demand + inventory replenishment + small buffer
    # Note: total expected_demand used for production (serves all demand types)
    production_target = effective_expected_demand + replenishment + effective_expected_demand * inventory_params.production_buffer

    # Don't produce below min fraction of expected demand (keep factory running)
    production_target = max(production_target, effective_expected_demand * inventory_params.min_demand_fraction)
    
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
            price_adjustment_speed = pricing_params.price_adjustment_speed_up
        else
            weak_demand_price_cut_damping = _phase5_weak_demand_damping(
                prev_effective_demand_pressure,
                pricing_params.weak_demand_pressure_threshold,
                pricing_params.weak_demand_price_cut_floor
            )
            price_adjustment_speed = pricing_params.price_adjustment_speed_down * weak_demand_price_cut_damping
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


    # Store cross-phase values for later phases
    ctx.total_investment = total_investment
    ctx.current_unemp = current_unemp
end

#==============================================================================#
# Phase 3: Wage and Labor Phase (Phases 6-7b)
#==============================================================================#

"""
    wage_and_labor_phase!(economy, ctx, ...)

Phase 6-7b: Wage dynamics, COLA, sector wage anchoring, labor market, labor force transitions.
- Wage dynamics (labor market tightness)
- Cost-of-living adjustments (COLA)
- Sector-aware wage anchoring
- Non-private firm demand signals
- Labor market matching (hiring/firing)
- Labor force transitions (employed/unemployed/caregiver/discouraged)

Reads `ctx.current_unemp` from production phase for COLA scaling.
"""
function wage_and_labor_phase!(
    economy::Economy, ctx::StepContext,
    wage_params::WageParams, labor_force_params::LaborForceParams,
    params::EconomyParams, rng::AbstractRNG
)
    households = economy.households
    firms = economy.firms
    active_firms = ctx.active_firms
    current_unemp = ctx.current_unemp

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

run_labor_market!(active_firms, households, params;
    labor_force_params=labor_force_params, rng=rng,
    business_sentiment=economy.business_sentiment,
    ai_disruption=economy.ai_disruption)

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

apply_ai_layoffs!(economy, economy.step; rng=rng)

# Update business sentiment AFTER layoffs (so this step's layoffs affect next step's hiring)
update_business_sentiment!(economy)


end

#==============================================================================#
# Phase 4: Fiscal Phase (Phases 8-9a3)
#==============================================================================#

"""
    fiscal_phase!(economy, ctx, ...)

Phase 8-9a3: Wage payment, government fiscal, spending allocation, donations, nonprofit fees.
- Wage payment to all workers
- Income and corporate tax collection
- Government transfer programs (EITC, SNAP, Medicaid)
- Counter-cyclical government spending
- Government spending flow allocation (payroll, grants, contracts, transfers)
- Household donations to nonprofits and religious orgs
- Nonprofit fee income

Sets `ctx.n_employed`, `ctx.total_wages_paid`, `ctx.current_unemployment` for later phases.
"""
function _fiscal_labor_transfer_uplift_multiplier!(
    economy::Economy,
    params::FiscalLaborStabilizerParams,
    current_unemployment::Float64,
    debt_ratio::Float64,
)
    if !params.enabled
        _FISCAL_LABOR_MULTIPLIER_STATE[economy] = 1.0
        return 1.0
    end

    u3_gap = max(0.0, current_unemployment - params.u3_target)
    slack_uplift = min(params.max_transfer_uplift, params.u3_response_gain * u3_gap)

    debt_brake = if debt_ratio <= params.debt_brake_start
        1.0
    elseif debt_ratio >= params.debt_brake_full
        0.0
    else
        1.0 - (debt_ratio - params.debt_brake_start) / (params.debt_brake_full - params.debt_brake_start)
    end

    raw_multiplier = 1.0 + slack_uplift * clamp(debt_brake, 0.0, 1.0)
    bounded_multiplier = clamp(raw_multiplier, 1.0, 1.0 + params.max_transfer_uplift)

    smooth_n = max(1, params.smoothing_months)
    alpha = 1.0 / smooth_n
    previous = max(1.0, get(_FISCAL_LABOR_MULTIPLIER_STATE, economy, 1.0))
    smoothed = previous + alpha * (bounded_multiplier - previous)
    smoothed = clamp(smoothed, 1.0, 1.0 + params.max_transfer_uplift)

    _FISCAL_LABOR_MULTIPLIER_STATE[economy] = smoothed
    return smoothed
end

function _fiscal_debt_revenue_surtax_rate(
    params::FiscalLaborStabilizerParams,
    current_unemployment::Float64,
    debt_ratio::Float64,
)
    if !params.debt_revenue_stabilizer_enabled
        return 0.0
    end

    debt_pressure = if debt_ratio <= params.debt_revenue_start
        0.0
    elseif debt_ratio >= params.debt_revenue_full
        1.0
    else
        (debt_ratio - params.debt_revenue_start) / (params.debt_revenue_full - params.debt_revenue_start)
    end

    labor_relief = if current_unemployment <= params.debt_revenue_relief_u3_start
        1.0
    elseif current_unemployment >= params.debt_revenue_relief_u3_full
        params.debt_revenue_relief_floor
    else
        taper_share = (
            (current_unemployment - params.debt_revenue_relief_u3_start) /
            (params.debt_revenue_relief_u3_full - params.debt_revenue_relief_u3_start)
        )
        1.0 - taper_share * (1.0 - params.debt_revenue_relief_floor)
    end

    return params.debt_revenue_max_surtax * clamp(debt_pressure, 0.0, 1.0) * clamp(labor_relief, 0.0, 1.0)
end

function _fiscal_debt_primary_balance_cut_share(
    params::FiscalLaborStabilizerParams,
    current_unemployment::Float64,
    debt_ratio::Float64,
)
    if !params.debt_primary_balance_enabled
        return 0.0
    end

    debt_pressure = if debt_ratio <= params.debt_primary_balance_start
        0.0
    elseif debt_ratio >= params.debt_primary_balance_full
        1.0
    else
        (debt_ratio - params.debt_primary_balance_start) /
        (params.debt_primary_balance_full - params.debt_primary_balance_start)
    end

    # Keep some consolidation pressure even in high-unemployment windows to avoid
    # disabling debt stabilization exactly when debt stress is persistent.
    labor_relief = if current_unemployment <= params.debt_primary_balance_u3_relief_start
        1.0
    elseif current_unemployment >= params.debt_primary_balance_u3_relief_full
        params.debt_primary_balance_u3_relief_floor
    else
        taper_share = (
            (current_unemployment - params.debt_primary_balance_u3_relief_start) /
            (params.debt_primary_balance_u3_relief_full - params.debt_primary_balance_u3_relief_start)
        )
        1.0 - taper_share * (1.0 - params.debt_primary_balance_u3_relief_floor)
    end

    return params.debt_primary_balance_max_cut * clamp(debt_pressure, 0.0, 1.0) * clamp(labor_relief, 0.0, 1.0)
end

function _fiscal_debt_stock_levy_rate(
    params::FiscalLaborStabilizerParams,
    current_unemployment::Float64,
    debt_ratio::Float64,
)
    if !params.debt_stock_levy_enabled
        return 0.0
    end

    debt_pressure = if debt_ratio <= params.debt_stock_levy_start
        0.0
    elseif debt_ratio >= params.debt_stock_levy_full
        1.0
    else
        (debt_ratio - params.debt_stock_levy_start) /
        (params.debt_stock_levy_full - params.debt_stock_levy_start)
    end

    labor_relief = if current_unemployment <= params.debt_stock_levy_u3_relief_start
        1.0
    elseif current_unemployment >= params.debt_stock_levy_u3_relief_full
        params.debt_stock_levy_u3_relief_floor
    else
        taper_share = (
            (current_unemployment - params.debt_stock_levy_u3_relief_start) /
            (params.debt_stock_levy_u3_relief_full - params.debt_stock_levy_u3_relief_start)
        )
        1.0 - taper_share * (1.0 - params.debt_stock_levy_u3_relief_floor)
    end

    return params.debt_stock_levy_max_rate * clamp(debt_pressure, 0.0, 1.0) * clamp(labor_relief, 0.0, 1.0)
end

function _fiscal_debt_surplus_target_share(
    params::FiscalLaborStabilizerParams,
    current_unemployment::Float64,
    debt_ratio::Float64,
)
    if !params.debt_surplus_target_enabled
        return 0.0
    end

    debt_pressure = if debt_ratio <= params.debt_surplus_target_start
        0.0
    elseif debt_ratio >= params.debt_surplus_target_full
        1.0
    else
        (debt_ratio - params.debt_surplus_target_start) /
        (params.debt_surplus_target_full - params.debt_surplus_target_start)
    end

    labor_relief = if current_unemployment <= params.debt_surplus_target_u3_relief_start
        1.0
    elseif current_unemployment >= params.debt_surplus_target_u3_relief_full
        params.debt_surplus_target_u3_relief_floor
    else
        taper_share = (
            (current_unemployment - params.debt_surplus_target_u3_relief_start) /
            (params.debt_surplus_target_u3_relief_full - params.debt_surplus_target_u3_relief_start)
        )
        1.0 - taper_share * (1.0 - params.debt_surplus_target_u3_relief_floor)
    end

    return (
        params.debt_surplus_target_max_annual_gdp_share *
        clamp(debt_pressure, 0.0, 1.0) *
        clamp(labor_relief, 0.0, 1.0)
    )
end

function _current_fiscal_labor_multiplier(economy::Economy)
    return max(1.0, get(_FISCAL_LABOR_MULTIPLIER_STATE, economy, 1.0))
end

function _rebalance_transfer_flow!(
    gf::GovtSpendingFlow,
    transfer_multiplier::Float64,
)
    transfer_multiplier <= 1.0 && return

    target_transfers = gf.transfers * transfer_multiplier
    uplift_needed = max(0.0, target_transfers - gf.transfers)
    uplift_taken = min(uplift_needed, gf.contracts)

    gf.contracts -= uplift_taken
    gf.transfers += uplift_taken
end

function fiscal_phase!(
    economy::Economy, ctx::StepContext,
    params::EconomyParams, transfer_params::TransferParams,
    nonprofit_params::NonprofitParams,
    fiscal_labor_stabilizer_params::FiscalLaborStabilizerParams,
    last_metrics::Union{StepMetrics, Nothing}
)
    households = economy.households
    active_firms = ctx.active_firms
    private_firms = ctx.private_firms
    govt = economy.government
    gf = economy.govt_spending_flow
    govt_firms_cached = ctx.govt_firms
    nonprofit_firms_cached = ctx.nonprofit_firms
    religious_firms_cached = ctx.religious_firms
    _hh_sort_buf = ctx.hh_sort_buf

    # Reset supplemental fiscal channels at the start of each step so reconciliation
    # reflects only current-period additions outside Phase 9a channel allocation.
    gf.supplemental_contracts = 0.0
    gf.supplemental_ui_backstop = 0.0
    gf.supplemental_stimulus_spending = 0.0
    gf.supplemental_stimulus_tax_cuts = 0.0
    gf.supplemental_stimulus_transfers = 0.0
    gf.supplemental_stimulus_checks = 0.0
    gf.supplemental_ppp = 0.0
    gf.supplemental_firm_entry = 0.0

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

# Phase 4: derive state-contingent surtax rate before tax collection so added
# revenue is always matched by household/firm debits (stock-flow consistency).
debt_ratio_for_surtax = govt.debt / max(govt.potential_gdp * 12, 1.0)
debt_revenue_surtax_rate = _fiscal_debt_revenue_surtax_rate(
    fiscal_labor_stabilizer_params,
    current_unemployment,
    debt_ratio_for_surtax,
)
debt_stock_levy_rate = _fiscal_debt_stock_levy_rate(
    fiscal_labor_stabilizer_params,
    current_unemployment,
    debt_ratio_for_surtax,
)

# Collect income taxes
income_tax = 0.0
baseline_income_tax = 0.0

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
        base_tax = h.wage * govt.income_tax_rate
        tax = base_tax * (1.0 + debt_revenue_surtax_rate)
        actual_tax = debit_wealth!(h, tax)
        income_tax += actual_tax
        baseline_income_tax += actual_tax / max(1.0 + debt_revenue_surtax_rate, 1e-12)
        h.income -= actual_tax  # BUG 25: income is now post-tax (disposable)
    end
end

# NOTE: Investment income tax moved to Phase 16d (after all dividends distributed).
# Firm dividends (Phase 13b) and CommercialBank dividends (Phase 16) are the main
# sources — taxing here in Phase 9 would miss them entirely due to phase ordering.

# Collect corporate taxes from profitable firms (use last period's profit)
total_profits = sum((max(0.0, f.profit) for f in active_firms); init=0.0)
corporate_tax = total_profits * govt.corporate_tax_rate * (1.0 + debt_revenue_surtax_rate)
baseline_corporate_tax = total_profits * govt.corporate_tax_rate

# Deduct corporate taxes from firm cash
for f in active_firms
    if f.profit > 0
        tax = f.profit * govt.corporate_tax_rate * (1.0 + debt_revenue_surtax_rate)
        f.cash -= tax
    end
end

# Phase 4: debt-state stock levy applies a bounded temporary fiscal surcharge
# on private balance sheets when debt stress is prolonged.
# This debits private stocks (household wealth + private-firm cash) and credits
# government revenue through the standard tax-revenue channel.
debt_stock_levy_revenue = 0.0
if debt_stock_levy_rate > 0.0
    for h in households
        if h.wealth <= 0.0
            continue
        end
        levy = h.wealth * debt_stock_levy_rate
        debt_stock_levy_revenue += debit_wealth!(h, levy)
    end

    for f in private_firms
        if f.cash <= 0.0
            continue
        end
        levy = f.cash * debt_stock_levy_rate
        f.cash -= levy
        debt_stock_levy_revenue += levy
    end
end

govt.tax_revenue = income_tax + corporate_tax + debt_stock_levy_revenue
govt.monthly_debt_stabilizer_revenue =
    max(0.0, income_tax - baseline_income_tax) + max(0.0, corporate_tax - baseline_corporate_tax)
govt.monthly_debt_guardrail_spending_cut = 0.0
govt.monthly_debt_stock_levy_revenue = debt_stock_levy_revenue
govt.monthly_debt_surplus_target_spending_cut = 0.0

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

# Baseline debt ratio for fiscal-labor stabilizer and fiscal-space gating.
annual_potential_gdp = govt.potential_gdp * 12
debt_ratio = govt.debt / max(annual_potential_gdp, 1.0)

#==========================================================================
# Phase 9 (transfer programs): EITC, SNAP, Medicaid
# Applied AFTER tax collection, BEFORE consumption.
# These boost disposable income for eligible low-income households.
# Median wage is the reference point for all thresholds.
#
# Phase 6 scaffold: transfer-program generosity multiplier responds to labor
# slack and debt pressure while staying bounded/smoothed.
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

transfer_uplift_multiplier = _fiscal_labor_transfer_uplift_multiplier!(
    economy,
    fiscal_labor_stabilizer_params,
    current_unemployment,
    debt_ratio,
)

# Reset transfer tracking
govt.monthly_eitc_spending = 0.0
govt.monthly_snap_spending = 0.0
govt.monthly_medicaid_spending = 0.0

process_government_transfers!(
    households, govt, transfer_params,
    _median_wage_transfers, current_unemployment;
    transfer_uplift_multiplier = transfer_uplift_multiplier,
)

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

# ========== FISCAL SPACE DAMPENING ==========
# High-debt countries can't afford full counter-cyclical stimulus.
# Greece, Italy, etc. have less "fiscal space" than low-debt countries.
# Dampen only the counter-cyclical BONUS (amount above 1.0), not base spending.
annual_potential_gdp = govt.potential_gdp * 12
debt_ratio = govt.debt / max(annual_potential_gdp, 1.0)

if debt_ratio > govt.fiscal_space_threshold && spending_multiplier > 1.0
    fiscal_space = max(govt.fiscal_space_floor,
        1.0 - (debt_ratio - govt.fiscal_space_threshold) * govt.fiscal_space_rate)
    bonus = spending_multiplier - 1.0
    spending_multiplier = 1.0 + bonus * fiscal_space
end

# Max spending cap scales with MONTHLY potential GDP
# Allow up to 50% of monthly GDP during crisis
max_spending = govt.potential_gdp * govt.max_spending_gdp_share
govt.spending = min(base_spending * spending_multiplier, max_spending)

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

# Phase 4: explicit debt-state spending guardrail.
# This channel is orthogonal to transfer eligibility and activates only under
# debt stress, with bounded labor-relief taper during high unemployment.
debt_guardrail_cut_share = _fiscal_debt_primary_balance_cut_share(
    fiscal_labor_stabilizer_params,
    current_unemployment,
    debt_ratio,
)
if debt_guardrail_cut_share > 0.0 && govt.spending > 0.0
    spending_cut = govt.spending * debt_guardrail_cut_share
    govt.spending -= spending_cut
    govt.monthly_debt_guardrail_spending_cut = spending_cut
end

# Phase 4: debt-state primary-surplus target.
# Converts debt stress into an explicit annualized surplus target (as GDP share),
# then caps spending to meet that target against current-period tax revenue.
debt_surplus_target_share = _fiscal_debt_surplus_target_share(
    fiscal_labor_stabilizer_params,
    current_unemployment,
    debt_ratio,
)
if debt_surplus_target_share > 0.0 && govt.spending > 0.0
    required_monthly_surplus = annual_potential_gdp * debt_surplus_target_share / 12.0
    spending_ceiling = max(0.0, govt.tax_revenue - required_monthly_surplus)
    if govt.spending > spending_ceiling
        spending_cut = govt.spending - spending_ceiling
        govt.spending = spending_ceiling
        govt.monthly_debt_surplus_target_spending_cut = spending_cut
    end
end

#==============================================================================#
# AI Disruption: Government Spending Cap
#==============================================================================#
# During AI disruption, cap stimulus spending at COVID-level (default: 10% of GDP/year)
# This represents the political limit — politicians won't spend unlimited money.
# When annual stimulus hits the cap, the Keynesian demand spiral has no fiscal backstop.

ai_params = economy.ai_disruption
if ai_params !== nothing && ai_params.enabled && economy.step >= ai_params.start_step
    # Calculate annual GDP
    annual_gdp = annual_potential_gdp
    
    # Calculate the maximum allowed stimulus spending this year
    max_annual_stimulus = annual_gdp * govt.max_annual_stimulus_gdp_share
    
    # Track cumulative spending this year
    # Reset at start of each calendar year (every 12 steps)
    current_month = economy.step % 12
    if current_month == 1 || economy.step == 1  # New year starts
        govt.cumulative_stimulus_spent = 0.0
    end
    
    # Calculate how much additional spending would push us over cap
    # Only count STIMULUS spending (spending above baseline)
    baseline_spending = annual_gdp * govt.base_spending / 12  # Monthly baseline
    stimulus_this_month = max(0.0, govt.spending - baseline_spending)
    
    projected_annual_stimulus = govt.cumulative_stimulus_spent + stimulus_this_month * (12 - current_month + 1)
    
    if projected_annual_stimulus > max_annual_stimulus
        # Cap spending at baseline + remaining budget
        remaining_budget = max_annual_stimulus - govt.cumulative_stimulus_spent
        govt.spending = min(govt.spending, baseline_spending + max(0.0, remaining_budget))
    end
    
    # Track this month's stimulus spending
    govt.cumulative_stimulus_spent += stimulus_this_month
end

# Prevent debt from going negative (would be a surplus), floor at 0
# Note: debt CAN decrease if spending < revenue

#==========================================================================
# Phase 9a: GOVERNMENT SPENDING FLOW ALLOCATION
# Split government spending into channels, then fund non-private establishments
# by operating need + reserve target instead of fixed unconditional payouts.
# Any unused direct-payroll/grant budget follows hybrid handling:
# - hold a small stabilization share (fiscal buffer),
# - reallocate the rest to contracts/transfers.
==========================================================================#

sp = params.sector_params
overhead_rate = max(0.0, nonprofit_params.overhead_multiplier - 1.0)

# Total spending available for allocation
total_govt_spend = govt.spending

# Channel allocation
gf.total = total_govt_spend
gf.direct_payroll = total_govt_spend * sp.govt_direct_payroll_share
gf.grants = total_govt_spend * sp.govt_grants_share
gf.contracts = total_govt_spend * sp.govt_contracts_share
gf.transfers = total_govt_spend * sp.govt_transfers_share
_rebalance_transfer_flow!(gf, transfer_uplift_multiplier)

# --- Direct payroll: fund government establishments by gap to required cash ---
direct_payroll_budget = gf.direct_payroll
govt_gaps, govt_gap_total = compute_funding_gaps(
    govt_firms_cached,
    sp.govt_reserve_target_months,
    overhead_rate
)
direct_payroll_used = distribute_funding_by_gap!(
    govt_firms_cached,
    govt_gaps,
    govt_gap_total,
    direct_payroll_budget;
    track_revenue = true
)
unused_direct_payroll = max(0.0, direct_payroll_budget - direct_payroll_used)
gf.direct_payroll = direct_payroll_used

# --- Nonprofit / Religious own-source funding capped by operating need ---
nonprofit_firms_9a = nonprofit_firms_cached
religious_firms_9a = religious_firms_cached

# PERFORMANCE: Replaced filter(h -> h.employed, households) with inline checks.
# Avoids allocating a ~20K employed_hh array every step.
_any_employed = n_employed > 0

# Nonprofit donations (cap aggregate inflow at remaining funding gap)
nonprofit_gaps, nonprofit_gap_total = compute_funding_gaps(
    nonprofit_firms_9a,
    sp.nonprofit_reserve_target_months,
    overhead_rate
)
if _any_employed && !isempty(nonprofit_firms_9a) && nonprofit_gap_total > 0
    donation_intent_total = 0.0
    for h in households
        if !h.employed; continue; end
        donation_intent = h.income * nonprofit_params.donation_rate
        donation_intent = min(donation_intent, h.wealth * nonprofit_params.donation_safety_cap)
        donation_intent_total += max(0.0, donation_intent)
    end

    if donation_intent_total > 0
        donation_scale = min(1.0, nonprofit_gap_total / donation_intent_total)
        donation_collected = 0.0
        for h in households
            if !h.employed; continue; end
            donation_intent = h.income * nonprofit_params.donation_rate
            donation_intent = min(donation_intent, h.wealth * nonprofit_params.donation_safety_cap)
            donation = max(0.0, donation_intent * donation_scale)
            actual_donation = debit_wealth!(h, donation)
            h.income -= actual_donation
            donation_collected += actual_donation
        end

        distribute_funding_by_gap!(
            nonprofit_firms_9a,
            nonprofit_gaps,
            nonprofit_gap_total,
            donation_collected;
            track_revenue = true
        )
    end
end

# Nonprofit service fees (cap by remaining funding gap)
nonprofit_gaps, nonprofit_gap_total = compute_funding_gaps(
    nonprofit_firms_9a,
    sp.nonprofit_reserve_target_months,
    overhead_rate
)
if _any_employed && !isempty(nonprofit_firms_9a) && nonprofit_gap_total > 0
    desired_fee_total = 0.0
    for f in nonprofit_firms_9a
        operating_cost = length(f.employees) * f.wage_offer * nonprofit_params.overhead_multiplier
        desired_fee_total += operating_cost * nonprofit_params.fee_coverage_rate
    end

    if desired_fee_total > 0
        fee_target_total = min(desired_fee_total, nonprofit_gap_total)
        total_employed_income = 0.0
        for h in households
            if h.employed
                total_employed_income += h.income
            end
        end
        total_employed_income = max(total_employed_income, 1.0)

        fee_collected = 0.0
        for h in households
            if h.employed
                fee_share = h.income / total_employed_income
                fee_payment = fee_target_total * fee_share
                actual_fee = debit_wealth!(h, fee_payment)
                h.income -= actual_fee
                fee_collected += actual_fee
            end
        end

        distribute_funding_by_gap!(
            nonprofit_firms_9a,
            nonprofit_gaps,
            nonprofit_gap_total,
            fee_collected;
            track_revenue = true
        )
    end
end

# Nonprofit grants: only fill the residual gap after own-source funding.
nonprofit_gaps, nonprofit_gap_total = compute_funding_gaps(
    nonprofit_firms_9a,
    sp.nonprofit_reserve_target_months,
    overhead_rate
)
grants_budget = gf.grants
grants_used = distribute_funding_by_gap!(
    nonprofit_firms_9a,
    nonprofit_gaps,
    nonprofit_gap_total,
    grants_budget;
    track_revenue = true
)
unused_grants = max(0.0, grants_budget - grants_used)
gf.grants = grants_used

# Religious donations: cap inflow at remaining funding gap.
religious_gaps, religious_gap_total = compute_funding_gaps(
    religious_firms_9a,
    sp.religious_reserve_target_months,
    overhead_rate
)
if _any_employed && !isempty(religious_firms_9a) && religious_gap_total > 0
    tithe_intent_total = 0.0
    for h in households
        if !h.employed; continue; end
        if h.id % 5 <= 1  # ~40% of households (0 and 1 out of 0-4)
            tithe_intent = h.income * nonprofit_params.tithe_rate
            tithe_intent = min(tithe_intent, h.wealth * nonprofit_params.donation_safety_cap)
            tithe_intent_total += max(0.0, tithe_intent)
        end
    end

    if tithe_intent_total > 0
        tithe_scale = min(1.0, religious_gap_total / tithe_intent_total)
        tithe_collected = 0.0
        for h in households
            if !h.employed; continue; end
            if h.id % 5 <= 1
                tithe_intent = h.income * nonprofit_params.tithe_rate
                tithe_intent = min(tithe_intent, h.wealth * nonprofit_params.donation_safety_cap)
                tithe = max(0.0, tithe_intent * tithe_scale)
                actual_tithe = debit_wealth!(h, tithe)
                h.income -= actual_tithe
                tithe_collected += actual_tithe
            end
        end

        distribute_funding_by_gap!(
            religious_firms_9a,
            religious_gaps,
            religious_gap_total,
            tithe_collected;
            track_revenue = true
        )
    end
end

# Hybrid handling for unused direct-payroll/grants budgets.
unused_nonprivate_budget = unused_direct_payroll + unused_grants
if unused_nonprivate_budget > 0
    hold_share = clamp(sp.govt_excess_stabilization_hold_share, 0.0, 1.0)
    stabilization_holdback = unused_nonprivate_budget * hold_share
    reallocate_pool = unused_nonprivate_budget - stabilization_holdback

    # Reallocate excess to contracts/transfers using configured channel proportions.
    ct_share_total = sp.govt_contracts_share + sp.govt_transfers_share
    if reallocate_pool > 0 && ct_share_total > 0
        gf.contracts += reallocate_pool * (sp.govt_contracts_share / ct_share_total)
        gf.transfers += reallocate_pool * (sp.govt_transfers_share / ct_share_total)
    else
        stabilization_holdback += reallocate_pool
    end

    # Holdback reduces current-period fiscal spending.
    govt.spending = max(0.0, govt.spending - stabilization_holdback)
end

# Reconcile flow totals after needs-based allocation + hybrid rebalance.
gf.total = gf.direct_payroll + gf.grants + gf.contracts + gf.transfers
govt.spending = gf.total

# --- Transfers: Direct to households ---
# Social Security analog, supplemental income, etc.
# Distribute to unemployed + bottom wealth share (progressive targeting)
copyto!(_hh_sort_buf, households)
sort!(_hh_sort_buf, by=h->h.wealth)
n_recipients = max(1, round(Int, length(households) * nonprofit_params.transfer_bottom_pct))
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

# Pay non-private operating overhead as actual purchases from the tradable sector.
# This creates realistic money circulation instead of silent reserve accumulation.
nonprivate_overhead_spending = 0.0
for f in govt_firms_cached
    wage_bill = length(f.employees) * f.wage_offer
    overhead_due = wage_bill * overhead_rate
    overhead_paid = min(max(f.cash, 0.0), overhead_due)
    f.cash -= overhead_paid
    nonprivate_overhead_spending += overhead_paid
end
for f in nonprofit_firms_cached
    wage_bill = length(f.employees) * f.wage_offer
    overhead_due = wage_bill * overhead_rate
    overhead_paid = min(max(f.cash, 0.0), overhead_due)
    f.cash -= overhead_paid
    nonprivate_overhead_spending += overhead_paid
end
for f in religious_firms_cached
    wage_bill = length(f.employees) * f.wage_offer
    overhead_due = wage_bill * overhead_rate
    overhead_paid = min(max(f.cash, 0.0), overhead_due)
    f.cash -= overhead_paid
    nonprivate_overhead_spending += overhead_paid
end

ctx.nonprivate_overhead_spending = nonprivate_overhead_spending


    # Store cross-phase values for housing_and_goods_phase!
    ctx.n_employed = n_employed
    ctx.total_wages_paid = total_wages_paid
    ctx.current_unemployment = current_unemployment
end

#==============================================================================#
# Phase 5: Housing and Goods Phase (Phases 9b-12)
#==============================================================================#

"""
    housing_and_goods_phase!(economy, ctx, ...)

Phase 9b-12: Housing, market clearing, inventory management.
- Housing rent collection and landlord profits
- Housing market update (prices, mortgages, foreclosures, home purchases)
- Goods market clearing (household demand + investment + government contracts)
- Inventory management and depreciation

Reads `ctx.total_investment`, `ctx.n_employed`, `ctx.total_wages_paid`, `ctx.current_unemployment`.
"""
function housing_and_goods_phase!(
    economy::Economy, ctx::StepContext,
    housing_market_params::HousingMarketParams, foreclosure_params::ForeclosureParams,
    market_params::MarketParams, inventory_params::InventoryParams,
    sector_params::SectorParams, rng::AbstractRNG
)
    households = economy.households
    active_firms = ctx.active_firms
    private_firms = ctx.private_firms
    contractor_firms_cached = ctx.contractor_firms
    cbank = economy.commercial_bank
    govt = economy.government
    gf = economy.govt_spending_flow
    fund = economy.unemployment_fund
    total_investment = ctx.total_investment
    n_employed = ctx.n_employed
    total_wages_paid = ctx.total_wages_paid
    current_unemployment = ctx.current_unemployment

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
housing_market = economy.housing_market

# Calculate average wage for rent adjustment
avg_wage_for_rent = total_wages_paid / max(n_employed, 1)

# Get AI disruption params
ai_params = economy.ai_disruption

# Collect rent from all households (with rent tiers and eviction)
total_rent = collect_rent!(housing, households, avg_wage_for_rent; ai_disruption=ai_params)

# Distribute landlord profits to wealthy households
distribute_landlord_profits!(housing, households)

# === HOUSING CASCADE: INSTITUTIONAL RENTAL INCOME ===
# Distribute institutional rental income to Q5 households
if ai_params !== nothing && ai_params.enabled
    distribute_institutional_rental_income!(housing_market, households, ai_params)
end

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

# === HOUSING CASCADE: AI-TRIGGERED HOUSING CRASH ===
# When AI unemployment exceeds threshold, deterministically trigger housing crash
if ai_params !== nothing && ai_params.enabled
    check_and_trigger_ai_crash(housing_market, current_unemployment, ai_params)
end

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
                
                # === HOUSING CASCADE: INSTITUTIONAL HOME BUYING ===
                # After foreclosure, homes may be bought by institutional investors
                if ai_params !== nothing && ai_params.enabled
                    if rand(rng) < ai_params.institutional_buy_rate
                        # Institution buys at distressed discount
                        distressed_price = pre_foreclosure_home_value * (housing_market.price_index / 100.0) * ai_params.distressed_discount
                        housing_market.institutional_units += 1
                        # Track institutional rental income (will be distributed later)
                        housing_market.institutional_rental_income += distressed_price * ai_params.institutional_rent_premium / 12
                    end
                end
                
                # === HOUSING CASCADE: FORECLOSURE TRANSITION SHOCK ===
                # Foreclosed households face consumption shock
                if ai_params !== nothing && ai_params.enabled
                    h.recently_foreclosed = true
                    h.foreclosure_shock_months = ai_params.foreclosure_consumption_shock_months
                end
            end
        end
    end
end

# === HOUSING CASCADE: UPDATE HOUSEHOLD STATES ===
for h in households
    # Decrement credit lockout from eviction
    if h.eviction_credit_lockout > 0
        h.eviction_credit_lockout -= 1
    end
    
    # Decrement foreclosure shock months
    if h.foreclosure_shock_months > 0
        h.foreclosure_shock_months -= 1
        if h.foreclosure_shock_months == 0
            h.recently_foreclosed = false
        end
    end
    
    # === HOUSING CASCADE: RENT TIER DOWNGRADE ===
    # Unemployed workers downgrade rent tier after X months
    if !h.employed && h.home_value <= 0 && ai_params !== nothing && ai_params.enabled
        # Only renters are affected (homeowners have mortgage, not rent)
        if h.months_unemployed >= ai_params.rent_downgrade_months
            if h.rent_tier == :premium
                h.rent_tier = :standard
            elseif h.rent_tier == :standard
                h.rent_tier = :budget
            end
            # Don't go below budget
        end
    end
end

# --- 4. Renter home purchases (BUG-002 fix) ---
# Without this, homeownership can only decrease via foreclosures.
# Each month, a fraction of eligible renters buy homes.
# Pass ai_disruption for credit lockout check
process_home_purchases!(
    households,
    housing_market,
    housing_market_params,
    economy.banking_sector,
    current_unemployment,
    rng;
    ai_disruption=ai_params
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
# Pass ai_disruption for enhanced wealth effect during AI disruption
housing_wealth_effect = calculate_housing_wealth_effect(
    households,
    housing_market,
    housing_market_params;
    ai_disruption=ai_params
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
goods_market_diag = clear_goods_market!(
    private_firms,
    households,
    market_params;
    unemployment_benefit_rate = fund.benefit_rate,
    housing_wealth_effect = housing_wealth_effect,
    baseline_avg_price = economy.baseline_avg_price,
    base_wage = avg_wage_for_rent > 0.0 ? avg_wage_for_rent : 2075.0,
    ai_disruption = economy.ai_disruption
)

# Phase 5: expose goods-market closure and demand-pressure diagnostics for
# transmission debugging and anchor-gate traceability.
economy.goods_intended_demand_money = goods_market_diag.intended_demand_money
economy.goods_realized_household_payments = goods_market_diag.realized_household_payments
economy.goods_unfunded_consumption_gap = goods_market_diag.unfunded_consumption_gap
economy.goods_private_revenue_before_closure = goods_market_diag.private_revenue_before_closure
economy.goods_private_revenue_after_closure = goods_market_diag.private_revenue_after_closure
economy.goods_payment_revenue_gap_before = goods_market_diag.payment_revenue_gap_before
economy.goods_payment_revenue_gap_after = goods_market_diag.payment_revenue_gap_after
economy.goods_intended_demand_pressure = goods_market_diag.intended_demand_pressure
economy.goods_realized_demand_pressure = goods_market_diag.realized_demand_pressure
economy.goods_realized_household_units = goods_market_diag.realized_household_units
economy.goods_private_supply_units = goods_market_diag.total_supply_units

# Phase 5: Track post-clearing channels explicitly so non-retail demand routes
# into the same pressure diagnostics without double-depleting inventory.
investment_channel_units = 0.0
investment_channel_money = 0.0
contract_channel_units = 0.0
contract_channel_money = 0.0
maintenance_channel_units = 0.0
maintenance_channel_money = 0.0
overhead_channel_units = 0.0
overhead_channel_money = 0.0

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
        investment_channel_units += units_demanded
        investment_channel_money += inv_spending_on_firm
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
    if unemp_rate_for_contracts > sector_params.contract_stimulus_threshold
        contract_multiplier = 1.0 + (unemp_rate_for_contracts - sector_params.contract_stimulus_threshold) * 2.0
        contract_multiplier = min(contract_multiplier, sector_params.contract_stimulus_cap)
    end
    adjusted_contracts = gf.contracts * contract_multiplier
    
    # Extra stimulus spending adds to government deficit
    if contract_multiplier > 1.0
        stimulus_extra = adjusted_contracts - gf.contracts
        govt.spending += stimulus_extra
        gf.supplemental_contracts += stimulus_extra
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
    
    contract_transfer_pool = 0.0
    for f in contractor_firms
        initial_share = max(f.initial_employees, 1) / total_contractor_initial
        target_contract_revenue = adjusted_contracts * initial_share
        
        # Smooth adjustment: weighted blend of previous and new target
        if f.prev_contract_revenue > 0
            actual_contract_revenue = f.prev_contract_revenue * sector_params.contract_smoothing_weight + target_contract_revenue * (1.0 - sector_params.contract_smoothing_weight)
        else
            actual_contract_revenue = target_contract_revenue  # First period: no smoothing
        end
        
        # Store for next period
        f.prev_contract_revenue = actual_contract_revenue
        
        # === Phase 5: Contract revenue cap ===
        # Cap contract revenue per firm at N× average private firm revenue.
        # Prevents contracts from making contractor firms unrealistically large
        # relative to comparable private firms.
        # PERFORMANCE: Use pre-computed avg private firm revenue (hoisted outside loop)
        avg_priv_rev = _avg_priv_rev_cached
        if avg_priv_rev > 0
            max_contract_rev = avg_priv_rev * sector_params.contract_revenue_cap
            if actual_contract_revenue > max_contract_rev
                excess = actual_contract_revenue - max_contract_rev
                actual_contract_revenue = max_contract_rev
                contract_transfer_pool += excess
            end
        end
        
        units_demanded = actual_contract_revenue / max(f.price, 0.01)
        f.sales += units_demanded
        f.revenue += actual_contract_revenue
        contract_channel_units += units_demanded
        contract_channel_money += actual_contract_revenue
        # Contracts are produced to order, not from inventory
    end

    # Contract-cap excess is reclassified to transfers inside the same fiscal envelope.
    if contract_transfer_pool > 0
        transfer_recipients = 0
        for h in households
            if !h.employed || h.wealth_quintile <= 2
                transfer_recipients += 1
            end
        end

        if transfer_recipients > 0
            transfer_each = contract_transfer_pool / transfer_recipients
            for h in households
                if !h.employed || h.wealth_quintile <= 2
                    h.income += transfer_each
                    h.wealth += transfer_each
                end
            end
            # Reclassify channels to keep the core envelope conserved.
            gf.contracts = max(0.0, gf.contracts - contract_transfer_pool)
            gf.transfers += contract_transfer_pool
        else
            transfer_each = contract_transfer_pool / max(length(households), 1)
            for h in households
                h.income += transfer_each
                h.wealth += transfer_each
            end
            gf.contracts = max(0.0, gf.contracts - contract_transfer_pool)
            gf.transfers += contract_transfer_pool
        end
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
        maintenance_channel_units += units_demanded
        maintenance_channel_money += maint_on_firm
        # NOTE: inventory NOT depleted (services, not physical goods)
    end
end

# ========== NON-PRIVATE OVERHEAD SPENDING (Demand Recirculation) ==========
# Government/nonprofit/religious overhead paid in fiscal_phase! should purchase
# private-sector goods/services (office supplies, utilities, maintenance, etc.).
# Route this cash outflow back into private-sector revenue here.
nonprivate_overhead_spending = ctx.nonprivate_overhead_spending
if nonprivate_overhead_spending > 0 && !isempty(private_firms)
    total_capacity = sum(length(f.employees) * f.productivity for f in private_firms; init=1.0)

    for f in private_firms
        firm_capacity = length(f.employees) * f.productivity
        firm_share = firm_capacity / total_capacity
        overhead_on_firm = nonprivate_overhead_spending * firm_share

        units_demanded = overhead_on_firm / max(f.price, 0.01)
        # Service-style procurement: no retail inventory depletion.
        f.sales += units_demanded
        f.revenue += overhead_on_firm
        overhead_channel_units += units_demanded
        overhead_channel_money += overhead_on_firm
    end
end

# Phase 5: Unified effective-demand pressure combines settled household goods
# demand with post-clearing to-order/service channels.
postclearing_demand_units = investment_channel_units + contract_channel_units + maintenance_channel_units + overhead_channel_units
postclearing_demand_money = investment_channel_money + contract_channel_money + maintenance_channel_money + overhead_channel_money
effective_demand_units = goods_market_diag.realized_household_units + postclearing_demand_units
effective_supply_units = max(goods_market_diag.total_supply_units, 1e-9)

economy.goods_postclearing_investment_units = investment_channel_units
economy.goods_postclearing_investment_money = investment_channel_money
economy.goods_postclearing_contract_units = contract_channel_units
economy.goods_postclearing_contract_money = contract_channel_money
economy.goods_postclearing_housing_maintenance_units = maintenance_channel_units
economy.goods_postclearing_housing_maintenance_money = maintenance_channel_money
economy.goods_postclearing_overhead_units = overhead_channel_units
economy.goods_postclearing_overhead_money = overhead_channel_money
economy.goods_postclearing_demand_units = postclearing_demand_units
economy.goods_postclearing_demand_money = postclearing_demand_money
economy.goods_effective_demand_units = effective_demand_units
economy.goods_effective_demand_pressure = effective_demand_units / effective_supply_units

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
inventory_demand_pressure = economy.goods_effective_demand_pressure > 0 ? economy.goods_effective_demand_pressure : 1.0
update_all_production_targets!(
    private_firms,
    inventory_params;
    demand_pressure=inventory_demand_pressure
)

# Apply depreciation (private firms only — others have no inventory)
apply_inventory_depreciation!(private_firms, inventory_params)


end

#==============================================================================#
# Phase 6: Profit and Investment Phase (Phases 13-14)
#==============================================================================#

"""
    profit_and_investment_phase!(economy, ctx, ...)

Phase 13-14: Profit calculation, debt service, dividends, stock market, household investment,
credit cycle, firm dynamics.
- Profit calculation (including depreciation)
- Debt service and insolvency tracking
- Dividend distribution to shareholders
- Stock market update (P/E, bubbles, crashes)
- Household investment (share purchases)
- Credit cycle update (procyclical lending)
- Firm dynamics (bankruptcy, entry)

Refreshes firm caches in ctx after firm dynamics.
"""
function profit_and_investment_phase!(
    economy::Economy, ctx::StepContext,
    investment_params::InvestmentParams, stock_market_params::StockMarketParams,
    firm_debt_params::FirmDebtParams, firm_dynamics_params::FirmDynamicsParams,
    banking_params::BankingParams, labor_force_params::LaborForceParams,
    params::EconomyParams,
    rng::AbstractRNG
)
    households = economy.households
    firms = economy.firms
    active_firms = ctx.active_firms
    private_firms = ctx.private_firms
    cbank = economy.commercial_bank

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
        if firm.months_insolvent > firm_dynamics_params.insolvency_recovery_threshold
            firm.months_insolvent = max(0, firm.months_insolvent - firm_dynamics_params.insolvency_recovery_rate)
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
    # Phase 6: allow working-capital amortization to differ from investment debt
    # so short-horizon churn does not force identical destruction dynamics.
    wc_principal_rate = clamp(
        firm_debt_params.principal_repayment_rate * firm_debt_params.working_capital_principal_repayment_multiplier,
        0.0,
        1.0,
    )
    principal_payment = wc_debt * wc_principal_rate
    
    debt_service = interest_payment + principal_payment
    firm.debt_service_due = debt_service
    
    # Track current-period interest obligation for diagnostics.
    firm.interest_due = interest_payment

    # Attempt to pay debt service from cash
    if firm.cash >= debt_service
        # Firm can fully service debt
        firm.cash -= debt_service
        total_debt_service_paid += debt_service
        
        # Pay down working capital principal only
        firm.loan_balance = max(0.0, firm.loan_balance - principal_payment)
        receive_segmented_loan_payment!(cbank, principal_payment, interest_payment, :working_capital)
        
        # Recover from distress (slowly)
        firm.months_debt_distress = max(0, firm.months_debt_distress - 1)
    else
        # Firm cannot fully service debt — enter/continue distress
        firms_in_distress += 1
        
        # Pay what we can (partial payment, keep some for minimal operations)
        partial_payment = max(0.0, firm.cash * firm_debt_params.distress_cash_retention)
        firm.cash -= partial_payment
        total_debt_service_paid += partial_payment

        # Prioritize interest, then principal, for partial debt service.
        interest_paid = min(partial_payment, interest_payment)
        principal_paid = min(principal_payment, max(0.0, partial_payment - interest_paid))
        firm.loan_balance = max(0.0, firm.loan_balance - principal_paid)
        receive_segmented_loan_payment!(cbank, principal_paid, interest_paid, :working_capital)
        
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
    rng;
    sim_step = economy.step
)

# Phase 9: Update unrealized gains based on share holdings
# This replaces the old scale_investment_wealth! which just scaled existing wealth.
# Now we track actual share ownership, so unrealized_gain = shares × price - cost_basis.
# Long-term investors who bought when index was low are still up even after crashes.
# Recent buyers at inflated prices can have negative unrealized gains.
update_unrealized_gains!(households, stock_market)

# Track total dividends for metrics
stock_market.total_dividends_paid = total_dividends

# NOTE: Wealth effect is already applied through investment_wealth changes,
# which affect consumption in the goods market (calculate_demand).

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
    labor_params = labor_force_params,
    firm_default_recovery_rate = banking_params.firm_default_recovery_rate,
    rng = rng
)

# Track post-Phase-9a emergency fiscal outlays from firm entry support so that
# channel reconciliation can distinguish baseline allocation vs supplemental adds.
gf = economy.govt_spending_flow
gf.supplemental_firm_entry += firm_dynamics_results.emergency_spending


    # Refresh active_firms after dynamics (some may have exited)
    # PERFORMANCE: Must re-filter since firm dynamics changes is_active status
    refresh_firm_caches!(ctx, economy.firms)
end

#==============================================================================#
# Phase 7: Stabilizer and Accounting Phase (Phases 15-17)
#==============================================================================#

"""
    stabilizer_and_accounting_phase!(economy, ctx, ...) -> StepMetrics

Phase 15-17: Stabilizers, non-private labor management, bank accounting, Fed update, data collection.
- Unemployment insurance (duration-limited + enhanced)
- Discretionary fiscal stimulus
- PPP-style firm support
- Government/nonprofit/religious establishment labor management
- Commercial bank accounting and health management
- Federal Reserve policy update (rate, QE, bailouts)
- Investment income tax
- Data collection and metrics

Returns StepMetrics for this step.
"""
function stabilizer_and_accounting_phase!(
    economy::Economy, ctx::StepContext,
    stimulus_params::StimulusParams, wage_params::WageParams,
    fed_params::FedParams, qe_params::QEParams,
    bailout_params::BailoutParams, foreclosure_params::ForeclosureParams,
    housing_market_params::HousingMarketParams, labor_force_params::LaborForceParams,
    params::EconomyParams,
    last_metrics::Union{StepMetrics, Nothing}, rng::AbstractRNG
)
    households = economy.households
    firms = economy.firms
    active_firms = ctx.active_firms
    private_firms = ctx.private_firms
    cbank = economy.commercial_bank
    bank = economy.bank
    fund = economy.unemployment_fund
    govt = economy.government
    gf = economy.govt_spending_flow
    govt_firms_cached = ctx.govt_firms
    nonprofit_firms_cached = ctx.nonprofit_firms
    religious_firms_cached = ctx.religious_firms
    _hh_sort_buf = ctx.hh_sort_buf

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
        actual_ui_tax = debit_wealth!(h, ui_tax)
        h.income -= actual_ui_tax
    end
end

# === Phase 12a: Unemployment Insurance (Duration-Limited) ===
# Pay benefits to unemployed based on prior wage and weeks claimed
# PERFORMANCE: Iterate households directly instead of filter() (avoids allocation)
ui_stabilizer_multiplier = _current_fiscal_labor_multiplier(economy)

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
        base_ui_benefit *= ui_stabilizer_multiplier
    else
        # Fallback to legacy fund.benefit_rate
        base_ui_benefit = avg_wage * fund.benefit_rate
        base_ui_benefit *= ui_stabilizer_multiplier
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
        enhanced_ui_benefit *= ui_stabilizer_multiplier
        if enhanced_ui_benefit > 0
            n_receiving_enhanced_ui += 1
        end
    end
    
    # Total UI benefit for this household
    total_benefit = base_ui_benefit + enhanced_ui_benefit
    
    if total_benefit > 0
        h.income += total_benefit
        h.wealth += total_benefit
        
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
    economy.govt_spending_flow.supplemental_ui_backstop += govt_ui_transfer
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
        economy.govt_spending_flow.supplemental_stimulus_spending += stimulus_disbursement.spending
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
    economy.govt_spending_flow.supplemental_stimulus_tax_cuts += stimulus_disbursement.tax_cuts
    economy.govt_spending_flow.supplemental_stimulus_transfers += stimulus_disbursement.transfers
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
    economy.govt_spending_flow.supplemental_stimulus_checks += stimulus_state.total_stimulus_checks_paid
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
                economy.govt_spending_flow.supplemental_ppp += grant_amount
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
#
# Phase 3: Government/nonprofit/religious layoffs happen after the main labor
# transition phase. Add the same bounded U3/LFPR feasibility routing here so
# post-transition displacement does not reintroduce hard-fail labor states.
_n_households_lf = max(length(households), 1)
_n_employed_status_15 = count(h -> h.labor_status == :employed, households)
_n_unemployed_status_15 = count(h -> h.labor_status == :unemployed, households)
_labor_force_15 = _n_employed_status_15 + _n_unemployed_status_15
_u3_15 = _labor_force_15 > 0 ? (_n_unemployed_status_15 / _labor_force_15) : 0.0
_lfpr_15 = _labor_force_15 / _n_households_lf
_u3_gap_15 = max(0.0, _u3_15 - labor_force_params.feasible_u3_ceiling)
_caregiver_unemployment_risk_15 = 1.0 / (1.0 + labor_force_params.feasibility_feedback_gain * _u3_gap_15)^2
_lfpr_headroom_15 = max(0.0, _lfpr_15 - labor_force_params.feasible_lfpr_floor_emergency)
_lfpr_headroom_scale_15 = clamp(_lfpr_headroom_15 / 0.05, 0.0, 1.0)
_u3_hard_pressure_15 = clamp(
    _u3_gap_15 / max(0.35 - labor_force_params.feasible_u3_ceiling, 1.0e-9),
    0.0,
    1.0,
)
_lfpr_floor_safety_15 = clamp(
    (_lfpr_15 - labor_force_params.feasible_lfpr_floor_emergency) / 0.03,
    0.0,
    1.0,
)
_layoff_preservation_15 = (1.0 - _u3_hard_pressure_15 * (1.0 - _lfpr_floor_safety_15))^3
_displacement_to_discouraged_prob_15 = clamp(
    (1.0 - _caregiver_unemployment_risk_15) * _lfpr_headroom_scale_15,
    0.0,
    0.95,
)
_route_discouraged_15(worker_id::Int, p::Float64) = begin
    p <= 0.0 && return false
    p >= 1.0 && return true
    bucket = mod(worker_id * 7919 + 104729, 10_000) / 10_000
    return bucket < p
end
_set_displaced_status_15!(h::Household) = begin
    if h.labor_status == :caregiver
        if _route_discouraged_15(h.id, _displacement_to_discouraged_prob_15)
            h.labor_status = :discouraged
        else
            h.labor_status = _route_discouraged_15(h.id + 17, 1.0 - _caregiver_unemployment_risk_15) ? :discouraged : :unemployed
        end
    else
        h.labor_status = _route_discouraged_15(h.id, _displacement_to_discouraged_prob_15) ? :discouraged : :unemployed
    end
end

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
            # Phase 3: Use expected layoffs with stochastic rounding so emergency
            # U3/LFPR preservation can reduce this path to zero when needed.
            expected_fire = length(f.employees) * shortfall_ratio * sp_15b.government_firing_speed * 0.1
            expected_fire *= _layoff_preservation_15
            n_to_fire = floor(Int, expected_fire)
            if rand(rng) < (expected_fire - n_to_fire)
                n_to_fire += 1
            end
            n_to_fire <= 0 && continue
            for i in 1:min(n_to_fire, length(f.employees))
                emp_id = pop!(f.employees)
                h = households[emp_id]
                h.employed = false
                _set_displaced_status_15!(h)  # Phase 3: bounded U3/LFPR routing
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
            expected_fire = length(f.employees) * shortfall_ratio * sp_15c.nonprofit_firing_speed * 0.05
            expected_fire *= _layoff_preservation_15
            n_to_fire = floor(Int, expected_fire)
            if rand(rng) < (expected_fire - n_to_fire)
                n_to_fire += 1
            end
            n_to_fire <= 0 && continue
            for i in 1:min(n_to_fire, length(f.employees) - 1)  # Keep at least 1
                emp_id = pop!(f.employees)
                if 1 <= emp_id <= length(households)
                    h = households[emp_id]
                    h.employed = false
                    _set_displaced_status_15!(h)  # Phase 3: bounded U3/LFPR routing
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
            if rand(rng) < _layoff_preservation_15
                emp_id = pop!(f.employees)
                if 1 <= emp_id <= length(households)
                    h = households[emp_id]
                    h.employed = false
                    _set_displaced_status_15!(h)  # Phase 3: bounded U3/LFPR routing
                    h.employer_id = nothing
                    h.wage = 0.0
                    h.months_unemployed = 0
                end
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

# Phase 6: Reconcile segmented working-capital/investment stocks to the
# aggregate commercial-bank loan book before end-of-step bank management.
reconcile_credit_segments!(cbank, active_firms)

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
banking_target_ratio = economy.banking_sector.params.target_capital_ratio
target_capital = max(cbank.loans_outstanding * banking_target_ratio, 3000.0)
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

# Reconcile bank balance-sheet identities after all late-phase Fed/crisis mutations.
# Several paths above adjust equity directly (mark-to-market losses, bailouts,
# REO liquidation). Liabilities are modeled as the residual, so we must refresh
# each bank to enforce: assets = liabilities + equity before invariants/metrics.
for bank in economy.banking_sector.banks
    update_bank_balance_sheet!(bank, economy.banking_sector.params)
end
update_banking_aggregates!(economy.banking_sector)

#==========================================================================
# Phase 16d: INVESTMENT INCOME TAX
# Tax dividends and investment income AFTER all sources have been distributed:
# - Firm dividends (Phase 13b)
# - Banking sector dividends (Phase 10)
# - CommercialBank dividends (Phase 16)
# Previously in Phase 9, this missed 90%+ of investment income due to ordering.
==========================================================================#
# Time-varying investment tax: use historical capital gains schedule
investment_tax_rate = get_investment_tax_rate(economy.step)
investment_tax = 0.0
for h in households
    if h.investment_income > 0
        tax = h.investment_income * investment_tax_rate
        actual_tax = debit_wealth!(h, tax)
        h.income -= actual_tax
        investment_tax += actual_tax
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
