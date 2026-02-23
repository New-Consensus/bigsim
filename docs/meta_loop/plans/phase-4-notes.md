# Phase 4 Notes — Fiscal-Labor Coupling Redesign

Date: 2026-02-23
Phase: 4
Scope: mandatory understanding pass (no simulator logic edits)

## Baseline Runs

- Anchor gate baseline run (strict):
  - `julia --project=. scripts/realism_scorecard/evaluate_anchor_gate.jl --strict`
  - Result: `FAIL` (generated `2026-02-23T18:01:44Z`)
  - Hard-fail seeds: `4/5` (`42, 123, 456, 789`)
  - Hard-fail ID: `debt_explosion` only
  - Threshold-passing anchor metrics: `0/12`
  - Critical threshold failures: `3`; non-critical threshold failures: `9`

## Files Reviewed

- `AGENTS.md`
- `docs/LONG_TERM_PLAN.md`
- `docs/meta_loop/state/current-state.json`
- `docs/realism_scorecard/artifacts/anchor_gate/anchor_gate_summary.md`
- `docs/realism_scorecard/data/seed_batch_policy.yaml`
- `docs/realism_scorecard/artifacts/structure_gap/fiscal_stabilizer_probe_comparison.md`
- `src/econsim/step_phases.jl`
- `src/econsim/step.jl`
- `src/econsim/types/government.jl`
- `src/econsim/types/economy.jl`
- `src/econsim/types/fiscal_stimulus.jl`
- `src/econsim/types/fund.jl`
- `config/parameters.yaml`
- `test/test_registry_invariants.jl`
- `test/test_hard_invariant_contract.jl`
- `test/test_baseline_regression.jl`

## Current Fiscal Flow Implementation (Trace)

### 1) Labor state and unemployment signals

- Fiscal phase computes labor-force unemployment for policy reaction:
  - `current_unemployment = unemployed / (employed + unemployed)`
  - Source: `src/econsim/step_phases.jl` (`fiscal_phase!`)
- Transfer uplift logic uses U3-style unemployment and debt ratio:
  - `_fiscal_labor_transfer_uplift_multiplier!`
  - Source: `src/econsim/step_phases.jl`

### 2) Taxation and transfer channels

- Income tax: wages taxed and debited from household wealth/income.
- Corporate tax: profitable firms taxed from cash.
- Government revenue starts as:
  - `govt.tax_revenue = income_tax + corporate_tax`
- Means-tested transfers (EITC/SNAP/Medicaid):
  - transfer cash is credited to households,
  - fiscal cost is implemented by reducing `govt.tax_revenue` (not by direct `govt.spending` increment).
  - Source: `process_government_transfers!` in `src/econsim/step.jl`

### 3) Spending rule, debt brake, and spending allocation

- Base spending from potential GDP:
  - `base_spending = govt.potential_gdp * govt.base_spending`
- Counter-cyclical multiplier from unemployment gap, with boom-side surplus behavior.
- Additional dampening layers from debt ratio:
  - fiscal-space dampening,
  - graduated consolidation (`mild/moderate/strong`),
  - severe-stress and sovereign-crisis hard brake.
- Spending then split to channels (`direct_payroll`, `grants`, `contracts`, `transfers`) in `govt_spending_flow`.
- Transfer uplift rebalances composition from contracts to transfers via `_rebalance_transfer_flow!` (composition shift, not total-spend increase).

### 4) UI / labor-support backstop path

- UI payroll tax collected to unemployment fund from employed households.
- UI benefits paid only to `labor_status == :unemployed`, scaled by current fiscal-labor multiplier.
- If fund is short, government backstop tops up:
  - `govt.spending += govt_ui_transfer`
  - `gf.supplemental_ui_backstop += govt_ui_transfer`
- Source: `stabilizer_and_accounting_phase!` in `src/econsim/step_phases.jl`

### 5) Deficit recurrence and debt accumulation

- End-of-step debt law:
  - `govt.deficit = govt.spending - govt.tax_revenue`
  - `govt.debt += govt.deficit`
- Hard cap/restructuring layer exists at very high ratios (`debt_hard_cap`, `debt_restructure_target`) and does not prevent earlier hard-fail triggering.
- Source: late section of `src/econsim/step_phases.jl`

## Debt-Explosion Hard-Fail Contract

