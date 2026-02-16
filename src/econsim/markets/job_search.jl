# Agent-Based Job Search for economic simulation
# Implements decentralized job search, wage posting, and job-to-job transitions

using Random

#==============================================================================#
# Firm Collar Classification (for Professional Pride Friction)
#==============================================================================#

"""
    MACRO_CATEGORY_COLLAR_TYPE

Collar type for each of the 8 macro occupation categories.
Order: [mgmt_prof, edu_health, support_svc, office_admin, sales_svc, construction, prod_trans, other]
"""
const MACRO_CATEGORY_COLLAR_TYPE = Symbol[
    :white,   # mgmt_prof - management + professional
    :mixed,   # edu_health - education + healthcare (has both white and blue)
    :blue,    # support_svc - personal services (often blue-collar)
    :white,   # office_admin - clerical/administrative (white-collar)
    :mixed,   # sales_svc - sales can be either
    :blue,    # construction - manual labor
    :blue,    # prod_trans - production + transport
    :mixed    # other - mixed
]

"""
    get_firm_collar_type(f::Firm) -> Symbol

Determine the primary collar type of a firm based on its occupation mix.

Returns :white, :blue, or :mixed based on majority occupation type.
"""
function get_firm_collar_type(f::Firm)::Symbol
    if isempty(f.occupation_mix)
        return :mixed  # Unknown
    end
    
    white_collar_share = 0.0
    blue_collar_share = 0.0
    
    for (i, share) in enumerate(f.occupation_mix)
        if i <= length(MACRO_CATEGORY_COLLAR_TYPE)
            collar = MACRO_CATEGORY_COLLAR_TYPE[i]
            if collar == :white
                white_collar_share += share
            elseif collar == :blue
                blue_collar_share += share
            end
            # :mixed and :special are neutral
        end
    end
    
    if white_collar_share > 0.5
        return :white
    elseif blue_collar_share > 0.5
        return :blue
    else
        return :mixed
    end
end

"""
    collar_type_matches(worker_collar::Symbol, firm_collar::Symbol) -> Bool

Check if a worker's collar type matches what a firm offers.

Returns true if:
- Worker is :mixed or :special (flexible)
- Firm is :mixed (flexible)
- Both are the same specific type
"""
function collar_type_matches(worker_collar::Symbol, firm_collar::Symbol)::Bool
    # Flexible workers match anything
    if worker_collar in (:mixed, :special)
        return true
    end
    
    # During pride holdout, matching is STRICT:
    # White-collar workers ONLY match white-collar firms
    # Blue-collar workers ONLY match blue-collar firms
    # Mixed firms do NOT satisfy pride holdout (they have manual labor positions)
    # This is intentionally restrictive — the whole point of pride friction
    # is that professionals refuse to take jobs "beneath" them
    return worker_collar == firm_collar
end

#==============================================================================#
# Job Search Phase
#==============================================================================#

