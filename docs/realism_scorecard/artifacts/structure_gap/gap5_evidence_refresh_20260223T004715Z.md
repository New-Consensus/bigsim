# Gap 5 Evidence Refresh (20260223T004715Z)

## Scope
- Gap ID: `gap5_price_output_deflation`
- Mode: Diagnostic-only evidence refresh (no parameter tuning, no structure implementation)
- Tier/scale: calibration (`20000` households, `920` firms)
- Seeds: `42, 123, 456, 789, 101112`

## Commands Run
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

## Evidence Artifacts Updated
- `docs/realism_scorecard/artifacts/structure_gap/price_output_transmission_trace_20260223T004019.csv`
- `docs/realism_scorecard/artifacts/structure_gap/deflation_instability_envelope.md`
- `docs/realism_scorecard/artifacts/anchor_gate/anchor_gate_results.json`
- `docs/realism_scorecard/artifacts/anchor_gate/anchor_gate_results.csv`
- `docs/realism_scorecard/artifacts/anchor_gate/anchor_gate_summary.md`

## Exact Results
- Gap 5 diagnostic batch completed all `25` scenario/seed runs and emitted classification `structure-limited`.
- Deflation envelope refreshed (`Generated: 2026-02-23T00:43:15Z`) with joint Year-40 closure `0/5` seeds in every scenario.
- Strict anchor gate refreshed (`Generated: 2026-02-23T00:44:38Z`) and remained `FAIL` with `5/5` hard-fail seeds, `3` critical misses, and `8` non-critical misses.
- Validation guards passed:
  - Registry sync `13/13`
  - Registry schema `20/20`
  - Registry invariants `23/23`
  - Registry directionality `95/95`
  - Runtime parameter tests `18/18`
  - Baseline regression `19/19`
- Generated docs checks passed: parameter reference and registry generated docs were both up to date.

## Classification Decision
- `structure-limited` (retained).

Rationale:
1. Orthogonal bounded probes still produce no joint Year-40 closure across inflation/output anchors at seed level.
2. Refreshed instability envelope continues to traverse both deflation-slump and overshoot regions before closure.
3. Behavior pattern matches prior retained Gap 5 diagnosis; no evidence shift toward parameter-limited or rule-limited.
