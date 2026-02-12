# Initialization functions for starting economy in equilibrium

using Random
using Distributions

#==============================================================================#
# Main Initialization Function
#==============================================================================#

"""
    initialize_economy(params::EconomyParams, rng::AbstractRNG) -> Economy

Create a new economy initialized near equilibrium.

# Initialization Steps
1. Households created with log-normal wealth, MPC inversely correlated with wealth
2. Firms created with small productivity/markup variation
3. Workers assigned to firms (near-full employment, even distribution)
4. Sales history populated with 3 periods of equilibrium values
5. Initial inventory set to 2 months of expected sales
6. Central bank reserves match total deposits
7. Unemployment fund has buffer

# Returns
A fully initialized `Economy` ready for simulation.

# Example
```julia
params = EconomyParams(n_households=1000, n_firms=100)
rng = Random.MersenneTwister(42)
economy = initialize_economy(params, rng)
```
"""
function initialize_economy(params::EconomyParams, rng::AbstractRNG; sector_params::SectorParams = SectorParams())
    #==========================================================================
    STEP 1: Create households with heterogeneous characteristics
    ==========================================================================#
    households = Vector{Household}(undef, params.n_households)
    
    # Wealth follows log-normal distribution (realistic inequality)
    # μ = log(mean) - σ²/2, so mean of lognormal is exp(μ + σ²/2) = initial_wealth
    μ_log = log(params.initial_wealth) - (params.wealth_inequality^2) / 2
    wealth_dist = LogNormal(μ_log, params.wealth_inequality)
    
    # Generate all wealth values and find max for MPC calculation
    wealth_values = [rand(rng, wealth_dist) for _ in 1:params.n_households]
    max_log_wealth = log(maximum(wealth_values))
    min_log_wealth = log(max(minimum(wealth_values), 1.0))  # Floor to avoid log issues
    log_wealth_range = max(max_log_wealth - min_log_wealth, 1.0)  # Avoid division by zero
    
    for i in 1:params.n_households
        wealth = wealth_values[i]
        
        # MPC inversely correlated with wealth (0.5-0.95 range)
        # Higher wealth → lower MPC (wealthy save more)
        # Normalized position in wealth distribution [0, 1]
        wealth_position = (log(max(wealth, 1.0)) - min_log_wealth) / log_wealth_range
        wealth_position = clamp(wealth_position, 0.0, 1.0)
        
        # Base MPC inversely related to wealth position
        base_mpc = 0.95 - 0.45 * wealth_position  # Range: 0.5 to 0.95
        
        # Add small random variation
        mpc = clamp(base_mpc + randn(rng) * 0.05, 0.5, 0.95)
        
        # Reservation wage set from base_wage with variation
        reservation_wage = params.base_wage * (0.8 + 0.4 * rand(rng))
        
        households[i] = Household(
            id = i,
            wealth = wealth,
            deposits = wealth * 0.5,  # Half in bank deposits
            income = 0.0,
            consumption = 0.0,
            employed = false,  # Will be set in worker assignment
            employer_id = nothing,
            wage = 0.0,
            reservation_wage = reservation_wage,
            mpc = mpc,
            sector_skills = [:general],
            months_unemployed = 0
        )
    end
    
    #==========================================================================
    STEP 2: Create firms with some heterogeneity
    ==========================================================================#
    firms = Vector{Firm}(undef, params.n_firms)
    
    # Calculate initial capital stock per firm
    # Capital should support initial production: workers * productivity / capital_productivity
    workers_per_firm = params.n_households ÷ params.n_firms
    initial_capital = workers_per_firm * params.base_productivity / 0.5 * 1.2  # 20% buffer
    
    for i in 1:params.n_firms
        # Productivity has small random variation (±10%)
        productivity = params.base_productivity * (0.9 + 0.2 * rand(rng))
        
        # Markup varies (±20%)
        markup = params.base_markup * (0.8 + 0.4 * rand(rng))
        
        # Price = marginal_cost * (1 + markup)
        # Marginal cost = wage / productivity
        marginal_cost = params.base_wage / productivity
        price = marginal_cost * (1 + markup)
        
        # Capital stock varies slightly
        capital = initial_capital * (0.9 + 0.2 * rand(rng))
        
        firms[i] = Firm(
            id = i,
            cash = params.initial_firm_cash,
            age = 0,
            employees = Int[],
            target_employees = 0,  # Will be set after worker assignment
            wage_offer = params.base_wage,
            price = price,
            productivity = productivity,
            markup = markup,
            capital_stock = capital,
            capital_utilization = 0.72,  # Warm-start: matches steady-state ~72.4%
            investment = 0.0,
            investment_loan = 0.0,
            retained_earnings = params.initial_firm_cash * params.init_retained_earnings,
            production_capacity = 0.0,  # Will be calculated
            capacity_utilization = 0.0,
            inventory = 0.0,  # Will be set after equilibrium calculation
            sales = 0.0,
            sales_history = Float64[],  # Will be populated
            expected_demand = 0.0,
            revenue = 0.0,
            costs = 0.0,
            profit = 0.0,
            profit_history = Float64[],
            loan_balance = 0.0,
            interest_due = 0.0,
            months_insolvent = 0,
            is_contractor = false,
            is_active = true
        )
    end
    
    #==========================================================================
    STEP 2b: Assign firms to sectors (Phase B — when enabled)
    ==========================================================================#
    if sector_params.enabled
        firm_idx = 1
        for sc in sector_params.sectors
            n_sector_firms = round(Int, params.n_firms * sc.initial_firm_fraction)
            for _ in 1:n_sector_firms
                if firm_idx <= params.n_firms
                    firms[firm_idx].sector = sc.name
                    firms[firm_idx].productivity *= sc.base_productivity_mult
                    # Wage premiums applied after initialize_job_search_state! to avoid being overwritten
                    firm_idx += 1
                end
            end
        end
        # Assign remaining firms to the largest sector
        while firm_idx <= params.n_firms
            firms[firm_idx].sector = sector_params.sectors[1].name
            firm_idx += 1
        end
    end

    #==========================================================================
    STEP 3: Assign workers to firms (near-full employment, even distribution)
    ==========================================================================#
    # Warm-start: employment rate tunable via params.init_employment_rate
    n_to_employ = min(params.n_households, round(Int, params.n_households * params.init_employment_rate))

    # Shuffle households for random assignment
    shuffled_indices = shuffle(rng, 1:params.n_households)

    # Assign sector skills to workers (Phase B — when enabled)
    if sector_params.enabled
        w_idx = 1
        for sc in sector_params.sectors
            n_sector_workers = round(Int, params.n_households * sc.initial_worker_fraction)
            for _ in 1:n_sector_workers
                if w_idx <= params.n_households
                    households[shuffled_indices[w_idx]].sector_skills = [sc.name]
                    w_idx += 1
                end
            end
        end
        # Remaining workers get skills matching the largest sector
        while w_idx <= params.n_households
            households[shuffled_indices[w_idx]].sector_skills = [sector_params.sectors[1].name]
            w_idx += 1
        end
    end
    
    if sector_params.enabled
        # Sector-aware assignment: match workers to firms in compatible sectors
        employed_set = Set{Int}()
        for sc in sector_params.sectors
            sector_firms = filter(f -> f.sector == sc.name, firms)
            sector_workers = filter(i -> begin
                h = households[shuffled_indices[i]]
                sc.name in h.sector_skills && !(shuffled_indices[i] in employed_set)
            end, 1:params.n_households)

            isempty(sector_firms) && continue
            isempty(sector_workers) && continue

            # Distribute sector workers across sector firms evenly
            n_sector_employ = min(length(sector_workers), round(Int, length(sector_workers) * params.init_employment_rate))
            ww_per_firm = n_sector_employ ÷ length(sector_firms)
            ww_remainder = n_sector_employ % length(sector_firms)
            sw_idx = 1
            for (fi, f) in enumerate(sector_firms)
                n_w = ww_per_firm + (fi <= ww_remainder ? 1 : 0)
                for _ in 1:n_w
                    sw_idx > length(sector_workers) && break
                    h_idx = shuffled_indices[sector_workers[sw_idx]]
                    h = households[h_idx]
                    h.employed = true
                    h.employer_id = f.id
                    h.wage = f.wage_offer
                    h.months_unemployed = 0
                    push!(f.employees, h.id)
                    push!(employed_set, h_idx)
                    sw_idx += 1
                end
                f.target_employees = length(f.employees)
            end
        end
        # Mark remaining as unemployed
        for i in 1:params.n_households
            h = households[i]
            if !(i in employed_set)
                h.employed = false
                h.employer_id = nothing
                h.wage = 0.0
                h.months_unemployed = 1
            end
        end
    else
        # Original non-sector assignment: round-robin
        workers_per_firm = n_to_employ ÷ params.n_firms
        remainder = n_to_employ % params.n_firms

        worker_idx = 1
        for (i, f) in enumerate(firms)
            # First 'remainder' firms get one extra worker
            n_workers = workers_per_firm + (i <= remainder ? 1 : 0)

            for _ in 1:n_workers
                h_idx = shuffled_indices[worker_idx]
                h = households[h_idx]

                h.employed = true
                h.employer_id = f.id
                h.wage = f.wage_offer
                h.months_unemployed = 0
                push!(f.employees, h.id)

                worker_idx += 1
            end

            f.target_employees = length(f.employees)
        end

        # Remaining households are unemployed
        for idx in worker_idx:params.n_households
            h_idx = shuffled_indices[idx]
            h = households[h_idx]
            h.employed = false
            h.employer_id = nothing
            h.wage = 0.0
            h.months_unemployed = 1  # Start with some unemployment history
        end
    end
    
    #==========================================================================
    STEP 4 & 5: Initialize sales history and inventory
    ==========================================================================#
    # Calculate ACTUAL expected demand including ALL sources
    total_wages = sum(length(f.employees) * f.wage_offer for f in firms)
    
    # 1. Household consumption
    after_tax_wages = total_wages * (1.0 - 0.24)  # Match income_tax_rate (BUG 31 FIX: 22%→24%)
    avg_mpc = sum(h.mpc for h in households) / length(households)
    household_consumption = after_tax_wages * avg_mpc
    
    # 2. Government spending (21% of GDP, matches steady-state ~20.76%)
    govt_spending = total_wages * 0.21
    
    # 3. Investment demand (estimate ~5% of GDP from retained earnings + loans)
    investment_demand = total_wages * 0.05
    
    # Total demand = all three sources
    total_demand = household_consumption + govt_spending + investment_demand
    
    # Also add wealth-based consumption (households spend from savings too)
    total_wealth = sum(h.wealth for h in households)
    wealth_consumption = total_wealth * 0.02  # ~2% of wealth per month
    total_demand += wealth_consumption
    
    # Warm-start: Include housing maintenance recirculation in demand estimate
    housing_maintenance = total_wages * 0.30 * 0.30  # rent (~30% wages) × operating cost rate (30%)
    total_demand += housing_maintenance
    
    for f in firms
        # Revenue share proportional to employment share
        employment_share = length(f.employees) / n_to_employ
        
        # FIX: Use actual demand, not theoretical equilibrium
        firm_revenue = total_demand * employment_share
        equilibrium_sales = firm_revenue / f.price
        
        # Populate 3 periods of sales history
        f.sales_history = [equilibrium_sales * (1.0 + 0.02 * randn(rng)) for _ in 1:3]
        f.expected_demand = mean(f.sales_history)
        f.sales = f.expected_demand
        
        # Warm-start: initial inventory = 2.9 months (matches steady-state ~2.87)
        # Too much inventory (was 4mo) → inflated sales → firms over-hire → 0% unemployment
        # Too little → supply shortages → firm failures
        # 2 months provides adequate buffer without distorting demand signals
        f.inventory = f.expected_demand * params.init_inventory_months
    end
    
    #==========================================================================
    STEP 6: Initialize central bank and commercial bank
    ==========================================================================#
    total_deposits = sum(h.deposits for h in households)
    
    bank = CentralBank(
        reserves = total_deposits,  # Match total deposits
        loans_outstanding = 0.0,
        base_interest_rate = 0.05,
        deposit_rate = 0.04,
        lending_rate = 0.07,
        bad_debt = 0.0,
        money_supply = total_deposits  # Initial M1 = deposits
    )
    
    # Commercial bank - intermediates household savings to firm loans
    # Will be updated after assigning initial loans to firms
    commercial_bank = CommercialBank(
        deposits = total_deposits,          # Household deposits
        reserves = total_deposits * 0.15,   # 15% reserves initially
        loans_outstanding = 0.0,            # Will be set after initial loans
        capital = total_deposits * 0.10,    # 10% capital ratio
        loan_loss_provision = 0.0,
        reserve_ratio = 0.10,
        capital_requirement = 0.08,
        max_loan_to_value = 0.80,
        deposit_rate = 0.03,
        lending_rate = 0.07
    )
    
    #==========================================================================
    STEP 6b: Initialize firms with working capital loans
    Simulates an economy mid-cycle where ~30% of firms have outstanding loans
    ==========================================================================#
    n_firms_with_loans = max(1, round(Int, params.n_firms * params.init_loan_fraction))
    loan_firm_indices = shuffle(rng, 1:params.n_firms)[1:n_firms_with_loans]
    total_initial_loans = 0.0
    
    for i in loan_firm_indices
        f = firms[i]
        # Loan size tunable via params.init_loan_months (months of wage bill)
        wage_bill = length(f.employees) * f.wage_offer
        loan_amount = wage_bill * (params.init_loan_months * (0.5 + rand(rng)))
        
        f.loan_balance = loan_amount
        # Borrowing firms may have less cash (tunable)
        f.cash = f.cash * params.init_borrower_cash
        total_initial_loans += loan_amount
    end
    
    # Update commercial bank with initial loans
    commercial_bank.loans_outstanding = total_initial_loans
    # Loans create deposits (money creation), so adjust reserves
    commercial_bank.reserves = total_deposits * 0.15 - total_initial_loans * 0.10
    commercial_bank.reserves = max(commercial_bank.reserves, total_deposits * 0.05)  # Min 5% reserves
    
    # BUG 29 FIX: CentralBank no longer tracks individual firm loans.
    # It's monetary policy only. No need to set loans_outstanding here.
    bank.money_supply = total_deposits + total_initial_loans
    bank.loans_outstanding = 0.0  # CB is monetary policy only, not direct lending
    
    #==========================================================================
    STEP 7: Initialize unemployment fund with buffer
    ==========================================================================#
    # Buffer = 10% of total wages (can cover ~2.5 months at 40% replacement rate for 10% unemployed)
    unemployment_fund = UnemploymentFund(
        balance = total_wages * 0.1,
        benefit_rate = 0.4,           # 40% of avg wage
        contribution_rate = 0.02      # 2% payroll tax
    )
    
    #==========================================================================
    STEP 8: Initialize government
    ==========================================================================#
    # Estimate potential GDP as total wages at near-full employment
    potential_gdp = total_wages
    
    # Expected tax revenue at initialization
    expected_tax_revenue = total_wages * 0.22  # Income tax on wages (matches new rate)
    
    # FIX: Start with spending matching base_spending parameter
    # BUG 24 FIX: With inventory-aware production, unemployment is lower (~5%)
    # and the economy is more efficient. To match US spending/GDP (~22%),
    # base_spending increased to 20%. Income tax increased to 22% for balance.
    initial_spending = potential_gdp * 0.21
    
    # Start with small accumulated debt (simulates mid-cycle economy)
    initial_debt = potential_gdp * params.init_debt_multiplier
    
    government = Government(
        tax_revenue = expected_tax_revenue,  # Pre-populate with expected
        spending = initial_spending,         # Spending > revenue initially
        deficit = initial_spending - expected_tax_revenue,
        debt = initial_debt,                 # Start with existing debt
        income_tax_rate = 0.24,            # 24% income tax (BUG 31 FIX: from 22%, compensates for lower corp tax from depreciation)
        corporate_tax_rate = 0.12,         # 12% corporate tax
        base_spending = 0.20,              # 20% of potential GDP (BUG 24 FIX: from 16%, matches US ~22%)
        target_unemployment = 0.05,        # 5% natural rate
        spending_response = 10.0,           # +10% spending per 1pp above target
        potential_gdp = potential_gdp      # Remember initial potential GDP
    )
    # BUG 31 FIX: Income tax raised from 22% to 24% to compensate for lower corporate
    # tax revenue after depreciation was included in firm costs. Depreciation reduces
    # reported profits by ~75%, which dramatically lowers corporate tax revenue.
    # Revenue: 24% income tax on wages (~80% GDP) = ~19.2% + corp_tax ~0.7% = ~19.9% GDP.
    # At full employment: near-balanced, counter-cyclical in recessions.
    
    #==========================================================================
    Assign some firms as government contractors (Phase D: Multiplier Fix)
    ==========================================================================#
    # About 1/3 of firms become contractors
    n_contractors = max(1, params.n_firms ÷ 3)
    contractor_indices = shuffle(rng, 1:params.n_firms)[1:n_contractors]
    for i in contractor_indices
        firms[i].is_contractor = true
    end
    
    #==========================================================================
    STEP 9: Initialize Housing Sector
    ==========================================================================#
    avg_wage = total_wages / max(n_to_employ, 1)
    housing = HousingSector()
    initialize_housing!(housing, households, avg_wage)
    
    #==========================================================================
    Create and return Economy
    ==========================================================================#
    economy = Economy(
        households = households,
        firms = firms,
        bank = bank,
        commercial_bank = commercial_bank,
        unemployment_fund = unemployment_fund,
        government = government,
        housing = housing,
        step = 0
    )
    
    #==========================================================================
    Initialize job search state (Agent-Based Labor Market)
    ==========================================================================#
    initialize_job_search_state!(households, firms)

    # Re-apply sector wage premiums after job search state initialization
    # (initialize_job_search_state! resets wage_offer/posted_wage with its own dispersion)
    if sector_params.enabled
        for f in firms
            sc_match = filter(s -> s.name == f.sector, sector_params.sectors)
            if !isempty(sc_match)
                f.wage_offer *= sc_match[1].wage_premium
                f.posted_wage *= sc_match[1].wage_premium
            end
        end
        # Update household wages to match their employer's adjusted wage
        # and assign skill levels (log-normal within sector, creates within-sector inequality)
        firm_by_id = Dict(f.id => f for f in firms if f.is_active)
        for h in households
            h.skill_level = clamp(exp(randn(rng) * 0.3), 0.5, 2.0)
            if h.employed && h.employer_id !== nothing && haskey(firm_by_id, h.employer_id)
                h.wage = firm_by_id[h.employer_id].wage_offer * h.skill_level
            end
        end
    end

    return economy