"""
    run_job_search!(
        households::Vector{Household},
        firms::Vector{Firm},
        params::JobSearchParams;
        rng::AbstractRNG = Random.default_rng()
    )

Execute the agent-based job search phase.

# Algorithm
1. **Worker Search**: Each worker decides whether to search based on status
2. **Sampling**: Searching workers sample K random firms and observe posted wages
3. **Quit Decisions**: Employed workers quit if they find sufficiently better offers
4. **Vacancy Creation**: Quits create vacancies at the old firm
5. **Immediate Matching**: Quitters immediately join the new firm (simplified)

# Modifies
- `households[i].best_outside_offer`: Best wage found
- `households[i].quit_this_period`: Flag for quitters
- `households[i].searching`: Whether searched this period
- `firms[j].quits_this_period`: Number of workers who quit
- `firms[j].vacancies`: Open positions

# Notes
This is a simplified search model. Workers who quit immediately get the job
at the firm with the best offer. In a more complex model, matching would be
probabilistic and there could be competition among workers.
"""
function run_job_search!(
    households::Vector{Household},
    firms::Vector{Firm},
    params::JobSearchParams;
    rng::AbstractRNG = Random.default_rng()
)
    # Filter to active firms with employees
    active_firms = filter(f -> f.is_active, firms)
    
    if isempty(active_firms)
        return
    end
    
    # Reset period counters
    for f in active_firms
        f.quits_this_period = 0
        f.applicants_this_period = 0
    end
    
    # PERFORMANCE: Merge household reset + unemployment count into single pass
    n_unemployed = 0
    for h in households
        h.best_outside_offer = 0.0
        h.searching = false
        h.quit_this_period = false
        
        # Professional Pride Friction: decrement holdout counter for unemployed AI-displaced workers
        # When holdout expires (reaches 0), worker will search ALL jobs including manual labor
        if !h.employed && h.ai_displaced && h.pride_holdout_remaining > 0
            h.pride_holdout_remaining -= 1
        end
        
        if !h.employed
            n_unemployed += 1
        end
    end
    
    # PERFORMANCE: Build firm lookup with sizehint instead of comprehension
    firm_by_id = Dict{Int, Firm}()
    sizehint!(firm_by_id, length(firms))
    for f in firms
        firm_by_id[f.id] = f
    end
    
    #==========================================================================
    Phase 1: Workers decide to search and sample firms
    ==========================================================================#
    
    unemp_rate = n_unemployed / max(length(households), 1)
    
    for h in households
        # Determine if worker searches this period
        if h.employed
            # Employed workers search with some probability
            # Don't search if very new to job (building tenure)
            if h.months_at_job >= params.min_tenure_to_quit
                # Search intensity decreases with unemployment — workers are more cautious
                # when jobs are scarce, and fewer firms are posting attractive wages
                search_prob = params.employed_search_prob
                if unemp_rate > 0.05
                    # Reduce search by up to 70% at high unemployment
                    caution_factor = max(0.3, 1.0 - (unemp_rate - 0.05) / 0.10)
                    search_prob *= caution_factor
                end
                
                # Phase 4: Non-private workers search much less frequently
                # Government workers have job security/pensions, nonprofits are
                # mission-driven, religious workers are vocational. They value
                # stability and purpose over wages.
                if h.employer_id !== nothing && haskey(firm_by_id, h.employer_id)
                    emp_sector = firm_by_id[h.employer_id].sector
                    if emp_sector == :government
                        search_prob *= 0.2  # 80% less likely to search
                    elseif emp_sector == :nonprofit
                        search_prob *= 0.25  # 75% less likely
                    elseif emp_sector == :religious
                        search_prob *= 0.1  # 90% less likely (vocational)
                    elseif emp_sector == :self_employed
                        search_prob *= 0.0  # Self-employed ARE the business — they don't job search
                    end
                end
                
                h.searching = rand(rng) < search_prob
            end
        else
            # Only actively unemployed search (not caregivers or discouraged)
            if h.labor_status == :unemployed
                h.searching = rand(rng) < params.unemployed_search_prob
            end
            # Caregivers and discouraged do NOT search — they're non-participants
        end
        
        if !h.searching
            continue
        end
        
        # Professional Pride Friction: workers in pride holdout only search for matching collar types
        # When pride_holdout_remaining > 0, worker ONLY searches for jobs matching their collar type
        # After holdout expires, they search ALL jobs including manual labor
        eligible_firms = active_firms
        if h.ai_displaced && h.pride_holdout_remaining > 0
            # Filter to only firms matching worker's collar type
            worker_collar = h.collar_type
            eligible_firms = filter(f -> collar_type_matches(worker_collar, get_firm_collar_type(f)), active_firms)
            
            # If no matching firms, worker can't find job this period
            if isempty(eligible_firms)
                continue
            end
        end
        
        # Sample K random firms from eligible pool
        n_sample = min(params.search_sample_size, length(eligible_firms))
        sampled_firms = sample(rng, eligible_firms, n_sample; replace=false)
        
        # Find the best offer
        best_offer = 0.0
        best_firm_id = nothing
        
        for f in sampled_firms
            # Worker observes the firm's posted wage
            if f.posted_wage > best_offer
                best_offer = f.posted_wage
                best_firm_id = f.id
            end
            
            # Count as applicant if unemployed and wage acceptable
            if !h.employed && f.posted_wage >= h.reservation_wage
                f.applicants_this_period += 1
            end
        end
        
        h.best_outside_offer = best_offer
    end
    
    #==========================================================================
    Phase 2: Employed workers decide to quit
    ==========================================================================#
    
    quits = Tuple{Household, Int, Int}[]  # (worker, old_firm_id, new_firm_id)
    
    for h in households
        if !h.employed || !h.searching || h.best_outside_offer <= 0
            continue
        end
        
        # Compare best offer to current wage
        current_wage = h.wage
        threshold = current_wage * (1.0 + params.quit_threshold)
        
        if h.best_outside_offer > threshold
            # Found a significantly better offer - will quit
            h.quit_this_period = true
            
            # Find the firm with the best offer
            best_firm_id = nothing
            for f in active_firms
                if f.posted_wage == h.best_outside_offer
                    best_firm_id = f.id
                    break
                end
            end
            
            if best_firm_id !== nothing && h.employer_id !== nothing
                push!(quits, (h, h.employer_id, best_firm_id))
            end
        end
    end
    
    #==========================================================================
    Phase 3: Process quits - move workers between firms
    ==========================================================================#
    
    for (h, old_firm_id, new_firm_id) in quits
        # Skip if firms don't exist or aren't active
        if !haskey(firm_by_id, old_firm_id) || !haskey(firm_by_id, new_firm_id)
            continue
        end
        
        old_firm = firm_by_id[old_firm_id]
        new_firm = firm_by_id[new_firm_id]
        
        if !old_firm.is_active || !new_firm.is_active
            continue
        end
        
        # Phase 5 FIX: Check capacity before allowing job-to-job transition
        # Contractor firms have a hard cap at 1.3x initial_employees (contract scope)
        # All firms should not grow far beyond their target_employees via poaching
        if new_firm.sector == :contractor && new_firm.initial_employees > 0
            max_contractor_emps = round(Int, new_firm.initial_employees * 1.2)
            if length(new_firm.employees) >= max_contractor_emps
                continue  # Contractor at contract-scope capacity
            end
        end
        
        # General cap: do not move to a firm significantly above target
        if length(new_firm.employees) >= new_firm.target_employees + 2
            continue  # Firm already over-staffed
        end
        
        # Remove from old firm
        old_employees = old_firm.employees
        idx = findfirst(==(h.id), old_employees)
        if idx !== nothing
            deleteat!(old_employees, idx)
            old_firm.quits_this_period += 1
            old_firm.vacancies += 1
        end
        
        # Add to new firm
        push!(new_firm.employees, h.id)
        
        # Update worker state
        h.employer_id = new_firm_id
        h.wage = new_firm.posted_wage
        h.months_at_job = 0  # Reset tenure
        h.months_unemployed = 0
        
        # New firm got an applicant who accepted
        new_firm.applicants_this_period += 1
    end
    
    #==========================================================================
    Phase 4: Update turnover rates
    ==========================================================================#
    
    α = params.turnover_ema_alpha
    
    for f in active_firms
        n_employees = length(f.employees) + f.quits_this_period  # Pre-quit count
        if n_employees > 0
            period_turnover = f.quits_this_period / n_employees
        else
            period_turnover = 0.0
        end
        
        # EMA smoothing of turnover rate
        f.turnover_rate = α * period_turnover + (1 - α) * f.turnover_rate
    end
