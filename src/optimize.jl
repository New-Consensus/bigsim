# Parameter optimization for EconSim
# Systematically searches parameter space to find stable configurations

using Random
using Statistics
using Dates
using JSON3

# Include the simulation
include("econsim/EconSim.jl")
using .EconSim

#==============================================================================#
# Configuration
#==============================================================================#

"""
Target metrics for a "good" economy.
"""
const TARGETS = (
    unemployment_min = 0.02,
    unemployment_max = 0.08,
    unemployment_target = 0.05,
    
    gdp_growth_min = 0.005,  # 0.5% annual
    gdp_growth_max = 0.04,   # 4% annual
    gdp_growth_target = 0.02,  # 2% target
    
    debt_ratio_max = 1.0,  # 100% of GDP
    debt_ratio_target = 0.0,  # Balanced budget
    
    inflation_min = 0.00,
    inflation_max = 0.05,
    inflation_target = 0.02
)

"""
Parameter ranges for optimization.
Each tuple is (name, min, max, default, step).
"""
const PARAM_RANGES = [
    # Government
    (:income_tax_rate, 0.08, 0.25, 0.12, 0.02),
    (:corporate_tax_rate, 0.05, 0.25, 0.10, 0.02),
    (:base_spending, 0.12, 0.30, 0.18, 0.02),
    
    # Investment
    (:profit_threshold, 0.01, 0.10, 0.02, 0.01),
    (:capacity_gap_threshold, 0.60, 0.95, 0.75, 0.05),
    (:investment_rate, 0.03, 0.15, 0.08, 0.02),
    (:depreciation_rate, 0.005, 0.025, 0.010, 0.003),
    (:dividend_rate, 0.30, 0.90, 0.70, 0.10),
    
    # Wages
    (:max_wage_increase, 0.01, 0.05, 0.03, 0.01),
    
    # Unemployment Fund
    (:benefit_rate, 0.40, 0.80, 0.70, 0.10),
    (:contribution_rate, 0.02, 0.06, 0.03, 0.01),
]

#==============================================================================#
# Scoring Function
#==============================================================================#

"""
    score_run(history::Vector{StepMetrics}) -> NamedTuple

Calculate a score for a simulation run.
Lower score = better.
"""
function score_run(history::Vector{StepMetrics})
    n = length(history)
    n < 120 && return (score=Inf, metrics=(;))  # Need at least 10 years
    
    # Use last 5 years for stability metrics
    last_5y = history[max(1, n-60):n]
    
    # Calculate metrics
    avg_unemp = mean(m.unemployment_rate for m in last_5y)
    max_unemp = maximum(m.unemployment_rate for m in last_5y)
    
    # GDP growth (annualized from monthly)
    gdp_start = history[max(1, n-60)].gdp
    gdp_end = history[n].gdp
    annual_growth = gdp_end > 0 && gdp_start > 0 ? 
        (gdp_end / gdp_start)^(12/60) - 1 : -1.0
    
    # Debt ratio (final)
    debt_ratio = history[n].government_debt / max(history[n].gdp * 12, 1.0)
    
    # Average inflation
    avg_inflation = mean(m.inflation for m in last_5y)
    
    # Calculate penalty scores
    unemp_penalty = 0.0
    if avg_unemp < TARGETS.unemployment_min
        unemp_penalty = (TARGETS.unemployment_min - avg_unemp) * 10
    elseif avg_unemp > TARGETS.unemployment_max
        unemp_penalty = (avg_unemp - TARGETS.unemployment_max) * 20
    else
        unemp_penalty = abs(avg_unemp - TARGETS.unemployment_target) * 2
    end
    
    growth_penalty = 0.0
    if annual_growth < TARGETS.gdp_growth_min
        growth_penalty = (TARGETS.gdp_growth_min - annual_growth) * 50
    elseif annual_growth > TARGETS.gdp_growth_max
        growth_penalty = (annual_growth - TARGETS.gdp_growth_max) * 10
    else
        growth_penalty = abs(annual_growth - TARGETS.gdp_growth_target) * 5
    end
    
    debt_penalty = 0.0
    if abs(debt_ratio) > TARGETS.debt_ratio_max
        debt_penalty = (abs(debt_ratio) - TARGETS.debt_ratio_max) * 30
    else
        debt_penalty = abs(debt_ratio - TARGETS.debt_ratio_target) * 5
    end
    
    # Stability bonus: lower variance is better
    unemp_variance = var([m.unemployment_rate for m in last_5y])
    stability_penalty = unemp_variance * 100
    
    total_score = unemp_penalty + growth_penalty + debt_penalty + stability_penalty
    
    metrics = (
        unemployment = avg_unemp,
        max_unemployment = max_unemp,
        gdp_growth = annual_growth,
        debt_ratio = debt_ratio,
        inflation = avg_inflation,
        unemp_variance = unemp_variance
    )
    
    return (score=total_score, metrics=metrics)
