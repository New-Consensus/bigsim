include("src/econsim/EconSim.jl")
using .EconSim, Random
params = EconomyParams(n_households=1000)
rng = Random.MersenneTwister(42)
economy = initialize_economy(params, rng)

println("=== INITIAL STATE ===")
for sector in [:private, :nonprofit, :government, :religious]
    sector_firms = filter(f -> f.sector == sector, economy.firms)
    emp = sum(length(f.employees) for f in sector_firms)
    sizes = [length(f.employees) for f in sector_firms]
    println("$sector: $(length(sector_firms)) firms, $emp workers, sizes=$sizes")
end
println("Total firms: $(length(economy.firms))")
println("Total employed: $(count(h -> h.employed, economy.households))")

# Now run 1 step and check
history, eco2 = run_simulation_with_economy(params, 1; seed=42)
h = history[1]
println("\n=== AFTER 1 STEP ===")
println("Private: $(h.private_firm_count) firms, $(h.private_employment) workers")
println("Nonprofit: $(h.nonprofit_firm_count) firms, $(h.nonprofit_employment) workers")
println("Government: $(h.government_firm_count) firms, $(h.government_employment) workers")
println("Religious: $(h.religious_firm_count) firms, $(h.religious_employment) workers")
println("Unemployment: $(round(h.unemployment_rate*100, digits=1))%")