- Contract trigger: debt/GDP ratio `> 2.0` for `12` consecutive months.
- Evaluator: `scripts/realism_scorecard/hard_invariant_contract.jl` (`_hard_fail_debt_explosion`).
- Used by anchor gate: `scripts/realism_scorecard/evaluate_anchor_gate.jl`.

## Fiscal-Labor Coupling Diagnosis (Current)

- Latest structure-gap fiscal probe artifact classifies Gap 2 as `structure-limited`.
- Observed in probes:
  - debt-explosion persists across bounded stabilizer shape/parameter variants,
  - debt-brake is active for a large share of periods,
  - transfer uplift stays near `1.00x` average in tested variants,
  - joint debt+labor anchor closure remains `0/5` seeds.
- Artifact: `docs/realism_scorecard/artifacts/structure_gap/fiscal_stabilizer_probe_comparison.md`

## Full Coupling Path to Failure Mode

1. Labor slack (`current_unemployment`) influences transfer/UI generosity through fiscal-labor multiplier logic.
2. Labor-support channels increase household income via means-tested transfers and UI, with fiscal impact split across:
   - reduced `govt.tax_revenue` (transfer programs),
   - increased `govt.spending` (UI backstop and discretionary stimulus channels when active).
3. Higher debt ratio activates debt brakes and consolidation, reducing fiscal space and transfer uplift headroom.
4. Despite brakes, deficit recurrence remains positive in failing seeds for extended windows.
5. Debt stock rises faster than GDP denominator support in those windows.
6. Hard-fail fires when debt/GDP exceeds 2.0 for 12 consecutive months (`debt_explosion`).

## Key Constraints for Phase 4

- Must preserve Phase 3 labor-feasibility closure (no `labor_state_impossible` / `participation_state_impossible` regressions).
- Must resolve `debt_explosion` without brute-force macro forcing.
- Must preserve fiscal stock-flow accounting invariants and debt recurrence identity tested in `test/test_registry_invariants.jl`.
- Should avoid transfer/UI cuts that mechanically reduce debt but break labor realism.

## Iteration 2 (2026-02-23) — Implementation Progress

### Refreshed Baseline Snapshot

- Anchor gate rerun (strict) before edits:
  - `julia --project=. scripts/realism_scorecard/evaluate_anchor_gate.jl --strict`
  - Result: `FAIL` (generated `2026-02-23T18:06:47Z`)
  - Hard-fail seeds: `4/5` (`42, 123, 456, 789`)
  - Hard-fail ID remains `debt_explosion` only

### Implemented Phase 4 Scaffold (Step 2/3)

- Added bounded Phase 4 revenue-side debt stabilizer knobs to `FiscalLaborStabilizerParams`:
  - `debt_revenue_stabilizer_enabled`
  - `debt_revenue_start`, `debt_revenue_full`
  - `debt_revenue_max_surtax`
  - `debt_revenue_relief_u3_start`, `debt_revenue_relief_u3_full`
- Added runtime constraints and cross-field validation for the new knobs in `src/econsim/runtime_parameters.jl`.
- Added fiscal-phase helper `_fiscal_debt_revenue_stabilizer_amount(...)` and integrated it into `fiscal_phase!` by incrementing `govt.tax_revenue` from the gross tax base (income + corporate tax) using debt pressure with unemployment relief taper.
- Added per-step tracking field `monthly_debt_stabilizer_revenue` on `Government` for diagnostics.
- Added tests:
  - Runtime validation coverage for new cross-field constraints and override resolution in `test/test_runtime_parameters.jl`.
  - Activation/taper behavior unit tests for the helper in `test/test_step.jl`.

### Accounting/Invariant Intent

- Channel writes through existing `govt.tax_revenue` (no new debt recurrence path).
- Transfer/UI channels are preserved; surcharge is orthogonal to transfer eligibility and damped during high unemployment.

### Iteration 2 Validation Outcomes

- Runtime validation/tests:
  - `julia --project=. test/test_runtime_parameters.jl` ✅ pass (`23/23`).
- Targeted stabilizer unit test:
  - New `fiscal debt revenue stabilizer activation` test in `test/test_step.jl` passes,
  - but `test/test_step.jl` overall remains failing due unrelated pre-existing assertions outside this phase slice.
- Required quick scenario command:
  - `julia --project=. scripts/scenarios/test_phase1_quick.jl` ❌ blocked by reproducible Julia segfault while loading checkpoint (`load_anchor_checkpoint` at script line 57).
  - Scratch fallback succeeds: `INIT_MODE=scratch julia --project=. scripts/scenarios/test_phase1_quick.jl` ✅.
