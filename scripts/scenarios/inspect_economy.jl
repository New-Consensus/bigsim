#!/usr/bin/env julia
"""Quick inspection of Phase 1 checkpoint economy state — wages, prices, rents, etc."""

include(joinpath(@__DIR__, "..", "..", "src", "econsim", "EconSim.jl"))
using .EconSim
using Serialization
using Printf
using Statistics

checkpoint_path = joinpath(@__DIR__, "..", "..", "data", "checkpoints", "phase1_default.jls")
data = open(deserialize, checkpoint_path)
economy = data.economy
params = data.params

println("=" ^ 80)
println("ECONOMY STATE AT END OF PHASE 1 (Year 40, Step 480)")
println("=" ^ 80)

# Households
hh = economy.households
n_hh = length(hh)
println("\n👥 HOUSEHOLDS ($n_hh total)")

wages = [h.wage for h in hh if h.wage > 0]
println("  Workers with wage > 0: $(length(wages))")
println("  Mean wage/month:     \$$(round(mean(wages), digits=2))")
println("  Median wage/month:   \$$(round(median(wages), digits=2))")
println("  Min wage/month:      \$$(round(minimum(wages), digits=2))")
println("  Max wage/month:      \$$(round(maximum(wages), digits=2))")
println("  P10 wage/month:      \$$(round(quantile(wages, 0.10), digits=2))")
println("  P25 wage/month:      \$$(round(quantile(wages, 0.25), digits=2))")
println("  P75 wage/month:      \$$(round(quantile(wages, 0.75), digits=2))")
println("  P90 wage/month:      \$$(round(quantile(wages, 0.90), digits=2))")

deposits = [h.deposits for h in hh]
println("\n  Mean deposits:       \$$(round(mean(deposits), digits=2))")
println("  Median deposits:     \$$(round(median(deposits), digits=2))")
println("  Min deposits:        \$$(round(minimum(deposits), digits=2))")
println("  Max deposits:        \$$(round(maximum(deposits), digits=2))")

wealth = [h.wealth for h in hh]
println("\n  Mean wealth:         \$$(round(mean(wealth), digits=2))")
println("  Median wealth:       \$$(round(median(wealth), digits=2))")
println("  Min wealth:          \$$(round(minimum(wealth), digits=2))")
println("  Max wealth:          \$$(round(maximum(wealth), digits=2))")

consumption = [h.consumption for h in hh]
println("\n  Mean consumption/mo: \$$(round(mean(consumption), digits=2))")
println("  Median consumption:  \$$(round(median(consumption), digits=2))")

# Firms
firms = economy.firms
active_firms = filter(f -> f.is_active, firms)
println("\n🏭 FIRMS ($(length(active_firms)) active / $(length(firms)) total)")

prices = [f.price for f in active_firms]
println("  Mean price:          \$$(round(mean(prices), digits=4))")
println("  Median price:        \$$(round(median(prices), digits=4))")
println("  Min price:           \$$(round(minimum(prices), digits=4))")
println("  Max price:           \$$(round(maximum(prices), digits=4))")

revenues = [f.revenue for f in active_firms]
println("\n  Mean revenue/mo:     \$$(round(mean(revenues), digits=2))")
println("  Median revenue/mo:   \$$(round(median(revenues), digits=2))")

# Employee counts
emp_counts = [length(f.employees) for f in active_firms]
println("\n  Mean employees/firm: $(round(mean(emp_counts), digits=1))")
println("  Total employed by firms: $(sum(emp_counts))")

# Show a few sample firms
println("\n  Sample firms:")
for f in active_firms[1:min(5, length(active_firms))]
    println("    Firm $(f.id): price=\$$(round(f.price, digits=4)), revenue=\$$(round(f.revenue, digits=2)), employees=$(length(f.employees)), sector=$(f.sector), wage_offer=\$$(round(f.wage_offer, digits=2))")
end

# Income
incomes = [h.income for h in hh if h.income > 0]
println("\n💰 INCOME (all sources)")
println("  Workers with income > 0: $(length(incomes))")
println("  Mean income/month:   \$$(round(mean(incomes), digits=2))")
println("  Median income/month: \$$(round(median(incomes), digits=2))")

# Housing
hm = economy.housing_market
println("\n🏠 HOUSING")
println("  Housing market type: $(typeof(hm))")
for fn in fieldnames(typeof(hm))
    v = getfield(hm, fn)
    if v isa Number
        println("  $fn: $(round(v, digits=4))")
    end
end

# Try to get rents from households
owners = filter(h -> h.home_value > 0, hh)
renters = filter(h -> h.home_value <= 0, hh)
println("  Homeowners: $(length(owners)) ($(round(length(owners)/n_hh*100, digits=1))%)")
println("  Renters: $(length(renters)) ($(round(length(renters)/n_hh*100, digits=1))%)")

mortgages = [h.mortgage_payment for h in owners if h.mortgage_payment > 0]
if !isempty(mortgages)
    println("  Mean mortgage/mo:    \$$(round(mean(mortgages), digits=2))")
    println("  Median mortgage/mo:  \$$(round(median(mortgages), digits=2))")
end

# Rent tier distribution
rent_tiers = [h.rent_tier for h in renters]
if !isempty(rent_tiers)
    println("  Rent tiers: $(sort(unique(rent_tiers)))")
end

# Government
g = economy.government
println("\n🏛️ GOVERNMENT")
println("  Total debt:          \$$(round(g.total_debt, digits=2))")
println("  Revenue/month:       \$$(round(g.revenue, digits=2))")
println("  Spending/month:      \$$(round(g.spending, digits=2))")
println("  Tax rate (income):   $(round(g.income_tax_rate * 100, digits=1))%")
if hasproperty(g, :corporate_tax_rate)
    println("  Tax rate (corporate): $(round(g.corporate_tax_rate * 100, digits=1))%")
end

# GDP
metrics = data.last_metrics
println("\n📊 MACRO")
println("  Monthly GDP:         \$$(round(metrics.gdp, digits=2))")
println("  Annual GDP:          \$$(round(metrics.gdp * 12, digits=2))")
println("  Unemployment:        $(round(metrics.unemployment_rate * 100, digits=1))%")
println("  Inflation:           $(round(metrics.inflation * 100, digits=2))%")

# Scale check — what would a "dollar" be in this sim?
println("\n📐 SCALE CHECK")
println("  GDP per capita (annual): \$$(round(metrics.gdp * 12 / n_hh, digits=2))")
println("  Real US GDP/capita ~\$80,000")
scale = 80000 / (metrics.gdp * 12 / n_hh)
println("  Implied scale factor: $(round(scale, digits=1))x")
println("  If 1 sim-dollar = \$$(round(scale, digits=0)) real dollars:")
println("    Median wage: \$$(round(median(wages) * scale, digits=0))/month = \$$(round(median(wages) * scale * 12, digits=0))/year")
println("    UBI (\$8/mo sim): \$$(round(8 * scale, digits=0))/month real")

println("\n✅ Done!")
