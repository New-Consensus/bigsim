#!/usr/bin/env julia
# Diagnose: how many firms of each sector are created at different scales?

cd(@__DIR__)
include("src/econsim/EconSim.jl")
using .EconSim
using Random

function count_firms(n_hh, n_firms)
    params = EconomyParams(n_households=n_hh, n_firms=n_firms)
    rng = Random.MersenneTwister(42)
    economy = initialize_economy(params, rng)
    
    firms = economy.firms
    active = filter(f -> f.is_active, firms)
    
    sectors = Dict{Symbol, Int}()
    emp_by_sector = Dict{Symbol, Int}()
    for f in active
        sectors[f.sector] = get(sectors, f.sector, 0) + 1
        emp_by_sector[f.sector] = get(emp_by_sector, f.sector, 0) + length(f.employees)
    end
    
    println("\n--- $n_hh households, $n_firms firms ---")
    println("  Total firms created: $(length(active))")
    for (s, n) in sort(collect(sectors), by=x->x[2], rev=true)
        avg_emp = emp_by_sector[s] / n
        println("  $s: $n firms, $(emp_by_sector[s]) employees (avg $(round(avg_emp, digits=1)))")
    end
    
    # Check: how many private-sector firms are actually from generate_sector_firms?
    n_employed = round(Int, n_hh * params.init_employment_rate)
    sp = params.sector_params
    n_private_workers = round(Int, n_employed * sp.private_employment_share)
    n_self = round(Int, n_employed * sp.self_employed_share)
    println("  Target private workers: $n_private_workers")
    println("  Target self-employed: $n_self (creates $n_self firms!)")
end

count_firms(1000, 80)
count_firms(10000, 800)
count_firms(10000, 100)  # What if we use fewer firms?