- Required baseline/registry commands:
  - `julia --project=. test/test_baseline_regression.jl` ❌ blocked by same checkpoint-load segfault.
  - `julia --project=. test/test_registry_invariants.jl` ❌ blocked by same checkpoint-load segfault.
- Generated docs freshness:
  - `julia --project=. scripts/generate_parameter_reference.jl` ✅
  - `CHECK=1 julia --project=. scripts/generate_parameter_reference.jl` ✅
  - `julia --project=. scripts/registry/generate_registry_docs.jl` ✅
  - `scripts/ci/check_generated_docs.sh` ✅
- Anchor gate post-change:
  - `julia --project=. scripts/realism_scorecard/evaluate_anchor_gate.jl --strict`
  - Result: `FAIL` (generated `2026-02-23T18:25:23Z`)
  - Hard-fail seeds remain `4/5` (`42,123,456,789`), hard-fail ID still `debt_explosion`.
- Structure-gap fiscal diagnostic rerun:
  - `julia --project=. scripts/realism_scorecard/structure_gap/diagnose_gap2_fiscal.jl` ✅
  - Updated artifact keeps Gap 2 classified as `structure-limited`.

### Design Correction Made During Iteration

- Initial scaffold incorrectly added surcharge revenue directly to `govt.tax_revenue` without debiting private agents.
- Corrected by applying a state-contingent surtax rate during actual household and corporate tax collection.
- This preserves stock-flow consistency: added fiscal revenue now has explicit payers and no hidden money creation path.

## Iteration 3 (2026-02-23) — Floor-Based Revenue Stabilizer Tuning

### Motivation

- Iteration-2 post-run evidence kept debt hard-fails at `4/5`, despite a revenue-side stabilizer.
- Failure mode found in parameter shape: surcharge relief was fully zeroed at high unemployment (`u3 >= debt_revenue_relief_u3_full`), which suppresses debt stabilization exactly in high-stress windows.

### Implemented Changes

- Added a bounded unemployment-relief floor to fiscal debt-revenue stabilizer:
  - New parameter: `debt_revenue_relief_floor`.
  - Logic change in `_fiscal_debt_revenue_surtax_rate(...)`:
    - unemployment taper now transitions from `1.0` down to `debt_revenue_relief_floor` (not to `0.0`).
- Tightened default activation profile in `FiscalLaborStabilizerParams`:
  - `debt_revenue_start: 0.60` (from `1.00`)
  - `debt_revenue_full: 1.40` (from `2.00`)
  - `debt_revenue_max_surtax: 0.55` (from `0.25`)
  - `debt_revenue_relief_floor: 0.35` (new)
- Extended runtime parameter validation and range constraints for new field.
- Extended tests:
  - `test/test_runtime_parameters.jl`: invalid/out-of-range and override resolution for `debt_revenue_relief_floor`.
  - `test/test_step.jl`: activation test now asserts high-U3 floor behavior.

### Validation Outcomes

- `julia --project=. test/test_runtime_parameters.jl` ✅ pass (`25/25`).
- `julia --project=. test/test_step.jl`:
  - new fiscal stabilizer test slice passes,
  - file still fails overall on pre-existing unrelated assertions (same broad status as before this phase).
- `julia --project=. scripts/scenarios/test_phase1_quick.jl` ❌ still hits checkpoint-load segfault.
- `INIT_MODE=scratch julia --project=. scripts/scenarios/test_phase1_quick.jl` ✅ passes (smoke only; not calibration quality).
- `INIT_MODE=scratch julia --project=. test/test_registry_invariants.jl` ❌ still segfaults in checkpoint load path.
- `INIT_MODE=scratch julia --project=. test/test_baseline_regression.jl` ❌ still segfaults in checkpoint load path.
- `julia --project=. scripts/realism_scorecard/evaluate_anchor_gate.jl --strict`:
  - Result: `FAIL` (generated `2026-02-23T18:31:29Z`)
  - Hard-fail seeds remain `4/5` (`debt_explosion` only).
- `julia --project=. scripts/realism_scorecard/structure_gap/diagnose_gap2_fiscal.jl` ✅:
  - Updated artifact: `fiscal_debt_flow_decomposition_20260223T183144.csv`
  - Classification remains `structure-limited`.

