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

"""
    metrics_to_dict(m::StepMetrics)

Convert a StepMetrics struct to a Dict using Julia reflection.
Automatically includes ALL fields — no manual listing needed.
"""
function metrics_to_dict(m::StepMetrics)
    Dict(Symbol(fn) => getfield(m, fn) for fn in fieldnames(StepMetrics))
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
    
    # AI disruption diagnostics
    ai_diagnostics = nothing
    if economy.ai_disruption !== nothing && economy.ai_disruption.enabled
        ai_diagnostics = Dict(
            :cumulative_ai_layoffs => economy.cumulative_ai_layoffs,
            :ai_layoffs_this_step => economy.ai_layoffs_this_step,
            :pride_holdout_count => economy.pride_holdout_count,
            :white_collar_unemployed => economy.white_collar_unemployed,
            :blue_collar_unemployed => economy.blue_collar_unemployed,
        )
    end
    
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
        :ai_disruption_diagnostics => ai_diagnostics,
    )
end

#==============================================================================#
# Simulation Runner
#==============================================================================#

function run_simulation_api(;
    n_households::Int = 20000,
    n_firms::Int = 920,
    periods::Int = 480,
    seed::Union{Int, Nothing} = nothing,
    preset::Union{String, Nothing} = nothing,
    warmup_months::Int = -1,  # -1 = auto (240 for presets, 0 for custom)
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
    # AI Disruption params
    ai_disruption_enabled::Union{Bool, Nothing} = nothing,
    ai_disruption_start_step::Union{Int, Nothing} = nothing,
    ai_disruption_layoff_rate::Union{Float64, Nothing} = nothing,
    ai_disruption_layoff_ramp_years::Union{Int, Nothing} = nothing,
    ai_disruption_max_layoff_rate::Union{Float64, Nothing} = nothing,
    ai_disruption_professional_heavy_multiplier::Union{Float64, Nothing} = nothing,
    ai_disruption_professional_pride_months::Union{Int, Nothing} = nothing,
    ai_disruption_govt_stimulus_cap_gdp_share::Union{Float64, Nothing} = nothing,
    ai_disruption_productivity_surge_factor::Union{Float64, Nothing} = nothing,
)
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
    
    # Load preset parameters if specified
    preset_kwargs = Dict{Symbol, Any}()
    preset_name = nothing
    preset_description = nothing
    if !isnothing(preset)
        preset_data = load_preset(preset)
        preset_name = preset_data.name
        preset_description = preset_data.description
        # Pass all preset params to run_simulation_with_economy
        for field in [:stock_market_params, :housing_market_params, :banking_params,
                      :fed_params, :qe_params, :bailout_params, :stimulus_params, :firm_debt_params]
            if hasfield(typeof(preset_data), field)
                preset_kwargs[field] = getfield(preset_data, field)
            end
        end
    end
    
    # Determine warmup
    actual_warmup = if warmup_months >= 0
        warmup_months
    elseif !isnothing(preset)
        240  # 20 years warmup for presets
    else
        0    # No warmup for custom
    end
    
    # Set up AI Disruption params BEFORE simulation runs
    # (Must be set before run_simulation_with_economy so the step function can use them)
    ai_params = nothing
    if !isnothing(ai_disruption_enabled) || !isnothing(ai_disruption_start_step)
        ai_params = AIDisruptionParams(
            enabled = something(ai_disruption_enabled, false),
            start_step = something(ai_disruption_start_step, 480),
            layoff_rate = something(ai_disruption_layoff_rate, 0.25),
            layoff_ramp_years = something(ai_disruption_layoff_ramp_years, 5),
            max_layoff_rate = something(ai_disruption_max_layoff_rate, 0.25),
            professional_heavy_multiplier = something(ai_disruption_professional_heavy_multiplier, 2.5),
            professional_pride_months = something(ai_disruption_professional_pride_months, 12),
            govt_stimulus_cap_gdp_share = something(ai_disruption_govt_stimulus_cap_gdp_share, 0.10),
            productivity_surge_factor = something(ai_disruption_productivity_surge_factor, 1.1),
        )
    end
    
    # Use run_simulation_with_economy for warmup + full feature support
    history, economy = run_simulation_with_economy(
        params, periods;
        warmup_months = actual_warmup,
        seed = seed,
        ai_disruption = ai_params,
        preset_kwargs...
    )
    
    # Get summary
    summary = summarize_history(history)
    
    return Dict(
        :config => Dict(
            :n_households => n_households,
            :n_firms => n_firms,
            :periods => periods,
            :seed => seed,
            :preset => preset_name,
            :warmup_months => actual_warmup,
        ),
        :initial_valid => true,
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
        :version => "2.0.0",
    )
    return HTTP.Response(200, cors_headers(), JSON3.write(response))
