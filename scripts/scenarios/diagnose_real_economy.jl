#!/usr/bin/env julia
# Diagnostic script: Run "Real US Economy" for 40 years with 10K households
# Compare results against success criteria

using Pkg
Pkg.activate(dirname(dirname(@__DIR__)))

include(joinpath(@__DIR__, "..", "..", "src", "econsim", "EconSim.jl"))
using .EconSim
using Statistics
using Random: MersenneTwister
using Printf: @printf

println("=" ^ 80)
println("DIAGNOSTIC: Real US Economy — 40-year run, 10K households")
println("=" ^ 80)

# Load preset
preset = load_preset("real_us_economy")

# Setup
params = EconomyParams(n_households = 10000, n_firms = 800)
n_steps = 480  # 40 years

println("\nRunning $n_steps months ($(n_steps÷12) years) with $(params.n_households) households, $(params.n_firms) firms...")

t0 = time()
history, final_economy = run_simulation_with_economy(params, n_steps;
    seed = 42,
    stock_market_params = preset.stock_market_params,
    housing_market_params = preset.housing_market_params,
    bailout_params = preset.bailout_params,
    fed_params = preset.fed_params,
    qe_params = preset.qe_params,
    stimulus_params = preset.stimulus_params,
)
elapsed = time() - t0
println("Completed in $(round(elapsed, digits=1)) seconds")

# Helper functions
annual_rate(monthly) = (1 + monthly)^12 - 1
yearly_avg(metrics, field, year) = mean([getfield(metrics[m], field) for m in ((year-1)*12+1):min(year*12, length(metrics))])

println("\n" * "=" ^ 80)
println("SECTION A: OUTPUT & ACTIVITY")
println("=" ^ 80)

# GDP
gdp_start = history[12].gdp  # End of year 1
gdp_end = history[end].gdp
gdp_growth_total = (gdp_end - gdp_start) / gdp_start
gdp_cagr = (gdp_end / gdp_start)^(1/39) - 1
println("GDP: $(round(gdp_start, digits=0)) → $(round(gdp_end, digits=0))")
println("GDP CAGR: $(round(gdp_cagr*100, digits=2))% [Target: 2-2.5%, Acceptable: 1.5-3%]")

# Total consumption
cons_start = history[12].total_consumption
cons_end = history[end].total_consumption
cons_cagr = cons_start > 0 ? (cons_end / cons_start)^(1/39) - 1 : 0.0
println("Consumption CAGR: $(round(cons_cagr*100, digits=2))% [Target: 2-3%]")

println("\n" * "=" ^ 80)
println("SECTION B: LABOR MARKET")
println("=" ^ 80)

unemp_rates = [m.unemployment_rate for m in history]
avg_unemp = mean(unemp_rates)
max_unemp = maximum(unemp_rates)
min_unemp = minimum(unemp_rates)
println("Avg Unemployment: $(round(avg_unemp*100, digits=1))% [Target: 4-5%, Acceptable: 3-7%]")
println("Peak Unemployment: $(round(max_unemp*100, digits=1))% [Crisis: 8-10%, Hard limit: <25%]")
println("Min Unemployment: $(round(min_unemp*100, digits=1))%")

# Avg wage
avg_wages = [m.avg_wage for m in history]
wage_start = mean(avg_wages[1:12])
wage_end = mean(avg_wages[end-11:end])
wage_cagr = wage_start > 0 ? (wage_end / wage_start)^(1/39) - 1 : 0.0
println("Wage CAGR: $(round(wage_cagr*100, digits=2))% [Target: 0.5-1%]")

println("\n" * "=" ^ 80)
println("SECTION C: PRICES & INFLATION")
println("=" ^ 80)

inflations = [m.inflation for m in history]
avg_inflation = mean(inflations) * 12  # Annualize
println("Avg Annual Inflation: $(round(avg_inflation*100, digits=2))% [Target: 2-3%, Acceptable: 1-5%]")
println("Max Monthly Inflation: $(round(maximum(inflations)*100, digits=2))%")
println("Min Monthly Inflation: $(round(minimum(inflations)*100, digits=2))%")

println("\n" * "=" ^ 80)
println("SECTION D: FIRM HEALTH")
println("=" ^ 80)

