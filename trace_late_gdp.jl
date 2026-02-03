# Trace the late-year GDP decline and early-year zero unemployment
# Goal: Understand WHY GDP drops 30% in years 15-20

using Pkg
Pkg.activate(".")

include("src/econsim/EconSim.jl")
using .EconSim
using Random, Statistics, Printf

params = EconomyParams()
rng = Random.MersenneTwister(42)
economy = initialize_economy(params, rng)

history = []
last_metrics = nothing

# Track additional per-step data
struct DetailedSnapshot
    step::Int
    n_firms::Int
    avg_firm_size::Float64
    avg_expected_demand::Float64
    avg_capacity_util::Float64
    total_revenue::Float64
    total_consumption::Float64
    total_govt_spending::Float64
    total_investment_approx::Float64
    avg_firm_cash::Float64
    avg_inventory::Float64
    avg_sales::Float64
    firms_with_vacancies::Int
    firms_with_excess::Int
    n_new_firms::Int   # firms with age < 12
    n_old_firms::Int
    avg_new_firm_size::Float64
    avg_old_firm_size::Float64
    total_wage_bill::Float64
    avg_markup::Float64
    avg_productivity::Float64
    unemployment::Float64
    n_govt_employed::Int
end

snapshots = DetailedSnapshot[]

for step in 1:240
    global last_metrics
    metrics = step!(economy, params; rng=rng, last_metrics=last_metrics)
    push!(history, metrics)
    last_metrics = metrics
    
    active = filter(f -> f.is_active, economy.firms)
    
    firm_sizes = [length(f.employees) for f in active]
    new_firms = filter(f -> f.age < 12, active)
    old_firms = filter(f -> f.age >= 12, active)
    
    n_govt = count(h -> h.employer_id == -1 && h.employed, economy.households)
    
    snap = DetailedSnapshot(
        step,
        length(active),
        isempty(firm_sizes) ? 0.0 : mean(firm_sizes),
        mean(f.expected_demand for f in active),
        mean(f.capacity_utilization for f in active),
        sum(f.revenue for f in active),
        sum(h.consumption for h in economy.households),
        economy.government.spending,
        0.0,  # placeholder
        mean(f.cash for f in active),
        mean(f.inventory for f in active),
        mean(f.sales for f in active),
        count(f -> length(f.employees) < f.target_employees, active),
        count(f -> length(f.employees) > f.target_employees, active),
        length(new_firms),
        length(old_firms),
        isempty(new_firms) ? 0.0 : mean(length(f.employees) for f in new_firms),
        isempty(old_firms) ? 0.0 : mean(length(f.employees) for f in old_firms),
        sum(length(f.employees) * f.wage_offer for f in active),
        mean(f.markup for f in active),
        mean(f.productivity for f in active),
        metrics.unemployment_rate,
        n_govt
    )
    push!(snapshots, snap)
end

# Print yearly analysis
println("=" ^ 120)
println("DETAILED YEARLY ANALYSIS — GDP DECLINE AND UNEMPLOYMENT")
println("=" ^ 120)
println()

@printf("%-4s %5s %5s %8s %8s %8s %8s %8s %7s %7s %7s %6s %6s %7s %5s\n",
    "Year", "Firms", "FSize", "GDP", "Consume", "GovSpd", "WageBil", "AvgCash", "Markup", "Prod", "Unemp%", "New", "Old", "OldSz", "Govt")
println("-" ^ 120)

for year in 1:20
    idx = year * 12
    s = snapshots[idx]
    m = history[idx]
    
    # Year averages
    yr_start = (year-1)*12 + 1
    yr_snaps = snapshots[yr_start:idx]
    yr_metrics = history[yr_start:idx]
    
    avg_gdp = mean(x.gdp for x in yr_metrics)
    avg_cons = mean(x.total_consumption for x in yr_metrics)
    avg_govt = mean(x.government_spending for x in yr_metrics)
    avg_unemp = mean(x.unemployment_rate for x in yr_metrics) * 100
    
    @printf("%-4d %5d %5.1f %8.0f %8.0f %8.0f %8.0f %8.0f %7.3f %7.2f %6.1f%% %6d %6d %7.1f %5d\n",
        year, s.n_firms, s.avg_firm_size, avg_gdp, avg_cons, avg_govt,
        s.total_wage_bill, s.avg_firm_cash, s.avg_markup, s.avg_productivity,
        avg_unemp, s.n_new_firms, s.n_old_firms, s.avg_old_firm_size, s.n_govt_employed)
