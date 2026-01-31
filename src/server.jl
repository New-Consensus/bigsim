# HTTP API Server for Dashboard
# Exposes simulation endpoints for the Next.js frontend

using HTTP
using JSON3
using Sockets
using Dates

# Include the stabilizer module
include("stabilizer.jl")

const PORT = 8765
const RUNS_DIR = joinpath(dirname(@__DIR__), "runs")

# Ensure runs directory exists
mkpath(RUNS_DIR)

"""
Save simulation result to disk for later analysis.
"""
function save_run(result, config; prefix="single")
    timestamp = Dates.format(now(), "yyyy-mm-dd_HH-MM-SS")
    filename = "$(prefix)_$(timestamp).json"
    filepath = joinpath(RUNS_DIR, filename)
    
    data = Dict(
        "timestamp" => string(now()),
        "config" => config,
        "history" => result.history,
        "interventions" => result.interventions,
        "final" => result.final
    )
    
    open(filepath, "w") do f
        JSON3.write(f, data)
    end
    
    return filename
end

"""
    handle_simulate(req)

Run a simulation with optional policy intervention, creative destruction, productivity dynamics, and AI revolution.

POST body:
{
    "periods": 100,              # Number of periods (4 = 1 year)
    "use_policy": false,         # Whether to apply simple_policy interventions
    "check_every": 4,            # Check stability every N periods
    
    # Phase 1 & 2: Creative Destruction
    "enable_firm_exit": false,   # Enable Phase 1 creative destruction
    "bankruptcy_threshold": 4,   # Periods of insolvency before firm exits
    "enable_firm_entry": false,  # Enable Phase 2 creative destruction (new firms)
    "entry_rate": 0.02,          # Base entry probability per period (fraction of active firms)
    "min_unemployment": 0.02,    # Minimum unemployment rate for firm entry
    
    # Phase 3: Productivity Dynamics
    "enable_productivity": false,      # Enable productivity dynamics
    "productivity_growth": 0.02,       # Annual productivity growth rate (2%)
    "shock_probability": 0.02,         # Chance of shock per firm per period
    "shock_magnitude_min": 0.90,       # Minimum shock multiplier (-10%)
    "shock_magnitude_max": 1.15,       # Maximum shock multiplier (+15%)
    
    # Phase 5: AI Revolution
    "enable_ai": false,                # Enable AI revolution
    "ai_start_period": 40,             # Period when AI becomes available (default: year 10)
    "ai_adoption_rate": 0.05,          # Fraction of non-AI firms adopting per period
    "ai_productivity_boost": 4.0,      # Productivity multiplier for AI firms (4x)
    "ai_labor_reduction": 0.75         # Labor needs reduction for AI firms (75%)
}
"""
function handle_simulate(req)
    try
        body = JSON3.read(String(req.body))
        
        periods = get(body, :periods, 100)
        use_policy = get(body, :use_policy, false)
        check_every = get(body, :check_every, 4)
        
        # Phase 1 & 2 params
        enable_firm_exit = get(body, :enable_firm_exit, false)
        bankruptcy_threshold = get(body, :bankruptcy_threshold, 4)
        enable_firm_entry = get(body, :enable_firm_entry, false)
        entry_rate = get(body, :entry_rate, 0.02)
        min_unemployment = get(body, :min_unemployment, 0.02)
        startup_capital_ratio = get(body, :startup_capital_ratio, 0.5)
        
        # Phase 3 params
        enable_productivity = get(body, :enable_productivity, false)
        productivity_growth = get(body, :productivity_growth, 0.02)
        shock_probability = get(body, :shock_probability, 0.02)
        shock_magnitude_min = get(body, :shock_magnitude_min, 0.90)
        shock_magnitude_max = get(body, :shock_magnitude_max, 1.15)
        
        # Phase 5: AI Revolution params
        enable_ai = get(body, :enable_ai, false)
        ai_start_period = get(body, :ai_start_period, 40)
        ai_adoption_rate = get(body, :ai_adoption_rate, 0.05)
        ai_productivity_boost = get(body, :ai_productivity_boost, 4.0)
        ai_labor_reduction = get(body, :ai_labor_reduction, 0.75)
        
        # Run simulation
        result = run_with_stabilization(
            periods = periods,
            check_every = check_every,
            verbose = false,
            policy_fn = use_policy ? simple_policy : nothing,
            # Phase 1 & 2
            enable_firm_exit = enable_firm_exit,
            bankruptcy_threshold = bankruptcy_threshold,
            enable_firm_entry = enable_firm_entry,
            entry_rate = entry_rate,
            min_unemployment = min_unemployment,
            startup_capital_ratio = startup_capital_ratio,
            # Phase 3
            enable_productivity = enable_productivity,
            productivity_growth = productivity_growth,
            shock_probability = shock_probability,
            shock_magnitude_min = shock_magnitude_min,
            shock_magnitude_max = shock_magnitude_max,
            # Phase 5: AI Revolution
            enable_ai = enable_ai,
            ai_start_period = ai_start_period,
            ai_adoption_rate = ai_adoption_rate,
            ai_productivity_boost = ai_productivity_boost,
            ai_labor_reduction = ai_labor_reduction
        )
        
        config = Dict(
            "periods" => periods,
            "use_policy" => use_policy,
            "check_every" => check_every,
            # Phase 1 & 2
            "enable_firm_exit" => enable_firm_exit,
            "bankruptcy_threshold" => bankruptcy_threshold,
            "enable_firm_entry" => enable_firm_entry,
            "entry_rate" => entry_rate,
            "min_unemployment" => min_unemployment,
            "startup_capital_ratio" => startup_capital_ratio,
            # Phase 3
            "enable_productivity" => enable_productivity,
            "productivity_growth" => productivity_growth,
            "shock_probability" => shock_probability,
            "shock_magnitude_min" => shock_magnitude_min,
            "shock_magnitude_max" => shock_magnitude_max,
            # Phase 5: AI Revolution
            "enable_ai" => enable_ai,
            "ai_start_period" => ai_start_period,
            "ai_adoption_rate" => ai_adoption_rate,
            "ai_productivity_boost" => ai_productivity_boost,
            "ai_labor_reduction" => ai_labor_reduction
        )
        
        # Save run for later analysis
        run_file = save_run(result, config, prefix="single")
        
        # Format response
        response_data = Dict(
            "history" => result.history,
            "interventions" => result.interventions,
            "final" => result.final,
            "config" => config,
            "saved_as" => run_file
        )
        
        # Add firm exit stats if enabled
        if (enable_firm_exit || enable_ai) && result.firm_exit_stats !== nothing
            response_data["firm_exit_stats"] = result.firm_exit_stats
        end
        
        # Add firm entry stats if enabled
        if (enable_firm_entry || enable_ai) && result.firm_entry_stats !== nothing
            response_data["firm_entry_stats"] = result.firm_entry_stats
        end
        
        # Add productivity stats if enabled
        if (enable_productivity || enable_ai) && result.productivity_stats !== nothing
            response_data["productivity_stats"] = result.productivity_stats
        end
        
        # Add AI stats if enabled
        if enable_ai && result.ai_stats !== nothing
            response_data["ai_stats"] = result.ai_stats
        end
        
        return HTTP.Response(200, 
            ["Content-Type" => "application/json", "Access-Control-Allow-Origin" => "*"],
            JSON3.write(response_data)
        )
    catch e
        @error "Simulation error" exception=(e, catch_backtrace())
        return HTTP.Response(500,
            ["Content-Type" => "application/json", "Access-Control-Allow-Origin" => "*"],
            JSON3.write(Dict("error" => string(e)))
        )
    end
