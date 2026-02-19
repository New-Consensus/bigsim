#!/usr/bin/env julia
"""
Anchor State Manifest Checker

Validates that an anchor checkpoint contains the minimum state required to
start simulations without warmup.

Usage:
    julia --project=. scripts/scenarios/check_anchor_state_manifest.jl

Environment variables:
    CHECKPOINT=...       Path to checkpoint file
    REPORT_PATH=...      Optional path to write JSON report
    ALLOW_LEGACY=true    Allow legacy phase1 tuple checkpoints
    FAIL_ON_ERROR=true   Exit non-zero when manifest fails
"""

include(joinpath(@__DIR__, "..", "..", "src", "econsim", "EconSim.jl"))
using .EconSim
using JSON3
using Printf

const PROFIT_HISTORY_REQUIRED_MAX = 12
const SALES_HISTORY_REQUIRED_MAX = SALES_HISTORY_LENGTH
const STOCK_HISTORY_REQUIRED_MIN = 12
const HOUSING_HISTORY_REQUIRED_MIN = 36
const MIN_HISTORY_COVERAGE_RATIO = 0.50

to_bool(value::String, default::Bool) = lowercase(strip(value)) in ("1", "true", "yes", "on") ? true :
    (lowercase(strip(value)) in ("0", "false", "no", "off") ? false : default)

function add_check!(checks::Vector{Dict{String, Any}}, name::String, ok::Bool, detail::String, value = nothing)
    push!(checks, Dict(
        "name" => name,
        "ok" => ok,
        "detail" => detail,
        "value" => value,
    ))
end

function finite_real(value)
    return value isa Real && isfinite(Float64(value))
end

function check_last_metrics!(checks::Vector{Dict{String, Any}}, last_metrics::StepMetrics)
    add_check!(
        checks,
        "last_metrics.step_nonnegative",
        last_metrics.step >= 0,
        "last_metrics.step must be >= 0",
        last_metrics.step,
    )

    add_check!(
        checks,
        "last_metrics.avg_price_finite_positive",
        finite_real(last_metrics.avg_price) && last_metrics.avg_price > 0,
        "last_metrics.avg_price must be finite and > 0 for inflation calculations",
        last_metrics.avg_price,
    )

    add_check!(
        checks,
        "last_metrics.inflation_finite",
        finite_real(last_metrics.inflation),
        "last_metrics.inflation must be finite for Fed/stabilizer logic",
        last_metrics.inflation,
    )

    add_check!(
        checks,
        "last_metrics.gdp_finite_nonnegative",
        finite_real(last_metrics.gdp) && last_metrics.gdp >= 0,
        "last_metrics.gdp must be finite and >= 0 for growth/stimulus checks",
        last_metrics.gdp,
    )
end

function check_firm_state!(checks::Vector{Dict{String, Any}}, firms::Vector{Firm})
    n_firms = length(firms)
    sales_lengths = Int[length(f.sales_history) for f in firms]
    profit_lengths = Int[length(f.profit_history) for f in firms]

    sales_max_ok = all(len <= SALES_HISTORY_REQUIRED_MAX for len in sales_lengths)
    profit_max_ok = all(len <= PROFIT_HISTORY_REQUIRED_MAX for len in profit_lengths)
    sales_finite_ok = all(all(isfinite, f.sales_history) for f in firms)
    profit_finite_ok = all(all(isfinite, f.profit_history) for f in firms)
    expected_demand_ok = all(isfinite(f.expected_demand) for f in firms)
    distress_ok = all(f.months_debt_distress >= 0 for f in firms)

    sales_populated = n_firms == 0 ? 1.0 : count(len -> len > 0, sales_lengths) / n_firms
    profit_populated = n_firms == 0 ? 1.0 : count(len -> len > 0, profit_lengths) / n_firms

    add_check!(
        checks,
        "firms.sales_history.max_length",
        sales_max_ok,
        "All firms must have sales_history length <= $SALES_HISTORY_REQUIRED_MAX",
        Dict("max_length" => (isempty(sales_lengths) ? 0 : maximum(sales_lengths))),
    )
    add_check!(
        checks,
        "firms.profit_history.max_length",
        profit_max_ok,
        "All firms must have profit_history length <= $PROFIT_HISTORY_REQUIRED_MAX",
        Dict("max_length" => (isempty(profit_lengths) ? 0 : maximum(profit_lengths))),
    )
    add_check!(
        checks,
        "firms.sales_history.finite_values",
        sales_finite_ok,
        "All sales_history values must be finite",
        nothing,
    )
    add_check!(
        checks,
        "firms.profit_history.finite_values",
        profit_finite_ok,
        "All profit_history values must be finite",
        nothing,
    )
    add_check!(
        checks,
        "firms.expected_demand.finite",
        expected_demand_ok,
        "All firms must have finite expected_demand",
        nothing,
    )
    add_check!(
        checks,
        "firms.months_debt_distress.nonnegative",
        distress_ok,
        "All firms must have months_debt_distress >= 0",
        nothing,
    )
    add_check!(
        checks,
        "firms.sales_history.coverage_ratio",
        sales_populated >= MIN_HISTORY_COVERAGE_RATIO,
        "At least $(Int(round(MIN_HISTORY_COVERAGE_RATIO * 100)))% of firms should have non-empty sales history",
        Dict("ratio" => sales_populated),
    )
    add_check!(
        checks,
        "firms.profit_history.coverage_ratio",
        profit_populated >= MIN_HISTORY_COVERAGE_RATIO,
        "At least $(Int(round(MIN_HISTORY_COVERAGE_RATIO * 100)))% of firms should have non-empty profit history",
        Dict("ratio" => profit_populated),
    )
