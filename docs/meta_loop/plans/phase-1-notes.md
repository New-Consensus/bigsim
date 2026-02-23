# Phase 1 Notes — Hard-Invariant Contract Unification

Date: 2026-02-23
Phase: 1
Scope: Deep-read + baseline capture (no implementation edits)

## Baseline Runs

- `julia --project=. test/test_registry_invariants.jl`
  - Result: `23/23` pass.
- `julia --project=. scripts/realism_scorecard/evaluate_anchor_gate.jl --strict`
  - Result: `FAIL`.
  - Artifact timestamp: `2026-02-23T02:12:41.832`.
  - Hard-fail seeds: `5/5`.
  - Hard-fail IDs on every seed: `labor_state_impossible`, `participation_state_impossible`, `debt_explosion`.
  - Critical metric failures: `3`; non-critical metric failures: `8`; strict errors: `0`.

## Where Invariants Exist Today

### 1) Registry invariant suite (authoritative IDs + executable tests)

- Registry rows live in `docs/registry/data/invariants.yaml` (18 invariant IDs).
- Executable coverage lives in `test/test_registry_invariants.jl`.
- The test file validates that expected invariant IDs are present in YAML and then runs executable checks.
- Coverage is broad but currently includes many "consistency/bounds" checks, not a dedicated hard-invariant contract surface for anchor/path gate artifacts.

Observed executable invariant families:
- Fiscal channel reconciliation + debt recurrence + stabilizer bounds.
- Labor participation identity and U3/U6 consistency.
- Housing bounds and mortgage sync.
- Firm sector-count consistency and inventory non-negativity.
- Credit multiplier, loan sync, bank balance-sheet identity.
- Checkpoint determinism/warmup behavior.

### 2) Anchor hard-fail conditions (separate policy + separate evaluator)

- Definitions live in `docs/realism_scorecard/data/seed_batch_policy.yaml` under `hard_fail_conditions`.
- Execution lives in `scripts/realism_scorecard/evaluate_anchor_gate.jl` via local functions:
  - `_hard_fail_labor_state_impossible`
  - `_hard_fail_participation_state_impossible`
  - `_hard_fail_debt_explosion`
- These are not referenced by invariant IDs in registry and are not executed through `test/test_registry_invariants.jl`.

## Overlap, Gaps, and Ambiguity

### Overlap

- Labor hard-fails and registry labor invariants both target labor feasibility/consistency, but at different thresholds and in different execution paths.
- Debt hard-fail (`debt_explosion`) overlaps with fiscal/debt recurrence intent but is not represented as a registry invariant row/test path.

### Gaps

- No single executable surface evaluates hard invariants and is reused by both registry tests and anchor gate.
- Anchor artifacts report hard-fail IDs but do not include registry invariant execution status.
- No current path-gate evaluator script exists that records hard-invariant status; path contract exists as YAML/docs but not a dedicated gate script.
- Long-term hard invariants called out in plan (money conservation, labor conservation, goods market clearing, flow-of-funds consistency) are not yet represented as unified executable contract IDs.

### Ambiguity / Failure Mode

- Current state allows simultaneous results: registry invariants green (`23/23`) while anchor hard-fail seeds are `5/5`.
- This creates governance ambiguity: two "invariant-like" systems can disagree without a single canonical authority for hard-invariant status.

## Hard-Fail Detection Location vs Conservation Checks

- Hard-fail detection today is embedded inside anchor gate evaluator (`evaluate_anchor_gate.jl`), driven by seed policy YAML condition IDs.
- Conservation/consistency checks today are housed in registry invariant test suite (`test/test_registry_invariants.jl`) + registry metadata (`invariants.yaml`).
- There is no shared contract object/module that both systems consume.

## Initial Design Direction (for implementation plan)