end

"""
    handle_batch(req)

Run multiple simulations for statistical analysis.

POST body:
{
    "runs": 10,                  # Number of simulation runs
    "periods": 100,              # Periods per run
    "use_policy": false,         # Whether to apply policy
    "check_every": 4,
    
    # Phase 1 & 2: Creative Destruction
    "enable_firm_exit": false,   # Enable Phase 1 creative destruction
    "bankruptcy_threshold": 4,   # Periods of insolvency before firm exits
    "enable_firm_entry": false,  # Enable Phase 2 creative destruction (new firms)
    "entry_rate": 0.02,          # Base entry probability per period
    "min_unemployment": 0.02,    # Minimum unemployment rate for firm entry
    
    # Phase 3: Productivity Dynamics
    "enable_productivity": false,      # Enable productivity dynamics
    "productivity_growth": 0.02,       # Annual productivity growth rate (2%)
    "shock_probability": 0.02,         # Chance of shock per firm per period
    "shock_magnitude_min": 0.90,       # Minimum shock multiplier (-10%)
    "shock_magnitude_max": 1.15,       # Maximum shock multiplier (+15%)
    
    # Phase 5: AI Revolution
    "enable_ai": false,                # Enable AI revolution
    "ai_start_period": 40,             # Period when AI becomes available
    "ai_adoption_rate": 0.05,          # Fraction of non-AI firms adopting per period
    "ai_productivity_boost": 4.0,      # Productivity multiplier for AI firms
    "ai_labor_reduction": 0.75         # Labor needs reduction for AI firms
}
"""
function handle_batch(req)
    try
        body = JSON3.read(String(req.body))
        
        runs = get(body, :runs, 10)
        periods = get(body, :periods, 100)
        use_policy = get(body, :use_policy, false)
        check_every = get(body, :check_every, 4)
        
        # Phase 1 & 2 params
        enable_firm_exit = get(body, :enable_firm_exit, false)
        bankruptcy_threshold = get(body, :bankruptcy_threshold, 4)
        enable_firm_entry = get(body, :enable_firm_entry, false)
        entry_rate = get(body, :entry_rate, 0.02)
        min_unemployment = get(body, :min_unemployment, 0.02)
        startup_capital_ratio = get(body, :startup_capital_ratio, 0.5)
        
        # Phase 3 params
        enable_productivity = get(body, :enable_productivity, false)
        productivity_growth = get(body, :productivity_growth, 0.02)
        shock_probability = get(body, :shock_probability, 0.02)
        shock_magnitude_min = get(body, :shock_magnitude_min, 0.90)
        shock_magnitude_max = get(body, :shock_magnitude_max, 1.15)
        
        # Phase 5: AI Revolution params
        enable_ai = get(body, :enable_ai, false)
        ai_start_period = get(body, :ai_start_period, 40)
        ai_adoption_rate = get(body, :ai_adoption_rate, 0.05)
        ai_productivity_boost = get(body, :ai_productivity_boost, 4.0)
        ai_labor_reduction = get(body, :ai_labor_reduction, 0.75)
        
        all_results = []
        
        for i in 1:runs
            result = run_with_stabilization(
                periods = periods,
                check_every = check_every,
                verbose = false,
                policy_fn = use_policy ? simple_policy : nothing,
                # Phase 1 & 2
                enable_firm_exit = enable_firm_exit,
                bankruptcy_threshold = bankruptcy_threshold,
                enable_firm_entry = enable_firm_entry,
                entry_rate = entry_rate,
                min_unemployment = min_unemployment,
                startup_capital_ratio = startup_capital_ratio,
                # Phase 3
                enable_productivity = enable_productivity,
                productivity_growth = productivity_growth,
                shock_probability = shock_probability,
                shock_magnitude_min = shock_magnitude_min,
                shock_magnitude_max = shock_magnitude_max,
                # Phase 5: AI Revolution
                enable_ai = enable_ai,
                ai_start_period = ai_start_period,
                ai_adoption_rate = ai_adoption_rate,
                ai_productivity_boost = ai_productivity_boost,
                ai_labor_reduction = ai_labor_reduction
            )
            
            run_result = Dict(
                "run" => i,
                "history" => result.history,
                "interventions" => result.interventions,
                "final" => result.final
            )
            
            # Add firm exit stats if enabled
            if (enable_firm_exit || enable_ai) && result.firm_exit_stats !== nothing
                run_result["firm_exit_stats"] = result.firm_exit_stats
            end
            
            # Add firm entry stats if enabled
            if (enable_firm_entry || enable_ai) && result.firm_entry_stats !== nothing
                run_result["firm_entry_stats"] = result.firm_entry_stats
            end
            
            # Add productivity stats if enabled
            if (enable_productivity || enable_ai) && result.productivity_stats !== nothing
                run_result["productivity_stats"] = result.productivity_stats
            end
            
            # Add AI stats if enabled
            if enable_ai && result.ai_stats !== nothing
                run_result["ai_stats"] = result.ai_stats
            end
            
            push!(all_results, run_result)
        end
        
        # Compute aggregate statistics
        final_unemployment = [r["final"]["unemployment_rate"] for r in all_results]
        final_gdp = [r["final"]["gdp"] for r in all_results]
        intervention_counts = [length(r["interventions"]) for r in all_results]
        
        stats = Dict(
            "unemployment" => Dict(
                "mean" => mean(final_unemployment),
                "std" => std(final_unemployment),
                "min" => minimum(final_unemployment),
                "max" => maximum(final_unemployment)
            ),
            "gdp" => Dict(
                "mean" => mean(final_gdp),
                "std" => std(final_gdp),
                "min" => minimum(final_gdp),
                "max" => maximum(final_gdp)
            ),
            "interventions" => Dict(
                "mean" => mean(intervention_counts),
                "total" => sum(intervention_counts)
            )
        )
        
        # Add firm exit aggregate stats if enabled
        if enable_firm_exit || enable_ai
            total_exits = [get(r, "firm_exit_stats", Dict("total_exits" => 0))["total_exits"] for r in all_results]
            stats["firm_exits"] = Dict(
                "mean" => mean(total_exits),
                "total" => sum(total_exits),
                "min" => minimum(total_exits),
                "max" => maximum(total_exits)
            )
        end
        
        # Add firm entry aggregate stats if enabled
        if enable_firm_entry || enable_ai
            total_entries = [get(r, "firm_entry_stats", Dict("total_entries" => 0))["total_entries"] for r in all_results]
            stats["firm_entries"] = Dict(
                "mean" => mean(total_entries),
                "total" => sum(total_entries),
                "min" => minimum(total_entries),
                "max" => maximum(total_entries)
            )
        end
        
        # Add productivity aggregate stats if enabled
        if enable_productivity || enable_ai
            productivity_growth_values = [
                get(get(r, "productivity_stats", Dict()), "productivity_growth_pct", 0.0) 
                for r in all_results
            ]
            total_shocks = [
                get(get(r, "productivity_stats", Dict()), "total_shocks", 0)
                for r in all_results
            ]
            stats["productivity"] = Dict(
                "growth_pct_mean" => mean(productivity_growth_values),
                "growth_pct_std" => std(productivity_growth_values),
                "growth_pct_min" => minimum(productivity_growth_values),
                "growth_pct_max" => maximum(productivity_growth_values),
                "total_shocks_mean" => mean(total_shocks),
                "total_shocks_total" => sum(total_shocks)
            )
        end
        
        # Add AI aggregate stats if enabled
        if enable_ai
            ai_adoption_pcts = [
                get(get(r, "ai_stats", Dict()), "ai_adoption_pct", 0.0) 
                for r in all_results
            ]
            ai_displaced = [
                get(get(r, "ai_stats", Dict()), "total_workers_displaced", 0)
                for r in all_results
            ]
            stats["ai"] = Dict(
                "adoption_pct_mean" => mean(ai_adoption_pcts),
                "adoption_pct_std" => std(ai_adoption_pcts),
                "adoption_pct_min" => minimum(ai_adoption_pcts),
                "adoption_pct_max" => maximum(ai_adoption_pcts),
                "workers_displaced_mean" => mean(ai_displaced),
                "workers_displaced_total" => sum(ai_displaced)
            )
        end
        
        response_data = Dict(
            "runs" => all_results,
            "stats" => stats,
            "config" => Dict(
                "runs" => runs,
                "periods" => periods,
                "use_policy" => use_policy,
                "check_every" => check_every,
                # Phase 1 & 2
                "enable_firm_exit" => enable_firm_exit,
                "bankruptcy_threshold" => bankruptcy_threshold,
                "enable_firm_entry" => enable_firm_entry,
                "entry_rate" => entry_rate,
                "min_unemployment" => min_unemployment,
                "startup_capital_ratio" => startup_capital_ratio,
                # Phase 3
                "enable_productivity" => enable_productivity,
                "productivity_growth" => productivity_growth,
                "shock_probability" => shock_probability,
                "shock_magnitude_min" => shock_magnitude_min,
                "shock_magnitude_max" => shock_magnitude_max,
                # Phase 5: AI Revolution
                "enable_ai" => enable_ai,
                "ai_start_period" => ai_start_period,
                "ai_adoption_rate" => ai_adoption_rate,
                "ai_productivity_boost" => ai_productivity_boost,
                "ai_labor_reduction" => ai_labor_reduction
            )
        )
        
        return HTTP.Response(200,
            ["Content-Type" => "application/json", "Access-Control-Allow-Origin" => "*"],
            JSON3.write(response_data)
        )
    catch e
        @error "Batch simulation error" exception=(e, catch_backtrace())
        return HTTP.Response(500,
            ["Content-Type" => "application/json", "Access-Control-Allow-Origin" => "*"],
            JSON3.write(Dict("error" => string(e)))
        )
    end
