# Scenario-Aware Simulation Runner
# Integrates EconSim with the declarative scenario system.
#
# This is a thin wrapper that provides run_scenario_simulation() and
# run_scenario_experiment() as the public API. All shock/policy logic
# lives in config/scenarios.jl (ScenarioRunner module).

using Random

# Include the config system
include("config/Config.jl")
using .Config
using .Config.ScenarioRunner
using .Config.SuccessEvaluation

export run_scenario_simulation, run_scenario_experiment

"""
    run_scenario_simulation(
        scenario::Scenario,
        params::EconomyParams,
        n_steps::Int;
        seed::Int = 42,
        verbose::Bool = false,
        kwargs...
    ) -> Vector{StepMetrics}

Run a simulation with scenario shocks and policies applied.

This is the integration point between EconSim and the declarative scenario system.
All shock/policy application is delegated to Config.ScenarioRunner.apply_scenario_step!().
"""
function run_scenario_simulation(
    scenario::Scenario,
    params::EconomyParams,
    n_steps::Int;
    seed::Int = 42,
    verbose::Bool = false,
    wage_params::WageParams = WageParams(),
    inventory_params::InventoryParams = InventoryParams(),
    market_params::MarketParams = MarketParams(),
    credit_params::CreditParams = CreditParams(),
    investment_params::InvestmentParams = InvestmentParams(),
    firm_dynamics_params::FirmDynamicsParams = FirmDynamicsParams(),
    productivity_params::ProductivityParams = ProductivityParams(),
    pricing_params::PricingParams = PricingParams(),
    job_search_params::JobSearchParams = JobSearchParams(),
    sector_params::SectorParams = SectorParams(),
    ai_params::AIAdoptionParams = AIAdoptionParams(),
    po_params::PublicOwnershipParams = PublicOwnershipParams(),
    ubi_params::UBIParams = UBIParams()
)
    # Initialize RNG
    rng = Random.MersenneTwister(seed)

    # Initialize economy
    economy = initialize_economy(params, rng; sector_params=sector_params)

    # Create scenario runner (delegates to ScenarioRunner module)
    scenario_state = create_runner(scenario; seed=seed)

    # Pre-allocate history
    history = Vector{StepMetrics}(undef, n_steps)

    if verbose
        println("Running scenario: $(scenario.name)")
        println("  Duration: $n_steps months")
        println("  Shocks: $(length(scenario.shocks))")
        println("  Policies: $(length(scenario.policies))")
    end

    # Run simulation
    last_metrics = nothing

    for step in 1:n_steps
        # Apply scenario modifications BEFORE the step
        # All shock/policy logic lives in ScenarioRunner.apply_scenario_step!()
        apply_scenario_step!(scenario_state, economy, step)

        # Run the economic step
        metrics = step!(
            economy,
            params;
            wage_params = wage_params,
            inventory_params = inventory_params,
            market_params = market_params,
            credit_params = credit_params,
            investment_params = investment_params,
            firm_dynamics_params = firm_dynamics_params,
            productivity_params = productivity_params,
            pricing_params = pricing_params,
            job_search_params = job_search_params,
            sector_params = sector_params,
            ai_params = ai_params,
            po_params = po_params,
            ubi_params = ubi_params,
            rng = rng,
            last_metrics = last_metrics
        )

        history[step] = metrics
        last_metrics = metrics

        # Progress reporting
        if verbose && step % 12 == 0
            year = step ÷ 12
            println("  Year $year: unemployment=$(round(metrics.unemployment_rate * 100, digits=1))%, GDP=$(round(metrics.gdp, digits=0))")
        end
    end

    return history
end

"""
    run_scenario_experiment(
        config_dir::String,
        scenario_names::Vector{String},
        params::EconomyParams;
        n_months::Int = 120,
        n_runs::Int = 1,
        seed::Int = 42,
        verbose::Bool = true
    )

Run multiple scenarios and compare results.
"""
function run_scenario_experiment(
    config_dir::String,
    scenario_names::Vector{String},
    params::EconomyParams;
    n_months::Int = 120,
    n_runs::Int = 1,
    seed::Int = 42,
    verbose::Bool = true
)
    # Load configurations
    all_scenarios = load_scenarios(joinpath(config_dir, "scenarios.yaml"))
    criteria = load_criteria(joinpath(config_dir, "success.yaml"))

    # Filter scenarios
    scenarios = isempty(scenario_names) ?
        all_scenarios :
        filter(s -> s.name in scenario_names, all_scenarios)

    results = Dict{String, Any}()

    for scenario in scenarios
        if verbose
            println("\n" * "=" ^ 50)
            println("Scenario: $(scenario.name)")
            println("=" ^ 50)
        end

        histories = []
        reports = []

        for run in 1:n_runs
            run_seed = Int(mod(seed + hash(scenario.name) + run, 2^30))

            history = run_scenario_simulation(
                scenario,
                params,
                n_months;
                seed = run_seed,
                verbose = verbose && n_runs == 1
            )

            push!(histories, history)

            report = evaluate_all_criteria(history, criteria)
            push!(reports, report)

            if verbose
                println("  Run $run: Score $(round(report.overall_score, digits=1))/100")
            end
        end

        # Aggregate results
        mean_score = sum(r.overall_score for r in reports) / length(reports)
        results[scenario.name] = (
            histories = histories,
            reports = reports,
            mean_score = mean_score
        )
    end

    # Print comparison
    if verbose
        println("\n" * "=" ^ 50)
        println("RESULTS COMPARISON")
        println("=" ^ 50)

        sorted = sort(collect(results), by=x -> x[2].mean_score, rev=true)
        for (name, data) in sorted
            println("  $(rpad(name, 25)) $(round(data.mean_score, digits=1))/100")
        end
    end

    return results
end
