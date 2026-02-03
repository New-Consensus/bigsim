# Baseline Diagnostic Script
# Goal: Find what breaks first in the baseline simulation

using Pkg
Pkg.activate(".")

include("src/econsim/EconSim.jl")
using .EconSim

using Random
using Printf

#==============================================================================#
# Configuration
#==============================================================================#

const N_YEARS = 20
const N_MONTHS = N_YEARS * 12

# Default parameters (we'll examine these)
params = EconomyParams(
    n_households = 1000,
    n_firms = 100,
    initial_wealth = 100.0,
    initial_firm_cash = 2000.0,
    base_productivity = 1.0,
    base_wage = 10.0,
    base_markup = 0.20,
    wealth_inequality = 0.5,
    output_buffer = 0.2
)

#==============================================================================#
# Run Simulation with Detailed Tracking
#==============================================================================#

println("=" ^ 60)
println("BASELINE DIAGNOSTIC")
println("=" ^ 60)
println("Running $N_YEARS-year baseline simulation...")
println("Households: $(params.n_households), Firms: $(params.n_firms)")
println("")

# Initialize
rng = Random.MersenneTwister(42)
economy = initialize_economy(params, rng)

# Check initial conditions
println("=" ^ 60)
println("INITIAL CONDITIONS (Year 0)")
println("=" ^ 60)

# Count employed
n_employed = count(h -> h.employed, economy.households)
n_total = length(economy.households)
init_unemployment = 1.0 - n_employed / n_total

# Household wealth
total_wealth = sum(h.wealth for h in economy.households)
avg_wealth = total_wealth / n_total

# Firm cash
total_firm_cash = sum(f.cash for f in economy.firms if f.is_active)
n_active_firms = count(f -> f.is_active, economy.firms)
avg_firm_cash = total_firm_cash / max(1, n_active_firms)

# Government
govt_debt = economy.government.debt
govt_spending = economy.government.spending

println("Unemployment:           $(round(init_unemployment * 100, digits=1))%")
println("Total household wealth: $(round(total_wealth, digits=0))")
println("Avg household wealth:   $(round(avg_wealth, digits=1))")
println("Active firms:           $n_active_firms")
println("Total firm cash:        $(round(total_firm_cash, digits=0))")
println("Avg firm cash:          $(round(avg_firm_cash, digits=1))")
println("Government debt:        $(round(govt_debt, digits=0))")
println("")

# Track history
history = Vector{StepMetrics}(undef, N_MONTHS)
last_metrics = nothing

# Run simulation
for step in 1:N_MONTHS
    global last_metrics
    metrics = step!(economy, params; rng=rng, last_metrics=last_metrics)
    history[step] = metrics
    last_metrics = metrics
end

#==============================================================================#
# Analyze Results
#==============================================================================#

println("=" ^ 60)
println("YEARLY SUMMARY")
println("=" ^ 60)
println("")

# Header
@printf("%-6s %8s %8s %8s %8s %8s %8s %8s %8s\n", 
    "Year", "Unemp%", "GDP", "AvgWage", "AvgPrice", "GovDebt", "GovSpend", "Firms", "HH_Wlth")
println("-" ^ 80)

# Track first failure
first_failure = nothing
failure_indicators = Dict{String, Int}()

for year in 0:N_YEARS
    if year == 0
        # Initial conditions (already printed)
        continue
    end
    
    # End of year metrics
    month_idx = min(year * 12, N_MONTHS)
    m = history[month_idx]
    
    # Calculate year averages
    year_start = (year - 1) * 12 + 1
    year_end = min(year * 12, N_MONTHS)
    year_metrics = history[year_start:year_end]
    
    avg_unemployment = sum(x.unemployment_rate for x in year_metrics) / length(year_metrics) * 100
    avg_gdp = sum(x.gdp for x in year_metrics) / length(year_metrics)
    avg_wage = sum(x.avg_wage for x in year_metrics) / length(year_metrics)
    avg_price = sum(x.avg_price for x in year_metrics) / length(year_metrics)
    end_debt = m.government_debt
    avg_spending = sum(x.government_spending for x in year_metrics) / length(year_metrics)
    end_firms = m.active_firm_count
    end_wealth = m.total_household_wealth
    
    @printf("%-6d %7.1f%% %8.0f %8.1f %8.2f %8.0f %8.0f %8d %8.0f\n",
        year, avg_unemployment, avg_gdp, avg_wage, avg_price, 
        end_debt, avg_spending, end_firms, end_wealth)
    
    # Check for failures (first occurrence)
    if avg_unemployment > 15 && !haskey(failure_indicators, "unemployment>15%")
        failure_indicators["unemployment>15%"] = year
    end
    if avg_unemployment > 25 && !haskey(failure_indicators, "unemployment>25%")
        failure_indicators["unemployment>25%"] = year
    end
    if end_firms < 50 && !haskey(failure_indicators, "firms<50")
        failure_indicators["firms<50"] = year
    end
    if end_debt / max(1, avg_gdp * 12) > 2.0 && !haskey(failure_indicators, "debt>200%GDP")
        failure_indicators["debt>200%GDP"] = year
    end
    if avg_gdp < 30000 && !haskey(failure_indicators, "gdp<30k")
        failure_indicators["gdp<30k"] = year
    end