end

#==============================================================================#
# Firm Wage Posting Updates
#==============================================================================#

"""
    update_posted_wages!(
        firms::Vector{Firm},
        params::JobSearchParams;
        unemployment_rate::Float64 = 0.05
    )

Update firm wage posting based on turnover, applicants, and labor market conditions.

# Algorithm
Firms adjust their posted wage based on:
1. **High turnover** (> target): Raise wages to retain workers
2. **Low applicants** (< vacancies): Raise wages to attract workers
3. **Tight labor market** (low unemployment): Gradual upward drift
4. **High applicants** (many per vacancy): Can lower wages
5. **Profitability**: Constrains how fast wages can rise

# Key Insight
Even without turnover, a tight labor market creates upward wage pressure.
Firms preemptively raise wages to prevent poaching.

# Modifies
- `firms[i].posted_wage`: Updated based on experience
- `firms[i].wage_offer`: Raised to match posted wage (existing employee raises)
"""
function update_posted_wages!(
    firms::Vector{Firm},
    params::JobSearchParams;
    unemployment_rate::Float64 = 0.05
)
    for f in firms
        if !f.is_active
            continue
        end
        
        current_posted = f.posted_wage
        adjustment = 0.0
        
        # Factor 1: Turnover pressure
        # If losing workers, raise wages
        if f.turnover_rate > params.target_turnover * 1.5
            turnover_excess = (f.turnover_rate - params.target_turnover) / params.target_turnover
            adjustment += params.wage_posting_adjustment * min(turnover_excess, 1.0)
            
        elseif f.turnover_rate < params.target_turnover * 0.5 && f.applicants_this_period > 5
            # Low turnover and plenty of applicants - can lower wages slightly
            adjustment -= params.wage_posting_adjustment * 0.3
        end
        
        # Factor 2: Vacancy pressure
        # If can't fill positions, raise wages
        if f.vacancies > 0 && f.applicants_this_period < f.vacancies
            vacancy_pressure = (f.vacancies - f.applicants_this_period) / max(f.vacancies, 1)
            adjustment += params.wage_posting_adjustment * vacancy_pressure * 0.5
        end
        
        # Factor 3: Labor market pressure (continuous, no dead zone)
        if unemployment_rate < 0.05
            # Tight labor market - preemptive raises
            tight_pressure = (0.05 - unemployment_rate) / 0.05  # 0-1 scale
            adjustment += params.wage_posting_adjustment * tight_pressure * 0.5
        elseif unemployment_rate > 0.07
            # Slack labor market - cut posted wages (starts at 7%, not 10%)
            slack_pressure = min((unemployment_rate - 0.07) / 0.08, 1.0)  # 0-1 by 15%
            adjustment -= params.wage_posting_adjustment * slack_pressure * 0.5
        end
        
        # Factor 4: Profitability constraint (STRENGTHENED)
        # Wage growth must be sustainable relative to firm margins.
        # Without this, tight labor markets push wages above what firms can afford,
        # creating a margin squeeze → layoff cascade → deep recession.
        if f.profit < 0 && adjustment > 0
            adjustment = 0.0  # Do not raise wages if unprofitable
        end
        
        # Also constrain based on profit margin — graduated
        revenue = max(f.revenue, 1.0)
        profit_margin = f.profit / revenue
        if profit_margin < 0.10 && adjustment > 0
            # Below 10% margin: scale down wage increases proportionally
            # At 10%+ margin: full adjustment
            # At 5% margin: 50% of adjustment  
            # At 0% margin: no adjustment
            adjustment *= clamp(profit_margin / 0.10, 0.0, 1.0)
        end
        
        # Apply adjustment with bounds
        new_posted = current_posted * (1.0 + adjustment)
        
        # Floor: can't go below minimum wage
        new_posted = max(new_posted, 5.0)
        
        # Ceiling: can't exceed productivity-based max
        max_wage = f.price * f.productivity * 0.9
        new_posted = min(new_posted, max_wage)
        
        # SUSTAINABLE GROWTH CAP: wage growth can't consistently exceed productivity growth
        # Without this, wages outpace productivity during booms, creating a profit squeeze
        # that eventually causes recession with no recovery (wages ratchet up permanently).
        # Monthly max: ~0.15% ≈ 1.8%/year (productivity ~1% + ~0.8% headroom).
        # COLA adds ~0.08%/month (1%/yr) on top, so total max ≈ 2.8%/yr — sustainable
        # with ~2% inflation. This prevents the wage-price spiral that kills margins.
        #
        # MARGIN-GATED: Firms with low/negative margins get a tighter cap.
        # This is the key mechanism preventing the init transient: even in a tight
        # labor market, firms can't bid wages above what their margins can support.
        base_sustainable_rate = 0.0015  # 0.15%/month base
        revenue_for_cap = max(f.revenue, 1.0)
        margin_for_cap = f.profit / revenue_for_cap
        if margin_for_cap < 0.0
            effective_rate = 0.0  # Negative margins: no posted wage growth
        elseif margin_for_cap < 0.10
            # Graduated: 0 at 0% margin, full rate at 10% margin
            effective_rate = base_sustainable_rate * (margin_for_cap / 0.10)
        else
            effective_rate = base_sustainable_rate
        end
        max_sustainable_wage = current_posted * (1.0 + effective_rate)
        if new_posted > max_sustainable_wage
            new_posted = max_sustainable_wage
        end
        
        f.posted_wage = new_posted
        
        # Raise existing employee wages toward posted wage
        # This is how wage increases spread through the economy
        if f.posted_wage > f.wage_offer
            gap = f.posted_wage - f.wage_offer
            f.wage_offer += gap * params.existing_wage_catch_up
            # Cap the increase at the same margin-gated sustainable growth rate
            f.wage_offer = min(f.wage_offer, f.wage_offer * (1.0 + effective_rate))
        else
            # Posted wage fell - existing wages adjust downward
            # Faster cuts for unprofitable firms (survival mode)
            gap = f.wage_offer - f.posted_wage
            cut_speed = f.profit < 0 ? 0.5 : 0.2
            f.wage_offer -= gap * params.existing_wage_catch_up * cut_speed
        end
    end
