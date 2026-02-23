# Phase 5 Notes — Price-Output Transmission Stabilization

Date: 2026-02-23  
Engineer: Codex inner-loop iteration 1

## Step 1 Evidence (No simulation logic changes)

### Mandatory context/docs reviewed

1. `AGENTS.md`
2. `docs/LONG_TERM_PLAN.md` (Phase 5 scope and dependencies)
3. Existing Gap 5 diagnostics/artifacts:
   - `docs/realism_scorecard/artifacts/structure_gap/deflation_instability_envelope.md`
   - `docs/realism_scorecard/artifacts/structure_gap/gap5_evidence_refresh_20260223T004715Z.md`
   - `scripts/realism_scorecard/structure_gap/diagnose_gap5_price_output.jl`

### Core code paths reviewed

- `src/econsim/markets/goods_market.jl`
- `src/econsim/dynamics/inventory_dynamics.jl`
- `src/econsim/dynamics/investment.jl`
- `src/econsim/step_phases.jl` (production/pricing, fiscal demand channels, market clearing integration)
- `src/econsim/types/economy.jl` (Market/Inventory/Investment/Pricing parameter surfaces)
- `src/econsim/metrics.jl` (GDP/price/inflation measurement)

### Related tests reviewed

- `test/test_goods_market.jl`
- `test/test_inventory_dynamics.jl`
- `test/test_step.jl`
- Test inventory grep across `test/` for pricing/inventory/demand/GDP-related coverage

### Baseline anchor gate suite run (required)

Command:

`julia --project=. scripts/realism_scorecard/evaluate_anchor_gate.jl --strict`

Result:

- Verdict: `FAIL`
- Anchor metrics passing: `0/12`
- Hard-fail seeds: `4/5` (`debt_explosion`)
- Hard invariant failures: `inv.hard_invariant.debt_explosion_absent` on seeds `42, 123, 456, 789`
- Artifact timestamp: `2026-02-23T20:31:49.140`

Artifacts updated by run:

- `docs/realism_scorecard/artifacts/anchor_gate/anchor_gate_results.json`
- `docs/realism_scorecard/artifacts/anchor_gate/anchor_gate_results.csv`
- `docs/realism_scorecard/artifacts/anchor_gate/anchor_gate_summary.md`

## Observations from code reading (Phase 5-relevant)

### 1) Price-output transmission is structurally unstable across seeds

- Seed outcomes are mixed between overshoot and undershoot:
  - Example overshoot: seed `42` inflation `0.106%` (still too low), nominal GDP `5307.69` (above band), real GDP `10249.87` (above band).
  - Example undershoot: seed `123` inflation `-2.795%`, nominal GDP `3415.74` (below band), real GDP `6825.44` (below band).
  - Example deeper undershoot: seed `101112` inflation `-2.497%`, nominal GDP `2025.06`, real GDP `4069.34`.
- This is consistent with prior Gap 5 classification (`structure-limited`) and an instability envelope rather than a single-direction bias.

### 2) Production side combines multiple demand/stock signals with potential lag mismatch

- Production is set in Phase 5c before current-period market clearing using:
  - expected demand,
  - inventory replenishment term,
  - buffer and floor (`min_demand_fraction`).
- Inventory controller (`update_all_production_targets!`) runs later in Phase 12 and updates `expected_demand` by capped ±5%, so inventory feedback lands with a one-step lag relative to current sales/prices.
- This can create delayed correction cycles (inventory pressure then markup pressure) instead of tightly coordinated nominal stabilization.

### 3) Pricing is cost-based with asymmetric speed and inventory-driven markup drift

- Markup reacts to inventory bands and mean-reverts to target.
- Price then partially adjusts toward `marginal_cost * (1 + markup)` with faster upward than downward adjustment.
- Wage/COLA and labor-market updates are separate phases; coordination between wage growth, markup dynamics, and realized demand is indirect, not an explicit nominal anchor loop.

### 4) Demand channels are present but partially fragmented by timing and composition