end

"""
    handle_health(req)

Health check endpoint.
"""
function handle_health(req)
    return HTTP.Response(200,
        ["Content-Type" => "application/json", "Access-Control-Allow-Origin" => "*"],
        JSON3.write(Dict("status" => "ok", "timestamp" => string(now())))
    )
end

"""
CORS preflight handler
"""
function handle_options(req)
    return HTTP.Response(204, [
        "Access-Control-Allow-Origin" => "*",
        "Access-Control-Allow-Methods" => "GET, POST, OPTIONS",
        "Access-Control-Allow-Headers" => "Content-Type"
    ])
end

"""
Router
"""
function router(req)
    method = req.method
    path = HTTP.URI(req.target).path
    
    # Handle CORS preflight
    if method == "OPTIONS"
        return handle_options(req)
    end
    
    # Route requests
    if path == "/health" && method == "GET"
        return handle_health(req)
    elseif path == "/simulate" && method == "POST"
        return handle_simulate(req)
    elseif path == "/batch" && method == "POST"
        return handle_batch(req)
    else
        return HTTP.Response(404,
            ["Content-Type" => "application/json", "Access-Control-Allow-Origin" => "*"],
            JSON3.write(Dict("error" => "Not found: $method $path"))
        )
    end
end

"""
Start the server
"""
function start_server(; port=PORT)
    println("Starting BeforeIT simulation server on http://localhost:$port")
    println("Endpoints:")
    println("  GET  /health   - Health check")
    println("  POST /simulate - Run single simulation")
    println("  POST /batch    - Run batch simulations")
    println()
    
    HTTP.serve(router, "0.0.0.0", port)
end

# Run server if executed directly
if abspath(PROGRAM_FILE) == @__FILE__
    start_server()
end
