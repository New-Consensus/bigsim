#!/usr/bin/env julia
"""
Run registry directional sensitivity smoke checks for registry domains.

The harness executes -20% / baseline / +20% perturbations for selected
parameter cases across a fixed seed list and verifies expected metric
directionality.

Usage:
  julia --project=. scripts/registry/run_sensitivity_smoke.jl
  julia --project=. scripts/registry/run_sensitivity_smoke.jl --steps 24 --seeds 42,123,456
  julia --project=. scripts/registry/run_sensitivity_smoke.jl --report-path docs/registry/SENSITIVITY_SMOKE.md
"""

module RegistrySensitivitySmoke

using Dates
using Logging
using Printf
using Random
using Statistics

include(joinpath(@__DIR__, "..", "..", "src", "econsim", "EconSim.jl"))
using .EconSim

export DEFAULT_SEEDS,
       DEFAULT_FISCAL_CASES,
       DEFAULT_LABOR_CASES,
       DEFAULT_CREDIT_CASES,
       DEFAULT_HOUSING_CASES,
       DEFAULT_FIRM_CASES,
       SensitivityCase,
       SensitivityRunConfig,
       SeedCaseResult,
       CaseEvaluation,
       SmokeSummary,
       SmokeResult,
       run_sensitivity_smoke,
       format_markdown_report,
       main

const ROOT_DIR = normpath(joinpath(@__DIR__, "..", ".."))

const DEFAULT_SEEDS = [42, 123, 456]
const DEFAULT_DELTA = 0.20
const DEFAULT_STEPS = 24
const DEFAULT_WARMUP_MONTHS = 0
const DEFAULT_N_HOUSEHOLDS = 1000
const GOVERNMENT_SHARE_PATHS = (
    "economy.sector_params.govt_direct_payroll_share",
    "economy.sector_params.govt_grants_share",
    "economy.sector_params.govt_contracts_share",
    "economy.sector_params.govt_transfers_share",
)

Base.@kwdef struct SensitivityCase
    case_id::String
    rule_id::String
    parameter_id::String
    runtime_path::String
    metric_field::Symbol
    expected_direction::Symbol = :positive
    description::String = ""
end

const DEFAULT_FISCAL_CASES = SensitivityCase[
    SensitivityCase(
        case_id = "fiscal.transfer_snap_max_benefit",
        rule_id = "rule.fiscal.means_tested_transfers",
        parameter_id = "param.transfer.snap_max_benefit",
        runtime_path = "transfer.snap_max_benefit",
        metric_field = :govt_transfer_snap,
        expected_direction = :positive,
        description = "Higher SNAP max benefit should increase monthly SNAP outlays.",
    ),
    SensitivityCase(
        case_id = "fiscal.transfer_eitc_max_benefit_rate",
        rule_id = "rule.fiscal.means_tested_transfers",
        parameter_id = "param.transfer.eitc_max_benefit_rate",
        runtime_path = "transfer.eitc_max_benefit_rate",
        metric_field = :govt_transfer_eitc,
        expected_direction = :positive,
        description = "Higher EITC max benefit rate should increase monthly EITC outlays.",
    ),
    SensitivityCase(
        case_id = "fiscal.govt_transfers_share",
        rule_id = "rule.fiscal.government_flow_allocation",
        parameter_id = "param.economy.sector_params.govt_transfers_share",
        runtime_path = "economy.sector_params.govt_transfers_share",
        metric_field = :govt_flow_transfers,
        expected_direction = :positive,
        description = "Higher transfer share should increase allocated government transfer flow.",
    ),
    SensitivityCase(
        case_id = "fiscal.govt_contracts_share",
        rule_id = "rule.fiscal.government_flow_allocation",
        parameter_id = "param.economy.sector_params.govt_contracts_share",
        runtime_path = "economy.sector_params.govt_contracts_share",
        metric_field = :govt_flow_contracts,
        expected_direction = :positive,
        description = "Higher contracts share should increase allocated government contract flow.",
    ),
    SensitivityCase(
        case_id = "fiscal.stabilizer_u3_response_gain_transfers",
        rule_id = "rule.fiscal.labor_slack_debt_brake_stabilizer",
        parameter_id = "param.fiscal_labor_stabilizer.u3_response_gain",
        runtime_path = "fiscal_labor_stabilizer.u3_response_gain",
        metric_field = :govt_flow_transfers,
        expected_direction = :positive,
        description = "Higher stabilizer U3 response gain should increase transfer-channel fiscal flow.",
    ),
    SensitivityCase(
        case_id = "fiscal.stabilizer_debt_brake_start_transfers",
        rule_id = "rule.fiscal.labor_slack_debt_brake_stabilizer",
        parameter_id = "param.fiscal_labor_stabilizer.debt_brake_start",
        runtime_path = "fiscal_labor_stabilizer.debt_brake_start",
        metric_field = :govt_flow_transfers,
        expected_direction = :positive,
        description = "Later debt-brake onset should preserve more transfer flow before tapering.",
    ),
]