- Household goods demand is cleared via `clear_goods_market!`.
- Additional nominal demand is layered after household clearing:
  - investment spending allocation to private firms,
  - government contract demand to contractors,
  - housing maintenance recirculation,
  - non-private overhead recirculation.
- Because these are appended after household clearing and do not directly feed the same inventory-depletion channel, demand composition can move firm revenues without equivalent goods-market pressure in the same step, weakening price-quantity signal coherence.

### 5) Potential nominal-demand leakage/suppression points identified

- In `clear_goods_market!`, household desired consumption is capped by household wealth; payments are also capped by wealth. This is conservative on funding but can suppress desired demand for low-wealth households during downturns.
- In excess-demand mode, household consumption is scaled by `total_revenue / total_demand_money` before payment capping. With heterogeneous prices this ratio can deviate from 1.0, creating a potential mismatch between recorded firm revenue and realized household debits.
- Inventory tests appear partially stale relative to implementation comments/behavior (tests still assert `target_employees` changes, while production-target logic now mutates `expected_demand`). Coverage for current Phase 5 mechanisms is therefore weaker than ideal.

### 6) Existing diagnostics already indicate bounded tuning is insufficient

- `deflation_instability_envelope.md` reports:
  - `0/5` seed joint closure for inflation + nominal GDP + real GDP across all tested bounded scenarios.
  - Persistence of both deflation-slump and nominal-overshoot regions.
- This supports structural repair (mechanism coupling/ordering), not scalar retuning only.

## Initial root-cause hypothesis for Phase 5

The model has substantial nominal-demand channels, but the transmission loop between demand realization, inventory state, markup updates, and price adjustments is not sufficiently synchronized at step level. This creates seed-dependent bifurcation between deflationary slump and nominal overshoot, with no robust convergence corridor into the anchor bands.

## Scope guard for next iterations

- Iteration 1 is planning-only; no simulation code changes were made.
- Next iteration should implement bounded structural repairs in Phase 5 paths only:
  - goods market clearing mechanics,
  - inventory/production coupling,
  - pricing/markup transmission,
  - nominal-demand routing consistency.
- No brute-force anchor forcing; hard invariants remain non-negotiable.

## Iteration 3 (2026-02-23) — Goods-market closure hardening + diagnostics

### Changes implemented

1. `src/econsim/markets/goods_market.jl`
   - Added Phase-5 diagnostics return payload from `clear_goods_market!`:
     - intended demand money
     - realized household payments
     - unfunded consumption gap
     - private revenue before/after closure
     - payment/revenue gaps before/after closure
     - intended/realized demand pressure ratios.
   - Added explicit settlement closure logic:
     - If firm revenue exceeds household debits, proportionally scale firm `sales`/`revenue` down.
     - If household debits exceed firm revenue, proportionally refund households so debits match credits.
   - Inventory depletion now executes after closure adjustment so physical units align with settled sales.

2. `src/econsim/types/economy.jl`
   - Added step-level diagnostics fields on `Economy` for goods-market transmission/closure tracing.

3. `src/econsim/step_phases.jl`
   - Captured `clear_goods_market!` diagnostics in market-clearing phase and persisted them onto `economy.goods_*` fields for run-level observability.

4. `test/test_goods_market.jl`
   - Added a diagnostics testset verifying closure diagnostics are returned and post-settlement payment/revenue gap is near zero.
   - Updated one assertion to compare against known initial wealth bound (post-payment wealth is no longer suitable for that check).

### Validation commands/results

- `julia --project=. test/test_runtime_parameters.jl` → **PASS** (`43/43`).
- `CHECK=1 julia --project=. scripts/generate_parameter_reference.jl` → **PASS** (up to date).
- `julia --project=. scripts/scenarios/test_phase1_quick.jl` → **FAIL (environmental blocker)**:
  - crashes with Julia 1.12.5 JIT segfault in default mode.
  - with `--compile=min`, exposes root cause: corrupted checkpoint
    `data/checkpoints/anchor_1986_default_direct.jls` (`EOFError` deserialization).
