#!/usr/bin/env julia
# EconSim API Server - HTTP interface for the circular flow economic simulator
# 
# Run with: julia --project=. src/econsim_server.jl
# API runs on port 8181 by default

using Pkg
Pkg.activate(dirname(@__DIR__))

using HTTP
using JSON3
using Random

# Load EconSim module
push!(LOAD_PATH, joinpath(@__DIR__, "econsim"))
using EconSim

const PORT = parse(Int, get(ENV, "ECONSIM_PORT", "8181"))
const HOST = get(ENV, "ECONSIM_HOST", "0.0.0.0")

#==============================================================================#
# JSON Serialization Helpers
#==============================================================================#

function metrics_to_dict(m::StepMetrics)
    Dict(
        :step => m.step,
        :gdp => m.gdp,
        :total_consumption => m.total_consumption,
        :total_production => m.total_production,
        :unemployment_rate => m.unemployment_rate,
        :avg_wage => m.avg_wage,
        :avg_price => m.avg_price,
        :inflation => m.inflation,
        :avg_profit_margin => m.avg_profit_margin,
        :total_inventory => m.total_inventory,
        :active_firm_count => m.active_firm_count,
        :bank_loans => m.bank_loans,
        :bad_debt => m.bad_debt,
        # NEW: Diagnostic metrics
        :avg_productivity => m.avg_productivity,
        :avg_capacity_utilization => m.avg_capacity_utilization,
        :inventory_months => m.inventory_months,
        :total_dividends => m.total_dividends,
        :avg_markup => m.avg_markup,
        :total_firm_cash => m.total_firm_cash,
        :total_household_wealth => m.total_household_wealth,
        :consumption_rate => m.consumption_rate,
        :government_spending => m.government_spending,
        :government_revenue => m.government_revenue,
        :government_debt => m.government_debt,
        # Housing sector
        :housing_rent => m.housing_rent,
        :housing_vacancy => m.housing_vacancy,
        :housing_rent_growth => m.housing_rent_growth,
        :landlord_profit => m.landlord_profit,
    )
end

function economy_summary(economy::Economy)
    households = economy.households
    firms = economy.firms
    
    n_employed = count(h -> h.employed, households)
    n_total = length(households)
    
    # Wage distribution
    employed = filter(h -> h.employed, households)
    wages = isempty(employed) ? [0.0] : [h.wage for h in employed]
    
    # Firm stats
    firm_sizes = [length(f.employees) for f in firms]
    
    Dict(
        :n_households => n_total,
        :n_firms => length(firms),
        :n_employed => n_employed,
        :n_unemployed => n_total - n_employed,
        :unemployment_rate => (n_total - n_employed) / n_total,
        :avg_wage => isempty(wages) ? 0.0 : sum(wages) / length(wages),
        :min_wage => minimum(wages),
        :max_wage => maximum(wages),
        :avg_firm_size => sum(firm_sizes) / length(firm_sizes),
        :total_wealth => sum(h.wealth for h in households),
        :total_firm_cash => sum(f.cash for f in firms),
        :bank_loans => economy.bank.loans_outstanding,
        :unemployment_fund_balance => economy.unemployment_fund.balance,
    )
end

#==============================================================================#
# Simulation Runner
#==============================================================================#

function run_simulation_api(;
    n_households::Int = 1000,
    n_firms::Int = 80,
    periods::Int = 120,
    seed::Union{Int, Nothing} = nothing,
    # Tunable init params (all optional, defaults in EconomyParams)
    initial_wealth::Union{Float64, Nothing} = nothing,
    initial_firm_cash::Union{Float64, Nothing} = nothing,
    base_markup::Union{Float64, Nothing} = nothing,
    wealth_inequality::Union{Float64, Nothing} = nothing,
    output_buffer::Union{Float64, Nothing} = nothing,
    init_employment_rate::Union{Float64, Nothing} = nothing,
    init_inventory_months::Union{Float64, Nothing} = nothing,
    init_debt_multiplier::Union{Float64, Nothing} = nothing,
    init_loan_fraction::Union{Float64, Nothing} = nothing,
    init_loan_months::Union{Float64, Nothing} = nothing,
    init_retained_earnings::Union{Float64, Nothing} = nothing,
    init_borrower_cash::Union{Float64, Nothing} = nothing,
)
    rng = isnothing(seed) ? Random.default_rng() : Random.MersenneTwister(seed)
    
    # Create parameters with optional overrides
    kwargs = Dict{Symbol, Any}(:n_households => n_households, :n_firms => n_firms)
    !isnothing(initial_wealth) && (kwargs[:initial_wealth] = initial_wealth)
    !isnothing(initial_firm_cash) && (kwargs[:initial_firm_cash] = initial_firm_cash)
    !isnothing(base_markup) && (kwargs[:base_markup] = base_markup)
    !isnothing(wealth_inequality) && (kwargs[:wealth_inequality] = wealth_inequality)
    !isnothing(output_buffer) && (kwargs[:output_buffer] = output_buffer)
    !isnothing(init_employment_rate) && (kwargs[:init_employment_rate] = init_employment_rate)
    !isnothing(init_inventory_months) && (kwargs[:init_inventory_months] = init_inventory_months)
    !isnothing(init_debt_multiplier) && (kwargs[:init_debt_multiplier] = init_debt_multiplier)
    !isnothing(init_loan_fraction) && (kwargs[:init_loan_fraction] = init_loan_fraction)
    !isnothing(init_loan_months) && (kwargs[:init_loan_months] = init_loan_months)
    !isnothing(init_retained_earnings) && (kwargs[:init_retained_earnings] = init_retained_earnings)
    !isnothing(init_borrower_cash) && (kwargs[:init_borrower_cash] = init_borrower_cash)
    params = EconomyParams(; kwargs...)
    
    # Initialize economy
    economy = initialize_economy(params, rng)
    
    # Verify starting state
    is_valid = verify_initial_equilibrium(economy)
    
    # Run simulation and collect history
    history = StepMetrics[]
    # Step-0 metrics: ensures step 1 has complete lookback (inflation, potential_gdp)
    last_metrics = collect_metrics(economy, nothing)
    
    for t in 1:periods
        metrics = step!(economy, params; rng=rng, last_metrics=last_metrics)
        push!(history, metrics)
        last_metrics = metrics
        
        # Log instability but don't stop - show full trajectory
        if !is_economy_stable(metrics) && t % 12 == 0
            @warn "Economy unstable at step $t (unemployment=$(metrics.unemployment_rate), gdp=$(metrics.gdp))"
        end
    end
    
    # Get summary
    summary = summarize_history(history)
    
    return Dict(
        :config => Dict(
            :n_households => n_households,
            :n_firms => n_firms,
            :periods => periods,
            :seed => seed,
        ),
        :initial_valid => is_valid,
        :history => [metrics_to_dict(m) for m in history],
        :summary => Dict(
            :n_steps => summary.n_steps,
            :avg_unemployment => summary.avg_unemployment,
            :avg_inflation => summary.avg_inflation,
            :gdp_growth => summary.gdp_growth,
            :max_unemployment => summary.max_unemployment,
            :min_gdp => summary.min_gdp,
            :total_bad_debt => summary.total_bad_debt,
        ),
        :final => economy_summary(economy),
    )
