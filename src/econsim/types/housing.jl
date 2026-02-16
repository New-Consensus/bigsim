# Housing Sector for economic simulation
# Implements land-constrained housing with rising prices

"""
    HousingSector

Represents the housing/real estate sector of the economy.

Unlike manufactured goods:
- Supply is CONSTRAINED by land (can't easily increase)
- Demand is INELASTIC (everyone needs shelter)
- Prices RISE with wages (Baumol's cost disease)
- Absorbs significant portion of household income (30-40%)

This sector acts as a natural inflation floor and savings absorber,
preventing the deflation death spiral that occurs when productivity
gains only flow to tradable goods.

# Fields
- `total_units::Int`: Total housing units (fixed supply, grows slowly)
- `occupied_units::Int`: Currently rented/owned units
- `vacancy_rate::Float64`: Fraction of units vacant
- `base_rent::Float64`: Starting rent level
- `current_rent::Float64`: Current monthly rent per unit
- `rent_growth_rate::Float64`: Monthly rent inflation rate
- `landlord_income::Float64`: Total rent collected this period
- `operating_costs::Float64`: Maintenance, taxes, etc. (fraction of rent)
- `landlord_profit::Float64`: Rent - operating costs
- `construction_rate::Float64`: New units per period as fraction of existing
- `construction_cost::Float64`: Cost to build one unit
- `land_value::Float64`: Total land value (appreciates with rents)

# Economic Role
Housing serves several crucial functions:
1. **Demand absorption**: 30% of income goes to rent → less excess savings
2. **Inflation anchor**: Rents rise with wages → prevents deflation
3. **Wealth concentration**: Landlord profits flow to wealthy → realistic
4. **Investment sink**: Construction absorbs some investment spending
"""
@kwdef mutable struct HousingSector
    # Supply
    total_units::Int = 0                    # Set during initialization
    occupied_units::Int = 0
    vacancy_rate::Float64 = 0.05            # 5% natural vacancy
    
    # Pricing
    base_rent::Float64 = 0.0                # Set based on wages
    current_rent::Float64 = 0.0
    rent_growth_rate::Float64 = 0.0         # Tracks recent rent inflation
    
    # Financials
    landlord_income::Float64 = 0.0          # Total rent this period
    operating_costs_rate::Float64 = 0.80    # 80% of rent recirculates to firms (maintenance, repairs, insurance, utilities, property mgmt, landscaping, renovations, HOA, cleaning). Only 20% is pure landlord profit.
    landlord_profit::Float64 = 0.0          # Net income to landlords
    
    # Construction
    construction_rate::Float64 = 0.002      # 0.2% new units per month (~2.4%/year)
    construction_cost_multiplier::Float64 = 24.0  # Cost = 24 months of rent
    units_under_construction::Int = 0
    construction_spending::Float64 = 0.0    # Investment in new housing
    
    # Operating costs (recirculated as demand)
    operating_costs_this_period::Float64 = 0.0  # Flows to firms as maintenance spending
    
    # Asset values
    land_value::Float64 = 0.0               # Total land value
    price_to_rent_ratio::Float64 = 200.0    # Home price = 200x monthly rent
end

#==============================================================================#
# Housing Sector Functions
#==============================================================================#

"""
    initialize_housing!(housing::HousingSector, households::Vector{Household}, avg_wage::Float64)

Initialize housing sector based on economy size.

Sets:
- Total units = households * 1.05 (5% vacancy buffer)
- Base rent = avg_wage * 0.30 (30% of income)
- Land value based on price-to-rent ratio
"""
function initialize_housing!(
    housing::HousingSector, 
    households::Vector{Household}, 
    avg_wage::Float64
)
    n_households = length(households)
    
    # Housing supply: rental units sized to renter population (not all households)
    # Homeowners don't rent, so total_units tracks the rental housing stock.
    n_renters = count(h -> h.home_value <= 0, households)
    n_renters = max(n_renters, round(Int, n_households * 0.35))  # Floor at 35% (minimum renter share)
    housing.total_units = round(Int, n_renters * 1.07)  # 7% vacancy buffer
    housing.occupied_units = n_renters
    housing.vacancy_rate = 1.0 - (n_renters / max(housing.total_units, 1))
    
    # Rent = 30% of average wage (affordable housing norm)
    housing.base_rent = avg_wage * 0.30
    housing.current_rent = housing.base_rent
    
    # Land value = all units * price per unit
    # Price = rent * price_to_rent_ratio (200x monthly rent)
    unit_price = housing.current_rent * housing.price_to_rent_ratio
    housing.land_value = housing.total_units * unit_price
    
    return housing
end