### Key Takeaway

- Floor-based relief keeps the revenue stabilizer active during high-U3 periods and improves some onset timing in probe diagnostics, but it does not clear anchor-gate hard-fail target (`0/5 debt_explosion`).
- Additional structure-level fiscal controls are still required in next iteration; current channel alone remains insufficient for full debt hard-fail closure.

## Iteration 4 (2026-02-23) — Debt-State Primary-Balance Guardrail

### Motivation

- Iteration-3 evidence showed revenue-side stabilization alone remained insufficient (`debt_explosion` still `4/5` in strict anchor).
- Gap diagnostics continued to classify fiscal closure as `structure-limited`, pointing to missing debt-targeted control orthogonal to transfer eligibility.

### Implemented Changes

- Added a bounded debt-state spending guardrail in `FiscalLaborStabilizerParams`:
  - `debt_primary_balance_enabled`
  - `debt_primary_balance_start`, `debt_primary_balance_full`
  - `debt_primary_balance_max_cut`
  - `debt_primary_balance_u3_relief_start`, `debt_primary_balance_u3_relief_full`
  - `debt_primary_balance_u3_relief_floor`
- Added runtime bounds and cross-field validation for new debt-primary-balance fields in `src/econsim/runtime_parameters.jl`.
- Implemented helper `_fiscal_debt_primary_balance_cut_share(...)` in `src/econsim/step_phases.jl`.
- Integrated guardrail in fiscal phase after existing debt-space/consolidation/sovereign brakes:
  - computes a debt-pressure cut share with unemployment relief taper,
  - applies bounded spending cut to `govt.spending`,
  - tracks adjustment in `govt.monthly_debt_guardrail_spending_cut`.
- Added diagnostics field `monthly_debt_guardrail_spending_cut` to `Government`.
- Extended tests:
  - `test/test_runtime_parameters.jl` for invalid/ordering/range checks and override resolution of new fields,
  - `test/test_step.jl` with `fiscal debt primary-balance guardrail activation` helper tests.

### Validation Outcomes

- `julia --project=. test/test_runtime_parameters.jl` ✅ pass (`31/31`).
- `julia --project=. test/test_step.jl`:
  - new helper test slice passes,
  - overall file still fails on broad pre-existing assertions unrelated to this phase slice.
- Required checkpoint-path commands remain blocked by reproducible checkpoint deserialization segfault:
  - `julia --project=. scripts/scenarios/test_phase1_quick.jl` ❌ segfault (`load_anchor_checkpoint`),
  - `julia --project=. test/test_baseline_regression.jl` ❌ segfault,
  - `julia --project=. test/test_registry_invariants.jl` ❌ segfault.
- Scratch fallback:
  - `INIT_MODE=scratch julia --project=. scripts/scenarios/test_phase1_quick.jl` ✅ pass (smoke only).
- Anchor gate strict:
  - `julia --project=. scripts/realism_scorecard/evaluate_anchor_gate.jl --strict`
  - Result: `FAIL` (generated `2026-02-23T18:46:30Z`)
  - Hard-fail seeds remain `4/5` (`42,123,456,789`), hard-fail ID still `debt_explosion` only.
- Fiscal structure-gap diagnostic rerun:
  - `julia --project=. scripts/realism_scorecard/structure_gap/diagnose_gap2_fiscal.jl` ✅
  - Updated artifact: `fiscal_debt_flow_decomposition_20260223T184712.csv`
  - Classification remains `structure-limited`.

### Key Takeaway

- The new debt-state primary-balance guardrail introduces the intended structural control surface and remains bounded with unemployment relief.
- In strict anchor-gate terms, it did not yet reduce debt hard-fail incidence (`4/5` unchanged), so additional shape tuning or complementary structural changes are still required for Phase 4 closure.

## Iteration 5 (2026-02-23) — Debt-Stock Levy Channel (Scaffold + Safe Default)

### Motivation

- Iteration-4 retained `debt_explosion` at `4/5` strict-anchor hard-fail seeds, indicating remaining fiscal closure gap under existing revenue-surtax + spending-guardrail controls.
- Added a third bounded fiscal channel to target debt-stock pressure directly while preserving recurrence/accounting identities.

### Implemented Changes