end

#==============================================================================#
# HTTP Handlers
#==============================================================================#

# CORS headers
function cors_headers()
    return [
        "Access-Control-Allow-Origin" => "*",
        "Access-Control-Allow-Methods" => "GET, POST, OPTIONS",
        "Access-Control-Allow-Headers" => "Content-Type",
    ]
end

function handle_options(req::HTTP.Request)
    return HTTP.Response(204, cors_headers())
end

function handle_health(req::HTTP.Request)
    response = Dict(
        :status => "ok",
        :service => "EconSim API",
        :version => "1.0.0",
    )
    return HTTP.Response(200, cors_headers(), JSON3.write(response))
end

function handle_simulate(req::HTTP.Request)
    try
        # Parse request body
        body = JSON3.read(String(req.body))
        
        # Extract parameters with defaults
        # Support both 'periods' and 'steps' for backward compatibility
        n_households = get(body, :n_households, 1000)
        n_firms = get(body, :n_firms, 80)
        periods = get(body, :periods, get(body, :steps, get(body, :months, 120)))
        seed = get(body, :seed, nothing)
        
        # Validate core params
        n_households = clamp(n_households, 100, 100000)
        n_firms = clamp(n_firms, 10, 10000)
        periods = clamp(periods, 12, 1200)  # 1-100 years
        
        # Extract optional init tuning params
        init_kwargs = Dict{Symbol, Any}()
        for (key, jkey) in [
            (:initial_wealth, :initial_wealth),
            (:initial_firm_cash, :initial_firm_cash),
            (:base_markup, :base_markup),
            (:wealth_inequality, :wealth_inequality),
            (:output_buffer, :output_buffer),
            (:init_employment_rate, :init_employment_rate),
            (:init_inventory_months, :init_inventory_months),
            (:init_debt_multiplier, :init_debt_multiplier),
            (:init_loan_fraction, :init_loan_fraction),
            (:init_loan_months, :init_loan_months),
            (:init_retained_earnings, :init_retained_earnings),
            (:init_borrower_cash, :init_borrower_cash),
        ]
            val = get(body, jkey, nothing)
            if !isnothing(val)
                init_kwargs[key] = Float64(val)
            end
        end
        
        # Run simulation
        result = run_simulation_api(;
            n_households = n_households,
            n_firms = n_firms,
            periods = periods,
            seed = seed,
            init_kwargs...,
        )
        
        return HTTP.Response(200, cors_headers(), JSON3.write(result))
    catch e
        @error "Simulation error" exception=(e, catch_backtrace())
        error_response = Dict(:error => string(e))
        return HTTP.Response(500, cors_headers(), JSON3.write(error_response))
    end
end

#==============================================================================#
# Router
#==============================================================================#

function router(req::HTTP.Request)
    method = req.method
    path = req.target
    
    # Strip query string
    path = split(path, "?")[1]
    
    @info "$(method) $(path)"
    
    # Handle OPTIONS (CORS preflight)
    if method == "OPTIONS"
        return handle_options(req)
    end
    
    # Route requests
    if path == "/api/health" && method == "GET"
        return handle_health(req)
    elseif path == "/api/simulate" && method == "POST"
        return handle_simulate(req)
    else
        return HTTP.Response(404, cors_headers(), JSON3.write(Dict(:error => "Not found")))
    end
end

#==============================================================================#
# Main
#==============================================================================#

function main()
    @info "Starting EconSim API server on $(HOST):$(PORT)"
    @info "Endpoints:"
    @info "  GET  /api/health    - Health check"
    @info "  POST /api/simulate  - Run simulation"
    
    # Start server
    HTTP.serve(router, HOST, PORT)
end

main()
