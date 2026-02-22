# Phase 6 Slice Plan: Firm Population Composition And Churn

Date: 2026-02-22  
Backlog ID: `sgap.firm_population_composition_churn`  
Source backlog: `docs/realism_scorecard/STRUCTURE_GAP_BACKLOG.md`  
Status: Draft (bounded implementation slice)

## Goal

Implement one bounded structure slice that raises establishment-count scale while avoiding known regressions in labor, debt, housing, and credit.

## Why This Slice Now

This backlog item is ranked #3 and is dependency-ordered after fiscal-labor stabilization and credit-depth segmentation.

Phase 5 Gap 4 evidence shows bounded scalar and cohort probes cannot close firm-count scale:

- Year-40 `anchor.firm.establishment_count_proxy` closure: `0/5` seeds in all scenarios.
- Mean Year-40 active firms under probes: `289.817..444.900` versus anchor band `13000..15500`.
- Full-horizon net monthly firm change remains negative in all scenarios: `-0.373..-0.546`.

## Bounded Scope

In scope (single slice):

1. Add composition-aware entry viability surfaces by firm cohort/sector class instead of one global scalar entry path.
2. Add differentiated exit-pressure states by cohort class to avoid uniform churn responses.
3. Add registry/invariant/directionality coverage for composition-aware firm dynamics.

Out of scope for this slice:

1. Fiscal-labor stabilizer redesign (`sgap.fiscal_labor_stock_flow_coupling`).
2. Credit depth segmentation redesign (`sgap.credit_demand_supply_depth`).
3. Price-output nominal-demand anchoring redesign (`sgap.price_output_transmission`).

## Proposed Mechanism

Add a cohort-composition state layer into firm entry/exit dynamics:

1. Entry composition:
- Split candidate entry pools into bounded cohort classes (for example: micro-startup, incumbent expansion, sector replacement).
- Allocate entry attempts by class with class-specific viability envelopes.

2. Exit composition:
- Track exit pressure by class (debt stress, persistent low-demand stress, chronic micro fragility).
- Apply class-specific survival modifiers before final exit decision.

3. Composition reconciliation:
- Reconcile class-level firm counts to the aggregate active-firm metric each month.
- Preserve accounting consistency with employment and credit exposure rollups.

Design intent:

- Permit scale lift through targeted cohorts where global scalar knobs failed.
- Avoid forcing broad churn swings that mechanically push labor/debt/housing into regression windows.
- Keep monthly stock-flow accounting explicit for later guardrail testing.

## Registry Touch List (Explicit)

This slice must touch all six registries.

### Parameters (`docs/registry/data/parameters.yaml`)

Planned new rows:

- `param.firm_composition.entry_micro_startup_share`
- `param.firm_composition.entry_incumbent_expansion_share`
- `param.firm_composition.entry_sector_replacement_share`
- `param.firm_composition.micro_startup_viability_threshold`
- `param.firm_composition.incumbent_expansion_viability_threshold`
- `param.firm_composition.sector_replacement_viability_threshold`
- `param.firm_composition.exit_debt_stress_multiplier`
- `param.firm_composition.exit_low_demand_multiplier`
- `param.firm_composition.exit_micro_fragility_multiplier`

Planned touched existing rows:

- `param.firm.entry_rate`
- `param.firm.exit_base_rate`
- `param.firm.exit_loss_months`

### Rules (`docs/registry/data/rules.yaml`)

Planned new rows:

- `rule.firm.composition_aware_entry_allocation`
- `rule.firm.composition_aware_exit_pressure`

Planned touched existing rows:

- `rule.firm.entry`
- `rule.firm.exit`
- `rule.firm.bankruptcy_resolution`

### Entities (`docs/registry/data/entities.yaml`)

Planned touched existing rows (no new top-level entity class):

- `entity.firm.producer_firm`
- `entity.market.labor_market`
- `entity.banking.commercial_bank`

### Flows (`docs/registry/data/flows.yaml`)

Planned new rows:

- `flow.firm_population.cohort_entry`
- `flow.firm_population.cohort_exit`
- `flow.firm_population.cohort_survival`

Planned touched existing rows:

- `flow.firm_population.entry`
- `flow.firm_population.exit`
- `flow.firm_to_household.wage_payment`

### Invariants (`docs/registry/data/invariants.yaml`)

Pre-declared invariant additions:

- `inv.firm.composition_count_reconciliation`
- `inv.firm.composition_share_bounds`
- `inv.firm.composition_nonnegative_counts`

### Evidence (`docs/registry/data/evidence.yaml`)

Planned new evidence rows:

- `ev.firm.2026.composition_churn_under_scaling_diagnosis`
- `ev.firm.2026.scalar_churn_limit_assumption`

## Pre-Declared Directionality Additions

Add to sensitivity harness and directionality tests:

1. `firm.entry_micro_startup_share_active_firms`
- Rule: `rule.firm.composition_aware_entry_allocation`
- Parameter: `param.firm_composition.entry_micro_startup_share`
- Runtime path: `firm_composition.entry_micro_startup_share`
- Metric field: `:active_firm_count`
- Expected direction: `positive`

2. `firm.exit_debt_stress_multiplier_active_firms`
- Rule: `rule.firm.composition_aware_exit_pressure`
- Parameter: `param.firm_composition.exit_debt_stress_multiplier`
- Runtime path: `firm_composition.exit_debt_stress_multiplier`
- Metric field: `:active_firm_count`
- Expected direction: `negative`

3. `firm.entry_incumbent_expansion_share_private_employment`
- Rule: `rule.firm.composition_aware_entry_allocation`
- Parameter: `param.firm_composition.entry_incumbent_expansion_share`
- Runtime path: `firm_composition.entry_incumbent_expansion_share`
- Metric field: `:private_employment`
- Expected direction: `positive`

## Implementation Steps (Single Logical Slice)

1. Add firm-composition parameter block and runtime defaults.
2. Extend entry pipeline with cohort-class allocation and viability checks.
3. Extend exit pipeline with cohort-class pressure and survival modifiers.
4. Reconcile cohort counts to aggregate firm-count and linked employment/credit metrics.
5. Register parameter/rule/entity/flow/evidence rows.
6. Add invariant and directionality cases for composition-aware dynamics.
7. Re-run anchor + registry validation gates.

## Acceptance Criteria For This Slice

1. Cohort-level firm counts reconcile exactly to aggregate active-firm count each month.
2. New invariant additions pass under strict registry invariant checks.
3. New directionality additions are stable across fixed seeds.
4. Calibration-tier retained run does not increase hard-fail seed count versus baseline.
5. Full-horizon net monthly firm change is non-negative in at least one bounded retained candidate without simultaneous worsening of both debt/GDP and participation means.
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