end

println()
println("=" ^ 80)
println("FIRM SIZE DISTRIBUTION AT KEY YEARS")
println("=" ^ 80)
println()

# Re-run to get firm data at specific points
# (We already have the final state — let's use snapshots for summary)
for year in [1, 5, 10, 15, 20]
    idx = year * 12
    s = snapshots[idx]
    println("Year $year: $(s.n_firms) firms, avg size=$(round(s.avg_firm_size, digits=1)), " *
            "new=$(s.n_new_firms) (avg $(round(s.avg_new_firm_size, digits=1))), " *
            "old=$(s.n_old_firms) (avg $(round(s.avg_old_firm_size, digits=1)))")
end

println()
println("=" ^ 80)
println("DEMAND DECOMPOSITION (Revenue Sources)")
println("=" ^ 80)
println()

@printf("%-4s %10s %10s %10s %10s %10s\n",
    "Year", "GDP", "HH_Cons", "Govt_Spnd", "Gap", "Gap%")
println("-" ^ 60)

for year in 1:20
    yr_start = (year-1)*12 + 1
    yr_end = year * 12
    yr_metrics = history[yr_start:yr_end]
    
    avg_gdp = mean(x.gdp for x in yr_metrics)
    avg_cons = mean(x.total_consumption for x in yr_metrics)
    avg_govt = mean(x.government_spending for x in yr_metrics)
    gap = avg_gdp - avg_cons - avg_govt
    gap_pct = gap / avg_gdp * 100
    
    @printf("%-4d %10.0f %10.0f %10.0f %10.0f %9.1f%%\n",
        year, avg_gdp, avg_cons, avg_govt, gap, gap_pct)
end

println()
println("=" ^ 80)
println("KEY RATIOS OVER TIME")
println("=" ^ 80)
println()

@printf("%-4s %10s %10s %10s %10s %10s %10s\n",
    "Year", "RealWage", "ConsPer", "WageBill", "FirmCash", "Prod", "CapUtil")
println("-" ^ 75)

for year in 1:20
    idx = year * 12
    s = snapshots[idx]
    m = history[idx]
    
    real_wage = m.avg_wage / m.avg_price
    
    cons_per_hh = m.total_consumption / 1000
    
    @printf("%-4d %10.3f %10.1f %10.0f %10.0f %10.2f %10.1f%%\n",
        year, real_wage, cons_per_hh, s.total_wage_bill, s.avg_firm_cash,
        s.avg_productivity, s.avg_capacity_util * 100)
end

println()
println("=" ^ 80)
println("MONTHLY DETAIL: YEARS 15-20 (where GDP collapses)")
println("=" ^ 80)
println()

@printf("%-6s %5s %5s %8s %8s %7s %7s %7s %8s %7s\n",
    "Month", "Firms", "FSize", "GDP", "Demand", "Sales", "Inv", "CapUt%", "Cash", "Unemp%")
println("-" ^ 85)

for idx in 169:240  # months 169-240 = years 15-20
    s = snapshots[idx]
    m = history[idx]
    
    @printf("%-6d %5d %5.1f %8.0f %8.1f %7.1f %7.1f %6.1f%% %8.0f %6.1f%%\n",
        idx, s.n_firms, s.avg_firm_size, m.gdp, s.avg_expected_demand,
        s.avg_sales, s.avg_inventory, s.avg_capacity_util * 100,
        s.avg_firm_cash, m.unemployment_rate * 100)
end
