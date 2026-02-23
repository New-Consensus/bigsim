# Gap 1 Evidence Refresh

Generated: 2026-02-23T01:19:56Z
Gap ID: `gap1_labor_participation_unemployment`
Scope: diagnostic rerun + strict validation refresh (no tuning/structure edits)

## Diagnostic Run
- Runner: `julia --project=. scripts/realism_scorecard/structure_gap/diagnose_gap1_labor.jl`
- Tier/scale: calibration (`20000` households, `920` firms)
- Seeds: `42,123,456,789,101112`
- Scenarios: `baseline`, `discouragement_softened`, `reentry_accelerated`, `caregiver_outflow_stress`, `caregiver_reentry_boost`

Artifacts refreshed:
- `docs/realism_scorecard/artifacts/structure_gap/labor_transition_trace_matrix_20260223T011256.csv`
- `docs/realism_scorecard/artifacts/structure_gap/labor_transition_trace_states_20260223T011256.csv`
- `docs/realism_scorecard/artifacts/structure_gap/labor_impossible_state_incidents.md`

## Validation and Gate Refresh
Validation log:
- `docs/realism_scorecard/artifacts/structure_gap/gap1_validation_run_20260223T011622Z.log`

Anchor gate artifacts refreshed:
- `docs/realism_scorecard/artifacts/anchor_gate/anchor_gate_results.json`
- `docs/realism_scorecard/artifacts/anchor_gate/anchor_gate_results.csv`
- `docs/realism_scorecard/artifacts/anchor_gate/anchor_gate_summary.md`

Observed outcomes:
- Anchor gate verdict remained `FAIL` (`5/5` hard-fail seeds, `3` critical threshold misses, `8` non-critical threshold misses).
- Validation passes: registry sync (`13/13`), registry schema (`20/20`), registry invariants (`23/23`), runtime parameters (`18/18`), generated docs checks.
- Validation blockers persisted unchanged:
  - `test/test_registry_directionality.jl` -> `90/95` (5 failures)
  - `test/test_baseline_regression.jl` -> `17/19` (2 failures; U3 Year-40 lower-bound assertions)

## Classification
- Gap 1 classification retained: `rule-limited`.
- Rationale: participation impossible-state hard-fail remains pervasive across the full 5x5 matrix under bounded labor-transition perturbations; no evidence of closure via parameter-only movement.

## Next
- Per stopping policy, stop after this completed diagnostic bundle.
- Resume on next loop from the next requested gap bundle after validation gate-state decision.