const DEFAULT_LABOR_CASES = SensitivityCase[
    SensitivityCase(
        case_id = "labor.wage_target_cola_monthly",
        rule_id = "rule.labor.cola_floor",
        parameter_id = "param.wage.target_cola_monthly",
        runtime_path = "wage.target_cola_monthly",
        metric_field = :avg_wage,
        expected_direction = :positive,
        description = "Higher COLA target should raise mean wages in labor-market runs.",
    ),
    SensitivityCase(
        case_id = "labor.wage_max_wage_increase",
        rule_id = "rule.labor.wage_pressure_from_slack",
        parameter_id = "param.wage.max_wage_increase",
        runtime_path = "wage.max_wage_increase",
        metric_field = :avg_wage,
        expected_direction = :positive,
        description = "Higher wage-increase cap should raise realized mean wages.",
    ),
    SensitivityCase(
        case_id = "labor.wage_reservation_premium",
        rule_id = "rule.labor.reservation_wage_decay",
        parameter_id = "param.wage.reservation_premium",
        runtime_path = "wage.reservation_premium",
        metric_field = :unemployment_rate_u3,
        expected_direction = :positive,
        description = "Higher reservation-wage premium should increase U3 unemployment.",
    ),
    SensitivityCase(
        case_id = "labor.economy_base_wage",
        rule_id = "rule.backbone.wage_labor_phase",
        parameter_id = "param.economy.base_wage",
        runtime_path = "economy.base_wage",
        metric_field = :avg_wage,
        expected_direction = :positive,
        description = "Higher economy-wide base wage should raise realized average wages.",
    ),
]

const DEFAULT_CREDIT_CASES = SensitivityCase[
    SensitivityCase(
        case_id = "credit.target_capital_ratio_avg_capital_ratio",
        rule_id = "rule.credit.credit_cycle_procyclicality",
        parameter_id = "param.banking.target_capital_ratio",
        runtime_path = "banking.target_capital_ratio",
        metric_field = :banking_avg_capital_ratio,
        expected_direction = :positive,
        description = "Higher target bank capital ratio should increase realized average banking-sector capital ratio.",
    ),
    SensitivityCase(
        case_id = "credit.target_capital_ratio_total_equity",
        rule_id = "rule.credit.credit_cycle_procyclicality",
        parameter_id = "param.banking.target_capital_ratio",
        runtime_path = "banking.target_capital_ratio",
        metric_field = :banking_total_equity,
        expected_direction = :positive,
        description = "Higher target bank capital ratio should increase total banking-sector equity.",
    ),
    SensitivityCase(
        case_id = "credit.target_capital_ratio_credit_multiplier",
        rule_id = "rule.credit.credit_cycle_procyclicality",
        parameter_id = "param.banking.target_capital_ratio",
        runtime_path = "banking.target_capital_ratio",
        metric_field = :banking_credit_multiplier,
        expected_direction = :negative,
        description = "Higher target bank capital ratio should reduce effective credit multiplier while banks rebuild buffers.",
    ),
    SensitivityCase(
        case_id = "credit.working_capital_principal_multiplier_bank_loans",
        rule_id = "rule.credit.segmented_working_capital_amortization",
        parameter_id = "param.firm_debt.working_capital_principal_repayment_multiplier",
        runtime_path = "firm_debt.working_capital_principal_repayment_multiplier",
        metric_field = :bank_loans,
        expected_direction = :negative,
        description = "Higher working-capital principal repayment multiplier should reduce average bank-loan stock.",
    ),
    SensitivityCase(
        case_id = "credit.investment_principal_repayment_rate_total_firm_debt",
        rule_id = "rule.credit.segmented_investment_amortization",
        parameter_id = "param.investment.investment_principal_repayment_rate",
        runtime_path = "investment.investment_principal_repayment_rate",
        metric_field = :total_firm_debt,
        expected_direction = :negative,
        description = "Higher investment principal repayment rate should reduce average total firm debt.",
    ),
]

