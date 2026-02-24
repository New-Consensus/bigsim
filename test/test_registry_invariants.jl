# Tests for registry invariants (fiscal slice + checkpoint resume/replay).
# Run with: julia --project=. test/test_registry_invariants.jl

using Test
using YAML
using Dates

include(joinpath(@__DIR__, "..", "src", "econsim", "EconSim.jl"))
using .EconSim
include(joinpath(@__DIR__, "..", "scripts", "realism_scorecard", "hard_invariant_contract.jl"))
using .HardInvariantContract

include(joinpath(@__DIR__, "..", "scripts", "registry", "validate_registries.jl"))
using .RegistryValidator

const INVARIANTS_PATH = joinpath(@__DIR__, "..", "docs", "registry", "data", "invariants.yaml")
const SEED_POLICY_PATH = joinpath(@__DIR__, "..", "docs", "realism_scorecard", "data", "seed_batch_policy.yaml")

function load_invariant_ids(path::AbstractString)
    rows = YAML.load_file(path)
    rows isa AbstractVector || error("invariants registry must be an array")
    return Set(string(row["id"]) for row in rows)
end

function build_smoke_runtime()
    return resolve_runtime_parameter_set(
        preset = active_baseline_preset(),
        parameters_path = default_parameters_yaml_path(),
        explicit_overrides = Dict(
            "economy" => Dict(
                "n_households" => 1000,
            ),
        ),
    )
end

function build_checkpoint_runtime()
    return resolve_runtime_parameter_set(
        preset = active_baseline_preset(),
        parameters_path = default_parameters_yaml_path(),
        explicit_overrides = Dict(
            "economy" => Dict(
                "n_households" => 20_000,
                "n_firms" => 920,
            ),
        ),
    )
end

function test_gov_spending_flow_reconciliation(history)
    for (idx, m) in enumerate(history)
        expected = m.govt_flow_reconciled_total
        if !isapprox(expected, m.government_spending; atol = 1e-6, rtol = 1e-8)
            return false, idx, expected, m.government_spending
        end
    end
    return true, 0, 0.0, 0.0
end

function test_government_debt_recurrence(history)
    for idx in 2:length(history)
        prev = history[idx - 1]
        curr = history[idx]
        expected = max(0.0, prev.government_debt + (curr.government_spending - curr.government_revenue))
        if !isapprox(curr.government_debt, expected; atol = 1.0, rtol = 0.01)
            return false, idx, expected, curr.government_debt
        end
    end
    return true, 0, 0.0, 0.0
end

function test_stabilizer_transfer_reconciliation(history)
    for (idx, m) in enumerate(history)
        if m.govt_flow_transfers < -1e-8 || m.govt_flow_transfers > m.govt_flow_core_spending + 1e-8
            return false, idx, m.govt_flow_transfers, m.govt_flow_core_spending
        end
    end
    return true, 0, 0.0, 0.0
end

function test_gov_flow_channel_sum_alignment(history)
    for (idx, m) in enumerate(history)
        if !isapprox(m.govt_flow_channel_sum, m.govt_flow_core_spending; atol = 1e-6, rtol = 1e-8)
            return false, idx, m.govt_flow_channel_sum, m.govt_flow_core_spending
        end
    end
    return true, 0, 0.0, 0.0
end

function test_stabilizer_multiplier_bounds(history, max_transfer_uplift::Float64)
    isfinite(max_transfer_uplift) || return false, 0, max_transfer_uplift, 0.0, 0.0
    max_transfer_uplift >= 0.0 || return false, 0, max_transfer_uplift, 0.0, 0.0
    lower = 0.0
    upper = 1.0 + max_transfer_uplift
    for (idx, m) in enumerate(history)
        transfer_share = m.govt_flow_core_spending > 0 ? (m.govt_flow_transfers / m.govt_flow_core_spending) : 0.0
        if transfer_share < lower - 1e-10 || transfer_share > upper + 1e-6
            return false, idx, transfer_share, lower, upper
        end
    end
    return true, 0, 0.0, lower, upper
end