end

function check_stock_state!(checks::Vector{Dict{String, Any}}, stock::StockMarket)
    history_len = length(stock.index_history)
    add_check!(
        checks,
        "stock.index_history.length",
        history_len >= STOCK_HISTORY_REQUIRED_MIN,
        "Stock index history must have at least $STOCK_HISTORY_REQUIRED_MIN entries",
        Dict("length" => history_len),
    )
    add_check!(
        checks,
        "stock.index_history.finite_values",
        all(isfinite, stock.index_history),
        "Stock index history values must be finite",
        nothing,
    )
    add_check!(
        checks,
        "stock.counters.nonnegative",
        stock.months_since_crash >= 0 &&
        stock.bubble_months >= 0 &&
        stock.crash_duration_months >= 0 &&
        stock.crash_months_elapsed >= 0,
        "Stock crash/bubble counters must be non-negative",
        Dict(
            "months_since_crash" => stock.months_since_crash,
            "bubble_months" => stock.bubble_months,
            "crash_duration_months" => stock.crash_duration_months,
            "crash_months_elapsed" => stock.crash_months_elapsed,
        ),
    )
    add_check!(
        checks,
        "stock.state.finite",
        isfinite(stock.crash_remaining) &&
        isfinite(stock.momentum_state) &&
        isfinite(stock.annual_return) &&
        isfinite(stock.monthly_return),
        "Stock state values must be finite",
        nothing,
    )
end

function check_housing_state!(checks::Vector{Dict{String, Any}}, housing::HousingMarket)
    history_len = length(housing.index_history)
    add_check!(
        checks,
        "housing.index_history.length",
        history_len >= HOUSING_HISTORY_REQUIRED_MIN,
        "Housing index history must have at least $HOUSING_HISTORY_REQUIRED_MIN entries",
        Dict("length" => history_len),
    )
    add_check!(
        checks,
        "housing.index_history.finite_values",
        all(isfinite, housing.index_history),
        "Housing index history values must be finite",
        nothing,
    )
    add_check!(
        checks,
        "housing.counters.nonnegative",
        housing.months_since_crash >= 0 &&
        housing.bubble_months >= 0 &&
        housing.crash_duration_months >= 0 &&
        housing.crash_months_elapsed >= 0 &&
        housing.total_foreclosures >= 0,
        "Housing crash/bubble/foreclosure counters must be non-negative",
        Dict(
            "months_since_crash" => housing.months_since_crash,
            "bubble_months" => housing.bubble_months,
            "crash_duration_months" => housing.crash_duration_months,
            "crash_months_elapsed" => housing.crash_months_elapsed,
            "total_foreclosures" => housing.total_foreclosures,
        ),
    )
    add_check!(
        checks,
        "housing.state.finite",
        isfinite(housing.crash_remaining) &&
        isfinite(housing.momentum_state) &&
        isfinite(housing.annual_return) &&
        isfinite(housing.monthly_return) &&
        isfinite(housing.price_to_income),
        "Housing state values must be finite",
        nothing,
    )
end

function check_banking_state!(checks::Vector{Dict{String, Any}}, banking::BankingSector)
    bad_debt_finite = all(isfinite(b.cumulative_bad_debt) for b in banking.banks)
    add_check!(
        checks,
        "banking.cumulative_bad_debt.finite",
        bad_debt_finite,
        "Each bank cumulative_bad_debt must be finite",
        Dict("n_banks" => length(banking.banks)),
    )
end