const DEFAULT_HOUSING_CASES = SensitivityCase[
    SensitivityCase(
        case_id = "housing.homeownership_target_rate",
        rule_id = "rule.housing.renter_to_owner_flow",
        parameter_id = "param.housing_market.homeownership_rate",
        runtime_path = "housing_market.homeownership_rate",
        metric_field = :homeownership_rate,
        expected_direction = :positive,
        description = "Higher homeownership target should lift realized homeownership rate.",
    ),
    SensitivityCase(
        case_id = "housing.home_purchase_rate",
        rule_id = "rule.housing.renter_to_owner_flow",
        parameter_id = "param.housing_market.home_purchase_rate",
        runtime_path = "housing_market.home_purchase_rate",
        metric_field = :homeownership_rate,
        expected_direction = :positive,
        description = "Higher renter purchase intensity should increase homeownership rate.",
    ),
]

const DEFAULT_FIRM_CASES = SensitivityCase[
    SensitivityCase(
        case_id = "firm.startup_cash_total_firm_cash",
        rule_id = "rule.firm.entry_exit_dynamics",
        parameter_id = "param.firm_dynamics.startup_cash",
        runtime_path = "firm_dynamics.startup_cash",
        metric_field = :total_firm_cash,
        expected_direction = :positive,
        description = "Higher startup cash should raise aggregate firm cash positions in the entry/exit slice.",
    ),
    SensitivityCase(
        case_id = "firm.startup_capital_total_firm_debt",
        rule_id = "rule.firm.entry_exit_dynamics",
        parameter_id = "param.firm_dynamics.startup_capital",
        runtime_path = "firm_dynamics.startup_capital",
        metric_field = :total_firm_debt,
        expected_direction = :negative,
        description = "Higher startup capital lowers debt-reliant balance-sheet expansion in the firm dynamics slice.",
    ),
    SensitivityCase(
        case_id = "inventory.target_months_inventory_months",
        rule_id = "rule.goods.inventory_replenishment",
        parameter_id = "param.inventory.target_months",
        runtime_path = "inventory.target_months",
        metric_field = :inventory_months,
        expected_direction = :positive,
        description = "Higher inventory target should increase realized inventory coverage months.",
    ),
]

Base.@kwdef struct SensitivityRunConfig
    seeds::Vector{Int} = copy(DEFAULT_SEEDS)
    cases::Vector{SensitivityCase} = copy(DEFAULT_FISCAL_CASES)
    delta::Float64 = DEFAULT_DELTA
    n_steps::Int = DEFAULT_STEPS
    warmup_months::Int = DEFAULT_WARMUP_MONTHS
    n_households::Int = DEFAULT_N_HOUSEHOLDS
    n_firms::Union{Nothing, Int} = nothing
    preset::Union{Nothing, String} = active_baseline_preset()
    parameters_path::String = default_parameters_yaml_path()