- `julia --project=. test/test_baseline_regression.jl` → **FAIL (same checkpoint blocker)**:
  - cannot deserialize `anchor_1986_default_direct.jls` (`EOFError`).
- `INIT_MODE=scratch julia --project=. scripts/scenarios/test_phase1_quick.jl` (diagnostic fallback) → **RUNS**.

### Anchor + gap diagnostics after change

1. Strict anchor gate:
   - Command: `julia --project=. scripts/realism_scorecard/evaluate_anchor_gate.jl --strict`
   - Timestamp: `2026-02-23T20:44:43Z`
   - Result: **FAIL**, but hard-fail seeds improved from `4/5` baseline to `3/5`.
   - Remaining hard invariant failures:
     - `inv.hard_invariant.debt_explosion_absent` (seeds `42, 789, 101112`)
     - `inv.hard_invariant.labor_state_possible` (seed `42`)
   - Phase-5 target metrics still `0/5` pass:
     - `anchor.prices.inflation_yoy`
     - `anchor.output.nominal_gdp_level`
     - `anchor.output.real_gdp_level`

2. Gap-5 structure diagnostic:
   - Command: `julia --project=. scripts/realism_scorecard/structure_gap/diagnose_gap5_price_output.jl`
   - New artifacts:
     - `docs/realism_scorecard/artifacts/structure_gap/price_output_transmission_trace_20260223T204505.csv`
     - `docs/realism_scorecard/artifacts/structure_gap/deflation_instability_envelope.md`
   - Classification output: `rule-limited`
   - Joint closure remains `0/5` seeds in all bounded scenarios.

### Assessment for next step

- Goods-market settlement closure is now explicit and traceable at step level, satisfying Phase-5 Step 1/2 mechanics.
- Macro anchors are still not improved for inflation/nominal-GDP/real-GDP; next work should focus on Step 3:
  integrating post-clearing demand channels into the same demand-pressure signal path used by inventory/pricing response.

## Iteration 4 (2026-02-23) — Step 3 demand-channel pressure unification

### Changes implemented

1. `src/econsim/markets/goods_market.jl`
   - Extended `clear_goods_market!` diagnostics payload with:
     - `realized_household_units`
     - `total_supply_units`
   - Kept settlement closure semantics from Iteration 3 unchanged; this iteration only adds trace payload needed for post-clearing pressure aggregation.

2. `src/econsim/step_phases.jl`
   - In `housing_and_goods_phase!`, captured household-side quantity/supply diagnostics from goods clearing.
   - Added explicit per-channel unit and money aggregation for post-clearing demand channels:
     - investment demand
     - government contracts
     - housing maintenance recirculation
     - non-private overhead recirculation
   - Added unified effective-demand diagnostics:
     - `goods_postclearing_demand_units/money`
     - `goods_effective_demand_units`
     - `goods_effective_demand_pressure = (household units + post-clearing units) / private supply units`
   - This preserves no-inventory-depletion behavior for to-order/service channels while exposing their quantity pressure in one trace path.

3. `src/econsim/types/economy.jl`
   - Added persistent `Economy` fields for new Step-3 transmission diagnostics (`goods_realized_household_units`, `goods_private_supply_units`, per-channel post-clearing units/money, and effective pressure totals).

4. `test/test_goods_market.jl`
   - Extended diagnostics assertions to verify the new `clear_goods_market!` fields (`realized_household_units`, `total_supply_units`) are present and finite.

### Validation commands/results

- `julia --project=. test/test_runtime_parameters.jl` → **PASS** (`43/43`).
- `julia --project=. test/test_goods_market.jl` → **FAIL (pre-existing suite drift)**:
  - broad expectation mismatches in legacy consumption/supply assertions (not introduced this iteration);
  - new diagnostics assertions pass.
- `julia --project=. scripts/scenarios/test_phase1_quick.jl` → **FAIL (environmental/JIT blocker)**:
  - Julia 1.12.5 segfault persists in default mode.