end

#==============================================================================#
# Equilibrium Verification Function
#==============================================================================#

"""
    verify_initial_equilibrium(economy::Economy) -> Bool

Check that the economy is initialized near equilibrium.

# Checks Performed
1. Wages ≈ consumption capacity (ratio between 0.7 and 1.3)
2. Inventory coverage reasonable (0.5-5 months for all firms)
3. Employment rate > 90%

# Returns
`true` if all checks pass, `false` otherwise. Warnings are logged for failures.

# Example
```julia
economy = initialize_economy(params, rng)
@assert verify_initial_equilibrium(economy) "Economy not in equilibrium"
```
"""
function verify_initial_equilibrium(economy::Economy)
    households = economy.households
    firms = economy.firms
    
    all_passed = true
    
    #==========================================================================
    Check 1: Total wages ≈ Total consumption capacity
    ==========================================================================#
    # Total wages = what employed workers earn
    total_wages = sum(h.wage for h in households if h.employed)
    
    # Consumption capacity = what households could spend based on MPC and wealth
    # For employed: mpc * wage + small wealth draw
    # For unemployed: draw from wealth
    total_consumption_capacity = 0.0
    for h in households
        if h.employed
            # Employed: spend mpc of wage + small fraction of wealth
            total_consumption_capacity += h.mpc * h.wage + (1 - h.mpc) * h.wealth * 0.01
        else
            # Unemployed: spend from savings more aggressively
            avg_wage = total_wages / max(count(h2 -> h2.employed, households), 1)
            # They get unemployment benefits ≈ 40% of avg wage
            benefit = avg_wage * economy.unemployment_fund.benefit_rate
            total_consumption_capacity += h.mpc * benefit + (1 - h.mpc) * h.wealth * 0.02
        end
    end
    
    if total_wages > 0
        wage_consumption_ratio = total_consumption_capacity / total_wages
        if !(0.7 < wage_consumption_ratio < 1.3)
            @warn "Wages and consumption not balanced" ratio=wage_consumption_ratio
            all_passed = false
        end
    else
        @warn "No wages being paid!"
        all_passed = false
    end
    
    #==========================================================================
    Check 2: Inventory coverage reasonable (0.5-5 months)
    ==========================================================================#
    for f in firms
        if f.expected_demand > 0
            coverage = f.inventory / f.expected_demand
            if !(0.5 < coverage < 5.0)
                @warn "Firm has unreasonable inventory coverage" firm_id=f.id coverage_months=coverage
                all_passed = false
            end
        elseif length(f.employees) > 0
            # Firm has workers but no expected demand - should have some demand
            @warn "Firm with employees has zero expected demand" firm_id=f.id employees=length(f.employees)
            all_passed = false
        end
    end
    
    #==========================================================================
    Check 3: Employment rate > 90%
    ==========================================================================#
    n_employed = count(h -> h.employed, households)
    employment_rate = n_employed / length(households)
    
    if employment_rate < 0.90
        @warn "Initial employment too low" rate=employment_rate
        all_passed = false
    end
    
    return all_passed
end

#==============================================================================#
# Helper Functions
#==============================================================================#

"""
    mean(v::Vector{Float64}) -> Float64

Calculate arithmetic mean of a vector.
"""
function mean(v::Vector{Float64})
    isempty(v) && return 0.0
    return sum(v) / length(v)
end