end

Base.@kwdef struct ScenarioStats
    mean_value::Float64
    median_value::Float64
    min_value::Float64
    max_value::Float64
end

Base.@kwdef struct SeedCaseResult
    seed::Int
    low_metric::Float64
    baseline_metric::Float64
    high_metric::Float64
    passed::Bool
end

Base.@kwdef struct CaseEvaluation
    case_def::SensitivityCase
    baseline_parameter_value::Float64
    low_parameter_value::Float64
    high_parameter_value::Float64
    per_seed::Vector{SeedCaseResult}
    aggregate_low::ScenarioStats
    aggregate_baseline::ScenarioStats
    aggregate_high::ScenarioStats
    pass_count::Int
    fail_count::Int
    passed::Bool
end

Base.@kwdef struct SmokeSummary
    total_cases::Int
    passed_cases::Int
    failed_cases::Int
end

Base.@kwdef struct SmokeResult
    generated_at::DateTime
    config::SensitivityRunConfig
    evaluations::Vector{CaseEvaluation}
    summary::SmokeSummary
end

function _usage()
    return """
Usage:
  julia --project=. scripts/registry/run_sensitivity_smoke.jl [options]

Options:
  --steps N             Recorded months per run (default: $(DEFAULT_STEPS))
  --warmup N            Warmup months before recording (default: $(DEFAULT_WARMUP_MONTHS))
  --households N        Household count for smoke run (default: $(DEFAULT_N_HOUSEHOLDS))
  --firms N             Firm count override (default: auto)
  --delta X             Perturbation fraction for low/high variants (default: $(DEFAULT_DELTA))
  --seeds CSV           Comma-separated integer seeds (default: $(join(DEFAULT_SEEDS, ",")))
  --preset NAME         Preset name or 'none' (default: active baseline preset)
  --parameters-path P   Parameters YAML path (default: runtime default)
  --report-path P       Write markdown report to file path
  --warn-only           Exit 0 even when directionality checks fail
  --help                Show this help text
"""
end

function _parse_int_flag(args::Vector{String}, i::Int, flag::String)
    i < length(args) || error("$flag requires a value")
    return parse(Int, args[i + 1]), i + 2
end

function _parse_float_flag(args::Vector{String}, i::Int, flag::String)
    i < length(args) || error("$flag requires a value")
    return parse(Float64, args[i + 1]), i + 2
end

function _parse_string_flag(args::Vector{String}, i::Int, flag::String)
    i < length(args) || error("$flag requires a value")
    return String(args[i + 1]), i + 2
end

function _parse_seed_csv(seed_csv::AbstractString)::Vector{Int}
    parts = split(seed_csv, ",")
    seeds = Int[]
    for raw in parts
        token = strip(raw)
        isempty(token) && continue
        push!(seeds, parse(Int, token))
    end
    isempty(seeds) && error("seed list cannot be empty")
    return seeds
end

function _deep_merge!(dest::Dict{String, Any}, src::Dict{String, Any})
    for (k, src_value) in src
        if haskey(dest, k) && (dest[k] isa Dict{String, Any}) && (src_value isa Dict{String, Any})
            _deep_merge!(dest[k], src_value)
        else
            dest[k] = src_value
        end
    end
    return dest
end

function _nested_override(runtime_path::String, value)
    parts = split(runtime_path, ".")
    isempty(parts) && error("runtime path cannot be empty")

    nested = Dict{String, Any}(parts[end] => value)
    if length(parts) == 1
        return nested
    end

    for token in Iterators.reverse(parts[1:(end - 1)])
        nested = Dict{String, Any}(token => nested)
    end

    return nested
end

