# Gap 5 Evidence Refresh (2026-02-23T00:04:50Z)

Scope: Phase 5 Gap 5 price-output deflation diagnostics refresh (diagnostic-only; no tuning or structure edits).
Gap ID: `gap5_price_output_deflation`

## Commands

1. `git status --short --branch`
2. `sed -n '1,260p' AGENTS.md`
3. `sed -n '1,320p' docs/STRUCTURE_GAP_DIAGNOSIS_PLAN.md`
4. `sed -n '1,260p' docs/PHASE_2_EVALUATION_REPORT.md`
5. `sed -n '1,260p' docs/realism_scorecard/artifacts/anchor_gate/anchor_gate_summary.md`
6. `julia --project=. scripts/realism_scorecard/structure_gap/diagnose_gap5_price_output.jl`
7. `julia --project=. scripts/realism_scorecard/fetch_historical_series.jl --strict`
8. `julia --project=. scripts/realism_scorecard/build_scorecard_snapshot.jl --strict`
9. `julia --project=. scripts/realism_scorecard/evaluate_anchor_gate.jl --strict`
10. `julia --project=. test/test_registry_sync.jl`
11. `julia --project=. test/test_registry_schema.jl`
12. `julia --project=. test/test_registry_invariants.jl`
13. `julia --project=. test/test_registry_directionality.jl`
14. `julia --project=. test/test_runtime_parameters.jl`
15. `julia --project=. test/test_baseline_regression.jl`
16. `CHECK=1 julia --project=. scripts/generate_parameter_reference.jl`
17. `CHECK=1 julia --project=. scripts/registry/generate_registry_docs.jl`
18. `scripts/ci/check_generated_docs.sh`

## Exact Results

- Gap 5 rerun completed all `25` scenario/seed runs at calibration tier (`20000` households, `920` firms; seeds `42,123,456,789,101112`).
- New transmission trace artifact:
  - `docs/realism_scorecard/artifacts/structure_gap/price_output_transmission_trace_20260222T235829.csv`
- `deflation_instability_envelope.md` refreshed and runner classification remained `structure-limited`.
- Strict anchor gate refresh remained `FAIL`.
- Guard/test results:
  - Registry sync: `13/13` pass
  - Registry schema: `20/20` pass
  - Registry invariants: `23/23` pass
  - Registry directionality: `95/95` pass
  - Runtime parameters: `18/18` pass
  - Baseline regression: `19/19` pass
- Generated docs checks:
  - Parameter reference up to date
  - Registry generated docs up to date
  - Docs freshness script passed

## Decision

Classification retained: `structure-limited` (no reclassification; evidence refresh only).

## Notes

No updates were made to model parameters, target bands, thresholds, or structure implementation logic.
