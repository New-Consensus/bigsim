# Initialization functions for starting economy in equilibrium

using Random
using Distributions
using CSV
using DataFrames

#==============================================================================#
# Sector-Aware Firm Generation
#==============================================================================#

"""
    generate_sector_firms(params::EconomyParams, rng::AbstractRNG)

Generate a list of (sector::Symbol, target_employees::Int) tuples describing
the firm composition when multi-sector mode is enabled.
"""
function generate_sector_firms(params::EconomyParams, rng::AbstractRNG)
    sp = params.sector_params
    
    n_employed = round(Int, params.n_households * params.init_employment_rate)
    
    # Calculate workers per sector
    n_private = round(Int, n_employed * sp.private_employment_share)
    n_nonprofit = round(Int, n_employed * sp.nonprofit_employment_share)
    n_government = round(Int, n_employed * sp.government_employment_share)
    n_contractor = round(Int, n_employed * sp.contractor_employment_share)
    n_self = round(Int, n_employed * sp.self_employed_share)
    n_religious = n_employed - n_private - n_nonprofit - n_government - n_contractor - n_self  # remainder
    
    firms_spec = Tuple{Symbol, Int}[]
    
    #=== PRIVATE SECTOR: heterogeneous size distribution ===#
    # SCALING FIX: The firm size template must scale with n_firms.
    # Previously, exactly 24 firms were hardcoded (2 anchor + 4 large + 8 medium + 10 small).
    # At 10K households, this produced ~1650 micro firms (2-5 employees each) to fill the
    # remaining workers, creating a death spiral: tiny firms can't cover fixed costs.
    #
    # New approach: Use n_firms to control the target number of private firms.
    # Distribute n_private workers across a scaled firm template that respects the
    # requested n_firms. The size distribution follows a Pareto-like shape:
    # ~8% anchor, ~16% large, ~32% medium, ~44% small/micro.
    
    # Calculate target number of private firms (exclude non-private sectors)
    # Non-private firms: nonprofit(5) + government(4) + contractor(4) + religious(3) + self_employed(n_self)
    n_nonprivate_firms = 5 + 4 + 4 + 3 + n_self
    n_target_private = max(10, params.n_firms - n_nonprivate_firms)
    
    private_sizes = Int[]
    
    # Scale firm counts by target number of private firms
    # SCALING FIX: Reduced micro share, increased small/medium to prevent mass
    # bankruptcy at larger scales. Micro firms can't survive demand fluctuations
    # and cascade into unemployment spirals.
    n_anchor = max(1, round(Int, n_target_private * 0.05))    # ~5% anchor firms
    n_large = max(2, round(Int, n_target_private * 0.12))     # ~12% large
    n_medium = max(3, round(Int, n_target_private * 0.30))    # ~30% medium
    n_small = max(4, round(Int, n_target_private * 0.35))     # ~35% small
    n_micro = n_target_private - n_anchor - n_large - n_medium - n_small  # ~18% micro
    n_micro = max(0, n_micro)
    
    # Average firm size (target)
    avg_target_size = n_private / max(n_target_private, 1)
    
    # Generate firm sizes in each bucket, scaled relative to avg_target_size
    # Anchor: 5-8× avg size
    for _ in 1:n_anchor
        size = round(Int, avg_target_size * (5.0 + 3.0 * rand(rng)))
        push!(private_sizes, max(10, size))
    end
    # Large: 2.5-5× avg size
    for _ in 1:n_large
        size = round(Int, avg_target_size * (2.5 + 2.5 * rand(rng)))
        push!(private_sizes, max(8, size))
    end
    # Medium: 1.0-2.5× avg size
    for _ in 1:n_medium
        size = round(Int, avg_target_size * (1.0 + 1.5 * rand(rng)))
        push!(private_sizes, max(5, size))
    end
    # Small: 0.4-1.0× avg size
    for _ in 1:n_small
        size = round(Int, avg_target_size * (0.4 + 0.6 * rand(rng)))
        push!(private_sizes, max(3, size))
    end
    # Micro: 0.4-0.8× avg size (at least 8 employees for viability)
    # SCALING FIX: Very small firms (<8 employees) can't survive demand fluctuations.
    # At 10K scale, hundreds of tiny firms die in early months, creating a cascading
    # unemployment spiral. Raising the floor to 8 prevents this.
    for _ in 1:n_micro
        size = round(Int, avg_target_size * (0.40 + 0.40 * rand(rng)))
        push!(private_sizes, max(8, size))
    end
    
    # Now scale all sizes proportionally to exactly match n_private workers
    current_total = sum(private_sizes)
    if current_total > 0 && current_total != n_private
        scale_factor = n_private / current_total
        private_sizes = [max(8, round(Int, s * scale_factor)) for s in private_sizes]
        
        # Fine-tune to hit exact target
        diff = n_private - sum(private_sizes)
        if diff > 0
            # Add workers to random firms
            for _ in 1:diff
                idx = rand(rng, 1:length(private_sizes))
                private_sizes[idx] += 1
            end
        elseif diff < 0
            # Remove workers from largest firms
            sort_perm = sortperm(private_sizes, rev=true)
            for _ in 1:abs(diff)
                for idx in sort_perm
                    if private_sizes[idx] > 2
                        private_sizes[idx] -= 1
                        break
                    end
                end
            end
        end
    end
    
    for s in private_sizes
        push!(firms_spec, (:private, max(s, 1)))
    end
    
    #=== NONPROFIT SECTOR ===#
    nonprofit_sizes = Int[]
    push!(nonprofit_sizes, round(Int, n_nonprofit * 0.42))   # large (hospital/clinic) ~42%
    push!(nonprofit_sizes, round(Int, n_nonprofit * 0.17))   # medium 1 (social services)
    push!(nonprofit_sizes, round(Int, n_nonprofit * 0.16))   # medium 2
    push!(nonprofit_sizes, round(Int, n_nonprofit * 0.08))   # small 1
    remaining_np = n_nonprofit - sum(nonprofit_sizes)
    push!(nonprofit_sizes, max(remaining_np, 1))              # small 2
    
    for s in nonprofit_sizes
        push!(firms_spec, (:nonprofit, max(s, 1)))
    end
    
    #=== GOVERNMENT SECTOR ===#
    government_sizes = Int[]
    push!(government_sizes, round(Int, n_government * 0.42))   # school district
    push!(government_sizes, round(Int, n_government * 0.28))   # city/county
    push!(government_sizes, round(Int, n_government * 0.17))   # state/fed offices
    remaining_gov = n_government - sum(government_sizes)
    push!(government_sizes, max(remaining_gov, 1))              # library/parks
    
    for s in government_sizes
        push!(firms_spec, (:government, max(s, 1)))
    end
    
    #=== RELIGIOUS SECTOR ===#
    religious_sizes = Int[]
    if n_religious >= 3
        # Split roughly evenly among 3 churches
        base = n_religious ÷ 3
        remainder_r = n_religious - base * 3
        for i in 1:3
            push!(religious_sizes, base + (i <= remainder_r ? 1 : 0))
        end
    elseif n_religious >= 1
        push!(religious_sizes, n_religious)
    else
        push!(religious_sizes, 1)  # At least 1 religious org
    end
    
    for s in religious_sizes
        push!(firms_spec, (:religious, max(s, 1)))
    end
    
    #=== CONTRACTOR SECTOR: ~55 workers in 4 firms ===#
    contractor_sizes = Int[]
    push!(contractor_sizes, round(Int, n_contractor * 0.36))  # defense/IT (20)
    push!(contractor_sizes, round(Int, n_contractor * 0.27))  # construction (15)
    push!(contractor_sizes, round(Int, n_contractor * 0.22))  # consulting (12)
    remaining_con = n_contractor - sum(contractor_sizes)
    push!(contractor_sizes, max(remaining_con, 1))             # facilities (8)
    for s in contractor_sizes
        push!(firms_spec, (:contractor, max(s, 1)))
    end
    
    #=== SELF-EMPLOYED: 13 individuals ===#
    for _ in 1:n_self
        push!(firms_spec, (:self_employed, 1))
    end
    
    return firms_spec