function test_gov_spending_flow_semantic_decomposition()
    metrics = StepMetrics(
        government_spending = 165.0,
        govt_flow_direct_payroll = 60.0,
        govt_flow_grants = 30.0,
        govt_flow_contracts = 20.0,
        govt_flow_transfers = 10.0,
        govt_flow_core_spending = 120.0,
        govt_flow_supplemental_contracts = 15.0,
        govt_flow_supplemental_ui_backstop = 10.0,
        govt_flow_supplemental_stimulus_spending = 8.0,
        govt_flow_supplemental_stimulus_tax_cuts = 5.0,
        govt_flow_supplemental_stimulus_transfers = 4.0,
        govt_flow_supplemental_stimulus_checks = 2.0,
        govt_flow_supplemental_ppp = 1.0,
        govt_flow_supplemental_firm_entry = 0.0,
        govt_flow_supplemental_total = 45.0,
        govt_flow_reconciled_total = 165.0,
        govt_flow_reconciliation_residual = 0.0,
    )

    ok, _, expected, actual = test_gov_spending_flow_reconciliation([metrics])
    return ok, expected, actual
end

function test_household_wealth_non_negative(economy)
    minimum_wealth = minimum(h.wealth for h in economy.households)
    return minimum_wealth >= -1e-8, minimum_wealth
end

function test_labor_participation_identity(history, n_households::Int)
    for (idx, m) in enumerate(history)
        expected_lfpr = 1.0 - (m.n_caregivers + m.n_discouraged) / n_households
        if !isapprox(m.labor_force_participation, expected_lfpr; atol = 1e-10, rtol = 0.0)
            return false, idx, expected_lfpr, m.labor_force_participation
        end
    end
    return true, 0, 0.0, 0.0
end

function test_labor_unemployment_metric_consistency(history)
    for (idx, m) in enumerate(history)
        if m.unemployment_rate_u3 > m.unemployment_rate_u6 + 1e-10
            return false, "step $idx: U3 exceeds U6 ($(m.unemployment_rate_u3) > $(m.unemployment_rate_u6))"
        end

        if !isapprox(m.unemployment_rate_u6, m.unemployment_rate; atol = 1e-10, rtol = 0.0)
            return false, "step $idx: unemployment_rate_u6 != unemployment_rate ($(m.unemployment_rate_u6) vs $(m.unemployment_rate))"
        end
    end
    return true, ""
end

function test_labor_avg_wage_floor(history, min_wage::Float64)
    for (idx, m) in enumerate(history)
        if m.avg_wage + 1e-10 < min_wage
            return false, idx, m.avg_wage, min_wage
        end
    end
    return true, 0, 0.0, min_wage
end

function test_housing_homeownership_bounds(history)
    for (idx, m) in enumerate(history)
        if m.homeownership_rate < -1e-10 || m.homeownership_rate > 1.0 + 1e-10
            return false, idx, m.homeownership_rate
        end
    end
    return true, 0, 0.0
end

function test_housing_mortgage_debt_sync(economy)
    expected_mortgage_debt = economy.housing_market.total_mortgage_debt
    actual_bank_mortgages = sum(bank.mortgage_loans for bank in economy.banking_sector.banks)
    ok = isapprox(actual_bank_mortgages, expected_mortgage_debt; atol = 1e-6, rtol = 1e-6)
    return ok, expected_mortgage_debt, actual_bank_mortgages
end

function test_housing_rent_growth_bounds(history)
    for (idx, m) in enumerate(history)
        if m.housing_rent_growth < -0.02 - 1e-10 || m.housing_rent_growth > 0.05 + 1e-10
            return false, idx, m.housing_rent_growth
        end
    end
    return true, 0, 0.0
end

function test_active_firm_count_sector_consistency(history)
    for (idx, m) in enumerate(history)
        sector_sum = m.private_firm_count + m.nonprofit_firm_count + m.government_firm_count +
                     m.religious_firm_count + m.contractor_firm_count + m.self_employed_count
        if m.active_firm_count != sector_sum
            return false, idx, m.active_firm_count, sector_sum
        end
    end
    return true, 0, 0, 0
end

function test_inventory_non_negative(history)
    for (idx, m) in enumerate(history)
        if m.total_inventory < -1e-8 || m.inventory_months < -1e-8
            return false, idx, m.total_inventory, m.inventory_months
        end
    end
    return true, 0, 0.0, 0.0
end

function test_credit_multiplier_bounds(history)
    for (idx, m) in enumerate(history)
        if m.banking_credit_multiplier < -1e-10 || m.banking_credit_multiplier > 1.0 + 1e-10
            return false, idx, m.banking_credit_multiplier
        end
    end
    return true, 0, 0.0
end

