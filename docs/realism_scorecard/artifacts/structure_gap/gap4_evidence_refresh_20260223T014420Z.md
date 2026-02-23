# Gap 4 Evidence Refresh

Generated: 2026-02-23T01:44:20Z
Scope: Phase 5 Gap 4 firm count under-scaling evidence refresh (diagnostic-only; no tuning or structure edits)
Gap ID: `gap4_firm_count_under_scaling`

## Commands Run
- `julia --project=. scripts/realism_scorecard/structure_gap/diagnose_gap4_firm.jl`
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
- `docs/realism_scorecard/artifacts/structure_gap/firm_churn_decomposition_20260223T013920.csv`
- `docs/realism_scorecard/artifacts/structure_gap/firm_composition_dependency_map.md`
- `docs/realism_scorecard/artifacts/anchor_gate/anchor_gate_results.json`
- `docs/realism_scorecard/artifacts/anchor_gate/anchor_gate_summary.md`
- `docs/realism_scorecard/artifacts/structure_gap/gap4_validation_run_20260223T014223Z.log`

## Exact Results
- Gap 4 diagnostic completed all `25` scenario/seed runs at calibration tier (`20000` households, `920` firms; seeds `42,123,456,789,101112`).
- Runner output classification remained `structure-limited`.
- Year-40 firm anchor feasibility remained `0/5` across all scenarios in the bounded matrix.
- Strict anchor gate refresh remained `FAIL` with `5/5` hard-fail seeds, `3` critical threshold misses, and `8` non-critical threshold misses.
- Validation guards passed: registry sync (`13/13`), schema (`20/20`), invariants (`23/23`), runtime parameters (`18/18`).
- Validation blockers persisted in this run state: registry directionality (`90/95`) and baseline regression (`17/19`, U3 Year-40 lower-bound assertions).
- Generated docs checks passed: parameter reference and registry docs up to date; docs freshness check passed.

## Classification Decision
- `structure-limited` (retained).

Rationale:
1. Bounded global scalar churn and cohort-style probes both fail to produce any seed-level closure for `anchor.firm.establishment_count_proxy`.
2. Fresh decomposition confirms persistent scale deficit despite composition shifts, indicating control-surface insufficiency rather than a single scalar miss.
3. Cross-domain movements in debt, labor, housing, and loans remain coupled while firm-count closure stays unattainable.

## Next Task
- Stop after this completed diagnostic bundle per stopping policy; if another loop is requested, resume with Gap 5 evidence refresh bundle.
