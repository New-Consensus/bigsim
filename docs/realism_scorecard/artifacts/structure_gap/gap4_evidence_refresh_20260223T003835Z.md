# Gap 4 Evidence Refresh

Generated: 2026-02-23T00:38:35Z
Scope: Phase 5 Gap 4 firm-count under-scaling evidence refresh (diagnostic-only; no tuning or structure edits)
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
- `docs/realism_scorecard/artifacts/structure_gap/firm_churn_decomposition_20260223T003152.csv`
- `docs/realism_scorecard/artifacts/structure_gap/firm_composition_dependency_map.md`
- `docs/realism_scorecard/artifacts/anchor_gate/anchor_gate_results.json`
- `docs/realism_scorecard/artifacts/anchor_gate/anchor_gate_summary.md`

## Exact Results
- Gap 4 rerun completed all `25` scenario/seed runs at calibration tier (`20000` households, `920` firms; seeds `42,123,456,789,101112`).
- Gap 4 scenario means remained far below establishment anchor scale; Year-40 mean active firms remained `250.317..345.500` across scenarios vs anchor band `13000..15500`.
- Year-40 `anchor.firm.establishment_count_proxy` closure remained `0/5` seeds for every scenario.
- Gap 4 runner classification remained `structure-limited`.
- Strict anchor-gate refresh remained `FAIL` with `5/5` hard-fail seeds, `3` critical threshold misses, and `8` non-critical threshold misses.
- Validation guards passed: registry sync (`13/13`), schema (`20/20`), invariants (`23/23`), directionality (`95/95`), runtime parameters (`18/18`), baseline regression (`19/19`).
- Generated docs checks passed: parameter reference and registry docs up to date; docs freshness check passed.

## Classification Decision
- `structure-limited` (retained).

Rationale:
1. Both scalar and cohort-style bounded churn probes still produce `0/5` seed closure for firm-count anchor feasibility.
2. Scenario movement affects composition and cross-domain outcomes before any credible establishment-scale closure appears.
3. The retained evidence remains consistent with missing composition-aware entry/exit viability structure rather than a scalar-parameter miss.

## Next Task
- Stop after this completed diagnostic bundle per stopping policy; if another loop is requested, resume with Gap 5 evidence refresh bundle.