avg_margin = mean([m.avg_profit_margin for m in history])
avg_markup = mean([m.avg_markup for m in history])
avg_capacity = mean([m.avg_capacity_utilization for m in history])
avg_inventory = mean([m.inventory_months for m in history])
avg_productivity = mean([m.avg_productivity for m in history])
println("Avg Profit Margin: $(round(avg_margin*100, digits=1))% [Target: 8-10%]")
println("Avg Markup: $(round(avg_markup*100, digits=1))% [Target: 30-40%]")
println("Avg Capacity Utilization: $(round(avg_capacity*100, digits=1))% [Target: 75-80%]")
println("Avg Inventory Months: $(round(avg_inventory, digits=2)) [Target: 1.2-1.5]")
println("Avg Productivity: $(round(avg_productivity, digits=2))")

println("\n" * "=" ^ 80)
println("SECTION E: FIRM DEBT & INSOLVENCY")
println("=" ^ 80)

total_insolvencies = history[end].total_insolvencies
annual_insolvency_rate = total_insolvencies / 40
avg_debt_rev = mean([m.avg_debt_to_revenue for m in history])
total_defaults = sum([m.debt_defaults_this_month for m in history])
println("Total Insolvencies (40yr): $total_insolvencies ($(round(annual_insolvency_rate, digits=1))/year)")
println("Avg Debt-to-Revenue: $(round(avg_debt_rev, digits=2))x [Target: 1.5-2.5x]")
println("Total Debt Defaults: $(round(total_defaults, digits=0))")

println("\n" * "=" ^ 80)
println("SECTION G: GOVERNMENT")
println("=" ^ 80)

govt_debt_end = history[end].government_debt
gdp_end_val = history[end].gdp > 0 ? history[end].gdp : 1.0
debt_to_gdp = govt_debt_end / (gdp_end_val * 12)  # Annualize GDP
println("Government Debt: $(round(govt_debt_end, digits=0))")
println("Debt-to-GDP: $(round(debt_to_gdp*100, digits=1))% [40yr target: trending 40% → 120%+]")
println("Final Govt Spending: $(round(history[end].government_spending, digits=0))")
println("Final Govt Revenue: $(round(history[end].government_revenue, digits=0))")

println("\n" * "=" ^ 80)
println("SECTION J: STOCK MARKET")
println("=" ^ 80)

stock_indices = [m.stock_index for m in history]
pe_ratios = [m.stock_pe_ratio for m in history]
stock_start = stock_indices[12]
stock_end = stock_indices[end]
stock_cagr = stock_start > 0 ? (stock_end / stock_start)^(1/39) - 1 : 0.0
max_pe = maximum(pe_ratios)
avg_pe = mean(pe_ratios)
println("Stock Index: $(round(stock_start, digits=0)) → $(round(stock_end, digits=0))")
println("Stock CAGR: $(round(stock_cagr*100, digits=2))% [Target: 7-10% nominal]")
println("Avg P/E: $(round(avg_pe, digits=1)) [Target: 17-20]")
println("Max P/E: $(round(max_pe, digits=1)) [Bubble peak: 28-35]")
println("Min P/E: $(round(minimum(pe_ratios), digits=1))")

# Bubble/crash detection
bubbles = findall(m -> m.stock_is_bubble, history)
crashes = findall(m -> m.stock_is_crashing, history)
println("Months in bubble: $(length(bubbles))")
println("Months crashing: $(length(crashes))")

# Find crash events (transitions from not-crashing to crashing)
crash_starts = Int[]
for i in 2:length(history)
    if history[i].stock_is_crashing && !history[i-1].stock_is_crashing
        push!(crash_starts, i)
    end
end
println("Number of stock crashes: $(length(crash_starts))")
for (i, cs) in enumerate(crash_starts)
    year = cs ÷ 12 + 1
    println("  Crash $i at month $cs (year $year), Index=$(round(history[cs].stock_index, digits=0)), P/E=$(round(history[cs].stock_pe_ratio, digits=1))")
end

# Calculate max drawdowns
if length(stock_indices) > 0
    max_drawdown = 0.0
    peak = stock_indices[1]
    for idx in stock_indices
        peak = max(peak, idx)
        dd = (idx - peak) / peak
        max_drawdown = min(max_drawdown, dd)
    end
    println("Max Stock Drawdown: $(round(max_drawdown*100, digits=1))% [Target: -35% to -50%]")
end

println("\n" * "=" ^ 80)
println("SECTION K: HOUSING MARKET")
println("=" ^ 80)

