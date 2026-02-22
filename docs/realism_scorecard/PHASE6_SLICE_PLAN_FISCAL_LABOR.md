# Phase 6 Slice Plan: Fiscal-Labor Stock-Flow Coupling

Date: 2026-02-22  
Backlog ID: `sgap.fiscal_labor_stock_flow_coupling`  
Source backlog: `docs/realism_scorecard/STRUCTURE_GAP_BACKLOG.md`  
Status: Draft (bounded implementation slice)

## Goal

Implement one bounded structure slice that reduces all-seed hard-fail pressure from:

- `participation_state_impossible`
- `debt_explosion`

without regressing invariant or directionality gates.

## Why This Slice First

This backlog item is ranked #1 and directly couples all unresolved P0 anchor misses:

- `anchor.fiscal.debt_to_gdp`
- `anchor.labor.unemployment_u3`
- `anchor.labor.participation`

Phase 2 bounded parameter/rule tuning improved individual metrics but repeatedly produced cross-domain regressions, indicating missing fiscal-labor coupling structure rather than a pure scalar-parameter miss.

## Bounded Scope

In scope (single slice):

1. Add an explicit automatic stabilizer channel that is jointly responsive to labor slack and debt pressure.
2. Route channel effects through existing government transfer/UI pipelines (no broad model rewrite).
3. Add registry/invariant/directionality coverage for the new mechanism.

Out of scope for this slice:

1. Underemployment state expansion (`sgap.labor_underemployment_representation`).
2. Credit architecture changes (`sgap.credit_demand_supply_depth`).
3. Firm-composition or price/output transmission redesign.

## Proposed Mechanism

Add a two-factor stabilizer multiplier in fiscal flow allocation:

1. `slack_response`: raises transfer/UI intensity when U3 is above a target band.
2. `debt_brake`: tapers that uplift when debt/GDP is above a debt guardrail band.

Design intent:

- In downturn slack, support household cashflow enough to avoid deep participation collapse.
- Under sustained debt stress, limit runaway fiscal expansion and soften `debt_explosion` frequency.
- Preserve existing flow ordering and accounting identities by scaling existing flows, not creating untracked spending channels.

## Registry Touch List (Explicit)

This slice must touch all six registries.

### Parameters (`docs/registry/data/parameters.yaml`)

Planned new rows:

- `param.fiscal_labor_stabilizer.enabled`
- `param.fiscal_labor_stabilizer.u3_target`
- `param.fiscal_labor_stabilizer.u3_response_gain`
- `param.fiscal_labor_stabilizer.debt_brake_start`
- `param.fiscal_labor_stabilizer.debt_brake_full`
- `param.fiscal_labor_stabilizer.max_transfer_uplift`
- `param.fiscal_labor_stabilizer.smoothing_months`

Planned touched existing rows:

- `param.stimulus.ui_replacement_rate`
- `param.stimulus.ui_weeks`
- `param.stimulus.stimulus_safety_net_share`
- `param.transfer.snap_max_benefit`
- `param.transfer.eitc_max_benefit_rate`

### Rules (`docs/registry/data/rules.yaml`)

Planned new row:

- `rule.fiscal.labor_slack_debt_brake_stabilizer`

Planned touched existing rows:

- `rule.fiscal.government_flow_allocation`
- `rule.fiscal.ui_automatic_stabilizer`
- `rule.labor.participation_transitions`
- `rule.backbone.stabilizer_accounting_phase`

### Entities (`docs/registry/data/entities.yaml`)

Planned touched existing rows (no new entity classes in this slice):

- `entity.government.fiscal_authority`
- `entity.household.worker_household`

### Flows (`docs/registry/data/flows.yaml`)

Planned touched existing rows (reuse existing pipes):

- `flow.government_to_household.transfer`
- `flow.government_to_household.ui_benefit`
- `flow.government_to_household.transfer_program`

Optional row (only if reconciliation clarity requires explicit channel split):

- `flow.government_to_household.stabilizer_transfer_topup`

### Invariants (`docs/registry/data/invariants.yaml`)

Pre-declared invariant additions:

- `inv.fiscal.stock_flow.stabilizer_transfer_reconciliation`
- `inv.fiscal.stock_flow.stabilizer_multiplier_bounds`

### Evidence (`docs/registry/data/evidence.yaml`)

Planned new assumption/evidence rows:

- `ev.fiscal.2026.auto_stabilizer_response_envelope`
- `ev.fiscal.2026.debt_brake_guardrail_assumption`

## Pre-Declared Directionality Additions

Add to sensitivity harness (`scripts/registry/run_sensitivity_smoke.jl`) and directionality tests (`test/test_registry_directionality.jl`):

1. `fiscal.stabilizer_u3_response_gain_transfers`
- Rule: `rule.fiscal.labor_slack_debt_brake_stabilizer`
- Parameter: `param.fiscal_labor_stabilizer.u3_response_gain`
- Runtime path: `fiscal_labor_stabilizer.u3_response_gain`
- Metric field: `:govt_flow_transfers`
- Expected direction: `positive`

2. `fiscal.stabilizer_debt_brake_start_transfers`
- Rule: `rule.fiscal.labor_slack_debt_brake_stabilizer`
- Parameter: `param.fiscal_labor_stabilizer.debt_brake_start`
- Runtime path: `fiscal_labor_stabilizer.debt_brake_start`
- Metric field: `:govt_flow_transfers`
- Expected direction: `positive`
- Rationale: later brake onset allows higher transfer flow before tapering.

3. `labor.stabilizer_u3_response_gain_participation`
- Rule: `rule.labor.participation_transitions`
- Parameter: `param.fiscal_labor_stabilizer.u3_response_gain`
- Runtime path: `fiscal_labor_stabilizer.u3_response_gain`
- Metric field: `:labor_force_participation`
- Expected direction: `positive`

## Implementation Steps (Single Logical Slice)

1. Add new parameter struct block + defaults in runtime parameter types.
2. Implement multiplier function in fiscal/stabilizer phase with strict bounds and smoothing.
3. Thread multiplier into existing transfer/UI allocation paths.
4. Register parameter/rule/entity/flow/evidence rows.
5. Add new invariants and directionality cases.
6. Re-run anchor + registry validation gates.

## Acceptance Criteria For This Slice

1. New mechanism is invariant-safe (`test/test_registry_invariants.jl` remains green).
2. New directionality cases are stable across fixed seeds (`test/test_registry_directionality.jl` remains green).
3. No hard-fail count increase versus retained baseline on calibration tier.
4. Either:
- `anchor.labor.participation` mean improves without worsening debt/GDP mean, or
- `anchor.fiscal.debt_to_gdp` mean improves without worsening participation mean.
5. `docs/realism_scorecard/artifacts/anchor_gate/*` refreshed after retained config run.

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
