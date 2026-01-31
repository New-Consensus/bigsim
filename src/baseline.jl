# Basic BeforeIT simulation setup
# Uses the Bank of Italy's BeforeIT.jl agent-based macroeconomic model

using BeforeIT
using Statistics

"""
    create_model(; country=:austria)

Create a BeforeIT model with default calibration.
Available countries: :austria, :italy
"""
function create_model(; country::Symbol=:austria)
    if country == :austria
        params = BeforeIT.AUSTRIA2010Q1.parameters
        init = BeforeIT.AUSTRIA2010Q1.initial_conditions
    elseif country == :italy
        params = BeforeIT.ITALY2010Q1.parameters
        init = BeforeIT.ITALY2010Q1.initial_conditions
    else
        error("Unknown country: $country. Use :austria or :italy")
    end
    
    return BeforeIT.Model(params, init)
end

"""
    get_unemployment_rate(model)

Calculate current unemployment rate from model state.
"""
function get_unemployment_rate(model)
    employed = sum(model.firms.N_i)
    labor_force = model.prop.H_act
    return (labor_force - employed) / labor_force
end

"""
    get_total_employment(model)

Get total number of employed workers.
"""
function get_total_employment(model)
    return sum(model.firms.N_i)
end

"""
    run_baseline(; periods=40, country=:austria, verbose=true)

Run a basic BeforeIT simulation.

# Arguments
- `periods`: Number of quarterly periods to simulate (default: 40 = 10 years)
- `country`: Calibration to use (:austria or :italy)
- `verbose`: Print progress and results

# Returns
Named tuple with:
- `model`: The final model state
- `gdp`: Vector of real GDP over time
- `unemployment`: Vector of unemployment rates over time
"""
function run_baseline(; periods::Int=40, country::Symbol=:austria, verbose::Bool=true)
    model = create_model(country=country)
    
    # Initial state
    initial_unemployment = get_unemployment_rate(model)
    
    if verbose
        println("Starting simulation: $periods periods, $country calibration")
        println("Labor force: $(model.prop.H_act)")
        println("Initial employment: $(Int(round(get_total_employment(model))))")
        println("Initial unemployment: $(round(initial_unemployment * 100, digits=1))%")
    end
    
    # Run full simulation - this populates model.data correctly
    BeforeIT.run!(model, periods)
    
    # Calculate unemployment at each period by re-running
    # (BeforeIT doesn't store unemployment history by default)
    # For now, just report final state
    
    final_unemployment = get_unemployment_rate(model)
    gdp = model.data.real_gdp
    
    if verbose
        println("\n=== Results after $periods periods ===")
        println("GDP: $(round(gdp[1], digits=0)) → $(round(gdp[end], digits=0))")
        println("GDP growth: $(round((gdp[end]/gdp[1] - 1) * 100, digits=1))%")
        println("Final employment: $(Int(round(get_total_employment(model))))")
        println("Final unemployment: $(round(final_unemployment * 100, digits=1))%")
    end
    
    return (
        model = model,
        gdp = gdp,
        initial_unemployment = initial_unemployment,
        final_unemployment = final_unemployment
    )
end

"""
    print_model_summary(model)

Print a summary of the current model state.
"""
function print_model_summary(model)
    println("=== Model Summary ===")
    println("Firms: $(model.prop.I)")
    println("Active households (labor force): $(model.prop.H_act)")
    println("Inactive households: $(model.prop.H_inact)")
    println()
    println("Current employment: $(Int(round(get_total_employment(model))))")
    println("Current unemployment rate: $(round(get_unemployment_rate(model) * 100, digits=1))%")
    println()
    gdp = model.data.real_gdp
    if length(gdp) > 0
        println("Latest GDP: $(round(gdp[end], digits=0))")
    end
end


# If run directly, execute a test simulation
if abspath(PROGRAM_FILE) == @__FILE__
    println("BeforeIT Economy Simulator - Baseline Test\n")
    result = run_baseline(periods=40, verbose=true)
    println("\n" * "="^50)
    print_model_summary(result.model)
    println("\n✅ Simulation complete!")
end