end

println("")
println("=" ^ 60)
println("FAILURE ANALYSIS")
println("=" ^ 60)

if isempty(failure_indicators)
    println("✅ NO FAILURES DETECTED - Baseline is stable!")
else
    println("🔴 FAILURES DETECTED:")
    println("")
    sorted_failures = sort(collect(failure_indicators), by=x->x[2])
    for (indicator, year) in sorted_failures
        println("  Year $year: $indicator")
    end
    
    # First failure
    first = sorted_failures[1]
    println("")
    println("FIRST FAILURE: $(first[1]) at Year $(first[2])")
end

println("")
println("=" ^ 60)
println("DETAILED METRICS (Monthly, First 24 Months)")
println("=" ^ 60)
println("")

@printf("%-6s %7s %8s %8s %8s %8s %8s %8s\n",
    "Month", "Unemp%", "GDP", "Consume", "Firms", "Inv", "GovSpnd", "BadDebt")
println("-" ^ 70)

for i in 1:min(24, N_MONTHS)
    m = history[i]
    @printf("%-6d %6.1f%% %8.0f %8.0f %8d %8.0f %8.0f %8.0f\n",
        i, m.unemployment_rate * 100, m.gdp, m.total_consumption,
        m.active_firm_count, m.total_inventory, m.government_spending, m.bad_debt)
end

println("")
println("=" ^ 60)
println("DIAGNOSTIC QUESTIONS")
println("=" ^ 60)

# Analyze circular flow
final = history[end]
year1 = history[12]

println("")
println("1. CIRCULAR FLOW CHECK:")
println("   Year 1 GDP:           $(round(year1.gdp, digits=0))")
println("   Year 1 Consumption:   $(round(year1.total_consumption, digits=0))")
println("   Year 1 Avg Wage:      $(round(year1.avg_wage, digits=2))")
println("   Year 1 Employment:    $(round((1 - year1.unemployment_rate) * 100, digits=1))%")

# Consumption as % of GDP
cons_gdp_ratio = year1.total_consumption / max(1, year1.gdp) * 100
println("   Consumption/GDP:      $(round(cons_gdp_ratio, digits=1))%")

println("")
println("2. GOVERNMENT INTERVENTION:")
println("   Year 1 Gov Spending:  $(round(year1.government_spending, digits=0))")
println("   Year 1 Gov Revenue:   $(round(year1.government_revenue, digits=0))")
println("   Year 1 Deficit:       $(round(year1.government_spending - year1.government_revenue, digits=0))")
println("   Year 10 Gov Debt:     $(round(history[min(120, N_MONTHS)].government_debt, digits=0))")

println("")
println("3. FIRM DYNAMICS:")
println("   Initial firms:        $n_active_firms")
println("   Year 1 firms:         $(year1.active_firm_count)")
println("   Final firms:          $(final.active_firm_count)")
println("   Net change:           $(final.active_firm_count - n_active_firms)")

println("")
println("4. WAGE-PRICE DYNAMICS:")
println("   Year 1 Avg Price:     $(round(year1.avg_price, digits=3))")
println("   Final Avg Price:      $(round(final.avg_price, digits=3))")
println("   Price change:         $(round((final.avg_price / year1.avg_price - 1) * 100, digits=1))%")
println("   Year 1 Avg Wage:      $(round(year1.avg_wage, digits=2))")
println("   Final Avg Wage:       $(round(final.avg_wage, digits=2))")
println("   Wage change:          $(round((final.avg_wage / max(0.01, year1.avg_wage) - 1) * 100, digits=1))%")
println("   Real wage change:     $(round(((final.avg_wage / final.avg_price) / (year1.avg_wage / year1.avg_price) - 1) * 100, digits=1))%")

println("")
println("=" ^ 60)
println("NEXT STEPS")
println("=" ^ 60)
println("")
println("Based on this diagnostic, investigate:")
println("1. Why does unemployment rise so quickly?")
println("2. Are firms dying faster than they're being replaced?")
println("3. Is consumption falling due to unemployment → demand collapse?")
println("4. Is government intervention strong enough?")
println("5. Check initial conditions vs real-world values")
