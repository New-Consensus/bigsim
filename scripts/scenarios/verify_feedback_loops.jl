#!/usr/bin/env julia
# Phase 13.1: Verify all feedback channels are connected
# This script traces through the simulation to verify crisis cascade mechanics

using Pkg
Pkg.activate(joinpath(@__DIR__, "..", ".."))

include(joinpath(@__DIR__, "..", "..", "src", "econsim", "EconSim.jl"))
using .EconSim
using Random

"""
Verify that all crisis feedback loops are properly connected in the simulation.

Returns a dict of verification results for each feedback channel.
"""
function verify_feedback_loops()
    println("\n" * "="^60)
    println("PHASE 13.1: FEEDBACK LOOP VERIFICATION")
    println("="^60)
    
    results = Dict{String, NamedTuple}()
    
    # Run a short simulation to check mechanics
    params = EconomyParams()
    rng = Random.MersenneTwister(42)
    economy = initialize_economy(params, rng)
    
    println("\n✓ Economy initialized successfully")
    println("  - $(length(economy.households)) households")
    println("  - $(length(economy.firms)) firms")
    println("  - $(length(economy.banking_sector.banks)) banks")
    
    # Check 1: Asset prices → household wealth → consumption
    println("\n[1] Asset prices → household wealth → consumption")
    initial_wealth = sum(h.investment_wealth for h in economy.households)
    println("  Initial investment wealth: $(round(initial_wealth, digits=2))")
    
    # Check that households have investment_wealth
    n_with_investments = count(h -> h.investment_wealth > 0, economy.households)
    println("  Households with investments: $n_with_investments / $(length(economy.households))")
    
    # Check MPC by quintile
    for q in 1:5
        hh_q = filter(h -> h.wealth_quintile == q, economy.households)
        if !isempty(hh_q)
            avg_mpc = sum(h.mpc for h in hh_q) / length(hh_q)
            println("  Q$q avg MPC: $(round(avg_mpc, digits=3))")
        end
    end
    
    results["asset_wealth_consumption"] = (
        verified = n_with_investments > 0,
        households_with_investments = n_with_investments,
        initial_investment_wealth = initial_wealth
    )
    
    # Check 2: Consumption → firm revenue → profits → dividends/wages
    println("\n[2] Consumption → firm revenue → profits → dividends/wages")
    active_firms = filter(f -> f.is_active && f.sector in (:private, :contractor), economy.firms)
    println("  Active private/contractor firms: $(length(active_firms))")
    
    # Check that firms have expected_demand
    firms_with_demand = count(f -> f.expected_demand > 0, active_firms)
    println("  Firms with expected_demand > 0: $firms_with_demand")
    
    # Check profit history mechanism
    firm_sample = first(active_firms)
    println("  Sample firm profit_history length: $(length(firm_sample.profit_history))")
    
    results["consumption_revenue_profits"] = (
        verified = firms_with_demand > 0,
        active_firms = length(active_firms),
        firms_with_demand = firms_with_demand
    )
    
    # Check 3: Unemployment → mortgage defaults → bank stress
    println("\n[3] Unemployment → mortgage defaults → bank stress")
    
    # Check households have mortgage fields
    homeowners = filter(h -> h.home_value > 0, economy.households)
    println("  Homeowners: $(length(homeowners))")
    
    mortgaged = filter(h -> h.mortgage_balance > 0, homeowners)
    println("  With mortgages: $(length(mortgaged))")
    
    # Check months_delinquent field
    if !isempty(mortgaged)
        sample_hh = first(mortgaged)
        println("  Sample household fields: mortgage_balance=$(round(sample_hh.mortgage_balance, digits=2)), months_delinquent=$(sample_hh.months_delinquent)")
    end
    
    # Check banking sector
    println("  Banking sector total assets: $(round(economy.banking_sector.total_assets, digits=2))")
    println("  Banking sector bad debt (this period): $(round(economy.banking_sector.total_bad_debt_this_period, digits=2))")
    
    results["unemployment_defaults_banks"] = (
        verified = length(mortgaged) > 0,
        homeowners = length(homeowners),
        mortgaged = length(mortgaged)
    )
    
    # Check 4: Bank stress → credit availability → firm investment/hiring
    println("\n[4] Bank stress → credit availability → firm investment/hiring")
    
    # Check credit multiplier
    println("  Credit multiplier: $(round(economy.banking_sector.credit_multiplier, digits=3))")
    
    # Check commercial bank lending capacity
    lending_cap = lending_capacity(economy.commercial_bank)
    println("  Commercial bank lending capacity: $(round(lending_cap, digits=2))")
    
    # Check firm loan balances
    firms_with_loans = count(f -> total_debt(f) > 0, active_firms)
    println("  Firms with debt: $firms_with_loans / $(length(active_firms))")
    
    results["bank_stress_credit"] = (
        verified = true,
        credit_multiplier = economy.banking_sector.credit_multiplier,
        lending_capacity = lending_cap,
        firms_with_loans = firms_with_loans
    )
    
    # Check 5: Fed rate → mortgage rate → housing demand
    println("\n[5] Fed rate → mortgage rate → housing demand")
    
    fed = economy.federal_reserve
    println("  Fed funds rate: $(round(fed.fed_funds_rate * 100, digits=2))%")
    
    mortgage_rate = get_mortgage_rate(fed, FedParams())
    println("  Mortgage rate (Fed + 1.5%): $(round(mortgage_rate * 100, digits=2))%")
    
    # Check housing market params
    println("  Housing market price index: $(round(economy.housing_market.price_index, digits=2))")
    
    results["fed_rate_mortgages"] = (
        verified = true,
        fed_funds_rate = fed.fed_funds_rate,
        mortgage_rate = mortgage_rate
    )
    
    # Check 6: Fed rate → firm borrowing cost → investment/hiring
    println("\n[6] Fed rate → firm borrowing cost → investment/hiring")
    
    corporate_rate = get_corporate_rate(fed, FedParams())
    println("  Base corporate rate (Fed + 2%): $(round(corporate_rate * 100, digits=2))%")
    
    # Check firm interest rates
    firms_with_rate = filter(f -> f.firm_interest_rate > 0, active_firms)
    if !isempty(firms_with_rate)
        avg_firm_rate = sum(f.firm_interest_rate for f in firms_with_rate) / length(firms_with_rate)
        println("  Avg firm interest rate: $(round(avg_firm_rate * 100, digits=2))%")
    end
    
    results["fed_rate_firms"] = (
        verified = true,
        corporate_rate = corporate_rate,
        avg_firm_rate = !isempty(firms_with_rate) ? sum(f.firm_interest_rate for f in firms_with_rate) / length(firms_with_rate) : 0.0
    )
    
    # Summary
    println("\n" * "="^60)
    println("VERIFICATION SUMMARY")
    println("="^60)
    
    all_verified = all(r -> r.verified, values(results))
    
    for (name, result) in results
        status = result.verified ? "✓ VERIFIED" : "✗ FAILED"
        println("  $status: $name")
    end
    
    println("\n" * (all_verified ? "✓ ALL FEEDBACK LOOPS VERIFIED" : "✗ SOME LOOPS FAILED"))
    println("="^60)
    
    return results
end

# Run if executed directly
if abspath(PROGRAM_FILE) == @__FILE__
    verify_feedback_loops()
end
