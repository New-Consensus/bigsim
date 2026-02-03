# Deep dive into baseline behavior
# Goal: Understand every aspect of the baseline economy

using Pkg
Pkg.activate(".")

include("src/econsim/EconSim.jl")
using .EconSim

using Random
using Statistics
using Printf

#==============================================================================#
# Run 20-year baseline with detailed tracking
#==============================================================================#

params = EconomyParams()
rng = Random.MersenneTwister(42)
economy = initialize_economy(params, rng)

println("=" ^ 70)
println("BASELINE DEEP DIVE")
println("=" ^ 70)
println("")

#==============================================================================#
# SECTION 1: Initial Conditions Analysis
#==============================================================================#

println("=" ^ 70)
println("SECTION 1: INITIAL CONDITIONS")
println("=" ^ 70)
println("")

# Employment
n_employed = count(h -> h.employed, economy.households)
n_total = length(economy.households)
init_unemp = (n_total - n_employed) / n_total

println("Households: $n_total")
println("Initially employed: $n_employed")
println("Initial unemployment: $(round(init_unemp * 100, digits=1))%")
println("")

# Firms
n_active = count(f -> f.is_active, economy.firms)
total_firm_cash = sum(f.cash for f in economy.firms if f.is_active)
avg_firm_cash = total_firm_cash / n_active

println("Active firms: $n_active")
println("Total firm cash: $(round(total_firm_cash, digits=0))")
println("Avg firm cash: $(round(avg_firm_cash, digits=0))")
println("")

# Employment distribution across firms
firm_sizes = [count(h -> h.employer_id == f.id, economy.households) for f in economy.firms if f.is_active]
println("Firm sizes: min=$(minimum(firm_sizes)), max=$(maximum(firm_sizes)), avg=$(round(mean(firm_sizes), digits=1))")
println("")

# Wages
wages = [h.wage for h in economy.households if h.employed && h.wage > 0]
println("Wages: min=$(round(minimum(wages), digits=2)), max=$(round(maximum(wages), digits=2)), avg=$(round(mean(wages), digits=2))")
println("")

# Wealth
wealth = [h.wealth for h in economy.households]
println("Wealth: min=$(round(minimum(wealth), digits=0)), max=$(round(maximum(wealth), digits=0)), avg=$(round(mean(wealth), digits=0)), total=$(round(sum(wealth), digits=0))")
println("")

# Government
println("Government debt: $(round(economy.government.debt, digits=0))")
println("Government spending (init): $(round(economy.government.spending, digits=0))")
println("Income tax rate: $(economy.government.income_tax_rate)")
println("Corporate tax rate: $(economy.government.corporate_tax_rate)")
println("")

# Banks
println("Bank reserves: $(round(economy.commercial_bank.reserves, digits=0))")
println("Bank loans outstanding: $(round(economy.commercial_bank.loans_outstanding, digits=0))")
println("")

#==============================================================================#
# SECTION 2: Run Simulation and Track Key Flows
#==============================================================================#

println("=" ^ 70)
println("SECTION 2: SIMULATION (20 YEARS)")
println("=" ^ 70)
println("")

history = []
last_metrics = nothing

for step in 1:240  # 20 years
    global last_metrics
    metrics = step!(economy, params; rng=rng, last_metrics=last_metrics)
    push!(history, metrics)
    last_metrics = metrics
end

# Yearly summary
@printf("%-5s %7s %10s %10s %8s %8s %8s %10s %10s\n",
    "Year", "Unemp%", "GDP", "Consume", "Firms", "AvgWage", "AvgPrice", "GovDebt", "HH_Wealth")
println("-" ^ 90)

for year in 1:20
    month_idx = year * 12
    m = history[month_idx]
    
    # Year averages
    year_start = (year - 1) * 12 + 1
    year_metrics = history[year_start:month_idx]
    
    avg_unemp = mean(x.unemployment_rate for x in year_metrics) * 100
    avg_gdp = mean(x.gdp for x in year_metrics)
    avg_consume = mean(x.total_consumption for x in year_metrics)
    avg_wage = mean(x.avg_wage for x in year_metrics)
    avg_price = mean(x.avg_price for x in year_metrics)
    
    @printf("%-5d %6.1f%% %10.0f %10.0f %8d %8.2f %8.2f %10.0f %10.0f\n",
        year, avg_unemp, avg_gdp, avg_consume, m.active_firm_count,
        avg_wage, avg_price, m.government_debt, m.total_household_wealth)
end

println("")

#==============================================================================#
# SECTION 3: Trend Analysis
#==============================================================================#

println("=" ^ 70)
println("SECTION 3: TREND ANALYSIS")
println("=" ^ 70)
println("")

# Calculate trends
y1 = history[12]
y5 = history[60]
y10 = history[120]
y20 = history[240]

println("Unemployment trend:")
println("  Year 1:  $(round(y1.unemployment_rate * 100, digits=1))%")
println("  Year 5:  $(round(y5.unemployment_rate * 100, digits=1))%")
println("  Year 10: $(round(y10.unemployment_rate * 100, digits=1))%")
println("  Year 20: $(round(y20.unemployment_rate * 100, digits=1))%")
println("")

println("GDP trend:")
println("  Year 1:  $(round(y1.gdp, digits=0))")
println("  Year 5:  $(round(y5.gdp, digits=0))")
println("  Year 10: $(round(y10.gdp, digits=0))")
println("  Year 20: $(round(y20.gdp, digits=0))")
println("")

