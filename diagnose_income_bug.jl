# Trace the income accumulation bug
# h.income is never reset for non-firm workers, causing accumulation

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

# Run 24 months
last_metrics = nothing
for step in 1:24
    global last_metrics
    metrics = step!(economy, params; rng=rng, last_metrics=last_metrics)
    last_metrics = metrics
end

# Check income values for different household types
println("INCOME ACCUMULATION DIAGNOSTIC (after 24 months)")
println("=" ^ 60)

# Group households
employed_private = filter(h -> h.employed && h.employer_id !== nothing && h.employer_id > 0, economy.households)
employed_govt = filter(h -> h.employed && h.employer_id == -1, economy.households)
unemployed = filter(h -> !h.employed, economy.households)

println("\nPrivate employees ($(length(employed_private))):")
if !isempty(employed_private)
    incomes = [h.income for h in employed_private]
    @printf("  Income: min=%.1f, max=%.1f, avg=%.1f\n", minimum(incomes), maximum(incomes), mean(incomes))
    @printf("  Wages:  avg=%.1f\n", mean(h.wage for h in employed_private))
    @printf("  Expected: income ≈ wage + small dividend ≈ %.1f\n", mean(h.wage for h in employed_private) * 1.1)
end

println("\nGovernment employees ($(length(employed_govt))):")
if !isempty(employed_govt)
    incomes = [h.income for h in employed_govt]
    @printf("  Income: min=%.1f, max=%.1f, avg=%.1f\n", minimum(incomes), maximum(incomes), mean(incomes))
    @printf("  ⚠️ If income >> wage, it's accumulating across periods!\n")
end

println("\nUnemployed ($(length(unemployed))):")
if !isempty(unemployed)
    incomes = [h.income for h in unemployed]
    @printf("  Income: min=%.1f, max=%.1f, avg=%.1f\n", minimum(incomes), maximum(incomes), mean(incomes))
    @printf("  ⚠️ If income >> benefit (~4.0), it's accumulating!\n")
end

# Show total income decomposition
total_income = sum(h.income for h in economy.households)
private_income = sum(h.income for h in employed_private; init=0.0)
govt_income = sum(h.income for h in employed_govt; init=0.0)
unemp_income = sum(h.income for h in unemployed; init=0.0)

println("\nTOTAL INCOME DECOMPOSITION:")
@printf("  Private workers: %8.0f (%4.1f%%)\n", private_income, private_income/total_income*100)
@printf("  Govt workers:    %8.0f (%4.1f%%)\n", govt_income, govt_income/total_income*100)
@printf("  Unemployed:      %8.0f (%4.1f%%)\n", unemp_income, unemp_income/total_income*100)
@printf("  TOTAL:           %8.0f\n", total_income)

total_consumption = sum(h.consumption for h in economy.households)
@printf("\n  Total consumption: %8.0f\n", total_consumption)
@printf("  Consumption/income: %.1f%%\n", total_consumption / total_income * 100)

# Check the loans metric
println("\n\nLOANS METRIC DIAGNOSTIC:")
println("=" ^ 60)
@printf("  Central bank loans_outstanding: %.0f\n", economy.bank.loans_outstanding)
@printf("  Commercial bank loans_outstanding: %.0f\n", economy.commercial_bank.loans_outstanding)
@printf("  Metric uses bank.loans_outstanding (CENTRAL BANK) ← WRONG?\n")
@printf("  Should use commercial_bank.loans_outstanding\n")

# Check capacity utilization and inventory
println("\n\nCAPACITY & INVENTORY DIAGNOSTIC:")
println("=" ^ 60)
active = filter(f -> f.is_active, economy.firms)
cap_utils = [f.capacity_utilization for f in active]
inventories = [f.inventory for f in active]
sales = [f.sales for f in active]

@printf("  Avg capacity utilization: %.1f%%\n", mean(cap_utils) * 100)
@printf("  Min capacity utilization: %.1f%%\n", minimum(cap_utils) * 100)
@printf("  Total inventory: %.0f\n", sum(inventories))
@printf("  Total sales: %.0f\n", sum(sales))

# Break down demand sources
last = last_metrics
@printf("\n  GDP (total revenue): %.0f\n", last.gdp)
@printf("  Household consumption: %.0f\n", last.total_consumption)
@printf("  Govt spending: %.0f\n", last.government_spending)
@printf("  Implied other (investment+housing): %.0f\n", 
    last.gdp - last.total_consumption - last.government_spending)

# Check what determines capacity utilization
println("\n\n  INDIVIDUAL FIRM CAPACITY CHECK (first 5):")
for f in active[1:min(5, length(active))]
    labor = length(f.employees) * f.productivity
    capital = f.capital_stock * 0.5  # investment_params.capital_productivity
    potential = min(labor, capital)
    @printf("    Firm %3d: %d emp, prod=%.2f, labor_out=%.1f, cap_out=%.1f, potential=%.1f, util=%.0f%%\n",
        f.id, length(f.employees), f.productivity, labor, capital, potential, f.capacity_utilization*100)
    @printf("             exp_demand=%.1f, inventory=%.1f, sales=%.1f\n",
        f.expected_demand, f.inventory, f.sales)
end