- Added debt-stock levy parameter surface in `FiscalLaborStabilizerParams`:
  - `debt_stock_levy_enabled`
  - `debt_stock_levy_start`, `debt_stock_levy_full`
  - `debt_stock_levy_max_rate`
  - `debt_stock_levy_u3_relief_start`, `debt_stock_levy_u3_relief_full`, `debt_stock_levy_u3_relief_floor`
- Added runtime range + cross-field validation for new debt-stock levy fields in `src/econsim/runtime_parameters.jl`.
- Added helper `_fiscal_debt_stock_levy_rate(...)` in `src/econsim/step_phases.jl`.
- Integrated levy path in fiscal phase:
  - computes debt-state levy rate with unemployment relief taper,
  - debits household wealth via `debit_wealth!`,
  - debits private-firm cash proportionally,
  - credits the collected amount through `govt.tax_revenue`.
- Added diagnostics field `monthly_debt_stock_levy_revenue` to `Government`.
- Added tests:
  - `test/test_runtime_parameters.jl` for invalid ordering/range constraints and override resolution,
  - `test/test_step.jl` helper activation/taper tests.

### Validation Outcomes

- `julia --project=. test/test_runtime_parameters.jl` ✅ pass (`37/37`).
- `julia --project=. test/test_step.jl`:
  - new debt-stock levy helper test slice passes,
  - file remains failing overall on broad pre-existing assertions unrelated to this phase slice.
- Required checkpoint-path commands remain blocked:
  - `julia --project=. scripts/scenarios/test_phase1_quick.jl` ❌ checkpoint deserialize error (`EOFError`),
  - `julia --project=. test/test_registry_invariants.jl` ❌ checkpoint deserialize error in resume/replay block,
  - `julia --project=. test/test_baseline_regression.jl` ❌ Julia segfault in test harness path.
- Scratch fallback smoke:
  - `INIT_MODE=scratch julia --project=. scripts/scenarios/test_phase1_quick.jl` ✅ pass.

### Iteration-5 Tuning Outcome and Retention Decision

- Initial aggressive default activation of debt-stock levy reintroduced labor hard-fail on seed `123` in strict anchor, while debt hard-fails remained high.
- Per Phase-4 guardrail (no labor hard-fail regression), this variant was rejected for default baseline use.
- Retained implementation as an **opt-in structural surface** and set safe default:
  - `debt_stock_levy_enabled = false` in `FiscalLaborStabilizerParams`.

### Post-Retention Anchor/Diagnostics

- Strict anchor rerun after setting safe default:
  - `julia --project=. scripts/realism_scorecard/evaluate_anchor_gate.jl --strict`
  - Result: `FAIL` (generated `2026-02-23T19:11:16Z`)
  - Hard-fail seeds: `4/5` (`42,123,456,789`)
  - Hard-fail ID: `debt_explosion` only (labor hard-fail regression removed).
- Fiscal structure-gap rerun on retained state:
  - `julia --project=. scripts/realism_scorecard/structure_gap/diagnose_gap2_fiscal.jl` ✅
  - Artifact: `fiscal_debt_flow_decomposition_20260223T191130.csv`
  - Classification remains `structure-limited`.
- Generated docs:
  - `julia --project=. scripts/generate_parameter_reference.jl` ✅
  - `CHECK=1 julia --project=. scripts/generate_parameter_reference.jl` ✅

### Key Takeaway

- Debt-stock levy channel is now available with full bounds/tests/accounting wiring, but default-on tuning tested this iteration did not improve strict-anchor debt hard-fail closure and temporarily regressed labor feasibility.
- Phase 4 remains open: further bounded structural tuning is needed to reduce `debt_explosion` from `4/5` toward `0/5` while preserving labor hard-invariant closure.

## Iteration 6 (2026-02-23) — Combined Default-Tuning Probe (Rejected)

### Motivation

- Iteration-5 retained-state strict anchor remained `4/5` debt-explosion hard-fail seeds.
- Structure-gap probe refresh (`fiscal_stabilizer_probe_comparison.md`, generated `2026-02-23T19:33:12Z`) again showed bounded parameter regions with improved onset (`target_uplift_a`) but no retained baseline closure.

### Probe Applied (Temporary)

Tested a single combined default-tuning package in `FiscalLaborStabilizerParams` (no new logic):
- Raised transfer-uplift activation/cap (`u3_target`, `max_transfer_uplift`) toward probe-favorable shape.
- Tightened debt-revenue channel timing/intensity (`debt_revenue_start/full/max_surtax`).
- Tightened debt-primary-balance guardrail timing/intensity (`debt_primary_balance_start/full/max_cut`).
- Enabled debt-stock levy with mild late-stage profile (small `max_rate`, high start).

