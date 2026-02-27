# Scenario-Aware Simulation Runner
# Integrates EconSim with the declarative scenario system

using Random

# Include the config system
include("config/Config.jl")
using .Config
using .Config.ScenarioRunner
using .Config.SuccessEvaluation

export run_scenario_simulation, run_scenario_experiment

"""
    run_scenario_simulation(
        scenario::Scenario,
        params::EconomyParams,
        n_steps::Int;
        seed::Int = 42,
        verbose::Bool = false,
        kwargs...
    ) -> Vector{StepMetrics}

Run a simulation with scenario shocks and policies applied.

This is the integration point between EconSim and the declarative scenario system.
"""
function run_scenario_simulation(
    scenario::Scenario,
    params::EconomyParams,
    n_steps::Int;
    seed::Int = 42,
    verbose::Bool = false,
    wage_params::WageParams = WageParams(),
    inventory_params::InventoryParams = InventoryParams(),
    market_params::MarketParams = MarketParams(),
    credit_params::CreditParams = CreditParams(),
    investment_params::InvestmentParams = InvestmentParams(),
    firm_dynamics_params::FirmDynamicsParams = FirmDynamicsParams(),
    productivity_params::ProductivityParams = ProductivityParams(),
    pricing_params::PricingParams = PricingParams(),
    job_search_params::JobSearchParams = JobSearchParams()
)
    # Initialize RNG
    rng = Random.MersenneTwister(seed)
    
    # Initialize economy
    economy = initialize_economy(params, rng)
    
    # Create scenario runner
    scenario_state = create_runner(scenario; seed=seed)
    
    # Pre-allocate history
    history = Vector{StepMetrics}(undef, n_steps)
    
    if verbose
        println("Running scenario: $(scenario.name)")
        println("  Duration: $n_steps months")
        println("  Shocks: $(length(scenario.shocks))")
        println("  Policies: $(length(scenario.policies))")
    end
    
    # Create step-0 metrics from initialized economy (complete lookback)
    # Ensures step 1 has equilibrium values for inflation calc and govt.potential_gdp
    last_metrics = collect_metrics(economy, nothing)
    
    for step in 1:n_steps
        # Apply scenario modifications BEFORE the step
        apply_scenario_to_economy!(scenario_state, economy, step)
        
        # Run the economic step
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
            rng = rng,
            last_metrics = last_metrics
        )
        
        history[step] = metrics
        last_metrics = metrics
        
        # Progress reporting
        if verbose && step % 12 == 0
            year = step ÷ 12
            println("  Year $year: unemployment=$(round(metrics.unemployment_rate * 100, digits=1))%, GDP=$(round(metrics.gdp, digits=0))")
        end
    end
    
    return history
end

"""
    apply_scenario_to_economy!(state::ScenarioState, economy::Economy, step::Int)

Apply scenario shocks and policies to the actual economy.
"""
function apply_scenario_to_economy!(state::ScenarioState, economy::Economy, step::Int)
    state.current_step = step
    
    # Process each shock
    for ss in state.shock_states
        apply_shock_to_economy!(ss, economy, step, state.rng)
    end
    
    # Process each policy
    for ps in state.policy_states
        apply_policy_to_economy!(ps, economy, step)
    end
end

#==============================================================================#
# Shock Application to Real Economy
#==============================================================================#

"""
    apply_shock_to_economy!(ss::ShockState, economy::Economy, step::Int, rng)

Apply a shock to the real economy.
"""
function apply_shock_to_economy!(ss::ShockState, economy::Economy, step::Int, rng)
    shock = ss.shock
    
    # Check timing
    if step < shock.start_period
        return
    end
    
    if shock.duration > 0 && step >= shock.start_period + shock.duration
        ss.ended = true
        return
    end
    
    # Initialize on first active step
    if !ss.started
        initialize_shock_for_economy!(ss, economy, rng)
        ss.started = true
    end
    
    # Calculate current intensity
    ss.current_intensity = calculate_intensity(shock, step)
    
    # Apply based on type
    if shock.type == :productivity
        apply_productivity_shock_to_economy!(ss, economy)
    elseif shock.type == :demand
        apply_demand_shock_to_economy!(ss, economy)
    elseif shock.type == :credit
        apply_credit_shock_to_economy!(ss, economy)
    end