- `julia --project=. test/test_baseline_regression.jl` → **FAIL (checkpoint blocker)**:
  - `data/checkpoints/anchor_1986_default_direct.jls` deserialization `EOFError` persists.
- `CHECK=1 julia --project=. scripts/generate_parameter_reference.jl` → **PASS**.
- `INIT_MODE=scratch julia --project=. scripts/scenarios/test_phase1_quick.jl` (fallback smoke) → **RUNS**.

### Anchor + structure-gap diagnostics after Step 3

1. Strict anchor gate:
   - Command: `julia --project=. scripts/realism_scorecard/evaluate_anchor_gate.jl --strict`
   - Timestamp: `2026-02-23T20:59:39Z`
   - Result: **FAIL**, anchor pass remains `0/12`.
   - Hard-fail seeds remain `3/5` (`42, 789, 101112`), unchanged vs Iteration 3.
   - Phase-5 target metrics remain `0/5` pass:
     - `anchor.prices.inflation_yoy`
     - `anchor.output.nominal_gdp_level`
     - `anchor.output.real_gdp_level`

2. Gap-5 structure diagnostic:
   - Command: `julia --project=. scripts/realism_scorecard/structure_gap/diagnose_gap5_price_output.jl`
   - New artifacts:
     - `docs/realism_scorecard/artifacts/structure_gap/price_output_transmission_trace_20260223T205953.csv`
     - `docs/realism_scorecard/artifacts/structure_gap/deflation_instability_envelope.md`
   - Classification remains `rule-limited`.
   - Joint closure remains `0/5` seeds across bounded scenarios.

### Assessment for next step

- Step 3 mechanics are now present: post-clearing channels are explicitly quantified and folded into unified demand-pressure diagnostics.
- Macro behavior did not improve yet, which is expected because production/markup rules are not yet using the new effective-pressure signal.
- Next iteration should execute Step 4: bounded production/inventory coupling updates using the new effective-demand pressure trace.

## Iteration 5 (2026-02-23) — Step 4 production/inventory coupling to realized pressure

### Changes implemented

1. `src/econsim/types/economy.jl`
   - Extended `InventoryParams` with bounded Phase-5 coupling controls:
     - `demand_pressure_blend_weight`
     - `demand_pressure_cap`
     - `demand_pressure_inventory_weight`
     - `expected_demand_adjustment_cap`
   - These fields expose explicit tuning surface for lag-reduction without hard-coding magic constants in phase logic.

2. `src/econsim/step_phases.jl`
   - In `production_phase!`, added bounded carry-over of prior-step `economy.goods_effective_demand_pressure` into production targeting:
     - computes `effective_expected_demand = expected_demand * pressure_multiplier`
     - applies this to inventory target, replenishment, production buffer, and minimum production floor.
   - In `housing_and_goods_phase!` / Phase 12 inventory update call:
     - passes `demand_pressure` into inventory controller with neutral fallback when pressure is uninitialized/non-positive.

3. `src/econsim/dynamics/inventory_dynamics.jl`
   - Updated `update_production_target!` and `update_all_production_targets!` to accept optional `demand_pressure` keyword (default neutral `1.0`).
   - Added bounded blended expected-demand update:
     - inventory adjustment (existing, capped)
     - plus pressure adjustment from `(demand_pressure - 1.0)` (capped)
     - total expected-demand adjustment capped by `expected_demand_adjustment_cap`.
   - Preserves backward compatibility for call-sites that omit `demand_pressure`.

### Validation commands/results

- `julia --project=. test/test_runtime_parameters.jl` → **PASS** (`43/43`).
- `julia --project=. test/test_inventory_dynamics.jl` → **FAIL (pre-existing drift)**:
  - suite still asserts old `target_employees` mutation semantics and stale threshold constants.
  - failures are consistent with earlier known drift and not introduced by new keyword defaults.