println("Firm count trend:")
println("  Year 1:  $(y1.active_firm_count)")
println("  Year 5:  $(y5.active_firm_count)")
println("  Year 10: $(y10.active_firm_count)")
println("  Year 20: $(y20.active_firm_count)")
println("")

println("Real wage trend (wage/price):")
rw1 = y1.avg_wage / y1.avg_price
rw5 = y5.avg_wage / y5.avg_price
rw10 = y10.avg_wage / y10.avg_price
rw20 = y20.avg_wage / y20.avg_price
println("  Year 1:  $(round(rw1, digits=2))")
println("  Year 5:  $(round(rw5, digits=2))")
println("  Year 10: $(round(rw10, digits=2))")
println("  Year 20: $(round(rw20, digits=2))")
println("")

println("Government debt/GDP trend:")
dgdp1 = y1.government_debt / (y1.gdp * 12)
dgdp5 = y5.government_debt / (y5.gdp * 12)
dgdp10 = y10.government_debt / (y10.gdp * 12)
dgdp20 = y20.government_debt / (y20.gdp * 12)
println("  Year 1:  $(round(dgdp1 * 100, digits=1))%")
println("  Year 5:  $(round(dgdp5 * 100, digits=1))%")
println("  Year 10: $(round(dgdp10 * 100, digits=1))%")
println("  Year 20: $(round(dgdp20 * 100, digits=1))%")
println("")

#==============================================================================#
# SECTION 4: Stability Check
#==============================================================================#

println("=" ^ 70)
println("SECTION 4: STABILITY ASSESSMENT")
println("=" ^ 70)
println("")

# Check for problematic patterns
unemp_rates = [m.unemployment_rate for m in history]
gdp_values = [m.gdp for m in history]
firm_counts = [m.active_firm_count for m in history]

println("Unemployment:")
println("  Min: $(round(minimum(unemp_rates) * 100, digits=1))%")
println("  Max: $(round(maximum(unemp_rates) * 100, digits=1))%")
println("  Avg: $(round(mean(unemp_rates) * 100, digits=1))%")
println("  Std: $(round(std(unemp_rates) * 100, digits=1))%")
is_unemp_ok = maximum(unemp_rates) < 0.15
println("  Status: $(is_unemp_ok ? "✅ OK" : "❌ HIGH")")
println("")

println("GDP:")
println("  Min: $(round(minimum(gdp_values), digits=0))")
println("  Max: $(round(maximum(gdp_values), digits=0))")
println("  CV: $(round(std(gdp_values) / mean(gdp_values) * 100, digits=1))%")
is_gdp_ok = std(gdp_values) / mean(gdp_values) < 0.30
println("  Status: $(is_gdp_ok ? "✅ OK" : "❌ VOLATILE")")
println("")

println("Firm Count:")
println("  Min: $(minimum(firm_counts))")
println("  Max: $(maximum(firm_counts))")
println("  Final: $(firm_counts[end])")
is_firms_ok = firm_counts[end] >= 50
println("  Status: $(is_firms_ok ? "✅ OK" : "❌ COLLAPSING")")
println("")

# Overall verdict
all_ok = is_unemp_ok && is_gdp_ok && is_firms_ok
println("=" ^ 70)
println("OVERALL: $(all_ok ? "✅ BASELINE STABLE" : "❌ ISSUES DETECTED")")
println("=" ^ 70)

#==============================================================================#
# SECTION 5: Potential Issues
#==============================================================================#

println("")
println("=" ^ 70)
println("SECTION 5: POTENTIAL ISSUES TO INVESTIGATE")
println("=" ^ 70)
println("")

# Issue 1: Why does unemployment start so low?
println("1. INITIAL UNEMPLOYMENT TOO LOW?")
println("   Started at $(round(init_unemp * 100, digits=1))%, expected ~5%")
println("   This may indicate over-employment in initialization")
println("")

# Issue 2: Is unemployment trending up?
y1_avg_unemp = mean(m.unemployment_rate for m in history[1:12])
y20_avg_unemp = mean(m.unemployment_rate for m in history[229:240])
unemp_trend = (y20_avg_unemp - y1_avg_unemp) / y1_avg_unemp * 100
println("2. UNEMPLOYMENT TREND")
println("   Year 1 avg: $(round(y1_avg_unemp * 100, digits=1))%")
println("   Year 20 avg: $(round(y20_avg_unemp * 100, digits=1))%")
println("   Change: $(round(unemp_trend, digits=0))%")
if y20_avg_unemp > y1_avg_unemp + 0.05
    println("   ⚠️  Unemployment trending UP — may indicate slow instability")
end
println("")

# Issue 3: Firm count explosion?
println("3. FIRM COUNT TREND")
println("   Initial: $(n_active)")
println("   Final: $(firm_counts[end])")
println("   Change: +$(firm_counts[end] - n_active) firms")
if firm_counts[end] > n_active * 2
    println("   ⚠️  Firms doubling — is entry too easy?")
end
println("")

# Issue 4: Government debt
final_debt_gdp = y20.government_debt / (y20.gdp * 12)
println("4. GOVERNMENT DEBT/GDP")
println("   Final: $(round(final_debt_gdp * 100, digits=1))%")
if final_debt_gdp > 1.5
    println("   ⚠️  Debt exceeding 150% of GDP")
elseif final_debt_gdp > 2.0
    println("   ❌  Debt exceeding 200% of GDP — unsustainable")
end
println("")
