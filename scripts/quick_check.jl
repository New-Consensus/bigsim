include(joinpath(@__DIR__, "..", "src", "econsim", "EconSim.jl"))
using .EconSim
using Statistics

preset = load_preset("real_us_economy")
params = EconomyParams(n_households=20000, n_firms=920)
preset_kwargs = Dict{Symbol,Any}()
for k in keys(preset)
    k in (:name, :description) && continue
    preset_kwargs[k] = preset[k]
end
history, eco = run_simulation_with_economy(params, 720; seed=42, warmup_months=240, preset_kwargs...)
h = history
n = length(h)

infl_annual = mean([m.inflation for m in h]) * 1200
unemp_avg = mean([m.unemployment_rate for m in h])
firm_debt_gdp = mean([m.total_firm_debt / max(m.gdp * 12, 1) for m in h])
stock_crashes = count(i -> !h[max(1,i-1)].stock_is_crashing && h[i].stock_is_crashing, 2:n)
housing_crashes = count(i -> !h[max(1,i-1)].home_is_crashing && h[i].home_is_crashing, 2:n)
debt_gdp = h[end].government_debt / (h[end].gdp * 12)
debt_gdp_limit = 1.00 + stock_crashes * 0.25 + housing_crashes * 0.15
crisis_months = count(m -> m.fed_is_crisis_mode, h)

println("Inflation: $(round(infl_annual, digits=4))% (need ≥1.0)")
println("Unemployment: $(round(unemp_avg*100, digits=4))% (need ≤8.0)")  
println("Firm debt/GDP: $(round(firm_debt_gdp*100, digits=4))% (need ≥10.0)")
println("Govt debt/GDP: $(round(debt_gdp*100, digits=2))% / limit $(round(debt_gdp_limit*100, digits=0))%")
println("Crisis months: $(crisis_months)/$(n) ($(round(crisis_months/n*100, digits=0))%)")
println("Stock crashes: $stock_crashes, Housing crashes: $housing_crashes")
