# Cycle Report 001-001

Date: 2026-02-23
Phase: 1 — Hard-Invariant Contract Unification
Inner iteration: 1
Outer iteration: 2

## Scope Completed

- Completed Phase 1 Step 4 by adding a `hard_invariants` section to path-related snapshot artifacts in `scripts/realism_scorecard/build_scorecard_snapshot.jl`.
- Ensured both `anchor_snapshot.json` and `path_snapshot.json` now include explicit hard-invariant contract IDs and status metadata.
- Preserved and included the caregiver transition fix in `src/econsim/step.jl` (`:caregiver -> :unemployed` instead of `:employed`).

## Baseline vs Post-Change

Baseline (before Phase 1 unification work):
- `test/test_registry_invariants.jl`: `23/23` pass.
- `scripts/realism_scorecard/evaluate_anchor_gate.jl --strict`: `FAIL` with `5/5` hard-fail seeds (`labor_state_impossible`, `participation_state_impossible`, `debt_explosion`).
- Snapshot artifacts had no explicit hard-invariant contract section.

Post-change (after this cycle):
- `test/test_registry_invariants.jl`: `36/36` pass.
- `test/test_hard_invariant_contract.jl`: `6/6` pass.
- `scripts/realism_scorecard/build_scorecard_snapshot.jl --strict`: pass; both snapshot artifacts now include `hard_invariants` with contract IDs and status metadata.
- `scripts/realism_scorecard/evaluate_anchor_gate.jl --strict`: executes cleanly, verdict still `FAIL` with `5/5` hard-fail seeds; artifacts now include canonical hard-invariant IDs.

## Full Validation Suite Results

Requested suite:
- `julia --project=. test/test_registry_invariants.jl`: PASS (`36/36`).
- `julia --project=. test/test_hard_invariant_contract.jl`: PASS (`6/6`).
- `julia --project=. scripts/realism_scorecard/evaluate_anchor_gate.jl --strict`: PASS (execution), verdict `FAIL` due to hard-invariant + metric failures.

Required AGENTS.md verification set:
- `julia --project=. scripts/scenarios/test_phase1_quick.jl`: PASS.
- `julia --project=. test/test_runtime_parameters.jl`: PASS (`18/18`).
- `julia --project=. test/test_baseline_regression.jl`: FAIL (existing Year-40 unemployment lower-bound drift; observed `u3=0.0132`, trailing average `0.0097`).
- `CHECK=1 julia --project=. scripts/generate_parameter_reference.jl`: PASS (up to date).

## Observations

- Phase 1 objective (contract unification surface) is complete: hard-invariant identity and metadata now flow through registry tests, anchor gate artifacts, and snapshot artifacts.
- Hard invariants still fail in strict anchor gate for current calibration; this is a model-behavior issue, not a contract wiring issue.
- Baseline regression unemployment failure remains pre-existing and persisted through this cycle.