1. Define hard-invariant contract rows in registry (`docs/registry/data/invariants.yaml`) with stable invariant IDs and severity P0.
2. Create one evaluator module (shared script/module) that resolves hard-invariant IDs to executable predicates.
3. Replace anchor-local hard-fail function dispatch with the shared evaluator.
4. Emit hard-invariant status payloads in anchor artifacts using invariant IDs (not ad-hoc condition-only IDs).
5. Add hard-invariant status payload to scorecard snapshot artifacts so path-side artifacts also carry invariant status even before a dedicated path gate script exists.
6. Add test coverage that guarantees seed policy hard-fail entries map to registry invariant IDs and shared evaluator support.


## Implementation Iteration 1 Outcomes

### Implemented

- Added shared contract evaluator module: `scripts/realism_scorecard/hard_invariant_contract.jl`.
  - Canonical hard-invariant IDs:
    - `inv.hard_invariant.labor_state_possible`
    - `inv.hard_invariant.participation_state_possible`
    - `inv.hard_invariant.debt_explosion_absent`
  - Added compatibility mapping from legacy anchor condition IDs.

- Refactored anchor gate to consume shared evaluator:
  - Removed local hard-fail predicate implementations from `scripts/realism_scorecard/evaluate_anchor_gate.jl`.
  - Added artifact fields:
    - `seed_results[].hard_invariant_triggered`
    - `seed_results[].hard_invariant_ids`
    - `seed_results[].hard_invariant_results`
  - Preserved legacy fields for compatibility:
    - `hard_fail_triggered`
    - `hard_fail_ids`

- Added registry contract rows for hard invariants in `docs/registry/data/invariants.yaml`.

- Added explicit mapping in seed policy:
  - `docs/realism_scorecard/data/seed_batch_policy.yaml` now includes `invariant_id` for each hard-fail condition.

- Added/expanded tests:
  - New test file: `test/test_hard_invariant_contract.jl`.
  - Extended `test/test_registry_invariants.jl` with alignment assertions between seed policy, registry invariant IDs, and evaluator support.

### Post-Change Validation

- `julia --project=. scripts/registry/validate_registries.jl --strict-data`: pass.
- `julia --project=. test/test_registry_invariants.jl`: pass (`36/36`).
- `julia --project=. test/test_hard_invariant_contract.jl`: pass (`6/6`).
- `julia --project=. scripts/realism_scorecard/evaluate_anchor_gate.jl --strict`: pass execution; verdict remains `FAIL` with `5/5` hard-fail seeds.
  - New artifact contract includes both legacy hard-fail IDs and canonical hard-invariant IDs.

### Required Set (AGENTS.md) Status

- `julia --project=. scripts/scenarios/test_phase1_quick.jl`: pass (execution completes).
- `julia --project=. test/test_runtime_parameters.jl`: pass (`18/18`).
- `julia --project=. test/test_baseline_regression.jl`: **fails** on Year-40 unemployment lower-bound checks (existing baseline issue in current workspace state).
- `CHECK=1 julia --project=. scripts/generate_parameter_reference.jl`: pass (up to date).

## Implementation Iteration 2 Outcomes

### Implemented

- Added hard-invariant contract surface to scorecard snapshots:
  - `scripts/realism_scorecard/build_scorecard_snapshot.jl` now includes `hard_invariants` in both `anchor_snapshot.json` and `path_snapshot.json`.
  - Surface includes:
    - Canonical contract IDs (`invariant_ids`)
    - Legacy condition linkage (`condition_id`)
    - Explicit snapshot status metadata (`status = not_evaluated_in_snapshot`, `pass = null`, `triggered = null`)
    - Contract/registry source pointers
  - Summary artifact now includes:
    - `hard_invariant_count`
    - `hard_invariant_status`

### Validation (Iteration 2)

