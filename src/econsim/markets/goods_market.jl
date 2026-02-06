# Goods Market Clearing for economic simulation
# Implements explicit market clearing with rationing mechanism

"""
    calculate_desired_consumption(h::Household, avg_wage::Float64, 
                                   benefit_rate::Float64,
                                   market_params::MarketParams) -> Float64

Calculate how much a household wants to consume this period.

# Logic
- Employed: Spend mpc * wage_income + mpc_investment * investment_income + wealth draw
- Unemployed: Consumption smoothing - try to maintain ~80% of previous consumption level
  using benefits + savings draws

# Phase 5: Investment income has LOWER MPC than wage income.
# Research shows wealthy households (who receive most dividends) save more of it.
# MPC on dividends ~0.30-0.50 vs MPC on wages ~0.55-0.95.

# Returns
Desired consumption in monetary units.
"""
function calculate_desired_consumption(
    h::Household, 
    avg_wage::Float64, 
    benefit_rate::Float64,
    market_params::MarketParams
)
    # Consumption floor: all households have minimum subsistence needs (food, utilities,
    # basic necessities). This prevents the demand collapse cascade where unemployment →
    # zero consumption → less revenue → more layoffs → more unemployment.
    # In reality, even destitute households consume via food stamps, charity, family support,
    # credit cards, and informal economy. Floor = 30% of average wage.
    consumption_floor = avg_wage * market_params.consumption_floor_rate
    
    if h.employed
        # Phase 5: Separate MPC for wage vs investment income
        # Investment MPC is lower — wealthy households save more of their dividends.
        # Formula: mpc_investment = max(floor, h.mpc - discount)
        # This gives Q5 (h.mpc=0.55) → mpc_inv=0.30, matching research data.
        mpc_investment = max(market_params.mpc_investment_floor, h.mpc - market_params.mpc_investment_discount)
        
        # Split income into wage and investment portions
        wage_income = h.income - h.investment_income  # Everything except investment income
        investment_income = h.investment_income
        
        # Consumption from different income sources with different MPC
        wage_consumption = h.mpc * wage_income
        investment_consumption = mpc_investment * investment_income
        base_consumption = wage_consumption + investment_consumption
        
        # Wealth effect: households spend from accumulated savings 
        # (maintenance, durables, lifestyle). Prevents savings glut / paradox of thrift.
        # 8%/month of non-consumed wealth ensures adequate aggregate demand.
        # In reality, wealthy households spend on durables, travel, services, etc.
        wealth_draw = (1 - h.mpc) * h.wealth * market_params.wealth_draw_rate
        return max(consumption_floor, base_consumption + wealth_draw)
    else
        # Unemployed: CONSUMPTION SMOOTHING
        # UI benefits provide base income
        benefit = avg_wage * benefit_rate
        
        # Phase 5: Unemployed can still have investment income (dividends)
        mpc_investment = max(market_params.mpc_investment_floor, h.mpc - market_params.mpc_investment_discount)
        investment_consumption = mpc_investment * h.investment_income
        
        # Target consumption = 80% of what they'd consume if employed at avg wage
        # This represents consumption smoothing behavior (Friedman permanent income)
        target_consumption = h.mpc * avg_wage * market_params.unemployed_consumption_target
        
        # Income from benefits
        benefit_consumption = h.mpc * benefit
        
        # Total baseline consumption (benefits + investment)
        baseline_consumption = benefit_consumption + investment_consumption
        
        # Shortfall to be covered by savings (wealth)
        shortfall = max(0.0, target_consumption - baseline_consumption)
        
        # Draw from wealth to smooth consumption (up to 8% of wealth per month)
        # This is more aggressive early, tapering as savings deplete
        max_wealth_draw = h.wealth * market_params.max_wealth_draw_rate
        wealth_draw = min(shortfall, max_wealth_draw, h.wealth * market_params.max_wealth_draw_fraction)  # Never more than configured fraction of wealth at once
        
        return max(consumption_floor, baseline_consumption + wealth_draw)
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
    outputs = Float64[]
    total_supply = 0.0
    
    for f in firms
        # Output here is just for compatibility with allocate_demand_by_price!
        # It represents "capacity" for price competition allocation, not production
        output = length(f.employees) * f.productivity
        push!(outputs, output)
        
        # Total supply is just inventory (production already added to inventory in step.jl)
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
    
    # Calculate prices and find minimum
    prices = [f.price for f in firms]
    min_price = minimum(prices)
    
    # Ensure min_price is positive to avoid division by zero
    min_price = max(min_price, 0.01)
    
    # Calculate attractiveness using logit model
    # A = exp(-β * (p - p_min) / p_min)
    β = params.price_sensitivity
    attractiveness = Vector{Float64}(undef, n_firms)
    
    for i in 1:n_firms
        price_diff = (prices[i] - min_price) / min_price
        attractiveness[i] = exp(-β * price_diff)
    end
    
    # Available supply = inventory (production already added in step.jl)
    available = [firms[i].inventory for i in 1:n_firms]
    
    # Weight attractiveness by available supply
    # (can't allocate more demand than what's available)
    weighted_attract = attractiveness .* available
    total_attract = sum(weighted_attract)
    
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
        
        # Can't sell more than available
        f.sales = min(demand_units, available[i])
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

# Notes
This is the core market clearing mechanism that handles both excess demand
(rationing) and excess supply (price competition) scenarios.
"""
function clear_goods_market!(
    firms::Vector{Firm}, 
    households::Vector{Household},
    params::MarketParams;
    unemployment_benefit_rate::Float64 = 0.4
)
    # Handle edge cases
    if isempty(firms) || isempty(households)
        return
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
        return
    end
    
    #==========================================================================
    STEP 2: Calculate total demand (in money terms)
    ==========================================================================#
    # First calculate average wage for unemployment benefits
    employed_wages = [h.wage for h in households if h.employed]
    avg_wage = isempty(employed_wages) ? 10.0 : sum(employed_wages) / length(employed_wages)
    
    # Calculate desired consumption for each household
    desired_consumption = Vector{Float64}(undef, length(households))
    total_demand_money = 0.0
    
    for (i, h) in enumerate(households)
        desired = calculate_desired_consumption(h, avg_wage, unemployment_benefit_rate, params)
        # Can't consume more than wealth allows
        desired = min(desired, h.wealth)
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
        
        # Each firm sells ALL available supply
        # Available = inventory (production already added in step.jl)
        available_per_firm = [firms[i].inventory for i in 1:length(firms)]
        
        # Total revenue from selling all supply
        total_revenue = sum(available_per_firm[i] * firms[i].price for i in 1:length(firms))
        
        # Set firm sales and revenue
        for i in 1:length(firms)
            f = firms[i]
            f.sales = available_per_firm[i]  # All supply is sold
            f.revenue = f.sales * f.price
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
    STEP 5: Update inventories
    # NOTE: Production was already added to inventory in step.jl production phase.
    # We only SUBTRACT sales here, don't add any output!
    ==========================================================================#
    for i in 1:length(firms)
        f = firms[i]
        units_sold = f.sales
        
        # Just subtract sales from inventory (production already added in step.jl)
        f.inventory = max(0.0, f.inventory - units_sold)
    end
    
    #==========================================================================
    STEP 6: Money flows - households pay for consumption
    ==========================================================================#
    for h in households
        h.wealth -= h.consumption
        h.wealth = max(0.0, h.wealth)  # Can't go negative
    end
end

# Helper function to get average price across firms
function mean_price(firms::Vector{Firm})
    isempty(firms) && return 1.0
    return sum(f.price for f in firms) / length(firms)
end