end

"""
    initialize_shock_for_economy!(ss::ShockState, economy::Economy, rng)

Select which entities are affected by this shock.
"""
function initialize_shock_for_economy!(ss::ShockState, economy::Economy, rng)
    shock = ss.shock
    
    # Select affected firms
    active_firms = filter(f -> f.is_active, economy.firms)
    n_affected = round(Int, length(active_firms) * shock.affected_fraction)
    
    if n_affected > 0
        indices = randperm(rng, length(active_firms))[1:n_affected]
        ss.affected_ids = [active_firms[i].id for i in indices]
    end
end

"""
    apply_productivity_shock_to_economy!(ss::ShockState, economy::Economy)

AI/automation shock - increases productivity AND reduces labor needs.
This is the key mechanism: AI lets firms produce same output with fewer workers.
"""
function apply_productivity_shock_to_economy!(ss::ShockState, economy::Economy)
    shock = ss.shock
    intensity = ss.current_intensity
    
    # Get multipliers
    prod_mult = Float64(get(shock.params, "productivity_multiplier", shock.magnitude))
    labor_mult = Float64(get(shock.params, "labor_requirement_multiplier", 1.0 / prod_mult))
    
    for firm in economy.firms
        if firm.id in ss.affected_ids && firm.is_active
            # Calculate target productivity based on intensity
            # intensity ramps from 0 to 1 over the shock period
            target_productivity = 1.0 + (prod_mult - 1.0) * intensity
            
            # Gradually move toward target (10% per month)
            firm.productivity += (target_productivity - firm.productivity) * 0.1
            
            # Cap productivity
            firm.productivity = min(firm.productivity, prod_mult * 1.5)
            
            # CRITICAL: Reduce labor requirements
            # This is how AI causes layoffs: firms need fewer workers for same output
            # Target: keep same output but with fewer workers
            
            # Calculate target workforce reduction
            # labor_mult = 0.25 means need only 25% of previous workers
            target_labor_mult = 1.0 + (labor_mult - 1.0) * intensity
            
            # How many workers should this firm have?
            # If productivity doubles, labor need halves for same output
            current_employees = count(h -> h.employer_id == firm.id && h.employed, economy.households)
            
            # Target employees based on labor multiplier
            # At full intensity with labor_mult=0.25, firm needs only 25% of workers
            target_employees = round(Int, current_employees * target_labor_mult)
            
            # Fire excess workers
            # Use params to control speed: default 50% of excess per month (fast but not instant)
            excess = current_employees - target_employees
            fire_rate = Float64(get(shock.params, "fire_rate_per_month", 0.50))
            if excess > 0
                to_fire = max(1, round(Int, excess * fire_rate))
                
                # Find employees of this firm and fire some
                firm_employees = filter(h -> h.employer_id == firm.id && h.employed, economy.households)
                for i in 1:min(to_fire, length(firm_employees))
                    h = firm_employees[i]
                    h.employed = false
                    h.employer_id = 0
                    h.wage = 0.0
                    h.months_unemployed = 0
                end
            end
        end
    end
end

"""
    apply_demand_shock_to_economy!(ss::ShockState, economy::Economy)

Demand shock - affects consumption propensity.
"""
function apply_demand_shock_to_economy!(ss::ShockState, economy::Economy)
    shock = ss.shock
    intensity = ss.current_intensity
    
    demand_mult = Float64(shock.magnitude)
    target_mult = 1.0 + (demand_mult - 1.0) * intensity
    
    for h in economy.households
        # Adjust MPC gradually
        target_mpc = clamp(0.75 * target_mult, 0.3, 0.95)
        h.mpc = h.mpc * 0.95 + target_mpc * 0.05
    end
end

