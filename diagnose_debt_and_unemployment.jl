# Diagnose the two main remaining issues:
# 1. Government debt/GDP at 154% (target: <100%)
# 2. Minimum unemployment at 1.9% (target: >3%)

using Pkg
Pkg.activate(".")

include("src/econsim/EconSim.jl")
using .EconSim

using Random
using Statistics
using Printf

# Run simulation and track detailed government fiscal flows
params = EconomyParams()
rng = Random.MersenneTwister(42)
economy = initialize_economy(params, rng)

println("=" ^ 80)
println("DEBT & UNEMPLOYMENT DIAGNOSTIC")
println("=" ^ 80)

# Track fiscal flows
yearly_tax_revenue = zeros(20)
yearly_goods_spending = zeros(20)
yearly_govt_wages = zeros(20)
yearly_bank_injections = zeros(20)
yearly_deficit = zeros(20)
yearly_debt = zeros(20)
yearly_unemp = zeros(20, 12)
yearly_min_unemp = ones(20)
yearly_separations = zeros(20)
yearly_hires = zeros(20)
yearly_govt_employees = zeros(20)

history = []
last_metrics = nothing

# We need to instrument step! — let's manually track by observing before/after
for step in 1:240
    global last_metrics
    
    year = div(step - 1, 12) + 1
    month = mod(step - 1, 12) + 1
    
    # Snapshot before step
    debt_before = economy.government.debt
    bank_cap_before = economy.commercial_bank.capital
    
    # Count employment before
    n_employed_before = count(h -> h.employed, economy.households)
    n_govt_before = count(h -> h.employer_id == -1 && h.employed, economy.households)
    
    # Run step
    metrics = step!(economy, params; rng=rng, last_metrics=last_metrics)
    push!(history, metrics)
    last_metrics = metrics
    
    # Track employment after
    n_employed_after = count(h -> h.employed, economy.households)
    n_govt_after = count(h -> h.employer_id == -1 && h.employed, economy.households)
    
    # Track fiscal flows
    yearly_tax_revenue[year] += economy.government.tax_revenue
    yearly_deficit[year] += economy.government.deficit
    yearly_debt[year] = economy.government.debt
    yearly_govt_employees[year] = max(yearly_govt_employees[year], n_govt_after)
    
    # Track unemployment
    unemp = metrics.unemployment_rate
    yearly_unemp[year, month] = unemp
    yearly_min_unemp[year] = min(yearly_min_unemp[year], unemp)
end

println("")
println("=" ^ 80)
println("SECTION 1: GOVERNMENT FISCAL DECOMPOSITION (Annual)")
println("=" ^ 80)
println("")
@printf("%-5s %10s %10s %10s %10s %8s\n",
    "Year", "Revenue", "Spending", "Deficit", "Debt", "D/GDP%")
println("-" ^ 63)

for year in 1:20
    month_idx = year * 12
    m = history[month_idx]
    annual_gdp = mean(h.gdp for h in history[(year-1)*12+1:year*12]) * 12
    
    # Reconstruct total spending = revenue + deficit
    total_spending = yearly_tax_revenue[year] + yearly_deficit[year]
    
    debt_gdp = yearly_debt[year] / max(annual_gdp, 1.0) * 100
    
    @printf("%-5d %10.0f %10.0f %10.0f %10.0f %7.1f%%\n",
        year, yearly_tax_revenue[year], total_spending, yearly_deficit[year],
        yearly_debt[year], debt_gdp)
end

println("")
println("=" ^ 80)
println("SECTION 2: DEBT GROWTH DECOMPOSITION")
println("=" ^ 80)
println("")

println("Year-over-year debt growth:")
for year in 2:20
    debt_growth = yearly_debt[year] - yearly_debt[year-1]
    @printf("  Year %2d→%2d: +%8.0f  (deficit: %8.0f)\n",
        year-1, year, debt_growth, yearly_deficit[year])
end

println("")
println("Total debt at year 20: $(round(yearly_debt[20], digits=0))")
annual_gdp_y20 = mean(h.gdp for h in history[229:240]) * 12
println("Annual GDP at year 20: $(round(annual_gdp_y20, digits=0))")
println("Debt/GDP: $(round(yearly_debt[20] / annual_gdp_y20 * 100, digits=1))%")

# Now check: where is the spending going?
println("")
println("=" ^ 80)
println("SECTION 3: SPENDING BREAKDOWN ANALYSIS")
println("=" ^ 80)
println("")

# Re-run simulation to track bank injections separately
rng2 = Random.MersenneTwister(42)
economy2 = initialize_economy(params, rng2)

bank_injection_total = 0.0
goods_spending_total = 0.0
wage_spending_total = 0.0

yearly_bank_inj = zeros(20)
yearly_goods_sp = zeros(20)
yearly_wages_sp = zeros(20)

last_metrics2 = nothing

for step in 1:240
    global last_metrics2
    year = div(step - 1, 12) + 1
    
    # Snapshot
    debt_before = economy2.government.debt
    bank_cap_before = economy2.commercial_bank.capital
    bank_loans_before = economy2.commercial_bank.loans_outstanding
    
    # Track govt employees before
    govt_emps_before = count(h -> h.employer_id == -1 && h.employed, economy2.households)
    
    metrics = step!(economy2, params; rng=rng2, last_metrics=last_metrics2)
    last_metrics2 = metrics
    
    # Calculate components
    debt_change = economy2.government.debt - debt_before
    
    # Bank recapitalization shows up as govt debt increase beyond normal deficit
    # We can estimate it from the bank capital change
    bank_cap_after = economy2.commercial_bank.capital
    
    yearly_bank_inj[year] += max(0, bank_cap_after - bank_cap_before)