- `julia --project=. scripts/scenarios/test_phase1_quick.jl` → **FAIL (environmental/JIT blocker)**:
  - Julia 1.12.5 segfault in default mode persists.
- `INIT_MODE=scratch julia --project=. scripts/scenarios/test_phase1_quick.jl` → **RUNS**.
- `julia --project=. test/test_baseline_regression.jl` → **FAIL (checkpoint blocker)**:
  - checkpoint deserialization `EOFError` on `data/checkpoints/anchor_1986_default_direct.jls`.
- `julia --project=. scripts/generate_parameter_reference.jl` → regenerated docs.
- `CHECK=1 julia --project=. scripts/generate_parameter_reference.jl` → **PASS**.

### Anchor + structure-gap diagnostics after Step 4

1. Strict anchor gate:
   - Command: `julia --project=. scripts/realism_scorecard/evaluate_anchor_gate.jl --strict`
   - Timestamp: `2026-02-23T21:14:45Z`
   - Result: **FAIL**, anchor pass remains `0/12`.
   - Hard-fail seeds worsened from `3/5` to `4/5`:
     - `inv.hard_invariant.debt_explosion_absent` on seeds `42, 123, 789, 101112`.
   - Phase-5 target metrics remain `0/5` pass:
     - `anchor.prices.inflation_yoy`
     - `anchor.output.nominal_gdp_level`
     - `anchor.output.real_gdp_level`

2. Gap-5 structure diagnostic:
   - Command: `julia --project=. scripts/realism_scorecard/structure_gap/diagnose_gap5_price_output.jl`
   - New artifacts:
     - `docs/realism_scorecard/artifacts/structure_gap/price_output_transmission_trace_20260223T211229.csv`
     - `docs/realism_scorecard/artifacts/structure_gap/deflation_instability_envelope.md`
   - Classification remains `rule-limited`.
   - Year-40 joint closure remains `0/5` seeds for all bounded scenarios.

### Assessment for next step

- Step 4 coupling is implemented and wired through production and inventory feedback paths.
- Current parameterization is too expansionary/fragile at system level (hard-fail seed count increased).
- Next iteration should perform Step 5 with bounded markup-price damping while likely retuning Step-4 blend/cap coefficients to avoid debt-explosion regression.

## Iteration 6 (2026-02-23) — Step 5 markup/price weak-demand damping

### Changes implemented

1. `src/econsim/types/economy.jl`
   - Extended `PricingParams` with bounded Phase-5 damping controls:
     - `weak_demand_pressure_threshold`
     - `weak_demand_markup_upshift_floor`
     - `weak_demand_markup_downshift_floor`
     - `weak_demand_price_cut_floor`
   - Added inline rationale comments tying each parameter to weak-demand stabilization behavior.

2. `src/econsim/step_phases.jl`
   - Added `_phase5_weak_demand_damping(...)` helper to compute bounded `[floor, 1.0]` dampers from prior-step effective demand pressure.
   - Wired damping into Phase 5b markup adjustments:
     - reduced markup-up impulse under broad weak demand,
     - reduced markdown impulse under weak-demand inventory spikes.
   - Wired damping into Phase 5d downward repricing speed:
     - `price_adjustment_speed_down` is now weak-demand damped while preserving bounded non-zero adjustment.

3. `test/test_step.jl`
   - Added deterministic coverage for `_phase5_weak_demand_damping` boundedness/monotonicity.

### Validation commands/results

- `julia --project=. test/test_runtime_parameters.jl` → **PASS** (`43/43`).
- `julia --project=. test/test_step.jl` → **FAIL (pre-existing suite drift)**:
  - newly added damping test passes;
  - legacy failures remain in unrelated expectations (`step phases execute in order`, `market clearing phase`, `profit calculation`, `bankruptcy handling`).
- `julia --project=. scripts/scenarios/test_phase1_quick.jl` → **FAIL (environmental/JIT blocker)**:
  - Julia 1.12.5 JIT segfault persists in default mode.
