# Targeted diagnostic for the 3 main issues:
# 1. Near-zero unemployment years 1-7
# 2. Firm count explosion (100→200, hits hard cap)
# 3. GDP declining over 20 years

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

println("=" ^ 70)
println("TARGETED DIAGNOSTIC: WHY IS THE BASELINE BROKEN?")
println("=" ^ 70)

# Run with detailed per-period tracking
history = []
last_metrics = nothing
entry_log = []  # Track firm entries per month
firm_size_log = []  # Track avg firm size

for step in 1:240
    global last_metrics
    
    # Count firms before step
    n_firms_before = count(f -> f.is_active, economy.firms)
    
    metrics = step!(economy, params; rng=rng, last_metrics=last_metrics)
    push!(history, metrics)
    
    n_firms_after = metrics.active_firm_count
    n_entered = max(0, n_firms_after - n_firms_before)
    
    # Calculate average firm size
    active_firms = filter(f -> f.is_active, economy.firms)
    avg_size = isempty(active_firms) ? 0.0 : 
        sum(length(f.employees) for f in active_firms) / length(active_firms)
    total_employed = sum(length(f.employees) for f in active_firms)
    
    push!(entry_log, (step=step, entered=n_entered, firms=n_firms_after, 
                       total_employed=total_employed))
    push!(firm_size_log, (step=step, avg_size=avg_size, firms=n_firms_after))
    
    last_metrics = metrics
end

println("\n" * "=" ^ 70)
println("ISSUE 1: NEAR-ZERO UNEMPLOYMENT (Years 1-7)")
println("=" ^ 70)

println("\nMonthly unemployment for first 84 months (7 years):")
println(@sprintf("%-6s %8s %8s %8s %8s", "Month", "Unemp%", "Firms", "AvgSize", "GDP"))
println("-" ^ 44)
for m in 1:84
    h = history[m]
    fs = firm_size_log[m]
    if m <= 12 || m % 6 == 0
        @printf("%-6d %7.1f%% %8d %8.1f %8.0f\n", 
            m, h.unemployment_rate * 100, h.active_firm_count, fs.avg_size, h.gdp)
    end
end

println("\n\nFirm ENTRY pattern (first 24 months):")
println(@sprintf("%-6s %8s %8s %8s", "Month", "Entered", "Total", "TotEmp"))
println("-" ^ 36)
for m in 1:24
    e = entry_log[m]
    if e.entered > 0 || m <= 12
        @printf("%-6d %8d %8d %8d\n", m, e.entered, e.firms, e.total_employed)
    end
end

println("\n" * "=" ^ 70)
println("ISSUE 2: FIRM COUNT EXPLOSION")
println("=" ^ 70)

println("\nFirm count and avg size over 20 years:")
println(@sprintf("%-6s %8s %8s %12s", "Year", "Firms", "AvgSize", "Workers/Firm"))
println("-" ^ 40)
for year in 1:20
    m = year * 12
    fs = firm_size_log[m]
    @printf("%-6d %8d %8.1f %12.1f\n", year, fs.firms, fs.avg_size, fs.avg_size)
end

# Diagnosis: at what point does firm count stop growing?
for m in 1:240
    if entry_log[m].firms >= 200
        println("\n⚠️  Hit 200 firm cap at month $(m) (year $(m/12))")
        break
    end
end

println("\n" * "=" ^ 70)
println("ISSUE 3: GDP DECLINING")
println("=" ^ 70)

println("\nGDP components over time:")
println(@sprintf("%-6s %10s %10s %10s %10s %10s", 
    "Year", "GDP", "Consume", "GovSpend", "GovDebt", "HH_Wealth"))
println("-" ^ 60)
for year in 1:20
    m = year * 12
    h = history[m]
    @printf("%-6d %10.0f %10.0f %10.0f %10.0f %10.0f\n", 
        year, h.gdp, h.total_consumption, h.government_spending,
        h.government_debt, h.total_household_wealth)
end

# Check GDP per firm — is fragmentation the problem?
println("\nGDP per firm (fragmentation check):")
for year in [1, 5, 10, 15, 20]
    m = year * 12
    h = history[m]
    gdp_per_firm = h.gdp / max(h.active_firm_count, 1)
    @printf("  Year %2d: GDP/firm = %.0f (firms=%d, GDP=%.0f)\n",
        year, gdp_per_firm, h.active_firm_count, h.gdp)
end

# Check workers per firm
println("\nWorkers per firm (from firm_size_log):")
for year in [1, 5, 10, 15, 20]
    m = year * 12
    fs = firm_size_log[m]
    @printf("  Year %2d: %.1f workers/firm (%d firms)\n", year, fs.avg_size, fs.firms)
end

# Revenue per worker
println("\nGDP per worker (productivity proxy):")
for year in [1, 5, 10, 15, 20]
    m = year * 12
    h = history[m]
    n_employed = round(Int, 1000 * (1 - h.unemployment_rate))
    gdp_per_worker = h.gdp / max(n_employed, 1)
    @printf("  Year %2d: GDP/worker = %.1f (employed=%d)\n",
        year, gdp_per_worker, n_employed)
end

println("\n" * "=" ^ 70)
println("ROOT CAUSE ANALYSIS")
println("=" ^ 70)

println("""

ISSUE 1: Near-zero unemployment (Years 1-7)
ROOT CAUSE: Firm entry is too aggressive
  - min_unemployment_for_entry = 0.02 (only need 2% unemployment)
  - entry_profit_threshold = 0.02 (almost any profit triggers entry)
  - entry_rate = 0.05 (5 new firms/month from 100 firms base)
  - Each new firm needs 5 workers → absorbs unemployed pool fast
  - With 50 unemployed workers at start, 5 new firms = 25 workers absorbed
  
ISSUE 2: Firm count explosion (100→200)
ROOT CAUSE: Hard cap at max_firms=200 + low entry barriers
  - Firms enter until they hit the hard cap
  - Hard cap creates artificial stop/start dynamics
  - When firms die, new ones rush in to replace them
  - Economy fragments: avg firm size drops from 9.5 to ~5 workers
  
ISSUE 3: GDP declining
ROOT CAUSE: Firm fragmentation + demand dilution
  - 200 firms with 1000 workers = 5 workers/firm avg
  - Small firms are less productive (capital spread thin)
  - Government spending per firm drops
  - Revenue per firm drops below viability threshold
  - More firms die, but are immediately replaced by more tiny firms
""")
