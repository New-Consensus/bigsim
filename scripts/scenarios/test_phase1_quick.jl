#!/usr/bin/env julia
"""Quick Phase 1 test — run 40 years, print annual summary + inspect economy state at end."""

include(joinpath(@__DIR__, "..", "..", "src", "econsim", "EconSim.jl"))
using .EconSim
using Random
using Printf
using Statistics

seed = parse(Int, get(ENV, "SEED", "42"))
n_households = parse(Int, get(ENV, "N_HOUSEHOLDS", "200"))
n_firms = parse(Int, get(ENV, "N_FIRMS", "20"))

println("=" ^ 80)
println("Phase 1 Quick Test: $n_households HH, $n_firms firms, seed $seed")
println("=" ^ 80)

params = EconomyParams(n_households=n_households, n_firms=n_firms)
rng = Random.MersenneTwister(seed)
economy = initialize_economy(params, rng)

prev_metrics = collect_metrics(economy, nothing)
for step in 1:480
    global prev_metrics
    metrics = step!(economy, params; rng=rng, last_metrics=prev_metrics)
    prev_metrics = metrics
    if step % 12 == 0
        yr = step ÷ 12
        debt_gdp = metrics.gdp > 0 ? metrics.government_debt / (metrics.gdp * 12) * 100 : 0.0
        n_active = count(f -> f.is_active, economy.firms)
        avg_wage = length([h.wage for h in economy.households if h.wage > 0]) > 0 ? 
            sum(h.wage for h in economy.households if h.wage > 0) / count(h -> h.wage > 0, economy.households) : 0.0
        avg_price = length(filter(f -> f.is_active, economy.firms)) > 0 ?
            sum(f.price for f in economy.firms if f.is_active) / count(f -> f.is_active, economy.firms) : 0.0
        @printf("Year %2d | GDP: %12.0f | Unemp: %5.1f%% | Firms: %4d | AvgWage: %8.0f | AvgPrice: %8.0f | Debt/GDP: %5.1f%%\n",
            yr, metrics.gdp * 12, metrics.unemployment_rate * 100, n_active, 
            avg_wage, avg_price, debt_gdp)
    end
end

# Inspect final state
hh = economy.households
firms = economy.firms
active_firms = filter(f -> f.is_active, firms)

wages = [h.wage for h in hh if h.wage > 0]
deposits = [h.deposits for h in hh]
wealth = [h.wealth for h in hh]
incomes = [h.income for h in hh if h.income > 0]
consumption = [h.consumption for h in hh]

println("\n" * "=" ^ 80)
println("ECONOMY STATE AT YEAR 40")
println("=" ^ 80)

println("\n👥 HOUSEHOLDS ($(length(hh)))")
@printf("  Workers earning wage: %d (%.1f%%)\n", length(wages), length(wages)/length(hh)*100)
@printf("  Mean wage/mo:      \$%,.0f\n", mean(wages))
@printf("  Median wage/mo:    \$%,.0f\n", median(wages))
@printf("  P10 wage/mo:       \$%,.0f\n", quantile(wages, 0.10))
@printf("  P90 wage/mo:       \$%,.0f\n", quantile(wages, 0.90))
@printf("  Min wage/mo:       \$%,.0f\n", minimum(wages))
@printf("  Max wage/mo:       \$%,.0f\n", maximum(wages))

@printf("\n  Mean income/mo:    \$%,.0f\n", mean(incomes))
@printf("  Median income/mo:  \$%,.0f\n", median(incomes))

@printf("\n  Mean consumption:  \$%,.0f/mo\n", mean(consumption))
@printf("  Median consumption:\$%,.0f/mo\n", median(consumption))

@printf("\n  Mean deposits:     \$%,.0f\n", mean(deposits))
@printf("  Median deposits:   \$%,.0f\n", median(deposits))
@printf("  Mean wealth:       \$%,.0f\n", mean(wealth))
@printf("  Median wealth:     \$%,.0f\n", median(wealth))

println("\n🏭 FIRMS ($(length(active_firms)) active / $(length(firms)) total)")
prices = [f.price for f in active_firms]
@printf("  Mean price:        \$%,.0f\n", mean(prices))
@printf("  Median price:      \$%,.0f\n", median(prices))

emp_counts = [length(f.employees) for f in active_firms]
@printf("  Mean employees:    %.1f\n", mean(emp_counts))
@printf("  Total employed:    %d\n", sum(emp_counts))

revenues = [f.revenue for f in active_firms]
@printf("  Mean revenue/mo:   \$%,.0f\n", mean(revenues))

println("\n🏠 HOUSING")
hm = economy.housing_market
@printf("  Median home value: \$%,.0f\n", hm.median_home_value)
@printf("  Homeownership:     %.1f%%\n", hm.homeownership_rate * 100)
@printf("  Price-to-income:   %.1f\n", hm.price_to_income)

owners = filter(h -> h.home_value > 0, hh)
mortgages = [h.mortgage_payment for h in owners if h.mortgage_payment > 0]
if !isempty(mortgages)
    @printf("  Mean mortgage/mo:  \$%,.0f\n", mean(mortgages))
    @printf("  Median mortgage/mo:\$%,.0f\n", median(mortgages))
end

println("\n🏛️ GOVERNMENT")
g = economy.government
@printf("  Revenue/mo:        \$%,.0f\n", g.revenue)
@printf("  Spending/mo:       \$%,.0f\n", g.spending)
@printf("  Total debt:        \$%,.0f\n", g.total_debt)
@printf("  Income tax rate:   %.1f%%\n", g.income_tax_rate * 100)

m = prev_metrics
@printf("\n📊 MACRO\n")
@printf("  Annual GDP:        \$%,.0f\n", m.gdp * 12)
@printf("  GDP per capita:    \$%,.0f/yr\n", m.gdp * 12 / length(hh))
@printf("  Unemployment:      %.1f%%\n", m.unemployment_rate * 100)
@printf("  Inflation:         %.2f%%/mo\n", m.inflation * 100)
@printf("  Fed funds rate:    %.2f%%\n", m.fed_funds_rate * 100)

println("\n✅ Done!")