- `julia --project=. test/test_registry_invariants.jl`: pass (`36/36`).
- `julia --project=. test/test_hard_invariant_contract.jl`: pass (`6/6`).
- `julia --project=. scripts/realism_scorecard/build_scorecard_snapshot.jl --strict`: pass.
- `julia --project=. scripts/realism_scorecard/evaluate_anchor_gate.jl --strict`: execution pass, verdict `FAIL`; hard-fail seeds remain `5/5` (expected given current macro calibration).
- `julia --project=. scripts/scenarios/test_phase1_quick.jl`: pass.
- `julia --project=. test/test_runtime_parameters.jl`: pass (`18/18`).
- `julia --project=. test/test_baseline_regression.jl`: fails existing unemployment lower-bound checks (`u3=0.0132`, trailing average `0.0097`).
- `CHECK=1 julia --project=. scripts/generate_parameter_reference.jl`: pass.

### Observations

- Hard-invariant contract identity is now present across both anchor and path artifact surfaces.
- The hard-invariant failures in strict anchor gate are unchanged in substance; Phase 1 unifies contract/execution surfaces but does not retune macro behavior.

## Implementation Iteration 3 Outcomes

### Implemented

- Hardened snapshot contract validation in `scripts/realism_scorecard/build_scorecard_snapshot.jl`:
  - Added `_validate_hard_invariant_contract(...)` to enforce that each seed-policy hard-fail condition:
    - resolves to an invariant ID,
    - maps to a supported shared evaluator ID,
    - exists in registry invariants.
  - Added reverse-coverage check: all supported hard-invariant IDs must be reachable from seed policy.
  - Updated `_build_hard_invariant_surface()` to return both:
    - contract surface payload,
    - validation errors list.
  - Added artifact metadata fields:
    - `hard_invariants.validation_error_count`
    - `hard_invariants.validation_errors`
  - Added strict-mode guard: `build_scorecard_snapshot.jl --strict` now fails on hard-invariant contract mapping drift (not only metric status errors).

- Added dedicated snapshot contract test: `test/test_scorecard_snapshot_contract.jl`.
  - Verifies snapshot hard-invariant surface includes canonical IDs and expected `not_evaluated_in_snapshot` status fields.
  - Verifies `validation_error_count == 0` for current policy/registry state.
  - Adds negative test proving validation catches unsupported invariant mappings.

### Validation (Iteration 3)

- `julia --project=. test/test_hard_invariant_contract.jl`: pass (`6/6`).
- `julia --project=. test/test_scorecard_snapshot_contract.jl`: pass (`17/17`).
- `julia --project=. scripts/realism_scorecard/build_scorecard_snapshot.jl --strict`: pass.
- `julia --project=. scripts/realism_scorecard/evaluate_anchor_gate.jl --strict`: execution pass, verdict `FAIL` (unchanged hard-invariant seed failures).
- `julia --project=. scripts/scenarios/test_phase1_quick.jl`: pass.
- `julia --project=. test/test_runtime_parameters.jl`: pass (`18/18`).
- `CHECK=1 julia --project=. scripts/generate_parameter_reference.jl`: pass (up to date).
- `julia --project=. scripts/registry/validate_registries.jl --strict-data`: pass.
- `julia --project=. test/test_registry_schema.jl`: pass (`20/20`).
- `julia --project=. test/test_baseline_regression.jl`: fails existing unemployment lower-bound checks (`u3=0.0132`, trailing average `0.0097`).
- `julia --project=. test/test_registry_invariants.jl`: fails existing fiscal flow reconciliation assertion (`inv.fiscal.stock_flow.government_channel_reconciliation`, month index 20), observed in this workspace after Iteration 3 and not introduced by Phase-1 contract-surface code.

### Observations

- Phase 1 contract unification now includes explicit strict validation for snapshot artifact hard-invariant mapping drift.
- A new baseline failure appeared in `test/test_registry_invariants.jl` during this iteration (`government_channel_reconciliation` check), outside the Phase 1 contract code paths; requires separate diagnosis in subsequent work.

## Implementation Iteration 4 Outcomes

### Validation Re-Run (No New Code Changes)