function _build_explicit_overrides(
    config::SensitivityRunConfig;
    runtime_overrides::Dict{String, Any} = Dict{String, Any}(),
)
    overrides = Dict{String, Any}(
        "economy" => Dict{String, Any}(
            "n_households" => config.n_households,
        ),
    )

    if !isnothing(config.n_firms)
        overrides["economy"]["n_firms"] = config.n_firms
    end

    for (runtime_path, runtime_value) in runtime_overrides
        _deep_merge!(overrides, _nested_override(runtime_path, runtime_value))
    end

    return overrides
end

function _build_runtime(
    config::SensitivityRunConfig;
    runtime_overrides::Dict{String, Any} = Dict{String, Any}(),
)
    explicit_overrides = _build_explicit_overrides(
        config;
        runtime_overrides = runtime_overrides,
    )

    return resolve_runtime_parameter_set(
        preset = config.preset,
        parameters_path = config.parameters_path,
        explicit_overrides = explicit_overrides,
    )
end

function _is_government_share_path(runtime_path::String)
    return runtime_path in GOVERNMENT_SHARE_PATHS
end

function _government_share_overrides(base_runtime, target_path::String, target_value::Float64)
    target_path in GOVERNMENT_SHARE_PATHS || error("`$target_path` is not a government share path")

    baseline = Dict{String, Float64}()
    for path in GOVERNMENT_SHARE_PATHS
        value = _resolve_runtime_value(base_runtime, path)
        value isa Real || error("government share path `$path` must resolve to a Real value")
        baseline[path] = Float64(value)
    end

    target = clamp(target_value, 0.0, 1.0)
    others = [path for path in GOVERNMENT_SHARE_PATHS if path != target_path]
    baseline_other_total = sum(baseline[path] for path in others)
    remaining_total = max(0.0, 1.0 - target)

    overrides = Dict{String, Any}(target_path => target)

    if isempty(others)
        return overrides
    end

    if baseline_other_total <= 0
        even_share = remaining_total / length(others)
        for path in others
            overrides[path] = even_share
        end
    else
        for path in others
            overrides[path] = baseline[path] * (remaining_total / baseline_other_total)
        end
    end

    # Keep numerical sum exact at 1.0 by assigning residual to one non-target channel.
    residual = 1.0 - sum(Float64(v) for v in values(overrides))
    overrides[others[1]] = Float64(overrides[others[1]]) + residual

    return overrides
end

function _resolve_runtime_value(runtime, runtime_path::String)
    tokens = split(runtime_path, ".")
    isempty(tokens) && error("runtime path cannot be empty")

    group = Symbol(tokens[1])
    node = if group == :economy
        runtime.params
    else
        step_key = if hasproperty(runtime.step_kwargs, group)
            group
        else
            Symbol("$(tokens[1])_params")
        end
        hasproperty(runtime.step_kwargs, step_key) || error("runtime step group `$group` not found")
        getproperty(runtime.step_kwargs, step_key)
    end

    for token in tokens[2:end]
        sym = Symbol(token)
        hasproperty(node, sym) || error("path `$runtime_path` missing field `$token` on $(typeof(node))")
        node = getproperty(node, sym)
    end

    return node
end

function _run_history(runtime, config::SensitivityRunConfig, seed::Int)
    # Some model paths still draw from global RNG; reset for reproducibility per seed/scenario.
    Random.seed!(seed)

    history, _economy = Logging.with_logger(Logging.NullLogger()) do
        run_simulation_with_economy(
            runtime.params,
            config.n_steps;
            init_mode = :scratch,
            seed = seed,
            warmup_months = config.warmup_months,
            runtime.step_kwargs...,
        )
    end

    return history
end

function _metric_mean(history, metric_field::Symbol)::Float64
    isempty(history) && return 0.0
    return mean(Float64(getfield(m, metric_field)) for m in history)
end

function _scenario_stats(values::Vector{Float64})
    isempty(values) && error("cannot compute stats for empty value set")
    return ScenarioStats(
        mean_value = mean(values),
        median_value = median(values),
        min_value = minimum(values),
        max_value = maximum(values),
    )
end

