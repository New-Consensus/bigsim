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
# Parameter Parsing
#==============================================================================#

"""
    parse_param_struct(T::Type, json_dict) -> T

Convert a JSON dict (from API request) into a Julia @kwdef struct.
Only sets fields that are present in the dict; others use defaults.
Handles type conversion (JSON numbers → Float64/Int).
"""
function parse_param_struct(::Type{T}, json_dict) where T
    kwargs = Dict{Symbol, Any}()
    for field in fieldnames(T)
        val = get(json_dict, field, nothing)
        if !isnothing(val)
            ft = fieldtype(T, field)
            if ft == Int
                kwargs[field] = Int(val)
            elseif ft == Float64
                kwargs[field] = Float64(val)
            elseif ft == Bool
                kwargs[field] = Bool(val)
            else
                kwargs[field] = val
            end
        end
    end
    return T(; kwargs...)
end

#==============================================================================#
# Simulation Runner
#==============================================================================#

function run_simulation_api(;
    n_households::Int = 1000,
    n_firms::Int = 80,
    periods::Int = 120,
    seed::Union{Int, Nothing} = nothing,
    # EconomyParams overrides (init params)
    economy_overrides::Dict{Symbol, Any} = Dict{Symbol, Any}(),
    # Simulation parameter structs (all optional, defaults used if not provided)
    wage_params::WageParams = WageParams(),
    inventory_params::InventoryParams = InventoryParams(),
    market_params::MarketParams = MarketParams(),
    credit_params::CreditParams = CreditParams(),
    investment_params::InvestmentParams = InvestmentParams(),
    firm_dynamics_params::FirmDynamicsParams = FirmDynamicsParams(),
    productivity_params::ProductivityParams = ProductivityParams(),
    pricing_params::PricingParams = PricingParams(),
    job_search_params::JobSearchParams = JobSearchParams(),
    fiscal_params::FiscalPolicyParams = FiscalPolicyParams(),
    production_params::ProductionParams = ProductionParams(),
    labor_market_params::LaborMarketParams = LaborMarketParams(),
    housing_params::HousingParams = HousingParams(),
)
    rng = isnothing(seed) ? Random.default_rng() : Random.MersenneTwister(seed)

    # Build EconomyParams with overrides
    economy_kwargs = Dict{Symbol, Any}(:n_households => n_households, :n_firms => n_firms)
    merge!(economy_kwargs, economy_overrides)
    params = EconomyParams(; economy_kwargs...)

    # Initialize economy
    economy = initialize_economy(params, rng)

    # Verify starting state
    is_valid = verify_initial_equilibrium(economy)

    # Run simulation and collect history
    history = StepMetrics[]
    last_metrics = nothing

    for t in 1:periods
        metrics = step!(
            economy, params;
            wage_params = wage_params,
            inventory_params = inventory_params,
            market_params = market_params,
            credit_params = credit_params,
            investment_params = investment_params,
            firm_dynamics_params = firm_dynamics_params,
            productivity_params = productivity_params,
            pricing_params = pricing_params,
            job_search_params = job_search_params,
            fiscal_params = fiscal_params,
            production_params = production_params,
            labor_market_params = labor_market_params,
            rng = rng,
            last_metrics = last_metrics
        )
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

        # Extract core parameters with defaults
        # Support both 'periods' and 'steps' for backward compatibility
        n_households = get(body, :n_households, 1000)
        n_firms = get(body, :n_firms, 80)
        periods = get(body, :periods, get(body, :steps, get(body, :months, 120)))
        seed = get(body, :seed, nothing)

        # Validate core params
        n_households = clamp(n_households, 100, 100000)
        n_firms = clamp(n_firms, 10, 10000)
        periods = clamp(periods, 12, 1200)  # 1-100 years

        # Extract EconomyParams overrides (flat init params at top level for backward compat)
        economy_overrides = Dict{Symbol, Any}()
        for field in fieldnames(EconomyParams)
            field in (:n_households, :n_firms) && continue  # handled above
            val = get(body, field, nothing)
            if !isnothing(val)
                ft = fieldtype(EconomyParams, field)
                economy_overrides[field] = ft == Int ? Int(val) : Float64(val)
            end
        end

        # Parse optional parameter structs from nested JSON objects
        # Each is keyed by its snake_case name (e.g., "wage_params": {...})
        param_structs = Dict{Symbol, Any}()
        for (key, T) in [
            (:wage_params, WageParams),
            (:inventory_params, InventoryParams),
            (:market_params, MarketParams),
            (:credit_params, CreditParams),
            (:investment_params, InvestmentParams),
            (:firm_dynamics_params, FirmDynamicsParams),
            (:productivity_params, ProductivityParams),
            (:pricing_params, PricingParams),
            (:job_search_params, JobSearchParams),
            (:fiscal_params, FiscalPolicyParams),
            (:production_params, ProductionParams),
            (:labor_market_params, LaborMarketParams),
            (:housing_params, HousingParams),
        ]
            val = get(body, key, nothing)
            if !isnothing(val)
                param_structs[key] = parse_param_struct(T, val)
            end
        end

        # Run simulation
        result = run_simulation_api(;
            n_households = n_households,
            n_firms = n_firms,
            periods = periods,
            seed = seed,
            economy_overrides = economy_overrides,
            param_structs...,
        )

        return HTTP.Response(200, cors_headers(), JSON3.write(result))
    catch e
        @error "Simulation error" exception=(e, catch_backtrace())
        error_response = Dict(:error => string(e))
        return HTTP.Response(500, cors_headers(), JSON3.write(error_response))
    end
end

function handle_params(req::HTTP.Request)
    # Return all parameter structs with their field names, types, and default values
    function struct_info(::Type{T}) where T
        fields = []
        defaults = T()  # Create with all defaults
        for field in fieldnames(T)
            ft = fieldtype(T, field)
            push!(fields, Dict(
                :name => string(field),
                :type => string(ft),
                :default => getfield(defaults, field),
            ))
        end
        return fields
    end

    response = Dict(
        :economy_params => struct_info(EconomyParams),
        :wage_params => struct_info(WageParams),
        :inventory_params => struct_info(InventoryParams),
        :market_params => struct_info(MarketParams),
        :credit_params => struct_info(CreditParams),
        :investment_params => struct_info(InvestmentParams),
        :firm_dynamics_params => struct_info(FirmDynamicsParams),
        :productivity_params => struct_info(ProductivityParams),
        :pricing_params => struct_info(PricingParams),
        :job_search_params => struct_info(JobSearchParams),
        :fiscal_params => struct_info(FiscalPolicyParams),
        :production_params => struct_info(ProductionParams),
        :labor_market_params => struct_info(LaborMarketParams),
        :housing_params => struct_info(HousingParams),
    )
    return HTTP.Response(200, cors_headers(), JSON3.write(response))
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
    elseif path == "/api/params" && method == "GET"
        return handle_params(req)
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
    @info "  GET  /api/params    - List all parameter structs with defaults"
    @info "  POST /api/simulate  - Run simulation"
    
    # Start server
    HTTP.serve(router, HOST, PORT)
end

main()
