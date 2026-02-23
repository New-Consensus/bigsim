# Gap 3 Evidence Refresh

Generated: 2026-02-23T00:30:19Z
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
- `docs/realism_scorecard/artifacts/structure_gap/credit_segment_pipeline_20260223T002401.csv`
- `docs/realism_scorecard/artifacts/structure_gap/credit_spillover_matrix.md`
- `docs/realism_scorecard/artifacts/anchor_gate/anchor_gate_results.json`
- `docs/realism_scorecard/artifacts/anchor_gate/anchor_gate_summary.md`

## Exact Results
- Gap 3 diagnostic completed all `25` scenario/seed runs at calibration tier (`20000` households, `920` firms; seeds `42,123,456,789,101112`).
- Gap 3 scenario means continued to show under-scaled credit stock with `anchor.credit.bank_loans_stock` Year-40 closure at `0/5` seeds in every scenario (`baseline`, demand-side probes, and supply-side probes).
- Year-40 mean bank loans remained far below anchor scale across scenarios (`0.018..0.022` vs band `430..600`).
- Gap 3 runner classification remained `structure-limited`.
- Strict anchor gate refresh remained `FAIL` with `5/5` hard-fail seeds, `3` critical threshold misses, and `8` non-critical threshold misses.
- Validation guards passed: registry sync (`13/13`), schema (`20/20`), invariants (`23/23`), directionality (`95/95`), runtime parameters (`18/18`), baseline regression (`19/19`).
- Generated docs checks passed: parameter reference and registry docs up to date; docs freshness check passed.

## Classification Decision
- `structure-limited` (retained).

Rationale:
1. Neither bounded demand-side nor supply-side perturbations produced any seed-level anchor closure for bank loan stock.
2. Credit creation remained offset by destruction/amortization dynamics before reaching realistic stock scale.
3. Cross-domain movement appears before closure, consistent with coupled structural constraints rather than a missing single scalar.

## Next Task
- Stop after this completed diagnostic bundle per stopping policy; if another loop is requested, resume with Gap 4 evidence refresh bundle.