function test_credit_bank_loan_portfolio_sync(economy)
    expected_firm_debt = sum(total_debt(f) for f in economy.firms if f.is_active && !f.is_insolvent)
    actual_bank_firm_loans = sum(bank.firm_loans for bank in economy.banking_sector.banks)
    ok = isapprox(actual_bank_firm_loans, expected_firm_debt; atol = 1e-6, rtol = 1e-6)
    return ok, expected_firm_debt, actual_bank_firm_loans
end

function test_credit_bank_balance_sheet_identity(economy)
    for (idx, bank) in enumerate(economy.banking_sector.banks)
        rhs = bank.liabilities + bank.equity
        if !isapprox(bank.assets, rhs; atol = 1e-6, rtol = 1e-6)
            return false, idx, bank.assets, rhs
        end
    end
    return true, 0, 0.0, 0.0
end

function test_credit_segment_reconciliation(economy)
    cbank = economy.commercial_bank
    expected_wc = sum(max(0.0, f.loan_balance) for f in economy.firms if f.is_active; init=0.0)
    expected_inv = sum(max(0.0, f.investment_loan) for f in economy.firms if f.is_active; init=0.0)
    expected_total = expected_wc + expected_inv

    ok_wc = isapprox(cbank.working_capital_loans_outstanding, expected_wc; atol = 1e-6, rtol = 1e-6)
    ok_inv = isapprox(cbank.investment_loans_outstanding, expected_inv; atol = 1e-6, rtol = 1e-6)
    ok_total = isapprox(cbank.loans_outstanding, expected_total; atol = 1e-6, rtol = 1e-6)

    return (ok_wc && ok_inv && ok_total), expected_wc, cbank.working_capital_loans_outstanding,
           expected_inv, cbank.investment_loans_outstanding, expected_total, cbank.loans_outstanding
end

function test_checkpoint_replay_deterministic(history_a, history_b)
    length(history_a) == length(history_b) || return false, "length mismatch"

    for idx in eachindex(history_a)
        a = history_a[idx]
        b = history_b[idx]

        pairs = [
            ("unemployment_rate", a.unemployment_rate, b.unemployment_rate),
            ("inflation", a.inflation, b.inflation),
            ("gdp", a.gdp, b.gdp),
            ("avg_price", a.avg_price, b.avg_price),
            ("government_debt", a.government_debt, b.government_debt),
        ]

        for (label, lhs, rhs) in pairs
            if !isapprox(lhs, rhs; atol = 1.0, rtol = 0.005)
                return false, "step $idx metric $label mismatch: $lhs vs $rhs"
            end
        end

        if abs(a.active_firm_count - b.active_firm_count) > 1
            return false, "step $idx active_firm_count mismatch: $(a.active_firm_count) vs $(b.active_firm_count)"
        end
    end

    return true, ""
end

function test_checkpoint_warmup_ignored(history_base, history_warmup)
    return test_checkpoint_replay_deterministic(history_base, history_warmup)
end

