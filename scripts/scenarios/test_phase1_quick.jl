#!/usr/bin/env julia
"""Quick Phase 1 test — run 40 years, print annual summary + inspect economy state at end."""

include(joinpath(@__DIR__, "..", "..", "src", "econsim", "EconSim.jl"))
using .EconSim
using Random
using Printf
using Statistics

const FIRM_SCALE_BASE_HOUSEHOLDS = 20_000
const FIRM_SCALE_BASE_FIRMS = 920
const DYNAMICS_MIN_HOUSEHOLDS = 1_000

scaled_default_firms(n_households::Int) = max(1, round(Int, n_households * FIRM_SCALE_BASE_FIRMS / FIRM_SCALE_BASE_HOUSEHOLDS))

function resolve_households()
    return parse(Int, get(ENV, "N_HOUSEHOLDS", "1000"))
end

function resolve_firms(n_households::Int)
    explicit = strip(get(ENV, "N_FIRMS", ""))
    if !isempty(explicit)
        return parse(Int, explicit)
    end
    return scaled_default_firms(n_households)
end

function warn_small_household_sample(n_households::Int)
    if n_households < DYNAMICS_MIN_HOUSEHOLDS
        println(stderr,
            "WARNING: N_HOUSEHOLDS=$n_households is below 1000. Use only for smoke checks; " *
            "for dynamics realism run N_HOUSEHOLDS=20000.")
    end
end

function env_has_value(key::String)::Bool
    return haskey(ENV, key) && !isempty(strip(ENV[key]))
end

function resolve_init_mode()::Symbol
    raw = lowercase(strip(get(ENV, "INIT_MODE", "checkpoint")))
    if raw in ("", "checkpoint")
        return :checkpoint
    elseif raw == "scratch"
        return :scratch
    end
    throw(ArgumentError("Invalid INIT_MODE='$raw'. Use 'scratch' or 'checkpoint'."))
end

seed = parse(Int, get(ENV, "SEED", "42"))
init_mode = resolve_init_mode()
checkpoint_path = init_mode == :checkpoint ?
    abspath(get(ENV, "CHECKPOINT_PATH", default_runtime_checkpoint_path())) :
    nothing
use_checkpoint_households = init_mode == :checkpoint && !env_has_value("N_HOUSEHOLDS")
use_checkpoint_firms = init_mode == :checkpoint && !env_has_value("N_FIRMS")
checkpoint_scale = if init_mode == :checkpoint && (use_checkpoint_households || use_checkpoint_firms)
    checkpoint = load_anchor_checkpoint(checkpoint_path)
    (
        n_households = checkpoint.params.n_households,
        n_firms = checkpoint.params.n_firms,
    )
else
    nothing
end
n_households = if !isnothing(checkpoint_scale) && use_checkpoint_households
    checkpoint_scale.n_households
else
    resolve_households()
end
n_firms = if !isnothing(checkpoint_scale) && use_checkpoint_firms
    checkpoint_scale.n_firms
else
    resolve_firms(n_households)
end
profile_name = strip(get(ENV, "PROFILE", ""))
parameters_file = let explicit_file = strip(get(ENV, "PARAMETERS_FILE", ""))
    if !isempty(explicit_file)
        explicit_file
    elseif !isempty(profile_name)
        joinpath(@__DIR__, "..", "..", "config", "parameter_profiles", "$(profile_name).yaml")
    else
        default_parameters_yaml_path()
    end
end
preset_env = String(strip(get(ENV, "PRESET", active_baseline_preset())))
preset_name = lowercase(preset_env) in ("", "none", "off", "false") ? nothing : preset_env
Random.seed!(seed)  # Ensure reproducible runs even where global RNG is used
warn_small_household_sample(n_households)

println("=" ^ 80)
println("Phase 1 Quick Test: $n_households HH, $n_firms firms, seed $seed")
println("=" ^ 80)

runtime = resolve_runtime_parameter_set(
    preset = preset_name,
    parameters_path = parameters_file,
    explicit_overrides = Dict(
        "economy" => Dict(
            "n_households" => n_households,
            "n_firms" => n_firms,
        )
    ),
)
params = runtime.params

