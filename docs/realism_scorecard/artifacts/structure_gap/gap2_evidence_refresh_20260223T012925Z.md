# Gap 2 Evidence Refresh

Generated: 2026-02-23T01:29:25Z
Scope: Phase 5 Gap 2 fiscal stock-flow debt pressure evidence refresh (diagnostic-only; no tuning or structure edits)
Gap ID: `gap2_fiscal_stock_flow_debt_pressure`

## Commands Run
- `julia --project=. scripts/realism_scorecard/structure_gap/diagnose_gap2_fiscal.jl`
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
- `docs/realism_scorecard/artifacts/structure_gap/fiscal_debt_flow_decomposition_20260223T012250.csv`
- `docs/realism_scorecard/artifacts/structure_gap/fiscal_stabilizer_probe_comparison.md`
- `docs/realism_scorecard/artifacts/anchor_gate/anchor_gate_results.json`
- `docs/realism_scorecard/artifacts/anchor_gate/anchor_gate_summary.md`
- `docs/realism_scorecard/artifacts/structure_gap/gap2_validation_run_20260223T012548Z.log`

## Exact Results
- Gap 2 diagnostic completed all `25` scenario/seed runs at calibration tier (`20000` households, `920` firms; seeds `42,123,456,789,101112`).
- Debt-explosion onset persisted in `24/25` scenario-seed runs (first-onset month range `34..55`; only `shape_smoothing_fast` + seed `456` avoided onset).
- Year-40 joint closure remained `0/5` seeds in every scenario for debt + labor anchor requirements.
- Strict anchor gate refresh remained `FAIL` with `5/5` hard-fail seeds, `3` critical threshold misses, and `8` non-critical threshold misses.
- Validation guards passed: registry sync (`13/13`), schema (`20/20`), invariants (`23/23`), runtime parameters (`18/18`).
- Validation blockers persisted in this run state: registry directionality (`90/95`) and baseline regression (`17/19`, U3 Year-40 lower-bound assertions).
- Generated docs checks passed: parameter reference and registry docs up to date; docs freshness check passed.

## Classification Decision
- `structure-limited` (retained).

Rationale:
1. Debt-explosion behavior still appears in nearly all scenario-seed pairs under bounded stabilizer-only perturbations.
2. No scenario produced any seed satisfying joint debt + labor Year-40 feasibility.
3. Existing stabilizer controls continue to move debt/labor channels together without enough independent control to satisfy both anchors.

## Next Task
- Stop after this completed diagnostic bundle per stopping policy; if another loop is requested, resume with Gap 3 evidence-refresh bundle.