"""
    apply_credit_shock_to_economy!(ss::ShockState, economy::Economy)

Credit shock - affects bank lending capacity.
"""
function apply_credit_shock_to_economy!(ss::ShockState, economy::Economy)
    shock = ss.shock
    intensity = ss.current_intensity
    
    credit_mult = Float64(shock.magnitude)
    
    # Affect commercial bank
    if credit_mult < 1.0
        # Credit crunch - reduce reserves
        reduction = (1.0 - credit_mult) * intensity * 0.01
        economy.commercial_bank.reserves *= (1.0 - reduction)
    end
end

#==============================================================================#
# Policy Application to Real Economy
#==============================================================================#

"""
    apply_policy_to_economy!(ps::PolicyState, economy::Economy, step::Int)

Apply a policy to the real economy.
"""
function apply_policy_to_economy!(ps::PolicyState, economy::Economy, step::Int)
    policy = ps.policy
    
    # Check timing
    if step < policy.start_period
        return
    end
    
    if !ps.started
        ps.started = true
        @info "Policy activated: $(policy.type) at step $step"
    end
    
    # Apply based on type
    if policy.type == :ubi
        apply_ubi_to_economy!(ps, economy)
    elseif policy.type == :job_guarantee
        apply_job_guarantee_to_economy!(ps, economy)
    elseif policy.type == :tax_change
        apply_tax_change_to_economy!(ps, economy)
    end
end

"""
Helper to parse param value that might be string, number, or expression.
"""
function parse_param(params::Dict, key::String, default::Float64; context::Dict{String,Float64}=Dict{String,Float64}())::Float64
    val = get(params, key, default)
    if val isa Number
        return Float64(val)
    elseif val isa String
        # Try simple parse first
        try
            return parse(Float64, val)
        catch
            # Try as expression with context
            try
                return Config.Expressions.evaluate(val, context)
            catch
                @warn "Could not parse param '$key' = '$val', using default $default"
                return default
            end
        end
    else
        return default
    end
end

"""
    apply_ubi_to_economy!(ps::PolicyState, economy::Economy)

Universal Basic Income - monthly payment to all households.
"""
function apply_ubi_to_economy!(ps::PolicyState, economy::Economy)
    policy = ps.policy
    
    amount = parse_param(policy.params, "amount_per_household", 500.0)
    
    total_paid = 0.0
    for h in economy.households
        h.wealth += amount
        h.income += amount
        total_paid += amount
    end
    
    ps.cumulative_cost += total_paid
    
    # Fund via deficit
    economy.government.debt += total_paid
end

"""
    apply_job_guarantee_to_economy!(ps::PolicyState, economy::Economy)

Job Guarantee - government hires unemployed at base wage.
"""
function apply_job_guarantee_to_economy!(ps::PolicyState, economy::Economy)
    policy = ps.policy
    
    # Calculate median wage for expression context
    wage_defaults = WageParams()
    employed_wages = [h.wage for h in economy.households if h.employed && h.wage > 0]
    active_wage_offers = [f.wage_offer for f in economy.firms if f.is_active && f.wage_offer > 0]
    fallback_wage = isempty(active_wage_offers) ? wage_defaults.base_wage : sum(active_wage_offers) / length(active_wage_offers)
    median_wage = isempty(employed_wages) ? fallback_wage : sort(employed_wages)[cld(length(employed_wages), 2)]
    
    context = Dict("median_wage" => median_wage, "min_wage" => wage_defaults.min_wage)
    
    wage = parse_param(policy.params, "wage", median_wage * 1.2; context=context)
    max_enrollment = parse_param(policy.params, "max_enrollment", 0.10; context=context)
    
    n_total = length(economy.households)
    max_jobs = round(Int, n_total * max_enrollment)
    
    # Count current government employees (sector-based check)
    current_govt = sum(length(f.employees) for f in filter(f -> f.sector == :government, economy.firms); init=0)
    
    # Find unemployed
    unemployed = filter(h -> !h.employed, economy.households)
    
    # Hire up to limit
    n_to_hire = min(length(unemployed), max_jobs - current_govt, 20)  # Cap per step
    n_to_hire = max(0, n_to_hire)
    
    # Find government firms to assign new hires to
    govt_firms_scenario = filter(f -> f.sector == :government && f.is_active, economy.firms)
    
    cost = 0.0
    for i in 1:n_to_hire
        h = unemployed[i]
        h.employed = true
        # Assign to government firm with fewest employees (load balance)
        if !isempty(govt_firms_scenario)
            target_firm = govt_firms_scenario[argmin([length(f.employees) for f in govt_firms_scenario])]
            h.employer_id = target_firm.id
            h.wage = target_firm.wage_offer
            push!(target_firm.employees, h.id)
        else
            h.employer_id = nothing  # Fallback if no govt firms
            h.wage = wage
        end
        h.income += h.wage
        h.wealth += h.wage
        h.months_unemployed = 0
        cost += h.wage
    end
    
    ps.cumulative_cost += cost
    economy.government.spending += cost
