include("src/econsim/EconSim.jl"); using .EconSim; using Statistics

# Quick test: how much do non-private firms drag the margin?
params = EconomyParams(n_households = 1000, n_firms = 80)
history, eco = run_simulation_with_economy(params, 480; seed=42)

# Reconstruct the margin for private firms only vs all firms
# We can't easily do that from metrics... but let's check end state
active = filter(f -> f.is_active, eco.firms)
private = filter(f -> f.sector in (:private, :contractor, :self_employed), active)
nonpriv = filter(f -> f.sector ∉ (:private, :contractor, :self_employed), active)

priv_rev = sum(f.revenue for f in private; init=0.0)
priv_costs = sum(f.costs for f in private; init=0.0)
priv_margin = (priv_rev - priv_costs) / max(priv_rev, 1.0)

nonpriv_rev = sum(f.revenue for f in nonpriv; init=0.0)
nonpriv_costs = sum(f.costs for f in nonpriv; init=0.0)
nonpriv_margin = (nonpriv_rev - nonpriv_costs) / max(nonpriv_rev, 1.0)

all_rev = sum(f.revenue for f in active if f.revenue > 0; init=0.0)
all_margin_calc = sum(f.revenue - f.costs for f in active if f.revenue > 0; init=0.0) / max(all_rev, 1.0)

println("Private firms: rev=$(round(priv_rev,digits=1)), costs=$(round(priv_costs,digits=1)), margin=$(round(priv_margin*100,digits=1))%")
println("Non-private:   rev=$(round(nonpriv_rev,digits=1)), costs=$(round(nonpriv_costs,digits=1)), margin=$(round(nonpriv_margin*100,digits=1))%")
println("All firms:     margin=$(round(all_margin_calc*100,digits=1))%")
println("Reported:      margin=$(round(history[end].avg_profit_margin*100,digits=1))%")

println("\nNon-private breakdown:")
for s in [:government, :nonprofit, :religious]
    sf = filter(f -> f.sector == s, active)
    isempty(sf) && continue
    r = sum(f.revenue for f in sf; init=0.0)
    c = sum(f.costs for f in sf; init=0.0)
    println("  $s: $(length(sf)) firms, rev=$(round(r,digits=1)), costs=$(round(c,digits=1)), deficit=$(round(c-r,digits=1))")
end

# Check the govt spending vs costs balance
println("\n=== Government fiscal ===")
govt = eco.government
println("Tax revenue: $(round(govt.tax_revenue, digits=1))")
println("Spending: $(round(govt.spending, digits=1))")
println("Debt: $(round(govt.debt, digits=1))")
println("Potential GDP: $(round(govt.potential_gdp, digits=1))")
println("Debt/GDP: $(round(govt.debt / (govt.potential_gdp * 12) * 100, digits=0))%")

# Check: base_spending rate
println("base_spending param: $(govt.base_spending)")
println("income_tax_rate: $(govt.income_tax_rate)")
println("corporate_tax_rate: $(govt.corporate_tax_rate)")
