#!/usr/bin/env julia
include(joinpath(@__DIR__, "..", "src", "econsim", "EconSim.jl"))
using .EconSim
using Statistics

println("=== REAL US ECONOMY PRESET — Full Diagnostic ===")
println()

n_households = parse(Int, get(ENV, "N_HOUSEHOLDS", "20000"))
n_firms = parse(Int, get(ENV, "N_FIRMS", "920"))
seed = parse(Int, get(ENV, "SEED", "42"))
n_steps = parse(Int, get(ENV, "N_STEPS", "720"))
warmup_months = parse(Int, get(ENV, "WARMUP_MONTHS", "240"))

profile_name = strip(get(ENV, "PROFILE", ""))
parameters_file = let explicit_file = strip(get(ENV, "PARAMETERS_FILE", ""))
    if !isempty(explicit_file)
        explicit_file
    elseif !isempty(profile_name)
        joinpath(@__DIR__, "..", "config", "parameter_profiles", "$(profile_name).yaml")
    else
        default_parameters_yaml_path()
    end
end

preset_env = String(strip(get(ENV, "PRESET", active_baseline_preset())))
preset_name = lowercase(preset_env) in ("", "none", "off", "false") ? nothing : preset_env

runtime = resolve_runtime_parameter_set(
    preset = preset_name,
    parameters_path = parameters_file,
    explicit_overrides = Dict(
        "economy" => Dict(
            "n_households" => n_households,
            "n_firms" => n_firms,
        ),
    ),
)

println("Preset layer: $(isnothing(runtime.applied_preset) ? "none" : runtime.applied_preset)")
println("Parameters file: $(isnothing(runtime.parameters_path) ? "none" : runtime.parameters_path)")
println("Households/Firms: $n_households / $n_firms")
println("Steps/Warmup/Seed: $n_steps / $warmup_months / $seed")
println()

history, eco = run_simulation_with_economy(
    runtime.params,
    n_steps;
    seed = seed,
    warmup_months = warmup_months,
    runtime.step_kwargs...,
)
h = history
n = length(h)

# ── Macro ──────────────────────────────────────────────────────────────
# GDP CAGR: use smoothed base (avg of months 48-72) to avoid crash-sensitivity
gdp_base = mean([h[i].gdp for i in 48:72])
gdp_cagr = (h[end].gdp / max(gdp_base, 1))^(1/35) - 1
infl_annual = mean([m.inflation for m in h]) * 1200
cons_rate = mean([m.consumption_rate for m in h])

# ── Labor ──────────────────────────────────────────────────────────────
unemp_avg = mean([m.unemployment_rate for m in h])
unemp_peak = maximum([m.unemployment_rate for m in h])
# Wage growth: compare avg wage in last 12 months vs first 12 months
wage_start = mean([h[i].avg_wage for i in 1:12])
wage_end = mean([h[i].avg_wage for i in (n-11):n])
wage_cagr = wage_start > 0 ? (wage_end / wage_start)^(1/(n/12)) - 1 : 0.0

# Real wage growth: deflate wages by price index (normalized to 1.0 at start)
price_start = mean([h[i].avg_price for i in 1:12])
price_end = mean([h[i].avg_price for i in (n-11):n])
real_wage_start = price_start > 0 ? wage_start / 1.0 : wage_start  # price index = 1.0 at start
real_wage_end = price_start > 0 ? wage_end / (price_end / price_start) : wage_end
real_wage_cagr = real_wage_start > 0 ? (real_wage_end / real_wage_start)^(1/(n/12)) - 1 : 0.0

# ── Firms ──────────────────────────────────────────────────────────────
margin = mean([m.avg_profit_margin for m in h])
markup = mean([m.avg_markup for m in h])
caputil = mean([m.avg_capacity_utilization for m in h])
inv_mo = mean([m.inventory_months for m in h])

# Firm debt / GDP
firm_debt_gdp = mean([m.total_firm_debt / max(m.gdp * 12, 1) for m in h])

# ── Housing ────────────────────────────────────────────────────────────
homeown = mean([m.homeownership_rate for m in h])
vacancy = mean([m.housing_vacancy for m in h])

# ── Banking ────────────────────────────────────────────────────────────
cap_ratio = mean([m.banking_avg_capital_ratio for m in h])
credit = mean([m.banking_credit_multiplier for m in h])

# ── Government ─────────────────────────────────────────────────────────
debt_gdp = h[end].government_debt / (h[end].gdp * 12)
# Spending and revenue as % of GDP (annualized)
govt_spend_pct = mean([m.government_spending * 12 / max(m.gdp * 12, 1) for m in h])
govt_rev_pct = mean([m.government_revenue * 12 / max(m.gdp * 12, 1) for m in h])

# ── Financial ──────────────────────────────────────────────────────────
fed_rate = mean([m.fed_funds_rate for m in h])
pe = mean([m.stock_pe_ratio for m in h])

