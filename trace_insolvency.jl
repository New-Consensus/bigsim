# Trace insolvency logic for a single firm

using Pkg
Pkg.activate(".")

include("src/econsim/EconSim.jl")
using .EconSim

using Random
using Printf

params = EconomyParams()
rng = Random.MersenneTwister(42)
economy = initialize_economy(params, rng)

# Track Firm 1 closely
firm1 = economy.firms[1]
println("Tracking Firm 1...")
println("")

@printf("%-6s %8s %8s %8s %8s %8s %8s %8s\n",
    "Month", "Cash", "NetWorth", "Profit", "Emps", "Inv", "Insolv", "Why")
println("-" ^ 75)

last_metrics = nothing
for step in 1:108
    global last_metrics
    
    # Before step - capture state
    nw = firm_net_worth(firm1)
    
    if step >= 90 || step <= 12  # Focus on early and late periods
        # Determine what branch we're in
        branch = if nw < 0 && firm1.profit < 0
            "nw<0,p<0"
        elseif nw < 0 && firm1.profit >= 0
            "nw<0,p>=0"
        elseif firm1.cash < 0 && firm1.profit < 0
            "c<0,p<0"
        elseif firm1.cash < 0 && firm1.profit >= 0
            "c<0,p>=0"
        else
            "solvent"
        end
        
        @printf("%-6d %8.0f %8.0f %8.0f %8d %8.1f %8d %8s\n",
            step, firm1.cash, nw, firm1.profit, length(firm1.employees),
            firm1.inventory, firm1.months_insolvent, branch)
    end
    
    metrics = step!(economy, params; rng=rng, last_metrics=last_metrics)
    last_metrics = metrics
    
    # Check if firm died
    if !firm1.is_active
        println("\n*** FIRM 1 DIED at month $step ***")
        break
    end
end
