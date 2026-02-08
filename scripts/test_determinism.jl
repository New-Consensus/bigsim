include(joinpath(@__DIR__, "..", "src", "econsim", "EconSim.jl"))
using .EconSim
using Statistics

params = EconomyParams(n_households=20000, n_firms=920)
preset = load_preset("real_us_economy")
preset_kwargs = Dict{Symbol,Any}()
for k in keys(preset)
    k in (:name, :description) && continue
    preset_kwargs[k] = preset[k]
end
history, eco = run_simulation_with_economy(params, 12; seed=42, warmup_months=0, preset_kwargs...)
for i in 1:12
    h = history[i]
    println("Month $i: GDP=$(round(h.gdp, digits=4)) unemp=$(round(h.unemployment_rate, digits=6)) price=$(round(h.avg_price, digits=6)) wage=$(round(h.avg_wage, digits=6))")
end
