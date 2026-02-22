# Phase 6 Slice Plan: Credit Demand-Supply Depth

Date: 2026-02-22  
Backlog ID: `sgap.credit_demand_supply_depth`  
Source backlog: `docs/realism_scorecard/STRUCTURE_GAP_BACKLOG.md`  
Status: Draft (bounded implementation slice)

## Goal

Implement one bounded structure slice that increases credit-stock depth toward anchor feasibility without triggering known cross-domain regressions in debt, labor, or housing.

## Why This Slice Now

This backlog item is ranked #2 and is dependency-ordered after fiscal-labor stabilization.

Phase 5 Gap 3 evidence shows bounded demand-only and supply-only probes cannot close the credit anchor:

- Year-40 `anchor.credit.bank_loans_stock` closure: `0/5` seeds in all scenarios.
- Best bounded demand-side uplift: `+0.588%`.
- Best bounded supply-side uplift: `+4.179%`.
- Creation/destruction coupling remains tight (`loans_created` offset by `loan_destruction`) before anchor-scale stock can accumulate.

## Bounded Scope

In scope (single slice):

1. Introduce segmented borrower-purpose channel state for credit accounting (`working_capital`, `investment`, `household_other`).
2. Add channel-specific amortization controls so stock accumulation is not fully constrained by one global destruction dynamic.
3. Add explicit registry/invariant/directionality coverage for segmented demand and supply paths.

Out of scope for this slice:

1. Broad fiscal transfer redesign (`sgap.fiscal_labor_stock_flow_coupling`).
2. Firm-entry composition redesign (`sgap.firm_population_composition_churn`).
3. Price-output nominal-demand anchor redesign (`sgap.price_output_transmission`).

## Proposed Mechanism

Add segmented credit state and flow bookkeeping across approval and repayment paths:

1. Demand segmentation:
- Maintain separate request and approval surfaces by purpose (working capital vs investment vs household-other).
2. Supply segmentation:
- Expose capacity/risk envelopes by channel instead of one pooled scalar gate.
3. Destruction segmentation:
- Apply amortization/writeoff response coefficients by channel to decouple stock persistence from a single repayment profile.

Design intent:

- Permit larger gross creation in channels that historically support deeper balance-sheet credit.
- Prevent immediate offset through uniform destruction dynamics.
- Preserve accounting identities by reconciling segmented stocks to existing aggregate bank loan stock metrics.

## Registry Touch List (Explicit)

This slice must touch all six registries.

### Parameters (`docs/registry/data/parameters.yaml`)

Planned new rows:

- `param.credit.segmented_channels.enabled`
- `param.credit.segmented_channels.working_capital_capacity_share`
- `param.credit.segmented_channels.investment_capacity_share`
- `param.credit.segmented_channels.household_other_capacity_share`
- `param.credit.segmented_channels.working_capital_amortization_multiplier`
- `param.credit.segmented_channels.investment_amortization_multiplier`
- `param.credit.segmented_channels.household_other_amortization_multiplier`
- `param.credit.segmented_channels.channel_risk_smoothing_months`

Planned touched existing rows:

- `param.credit.max_loan_to_value`
- `param.credit.max_single_loan`
- `param.credit.reserve_ratio`
- `param.credit.capital_requirement`
- `param.investment.internal_finance_rate`

### Rules (`docs/registry/data/rules.yaml`)

Planned new rows:

- `rule.credit.segmented_channel_allocation`
- `rule.credit.segmented_amortization_dynamics`

Planned touched existing rows:

- `rule.credit.working_capital_underwriting`
- `rule.credit.loan_repayment_and_writeoff`
- `rule.investment.external_finance_demand`

### Entities (`docs/registry/data/entities.yaml`)

Planned touched existing rows (no new top-level entity class):

- `entity.banking.commercial_bank`
- `entity.firm.producer_firm`
- `entity.household.worker_household`

### Flows (`docs/registry/data/flows.yaml`)

Planned new rows:

