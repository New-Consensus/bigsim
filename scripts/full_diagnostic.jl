#!/usr/bin/env julia
include(joinpath(@__DIR__, "..", "src", "econsim", "EconSim.jl"))
using .EconSim
using Statistics

println("=== REAL US ECONOMY PRESET — Full Diagnostic ===")
println()

preset = load_preset("real_us_economy")
params = EconomyParams(n_households=20000, n_firms=920)
# Unpack preset into keyword args (excluding name and description)
preset_kwargs = Dict{Symbol,Any}()
for k in keys(preset)
    k in (:name, :description) && continue
    preset_kwargs[k] = preset[k]
end
history, eco = run_simulation_with_economy(params, 720; seed=42, warmup_months=240, preset_kwargs...)
h = history

gdp_cagr = (h[end].gdp / max(h[60].gdp, 1))^(1/35) - 1
infl_annual = mean([m.inflation for m in h]) * 1200
unemp_avg = mean([m.unemployment_rate for m in h])
unemp_peak = maximum([m.unemployment_rate for m in h])
margin = mean([m.avg_profit_margin for m in h])
markup = mean([m.avg_markup for m in h])
caputil = mean([m.avg_capacity_utilization for m in h])
inv_mo = mean([m.inventory_months for m in h])
homeown = mean([m.homeownership_rate for m in h])
vacancy = mean([m.housing_vacancy for m in h])
cap_ratio = mean([m.banking_avg_capital_ratio for m in h])
credit = mean([m.banking_credit_multiplier for m in h])
debt_gdp = h[end].government_debt / (h[end].gdp * 12)
fed_rate = mean([m.fed_funds_rate for m in h])
pe = mean([m.stock_pe_ratio for m in h])

stock_crashes = count(i -> !h[max(1,i-1)].stock_is_crashing && h[i].stock_is_crashing, 2:length(h))
housing_crashes = count(i -> !h[max(1,i-1)].home_is_crashing && h[i].home_is_crashing, 2:length(h))
crisis_months = count(m -> m.fed_is_crisis_mode, h)

function chk(name, val, lo, hi, pct; hard_lo=nothing, hard_hi=nothing)
    v = pct ? round(val * 100, digits=1) : round(val, digits=2)
    u = pct ? "%" : ""
    in_range = lo <= val <= hi
    hard_fail = false
    if hard_lo !== nothing && val < hard_lo; hard_fail = true; end
    if hard_hi !== nothing && val > hard_hi; hard_fail = true; end
    lo_s = pct ? round(lo * 100, digits=1) : round(lo, digits=1)
    hi_s = pct ? round(hi * 100, digits=1) : round(hi, digits=1)
    tag = hard_fail ? "HARD FAIL" : (in_range ? "PASS" : "OUT OF RANGE")
    println("  $(rpad(name, 28)) $(rpad(string(v, u), 10)) [$(lo_s)-$(hi_s)$(u)]  $(tag)")
end

println("MACRO:")
chk("GDP CAGR", gdp_cagr, 0.01, 0.04, true)
chk("Inflation (annual)", infl_annual / 100, 0.01, 0.05, true)

println("LABOR:")
chk("Avg unemployment", unemp_avg, 0.03, 0.07, true; hard_hi=0.25)
chk("Peak unemployment", unemp_peak, 0.0, 0.20, true; hard_hi=0.25)

println("FIRMS:")
chk("Avg margin", margin, 0.05, 0.15, true)
chk("Avg markup", markup, 0.10, 0.30, true; hard_hi=0.40)
chk("Capacity utilization", caputil, 0.65, 0.85, true)
chk("Inventory months", inv_mo, 0.8, 2.5, false; hard_hi=6.0)

println("HOUSING:")
chk("Homeownership", homeown, 0.60, 0.72, true)
chk("Vacancy", vacancy, 0.03, 0.10, true)

println("BANKING:")
chk("Capital ratio", cap_ratio, 0.08, 0.14, true)
chk("Credit multiplier", credit, 0.85, 1.0, true)

println("GOVERNMENT:")
chk("Debt/GDP", debt_gdp, 0.0, 1.50, true)

println("FINANCIAL:")
chk("Avg Fed rate", fed_rate, 0.01, 0.05, true)
chk("Avg P/E ratio", pe, 12.0, 25.0, false)

println()
println("DYNAMICS:")
println("  Stock crashes:   $(stock_crashes)  (target 1-4)")
println("  Housing crashes: $(housing_crashes)  (target 0-2)")
println("  Crisis months:   $(crisis_months) / $(length(h))  ($(round(crisis_months/length(h)*100, digits=0))%, target <50%)")
println("  Stock index:     $(round(h[1].stock_index)) -> $(round(h[end].stock_index))")

# Count passes
pass_count = 0
total = 15
for (val, lo, hi) in [
    (gdp_cagr, 0.01, 0.04), (infl_annual/100, 0.01, 0.05),
    (unemp_avg, 0.03, 0.07), (unemp_peak, 0.0, 0.20),
    (margin, 0.05, 0.15), (markup, 0.10, 0.30), (caputil, 0.65, 0.85),
    (inv_mo, 0.8, 2.5),
    (homeown, 0.60, 0.72), (vacancy, 0.03, 0.10),
    (cap_ratio, 0.08, 0.14), (credit, 0.85, 1.0),
    (debt_gdp, 0.0, 1.50), (fed_rate, 0.01, 0.05), (pe, 12.0, 25.0),
]
    if lo <= val <= hi
        global pass_count += 1
    end
end

println()
println("SCORECARD: $(pass_count) / $(total) metrics in range")