end

#==============================================================================#
# Main Initialization Function
#==============================================================================#

"""
    initialize_economy(params::EconomyParams, rng::AbstractRNG) -> Economy

Create a new economy initialized near equilibrium.

# Initialization Steps
1. Households created with log-normal wealth, MPC inversely correlated with wealth
2. Firms created with sector-aware heterogeneous sizes (or equal if sectors disabled)
3. Workers assigned to firms (near-full employment)
4. Sales history populated with 3 periods of equilibrium values
5. Initial inventory set to target months of expected sales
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
function initialize_economy(params::EconomyParams, rng::AbstractRNG; 
                            calibration_dir::String = "data/calibration/processed")
    #==========================================================================
    STEP 0: Load calibration data (Phase 2: Worker Heterogeneity)
    ==========================================================================#
    calibration = load_calibration_data(calibration_dir)
    @info "Loaded calibration data: $(calibration.total_occupations) occupations, $(calibration.total_industries) industries"
    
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
    
    # Pre-assign occupations based on employment distribution
    # (Phase 2: each worker has an occupation that determines their wage and AI exposure)
    occupation_assignments = [assign_occupation(calibration, rng) for _ in 1:params.n_households]
    
    #=== Phase 4: Assign wealth quintiles based on wealth ranking ===#
    # Sort households by wealth to determine quintile
    wealth_order = sortperm(wealth_values)  # Indices sorted by wealth (ascending)
    wealth_ranks = zeros(Float64, params.n_households)
    for (rank, idx) in enumerate(wealth_order)
        wealth_ranks[idx] = rank / params.n_households  # 0.0 = poorest, 1.0 = richest
    end
    
    # Pre-calculate investment wealth by quintile
    # Total investment pool = some multiple of total wealth (stocks are ~30% of household wealth)
    total_wealth = sum(wealth_values)
    total_investment_pool = total_wealth * 0.30  # Stocks ~30% of net worth
    
    # Count households per quintile
    quintile_counts = zeros(Int, 5)
    for i in 1:params.n_households
        q = assign_wealth_quintile(calibration, wealth_ranks[i])
        quintile_counts[q] += 1
    end
    
    for i in 1:params.n_households
        wealth = wealth_values[i]
        occupation = occupation_assignments[i]
        
        # Phase 4: Assign wealth quintile
        wealth_quintile = assign_wealth_quintile(calibration, wealth_ranks[i])
        
        # Phase 4: Calculate investment wealth based on quintile
        investment_wealth = get_investment_wealth(calibration, wealth_quintile,
                                                   total_investment_pool, 
                                                   quintile_counts[wealth_quintile], rng)
        
        # MPC now comes from wealth quintile calibration data (Phase 4)
        # Higher wealth quintile → lower MPC (wealthy save more)
        wq_data = get_wealth_quintile_data(calibration, wealth_quintile)
        base_mpc = wq_data.mpc_wage
        
        # Add small random variation
        mpc = clamp(base_mpc + randn(rng) * 0.03, 0.5, 0.95)
        
        # Reservation wage based on occupation wage distribution (Phase 2)
        # Set to roughly 80% of occupation median wage
        occupation_wage = get_occupation_wage(calibration, occupation, rng; 
                                              wage_scale=params.base_wage / 4000.0)
        reservation_wage = occupation_wage * (0.7 + 0.2 * rand(rng))
        
        # AI exposure and collar type from calibration data
        ai_exposure = get_ai_exposure(calibration, occupation)
        collar_type = get_collar_type(calibration, occupation)
        
        # === HOUSING CASCADE: INITIAL RENT TIER ===
        # Based on wealth quintile: Q4-Q5=premium, Q2-Q3=standard, Q1=budget
        initial_rent_tier = if wealth_quintile >= 4
            :premium
        elseif wealth_quintile >= 2
            :standard
        else
            :budget
        end
        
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
            months_unemployed = 0,
            occupation = occupation,
            ai_exposure = ai_exposure,
            collar_type = collar_type,  # :white, :blue, :mixed, or :special
            wealth_quintile = wealth_quintile,
            investment_wealth = investment_wealth,
            investment_income = 0.0,  # Will be calculated during simulation
            rent_tier = initial_rent_tier  # Housing cascade: rent tier based on wealth
        )
    end
    
    #==========================================================================
    STEP 2: Create firms — sector-aware or backward-compatible
    ==========================================================================#
    sp = params.sector_params
    use_sectors = sp.enable_sectors
    
    if use_sectors
        # Generate sector-aware firm specs
        firms_spec = generate_sector_firms(params, rng)
        n_firms_actual = length(firms_spec)
    else
        # Backward compatible: all private, equal sizes
        n_firms_actual = params.n_firms
        workers_per_firm_bc = round(Int, params.n_households * params.init_employment_rate) ÷ params.n_firms
        firms_spec = [(:private, workers_per_firm_bc) for _ in 1:params.n_firms]
    end
    
    firms = Vector{Firm}(undef, n_firms_actual)
    
    for i in 1:n_firms_actual
        sector, target_emp = firms_spec[i]
        
        # Productivity has small random variation (±10%)
        productivity = params.base_productivity * (0.9 + 0.2 * rand(rng))
        
        # Markup varies by sector
        if sector == :private
            markup = params.base_markup * (0.95 + 0.1 * rand(rng))  # Tighter range around target
        elseif sector == :contractor
            markup = params.base_markup * (0.95 + 0.1 * rand(rng))  # Tighter range (contractors same as private)
        elseif sector == :self_employed
            markup = 0.10  # Self-employed: lower markup
        else
            markup = 0.0  # Non-private firms are not profit-maximizing
        end
        
        # Wage multiplier based on sector
        wage_mult = if sector == :nonprofit
            sp.nonprofit_wage_mult
        elseif sector == :government
            sp.government_wage_mult
        elseif sector == :religious
            sp.religious_wage_mult
        elseif sector == :contractor
            sp.contractor_wage_mult
        elseif sector == :self_employed
            sp.self_employed_wage_mult
        else
            sp.private_wage_mult
        end
        
        wage_offer = params.base_wage * wage_mult
        
        # Price = marginal_cost * (1 + markup)
        marginal_cost = wage_offer / productivity
        price = marginal_cost * (1 + markup)
        
        # Capital stock calculation
        initial_capital = target_emp * params.base_productivity / 0.5 * 1.2  # 20% buffer
        capital = initial_capital * (0.9 + 0.2 * rand(rng))
        
        # Cash varies by sector
        # SCALING FIX: Private/contractor firm cash must scale with firm size.
        # Previously used flat `params.initial_firm_cash` (500) regardless of size.
        # A 100-employee firm needs much more working capital than a 5-employee firm.
        # Use 3 months of wage bill as starting cash (consistent with loan sizing).
        if sector == :self_employed
            firm_cash = params.base_wage * 2.0  # Self-employed: ~2 months of base wage as cash (~$4,150)
        elseif sector == :contractor
            firm_cash = max(params.initial_firm_cash, wage_offer * target_emp * 12.0)
        elseif sector != :private
            firm_cash = wage_offer * target_emp * 24.0  # Non-private: 24 months wages
        else
            # INIT FIX: 12 months of wage bill as starting cash.
            # Firms need cash runway to survive the initialization demand
            # calibration period (first ~24 months) without going insolvent.
            firm_cash = max(params.initial_firm_cash, wage_offer * target_emp * 12.0)
        end
        
        # Phase 3: Assign NAICS industry to private-sector firms
        naics_industry = 0
        occupation_mix = Float64[]
        if sector in (:private, :contractor, :self_employed)
            naics_industry = assign_industry(calibration, rng)
            occupation_mix = get_industry_occupation_mix(calibration, naics_industry)
        end
        
        firms[i] = Firm(
            id = i,
            cash = firm_cash,
            age = 0,
            employees = Int[],
            target_employees = 0,  # Will be set after worker assignment
            wage_offer = wage_offer,
            price = price,
            productivity = productivity,
            markup = markup,
            capital_stock = capital,
            capital_utilization = 0.72,  # Warm-start: matches steady-state ~72.4%
            investment = 0.0,
            investment_loan = 0.0,
            retained_earnings = (sector == :private || sector == :contractor) ? firm_cash * params.init_retained_earnings : 0.0,
            production_capacity = 0.0,  # Will be calculated
            capacity_utilization = 0.0,
            inventory = sector == :private ? 0.0 : 0.0,  # Will be set after equilibrium calculation (private only)
            sales = 0.0,
            sales_history = Float64[],  # Will be populated
            expected_demand = sector == :private ? 0.0 : 0.0,  # Non-private: no demand
            revenue = 0.0,
            costs = 0.0,
            profit = 0.0,
            profit_history = Float64[],
            loan_balance = 0.0,
            interest_due = 0.0,
            months_insolvent = 0,
            sector = sector,
            govt_contract_share = sector == :contractor ? 0.6 : 0.0,
            naics_industry = naics_industry,
            occupation_mix = occupation_mix,
            is_contractor = sector == :contractor,  # DEPRECATED: kept for backward compat
            is_active = true
        )
    end
    
    #==========================================================================
    STEP 3: Assign workers to firms (near-full employment)
    ==========================================================================#
    # Warm-start: employment rate tunable via params.init_employment_rate
    n_to_employ = min(params.n_households, round(Int, params.n_households * params.init_employment_rate))
    
    # Shuffle households for random assignment
    shuffled_indices = shuffle(rng, 1:params.n_households)
    
    # Assign workers to firms based on target sizes from firms_spec
    worker_idx = 1
    for (i, f) in enumerate(firms)
        _, target_emp = firms_spec[i]
        n_workers = min(target_emp, n_to_employ - worker_idx + 1)
        n_workers = max(0, n_workers)
        
        for _ in 1:n_workers
            if worker_idx > params.n_households
                break
            end
            h_idx = shuffled_indices[worker_idx]
            h = households[h_idx]
            
            h.employed = true
            h.employer_id = f.id  # All firms use their actual firm ID
            
            # Phase 2: Set wage based on occupation distribution
            # Worker's wage reflects their occupation + firm's wage multiplier
            occupation_wage = get_occupation_wage(calibration, h.occupation, rng;
                                                  wage_scale=params.base_wage / 4000.0)
            # Apply sector wage multiplier
            sector_mult = if f.sector == :nonprofit
                params.sector_params.nonprofit_wage_mult
            elseif f.sector == :government
                params.sector_params.government_wage_mult
            elseif f.sector == :religious
                params.sector_params.religious_wage_mult
            elseif f.sector == :contractor
                params.sector_params.contractor_wage_mult
            elseif f.sector == :self_employed
                params.sector_params.self_employed_wage_mult
            else
                params.sector_params.private_wage_mult
            end
            
            h.wage = occupation_wage * sector_mult
            h.months_unemployed = 0
            push!(f.employees, h.id)
            
            worker_idx += 1
        end
        
        f.target_employees = length(f.employees)
        f.initial_employees = length(f.employees)  # Phase 4: record initial headcount for grant stability
    end
    
    # Remaining households are unemployed
    for idx in worker_idx:params.n_households
        h_idx = shuffled_indices[idx]
        h = households[h_idx]
        h.employed = false
        h.employer_id = nothing
        h.wage = 0.0
        h.months_unemployed = 1  # Start with some unemployment history
        h.labor_status = :unemployed
    end
    
    # Set labor_status for employed households
    for idx in 1:(worker_idx - 1)
        h_idx = shuffled_indices[idx]
        households[h_idx].labor_status = :employed
    end
    
    #==========================================================================
    STEP 3b: Initialize labor force non-participants (Phase 13: Labor Force Participation)
    Convert some households to :caregiver and :discouraged.
    Caregivers come from the employed pool (they left jobs).
    Discouraged come from the unemployed pool (they gave up looking).
    Selection is random (NOT income-biased per Zack's constraint).
    ==========================================================================#
    
    n_caregiver_target = round(Int, params.n_households * 0.07)  # 7% caregivers
    n_discouraged_target = round(Int, params.n_households * 0.03)  # 3% discouraged
    
    # Convert some employed → caregiver (they left the workforce)
    employed_hh_indices = [shuffled_indices[idx] for idx in 1:(worker_idx - 1)]
    shuffle!(rng, employed_hh_indices)
    n_to_caregiver = min(n_caregiver_target, length(employed_hh_indices))
    
    for i in 1:n_to_caregiver
        h_idx = employed_hh_indices[i]
        h = households[h_idx]
        h.labor_status = :caregiver
        h.prior_wage = h.wage  # Record wage for stats
        # NOTE: Household stays employed — partner still works at the firm.
        # Only labor_status changes for reporting purposes.
    end
    
    # Convert some unemployed → discouraged (they gave up looking)
    unemployed_hh_indices = Int[]
    for idx in worker_idx:params.n_households
        h_idx = shuffled_indices[idx]
        if households[h_idx].labor_status == :unemployed
            push!(unemployed_hh_indices, h_idx)
        end
    end
    shuffle!(rng, unemployed_hh_indices)
    n_to_discouraged = min(n_discouraged_target, length(unemployed_hh_indices))
    
    for i in 1:n_to_discouraged
        h_idx = unemployed_hh_indices[i]
        h = households[h_idx]
        h.labor_status = :discouraged
        h.months_unemployed = 6 + rand(rng, 0:12)  # Already been out 6-18 months
    end
    
    _n_emp_init = count(h -> h.employed, households)
    _n_unemp_init = count(h -> h.labor_status == :unemployed, households)
    _n_cg_init = count(h -> h.labor_status == :caregiver, households)
    _n_dc_init = count(h -> h.labor_status == :discouraged, households)
    @info "Initialized labor force (Phase 13): $_n_cg_init caregivers, $_n_dc_init discouraged, " *
          "$_n_emp_init employed, $_n_unemp_init unemployed"
    
    #==========================================================================
    STEP 4 & 5: Initialize sales history and inventory (PRIVATE FIRMS ONLY)
    ==========================================================================#
    # Calculate ACTUAL expected demand including ALL sources
    total_wages = sum(length(f.employees) * f.wage_offer for f in firms)
    
    # Total wages from private firms only (for demand estimation on private firms)
    private_firms_init = filter(f -> f.sector in (:private, :contractor, :self_employed), firms)
    n_private_employed = sum(length(f.employees) for f in private_firms_init)
    n_total_employed = sum(length(f.employees) for f in firms)
    
    # 1. Household consumption (from ALL wages, spent at private firms)
    # Estimate household consumption for demand initialization.
    # In the simulation, h.income = wage - tax - NP_fees - rent. The consumption
    # function uses MPC × h.income + wealth_draw. Must match actual drains.
    avg_wage_init = total_wages / max(n_total_employed, 1)
    income_tax_rate = 0.22   # Match government initialization (was 0.16, caused structural deficit)
    rent_rate = 0.30  # Rent as fraction of avg wage
    np_fee_rate = 0.03  # Approximate NP fee burden
    # Income drains: tax + rent + NP fees
    effective_disposable_rate = 1.0 - income_tax_rate - rent_rate - np_fee_rate
    effective_disposable_rate = max(0.30, effective_disposable_rate)  # Floor at 30%
    after_drain_wages = total_wages * effective_disposable_rate
    avg_mpc = sum(h.mpc for h in households) / length(households)
    household_consumption = after_drain_wages * avg_mpc
    
    # 2. Government spending (21% of GDP, matches steady-state ~20.76%)
    govt_spending = total_wages * 0.20  # Match base_spending
    
    # 3. Investment demand (estimate ~5% of GDP from retained earnings + loans)
    investment_demand = total_wages * 0.05
    
    # Total demand = all three sources
    total_demand = household_consumption + govt_spending + investment_demand
    
    # Also add wealth-based consumption (households spend from savings too)
    # Match actual formula: wealth_draw = (1-MPC) * wealth * 0.055
    total_wealth = sum(h.wealth for h in households)
    wealth_consumption = (1.0 - avg_mpc) * total_wealth * 0.055  # Matches step.jl wealth_draw
    total_demand += wealth_consumption
    
    # Warm-start: Include housing maintenance recirculation in demand estimate
    housing_maintenance = total_wages * rent_rate * 0.30  # rent × operating cost rate (30%)
    total_demand += housing_maintenance
    
    # Add landlord profit recirculation (70% of rent → wealthy households → consumption)
    # Wealthy landlords have lower MPC (~0.55), and they also pay tax and rent on this income
    # Net recirculation to goods market is modest
    landlord_profit = total_wages * rent_rate * 0.70
    landlord_consumption = landlord_profit * 0.25  # Low effective recirculation rate (wealth effect mostly)
    total_demand += landlord_consumption
    
    for f in firms
        if f.sector in (:private, :contractor, :self_employed)
            # Revenue share proportional to employment share (among private-like firms)
            employment_share = length(f.employees) / max(n_private_employed, 1)
            
            # Private firms receive all goods demand
            firm_revenue = total_demand * employment_share
            equilibrium_sales = firm_revenue / f.price
            
            # Populate 3 periods of sales history
            f.sales_history = [equilibrium_sales * (1.0 + 0.02 * randn(rng)) for _ in 1:3]
            f.expected_demand = mean(f.sales_history)
            f.sales = f.expected_demand
            
            # Warm-start: initial inventory
            f.inventory = f.expected_demand * params.init_inventory_months
        else
            # Non-private firms: no inventory, no sales history, no expected demand
            f.inventory = 0.0
            f.expected_demand = 0.0
            f.sales_history = Float64[]
            f.sales = 0.0
        end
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
    STEP 6b: Initialize PRIVATE firms with working capital loans
    Simulates an economy mid-cycle where ~30% of private firms have outstanding loans
    ==========================================================================#
    private_firm_indices = [i for i in 1:n_firms_actual if firms[i].sector in (:private, :contractor)]
    n_private_firms = length(private_firm_indices)
    n_firms_with_loans = max(1, round(Int, n_private_firms * params.init_loan_fraction))
    loan_firm_indices = shuffle(rng, private_firm_indices)[1:min(n_firms_with_loans, n_private_firms)]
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
    commercial_bank.working_capital_loans_outstanding = total_initial_loans
    commercial_bank.investment_loans_outstanding = 0.0
    commercial_bank.reserves = total_deposits * 0.15 - total_initial_loans * 0.10
    commercial_bank.reserves = max(commercial_bank.reserves, total_deposits * 0.05)  # Min 5% reserves
    
    bank.money_supply = total_deposits + total_initial_loans
    bank.loans_outstanding = 0.0  # CB is monetary policy only, not direct lending
    
    #==========================================================================
    STEP 7: Initialize unemployment fund with buffer
    ==========================================================================#
    # Buffer = 10% of total wages
    unemployment_fund = UnemploymentFund(
        balance = total_wages * 0.1,
        benefit_rate = 0.4,           # 40% of avg wage
        contribution_rate = 0.02      # 2% payroll tax
    )
    
    #==========================================================================
    STEP 8: Initialize government
    ==========================================================================#
    potential_gdp = total_wages
    expected_tax_revenue = total_wages * 0.22
    initial_spending = potential_gdp * 0.20  # Match base_spending
    initial_debt = potential_gdp * params.init_debt_multiplier
    
    government = Government(
        tax_revenue = expected_tax_revenue,
        spending = initial_spending,
        deficit = initial_spending - expected_tax_revenue,
        debt = initial_debt,
        income_tax_rate = 0.22,     # 22% effective rate (US: ~15% federal + ~5% state/local + FICA)
        corporate_tax_rate = 0.15,  # 15% corporate tax (US: 21% statutory, ~14% effective)
        base_spending = 0.20,       # 20% of potential GDP
        target_unemployment = 0.05,
        spending_response = 9.0,    # Match Government default stabilizer strength
        potential_gdp = potential_gdp
    )
    
    #==========================================================================
    Assign some PRIVATE firms as government contractors (DEPRECATED)
    # NOTE: In the 6-sector model, contractors are their own sector.
    # This legacy code marks some private firms as is_contractor for backward compat.
    ==========================================================================#
    pure_private_indices = [i for i in 1:n_firms_actual if firms[i].sector == :private]
    n_private_pure = length(pure_private_indices)
    n_contractors_legacy = max(1, n_private_pure ÷ 3)
    contractor_legacy_indices = shuffle(rng, pure_private_indices)[1:min(n_contractors_legacy, n_private_pure)]
    for i in contractor_legacy_indices
        firms[i].is_contractor = true
    end
    
    #==========================================================================
    STEP 9: Initialize Housing Sector
    ==========================================================================#
    avg_wage = total_wages / max(n_total_employed, 1)
    housing = HousingSector()
    initialize_housing!(housing, households, avg_wage)
    
    #==========================================================================
    STEP 10: Initialize Stock Market (Phase 6)
    ==========================================================================#
    # Initial "earnings" for stock market = private-sector revenue × normalized margin
    # This matches the calculation used in step.jl Phase 13c
    private_firms_for_stocks = filter(f -> f.sector in (:private, :contractor, :self_employed), firms)
    
    # Use equilibrium revenue from initialization (set in Step 4/5)
    initial_private_revenue = sum(f.revenue for f in private_firms_for_stocks; init=0.0)
    
    # If revenue not set yet, estimate from expected sales × price
    if initial_private_revenue <= 0
        initial_private_revenue = sum(
            f.expected_demand * f.price
            for f in private_firms_for_stocks; init=0.0
        )
    end
    
    # Earnings proxy = revenue × 10% normalized margin (matches step.jl)
    initial_corporate_earnings = initial_private_revenue * 0.10
    initial_corporate_earnings = max(initial_corporate_earnings, 100.0)  # Floor
    
    stock_market = StockMarket()
    initialize_stock_market!(stock_market, initial_corporate_earnings)
    
    #==========================================================================
    STEP 11: Initialize Housing Market (Phase 7)
    ==========================================================================#
    # Calculate median income for housing market initialization
    employed_hh_init = filter(h -> h.employed, households)
    median_income = if !isempty(employed_hh_init)
        sorted_wages = sort([h.wage for h in employed_hh_init])
        sorted_wages[length(sorted_wages) ÷ 2]  # Median
    else
        avg_wage
    end
    
    housing_market = HousingMarket()
    initialize_housing_market!(housing_market, median_income, HousingMarketParams())
    
    # Initialize homeownership at ~65% with realistic LTV distribution
    # Homeownership correlates with wealth quintile and employment
    n_homeowners_target = round(Int, params.n_households * 0.65)
    
    # Sort households by wealth (wealthier more likely to own)
    sorted_hh_by_wealth = sort(collect(enumerate(households)), by=x->x[2].wealth, rev=true)
    
    # Assign homeownership - top 65% by wealth become homeowners
    # But with some randomization to avoid perfect correlation
    homeowner_pool = Int[]
    for (i, (idx, h)) in enumerate(sorted_hh_by_wealth)
        # Higher wealth = higher probability of ownership
        # Top 20% (Q5): 90% ownership
        # Q4: 80%, Q3: 70%, Q2: 60%, Q1 (bottom 20%): 40%
        ownership_prob = if i <= params.n_households * 0.2
            0.90
        elseif i <= params.n_households * 0.4
            0.80
        elseif i <= params.n_households * 0.6
            0.70
        elseif i <= params.n_households * 0.8
            0.60
        else
            0.40
        end
        
        if rand(rng) < ownership_prob && length(homeowner_pool) < n_homeowners_target
            push!(homeowner_pool, idx)
        end
    end
    
    # Fill remaining slots if needed
    remaining_indices = setdiff(1:params.n_households, homeowner_pool)
    shuffle!(rng, remaining_indices)
    while length(homeowner_pool) < n_homeowners_target && !isempty(remaining_indices)
        push!(homeowner_pool, pop!(remaining_indices))
    end
    
    # Initialize homeowners with mortgages
    # LTV distribution:
    # - New buyers (first 5 years): 80-95% LTV
    # - Established (5-15 years): 50-80% LTV  
    # - Long-term (15+ years): 20-50% LTV
    # - Paid off: 0% LTV
    housing_market_params_init = HousingMarketParams()
    
    for idx in homeowner_pool
        h = households[idx]
        
        # Determine "tenure" category (simulated years of ownership)
        # Wealthier households tend to be more established owners
        tenure_roll = rand(rng)
        wealth_factor = h.wealth / max(params.initial_wealth, 1.0)
        
        # Adjust tenure probability by wealth (wealthier = longer tenure)
        if tenure_roll < 0.15 + 0.10 * wealth_factor
            # Paid off (20% for wealthy, 15% for avg)
            ltv = 0.0
        elseif tenure_roll < 0.35 + 0.15 * wealth_factor
            # Long-term owner: 20-50% LTV
            ltv = 0.20 + rand(rng) * 0.30
        elseif tenure_roll < 0.65 + 0.10 * wealth_factor
            # Established owner: 50-80% LTV (MEDIAN ~60%)
            ltv = 0.50 + rand(rng) * 0.30
        else
            # New buyer: 80-95% LTV
            ltv = 0.80 + rand(rng) * 0.15
        end
        
        # Home value based on income and market
        annual_income = h.wage * 12
        if annual_income <= 0
            annual_income = median_income * 12  # Use median for unemployed
        end
        
        # Home value = 3-5× annual income (varies by wealth)
        price_to_income_mult = 3.0 + rand(rng) * 2.0  # 3-5×
        h.home_value = annual_income * price_to_income_mult
        
        # Set mortgage based on LTV
        h.mortgage_balance = h.home_value * ltv
        h.ltv = ltv
        h.home_equity = h.home_value - h.mortgage_balance
        
        # Calculate monthly payment
        if h.mortgage_balance > 0
            h.mortgage_payment = calculate_mortgage_payment(
                h.mortgage_balance,
                housing_market_params_init.mortgage_rate,
                housing_market_params_init.mortgage_term_years
            )
        else
            h.mortgage_payment = 0.0
        end
        
        h.months_delinquent = 0
    end
    
    # Update housing market aggregate statistics
    homeowners = filter(h -> h.home_value > 0, households)
    housing_market.total_home_equity = sum(h.home_equity for h in homeowners; init=0.0)
    housing_market.total_mortgage_debt = sum(h.mortgage_balance for h in homeowners; init=0.0)
    housing_market.homeownership_rate = length(homeowners) / params.n_households
    
    if !isempty(homeowners)
        housing_market.avg_ltv = sum(h.ltv for h in homeowners) / length(homeowners)
        housing_market.median_home_value = begin
            sorted_values = sort([h.home_value for h in homeowners])
            sorted_values[length(sorted_values) ÷ 2]
        end
    end
    
    @info "Initialized housing market: $(round(housing_market.homeownership_rate * 100, digits=1))% ownership, avg LTV=$(round(housing_market.avg_ltv * 100, digits=1))%"
    
    #==========================================================================
    STEP 12: Initialize Banking Sector (Phase 10)
    
    Create 13 real US banks + Regional Banks aggregate, each with:
    - Market share based on actual banking sector data
    - Portion of mortgages and firm loans proportional to share
    - Initial capital ratio at healthy 10%
    ==========================================================================#
    total_mortgage_debt_init = sum(h.mortgage_balance for h in households; init=0.0)
    total_firm_debt_init = sum(total_debt(f) for f in firms if f.is_active; init=0.0)
    
    banking_sector = BankingSector()
    initialize_banking_sector!(banking_sector, total_mortgage_debt_init, total_firm_debt_init)
    
    bank_stats = banking_statistics(banking_sector)
    @info "Initialized banking sector (Phase 10): 14 banks, total assets=\$$(round(bank_stats.total_assets, digits=0)), " *
          "avg capital ratio=$(round(bank_stats.avg_capital_ratio * 100, digits=1))%"
    
    #==========================================================================
    Create and return Economy
    ==========================================================================#
    # Compute baseline average price for demand price elasticity
    _sum_prices_init = sum(f.price for f in firms)
    _baseline_avg_price = length(firms) > 0 ? _sum_prices_init / length(firms) : 1.0

    economy = Economy(
        households = households,
        firms = firms,
        bank = bank,
        commercial_bank = commercial_bank,
        banking_sector = banking_sector,
        unemployment_fund = unemployment_fund,
        government = government,
        housing = housing,
        housing_market = housing_market,
        stock_market = stock_market,
        govt_spending_flow = GovtSpendingFlow(),
        baseline_avg_price = _baseline_avg_price,
        step = 0,
        ai_disruption = AIDisruptionParams()  # Default: disabled
    )
    
    #==========================================================================
    Initialize job search state (Agent-Based Labor Market)
    ==========================================================================#
    initialize_job_search_state!(households, firms)
    
    #==========================================================================
    STEP 10a: Initialize Share Holdings (Phase 9: Individual Investment Tracking)
    #
    # Convert existing investment_wealth to shares at the initial index price.
    # This simulates households who already own stocks when the simulation starts.
    # 
    # Key design decision: We give existing investors "tenure" by setting their
    # cost_basis BELOW current value. This means:
    # - Long-term (wealthy) investors have lower cost_basis → positive unrealized gains
    # - Recent (poorer) investors have cost_basis closer to current → smaller gains
    # 
    # In a 30% crash, early investors are still up (they "bought" when index was lower),
    # while late investors get wiped out (they "bought" near the peak).
    ==========================================================================#
    
    share_price = get_share_price(stock_market)  # Currently 100 (index starts at 100)
    
    for h in households
        if h.investment_wealth > 0
            # Convert investment_wealth to shares at current price
            h.shares_held = h.investment_wealth / share_price
            
            # Assign "entry price" based on wealth quintile to simulate tenure
            # Wealthier households entered earlier (when prices were lower)
            # This creates the desired differentiated crash impact:
            # - Q5 (rich, long-term): "bought" at index ~40-60 → big buffer against crash
            # - Q4: "bought" at index ~50-70 
            # - Q3: "bought" at index ~60-80
            # - Q2: "bought" at index ~70-90
            # - Q1 (poor, recent): "bought" at index ~80-100 → vulnerable to crash
            #
            # A 30% crash drops index from 100 to 70:
            # - Q5 cost_basis ~50: still up 40% (70/50 = 1.4)
            # - Q3 cost_basis ~70: break even
            # - Q1 cost_basis ~90: down 22% (70/90 = 0.78)
            
            base_entry_price = if h.wealth_quintile == 5
                share_price * (0.40 + 0.20 * rand(rng))  # 40-60% of current
            elseif h.wealth_quintile == 4
                share_price * (0.50 + 0.20 * rand(rng))  # 50-70%
            elseif h.wealth_quintile == 3
                share_price * (0.60 + 0.20 * rand(rng))  # 60-80%
            elseif h.wealth_quintile == 2
                share_price * (0.70 + 0.20 * rand(rng))  # 70-90%
            else  # Q1
                share_price * (0.80 + 0.20 * rand(rng))  # 80-100%
            end
            
            h.cost_basis = h.shares_held * base_entry_price
            h.unrealized_gain = h.investment_wealth - h.cost_basis
        else
            h.shares_held = 0.0
            h.cost_basis = 0.0
            h.unrealized_gain = 0.0
        end
    end
    
    # Log share distribution
    total_shares = sum(h.shares_held for h in households)
    total_cost_basis = sum(h.cost_basis for h in households)
    total_unrealized = sum(h.unrealized_gain for h in households)
    n_shareholders = count(h -> h.shares_held > 0, households)
    
    @info "Initialized investment tracking (Phase 9): $n_shareholders shareholders, " *
          "total shares=$(round(total_shares, digits=1)), " *
          "avg unrealized gain=$(round(100 * total_unrealized / max(total_cost_basis, 1), digits=1))%"
    
    #==========================================================================
    STEP 10: Pre-populate "previous step" lookback values
    ==========================================================================#
    
    # --- Firm-level lookback values ---
    for f in firms
        if f.sector in (:private, :contractor, :self_employed)
            # Estimate equilibrium revenue and profit
            employment_share = length(f.employees) / max(n_private_employed, 1)
            eq_revenue = total_demand * employment_share
            eq_wage_bill = length(f.employees) * f.wage_offer
            # Match step.jl profit calculation: depreciation_rate * capital_cost_per_unit
            # capital_cost_per_unit = wage_offer * 0.12 (matches step.jl Phase 13)
            depreciation_charge = f.capital_stock * 0.01 * (f.wage_offer * 0.12)
            eq_costs = eq_wage_bill + depreciation_charge
            eq_profit = eq_revenue - eq_costs
            
            f.revenue = eq_revenue
            f.costs = eq_costs
            f.profit = eq_profit
            
            f.profit_history = [eq_profit * (1.0 + 0.02 * randn(rng)) for _ in 1:6]
            
            f.posted_wage = f.wage_offer
            
            labor_output = length(f.employees) * f.productivity
            capital_output = f.capital_stock * 0.5
            potential = min(labor_output, capital_output)
            f.capacity_utilization = 0.72
            f.production_capacity = potential
        else
            # Non-private firms: minimal lookback
            eq_wage_bill = length(f.employees) * f.wage_offer
            f.revenue = 0.0
            f.costs = eq_wage_bill
            f.profit = 0.0  # Non-private: no profit
            f.profit_history = [0.0 for _ in 1:6]
            f.posted_wage = f.wage_offer
            
            labor_output = length(f.employees) * f.productivity
            capital_output = f.capital_stock * 0.5
            potential = min(labor_output, capital_output)
            f.capacity_utilization = 0.72
            f.production_capacity = potential
        end
    end
    
    # --- Phase 5: Initialize prev_contract_revenue for contractors ---
    # Estimate initial contract revenue from govt spending allocation
    initial_govt_spending = government.spending
    initial_contract_pool = initial_govt_spending * sp.govt_contracts_share
    contractor_firms_init = filter(f -> f.sector == :contractor, firms)
    total_contractor_cap = sum(length(f.employees) * f.productivity for f in contractor_firms_init; init=1.0)
    for f in contractor_firms_init
        firm_cap = length(f.employees) * f.productivity
        f.prev_contract_revenue = initial_contract_pool * (firm_cap / total_contractor_cap)
    end
    for h in households
        if h.employed
            h.months_at_job = 3 + rand(rng, 0:12)  # Random tenure 3-15 months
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
2. Inventory coverage reasonable (0.5-5 months for all private firms)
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
    total_wages = sum(h.wage for h in households if h.employed)
    
    total_consumption_capacity = 0.0
    for h in households
        if h.employed
            total_consumption_capacity += h.mpc * h.wage + (1 - h.mpc) * h.wealth * 0.01
        else
            avg_wage = total_wages / max(count(h2 -> h2.employed, households), 1)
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
    Check 2: Inventory coverage reasonable (0.5-5 months) — PRIVATE firms only
    ==========================================================================#
    for f in firms
        if f.sector ∉ (:private, :contractor, :self_employed)
            continue  # Non-private firms have no inventory
        end
        if f.expected_demand > 0
            coverage = f.inventory / f.expected_demand
            if !(0.5 < coverage < 5.0)
                @warn "Firm has unreasonable inventory coverage" firm_id=f.id coverage_months=coverage
                all_passed = false
            end
        elseif length(f.employees) > 0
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