function check_fed_state!(checks::Vector{Dict{String, Any}}, fed::FederalReserve)
    add_check!(
        checks,
        "fed.counters.nonnegative",
        fed.months_in_crisis >= 0 &&
        fed.consecutive_normal_months >= 0 &&
        fed.banks_bailed_out >= 0 &&
        fed.homeowners_helped >= 0,
        "Fed counters must be non-negative",
        Dict(
            "months_in_crisis" => fed.months_in_crisis,
            "consecutive_normal_months" => fed.consecutive_normal_months,
            "banks_bailed_out" => fed.banks_bailed_out,
            "homeowners_helped" => fed.homeowners_helped,
        ),
    )
    add_check!(
        checks,
        "fed.state.finite",
        isfinite(fed.fed_funds_rate) &&
        isfinite(fed.target_rate) &&
        isfinite(fed.cumulative_qe_purchases) &&
        isfinite(fed.total_bank_bailout_cost) &&
        isfinite(fed.total_homeowner_bailout_cost),
        "Fed rate/QE/bailout values must be finite",
        nothing,
    )
end

function build_manifest_report(checkpoint::AnchorCheckpointV1, checkpoint_path::String)
    checks = Dict{String, Any}[]

    economy = checkpoint.economy
    check_last_metrics!(checks, checkpoint.last_metrics)
    check_firm_state!(checks, economy.firms)
    check_stock_state!(checks, economy.stock_market)
    check_housing_state!(checks, economy.housing_market)
    check_banking_state!(checks, economy.banking_sector)
    check_fed_state!(checks, economy.federal_reserve)

    failed_checks = [c for c in checks if c["ok"] == false]
    passed_checks = [c for c in checks if c["ok"] == true]
    ok = isempty(failed_checks)

    sales_lengths = Int[length(f.sales_history) for f in economy.firms]
    profit_lengths = Int[length(f.profit_history) for f in economy.firms]

    return Dict(
        "schema_version" => "anchor-state-manifest-v1",
        "checkpoint_path" => checkpoint_path,
        "checkpoint_schema_version" => checkpoint.schema_version,
        "checkpoint_anchor_id" => checkpoint.anchor_id,
        "checkpoint_source_mode" => checkpoint.source_mode,
        "ok" => ok,
        "summary" => Dict(
            "total_checks" => length(checks),
            "passed_checks" => length(passed_checks),
            "failed_checks" => length(failed_checks),
        ),
        "stats" => Dict(
            "firm_count" => length(economy.firms),
            "active_firm_count" => count(f -> f.is_active, economy.firms),
            "sales_history_max" => (isempty(sales_lengths) ? 0 : maximum(sales_lengths)),
            "profit_history_max" => (isempty(profit_lengths) ? 0 : maximum(profit_lengths)),
            "stock_history_length" => length(economy.stock_market.index_history),
            "housing_history_length" => length(economy.housing_market.index_history),
            "last_metrics_step" => checkpoint.last_metrics.step,
        ),
        "failed_checks" => failed_checks,
        "checks" => checks,
    )
end

function main()
    checkpoint_path = abspath(get(
        ENV,
        "CHECKPOINT",
        joinpath(@__DIR__, "..", "..", "data", "checkpoints", "phase1_default.jls"),
    ))
    report_path = get(ENV, "REPORT_PATH", "")
    allow_legacy = to_bool(get(ENV, "ALLOW_LEGACY", "true"), true)
    fail_on_error = to_bool(get(ENV, "FAIL_ON_ERROR", "true"), true)

    checkpoint = nothing
    report = nothing
    try
        checkpoint = load_anchor_checkpoint(checkpoint_path; allow_legacy = allow_legacy)
        report = build_manifest_report(checkpoint, checkpoint_path)
    catch err
        report = Dict(
            "schema_version" => "anchor-state-manifest-v1",
            "checkpoint_path" => checkpoint_path,
            "ok" => false,
            "summary" => Dict(
                "total_checks" => 0,
                "passed_checks" => 0,
                "failed_checks" => 1,
            ),
            "failed_checks" => [
                Dict(
                    "name" => "checkpoint.load",
                    "ok" => false,
                    "detail" => sprint(showerror, err),
                    "value" => nothing,
                ),
            ],
            "checks" => Any[],
        )
    end

    json_report = JSON3.write(report)
    if !isempty(report_path)
        normalized_report_path = abspath(report_path)
        mkpath(dirname(normalized_report_path))
        open(normalized_report_path, "w") do io
            write(io, json_report)
        end
        println("Wrote manifest report: $normalized_report_path")
    else
        println(json_report)
    end

    ok = report["ok"] == true
    @printf(
        "Anchor state manifest: %s (%d/%d checks passed)\n",
        ok ? "PASS" : "FAIL",
        report["summary"]["passed_checks"],
        report["summary"]["total_checks"],
    )

    if !ok && fail_on_error
        exit(1)
    end
end

main()