### Validation Outcomes (Temporary Variant)

- `julia --project=. test/test_runtime_parameters.jl` ✅ pass (`37/37`).
- `julia --project=. test/test_step.jl` ❌ still broad pre-existing failures (same suite-level status pattern as prior iterations).
- Strict anchor on temporary variant:
  - `julia --project=. scripts/realism_scorecard/evaluate_anchor_gate.jl --strict`
  - Result: `FAIL` (generated `2026-02-23T19:36:37Z`)
  - Hard-fail seeds remained `4/5` (`42,123,456,789`)
  - Hard-fail ID remained `debt_explosion` only (no labor hard-fail regression).

### Retention Decision

- Rejected and fully reverted this combined default-tuning package because it did **not** improve debt hard-fail incidence (`4/5` unchanged), per Phase-4 retention rule.
- Retained code state remains the Iteration-5 safe baseline (debt-stock levy channel implemented but default-off).

### Key Takeaway

- Broad bounded default retuning across all three Phase-4 channels improved some non-critical metric pass counts but did not move the hard-fail frontier.
- Remaining debt hard-fail mode appears to need a new structural control beyond static threshold/slope retuning (for example debt-state surplus targeting / debt-service-aware recurrence control), still with labor-protection tapering.

### Retained-State Recheck After Revert

- Re-ran strict anchor after reverting temporary defaults:
  - `julia --project=. scripts/realism_scorecard/evaluate_anchor_gate.jl --strict`
  - Result: `FAIL` (generated `2026-02-23T19:40:14Z`)
  - Hard-fail seeds: `4/5` (`42,123,456,789`), hard-fail ID `debt_explosion` only.
- Reconfirmed required-command blocker status on checkpoint path:
  - `julia --project=. scripts/scenarios/test_phase1_quick.jl` ❌ checkpoint deserialize `EOFError`
  - `julia --project=. test/test_baseline_regression.jl` ❌ checkpoint deserialize `EOFError`
  - `julia --project=. test/test_registry_invariants.jl` ❌ reproducible Julia segfault during checkpoint deserialize path
- Generated-doc freshness check:
  - `CHECK=1 julia --project=. scripts/generate_parameter_reference.jl` ✅ up to date.

## Iteration 7 (2026-02-23) — Debt-State Surplus Target Channel (Scaffold + Safe Default)

### Motivation

- Iteration-6 retained state stayed at `4/5` strict-anchor `debt_explosion` hard-fail seeds.
- Existing channels (revenue surtax, spending guardrail, stock levy) remained structure-limited under bounded retuning.
- Added a new structural channel to target persistent deficit closure directly via a debt-state surplus objective.

### Implemented Changes

- Added bounded debt-surplus-target parameter surface to `FiscalLaborStabilizerParams`:
  - `debt_surplus_target_enabled`
  - `debt_surplus_target_start`, `debt_surplus_target_full`
  - `debt_surplus_target_max_annual_gdp_share`
  - `debt_surplus_target_u3_relief_start`, `debt_surplus_target_u3_relief_full`, `debt_surplus_target_u3_relief_floor`
- Added runtime range and cross-field validation coverage for this new surface in `src/econsim/runtime_parameters.jl`.
- Added helper `_fiscal_debt_surplus_target_share(...)` in `src/econsim/step_phases.jl`.
- Integrated channel in fiscal phase:
  - computes annualized primary-surplus target share from debt pressure with unemployment-relief taper,
  - converts to required monthly surplus,
  - caps `govt.spending` against `govt.tax_revenue - required_monthly_surplus`,
  - tracks adjustment as `govt.monthly_debt_surplus_target_spending_cut`.
- Added `monthly_debt_surplus_target_spending_cut` tracking field to `Government`.
- Added tests:
  - `test/test_runtime_parameters.jl` for new constraint/override behavior,
  - `test/test_step.jl` helper activation/taper assertions.

### Validation Outcomes

- `julia --project=. test/test_runtime_parameters.jl` ✅ pass (`43/43`).
- `julia --project=. test/test_step.jl`:
  - new debt-surplus-target helper slice passes,
  - file still has broad pre-existing unrelated failures.
