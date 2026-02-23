# Gap 1 Evidence Refresh (2026-02-23T01:08:00Z)

Scope: Phase 5 Gap 1 labor participation/unemployment diagnostics refresh (diagnostic-only; no tuning or structure edits).

## Commands
- `git status --short --branch`
- `julia --project=. scripts/realism_scorecard/structure_gap/diagnose_gap1_labor.jl`
- `julia --project=. scripts/realism_scorecard/fetch_historical_series.jl --strict`
- `julia --project=. scripts/realism_scorecard/build_scorecard_snapshot.jl --strict`
- `julia --project=. scripts/realism_scorecard/evaluate_anchor_gate.jl --strict`
- `julia --project=. test/test_registry_sync.jl`
- `julia --project=. test/test_registry_schema.jl`
- `julia --project=. test/test_registry_invariants.jl`
- `julia --project=. test/test_registry_directionality.jl` (failed; rerun failed same way)
- `julia --project=. test/test_runtime_parameters.jl`
- `julia --project=. test/test_baseline_regression.jl` (failed)
- `CHECK=1 julia --project=. scripts/generate_parameter_reference.jl`
- `CHECK=1 julia --project=. scripts/registry/generate_registry_docs.jl`
- `scripts/ci/check_generated_docs.sh`

## Evidence Updated
- `docs/realism_scorecard/artifacts/structure_gap/labor_transition_trace_matrix_20260223T010003.csv`
- `docs/realism_scorecard/artifacts/structure_gap/labor_transition_trace_states_20260223T010003.csv`
- `docs/realism_scorecard/artifacts/structure_gap/labor_impossible_state_incidents.md`
- `docs/realism_scorecard/artifacts/anchor_gate/anchor_gate_results.json`
- `docs/realism_scorecard/artifacts/anchor_gate/anchor_gate_results.csv`
- `docs/realism_scorecard/artifacts/anchor_gate/anchor_gate_summary.md`

## Results
- Gap 1 runner completed all `25` scenario-seed runs (`5` scenarios × `5` seeds) at calibration tier (`20000` households, `920` firms; seeds `42,123,456,789,101112`).
- Participation hard-fail occurred in `25/25` scenario-seed pairs.
- First hard-fail onset month range: `1..217` (from `labor_impossible_state_incidents.md`).
- Strict anchor-gate refresh remained `FAIL` with `5/5` hard-fail seeds, `3` critical threshold misses, and `8` non-critical threshold misses.
- Validation guards:
  - PASS: registry sync (`13/13`), registry schema (`20/20`), registry invariants (`23/23`), runtime parameters (`18/18`), generated docs freshness checks.
  - FAIL: registry directionality (`90/95`; failed case count `1/3`) and baseline regression (`17/19`; U3 Year-40 lower-bound checks failed).

## Decision
Gap 1 classification remains **`rule-limited`** (retained). No tuning or structure edits were applied in this bundle.

## Blocker
Validation guard status is not fully green in current workspace run state because `test/test_registry_directionality.jl` and `test/test_baseline_regression.jl` fail reproducibly.