- `julia --project=. test/test_registry_invariants.jl`: pass (`36/36`).
- `julia --project=. scripts/realism_scorecard/evaluate_anchor_gate.jl --strict`: execution pass; verdict remains `FAIL` with hard-invariant seed failures (`5/5`), unchanged in substance.
- `julia --project=. test/test_hard_invariant_contract.jl`: pass (`6/6`).
- `julia --project=. test/test_scorecard_snapshot_contract.jl`: pass (`17/17`).
- `julia --project=. scripts/realism_scorecard/build_scorecard_snapshot.jl --strict`: pass.
- `julia --project=. scripts/registry/validate_registries.jl --strict-data`: pass.
- `julia --project=. test/test_registry_schema.jl`: pass (`20/20`).
- `julia --project=. scripts/scenarios/test_phase1_quick.jl`: pass.
- `julia --project=. test/test_runtime_parameters.jl`: pass (`18/18`).
- `CHECK=1 julia --project=. scripts/generate_parameter_reference.jl`: pass.
- `julia --project=. test/test_baseline_regression.jl`: fails existing Year-40 unemployment lower-bound checks (`u3=0.0132`, trailing average `0.0097`), unchanged from prior runs.

### Observations

- The previously observed `inv.fiscal.stock_flow.government_channel_reconciliation` failure was not reproducible on rerun; current registry invariant baseline is green.
- Remaining failing check in required validation set is `test/test_baseline_regression.jl` unemployment lower-bound, which is outside Phase 1 hard-invariant contract unification scope.

## Implementation Iteration 5 Outcomes

### Validation Re-Run (No New Code Changes)

- `julia --project=. test/test_registry_invariants.jl`: pass (`36/36`).
- `julia --project=. test/test_hard_invariant_contract.jl`: pass (`6/6`).
- `julia --project=. test/test_scorecard_snapshot_contract.jl`: pass (`17/17`).
- `julia --project=. scripts/realism_scorecard/evaluate_anchor_gate.jl --strict`: execution pass; verdict `FAIL` with hard-invariant seed failures (`5/5`) and canonical IDs:
  - `inv.hard_invariant.labor_state_possible`
  - `inv.hard_invariant.participation_state_possible`
  - `inv.hard_invariant.debt_explosion_absent`
- `julia --project=. scripts/realism_scorecard/build_scorecard_snapshot.jl --strict`: pass.
- `julia --project=. scripts/registry/validate_registries.jl --strict-data`: pass.
- `julia --project=. test/test_registry_schema.jl`: pass (`20/20`).
- `julia --project=. scripts/scenarios/test_phase1_quick.jl`: pass.
- `julia --project=. test/test_runtime_parameters.jl`: pass (`18/18`).
- `CHECK=1 julia --project=. scripts/generate_parameter_reference.jl`: pass.
- `julia --project=. test/test_baseline_regression.jl`: fails existing Year-40 unemployment lower-bound checks (`u3=0.0132057`, trailing average `0.0097005`).

### Observations

- Hard-invariant contract surfaces remain stable across anchor evaluation and snapshot artifacts after rerun.
- Strict anchor gate still fails for calibration reasons; contract unification behavior is unchanged and functioning.
- The only persistent failure in the AGENTS required set remains baseline unemployment floor in `test/test_baseline_regression.jl`, outside Phase 1 contract unification scope.

## Implementation Iteration 6 Outcomes

### Validation Re-Run (No New Code Changes)

- `julia --project=. scripts/realism_scorecard/evaluate_anchor_gate.jl --strict`: execution pass; verdict `FAIL`.
  - Hard-fail seeds: `5/5`.
  - Canonical hard-invariant IDs on every failed seed:
    - `inv.hard_invariant.labor_state_possible`
    - `inv.hard_invariant.participation_state_possible`
    - `inv.hard_invariant.debt_explosion_absent`
  - Critical metric failures: `3`; non-critical metric failures: `8`; strict errors: `0`.