- Required checkpoint-path commands remain blocked:
  - `julia --project=. scripts/scenarios/test_phase1_quick.jl` ❌ reproducible Julia segfault (`signal 11` in checkpoint path),
  - `julia --project=. test/test_baseline_regression.jl` ❌ checkpoint deserialize `EOFError`,
  - `julia --project=. test/test_registry_invariants.jl` ❌ checkpoint deserialize `EOFError`.
- Scratch fallback smoke:
  - `INIT_MODE=scratch julia --project=. scripts/scenarios/test_phase1_quick.jl` ✅ pass.

### Temporary Default-On Probe and Rejection

- Strict anchor with default-on surplus-target variant:
  - `julia --project=. scripts/realism_scorecard/evaluate_anchor_gate.jl --strict`
  - Result: `FAIL` (generated `2026-02-23T19:48:47Z`)
  - Hard-fail seeds stayed `4/5`, but hard-fail IDs regressed on seeds `42,123,789` to include `labor_state_impossible` in addition to `debt_explosion`.
- Per Phase-4 retention rule (no labor hard-fail regression, no debt hard-fail improvement), this default-on variant was rejected.

### Retained-State Decision and Recheck

- Retained implementation as **opt-in** with safe default:
  - `debt_surplus_target_enabled = false`.
- Re-ran strict anchor on retained state:
  - `julia --project=. scripts/realism_scorecard/evaluate_anchor_gate.jl --strict`
  - Result: `FAIL` (generated `2026-02-23T19:51:33Z`)
  - Hard-fail seeds restored to `4/5` (`42,123,456,789`), hard-fail ID `debt_explosion` only (labor regression removed).
- Structure-gap fiscal diagnostic rerun:
  - `julia --project=. scripts/realism_scorecard/structure_gap/diagnose_gap2_fiscal.jl` ✅
  - Artifact: `fiscal_debt_flow_decomposition_20260223T195147.csv`
  - Classification remains `structure-limited`.
- Generated docs freshness:
  - `julia --project=. scripts/generate_parameter_reference.jl` ✅
  - `CHECK=1 julia --project=. scripts/generate_parameter_reference.jl` ✅

### Key Takeaway

- Debt-surplus-target channel is now available with bounded controls, accounting-consistent wiring, and tests.
- Default-on usage failed retention criteria this iteration (no debt hard-fail improvement and labor hard-fail regression), so retained baseline behavior remains unchanged with the channel default-off.

## Iteration 8 (2026-02-23) — Spending-Cut Composition Routing Probe (Rejected)

### Motivation

- Retained-state after Iteration 7 remained `4/5` strict-anchor `debt_explosion` hard-fail seeds with labor hard-fails absent.
- Hypothesis: debt-consolidation channels were too labor-destructive when activated because cuts were applied as top-line spending reductions before channel allocation.

### Temporary Probe

- Implemented a temporary fiscal-phase routing variant where debt guardrail and surplus-target cut magnitudes were computed first, then applied to spending composition by priority (`contracts -> grants -> direct_payroll -> transfers`) before needs-based allocation.
- Added a temporary helper and temporary unit coverage in `test/test_step.jl` for cut-order behavior.

### Validation Outcomes (Temporary Variant)

- `julia --project=. test/test_runtime_parameters.jl` ✅ pass (`43/43`).
- `julia --project=. test/test_step.jl` ❌ broad pre-existing failures persisted; temporary helper slice passed.
- Strict anchor on temporary variant:
  - `julia --project=. scripts/realism_scorecard/evaluate_anchor_gate.jl --strict`
  - Result: `FAIL` (generated `2026-02-23T20:05:28Z`)
  - Hard-fail seeds remained `4/5`, but seed `123` regressed to `labor_state_impossible, debt_explosion`.

### Retention Decision

- Rejected and fully reverted the composition-routing probe because it violated the no-labor-regression rule while not improving debt hard-fail incidence.
- Re-ran strict anchor after revert:
  - Result: `FAIL` (generated `2026-02-23T20:08:21Z`)
  - Hard-fail seeds restored to `4/5` (`42,123,456,789`) with `debt_explosion` only.

### Key Takeaway

- Cut-order routing alone is not sufficient to move the debt hard-fail frontier and can still induce labor hard-fail regression under current fiscal dynamics.
- Retained Phase-4 baseline remains unchanged at end of iteration 8.