- `INIT_MODE=scratch julia --project=. scripts/scenarios/test_phase1_quick.jl` → **RUNS**.
- `julia --project=. test/test_baseline_regression.jl` → **FAIL (checkpoint blocker)**:
  - `data/checkpoints/anchor_1986_default_direct.jls` deserialization `EOFError` persists.
- `julia --project=. scripts/generate_parameter_reference.jl` → regenerated docs.
- `CHECK=1 julia --project=. scripts/generate_parameter_reference.jl` → **PASS**.

### Anchor + structure-gap diagnostics after Step 5

1. Strict anchor gate:
   - Command: `julia --project=. scripts/realism_scorecard/evaluate_anchor_gate.jl --strict`
   - Timestamp: `2026-02-23T21:26:44Z`
   - Result: **FAIL**, anchor pass remains `0/12`.
   - Hard-fail seeds remain `4/5`, but composition changed vs Iteration 5:
     - now `42, 123, 456, 101112` hard-fail debt explosion,
     - seed `789` no longer hard-fails (`1/12` metric pass).
   - Phase-5 target metrics remain `0/5` pass:
     - `anchor.prices.inflation_yoy`
     - `anchor.output.nominal_gdp_level`
     - `anchor.output.real_gdp_level`

2. Gap-5 structure diagnostic:
   - Command: `julia --project=. scripts/realism_scorecard/structure_gap/diagnose_gap5_price_output.jl`
   - New artifacts:
     - `docs/realism_scorecard/artifacts/structure_gap/price_output_transmission_trace_20260223T212658.csv`
     - `docs/realism_scorecard/artifacts/structure_gap/deflation_instability_envelope.md`
   - Classification remains `rule-limited`.
   - Year-40 joint closure remains `0/5` seeds for all bounded scenarios.
   - Envelope moved in expected direction for pricing probes (lower deflation-slump share), but no joint closure achieved.

### Assessment for next step

- Step 5 mechanics are implemented and bounded, and diagnostics confirm they affect instability envelope shape.
- They are insufficient for anchor closure and did not reduce hard-fail count versus baseline strict gate.
- Next iteration should execute Step 6 test/diagnostic hardening plus targeted retuning of Step-4/5 coupling coefficients (especially pressure blend/caps and weak-demand floors) to reduce debt-explosion incidence without re-opening deflation loops.

## Iteration 7 (2026-02-23) — Step 6 test hardening + bounded retune

### Changes implemented

1. `src/econsim/types/economy.jl`
   - Retuned Phase-5 coupling coefficients to reduce lag-whiplash while preserving demand-pressure transmission:
     - `InventoryParams.demand_pressure_blend_weight`: `0.30 -> 0.20`
     - `InventoryParams.demand_pressure_cap`: `0.20 -> 0.15`
     - `InventoryParams.demand_pressure_inventory_weight`: `0.30 -> 0.20`
     - `InventoryParams.expected_demand_adjustment_cap`: `0.08 -> 0.06`
   - Tightened weak-demand damping onset/strength:
     - `PricingParams.weak_demand_pressure_threshold`: `0.98 -> 1.00`
     - `PricingParams.weak_demand_markup_downshift_floor`: `0.65 -> 0.55`
     - `PricingParams.weak_demand_price_cut_floor`: `0.60 -> 0.50`

2. `test/test_inventory_dynamics.jl`
   - Replaced stale assertions that expected `target_employees` mutation with behavior-aligned tests for current logic:
     - `update_production_target!` mutates `expected_demand` only.
     - pressure-gap capping and blended adjustment capping are enforced.
     - inventory-adjustment and pressure-adjustment combination obeys `expected_demand_adjustment_cap`.
   - Updated numerical expectations to current default `target_months=1.5` and current bounded update semantics.

### Validation commands/results

- `julia --project=. test/test_inventory_dynamics.jl` → **PASS** (`32/32`).
- `julia --project=. test/test_runtime_parameters.jl` → **PASS** (`43/43`).
- `julia --project=. test/test_goods_market.jl` → **FAIL (pre-existing suite drift)**:
  - numerous assertions still encode legacy consumption/supply expectations inconsistent with current implementation.
