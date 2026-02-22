# Phase 6 Slice Plan: Price-Output Transmission Stabilization

Date: 2026-02-22  
Backlog ID: `sgap.price_output_transmission`  
Source backlog: `docs/realism_scorecard/STRUCTURE_GAP_BACKLOG.md`  
Status: Draft (bounded implementation slice)

## Goal

Implement one bounded structure slice that stabilizes inflation and output transmission under calibration-tier seeds without introducing persistent deflation-slump or nominal-overshoot regimes.

## Why This Slice Now

This backlog item is ranked #4 and is dependency-ordered after fiscal-labor, credit-depth, and firm-composition slices.

Phase 5 Gap 5 evidence shows bounded pricing-only and demand/output-only probes cannot close anchors jointly:

- Year-40 joint closure across inflation + nominal GDP + real GDP: `0/5` seeds in every scenario.
- Instability envelope persists in all bounded scenarios:
  - Deflation-slump share: `0.114..0.429`
  - Nominal-overshoot share: `0.235..0.379`
- Best bounded inflation uplift vs baseline: `+0.844` pp.
- Best bounded real-GDP uplift vs baseline: `+11.989%`.

## Bounded Scope

In scope (single slice):

1. Add an explicit nominal-demand anchor surface that coordinates pricing pressure and output adjustment around a bounded nominal stabilization target.
2. Add bounded damping logic across markup/inventory pressure so demand lifts do not immediately transition into overshoot windows.
3. Add registry/invariant/directionality coverage for the new price-output anchor logic.

Out of scope for this slice:

1. Fiscal-labor stabilizer redesign (`sgap.fiscal_labor_stock_flow_coupling`).
2. Credit segmentation redesign (`sgap.credit_demand_supply_depth`).
3. Firm-composition churn redesign (`sgap.firm_population_composition_churn`).

## Proposed Mechanism

Add a nominal-demand anchoring controller in the goods-market pricing/output path:

1. Nominal-gap response:
- Compute a bounded nominal-demand gap signal from current nominal spending and a smoothed target path.
- Use that signal to modulate pricing pressure and production adjustment jointly.

2. Overshoot brake:
- If inflation or nominal-demand pressure enters overshoot risk bands, taper markup acceleration and production push strength.

3. Deflation guard:
- If inflation and real activity simultaneously enter deflation-slump bands, relax downward-price pressure and support bounded output response.

Design intent:

- Avoid the current regime split where bounded probes remain trapped in deflation or jump into overshoot before joint anchor feasibility.
- Preserve existing accounting order while adding one explicit stabilization surface for nominal dynamics.
- Keep control bounded and interpretable for directionality testing.

## Registry Touch List (Explicit)

This slice must touch all six registries.

### Parameters (`docs/registry/data/parameters.yaml`)

Planned new rows:

- `param.price_output_anchor.enabled`
- `param.price_output_anchor.nominal_gap_response_gain`
- `param.price_output_anchor.inflation_overshoot_brake_start`
- `param.price_output_anchor.inflation_overshoot_brake_full`
- `param.price_output_anchor.deflation_guard_start`
- `param.price_output_anchor.max_markup_adjustment`
- `param.price_output_anchor.max_output_adjustment`
- `param.price_output_anchor.smoothing_months`

Planned touched existing rows:

- `param.pricing.target_markup`
- `param.pricing.price_adjustment_speed_up`
- `param.pricing.price_adjustment_speed_down`
- `param.market.demand_price_elasticity`
- `param.inventory.target_inventory_ratio`

### Rules (`docs/registry/data/rules.yaml`)

Planned new rows:

- `rule.price_output.nominal_demand_anchor`
- `rule.price_output.overshoot_brake_and_deflation_guard`

Planned touched existing rows:

- `rule.market.goods_clearing`
- `rule.pricing.markup_adjustment`
- `rule.inventory.production_adjustment`
- `rule.investment.capacity_update`

### Entities (`docs/registry/data/entities.yaml`)

Planned touched existing rows (no new top-level entity class):

- `entity.market.goods_market`
- `entity.firm.producer_firm`
- `entity.household.worker_household`

### Flows (`docs/registry/data/flows.yaml`)

Planned new rows:

- `flow.market.nominal_anchor_price_adjustment`
- `flow.market.nominal_anchor_output_adjustment`

Planned touched existing rows:

- `flow.household_to_firm.consumption_spending`
- `flow.firm_to_market.goods_supply`
- `flow.firm_to_inventory.inventory_restock`

### Invariants (`docs/registry/data/invariants.yaml`)

Pre-declared invariant additions:

- `inv.price_output.anchor_multiplier_bounds`
- `inv.price_output.anchor_nonnegative_prices`
- `inv.price_output.anchor_nominal_gap_signal_finite`

### Evidence (`docs/registry/data/evidence.yaml`)

Planned new evidence rows:

- `ev.price_output.2026.deflation_instability_envelope_diagnosis`
- `ev.price_output.2026.nominal_anchor_response_assumption`

## Pre-Declared Directionality Additions

Add to sensitivity harness and directionality tests:

1. `price_output.nominal_gap_response_gain_inflation`
- Rule: `rule.price_output.nominal_demand_anchor`
- Parameter: `param.price_output_anchor.nominal_gap_response_gain`
- Runtime path: `price_output_anchor.nominal_gap_response_gain`
- Metric field: `:inflation_yoy_pct`
- Expected direction: `positive`

2. `price_output.inflation_overshoot_brake_start_overshoot_share`
- Rule: `rule.price_output.overshoot_brake_and_deflation_guard`
- Parameter: `param.price_output_anchor.inflation_overshoot_brake_start`
- Runtime path: `price_output_anchor.inflation_overshoot_brake_start`
- Metric field: `:nominal_overshoot_month_share`
- Expected direction: `positive`

3. `price_output.max_output_adjustment_real_gdp`
- Rule: `rule.price_output.nominal_demand_anchor`
- Parameter: `param.price_output_anchor.max_output_adjustment`
- Runtime path: `price_output_anchor.max_output_adjustment`
- Metric field: `:real_gdp_proxy`
- Expected direction: `positive`

## Implementation Steps (Single Logical Slice)

1. Add price-output anchor parameter block and runtime defaults.
2. Add nominal-gap signal computation with bounded smoothing.
3. Thread anchor multipliers into pricing/production adjustment stages.
4. Add overshoot-brake and deflation-guard damping logic in the same phase ordering.
5. Register parameter/rule/entity/flow/evidence rows.
6. Add invariant and directionality cases for the anchor mechanism.
7. Re-run anchor + registry validation gates.

## Acceptance Criteria For This Slice

1. New anchor multipliers remain bounded and finite under all calibration-tier seeds.
2. New invariant additions pass under strict registry invariant checks.
3. New directionality additions are stable across fixed seeds.
4. Calibration-tier retained run does not increase hard-fail seed count versus baseline.
5. Deflation-slump month share and nominal-overshoot month share are not both worse than baseline in retained candidate runs.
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