function _direction_pass(
    expected_direction::Symbol,
    low_metric::Float64,
    baseline_metric::Float64,
    high_metric::Float64,
)
    scale = max(abs(low_metric), abs(baseline_metric), abs(high_metric), 1.0)
    atol = 1e-6 * scale

    if expected_direction == :positive
        return (baseline_metric - low_metric) > atol && (high_metric - baseline_metric) > atol
    elseif expected_direction == :negative
        return (low_metric - baseline_metric) > atol && (baseline_metric - high_metric) > atol
    end

    error("unsupported expected direction `$expected_direction`")
end

function run_sensitivity_smoke(config::SensitivityRunConfig; verbose::Bool = true)
    config.n_steps > 0 || error("n_steps must be > 0")
    config.warmup_months >= 0 || error("warmup_months must be >= 0")
    config.n_households >= 1000 || error("n_households must be >= 1000 for meaningful directional smoke checks")
    config.delta > 0 || error("delta must be > 0")
    isempty(config.seeds) && error("seed list cannot be empty")
    isempty(config.cases) && error("case list cannot be empty")

    base_runtime = _build_runtime(config)

    if verbose
        println("Registry sensitivity smoke")
        println("  seeds: $(config.seeds)")
        println("  variants: low=$(1.0 - config.delta), baseline=1.0, high=$(1.0 + config.delta)")
        println("  steps/warmup: $(config.n_steps)/$(config.warmup_months)")
        println("  households/firms: $(base_runtime.params.n_households)/$(base_runtime.params.n_firms)")
    end

    case_setup = Dict{String, NamedTuple}()
    for case_def in config.cases
        baseline_raw = _resolve_runtime_value(base_runtime, case_def.runtime_path)
        baseline_raw isa Real || error("runtime path `$(case_def.runtime_path)` must resolve to a Real value")

        baseline_value = Float64(baseline_raw)
        low_value = baseline_value * (1.0 - config.delta)
        high_value = baseline_value * (1.0 + config.delta)

        low_overrides = if _is_government_share_path(case_def.runtime_path)
            _government_share_overrides(base_runtime, case_def.runtime_path, low_value)
        else
            Dict{String, Any}(case_def.runtime_path => low_value)
        end

        high_overrides = if _is_government_share_path(case_def.runtime_path)
            _government_share_overrides(base_runtime, case_def.runtime_path, high_value)
        else
            Dict{String, Any}(case_def.runtime_path => high_value)
        end

        low_runtime = _build_runtime(config; runtime_overrides = low_overrides)
        high_runtime = _build_runtime(config; runtime_overrides = high_overrides)

        case_setup[case_def.case_id] = (
            baseline_value = baseline_value,
            low_value = low_value,
            high_value = high_value,
            low_runtime = low_runtime,
            high_runtime = high_runtime,
        )
    end

    per_case_results = Dict(case_def.case_id => SeedCaseResult[] for case_def in config.cases)

    for seed in config.seeds
        if verbose
            println("  running seed $seed")
        end

        baseline_history = _run_history(base_runtime, config, seed)

        for case_def in config.cases
            setup = case_setup[case_def.case_id]
            low_history = _run_history(setup.low_runtime, config, seed)
            high_history = _run_history(setup.high_runtime, config, seed)

            low_metric = _metric_mean(low_history, case_def.metric_field)
            baseline_metric = _metric_mean(baseline_history, case_def.metric_field)
            high_metric = _metric_mean(high_history, case_def.metric_field)

            passed = _direction_pass(
                case_def.expected_direction,
                low_metric,
                baseline_metric,
                high_metric,
            )

            push!(per_case_results[case_def.case_id], SeedCaseResult(
                seed = seed,
                low_metric = low_metric,
                baseline_metric = baseline_metric,
                high_metric = high_metric,
                passed = passed,
            ))
        end
    end

    evaluations = CaseEvaluation[]
    for case_def in config.cases
        setup = case_setup[case_def.case_id]
        seed_rows = per_case_results[case_def.case_id]

        low_values = [row.low_metric for row in seed_rows]
        baseline_values = [row.baseline_metric for row in seed_rows]
        high_values = [row.high_metric for row in seed_rows]

        pass_count = count(row -> row.passed, seed_rows)
        fail_count = length(seed_rows) - pass_count
        passed = fail_count == 0

        push!(evaluations, CaseEvaluation(
            case_def = case_def,
            baseline_parameter_value = setup.baseline_value,
            low_parameter_value = setup.low_value,
            high_parameter_value = setup.high_value,
            per_seed = seed_rows,
            aggregate_low = _scenario_stats(low_values),
            aggregate_baseline = _scenario_stats(baseline_values),
            aggregate_high = _scenario_stats(high_values),
            pass_count = pass_count,
            fail_count = fail_count,
            passed = passed,
        ))
    end

    sort!(evaluations; by = ev -> ev.case_def.case_id)

    passed_cases = count(ev -> ev.passed, evaluations)
    summary = SmokeSummary(
        total_cases = length(evaluations),
        passed_cases = passed_cases,
        failed_cases = length(evaluations) - passed_cases,
    )

    return SmokeResult(
        generated_at = now(),
        config = config,
        evaluations = evaluations,
        summary = summary,
    )
