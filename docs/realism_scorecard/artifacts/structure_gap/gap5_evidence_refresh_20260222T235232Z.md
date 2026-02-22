# Gap 5 Evidence Refresh (2026-02-22T23:52:32Z)

Scope: Re-run the bounded Gap 5 diagnostic matrix at calibration tier and refresh strict comparability artifacts.

## Commands

1. `julia --project=. scripts/realism_scorecard/structure_gap/diagnose_gap5_price_output.jl`
2. `julia --project=. scripts/realism_scorecard/fetch_historical_series.jl --strict`
3. `julia --project=. scripts/realism_scorecard/build_scorecard_snapshot.jl --strict`
4. `julia --project=. scripts/realism_scorecard/evaluate_anchor_gate.jl --strict`
5. `julia --project=. test/test_registry_sync.jl`
6. `julia --project=. test/test_registry_schema.jl`
7. `julia --project=. test/test_registry_invariants.jl`
8. `julia --project=. test/test_registry_directionality.jl`
9. `julia --project=. test/test_runtime_parameters.jl`
10. `julia --project=. test/test_baseline_regression.jl`
11. `CHECK=1 julia --project=. scripts/generate_parameter_reference.jl`
12. `CHECK=1 julia --project=. scripts/registry/generate_registry_docs.jl`
13. `scripts/ci/check_generated_docs.sh`

## Results

- Gap 5 runner completed all `25` scenario-seed runs (`5` scenarios × `5` seeds) at calibration tier (`20000` households, `920` firms; seeds `42,123,456,789,101112`).
- New transmission trace written: `docs/realism_scorecard/artifacts/structure_gap/price_output_transmission_trace_20260222T234836.csv`.
- Instability envelope refreshed at `docs/realism_scorecard/artifacts/structure_gap/deflation_instability_envelope.md`.
- Runner emitted classification: `structure-limited` (unchanged from retained decision).
- Strict anchor gate refresh remained `FAIL` with `5/5` hard-fail seeds, `3` critical threshold misses, and `8` non-critical threshold misses.
- Validation guards passed: registry sync (`13/13`), registry schema (`20/20`), registry invariants (`23/23`), registry directionality (`95/95`), runtime parameters (`18/18`), baseline regression (`19/19`).
- Generated docs checks passed: parameter reference and registry docs are up to date.

Decision: Gap 5 remains `structure-limited` with refreshed evidence; no tuning or model-structure edits were applied in this bundle.
