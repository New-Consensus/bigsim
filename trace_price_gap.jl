# Trace WHY prices grow faster than wages
# Compare actual price vs theoretical cost-based price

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

history = []
detail_log = []
last_metrics = nothing

for step in 1:240
    global last_metrics
    
    active_firms = filter(f -> f.is_active, economy.firms)
    
    # Track detailed pricing info
    avg_wage_offer = mean(f.wage_offer for f in active_firms)
    avg_productivity = mean(f.productivity for f in active_firms)
    avg_markup = mean(f.markup for f in active_firms)
    avg_actual_price = mean(f.price for f in active_firms)
    
    # What SHOULD the price be?
    theoretical_price = (avg_wage_offer / avg_productivity) * (1 + avg_markup)
    
    # Firm cash and profit
    avg_profit = mean(f.profit for f in active_firms)
    avg_cash = mean(f.cash for f in active_firms)
    
    push!(detail_log, (
        step=step, 
        avg_wage=avg_wage_offer, 
        avg_prod=avg_productivity,
        avg_markup=avg_markup,
        actual_price=avg_actual_price,
        theoretical_price=theoretical_price,
        price_gap=(avg_actual_price - theoretical_price) / theoretical_price,
        real_wage=avg_wage_offer / avg_actual_price,
        avg_profit=avg_profit,
        avg_cash=avg_cash
    ))
    
    metrics = step!(economy, params; rng=rng, last_metrics=last_metrics)
    push!(history, metrics)
    last_metrics = metrics
end

println("=" ^ 90)
println("PRICE GAP ANALYSIS: Why do prices grow faster than wages?")
println("=" ^ 90)

println("\n" * @sprintf("%-5s %8s %8s %8s %8s %10s %10s %8s %8s",
    "Year", "AvgWage", "AvgProd", "Markup", "ActPrc", "TheoPrc", "Gap%", "RealW", "Profit"))
println("-" ^ 90)

for year in 1:20
    m = year * 12
    d = detail_log[m]
    @printf("%-5d %8.2f %8.3f %8.3f %8.2f %10.2f %9.1f%% %8.3f %8.1f\n",
        year, d.avg_wage, d.avg_prod, d.avg_markup, d.actual_price,
        d.theoretical_price, d.price_gap * 100, d.real_wage, d.avg_profit)
end

# What's driving the gap?
d1 = detail_log[12]
d20 = detail_log[240]

println("\n" * "=" ^ 90)
println("DECOMPOSITION")
println("=" ^ 90)

wage_growth = (d20.avg_wage / d1.avg_wage - 1) * 100
prod_growth = (d20.avg_prod / d1.avg_prod - 1) * 100
markup_growth = (d20.avg_markup / d1.avg_markup - 1) * 100
actual_price_growth = (d20.actual_price / d1.actual_price - 1) * 100
theo_price_growth = (d20.theoretical_price / d1.theoretical_price - 1) * 100

println("\nYear 1 → Year 20 growth:")
println("  Wages:             $(round(wage_growth, digits=1))%")
println("  Productivity:      $(round(prod_growth, digits=1))%")
println("  Markup:            $(round(markup_growth, digits=1))%")
println("  Theoretical price: $(round(theo_price_growth, digits=1))%")
println("  ACTUAL price:      $(round(actual_price_growth, digits=1))%")
println("  Gap (actual - theoretical): $(round(actual_price_growth - theo_price_growth, digits=1))pp")

println("\nPrice vs theoretical at Year 1:  gap = $(round(d1.price_gap * 100, digits=1))%")
println("Price vs theoretical at Year 20: gap = $(round(d20.price_gap * 100, digits=1))%")

if d20.price_gap > d1.price_gap + 0.05
    println("\n⚠️  Price DIVERGING from cost-based! Growing gap = release valve / ratchet")
elseif d20.actual_price / d1.actual_price > d20.avg_wage / d1.avg_wage * 1.05
    println("\n⚠️  Prices growing faster than wages — what's driving it?")
    if prod_growth < wage_growth
        println("   → Productivity growing SLOWER than wages")
        println("   → marginal_cost = wage/productivity is INCREASING")
        println("   → This is the root cause: wages outpace productivity → costs rise → prices rise")
    end
end