# Stock index CAGR
stock_cagr = h[1].stock_index > 0 ? (h[end].stock_index / h[1].stock_index)^(12/n) - 1 : 0.0

# ── Dynamics ───────────────────────────────────────────────────────────
stock_crashes = count(i -> !h[max(1,i-1)].stock_is_crashing && h[i].stock_is_crashing, 2:n)
housing_crashes = count(i -> !h[max(1,i-1)].home_is_crashing && h[i].home_is_crashing, 2:n)
crisis_months = count(m -> m.fed_is_crisis_mode, h)

# ── Crash-adjusted Debt/GDP limit ─────────────────────────────────────
# Each crash adds fiscal cost (bailouts, stimulus, lost revenue).
# Base: 100% is reasonable for a 40yr run with 0-1 crashes.
# Each stock crash adds ~25% GDP in debt, each housing crash ~15%.
debt_gdp_limit = 1.00 + stock_crashes * 0.25 + housing_crashes * 0.15

# ── Display ────────────────────────────────────────────────────────────

pass_count = 0
total = 0

function chk(name, val, lo, hi, pct; hard_lo=nothing, hard_hi=nothing)
    global pass_count, total
    total += 1
    v = pct ? round(val * 100, digits=1) : round(val, digits=2)
    u = pct ? "%" : ""
    in_range = lo <= val <= hi
    hard_fail = false
    if hard_lo !== nothing && val < hard_lo; hard_fail = true; end
    if hard_hi !== nothing && val > hard_hi; hard_fail = true; end
    lo_s = pct ? round(lo * 100, digits=1) : round(lo, digits=1)
    hi_s = pct ? round(hi * 100, digits=1) : round(hi, digits=1)
    tag = hard_fail ? "💥 HARD FAIL" : (in_range ? "✅ PASS" : "🔴 OUT OF RANGE")
    if in_range; pass_count += 1; end
    println("  $(rpad(name, 28)) $(rpad(string(v, u), 10)) [$(lo_s)-$(hi_s)$(u)]  $(tag)")
end

println("MACRO:")
chk("GDP CAGR", gdp_cagr, 0.01, 0.04, true)
chk("Inflation (annual)", infl_annual / 100, 0.01, 0.05, true)
chk("Consumption rate", cons_rate, 0.85, 0.97, true)

println("LABOR:")
chk("Avg unemployment", unemp_avg, 0.03, 0.08, true; hard_hi=0.25)
chk("Peak unemployment", unemp_peak, 0.0, 0.20, true; hard_hi=0.25)
chk("Wage growth (annual)", wage_cagr, 0.01, 0.05, true)
chk("Real wage growth (annual)", real_wage_cagr, 0.00, 0.03, true)

println("FIRMS:")
chk("Avg margin", margin, 0.05, 0.15, true)
chk("Avg markup", markup, 0.10, 0.30, true; hard_hi=0.40)
chk("Capacity utilization", caputil, 0.65, 0.85, true)
chk("Inventory months", inv_mo, 0.8, 2.5, false; hard_hi=6.0)
chk("Firm debt / GDP", firm_debt_gdp, 0.10, 0.80, true)  # Lower bound 10%: model only has bank loans (no bonds, CP, buyback debt)

println("HOUSING:")
chk("Homeownership", homeown, 0.60, 0.72, true)
chk("Vacancy", vacancy, 0.03, 0.10, true)

println("BANKING:")
chk("Capital ratio", cap_ratio, 0.08, 0.14, true)
chk("Credit multiplier", credit, 0.75, 1.0, true)

println("GOVERNMENT:")
chk("Debt/GDP (crash-adj)", debt_gdp, 0.0, debt_gdp_limit, true)
chk("Govt spending / GDP", govt_spend_pct, 0.18, 0.30, true)
chk("Govt revenue / GDP", govt_rev_pct, 0.15, 0.22, true)

println("FINANCIAL:")
chk("Avg Fed rate", fed_rate, 0.0, 0.06, true)
chk("Avg P/E ratio", pe, 12.0, 25.0, false)
chk("Stock index CAGR", stock_cagr, 0.05, 0.12, true)

println()
println("DYNAMICS:")
println("  Stock crashes:   $(stock_crashes)  (target 1-4)")
println("  Housing crashes: $(housing_crashes)  (target 0-2)")
println("  Crisis months:   $(crisis_months) / $(n)  ($(round(crisis_months/n*100, digits=0))%, target <50%)")
println("  Stock index:     $(round(h[1].stock_index)) → $(round(h[end].stock_index))")
println("  Debt/GDP limit:  $(round(debt_gdp_limit * 100, digits=0))%  (base 100% + $(stock_crashes)×25% stock + $(housing_crashes)×15% housing)")

println()
println("SCORECARD: $(pass_count) / $(total) metrics in range")