home_prices = [m.home_price_index for m in history]
home_start = home_prices[12]
home_end = home_prices[end]
home_cagr = home_start > 0 ? (home_end / home_start)^(1/39) - 1 : 0.0
avg_ltv = mean([m.avg_ltv for m in history])
homeown = mean([m.homeownership_rate for m in history])
total_foreclosures = history[end].total_foreclosures
println("Home Price Index: $(round(home_start, digits=0)) → $(round(home_end, digits=0))")
println("Home Price CAGR: $(round(home_cagr*100, digits=2))% [Target: 3-4%]")
println("Avg LTV: $(round(avg_ltv*100, digits=1))% [Target: 55-65%]")
println("Avg Homeownership: $(round(homeown*100, digits=1))% [Target: 63-68%]")
println("Total Foreclosures: $total_foreclosures")
println("Avg Price-to-Income: $(round(mean([m.home_price_to_income for m in history]), digits=2)) [Target: 3.5-4.5]")

# Housing crashes
home_crash_starts = Int[]
for i in 2:length(history)
    if history[i].home_is_crashing && !history[i-1].home_is_crashing
        push!(home_crash_starts, i)
    end
end
println("Number of housing crashes: $(length(home_crash_starts))")

# Max housing drawdown
if length(home_prices) > 0
    max_home_dd = 0.0
    peak = home_prices[1]
    for p in home_prices
        peak = max(peak, p)
        dd = (p - peak) / peak
        max_home_dd = min(max_home_dd, dd)
    end
    println("Max Housing Drawdown: $(round(max_home_dd*100, digits=1))% [Target: -15% to -25%]")
end

println("\n" * "=" ^ 80)
println("SECTION L: BANKING")
println("=" ^ 80)

avg_capital = mean([m.banking_avg_capital_ratio for m in history])
println("Avg Capital Ratio: $(round(avg_capital*100, digits=1))% [Target: 10-12%]")
println("Insolvent Banks (final): $(history[end].banking_insolvent_count) [Target: 0 in normal]")
println("Cumulative Bad Debt: $(round(history[end].banking_cumulative_bad_debt, digits=0))")
println("Avg Credit Multiplier: $(round(mean([m.banking_credit_multiplier for m in history]), digits=2)) [Target: 0.95-1.0]")

println("\n" * "=" ^ 80)
println("SECTION M: FEDERAL RESERVE")
println("=" ^ 80)

fed_rates = [m.fed_funds_rate for m in history]
println("Fed Rate: $(round(fed_rates[1]*100, digits=2))% → $(round(fed_rates[end]*100, digits=2))%")
println("Avg Fed Rate: $(round(mean(fed_rates)*100, digits=2))% [Target: 2-4%]")
println("Min Fed Rate: $(round(minimum(fed_rates)*100, digits=2))%")
println("Final Balance Sheet: $(round(history[end].fed_balance_sheet, digits=0)) [Start: 4000]")
println("Cumulative QE: $(round(history[end].fed_cumulative_qe, digits=0))")
println("Bank Bailout Cost: $(round(history[end].fed_bank_bailout_cost, digits=0))")
println("Banks Bailed Out: $(history[end].fed_banks_bailed_out)")
println("Crisis Mode months: $(count(m -> m.fed_is_crisis_mode, history))")
println("QE Active months: $(count(m -> m.fed_is_qe_active, history))")
println("Avg Mortgage Rate: $(round(mean([m.mortgage_rate for m in history])*100, digits=2))% [Target: 4-7%]")

println("\n" * "=" ^ 80)
println("SECTION N: FISCAL STIMULUS")
println("=" ^ 80)

println("Stimulus Active months: $(count(m -> m.stimulus_is_active, history))")
println("Total UI Paid: $(round(history[end].total_ui_paid, digits=0))")
println("Total Stimulus Cost: $(round(history[end].total_stimulus_cost, digits=0))")

println("\n" * "=" ^ 80)
println("SECTION O: INVESTMENT TRACKING")
println("=" ^ 80)

println("Shareholders: $(history[end].n_shareholders) / $(params.n_households)")
println("Total Shares: $(round(history[end].total_shares_held, digits=0))")
println("Total Unrealized Gain: $(round(history[end].total_unrealized_gain, digits=0))")
println("% Underwater: $(round(history[end].pct_underwater*100, digits=1))%")
println("Q5 Avg Gain: $(round(history[end].avg_gain_q5, digits=1))")
println("Q1 Avg Gain: $(round(history[end].avg_gain_q1, digits=1))")

println("\n" * "=" ^ 80)
println("SECTION P: HOUSEHOLD WEALTH")  
println("=" ^ 80)