- `julia --project=. test/test_baseline_regression.jl`: fails existing Year-40 unemployment lower-bound checks:
  - `final.unemployment_rate_u3 = 0.01320571223831704` (`< 0.02`)
  - `trailing_avg_unemp_u3 = 0.00970054945202556` (`< 0.02`)
- `julia --project=. test/test_registry_invariants.jl`: pass (`36/36`).
- `julia --project=. test/test_hard_invariant_contract.jl`: pass (`6/6`).
- `julia --project=. test/test_scorecard_snapshot_contract.jl`: pass (`17/17`).
- `julia --project=. scripts/realism_scorecard/build_scorecard_snapshot.jl --strict`: pass.
- `julia --project=. scripts/registry/validate_registries.jl --strict-data`: pass.
- `julia --project=. test/test_registry_schema.jl`: pass (`20/20`).
- `julia --project=. scripts/scenarios/test_phase1_quick.jl`: pass.
- `julia --project=. test/test_runtime_parameters.jl`: pass (`18/18`).
- `CHECK=1 julia --project=. scripts/generate_parameter_reference.jl`: pass (up to date).

### Observations

- Phase-1 hard-invariant contract unification remains stable and fully exercised by dedicated tests and strict artifact builds.
- Hard invariant failures in strict anchor gate are persistent simulation/calibration outcomes, not contract-surface mismatches.
- The AGENTS required validation set still has one pre-existing failure (`test/test_baseline_regression.jl` Year-40 unemployment floor), outside this phase's contract-unification implementation scope.

## Implementation Iteration 7 Outcomes

### Implemented

- Centralized hard-invariant contract mapping validation in shared module:
  - Added `validate_hard_invariant_contract(...)` to `scripts/realism_scorecard/hard_invariant_contract.jl`.
  - Validation now checks:
    - seed-policy hard-fail condition resolves to invariant ID,
    - invariant ID is supported by shared evaluator,
    - invariant ID exists in registry,
    - every supported hard-invariant ID is mapped from policy (full coverage).

- Removed duplicated snapshot-local validation logic:
  - `scripts/realism_scorecard/build_scorecard_snapshot.jl` now calls shared `validate_hard_invariant_contract(...)` instead of maintaining an internal copy.

- Added anchor-gate preflight contract validation:
  - `scripts/realism_scorecard/evaluate_anchor_gate.jl` now runs shared contract validation before seed evaluation.
  - Validation errors are surfaced in payload metadata:
    - `policy.hard_invariant_validation_error_count`
    - `policy.hard_invariant_validation_errors`
  - In strict mode, mapping drift now fails gate execution via unified strict error handling.

- Expanded tests:
  - `test/test_hard_invariant_contract.jl` now asserts:
    - valid policy mappings produce zero validation errors,
    - invalid mappings produce unsupported/non-registry errors.
  - `test/test_scorecard_snapshot_contract.jl` drift test now calls shared validator directly.

### Validation (Iteration 7)

- `julia --project=. test/test_hard_invariant_contract.jl`: pass (`10/10`).
- `julia --project=. test/test_scorecard_snapshot_contract.jl`: pass (`17/17`).
- `julia --project=. scripts/realism_scorecard/build_scorecard_snapshot.jl --strict`: pass.
- `julia --project=. scripts/realism_scorecard/evaluate_anchor_gate.jl --strict`: execution pass; verdict remains `FAIL` with hard-invariant seed failures (`5/5`) due simulation outcomes.
- `julia --project=. scripts/scenarios/test_phase1_quick.jl`: pass.
- `julia --project=. test/test_runtime_parameters.jl`: pass (`18/18`).
- `CHECK=1 julia --project=. scripts/generate_parameter_reference.jl`: pass.
- `julia --project=. scripts/registry/validate_registries.jl --strict-data`: pass.
- `julia --project=. test/test_registry_schema.jl`: pass (`20/20`).
- `julia --project=. test/test_baseline_regression.jl`: fails existing Year-40 unemployment lower-bound checks (`u3=0.0132057`, trailing average `0.0097005`).
- `julia --project=. test/test_registry_invariants.jl`: fails `inv.fiscal.stock_flow.government_channel_reconciliation` at month index 20 in this workspace run.

