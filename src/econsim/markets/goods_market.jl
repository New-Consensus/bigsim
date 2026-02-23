# Goods Market Clearing for economic simulation
# Implements explicit market clearing with rationing mechanism

"""
    calculate_desired_consumption(h::Household, avg_wage::Float64,
                                   benefit_rate::Float64;
                                   market_params::MarketParams = MarketParams(),
                                   housing_wealth_effect::Float64 = 0.0,
                                   ai_disruption = nothing) -> Float64

Calculate how much a household wants to consume this period.

# Logic
- Employed: Spend mpc * wage_income + mpc_investment * investment_income + wealth draw
- Unemployed: Consumption smoothing - try to maintain ~80% of previous consumption level
  using benefits + savings draws

# Phase 5: Investment income has LOWER MPC than wage income.
# Research shows wealthy households (who receive most dividends) save more of it.
# MPC on dividends ~0.30-0.50 vs MPC on wages ~0.55-0.95.

# Housing Cascade: Additional Penalties
- Underwater homeowners (LTV > 1.0) face additional consumption penalty
- Recently foreclosed households face transition shock penalty
- Credit lockout from eviction prevents home purchases

# Returns
Desired consumption in monetary units.
"""
function calculate_desired_consumption(
    h::Household,
    avg_wage::Float64,
    benefit_rate::Float64;
    market_params::MarketParams = MarketParams(),
    housing_wealth_effect::Float64 = 0.0,
    ai_disruption = nothing
)
    # Consumption floor: all households have minimum subsistence needs (food, utilities,
    # basic necessities). This prevents the demand collapse cascade where unemployment →
    # zero consumption → less revenue → more layoffs → more unemployment.
    # In reality, even destitute households consume via food stamps, charity, family support,
    # credit cards, and informal economy.
    consumption_floor = avg_wage * market_params.consumption_floor_pct

    # AI-displaced workers get a lower consumption floor — they know their jobs are
    # permanently gone and cut spending more aggressively than regular unemployed
    if h.ai_displaced && ai_disruption !== nothing
        consumption_floor = avg_wage * ai_disruption.ai_displaced_consumption_floor_pct
    end

    if h.employed
        # Phase 5: Separate MPC for wage vs investment income
        # Investment MPC is lower — wealthy households save more of their dividends.
        # This gives Q5 (h.mpc=0.55) → mpc_inv=0.30, matching research data.
        mpc_investment = max(market_params.mpc_investment_floor, h.mpc - market_params.mpc_investment_offset)

        # Split income into wage and investment portions
        wage_income = h.income - h.investment_income  # Everything except investment income
        investment_income = h.investment_income

        # Consumption from different income sources with different MPC
        wage_consumption = h.mpc * wage_income
        investment_consumption = mpc_investment * investment_income
        base_consumption = wage_consumption + investment_consumption

        # Wealth effect: households spend from accumulated savings
        # (maintenance, durables, lifestyle). Prevents savings glut / paradox of thrift.
        # In reality, wealthy households spend on durables, travel, services, etc.
        wealth_draw = (1 - h.mpc) * h.wealth * market_params.wealth_draw_rate
        consumption = max(consumption_floor, base_consumption + wealth_draw)
        
        # === HOUSING CASCADE: UNDERWATER PENALTY ===
        # Homeowners with negative equity (LTV > 1.0) cut spending more aggressively
        if h.home_value > 0 && h.ltv > 1.0
            underwater_threshold = ai_disruption !== nothing && ai_disruption.enabled ?
                ai_disruption.negative_equity_threshold : 1.0
            if h.ltv > underwater_threshold
                underwater_penalty = ai_disruption !== nothing && ai_disruption.enabled ?
                    ai_disruption.underwater_consumption_penalty : 0.30
                consumption *= (1.0 - underwater_penalty)
            end
        end
        
        # Housing wealth effect channel: positive home-equity shocks lift demand,
        # negative shocks reduce demand. Clamp at zero to keep demand well-defined.
        consumption = max(0.0, consumption + housing_wealth_effect)
        return consumption
    else
        # Unemployed: CONSUMPTION SMOOTHING
        # UI benefits provide base income
        benefit = avg_wage * benefit_rate

        # Phase 5: Unemployed can still have investment income (dividends)
        mpc_investment = max(market_params.mpc_investment_floor, h.mpc - market_params.mpc_investment_offset)
        investment_consumption = mpc_investment * h.investment_income

        # AI-displaced workers: use THEIR previous wage, not avg_wage
        # A laid-off $200K professional should cut to 40% of $200K ($80K), not 80% of avg $50K
        # This is the key mechanism: professionals are 20% of workers but ~40% of spending
        if h.ai_displaced && ai_disruption !== nothing && h.previous_wage > 0.0
            # Target consumption based on previous wage and AI-specific consumption rate
            target_consumption = h.mpc * h.previous_wage * ai_disruption.ai_displaced_consumption_rate
        else
            # Regular unemployed: Target consumption = 80% of what they'd consume if employed at avg wage
            # This represents consumption smoothing behavior (Friedman permanent income)
            target_consumption = h.mpc * avg_wage * 0.80
        end

        # Income from benefits
        benefit_consumption = h.mpc * benefit

        # Total baseline consumption (benefits + investment)
        baseline_consumption = benefit_consumption + investment_consumption

        # Shortfall to be covered by savings (wealth)
        shortfall = max(0.0, target_consumption - baseline_consumption)

        # Draw from wealth to smooth consumption
        # This is more aggressive early, tapering as savings deplete
        max_wealth_draw = h.wealth * market_params.wealth_draw_rate
        wealth_draw = min(shortfall, max_wealth_draw, h.wealth * 0.5)  # Never more than 50% of wealth at once

        consumption = max(consumption_floor, baseline_consumption + wealth_draw)
        
        # === HOUSING CASCADE: FORECLOSURE SHOCK PENALTY ===
        # Recently foreclosed households have additional consumption shock
        if h.recently_foreclosed
            shock_months = ai_disruption !== nothing && ai_disruption.enabled ?
                ai_disruption.foreclosure_consumption_shock_months : 3
            shock_penalty = ai_disruption !== nothing && ai_disruption.enabled ?
                ai_disruption.foreclosure_consumption_penalty : 0.20
            consumption *= (1.0 - shock_penalty)
        end
        
        # Housing wealth effect channel: positive home-equity shocks lift demand,
        # negative shocks reduce demand. Clamp at zero to keep demand well-defined.
        consumption = max(0.0, consumption + housing_wealth_effect)
        return consumption
    end