"""
    collect_rent!(
        housing::HousingSector,
        households::Vector{Household},
        avg_wage::Float64;
        ai_disruption = nothing
    ) -> Float64

Collect rent from all households and update housing sector.

# Rent Dynamics
- Rent rises with average wages (cost disease)
- Rent rises faster when vacancy is low (demand pressure)
- Rent rises slower when vacancy is high (competition)

# Housing Cascade: Rent Tiers
- Renters pay based on their rent_tier (premium/standard/budget)
- Tier multipliers: premium=1.5x, standard=1.0x, budget=0.5x

# Housing Cascade: Eviction
- Track months_rent_delinquent when payment < threshold
- After N months delinquent, trigger eviction

# Returns
Total rent collected
"""
function collect_rent!(
    housing::HousingSector,
    households::Vector{Household},
    avg_wage::Float64;
    ai_disruption = nothing
)
    # === RENT ADJUSTMENT ===
    # Base adjustment: rents track wages
    wage_adjustment = avg_wage * 0.30 / max(housing.current_rent, 1.0) - 1.0
    
    # Vacancy adjustment: tight market → faster rent growth
    target_vacancy = 0.05  # 5% is "healthy"
    vacancy_gap = target_vacancy - housing.vacancy_rate
    
    # If vacancy < 5%, rents rise faster; if > 5%, rents rise slower
    vacancy_adjustment = vacancy_gap * 0.5  # 0.5% faster per 1% below target
    
    # Combined adjustment (capped)
    total_adjustment = wage_adjustment * 0.3 + vacancy_adjustment  # Slow wage tracking
    total_adjustment = clamp(total_adjustment, -0.02, 0.05)  # Max 5% rise, 2% fall per month
    
    housing.rent_growth_rate = total_adjustment
    housing.current_rent *= (1.0 + total_adjustment)
    housing.current_rent = max(housing.current_rent, 1.0)  # Floor
    
    # === RENT TIER MULTIPLIERS ===
    # Default multipliers
    tier_mult = 1.0
    premium_mult = 1.0
    standard_mult = 1.0
    budget_mult = 1.0
    
    # Override with AI disruption params if available
    if ai_disruption !== nothing && ai_disruption.enabled
        premium_mult = ai_disruption.premium_rent_mult
        standard_mult = ai_disruption.standard_rent_mult
        budget_mult = ai_disruption.budget_rent_mult
    end
    
    # === COLLECT RENT ===
    total_rent = 0.0
    
    for h in households
        # Skip homeowners — they pay housing costs through mortgage payments
        # Renters (h.home_value == 0) pay rent to the housing sector
        if h.home_value > 0
            continue  # Homeowner: housing cost is mortgage, not rent
        end

        # === RENT TIER APPLICATION ===
        tier_multiplier = if h.rent_tier == :premium
            premium_mult
        elseif h.rent_tier == :budget
            budget_mult
        else
            standard_mult  # :standard is default
        end
        
        rent_payment = housing.current_rent * tier_multiplier
        
        # === TOTAL OWED: current rent + any back rent ===
        total_owed = rent_payment + h.back_rent_owed
        
        # Pay as much as possible (up to 50% of wealth — can't starve to pay rent)
        max_rent_spend = ai_disruption !== nothing && ai_disruption.enabled ?
            h.wealth * ai_disruption.max_rent_wealth_fraction : h.wealth * 0.50
        actual_payment = min(total_owed, max_rent_spend)
        
        # === TRACK ARREARS ===
        # Any shortfall on current month's rent accumulates as back rent
        shortfall = rent_payment - min(actual_payment, rent_payment)
        
        # If they paid more than current rent, excess goes toward back rent
        back_rent_payment = max(0.0, actual_payment - rent_payment)
        h.back_rent_owed = max(0.0, h.back_rent_owed + shortfall - back_rent_payment)
        
        # === DELINQUENCY: any month where you can't pay full rent ===
        if actual_payment < rent_payment
            # Didn't pay full current month's rent — delinquent
            h.months_rent_delinquent += 1
        elseif h.back_rent_owed <= 0.01
            # Paid current rent AND cleared back rent — reset delinquency
            h.months_rent_delinquent = 0
        end
        # Note: paying current rent but still owing back rent does NOT reset delinquency.
        # You have to get FULLY caught up (back_rent_owed ≈ 0) to be in good standing.
        
        # === EVICTION ===
        eviction_months = ai_disruption !== nothing && ai_disruption.enabled ?
            ai_disruption.rent_delinquency_months : 3
        
        if h.months_rent_delinquent >= eviction_months
            # EVICTION: Force to budget tier, charge moving cost, wipe back rent
            # (In reality, back rent becomes collections debt — but for sim simplicity,
            # eviction is the punishment. The person loses their unit and starts fresh
            # at the cheapest tier.)
            h.rent_tier = :budget
            
            # Moving cost = deposit + first month at new place
            moving_cost_months = ai_disruption !== nothing && ai_disruption.enabled ?
                ai_disruption.eviction_moving_cost_months : 1.0
            moving_cost = housing.current_rent * budget_mult * moving_cost_months
            h.wealth = max(0.0, h.wealth - moving_cost)
            
            # Back rent written off at eviction (landlord eats the loss)
            h.back_rent_owed = 0.0
            
            # Set credit lockout (can't buy home for N months)
            credit_lockout = ai_disruption !== nothing && ai_disruption.enabled ?
                ai_disruption.eviction_credit_lockout_months : 24
            h.eviction_credit_lockout = credit_lockout
            
            # Reset delinquency counter
            h.months_rent_delinquent = 0
        end
        
        h.wealth -= actual_payment
        h.income -= actual_payment  # Income is post-rent (disposable for goods)
        
        total_rent += actual_payment
    end
    
    housing.landlord_income = total_rent
    n_renters = count(h -> h.home_value <= 0, households)
    housing.occupied_units = n_renters
    # Dynamically resize rental stock to match renter population
    # Prevents vacancy blowup when homeownership changes the renter/owner split.
    # Rental market adjusts: excess units are "converted" (demolished/repurposed).
    target_units = round(Int, n_renters * 1.07)  # 7% natural vacancy buffer
    if housing.total_units > target_units * 2
        # Extreme surplus: snap to target (market correction)
        housing.total_units = round(Int, housing.total_units * 0.85 + target_units * 0.15)
    elseif housing.total_units > target_units * 1.3
        # Large surplus: shrink faster (market adjustment)
        housing.total_units = round(Int, housing.total_units * 0.92 + target_units * 0.08)
    elseif housing.total_units > target_units
        # Mild surplus: moderate adjustment
        housing.total_units = round(Int, housing.total_units * 0.97 + target_units * 0.03)
    end
    housing.vacancy_rate = 1.0 - (n_renters / max(housing.total_units, 1))
    
    # === LANDLORD PROFIT ===
    # Operating costs are real spending (maintenance, property tax, repairs)
    # They flow BACK into the economy, not destroyed
    # Tracked separately so step.jl can route them to firms as demand
    operating_costs = total_rent * housing.operating_costs_rate
    housing.landlord_profit = total_rent - operating_costs
    housing.operating_costs_this_period = operating_costs  # Track for recirculation
    
    # === UPDATE LAND VALUE ===
    # Land value tracks rent levels
    unit_price = housing.current_rent * housing.price_to_rent_ratio
    housing.land_value = housing.total_units * unit_price
    
    return total_rent
