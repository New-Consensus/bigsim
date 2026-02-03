# Quick check: find exact minimum unemployment for seed 456
using Pkg
Pkg.activate(".")
include("src/econsim/EconSim.jl")
using .EconSim
using Random, Statistics, Printf

params = EconomyParams()
rng = Random.MersenneTwister(456)
economy = initialize_economy(params, rng)

history = []
last_metrics = nothing

for step in 1:240
    metrics = step!(economy, params; rng=rng, last_metrics=last_metrics)
    push!(history, metrics)
    global last_metrics = metrics
end

# Find the actual minimum
unemp_rates = [m.unemployment_rate for m in history]
min_val = minimum(unemp_rates)
min_idx = argmin(unemp_rates)
@printf("Minimum unemployment rate: %.4f (%.1f%%) at step %d\n", min_val, min_val*100, min_idx)

# Show all values below 3.5%
println("\nAll months below 3.5%:")
for (i, r) in enumerate(unemp_rates)
    if r < 0.035
        @printf("  Step %3d: %.4f (%.2f%%)\n", i, r, r*100)
    end
end

# Check: is 2.9% = 29/1000?
println("\n29/1000 = ", 29/1000)
println("30/1000 = ", 30/1000)
println("31/1000 = ", 31/1000)
