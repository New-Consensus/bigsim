# Gap 1 Evidence Refresh (2026-02-23T00:13:50Z)

Scope: Phase 5 Gap 1 labor participation/unemployment diagnostics refresh (diagnostic-only; no tuning or structure edits).

## Commands
- `git status --short --branch`
- `julia --project=. scripts/realism_scorecard/structure_gap/diagnose_gap1_labor.jl`
- `julia --project=. scripts/realism_scorecard/fetch_historical_series.jl --strict`
- `julia --project=. scripts/realism_scorecard/build_scorecard_snapshot.jl --strict`
- `julia --project=. scripts/realism_scorecard/evaluate_anchor_gate.jl --strict`
- `julia --project=. test/test_registry_sync.jl`
- `julia --project=. test/test_registry_schema.jl`
- `julia --project=. test/test_registry_invariants.jl` (first run failed: `ok_bank_identity`; immediate rerun passed)
- `julia --project=. test/test_registry_directionality.jl`
- `julia --project=. test/test_runtime_parameters.jl`
- `julia --project=. test/test_baseline_regression.jl`
- `CHECK=1 julia --project=. scripts/generate_parameter_reference.jl`
- `CHECK=1 julia --project=. scripts/registry/generate_registry_docs.jl`
- `scripts/ci/check_generated_docs.sh`

## Evidence Updated
- `docs/realism_scorecard/artifacts/structure_gap/labor_transition_trace_matrix_20260223T000645.csv`
- `docs/realism_scorecard/artifacts/structure_gap/labor_transition_trace_states_20260223T000645.csv`
- `docs/realism_scorecard/artifacts/structure_gap/labor_impossible_state_incidents.md`
- `docs/realism_scorecard/artifacts/anchor_gate/anchor_gate_results.json`
- `docs/realism_scorecard/artifacts/anchor_gate/anchor_gate_summary.md`

## Results
- Gap 1 runner completed all `25` scenario-seed runs (`5` scenarios × `5` seeds) at calibration tier (`20000` households, `920` firms; seeds `42,123,456,789,101112`).
- Transition accounting feasibility remained intact (`row_feasible_false=0`).
- Participation hard-fail occurred in `25/25` scenario-seed pairs.
- First hard-fail onset month range: `88..207`.
- State consistency counters remained clean (`mismatch_pairs_positive=0/25`).
- Strict anchor-gate refresh remained `FAIL` with `5/5` hard-fail seeds.
- Validation guards passed on retained rerun sequence: registry sync (`13/13`), schema (`20/20`), invariants (`23/23` on rerun), directionality (`95/95`), runtime parameters (`18/18`), baseline regression (`19/19`).
- Generated docs checks passed: parameter reference and registry docs up to date.

## Decision
Gap 1 classification remains **`rule-limited`**. Bounded labor-only perturbations still cannot eliminate impossible participation hard-fails across all seeds while transition accounting stays feasible.