- `flow.bank_to_firm.working_capital_loan_segmented`
- `flow.bank_to_firm.investment_loan_segmented`
- `flow.bank_to_household.other_loan_segmented`
- `flow.firm_to_bank.loan_repayment_segmented`

Planned touched existing rows:

- `flow.bank_to_firm.loan_disbursement`
- `flow.firm_to_bank.loan_repayment`

### Invariants (`docs/registry/data/invariants.yaml`)

Pre-declared invariant additions:

- `inv.credit.segmented_stock_reconciliation`
- `inv.credit.segmented_capacity_share_bounds`
- `inv.credit.segmented_amortization_nonnegative`

### Evidence (`docs/registry/data/evidence.yaml`)

Planned new evidence rows:

- `ev.credit.2026.segmented_channel_under_scaling_diagnosis`
- `ev.credit.2026.creation_destruction_coupling_assumption`

## Pre-Declared Directionality Additions

Add to sensitivity harness and directionality tests:

1. `credit.segment_wc_capacity_share_wc_stock`
- Rule: `rule.credit.segmented_channel_allocation`
- Parameter: `param.credit.segmented_channels.working_capital_capacity_share`
- Runtime path: `credit.segmented_channels.working_capital_capacity_share`
- Metric field: `:working_capital_loan_stock`
- Expected direction: `positive`

2. `credit.segment_investment_capacity_share_investment_stock`
- Rule: `rule.credit.segmented_channel_allocation`
- Parameter: `param.credit.segmented_channels.investment_capacity_share`
- Runtime path: `credit.segmented_channels.investment_capacity_share`
- Metric field: `:investment_loan_stock`
- Expected direction: `positive`

3. `credit.segment_investment_amortization_multiplier_investment_stock`
- Rule: `rule.credit.segmented_amortization_dynamics`
- Parameter: `param.credit.segmented_channels.investment_amortization_multiplier`
- Runtime path: `credit.segmented_channels.investment_amortization_multiplier`
- Metric field: `:investment_loan_stock`
- Expected direction: `negative`

## Implementation Steps (Single Logical Slice)

1. Add segmented-credit parameter block and runtime defaults.
2. Extend credit request/approval pipeline with per-purpose channel allocation.
3. Extend repayment/writeoff pipeline with channel-specific amortization multipliers.
4. Reconcile segmented stocks to aggregate loan stock metrics.
5. Register parameter/rule/entity/flow/evidence rows.
6. Add invariant and directionality cases for segmented channels.
7. Re-run anchor + registry validation gates.

## Acceptance Criteria For This Slice

1. Segmented credit stocks reconcile exactly to aggregate bank-loan stock metrics each month.
2. New invariant additions pass under strict registry invariant checks.
3. New directionality additions are stable across fixed seeds.
4. Calibration-tier retained run does not increase hard-fail seed count versus baseline.
5. At least one of the segmented loan-stock metrics shows sustained post-warmup uplift without worsening both debt/GDP and participation means simultaneously.
6. Strict anchor artifacts are refreshed in `docs/realism_scorecard/artifacts/anchor_gate/*` for comparability.

## Planned Validation Set For Slice Execution

1. `julia --project=. scripts/realism_scorecard/fetch_historical_series.jl --strict`
2. `julia --project=. scripts/realism_scorecard/build_scorecard_snapshot.jl --strict`
3. `julia --project=. scripts/realism_scorecard/evaluate_anchor_gate.jl --strict`
4. `julia --project=. test/test_registry_sync.jl`
5. `julia --project=. test/test_registry_schema.jl`
6. `julia --project=. test/test_registry_invariants.jl`
7. `julia --project=. test/test_registry_directionality.jl`
8. `julia --project=. test/test_runtime_parameters.jl`
9. `julia --project=. test/test_baseline_regression.jl`
10. `CHECK=1 julia --project=. scripts/generate_parameter_reference.jl`
11. `CHECK=1 julia --project=. scripts/registry/generate_registry_docs.jl`
12. `scripts/ci/check_generated_docs.sh`