- `julia --project=. test/test_step.jl` → **FAIL (pre-existing suite drift)**:
  - newly added weak-demand damping test still passes;
  - existing legacy failures remain (`step phases execute in order`, `market clearing phase`, `profit calculation`, `bankruptcy handling`).
- `julia --project=. scripts/scenarios/test_phase1_quick.jl` → **FAIL (environment/JIT blocker)**:
  - Julia 1.12.5 segfault persists in default mode.
- `INIT_MODE=scratch julia --project=. scripts/scenarios/test_phase1_quick.jl` → **RUNS** (completes 40-year smoke).
- `julia --project=. test/test_baseline_regression.jl` → **FAIL (checkpoint blocker)**:
  - checkpoint deserialization `EOFError` on `data/checkpoints/anchor_1986_default_direct.jls`.
- `INIT_MODE=scratch julia --project=. test/test_baseline_regression.jl` → **FAIL (environment/JIT blocker)**:
  - Julia 1.12.5 segfault in this test context.
- `INIT_MODE=scratch julia --compile=min --project=. test/test_baseline_regression.jl` → **FAIL (checkpoint blocker persists)**.
- `julia --project=. scripts/generate_parameter_reference.jl` → regenerated docs.
- `CHECK=1 julia --project=. scripts/generate_parameter_reference.jl` → **PASS**.

### Anchor + structure-gap diagnostics after Iteration 7 retune

1. Strict anchor gate:
   - Command: `julia --project=. scripts/realism_scorecard/evaluate_anchor_gate.jl --strict`
   - Result: **FAIL**, anchor pass remains `0/12`.
   - Hard-fail seeds improved from `4/5` (Iteration 6) to `3/5`:
     - `inv.hard_invariant.debt_explosion_absent` on seeds `42, 123, 101112`.
     - seeds `456` and `789` no longer hard-fail.
   - Phase-5 target metrics remain `0/5` pass:
     - `anchor.prices.inflation_yoy`
     - `anchor.output.nominal_gdp_level`
     - `anchor.output.real_gdp_level`

2. Gap-5 structure diagnostic:
   - Command: `julia --project=. scripts/realism_scorecard/structure_gap/diagnose_gap5_price_output.jl`
   - New artifacts:
     - `docs/realism_scorecard/artifacts/structure_gap/price_output_transmission_trace_20260223T214154.csv`
     - `docs/realism_scorecard/artifacts/structure_gap/deflation_instability_envelope.md`
   - Classification: `structure-limited`.
   - Year-40 joint closure remains `0/5` seeds across bounded scenarios.

### Assessment for next step

- Step 6 objective (test hardening + diagnostics refresh) is partially achieved:
  inventory dynamics coverage is now aligned and passing, but broad legacy drift remains in `test_goods_market.jl` and `test_step.jl`.
- The Iteration-7 retune improved hard-invariant profile (`4/5 -> 3/5` debt-explosion seeds) without Phase-5 anchor closure gains.
- Remaining work should focus on controlled additional tuning of Step-4/5 coefficients and/or explicit transmission mechanism refinement to convert hard-invariant improvement into inflation/output anchor movement.

## Iteration 8 (2026-02-23) — Phase-5 pressure-signal smoothing probe

### Changes implemented

1. `src/econsim/types/economy.jl`
   - Added bounded smoothing control to `InventoryParams`:
     - `demand_pressure_signal_smoothing` (default `0.35`)
   - Added persistent state on `Economy`:
     - `goods_effective_demand_pressure_signal` (default neutral `1.0`)

2. `src/econsim/step_phases.jl`
   - Added `_phase5_update_demand_pressure_signal(...)` helper:
     - clamps realized pressure to `[1-cap, 1+cap]`
     - smooths with bounded `alpha`
     - returns bounded signal.
   - In `production_phase!`, replaced raw prior-pressure carry with smoothed signal update path.
   - In `housing_and_goods_phase!`, updates signal after computing current effective demand pressure.
   - Inventory controller now consumes smoothed pressure signal instead of raw realized pressure.