end

"""
    calculate_total_supply(firms::Vector{Firm}) -> Tuple{Float64, Vector{Float64}}

Calculate total available supply and per-firm output.

# Returns
- total_supply: Sum of all available goods (current output + inventory)
- outputs: Vector of current period output per firm
"""
function calculate_total_supply(firms::Vector{Firm})
    # NOTE: Production was already added to inventory in step.jl
    # So total supply = inventory (which already includes this period's output)
    # PERFORMANCE: Pre-allocate outputs vector instead of push!()
    n = length(firms)
    outputs = Vector{Float64}(undef, n)
    total_supply = 0.0
    
    for i in eachindex(firms)
        f = firms[i]
        # Output here is just for compatibility with allocate_demand_by_price!
        outputs[i] = length(f.employees) * f.productivity
        total_supply += f.inventory
    end
    
    return total_supply, outputs
end

"""
    allocate_demand_by_price!(
        firms::Vector{Firm}, 
        outputs::Vector{Float64},
        total_demand_money::Float64,
        params::MarketParams
    )

Allocate demand to firms based on price attractiveness using logit model.

# Algorithm
Uses logit model where attractiveness = exp(-β * (p - p_min) / p_min)
- Lower prices → higher attractiveness → more demand
- β (price_sensitivity) controls how strongly price affects allocation
- Firms can't sell more than their available supply

# Modifies
- firm.sales: Units sold this period
- firm.revenue: Sales * price

# Notes
This is called in excess supply scenarios where firms compete for limited demand.
"""
function allocate_demand_by_price!(
    firms::Vector{Firm}, 
    outputs::Vector{Float64},
    total_demand_money::Float64,
    params::MarketParams
)
    n_firms = length(firms)
    
    # Handle edge case: no firms or no demand
    if n_firms == 0 || total_demand_money <= 0
        return
    end
    
    # PERFORMANCE: Find min price in single pass without allocating prices array
    min_price = firms[1].price
    for i in 2:n_firms
        p = firms[i].price
        if p < min_price
            min_price = p
        end
    end
    min_price = max(min_price, 0.01)
    
    # PERFORMANCE: Calculate weighted attractiveness in single pass without separate arrays
    β = params.price_sensitivity
    total_attract = 0.0
    # Reuse a single Vector for weighted attractiveness (sized to n_firms)
    weighted_attract = Vector{Float64}(undef, n_firms)
    
    for i in 1:n_firms
        price_diff = (firms[i].price - min_price) / min_price
        attract = exp(-β * price_diff)
        wa = attract * firms[i].inventory
        weighted_attract[i] = wa
        total_attract += wa
    end
    
    # Handle case where no firms have supply
    if total_attract <= 0
        for f in firms
            f.sales = 0.0
            f.revenue = 0.0
        end
        return
    end
    
    # Allocate demand proportionally to weighted attractiveness
    for i in 1:n_firms
        f = firms[i]
        
        # Share of demand this firm attracts
        share = weighted_attract[i] / total_attract
        
        # Demand in money terms, convert to units
        demand_money = total_demand_money * share
        demand_units = demand_money / f.price
        
        # Can't sell more than available inventory
        f.sales = min(demand_units, f.inventory)
        f.revenue = f.sales * f.price
    end