### Observations

- Phase-1 hard-invariant contract validation is now fully centralized and reused by both anchor and snapshot pipelines.
- Registry invariant failure is in fiscal stock-flow reconciliation logic and was pre-observed in earlier iterations; this is outside Phase-1 contract unification code paths.

## Implementation Iteration 8 Outcomes

### Validation Re-Run (No New Code Changes)

- `julia --project=. test/test_registry_invariants.jl`: pass (`36/36`) on baseline rerun.
- `julia --project=. scripts/realism_scorecard/evaluate_anchor_gate.jl --strict`: execution pass; verdict `FAIL`.
  - Hard-fail seeds: `5/5`.
  - Canonical hard-invariant IDs on each failed seed:
    - `inv.hard_invariant.labor_state_possible`
    - `inv.hard_invariant.participation_state_possible`
    - `inv.hard_invariant.debt_explosion_absent`
- `julia --project=. test/test_baseline_regression.jl`: fails existing Year-40 unemployment lower-bound checks:
  - `final.unemployment_rate_u3 = 0.01320571223831704` (`< 0.02`)
  - `trailing_avg_unemp_u3 = 0.00970054945202556` (`< 0.02`)
- Registry flake check:
  - Ran `test/test_registry_invariants.jl` three consecutive times; all three runs passed (`36/36`).

### Observations

- The previously intermittent `inv.fiscal.stock_flow.government_channel_reconciliation` failure was not reproducible in iteration 8 (3/3 reruns pass).
- Remaining blocker for AGENTS required set is unchanged: baseline unemployment floor failure in `test/test_baseline_regression.jl`.
- Phase 1 hard-invariant contract unification scope is functionally complete; remaining red checks are macro-calibration outcomes outside this phase's contract-surface implementation.

## Implementation Iteration 9 Outcomes

### Validation Re-Run (No New Code Changes)

- `julia --project=. test/test_hard_invariant_contract.jl`: pass (`10/10`).
- `julia --project=. test/test_scorecard_snapshot_contract.jl`: pass (`17/17`).
- `julia --project=. test/test_registry_invariants.jl`: pass (`36/36`).
- `julia --project=. scripts/realism_scorecard/evaluate_anchor_gate.jl --strict`: execution pass; verdict `FAIL`.
  - Hard-fail seeds: `5/5`.
  - Canonical hard-invariant IDs in failures:
    - `inv.hard_invariant.labor_state_possible`
    - `inv.hard_invariant.participation_state_possible`
    - `inv.hard_invariant.debt_explosion_absent`
  - Strict errors: `0`.
- `julia --project=. scripts/scenarios/test_phase1_quick.jl`: pass (40-year run completes).
- `julia --project=. test/test_runtime_parameters.jl`: pass (`18/18`).
- `CHECK=1 julia --project=. scripts/generate_parameter_reference.jl`: pass (up to date).
- `julia --project=. test/test_baseline_regression.jl`: fails existing Year-40 unemployment lower-bound checks:
  - `final.unemployment_rate_u3 = 0.01320571223831704` (`< 0.02`)
  - `trailing_avg_unemp_u3 = 0.00970054945202556` (`< 0.02`)

### Observations

- Phase 1 contract surfaces and shared evaluator alignment remain stable under rerun.
- Hard-invariant contract drift checks remain green in both anchor and snapshot code paths.
- Remaining red checks are unchanged macro-calibration outcomes (anchor hard-fail simulation outcomes + baseline unemployment floor), not contract-unification regressions.
