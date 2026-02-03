# Trace housing as demand leak

using Pkg
Pkg.activate(".")

include("src/econsim/EconSim.jl")
using .EconSim

using Random
using Statistics
using Printf

params = EconomyParams()
rng = Random.MersenneTwister(42)
economy = initialize_economy(params, rng)

println("=" ^ 80)
println("HOUSING DEMAND LEAK ANALYSIS")
println("=" ^ 80)

history = []
last_metrics = nothing
housing_log = []

for step in 1:240
    global last_metrics
    
    h_sector = economy.housing
    push!(housing_log, (
        step=step,
        rent=h_sector.current_rent,
        landlord_income=h_sector.landlord_income,
        landlord_profit=h_sector.landlord_profit,
        operating_costs=h_sector.landlord_income * h_sector.operating_costs_rate,
        total_hh_wealth=sum(h.wealth for h in economy.households),
        vacancy=h_sector.vacancy_rate
    ))
    
    metrics = step!(economy, params; rng=rng, last_metrics=last_metrics)
    push!(history, metrics)
    last_metrics = metrics
end

println("\n" * @sprintf("%-5s %8s %10s %10s %10s %12s %10s %10s",
    "Year", "Rent", "TotRent", "LandlProf", "OpCosts", "HH_Wealth", "Consume", "GovSpend"))
println("-" ^ 90)

cumulative_operating_costs = 0.0
for year in 1:20
    m = year * 12
    hl = housing_log[m]
    h = history[m]
    
    # Sum operating costs for the year
    year_start = (year-1)*12 + 1
    year_op_costs = sum(housing_log[i].operating_costs for i in year_start:m)
    global cumulative_operating_costs += year_op_costs
    
    @printf("%-5d %8.2f %10.0f %10.0f %10.0f %12.0f %10.0f %10.0f\n",
        year, hl.rent, hl.landlord_income, hl.landlord_profit, year_op_costs,
        hl.total_hh_wealth, h.total_consumption, h.government_spending)
end

println("\n\n⚠️  CUMULATIVE OPERATING COSTS DESTROYED: $(round(cumulative_operating_costs, digits=0))")
println("    (Money that left the economy entirely — pure demand leak)")
println("    Initial total household wealth was: $(round(housing_log[1].total_hh_wealth, digits=0))")
println("    Ratio: $(round(cumulative_operating_costs / housing_log[1].total_hh_wealth * 100, digits=0))% of initial wealth destroyed")

# Per-month flow analysis at year 10
m = 120
hl = housing_log[m]
hm = history[m]
employed = round(Int, 1000 * (1 - hm.unemployment_rate))
total_wages = employed * hm.avg_wage
println("\n\nFLOW ANALYSIS at Year 10:")
println("  Total wages:      $(round(total_wages, digits=0))/month")
println("  Total rent:       $(round(hl.landlord_income, digits=0))/month")
println("  Rent as % wages:  $(round(hl.landlord_income / total_wages * 100, digits=0))%")
println("  Operating costs:  $(round(hl.operating_costs, digits=0))/month (DESTROYED)")
println("  As % wages:       $(round(hl.operating_costs / total_wages * 100, digits=0))%")
