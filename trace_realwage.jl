# Trace the real wage decline and markup drift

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

println("=" ^ 80)
println("TRACING REAL WAGE DECLINE & MARKUP DRIFT")
println("=" ^ 80)

history = []
markup_log = []
last_metrics = nothing

for step in 1:240
    global last_metrics
    
    # Track markups and inventory coverage BEFORE step
    active_firms = filter(f -> f.is_active, economy.firms)
    
    markups = [f.markup for f in active_firms]
    avg_markup = mean(markups)
    
    inv_coverages = Float64[]
    for f in active_firms
        avg_sales = !isempty(f.sales_history) ? 
            sum(f.sales_history) / length(f.sales_history) : 
            max(f.expected_demand, 1.0)
        cov = f.inventory / max(avg_sales, 0.01)
        push!(inv_coverages, cov)
    end
    avg_coverage = mean(inv_coverages)
    pct_below_1 = count(c -> c < 1.0, inv_coverages) / length(inv_coverages)
    pct_above_2 = count(c -> c > 2.0, inv_coverages) / length(inv_coverages)
    
    push!(markup_log, (step=step, avg_markup=avg_markup, avg_coverage=avg_coverage,
                        pct_below_1=pct_below_1, pct_above_2=pct_above_2))
    
    metrics = step!(economy, params; rng=rng, last_metrics=last_metrics)
    push!(history, metrics)
    last_metrics = metrics
end

# Annual summary of markup drift
println("\n" * @sprintf("%-5s %8s %10s %10s %10s %10s %10s %10s",
    "Year", "Unemp%", "AvgMarkup", "InvCov", "%<1mo", "%>2mo", "RealWage", "Price/Wage"))
println("-" ^ 85)

for year in 1:20
    m = year * 12
    h = history[m]
    ml = markup_log[m]
    
    real_wage = h.avg_wage / h.avg_price
    pw_ratio = h.avg_price / h.avg_wage
    
    @printf("%-5d %7.1f%% %10.3f %10.2f %9.0f%% %9.0f%% %10.3f %10.3f\n",
        year, h.unemployment_rate * 100, ml.avg_markup, ml.avg_coverage,
        ml.pct_below_1 * 100, ml.pct_above_2 * 100, real_wage, pw_ratio)
end

# Diagnosis
println("\n" * "=" ^ 80)
println("DIAGNOSIS")
println("=" ^ 80)

ml1 = markup_log[12]
ml20 = markup_log[240]
h1 = history[12]
h20 = history[240]

println("\nMarkup drift: $(round(ml1.avg_markup, digits=3)) → $(round(ml20.avg_markup, digits=3))")
println("Real wage:    $(round(h1.avg_wage/h1.avg_price, digits=3)) → $(round(h20.avg_wage/h20.avg_price, digits=3))")

pct_low = mean(ml.pct_below_1 for ml in markup_log)
pct_high = mean(ml.pct_above_2 for ml in markup_log)
println("\nAvg % firms with inventory < 1 month: $(round(pct_low * 100, digits=0))%")
println("Avg % firms with inventory > 2 months: $(round(pct_high * 100, digits=0))%")

if pct_low > pct_high
    println("\n⚠️  MARKUP RATCHET CONFIRMED: More firms have LOW inventory than HIGH inventory")
    println("   → Markup drifts upward over time → prices grow faster than wages")
    println("   → Real wages fall → demand falls → unemployment rises → death spiral")
end