end

"""
    apply_tax_change_to_economy!(ps::PolicyState, economy::Economy)

Tax policy changes - adjust rates gradually.
"""
function apply_tax_change_to_economy!(ps::PolicyState, economy::Economy)
    policy = ps.policy
    
    income_delta = parse_param(policy.params, "income_tax_delta", 0.0)
    corp_delta = parse_param(policy.params, "corporate_tax_delta", 0.0)
    
    govt = economy.government
    
    # Gradual adjustment
    if income_delta != 0
        target = govt.income_tax_rate + income_delta
        govt.income_tax_rate += (target - govt.income_tax_rate) * 0.02
    end
    
    if corp_delta != 0
        target = govt.corporate_tax_rate + corp_delta
        govt.corporate_tax_rate += (target - govt.corporate_tax_rate) * 0.02
    end
end

#==============================================================================#
# Experiment Runner Integration
#==============================================================================#

"""
    run_scenario_experiment(
        config_dir::String,
        scenario_names::Vector{String},
        params::EconomyParams;
        n_months::Int = 120,
        n_runs::Int = 1,
        seed::Int = 42,
        verbose::Bool = true
    )

Run multiple scenarios and compare results.
"""
function run_scenario_experiment(
    config_dir::String,
    scenario_names::Vector{String},
    params::EconomyParams;
    n_months::Int = 120,
    n_runs::Int = 1,
    seed::Int = 42,
    verbose::Bool = true
)
    # Load configurations
    all_scenarios = load_scenarios(joinpath(config_dir, "scenarios.yaml"))
    criteria = load_criteria(joinpath(config_dir, "scenario_criteria.yaml"))
    
    # Filter scenarios
    scenarios = isempty(scenario_names) ? 
        all_scenarios : 
        filter(s -> s.name in scenario_names, all_scenarios)
    
    results = Dict{String, Any}()
    
    for scenario in scenarios
        if verbose
            println("\n" * "=" ^ 50)
            println("Scenario: $(scenario.name)")
            println("=" ^ 50)
        end
        
        histories = []
        reports = []
        
        for run in 1:n_runs
            run_seed = Int(mod(seed + hash(scenario.name) + run, 2^30))
            
            history = run_scenario_simulation(
                scenario,
                params,
                n_months;
                seed = run_seed,
                verbose = verbose && n_runs == 1
            )
            
            push!(histories, history)
            
            report = evaluate_all_criteria(history, criteria)
            push!(reports, report)
            
            if verbose
                println("  Run $run: Score $(round(report.overall_score, digits=1))/100")
            end
        end
        
        # Aggregate results
        mean_score = sum(r.overall_score for r in reports) / length(reports)
        results[scenario.name] = (
            histories = histories,
            reports = reports,
            mean_score = mean_score
        )
    end
    
    # Print comparison
    if verbose
        println("\n" * "=" ^ 50)
        println("RESULTS COMPARISON")
        println("=" ^ 50)
        
        sorted = sort(collect(results), by=x -> x[2].mean_score, rev=true)
        for (name, data) in sorted
            println("  $(rpad(name, 25)) $(round(data.mean_score, digits=1))/100")
        end
    end
    
    return results
end