end

function format_markdown_report(result::SmokeResult)
    cfg = result.config
    lines = String[]

    push!(lines, "# Registry Sensitivity Smoke Report")
    push!(lines, "")
    push!(lines, "Generated: $(Dates.format(result.generated_at, dateformat"yyyy-mm-ddTHH:MM:SS"))")
    push!(lines, "")
    push!(lines, "## Run Configuration")
    push!(lines, "- Seeds: $(join(cfg.seeds, ", "))")
    push!(lines, "- Variants: -$(round(cfg.delta * 100, digits = 0))% / baseline / +$(round(cfg.delta * 100, digits = 0))%")
    push!(lines, "- Steps: $(cfg.n_steps)")
    push!(lines, "- Warmup months: $(cfg.warmup_months)")
    push!(lines, "- Households: $(cfg.n_households)")
    push!(lines, "- Firms: $(isnothing(cfg.n_firms) ? "auto" : string(cfg.n_firms))")
    push!(lines, "")
    push!(lines, "## Summary")
    push!(lines, "- Cases: $(result.summary.passed_cases)/$(result.summary.total_cases) passed")
    push!(lines, "- Failed cases: $(result.summary.failed_cases)")
    push!(lines, "")

    push!(lines, "## Case Results")
    push!(lines, "| case_id | rule_id | parameter_id | metric_field | low_mean | baseline_mean | high_mean | expected | seed_pass | result |")
    push!(lines, "|---|---|---|---|---:|---:|---:|---|---:|---|")

    for ev in result.evaluations
        direction = ev.case_def.expected_direction == :positive ? "+" : "-"
        status = ev.passed ? "PASS" : "FAIL"
        push!(
            lines,
            "| $(ev.case_def.case_id) | $(ev.case_def.rule_id) | $(ev.case_def.parameter_id) | $(ev.case_def.metric_field) | " *
            "$(@sprintf("%.4f", ev.aggregate_low.mean_value)) | " *
            "$(@sprintf("%.4f", ev.aggregate_baseline.mean_value)) | " *
            "$(@sprintf("%.4f", ev.aggregate_high.mean_value)) | " *
            "$(direction) | $(ev.pass_count)/$(length(ev.per_seed)) | $(status) |",
        )
    end

    push!(lines, "")
    push!(lines, "## Per-Seed Diagnostics")
    for ev in result.evaluations
        push!(lines, "### $(ev.case_def.case_id)")
        push!(lines, "- Rule: $(ev.case_def.rule_id)")
        push!(lines, "- Parameter: $(ev.case_def.parameter_id)")
        push!(lines, "- Runtime path: $(ev.case_def.runtime_path)")
        push!(lines, "- Parameter values: low=$(@sprintf("%.6f", ev.low_parameter_value)), baseline=$(@sprintf("%.6f", ev.baseline_parameter_value)), high=$(@sprintf("%.6f", ev.high_parameter_value))")
        push!(lines, "- Expected direction: $(ev.case_def.expected_direction)")
        push!(lines, "- Description: $(ev.case_def.description)")
        push!(lines, "")
        push!(lines, "| seed | low_metric | baseline_metric | high_metric | pass |")
        push!(lines, "|---:|---:|---:|---:|---|")
        for row in ev.per_seed
            row_status = row.passed ? "PASS" : "FAIL"
            push!(
                lines,
                "| $(row.seed) | $(@sprintf("%.4f", row.low_metric)) | $(@sprintf("%.4f", row.baseline_metric)) | $(@sprintf("%.4f", row.high_metric)) | $(row_status) |",
            )
        end
        push!(lines, "")
    end

    return join(lines, "\n")