end

function handle_presets(req::HTTP.Request)
    presets = []
    for name in EconSim.Presets.list_presets()
        preset = load_preset(name)
        push!(presets, Dict(
            :name => name,
            :display_name => preset.name,
            :description => preset.description,
        ))
    end
    return HTTP.Response(200, cors_headers(), JSON3.write(presets))
end

function handle_simulate(req::HTTP.Request)
    try
        # Parse request body
        body = JSON3.read(String(req.body))
        
        # Extract parameters with defaults
        # Support both 'periods' and 'steps' for backward compatibility
        n_households = get(body, :n_households, 20000)
        n_firms = get(body, :n_firms, 920)
        periods = get(body, :periods, get(body, :steps, get(body, :months, 480)))
        seed = get(body, :seed, nothing)
        preset = get(body, :preset, nothing)
        warmup_months = get(body, :warmup_months, -1)
        
        # Validate core params
        n_households = clamp(n_households, 100, 100000)
        n_firms = clamp(n_firms, 10, 10000)
        periods = clamp(periods, 12, 2400)  # 1-200 years
        warmup_months = clamp(warmup_months, -1, 600)  # max 50 years warmup
        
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
        
        # Extract AI disruption params
        ai_disruption = get(body, :ai_disruption, nothing)
        ai_disruption_enabled = nothing
        ai_disruption_start_step = nothing
        ai_disruption_layoff_rate = nothing
        ai_disruption_layoff_ramp_years = nothing
        ai_disruption_max_layoff_rate = nothing
        ai_disruption_professional_heavy_multiplier = nothing
        ai_disruption_professional_pride_months = nothing
        ai_disruption_govt_stimulus_cap_gdp_share = nothing
        ai_disruption_productivity_surge_factor = nothing
        
        if !isnothing(ai_disruption)
            ai_disruption_enabled = get(ai_disruption, :enabled, nothing)
            ai_disruption_start_step = get(ai_disruption, :start_step, nothing)
            ai_disruption_layoff_rate = get(ai_disruption, :layoff_rate, nothing)
            ai_disruption_layoff_ramp_years = get(ai_disruption, :layoff_ramp_years, nothing)
            ai_disruption_max_layoff_rate = get(ai_disruption, :max_layoff_rate, nothing)
            ai_disruption_professional_heavy_multiplier = get(ai_disruption, :professional_heavy_multiplier, nothing)
            ai_disruption_professional_pride_months = get(ai_disruption, :professional_pride_months, nothing)
            ai_disruption_govt_stimulus_cap_gdp_share = get(ai_disruption, :govt_stimulus_cap_gdp_share, nothing)
            ai_disruption_productivity_surge_factor = get(ai_disruption, :productivity_surge_factor, nothing)
        end
        
        # Run simulation
        result = run_simulation_api(;
            n_households = n_households,
            n_firms = n_firms,
            periods = periods,
            seed = seed,
            preset = isnothing(preset) ? nothing : String(preset),
            warmup_months = warmup_months,
            init_kwargs...,
            ai_disruption_enabled = ai_disruption_enabled,
            ai_disruption_start_step = ai_disruption_start_step,
            ai_disruption_layoff_rate = ai_disruption_layoff_rate,
            ai_disruption_layoff_ramp_years = ai_disruption_layoff_ramp_years,
            ai_disruption_max_layoff_rate = ai_disruption_max_layoff_rate,
            ai_disruption_professional_heavy_multiplier = ai_disruption_professional_heavy_multiplier,
            ai_disruption_professional_pride_months = ai_disruption_professional_pride_months,
            ai_disruption_govt_stimulus_cap_gdp_share = ai_disruption_govt_stimulus_cap_gdp_share,
            ai_disruption_productivity_surge_factor = ai_disruption_productivity_surge_factor,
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
    elseif path == "/api/presets" && method == "GET"
        return handle_presets(req)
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
    @info "  GET  /api/presets   - List available presets"
    
    # Start server
    HTTP.serve(router, HOST, PORT)
end

main()
