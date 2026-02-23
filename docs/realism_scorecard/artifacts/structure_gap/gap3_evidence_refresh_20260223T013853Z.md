# Gap 3 Evidence Refresh

Generated: 2026-02-23T01:38:53Z
Scope: Phase 5 Gap 3 credit demand/supply under-scaling evidence refresh (diagnostic-only; no tuning or structure edits)
Gap ID: `gap3_credit_demand_supply_under_scaling`

## Commands Run
- `julia --project=. scripts/realism_scorecard/structure_gap/diagnose_gap3_credit.jl`
- `julia --project=. scripts/realism_scorecard/fetch_historical_series.jl --strict`
- `julia --project=. scripts/realism_scorecard/build_scorecard_snapshot.jl --strict`
- `julia --project=. scripts/realism_scorecard/evaluate_anchor_gate.jl --strict`
- `julia --project=. test/test_registry_sync.jl`
- `julia --project=. test/test_registry_schema.jl`
- `julia --project=. test/test_registry_invariants.jl`
- `julia --project=. test/test_registry_directionality.jl`
- `julia --project=. test/test_runtime_parameters.jl`
- `julia --project=. test/test_baseline_regression.jl`
- `CHECK=1 julia --project=. scripts/generate_parameter_reference.jl`
- `CHECK=1 julia --project=. scripts/registry/generate_registry_docs.jl`
- `scripts/ci/check_generated_docs.sh`

## Evidence Updated
- `docs/realism_scorecard/artifacts/structure_gap/credit_segment_pipeline_20260223T013117.csv`
- `docs/realism_scorecard/artifacts/structure_gap/credit_spillover_matrix.md`
- `docs/realism_scorecard/artifacts/anchor_gate/anchor_gate_results.json`
- `docs/realism_scorecard/artifacts/anchor_gate/anchor_gate_results.csv`
- `docs/realism_scorecard/artifacts/anchor_gate/anchor_gate_summary.md`
- `docs/realism_scorecard/artifacts/structure_gap/gap3_validation_run_20260223T013415Z.log`

## Exact Results
- Gap 3 diagnostic completed all `25` scenario/seed runs at calibration tier (`20000` households, `920` firms; seeds `42,123,456,789,101112`).
- Runner output classification remained `structure-limited`.
- Strict anchor gate refresh remained `FAIL` with `5/5` hard-fail seeds, `3` critical threshold misses, and `8` non-critical threshold misses.
- Validation guards passed: registry sync (`13/13`), schema (`20/20`), invariants (`23/23`), runtime parameters (`18/18`).
- Validation blockers persisted in this run state: registry directionality (`90/95`) and baseline regression (`17/19`, U3 Year-40 lower-bound assertions).
- Generated docs checks passed: parameter reference and registry docs up to date; docs freshness check passed.

## Classification Decision
- `structure-limited` (retained).

Rationale:
1. Gap 3 still fails seed-level loan-stock closure under bounded demand-side and supply-side perturbations in calibration-tier runs.
2. Fresh evidence remains consistent with under-scaling dominated by coupled creation/destruction dynamics rather than a single scalar deficiency.
3. No diagnostic-only bounded probe produced a feasible closure path without preserving global anchor failure state.

## Next Task
- Stop after this completed diagnostic bundle per stopping policy; if another loop is requested, resume with Gap 4 evidence refresh bundle.