@testset "Registry Invariants" begin
    @testset "Invariant registry rows validate and are present" begin
        summary = validate_all_registries(strict_data = true)
        @test summary.total_errors == 0

        @test isfile(INVARIANTS_PATH)
        invariant_ids = load_invariant_ids(INVARIANTS_PATH)

        expected_ids = Set([
            "inv.fiscal.stock_flow.government_channel_reconciliation",
            "inv.fiscal.stock_flow.government_debt_recurrence",
            "inv.fiscal.stock_flow.stabilizer_transfer_reconciliation",
            "inv.fiscal.stock_flow.stabilizer_multiplier_bounds",
            "inv.fiscal.household_wealth.non_negative",
            "inv.labor.metrics.participation_identity",
            "inv.labor.metrics.unemployment_consistency",
            "inv.labor.wage.avg_wage_floor",
            "inv.housing.metrics.homeownership_bounds",
            "inv.housing.stock_flow.mortgage_debt_sync",
            "inv.housing.metrics.rent_growth_bounds",
            "inv.firm.metrics.active_firm_count_sector_consistency",
            "inv.firm.inventory.non_negative",
            "inv.credit.metrics.credit_multiplier_bounds",
            "inv.credit.stock_flow.bank_loan_portfolio_sync",
            "inv.credit.balance_sheet.bank_identity_consistency",
            "inv.resume.checkpoint_replay.deterministic_metrics",
            "inv.resume.checkpoint_replay.warmup_ignored",
        ])

        @test issubset(expected_ids, invariant_ids)
    end

    @testset "Fiscal + labor slice executable invariants" begin
        runtime = build_smoke_runtime()
        history, economy = run_simulation_with_economy(
            runtime.params,
            24;
            init_mode = :scratch,
            seed = 42,
            warmup_months = 0,
            runtime.step_kwargs...,
        )

        @test length(history) == 24
        rows = [(date = Date(1986, 1, 1) + Month(idx - 1), metrics = metrics) for (idx, metrics) in enumerate(history)]

        hard_fail_conditions = load_seed_policy_hard_fail_conditions(SEED_POLICY_PATH)
        hard_invariant_results = evaluate_hard_invariants(rows, hard_fail_conditions)
        resolved_ids = Set(String(get(row, "invariant_id", "")) for row in hard_invariant_results)
        expected_hard_ids = supported_hard_invariant_ids()

        @test resolved_ids == expected_hard_ids
        @test all(haskey(row, "pass") for row in hard_invariant_results)
        @test all(haskey(row, "triggered") for row in hard_invariant_results)

        ok_flow, flow_idx, flow_expected, flow_actual = test_gov_spending_flow_reconciliation(history)
        @test ok_flow

        if !ok_flow
            @info "Flow reconciliation failure" flow_idx flow_expected flow_actual
        end

        ok_semantic, semantic_expected, semantic_actual = test_gov_spending_flow_semantic_decomposition()
        @test ok_semantic
        if !ok_semantic
            @info "Semantic decomposition failure" semantic_expected semantic_actual
        end

        ok_debt, debt_idx, debt_expected, debt_actual = test_government_debt_recurrence(history)
        @test ok_debt

        if !ok_debt
            @info "Debt recurrence failure" debt_idx debt_expected debt_actual
        end

        ok_stabilizer_flow, stabilizer_flow_idx, stabilizer_transfers, stabilizer_spending = test_stabilizer_transfer_reconciliation(history)
        @test ok_stabilizer_flow

        if !ok_stabilizer_flow
            @info "Stabilizer transfer reconciliation failure" stabilizer_flow_idx stabilizer_transfers stabilizer_spending
        end

        ok_channel_sum, channel_sum_idx, channel_sum_value, channel_core_value = test_gov_flow_channel_sum_alignment(history)
        @test ok_channel_sum
        if !ok_channel_sum
            @info "Government channel/core mismatch" channel_sum_idx channel_sum_value channel_core_value
        end

        max_transfer_uplift = runtime.step_kwargs.fiscal_labor_stabilizer_params.max_transfer_uplift
        ok_stabilizer_bounds, stabilizer_bounds_idx, stabilizer_transfer_share, stabilizer_lower, stabilizer_upper =
            test_stabilizer_multiplier_bounds(history, max_transfer_uplift)
        @test ok_stabilizer_bounds

        if !ok_stabilizer_bounds
            @info "Stabilizer multiplier bounds failure" stabilizer_bounds_idx stabilizer_transfer_share stabilizer_lower stabilizer_upper
        end

        ok_wealth, minimum_wealth = test_household_wealth_non_negative(economy)
        @test ok_wealth

        if !ok_wealth
            @info "Minimum household wealth" minimum_wealth
        end

        ok_lfpr, lfpr_idx, lfpr_expected, lfpr_actual = test_labor_participation_identity(history, runtime.params.n_households)
        @test ok_lfpr

        if !ok_lfpr
            @info "Labor participation identity failure" lfpr_idx lfpr_expected lfpr_actual
        end

        ok_unemp_consistency, unemp_consistency_msg = test_labor_unemployment_metric_consistency(history)
        @test ok_unemp_consistency

        if !ok_unemp_consistency
            @info "Labor unemployment consistency failure" unemp_consistency_msg
        end

        min_wage = runtime.step_kwargs.wage_params.min_wage
        ok_wage_floor, wage_floor_idx, wage_floor_actual, wage_floor_expected = test_labor_avg_wage_floor(history, min_wage)
        @test ok_wage_floor

        if !ok_wage_floor
            @info "Labor average wage floor failure" wage_floor_idx wage_floor_actual wage_floor_expected
        end

        ok_homeownership, homeownership_idx, homeownership_value = test_housing_homeownership_bounds(history)
        @test ok_homeownership

        if !ok_homeownership
            @info "Housing homeownership bounds failure" homeownership_idx homeownership_value
        end

        ok_mortgage_sync, expected_mortgage_debt, actual_bank_mortgage = test_housing_mortgage_debt_sync(economy)
        @test ok_mortgage_sync

        if !ok_mortgage_sync
            @info "Housing mortgage debt sync failure" expected_mortgage_debt actual_bank_mortgage
        end

        ok_rent_growth, rent_growth_idx, rent_growth_value = test_housing_rent_growth_bounds(history)
        @test ok_rent_growth

        if !ok_rent_growth
            @info "Housing rent growth clamp failure" rent_growth_idx rent_growth_value
        end

        ok_firm_count_identity, firm_count_idx, active_count, sector_count_sum = test_active_firm_count_sector_consistency(history)
        @test ok_firm_count_identity

        if !ok_firm_count_identity
            @info "Firm sector-count consistency failure" firm_count_idx active_count sector_count_sum
        end

        ok_inventory_non_negative, inventory_idx, total_inventory, inventory_months = test_inventory_non_negative(history)
        @test ok_inventory_non_negative

        if !ok_inventory_non_negative
            @info "Inventory non-negative failure" inventory_idx total_inventory inventory_months
        end

        ok_credit_multiplier, credit_multiplier_idx, credit_multiplier_value = test_credit_multiplier_bounds(history)
        @test ok_credit_multiplier

        if !ok_credit_multiplier
            @info "Credit multiplier bounds failure" credit_multiplier_idx credit_multiplier_value
        end

        ok_credit_sync, credit_sync_expected, credit_sync_actual = test_credit_bank_loan_portfolio_sync(economy)
        @test ok_credit_sync

        if !ok_credit_sync
            @info "Credit loan portfolio sync failure" credit_sync_expected credit_sync_actual
        end

        ok_bank_identity, bank_identity_idx, bank_assets, bank_rhs = test_credit_bank_balance_sheet_identity(economy)
        @test ok_bank_identity

        if !ok_bank_identity
            @info "Credit bank balance-sheet identity failure" bank_identity_idx bank_assets bank_rhs
        end

        ok_credit_segments, exp_wc, act_wc, exp_inv, act_inv, exp_total, act_total = test_credit_segment_reconciliation(economy)
        @test ok_credit_segments

        if !ok_credit_segments
            @info "Credit segment reconciliation failure" exp_wc act_wc exp_inv act_inv exp_total act_total
        end
    end

    @testset "Hard-invariant contract IDs are registry-backed" begin
        hard_fail_conditions = load_seed_policy_hard_fail_conditions(SEED_POLICY_PATH)
        invariant_ids = load_registry_invariant_ids(INVARIANTS_PATH)
        supported_ids = supported_hard_invariant_ids()

        condition_ids = String[]
        for condition_raw in hard_fail_conditions
            condition_raw isa AbstractDict || continue
            condition = Dict{String, Any}(string(k) => v for (k, v) in pairs(condition_raw))
            condition_id = String(get(condition, "id", ""))
            isempty(condition_id) && continue
            push!(condition_ids, condition_id)

            resolved_id = resolve_condition_to_invariant_id(condition)
            @test !isnothing(resolved_id)
            @test resolved_id in invariant_ids
            @test resolved_id in supported_ids
        end

        @test Set(condition_ids) == Set(["labor_state_impossible", "participation_state_impossible", "debt_explosion"])
    end

    @testset "Checkpoint resume/replay invariants" begin
        runtime = build_checkpoint_runtime()
        checkpoint_path = default_runtime_checkpoint_path()
        @test isfile(checkpoint_path)

        history_a, _economy_a = run_simulation_with_economy(
            runtime.params,
            3;
            init_mode = :checkpoint,
            checkpoint_path = checkpoint_path,
            warmup_months = 0,
            runtime.step_kwargs...,
        )

        history_b, _economy_b = run_simulation_with_economy(
            runtime.params,
            3;
            init_mode = :checkpoint,
            checkpoint_path = checkpoint_path,
            warmup_months = 0,
            runtime.step_kwargs...,
        )

        history_warmup, _economy_warmup = run_simulation_with_economy(
            runtime.params,
            3;
            init_mode = :checkpoint,
            checkpoint_path = checkpoint_path,
            warmup_months = 120,
            runtime.step_kwargs...,
        )

        ok_det, det_msg = test_checkpoint_replay_deterministic(history_a, history_b)
        @test ok_det

        if !ok_det
            @info "Checkpoint deterministic replay mismatch" det_msg
        end

        ok_warmup, warmup_msg = test_checkpoint_warmup_ignored(history_a, history_warmup)
        @test ok_warmup

        if !ok_warmup
            @info "Checkpoint warmup-ignored mismatch" warmup_msg
        end
    end
end