end

"""
    clear_goods_market!(
        firms::Vector{Firm}, 
        households::Vector{Household},
        params::MarketParams;
        unemployment_benefit_rate::Float64 = 0.4
    )

Execute market clearing with explicit rationing when supply ≠ demand.

# Algorithm
1. Calculate total supply (all firms' available inventory + production)
2. Calculate total demand (all households' desired consumption)
3. If demand > supply: ration proportionally (everyone gets less)
4. If supply > demand: allocate by price attractiveness
5. Execute transactions and update inventories

# Modifies
- `firms[i].sales`: Units sold this period
- `firms[i].revenue`: Sales * price
- `firms[i].inventory`: Updated with unsold goods
- `households[j].consumption`: Actual consumption amount

# Arguments
- `firms`: Vector of all firms
- `households`: Vector of all households
- `params`: MarketParams with price_sensitivity
- `unemployment_benefit_rate`: Fraction of avg wage paid to unemployed (default 0.4)
- `housing_wealth_effect`: Aggregate monthly housing-wealth demand impulse (default 0.0).
  Positive values boost homeowner consumption; negative values reduce it.
- `baseline_avg_price`: Reference price level for demand elasticity (default 0.0 = disabled).
  When > 0, desired consumption is scaled by (avg_price / baseline)^elasticity.
- `base_wage`: Fallback wage when no one is employed (default 2075.0)

# Notes
This is the core market clearing mechanism that handles both excess demand
(rationing) and excess supply (price competition) scenarios.

# Returns
Named tuple with Phase 5 transmission diagnostics:
- `intended_demand_money`: Household intended demand before payment caps
- `realized_household_payments`: Actual household debits this step
- `realized_household_units`: Settled household quantity sold to private firms
- `unfunded_consumption_gap`: Intended consumption not funded by household wealth
- `private_revenue_before_closure`: Firm revenue before debit/revenue closure scaling
- `private_revenue_after_closure`: Firm revenue after closure scaling
- `payment_revenue_gap_before`: Pre-closure gap (revenue - household debits)
- `payment_revenue_gap_after`: Post-closure gap (target ≈ 0)
- `total_supply_units`: Available private-firm supply in units during clearing
- `intended_demand_pressure`: Intended demand units / available supply
- `realized_demand_pressure`: Realized sold units / available supply
"""
function clear_goods_market!(
    firms::Vector{Firm},
    households::Vector{Household},
    params::MarketParams;
    unemployment_benefit_rate::Float64 = 0.4,
    housing_wealth_effect::Float64 = 0.0,
    baseline_avg_price::Float64 = 0.0,
    base_wage::Float64 = 2075.0,
    ai_disruption = nothing
)
    # Handle edge cases
    if isempty(firms) || isempty(households)
        return (
            intended_demand_money = 0.0,
            realized_household_payments = 0.0,
            realized_household_units = 0.0,
            unfunded_consumption_gap = 0.0,
            private_revenue_before_closure = 0.0,
            private_revenue_after_closure = 0.0,
            payment_revenue_gap_before = 0.0,
            payment_revenue_gap_after = 0.0,
            total_supply_units = 0.0,
            intended_demand_pressure = 0.0,
            realized_demand_pressure = 0.0,
        )
    end
    
    #==========================================================================
    STEP 1: Calculate total supply and per-firm outputs
    ==========================================================================#
    total_supply, outputs = calculate_total_supply(firms)
    
    # Handle zero supply case
    if total_supply <= 0
        for h in households
            h.consumption = 0.0
        end
        for f in firms
            f.sales = 0.0
            f.revenue = 0.0
        end
        return (
            intended_demand_money = 0.0,
            realized_household_payments = 0.0,
            realized_household_units = 0.0,
            unfunded_consumption_gap = 0.0,
            private_revenue_before_closure = 0.0,
            private_revenue_after_closure = 0.0,
            payment_revenue_gap_before = 0.0,
            payment_revenue_gap_after = 0.0,
            total_supply_units = 0.0,
            intended_demand_pressure = 0.0,
            realized_demand_pressure = 0.0,
        )
    end
    
    #==========================================================================
    STEP 2: Calculate total demand (in money terms)
    ==========================================================================#
    # PERFORMANCE: Calculate average wage without array allocation
    _sum_wages_gm = 0.0
    _n_employed_gm = 0
    for h in households
        if h.employed
            _sum_wages_gm += h.wage
            _n_employed_gm += 1
        end
    end
    avg_wage = _n_employed_gm > 0 ? _sum_wages_gm / _n_employed_gm : base_wage
    
    # Calculate desired consumption for each household
    desired_consumption = Vector{Float64}(undef, length(households))
    total_demand_money = 0.0

    # Distribute aggregate housing wealth effect across homeowners so the
    # goods-demand channel supports both positive and negative housing shocks.
    homeowner_count = 0
    if housing_wealth_effect != 0.0
        for h in households
            if h.home_value > 0
                homeowner_count += 1
            end
        end
    end
    housing_effect_per_homeowner = homeowner_count > 0 ? housing_wealth_effect / homeowner_count : 0.0
    
    for (i, h) in enumerate(households)
        hh_housing_effect = (h.home_value > 0 && homeowner_count > 0) ? housing_effect_per_homeowner : 0.0
        desired = calculate_desired_consumption(
            h, avg_wage, unemployment_benefit_rate;
            market_params=params,
            housing_wealth_effect=hh_housing_effect,
            ai_disruption=ai_disruption
        )
        # Keep intended demand non-negative and bounded by available household
        # wealth to avoid implicit deficit-financed household demand.
        available_wealth = max(0.0, h.wealth)
        desired = min(max(desired, 0.0), available_wealth)
        desired_consumption[i] = desired
        total_demand_money += desired
    end
    
    #==========================================================================
    STEP 3: Calculate average price for conversion
    ==========================================================================#
    # Supply-weighted average price (available = inventory, production already added)
    weighted_price_sum = 0.0
    for i in 1:length(firms)
        f = firms[i]
        available = f.inventory
        weighted_price_sum += f.price * available
    end
    avg_price = weighted_price_sum / total_supply

    #==========================================================================
    STEP 3b: Apply demand price elasticity
    # When prices rise above baseline, households reduce desired consumption.
    # scaling = (avg_price / baseline)^elasticity  (elasticity < 0 → higher price → lower demand)
    # At elasticity=-0.5: 10% price increase → ~5% demand reduction (standard macro estimate)
    ==========================================================================#
    elasticity = params.demand_price_elasticity
    if elasticity != 0.0 && baseline_avg_price > 0.0
        price_ratio = avg_price / baseline_avg_price
        # Clamp ratio to avoid extreme scaling from initialization transients
        price_ratio = clamp(price_ratio, 0.5, 2.0)
        demand_scaling = price_ratio ^ elasticity

        total_demand_money = 0.0
        for i in eachindex(desired_consumption)
            desired_consumption[i] *= demand_scaling
            total_demand_money += desired_consumption[i]
        end
    end

    # Convert demand to units
    total_demand_units = total_demand_money / avg_price

    #==========================================================================
    STEP 4: Determine market clearing regime
    ==========================================================================#
    if total_demand_units > total_supply * params.rationing_threshold
        #----------------------------------------------------------------------
        # EXCESS DEMAND: Rationing
        # Everyone gets proportionally less, all supply is sold
        #----------------------------------------------------------------------
        
        # Rationing factor: fraction of desired consumption each household gets
        rationing_factor = total_supply / total_demand_units
        
        # PERFORMANCE: Each firm sells ALL available supply — compute in single pass
        total_revenue = 0.0
        for i in 1:length(firms)
            f = firms[i]
            f.sales = f.inventory  # All supply is sold
            f.revenue = f.sales * f.price
            total_revenue += f.revenue
        end
        
        # Households are rationed: each gets fraction of their desired (in money terms)
        # But total consumption must equal total revenue (money conservation)
        # So we scale desired consumption by (total_revenue / total_demand_money)
        consumption_ratio = total_revenue / max(total_demand_money, 0.01)
        
        for (i, h) in enumerate(households)
            # Consumption is scaled down proportionally
            h.consumption = desired_consumption[i] * consumption_ratio
        end
        
    else
        #----------------------------------------------------------------------
        # EXCESS SUPPLY or EQUILIBRIUM: Price competition
        # Allocate demand based on price attractiveness
        #----------------------------------------------------------------------
        
        # All households get exactly what they want
        for (i, h) in enumerate(households)
            h.consumption = desired_consumption[i]
        end
        
        # Allocate demand to firms by price
        allocate_demand_by_price!(firms, outputs, total_demand_money, params)
    end
    
    #==========================================================================
    STEP 5: Money flows + payment/revenue closure
    # - Debit households for realized consumption spending
    # - Downscale firm revenue/sales if household debits are insufficient
    ==========================================================================#
    private_revenue_before_closure = 0.0
    for f in firms
        private_revenue_before_closure += f.revenue
    end

    realized_household_payments = 0.0
    unfunded_consumption_gap = 0.0
    for h in households
        # Cap payment at available wealth and trace the unfunded portion.
        intended_consumption = max(h.consumption, 0.0)
        available_wealth = max(h.wealth, 0.0)
        actual_payment = min(intended_consumption, available_wealth)
        h.wealth -= actual_payment
        h.consumption = actual_payment
        realized_household_payments += actual_payment
        unfunded_consumption_gap += max(0.0, intended_consumption - actual_payment)
    end

    payment_revenue_gap_before = private_revenue_before_closure - realized_household_payments
    if payment_revenue_gap_before > 1e-9 && private_revenue_before_closure > 0.0
        payment_coverage = realized_household_payments / private_revenue_before_closure
        for f in firms
            f.sales *= payment_coverage
            f.revenue *= payment_coverage
        end
    elseif payment_revenue_gap_before < -1e-9 && realized_household_payments > 0.0
        # If households overpay relative to realized sales revenue, refund
        # proportionally so debits match firm-side credits exactly.
        refund_ratio = -payment_revenue_gap_before / realized_household_payments
        for h in households
            refund = h.consumption * refund_ratio
            h.consumption -= refund
            h.wealth += refund
        end
        realized_household_payments = private_revenue_before_closure
    end

    private_revenue_after_closure = 0.0
    realized_units_sold = 0.0
    for f in firms
        private_revenue_after_closure += f.revenue
        realized_units_sold += f.sales
    end

    #==========================================================================
    STEP 6: Update inventories with closure-adjusted sales
    # NOTE: Production was already added to inventory in step.jl production phase.
    # We only SUBTRACT sales here, don't add any output!
    ==========================================================================#
    for f in firms
        f.inventory = max(0.0, f.inventory - f.sales)
    end

    intended_demand_pressure = total_supply > 0.0 ? total_demand_units / total_supply : 0.0
    realized_demand_pressure = total_supply > 0.0 ? realized_units_sold / total_supply : 0.0

    return (
        intended_demand_money = total_demand_money,
        realized_household_payments = realized_household_payments,
        realized_household_units = realized_units_sold,
        unfunded_consumption_gap = unfunded_consumption_gap,
        private_revenue_before_closure = private_revenue_before_closure,
        private_revenue_after_closure = private_revenue_after_closure,
        payment_revenue_gap_before = payment_revenue_gap_before,
        payment_revenue_gap_after = private_revenue_after_closure - realized_household_payments,
        total_supply_units = total_supply,
        intended_demand_pressure = intended_demand_pressure,
        realized_demand_pressure = realized_demand_pressure,
    )
end

# Helper function to get average price across firms
function mean_price(firms::Vector{Firm})
    isempty(firms) && return 1.0
    return sum(f.price for f in firms) / length(firms)
end