println("Preset layer: $(isnothing(runtime.applied_preset) ? "none" : runtime.applied_preset)")
println("Parameters file: $(isnothing(runtime.parameters_path) ? "none" : runtime.parameters_path)")
println("Init mode: $init_mode")
if init_mode == :checkpoint
    println("Checkpoint path: $checkpoint_path")
    if !isnothing(checkpoint_scale) && (use_checkpoint_households || use_checkpoint_firms)
        println("Checkpoint scale defaults: $(checkpoint_scale.n_households) households, $(checkpoint_scale.n_firms) firms")
    end
end

if init_mode == :checkpoint
    checkpoint = load_anchor_checkpoint(checkpoint_path)
    economy = checkpoint.economy
    rng = checkpoint.rng
    prev_metrics = checkpoint.last_metrics
else
    rng = Random.MersenneTwister(seed)
    economy = initialize_economy(params, rng)
    prev_metrics = collect_metrics(economy, nothing)
end

for step in 1:480
    global prev_metrics
    metrics = step!(economy, params; runtime.step_kwargs..., rng=rng, last_metrics=prev_metrics)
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
@printf("  Mean wage/mo:      \$%.0f\n", mean(wages))
@printf("  Median wage/mo:    \$%.0f\n", median(wages))
@printf("  P10 wage/mo:       \$%.0f\n", quantile(wages, 0.10))
@printf("  P90 wage/mo:       \$%.0f\n", quantile(wages, 0.90))
@printf("  Min wage/mo:       \$%.0f\n", minimum(wages))
@printf("  Max wage/mo:       \$%.0f\n", maximum(wages))

@printf("\n  Mean income/mo:    \$%.0f\n", mean(incomes))
@printf("  Median income/mo:  \$%.0f\n", median(incomes))

@printf("\n  Mean consumption:  \$%.0f/mo\n", mean(consumption))
@printf("  Median consumption:\$%.0f/mo\n", median(consumption))

@printf("\n  Mean deposits:     \$%.0f\n", mean(deposits))
@printf("  Median deposits:   \$%.0f\n", median(deposits))
@printf("  Mean wealth:       \$%.0f\n", mean(wealth))
@printf("  Median wealth:     \$%.0f\n", median(wealth))

println("\n🏭 FIRMS ($(length(active_firms)) active / $(length(firms)) total)")
prices = [f.price for f in active_firms]
@printf("  Mean price:        \$%.0f\n", mean(prices))
@printf("  Median price:      \$%.0f\n", median(prices))

emp_counts = [length(f.employees) for f in active_firms]
@printf("  Mean employees:    %.1f\n", mean(emp_counts))
@printf("  Total employed:    %d\n", sum(emp_counts))

revenues = [f.revenue for f in active_firms]
@printf("  Mean revenue/mo:   \$%.0f\n", mean(revenues))

println("\n🏠 HOUSING")
hm = economy.housing_market
@printf("  Median home value: \$%.0f\n", hm.median_home_value)
@printf("  Homeownership:     %.1f%%\n", hm.homeownership_rate * 100)
@printf("  Price-to-income:   %.1f\n", hm.price_to_income)

owners = filter(h -> h.home_value > 0, hh)
mortgages = [h.mortgage_payment for h in owners if h.mortgage_payment > 0]
if !isempty(mortgages)
    @printf("  Mean mortgage/mo:  \$%.0f\n", mean(mortgages))
    @printf("  Median mortgage/mo:\$%.0f\n", median(mortgages))
end

println("\n🏛️ GOVERNMENT")
g = economy.government
@printf("  Revenue/mo:        \$%.0f\n", g.tax_revenue)
@printf("  Spending/mo:       \$%.0f\n", g.spending)
@printf("  Total debt:        \$%.0f\n", g.debt)
@printf("  Income tax rate:   %.1f%%\n", g.income_tax_rate * 100)

m = prev_metrics
@printf("\n📊 MACRO\n")
@printf("  Annual GDP:        \$%.0f\n", m.gdp * 12)
@printf("  GDP per capita:    \$%.0f/yr\n", m.gdp * 12 / length(hh))
@printf("  Unemployment:      %.1f%%\n", m.unemployment_rate * 100)
@printf("  Inflation:         %.2f%%/mo\n", m.inflation * 100)
@printf("  Fed funds rate:    %.2f%%\n", m.fed_funds_rate * 100)

println("\n✅ Done!")