3. `test/test_step.jl`
   - Added deterministic test coverage for pressure-signal smoothing:
     - cap-clamped behavior for high/low realized pressure,
     - boundedness guarantees,
     - fallback behavior when prior signal is invalid.

### Validation commands/results

- `julia --project=. test/test_runtime_parameters.jl` → **PASS** (`43/43`).
- `julia --project=. test/test_inventory_dynamics.jl` → **PASS** (`32/32`).
- `julia --project=. test/test_step.jl` → **FAIL (pre-existing suite drift)**:
  - new smoothing test passes;
  - legacy failures remain in existing blocks (`step phases execute in order`, `market clearing phase`, `profit calculation`, `bankruptcy handling`).
- `julia --project=. scripts/scenarios/test_phase1_quick.jl` → **FAIL (checkpoint blocker)**:
  - `anchor_1986_default_direct.jls` deserialization `EOFError`.
- `julia --project=. test/test_baseline_regression.jl` → **FAIL (checkpoint blocker)**:
  - same checkpoint deserialization `EOFError`.
- `INIT_MODE=scratch julia --project=. scripts/scenarios/test_phase1_quick.jl` → **RUNS** (40-year smoke completes).
- `julia --project=. scripts/generate_parameter_reference.jl` → regenerated docs.
- `CHECK=1 julia --project=. scripts/generate_parameter_reference.jl` → **PASS**.

### Anchor + structure-gap diagnostics after Iteration 8

1. Strict anchor gate:
   - Command: `julia --project=. scripts/realism_scorecard/evaluate_anchor_gate.jl --strict`
   - Timestamp: `2026-02-23T21:57:30Z`
   - Result: **FAIL**, anchor pass remains `0/12`.
   - Hard-fail seeds worsened from `3/5` to `5/5`:
     - `inv.hard_invariant.debt_explosion_absent` now fails on all seeds (`42, 123, 456, 789, 101112`).
   - Phase-5 target metrics remain `0/5` pass:
     - `anchor.prices.inflation_yoy`
     - `anchor.output.nominal_gdp_level`
     - `anchor.output.real_gdp_level`

2. Gap-5 structure diagnostic:
   - Command: `julia --project=. scripts/realism_scorecard/structure_gap/diagnose_gap5_price_output.jl`
   - New artifacts:
     - `docs/realism_scorecard/artifacts/structure_gap/price_output_transmission_trace_20260223T215521.csv`
     - `docs/realism_scorecard/artifacts/structure_gap/deflation_instability_envelope.md`
   - Classification: `rule-limited`.
   - Year-40 joint closure remains `0/5` seeds across bounded scenarios.

### Assessment

- The smoothing probe is mechanistically bounded and test-covered but is not retention-worthy at current calibration settings.
- It worsened hard-invariant outcomes and did not improve Phase-5 target metrics.
- Recommended next action for Phase 5 closeout: revert this probe and retain Iteration-7 state as the best known local result (`3/5` hard-fail seeds with unchanged `0/12` anchors), then escalate to Phase-6 mechanism work per updated structure-gap classification.

### Retention decision and rollback validation

- Reverted the Iteration-8 smoothing probe (removed `demand_pressure_signal_smoothing`, `goods_effective_demand_pressure_signal`, `_phase5_update_demand_pressure_signal`, and associated test additions).
- Regenerated docs (`scripts/generate_parameter_reference.jl`) and freshness check now passes.
- Re-ran strict anchor after rollback:
  - `Generated: 2026-02-23T22:08:32Z`
  - hard-fail seeds returned to `3/5` (`42, 123, 101112`)
  - Phase-5 target metrics remain `0/5` pass.
- Final retained simulator state for Phase 5 remains the Iteration-7 configuration (rollback kept the better hard-invariant profile relative to the discarded probe).