end

# Need a cleaner approach — let me instrument the step function directly
# by checking the bank health management code
println("Checking bank recapitalization impact...")
println("")

# Let's instead look at what the bank health management does
# by reading the code: it injects when capital < 0 or below target
# and adds to govt.debt

# More useful: just look at the spending vs revenue gap
for year in 1:20
    annual_gdp = mean(h.gdp for h in history[(year-1)*12+1:year*12]) * 12
    spending_gdp = (yearly_tax_revenue[year] + yearly_deficit[year]) / annual_gdp * 100
    revenue_gdp = yearly_tax_revenue[year] / annual_gdp * 100
    deficit_gdp = yearly_deficit[year] / annual_gdp * 100
    
    if year <= 5 || year >= 12
        @printf("  Year %2d: Revenue=%5.1f%% GDP, Spending=%5.1f%% GDP, Deficit=%5.1f%% GDP\n",
            year, revenue_gdp, spending_gdp, deficit_gdp)
    end
end

println("")
println("=" ^ 80)
println("SECTION 4: UNEMPLOYMENT FLOOR ANALYSIS")
println("=" ^ 80)
println("")

# Monthly unemployment for the boom period (years 4-11)
println("Monthly unemployment during boom (years 4-11):")
for year in 4:11
    min_u = minimum(yearly_unemp[year, :])
    max_u = maximum(yearly_unemp[year, :])
    avg_u = mean(yearly_unemp[year, :])
    @printf("  Year %2d: min=%4.1f%%, avg=%4.1f%%, max=%4.1f%%\n",
        year, min_u*100, avg_u*100, max_u*100)
end

println("")
println("Absolute minimum unemployment: $(round(minimum(yearly_min_unemp) * 100, digits=1))%")

# Find which months hit <3%
println("")
println("Months with unemployment < 3%:")
for step in 1:240
    unemp = history[step].unemployment_rate
    if unemp < 0.03
        year = div(step - 1, 12) + 1
        month = mod(step - 1, 12) + 1
        @printf("  Year %2d Month %2d: %4.1f%%\n", year, month, unemp * 100)
    end
end

println("")
println("=" ^ 80)
println("SECTION 5: FRICTIONAL UNEMPLOYMENT MECHANICS CHECK")
println("=" ^ 80)
println("")

# Check the actual numbers
# With 1000 workers, 1% monthly separation = 10 workers separated per month
# 3-month delay = 30 workers in pipeline at any time = 3% floor
# Plus hiring friction (50% match rate) should add another 1-2%
# So theoretical floor should be ~4-5%

# The issue: separations only apply to private sector workers (employer_id > 0)
# Govt workers (employer_id == -1) are NOT separated

# Let's check at the minimum unemployment point:
min_unemp_step = argmin([h.unemployment_rate for h in history])
m = history[min_unemp_step]
year = div(min_unemp_step - 1, 12) + 1
month = mod(min_unemp_step - 1, 12) + 1

println("At minimum unemployment (Year $year Month $month):")
println("  Unemployment rate: $(round(m.unemployment_rate * 100, digits=1))%")
println("  Active firms: $(m.active_firm_count)")
println("  GDP: $(round(m.gdp, digits=0))")

# What's happening: with 1000 people and 1.9% unemployment, only 19 are unemployed
# But 1% separation per month should create ~10 new unemployed per month
# And 3-month delay means ~30 should be "in pipeline"
# Something is allowing them to be hired too fast

println("")
println("Expected frictional floor calculation:")
println("  Total workforce: 1000")
println("  Monthly separation rate: 1.0%")
println("  Separations per month: ~9-10 (only private sector)")
println("  3-month delay pipeline: ~27-30")
println("  Theoretical floor: 2.7-3.0%")
println("  Hiring friction (50% match): should ADD another ~1-2%")
println("  Expected floor: ~4-5%")
println("  Actual minimum: $(round(minimum([h.unemployment_rate for h in history]) * 100, digits=1))%")
println("")
println("POSSIBLE ISSUE: Economy-wide hiring cap of 1.5% = 15 hires/month")
println("  If 10 are separated and only 15 can be hired, net flow OUT of")  
println("  unemployment is only 5/month — that might not clear fast enough")
println("  to hit 1.9% unless the 3-month delay isn't binding fully")

# Check: are there government employees?
println("")
println("Government employees over time:")
rng3 = Random.MersenneTwister(42)
economy3 = initialize_economy(params, rng3)
last_m3 = nothing
for step in 1:240
    global last_m3
    m3 = step!(economy3, params; rng=rng3, last_metrics=last_m3)
    last_m3 = m3
    year = div(step - 1, 12) + 1
    month = mod(step - 1, 12) + 1
    
    n_govt = count(h -> h.employer_id == -1 && h.employed, economy3.households)
    n_private = count(h -> h.employer_id !== nothing && h.employer_id != -1 && h.employed, economy3.households)
    n_unemp = count(h -> !h.employed, economy3.households)
    
    if month == 6  # mid-year snapshot
        @printf("  Year %2d: Govt=%3d, Private=%3d, Unemployed=%3d (%4.1f%%)\n",
            year, n_govt, n_private, n_unemp, n_unemp/1000*100)
    end
end
