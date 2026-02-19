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

"""
    json_to_native(value)

Convert JSON3 wrapper types into plain Julia Dict/Vector containers.
"""
function json_to_native(value)
    if value isa JSON3.Object
        return Dict{String, Any}(string(k) => json_to_native(v) for (k, v) in pairs(value))
    elseif value isa JSON3.Array
        return [json_to_native(v) for v in value]
    elseif value isa AbstractDict
        return Dict{String, Any}(string(k) => json_to_native(v) for (k, v) in pairs(value))
    elseif value isa AbstractVector
        return [json_to_native(v) for v in value]
    else
        return value
    end
end

function normalize_init_mode(init_mode)::Symbol
    mode = if init_mode isa Symbol
        init_mode
    elseif init_mode isa AbstractString
        Symbol(lowercase(strip(String(init_mode))))
    else
        error("init_mode must be a string or symbol.")
    end

    if !(mode in (:scratch, :checkpoint))
        error("Invalid init_mode='$mode'. Valid values are 'scratch' and 'checkpoint'.")
    end
    return mode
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
    init_mode::Union{Symbol, String} = :checkpoint,
    checkpoint_path::Union{String, Nothing} = nothing,
    warmup_months::Int = -1,  # -1 = auto (defaults to 240 regardless of preset)
    parameters_path::Union{String, Nothing} = nothing,
    parameter_overrides::Union{Dict{String, Any}, Nothing} = nothing,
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
    # Explicit API/script overrides are always the top merge layer.
    # Merge order is enforced in resolve_runtime_parameter_set:
    # defaults -> preset -> parameters.yaml -> explicit overrides.
    explicit_overrides = isnothing(parameter_overrides) ? Dict{String, Any}() : copy(parameter_overrides)
    economy_overrides = if haskey(explicit_overrides, "economy")
        raw = explicit_overrides["economy"]
        raw isa AbstractDict || error("parameter_overrides.economy must be a dictionary of economy fields.")
        Dict{String, Any}(string(k) => v for (k, v) in pairs(raw))
    else
        Dict{String, Any}()
    end

    economy_overrides["n_households"] = n_households
    economy_overrides["n_firms"] = n_firms
    !isnothing(initial_wealth) && (economy_overrides["initial_wealth"] = initial_wealth)
    !isnothing(initial_firm_cash) && (economy_overrides["initial_firm_cash"] = initial_firm_cash)
    !isnothing(base_markup) && (economy_overrides["base_markup"] = base_markup)
    !isnothing(wealth_inequality) && (economy_overrides["wealth_inequality"] = wealth_inequality)
    !isnothing(output_buffer) && (economy_overrides["output_buffer"] = output_buffer)
    !isnothing(init_employment_rate) && (economy_overrides["init_employment_rate"] = init_employment_rate)
    !isnothing(init_inventory_months) && (economy_overrides["init_inventory_months"] = init_inventory_months)
    !isnothing(init_debt_multiplier) && (economy_overrides["init_debt_multiplier"] = init_debt_multiplier)
    !isnothing(init_loan_fraction) && (economy_overrides["init_loan_fraction"] = init_loan_fraction)
    !isnothing(init_loan_months) && (economy_overrides["init_loan_months"] = init_loan_months)
    !isnothing(init_retained_earnings) && (economy_overrides["init_retained_earnings"] = init_retained_earnings)
    !isnothing(init_borrower_cash) && (economy_overrides["init_borrower_cash"] = init_borrower_cash)
    explicit_overrides["economy"] = economy_overrides

    resolved = resolve_runtime_parameter_set(
        preset = isnothing(preset) ? active_baseline_preset() : preset,
        parameters_path = isnothing(parameters_path) ? default_parameters_yaml_path() : parameters_path,
        explicit_overrides = explicit_overrides,
    )
    params = resolved.params

    actual_init_mode = normalize_init_mode(init_mode)
    actual_checkpoint_path = if actual_init_mode == :checkpoint
        raw = isnothing(checkpoint_path) ? default_runtime_checkpoint_path() : checkpoint_path
        abspath(String(raw))
    else
        nothing
    end

    # Determine warmup independently of preset selection.
    requested_warmup = if warmup_months >= 0
        warmup_months
    else
        240  # 20-year warmup default for baseline realism runs
    end
    actual_warmup = actual_init_mode == :checkpoint ? 0 : requested_warmup
    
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
        init_mode = actual_init_mode,
        checkpoint_path = actual_checkpoint_path,
        warmup_months = actual_warmup,
        seed = seed,
        ai_disruption = ai_params,
        resolved.step_kwargs...
    )
    
    # Get summary
    summary = summarize_history(history)
    
    return Dict(
        :config => Dict(
            :n_households => n_households,
            :n_firms => n_firms,
            :periods => periods,
            :seed => seed,
            :preset => resolved.applied_preset,
            :parameters_path => resolved.parameters_path,
            :init_mode => String(actual_init_mode),
            :checkpoint_path => actual_checkpoint_path,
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
        init_mode = get(body, :init_mode, "checkpoint")
        checkpoint_path = get(body, :checkpoint_path, nothing)
        warmup_months = get(body, :warmup_months, -1)
        parameters_path = get(body, :parameters_path, nothing)
        raw_parameter_overrides = get(body, :parameter_overrides, nothing)
        parameter_overrides = if isnothing(raw_parameter_overrides)
            nothing
        else
            native = json_to_native(raw_parameter_overrides)
            native isa AbstractDict || error("parameter_overrides must be a dictionary.")
            Dict{String, Any}(string(k) => v for (k, v) in pairs(native))
        end
        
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
            init_mode = String(init_mode),
            checkpoint_path = isnothing(checkpoint_path) ? nothing : String(checkpoint_path),
            warmup_months = warmup_months,
            parameters_path = isnothing(parameters_path) ? nothing : String(parameters_path),
            parameter_overrides = parameter_overrides,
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
