# Gap 5 Classification Semantics Review

Date: 2026-02-22
Generated: 20260222T234635Z
Gap: `gap5_price_output_deflation`

## Purpose
Resolve classification drift introduced by the Gap 5 diagnostic runner, where rerun artifacts emitted `rule-limited` while retained Phase 5 backlog/slice artifacts remained `structure-limited`.

## Review Scope
- Runner logic: `scripts/realism_scorecard/structure_gap/diagnose_gap5_price_output.jl`
- Existing retained classification artifacts:
  - `docs/STRUCTURE_GAP_DIAGNOSIS_PLAN.md`
  - `docs/realism_scorecard/STRUCTURE_GAP_BACKLOG.md`
  - `docs/realism_scorecard/PHASE6_SLICE_PLAN_PRICE_OUTPUT.md`
- Fresh rerun evidence:
  - `docs/realism_scorecard/artifacts/structure_gap/price_output_transmission_trace_20260222T234339.csv`
  - `docs/realism_scorecard/artifacts/structure_gap/deflation_instability_envelope.md`

## Findings
1. The prior runner branch could classify as `rule-limited` when uplift magnitudes were large enough, even if seed-level joint closure remained `0/5` and instability-envelope behavior persisted.
2. Instability-envelope semantics in the memo used thresholds:
   - Deflation slump: `inflation_yoy_pct < -1.0` and `real_gdp_proxy < 60000`
   - Nominal overshoot: `inflation_yoy_pct > 3.2` or `nominal_gdp > 12000`
3. The runner classification initially used a different overshoot proxy (`inflation_yoy_pct > 4.0` via `overshoot_regime`), creating semantic drift.
4. After alignment, the refreshed memo reports:
   - `0/5` joint Year-40 closure for every scenario
   - Maximum deflation-slump month share: `0.512`
   - Maximum nominal-overshoot month share: `0.255`
   - Classification: `structure-limited`

## Decision
- Final Gap 5 classification is **`structure-limited`**.
- No cascade reclassification of backlog/slice artifacts is required.
- Runner semantics are now aligned with retained Phase 5 decision logic.

## Implementation Note
The runner now prioritizes `structure-limited` when all bounded scenarios have zero joint closure and instability-envelope traversal remains material in both deflation and overshoot regions.
