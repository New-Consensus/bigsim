# Realism Scorecard Open Questions

Status: Active
Last updated: 2026-02-21

## High-Impact Open Questions

1. U6 pre-1994 anchor representation
- Current state: `anchor.labor.unemployment_u6_like` uses a U3+spread backcast proxy.
- Risk: backcast may under/overstate true 1986 broad underutilization.
- Needed improvement: identify a historical labor-underutilization series or validated reconstruction method spanning 1986.

2. Firm stock/churn historical fidelity
- Current state: firm stock proxy uses `USNUM`; churn proxy uses `BABATOTALSAUS` (post-2004 only).
- Risk: proxy coverage and series definitions may not match simulator entry/exit semantics.
- Needed improvement: integrate establishment birth/death or BED/BDS-like flow series with stable pre-2000 coverage.

3. Housing affordability denominator quality
- Current state: affordability proxy uses `USSTHPI / COMPRNFB`.
- Risk: compensation index denominator may diverge from household-income concept.
- Needed improvement: migrate to direct house-price-to-household-income historical pairing (or robust stitched proxy with evidence).

4. Credit-cycle stress comparability
- Current state: credit cycle uses BUSLOANS growth volatility and drawdown metrics.
- Risk: metric includes structural/definition shifts and may overstate volatility in annualized terms.
- Needed improvement: evaluate alternative credit aggregates and smoothing windows for crisis comparability.

5. Direct simulator mapping coverage gaps
- Current state: several simulator metric mappings are `derived.*` placeholders pending dedicated extraction functions.
- Risk: gate automation can drift if derivations are interpreted differently across scripts.
- Needed improvement: implement explicit scorecard extraction functions in one canonical evaluation script.

## Backlog Entries (Next Pass)

- `backlog.scorecard.u6_reconstruction`: replace U6 backcast with stronger historical method.
- `backlog.scorecard.firm_churn_data_upgrade`: add richer establishment birth/death source map.
- `backlog.scorecard.affordability_denominator_upgrade`: move from compensation index to household-income-aligned denominator.
- `backlog.scorecard.credit_cycle_metric_stabilization`: test smoothing/aggregation alternatives for BUSLOANS-based volatility.
- `backlog.scorecard.simulator_metric_extractor`: consolidate `derived.*` mappings into executable contract evaluator.

## Review Notes

- Internal plausibility pass completed for target magnitudes and band widths.
- Remaining items above are data-quality and mapping-quality upgrades rather than missing contract coverage.
- Phase 8 audit command (`scripts/realism_scorecard/audit_proxy_quality.jl`) now generates ranked weakness artifacts at `docs/realism_scorecard/artifacts/proxy_quality/`.