end

#==============================================================================#
# Initialize Job Search State
#==============================================================================#

"""
    initialize_job_search_state!(
        households::Vector{Household},
        firms::Vector{Firm};
        wage_dispersion::Float64 = 0.15
    )

Initialize job search related fields for households and firms.
Call this after standard initialization.

Creates initial wage dispersion (±15% by default) to enable job search dynamics.
Without dispersion, all firms offer the same wage and workers have no incentive to switch.
"""
function initialize_job_search_state!(
    households::Vector{Household},
    firms::Vector{Firm};
    wage_dispersion::Float64 = 0.10
)
    for h in households
        h.best_outside_offer = 0.0
        h.searching = false
        h.quit_this_period = false
        h.months_at_job = h.employed ? 12 : 0  # Existing workers have tenure
    end
    
    # BUG FIX: Create wage dispersion WITHIN each sector, preserving sector wage structure.
    # Previously, all firms got wages based on linear variation from the GLOBAL average,
    # which destroyed sector-specific multipliers (govt 0.90x, nonprofit 0.85x,
    # religious 0.70x). After init, religious orgs paid MORE than private firms!
    # Fix: group by sector, create dispersion within each sector around that sector's
    # own average wage (which was already set correctly in initialize.jl STEP 2).
    
    # Group firms by sector
    sector_firms = Dict{Symbol, Vector{Int}}()  # sector => [firm indices]
    for (i, f) in enumerate(firms)
        sec = f.sector
        if !haskey(sector_firms, sec)
            sector_firms[sec] = Int[]
        end
        push!(sector_firms[sec], i)
    end
    
    for (sec, indices) in sector_firms
        n = length(indices)
        # Calculate THIS sector's average wage (preserving the multiplier from init)
        sec_avg_wage = sum(firms[i].wage_offer for i in indices) / n
        
        for (rank, idx) in enumerate(indices)
            f = firms[idx]
            # Create within-sector dispersion: +/-wage_dispersion around sector average
            variation = (rank / n - 0.5) * 2 * wage_dispersion
            f.posted_wage = sec_avg_wage * (1.0 + variation)
            f.posted_wage = max(f.posted_wage, 5.0)
            
            # Small dispersion in wage_offer too (half of posted)
            f.wage_offer = sec_avg_wage * (1.0 + variation * 0.5)
            f.wage_offer = max(f.wage_offer, 5.0)
            
            f.turnover_rate = 0.02
            f.quits_this_period = 0
            f.applicants_this_period = 0
            f.vacancies = max(0, f.target_employees - length(f.employees))
        end
    end
    
    # Update household wages to match their employer's new wage
    firm_by_id = Dict(f.id => f for f in firms if f.is_active)
    for h in households
        if h.employed && h.employer_id !== nothing && haskey(firm_by_id, h.employer_id)
            h.wage = firm_by_id[h.employer_id].wage_offer
        end
    end