end

function _write_report(path::String, markdown::String)
    report_path = isabspath(path) ? path : normpath(joinpath(ROOT_DIR, path))
    mkpath(dirname(report_path))
    write(report_path, markdown)
    return report_path
end

function main(args::Vector{String} = ARGS)
    n_steps = DEFAULT_STEPS
    warmup_months = DEFAULT_WARMUP_MONTHS
    n_households = DEFAULT_N_HOUSEHOLDS
    n_firms = nothing
    delta = DEFAULT_DELTA
    seeds = copy(DEFAULT_SEEDS)
    preset = active_baseline_preset()
    parameters_path = default_parameters_yaml_path()

    report_path = nothing
    warn_only = false

    i = 1
    while i <= length(args)
        arg = args[i]

        if arg in ("--help", "-h")
            println(_usage())
            return nothing
        elseif arg == "--steps"
            n_steps, i = _parse_int_flag(args, i, arg)
        elseif arg == "--warmup"
            warmup_months, i = _parse_int_flag(args, i, arg)
        elseif arg == "--households"
            n_households, i = _parse_int_flag(args, i, arg)
        elseif arg == "--firms"
            n_firms, i = _parse_int_flag(args, i, arg)
        elseif arg == "--delta"
            delta, i = _parse_float_flag(args, i, arg)
        elseif arg == "--seeds"
            seed_csv, next_i = _parse_string_flag(args, i, arg)
            seeds = _parse_seed_csv(seed_csv)
            i = next_i
        elseif arg == "--preset"
            preset_arg, next_i = _parse_string_flag(args, i, arg)
            preset = lowercase(strip(preset_arg)) in ("", "none", "off", "false") ? nothing : preset_arg
            i = next_i
        elseif arg == "--parameters-path"
            path_arg, next_i = _parse_string_flag(args, i, arg)
            parameters_path = path_arg
            i = next_i
        elseif arg == "--report-path"
            report_path, i = _parse_string_flag(args, i, arg)
        elseif arg == "--warn-only"
            warn_only = true
            i += 1
        else
            error("Unknown argument: $arg\n\n$(_usage())")
        end
    end

    config = SensitivityRunConfig(
        seeds = seeds,
        cases = copy(DEFAULT_FISCAL_CASES),
        delta = delta,
        n_steps = n_steps,
        warmup_months = warmup_months,
        n_households = n_households,
        n_firms = n_firms,
        preset = preset,
        parameters_path = parameters_path,
    )

    result = run_sensitivity_smoke(config)
    report = format_markdown_report(result)
    println()
    println(report)

    if !isnothing(report_path)
        resolved = _write_report(report_path, report)
        println("\nWrote report: $resolved")
    end

    if result.summary.failed_cases > 0 && !warn_only
        error("Directional sensitivity failures detected: $(result.summary.failed_cases) case(s) failed")
    end

    return result
end

if abspath(PROGRAM_FILE) == @__FILE__
    main()
end

end # module