end

"""
    distribute_landlord_profits!(
        housing::HousingSector,
        households::Vector{Household}
    )

Distribute landlord profits to households proportional to wealth.

This is realistic: wealthier households own more real estate.
Creates a wealth concentration effect.
"""
function distribute_landlord_profits!(
    housing::HousingSector,
    households::Vector{Household}
)
    profit = housing.landlord_profit
    
    if profit <= 0 || isempty(households)
        return
    end
    
    # Distribute proportional to wealth (top-heavy)
    # Only top 30% of households are "landlords"
    sorted_hh = sort(households, by=h->h.wealth, rev=true)
    n_landlords = max(1, round(Int, length(households) * 0.30))
    landlord_hh = sorted_hh[1:n_landlords]
    
    total_landlord_wealth = sum(h.wealth for h in landlord_hh; init=1.0)
    
    for h in landlord_hh
        share = h.wealth / total_landlord_wealth
        dividend = profit * share
        h.wealth += dividend
        h.income += dividend
    end
end

"""
    run_housing_construction!(
        housing::HousingSector,
        firms::Vector{Firm},
        params_investment::Any
    ) -> Float64

Run housing construction phase.

New housing is built when:
- Vacancy rate is low (demand for housing)
- Rents are high relative to construction costs

Construction spending flows to firms as demand.

# Returns
Total construction spending this period
"""
function run_housing_construction!(
    housing::HousingSector,
    available_credit::Float64
)
    # Only build if vacancy is below target
    if housing.vacancy_rate >= 0.05
        housing.construction_spending = 0.0
        return 0.0
    end
    
    # Calculate units to build
    # More aggressive when vacancy is very low
    urgency = (0.05 - housing.vacancy_rate) / 0.05  # 0-1 scale
    base_new_units = housing.total_units * housing.construction_rate
    new_units = round(Int, base_new_units * (1.0 + urgency))
    new_units = max(1, new_units)
    
    # Construction cost
    cost_per_unit = housing.current_rent * housing.construction_cost_multiplier
    total_cost = new_units * cost_per_unit
    
    # Limit by available credit
    actual_cost = min(total_cost, available_credit * 0.2)  # Max 20% of available credit
    actual_units = max(1, round(Int, actual_cost / cost_per_unit))
    
    # Build the units
    housing.total_units += actual_units
    housing.construction_spending = actual_units * cost_per_unit
    housing.units_under_construction = actual_units
    
    return housing.construction_spending
end

#==============================================================================#
# Housing Statistics
#==============================================================================#

"""
    housing_statistics(housing::HousingSector, avg_wage::Float64) -> NamedTuple

Calculate housing market statistics.
"""
function housing_statistics(housing::HousingSector, avg_wage::Float64)
    rent_to_income = avg_wage > 0 ? housing.current_rent / avg_wage : 0.0
    
    return (
        total_units = housing.total_units,
        vacancy_rate = housing.vacancy_rate,
        current_rent = housing.current_rent,
        rent_to_income_ratio = rent_to_income,
        rent_growth_rate = housing.rent_growth_rate,
        landlord_profit = housing.landlord_profit,
        land_value = housing.land_value,
        construction_spending = housing.construction_spending
    )
end