end

#==============================================================================#
# Random sampling helper (if not available)
#==============================================================================#

"""
    sample(rng, collection, n; replace=false)

Sample n items from collection randomly.
PERFORMANCE: Uses Fisher-Yates partial shuffle to avoid shuffling entire array.
"""
function sample(rng::AbstractRNG, collection::Vector{T}, n::Int; replace::Bool=false) where T
    len = length(collection)
    if n >= len && !replace
        return shuffle(rng, collection)
    end
    
    if replace
        return [collection[rand(rng, 1:len)] for _ in 1:n]
    else
        # PERFORMANCE: Fisher-Yates partial shuffle — O(n) instead of O(len)
        # Only shuffle the first n elements, then return them
        result = Vector{T}(undef, n)
        # Use reservoir-like sampling: pick n random indices without allocation
        # Simple approach: random index selection with retry for duplicates
        # For small n relative to len (typical: n=5, len=800), collisions are rare
        if n <= len ÷ 4  # Few samples relative to collection
            selected = Set{Int}()
            sizehint!(selected, n)
            i = 0
            while i < n
                idx = rand(rng, 1:len)
                if !(idx in selected)
                    push!(selected, idx)
                    i += 1
                    result[i] = collection[idx]
                end
            end
        else
            # Many samples: partial Fisher-Yates is better
            indices = collect(1:len)
            for i in 1:n
                j = rand(rng, i:len)
                indices[i], indices[j] = indices[j], indices[i]
                result[i] = collection[indices[i]]
            end
        end
        return result
    end
end