end

#==============================================================================#
# Parameter Application
#==============================================================================#

"""
    apply_params!(params_dict::Dict) -> Tuple

Create parameter structs from a dictionary of overrides.
"""
function create_params_from_dict(overrides::Dict{Symbol, Float64})
    # Start with defaults
    govt_overrides = Dict{Symbol, Any}()
    inv_overrides = Dict{Symbol, Any}()
    wage_overrides = Dict{Symbol, Any}()
    fund_overrides = Dict{Symbol, Any}()
    
    for (k, v) in overrides
        if k in (:income_tax_rate, :corporate_tax_rate, :base_spending)
            govt_overrides[k] = v
        elseif k in (:profit_threshold, :capacity_gap_threshold, :investment_rate, 
                     :depreciation_rate, :dividend_rate)
            inv_overrides[k] = v
        elseif k == :max_wage_increase
            wage_overrides[k] = v
        elseif k in (:benefit_rate, :contribution_rate)
            fund_overrides[k] = v
        end
    end
    
    # Create modified government (will be applied after init)
    govt_mods = govt_overrides
    fund_mods = fund_overrides
    
    # Create param structs
    inv_params = InvestmentParams(;
        profit_threshold = get(inv_overrides, :profit_threshold, 0.02),
        capacity_gap_threshold = get(inv_overrides, :capacity_gap_threshold, 0.75),
        investment_rate = get(inv_overrides, :investment_rate, 0.08),
        depreciation_rate = get(inv_overrides, :depreciation_rate, 0.010),
        dividend_rate = get(inv_overrides, :dividend_rate, 0.70)
    )
    
    wage_params = WageParams(;
        max_wage_increase = get(wage_overrides, :max_wage_increase, 0.03)
    )
    
    return (
        investment_params = inv_params,
        wage_params = wage_params,
        govt_mods = govt_mods,
        fund_mods = fund_mods
    )
end

"""
    run_with_params(overrides::Dict; n_steps=600, seed=42) -> NamedTuple

Run simulation with parameter overrides and return score.
"""
function run_with_params(overrides::Dict{Symbol, Float64}; 
                         n_steps::Int=600, seed::Int=42)
    params = create_params_from_dict(overrides)
    
    # Initialize
    rng = Random.MersenneTwister(seed)
    econ_params = EconomyParams(n_households=1000, n_firms=100)
    economy = initialize_economy(econ_params, rng)
    
    # Apply government overrides
    for (k, v) in get(params, :govt_mods, Dict())
        setfield!(economy.government, k, v)
    end
    
    # Apply fund overrides
    for (k, v) in get(params, :fund_mods, Dict())
        setfield!(economy.unemployment_fund, k, v)
    end
    
    # Run simulation
    history = Vector{StepMetrics}(undef, n_steps)
    # Step-0 metrics: ensures step 1 has complete lookback
    last_metrics = collect_metrics(economy, nothing)
    
    for step in 1:n_steps
        metrics = step!(
            economy, 
            econ_params;
            wage_params = params.wage_params,
            investment_params = params.investment_params,
            rng = rng,
            last_metrics = last_metrics
        )
        history[step] = metrics
        last_metrics = metrics
    end
    
    return score_run(history)
end

#==============================================================================#
# Optimization Strategies
#==============================================================================#