println("Total Household Wealth: $(round(history[end].total_household_wealth, digits=0))")
println("Total Investment Wealth: $(round(history[end].total_investment_wealth, digits=0))")
println("Total Home Equity: $(round(history[end].total_home_equity, digits=0))")
println("Total Mortgage Debt: $(round(history[end].total_mortgage_debt, digits=0))")
println("Consumption Rate: $(round(mean([m.consumption_rate for m in history])*100, digits=1))% [Target: 65-70%]")

println("\n" * "=" ^ 80)
println("YEAR-BY-YEAR EVOLUTION")
println("=" ^ 80)

println("Year | Unemp% | GDP    | StockIdx | P/E   | HomeIdx | FedRate | GovtDebt")
println("-" ^ 85)
for year in [1, 5, 10, 15, 20, 25, 30, 35, 40]
    month = min(year * 12, length(history))
    m = history[month]
    @printf("  %2d | %5.1f%% | %6.0f | %7.0f  | %5.1f | %7.0f | %5.2f%%  | %8.0f\n",
        year, m.unemployment_rate*100, m.gdp, m.stock_index, m.stock_pe_ratio,
        m.home_price_index, m.fed_funds_rate*100, m.government_debt)
end

println("\n" * "=" ^ 80)
println("TOP ANOMALIES (metrics furthest from target)")
println("=" ^ 80)

# Collect anomalies as (severity, description)
anomalies = Tuple{Float64, String}[]

# Unemployment
if avg_unemp < 0.03 || avg_unemp > 0.07
    severity = avg_unemp < 0.03 ? (0.03 - avg_unemp)/0.04 : (avg_unemp - 0.07)/0.07
    push!(anomalies, (severity, "Avg Unemployment: $(round(avg_unemp*100,digits=1))% [target: 4-5%]"))
end

# GDP growth
if gdp_cagr < 0.015 || gdp_cagr > 0.03
    severity = gdp_cagr < 0.015 ? (0.015 - gdp_cagr)/0.02 : (gdp_cagr - 0.03)/0.03
    push!(anomalies, (severity, "GDP CAGR: $(round(gdp_cagr*100,digits=2))% [target: 2-2.5%]"))
end

# Profit margin
if avg_margin < 0.05 || avg_margin > 0.15
    severity = avg_margin < 0.05 ? (0.05 - avg_margin)/0.08 : (avg_margin - 0.15)/0.10
    push!(anomalies, (severity, "Avg Profit Margin: $(round(avg_margin*100,digits=1))% [target: 8-10%]"))
end

# P/E
if avg_pe < 15 || avg_pe > 22
    severity = avg_pe < 15 ? (15 - avg_pe)/17 : (avg_pe - 22)/17
    push!(anomalies, (severity, "Avg P/E: $(round(avg_pe,digits=1)) [target: 17-20]"))
end

# Crash count
n_crashes = length(crash_starts)
if n_crashes < 2 || n_crashes > 5
    severity = n_crashes < 2 ? float(2 - n_crashes) : float(n_crashes - 5) / 3
    push!(anomalies, (severity, "Stock Crashes: $n_crashes [target: 3-4 in 40 years]"))
end

# Max drawdown
if max_drawdown > -0.20
    severity = (-0.20 - max_drawdown) / 0.35
    push!(anomalies, (severity, "Max Stock Drawdown: $(round(max_drawdown*100,digits=1))% [target: -35% to -50%]"))
end

# Bank capital
if avg_capital < 0.08 || avg_capital > 0.15
    severity = avg_capital > 0.15 ? (avg_capital - 0.15)/0.10 : (0.08 - avg_capital)/0.08
    push!(anomalies, (severity, "Avg Bank Capital: $(round(avg_capital*100,digits=1))% [target: 10-12%]"))
end

# Max unemployment (should hit 8-10% during crashes but not 25%+)
if max_unemp > 0.25
    push!(anomalies, (2.0, "Peak Unemployment: $(round(max_unemp*100,digits=1))% [HARD LIMIT: <25%]"))
elseif max_unemp < 0.06
    push!(anomalies, (0.5, "Peak Unemployment only $(round(max_unemp*100,digits=1))% — no real crashes?"))
end

# Sort by severity
sort!(anomalies, by=x->x[1], rev=true)

if isempty(anomalies)
    println("🎉 All checked metrics within target ranges!")
else
    for (i, (sev, desc)) in enumerate(anomalies)
        emoji = sev > 1.0 ? "🔴" : sev > 0.5 ? "🟠" : "🟡"
        println("$emoji #$i: $desc")
    end
end

println("\nDone!")