"""
    random_search(n_trials::Int; n_steps=600) -> Vector

Run random search over parameter space.
"""
function random_search(n_trials::Int; n_steps::Int=600, verbose::Bool=true)
    results = []
    best_score = Inf
    best_params = Dict{Symbol, Float64}()
    
    for trial in 1:n_trials
        # Generate random parameters
        overrides = Dict{Symbol, Float64}()
        for (name, pmin, pmax, default, _) in PARAM_RANGES
            overrides[name] = pmin + rand() * (pmax - pmin)
        end
        
        # Run with multiple seeds and average
        scores = Float64[]
        for seed in 1:3
            result = run_with_params(overrides; n_steps=n_steps, seed=seed)
            push!(scores, result.score)
        end
        avg_score = mean(scores)
        
        if avg_score < best_score
            best_score = avg_score
            best_params = copy(overrides)
            
            if verbose
                println("\n🎯 Trial $trial: New best score = $(round(avg_score, digits=2))")
                for (k, v) in best_params
                    println("   $k = $(round(v, digits=4))")
                end
            end
        elseif verbose && trial % 10 == 0
            println("Trial $trial: score = $(round(avg_score, digits=2)) (best = $(round(best_score, digits=2)))")
        end
        
        push!(results, (params=overrides, score=avg_score))
    end
    
    return (best_params=best_params, best_score=best_score, all_results=results)
end

"""
    grid_search_single(param_name::Symbol; n_steps=600) -> Vector

Sweep a single parameter while holding others at default.
"""
function grid_search_single(param_name::Symbol; n_steps::Int=600)
    # Find param range
    range_tuple = nothing
    for r in PARAM_RANGES
        if r[1] == param_name
            range_tuple = r
            break
        end
    end
    
    isnothing(range_tuple) && error("Unknown param: $param_name")
    
    name, pmin, pmax, default, pstep = range_tuple
    
    results = []
    values = collect(pmin:pstep:pmax)
    
    for val in values
        overrides = Dict{Symbol, Float64}(name => val)
        
        # Average over seeds
        scores = Float64[]
        metrics_list = []
        for seed in 1:3
            result = run_with_params(overrides; n_steps=n_steps, seed=seed)
            push!(scores, result.score)
            push!(metrics_list, result.metrics)
        end
        
        avg_score = mean(scores)
        avg_unemp = mean(m.unemployment for m in metrics_list)
        avg_growth = mean(m.gdp_growth for m in metrics_list)
        avg_debt = mean(m.debt_ratio for m in metrics_list)
        
        push!(results, (
            value = val,
            score = avg_score,
            unemployment = avg_unemp,
            gdp_growth = avg_growth,
            debt_ratio = avg_debt
        ))
        
        println("$name = $val → score=$(round(avg_score, digits=2)), " *
                "unemp=$(round(avg_unemp*100, digits=1))%, " *
                "growth=$(round(avg_growth*100, digits=1))%, " *
                "debt=$(round(avg_debt*100, digits=0))%")
    end
    
    return results
end

#==============================================================================#
# Main Entry Points
#==============================================================================#

"""
    optimize(; strategy=:random, n_trials=100, n_steps=600)

Run parameter optimization.
"""
function optimize(; strategy::Symbol=:random, n_trials::Int=100, n_steps::Int=600)
    println("=" ^ 60)
    println("EconSim Parameter Optimization")
    println("Strategy: $strategy, Trials: $n_trials, Steps: $n_steps")
    println("=" ^ 60)
    
    if strategy == :random
        return random_search(n_trials; n_steps=n_steps)
    else
        error("Unknown strategy: $strategy")
    end
end

"""
    sweep_param(param_name::Symbol; n_steps=600)

Sweep a single parameter and show results.
"""
function sweep_param(param_name::Symbol; n_steps::Int=600)
    println("=" ^ 60)
    println("Parameter Sweep: $param_name")
    println("=" ^ 60)
    
    return grid_search_single(param_name; n_steps=n_steps)
end

"""
    test_baseline()

Run baseline configuration and report metrics.
"""
function test_baseline()
    println("Running baseline (default params)...")
    result = run_with_params(Dict{Symbol, Float64}(); n_steps=600, seed=42)
    
    println("\nBaseline Results:")
    println("  Score: $(round(result.score, digits=2))")
    println("  Unemployment: $(round(result.metrics.unemployment * 100, digits=1))%")
    println("  GDP Growth: $(round(result.metrics.gdp_growth * 100, digits=2))%")
    println("  Debt/GDP: $(round(result.metrics.debt_ratio * 100, digits=0))%")
    println("  Inflation: $(round(result.metrics.inflation * 100, digits=2))%")
    
    return result
end

# Run if called directly
if abspath(PROGRAM_FILE) == @__FILE__
    println("EconSim Optimizer")
    println("Usage:")
    println("  test_baseline()           - Run baseline config")
    println("  sweep_param(:param_name)  - Sweep single param")
    println("  optimize(n_trials=100)    - Random search")
end
