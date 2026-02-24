# Realism Scorecard Open Questions

Status: Active
Last updated: 2026-02-24

## High-Impact Open Questions

1. U6 pre-1994 anchor representation
- Current state: `anchor.labor.unemployment_u6_like` now uses reconstructed broad underutilization (`UNRATE + involuntary part-time share`) with overlap-calibrated offset, replacing fixed-spread backcast.
- Residual risk: pre-1994 marginally-attached workers are still not directly observed in this construction.
- Next improvement: evaluate archival annual broad-underutilization tabulations to reduce remaining reconstruction uncertainty.

2. Firm stock/churn historical fidelity
- Current state: firm stock and entry-flow mappings now use Census BDS (`ESTAB`, `ESTABS_ENTRY`) with full 1986+ coverage.
- Residual risk: simulator maps firms (not establishments), so one-to-many establishment semantics still need explicit crosswalk assumptions.
- Next improvement: add BDS establishment exits and net-change consistency checks directly into path audit.

3. Housing affordability denominator quality
- Current state: affordability mapping now uses direct ratio `MSPUS / MEHOINUSA646N`.
- Residual risk: numerator is quarterly and denominator annual; current join uses annual observation overlap.
- Next improvement: implement annualized numerator harmonization (for example quarterly annual-mean rollup) before ratio construction.

4. Credit-cycle stress comparability
- Current state: credit cycle uses BUSLOANS growth volatility and drawdown metrics.
- Risk: metric includes structural/definition shifts and may overstate volatility in annualized terms.
- Needed improvement: evaluate alternative credit aggregates and smoothing windows for crisis comparability.

5. Direct simulator mapping coverage gaps
- Current state: several simulator metric mappings are `derived.*` placeholders pending dedicated extraction functions.
- Risk: gate automation can drift if derivations are interpreted differently across scripts.
- Needed improvement: implement explicit scorecard extraction functions in one canonical evaluation script.

## Backlog Entries (Next Pass)

- `backlog.scorecard.u6_reconstruction`: quantify residual gap from missing marginally-attached pre-1994 component.
- `backlog.scorecard.firm_churn_data_upgrade`: add BDS establishment exits and churn-balance checks.
- `backlog.scorecard.affordability_denominator_upgrade`: add annual harmonization for quarterly house-price numerator.
- `backlog.scorecard.credit_cycle_metric_stabilization`: test smoothing/aggregation alternatives for BUSLOANS-based volatility.
- `backlog.scorecard.simulator_metric_extractor`: consolidate `derived.*` mappings into executable contract evaluator.

## Review Notes

- Internal plausibility pass completed for target magnitudes and band widths.
- Remaining items above are data-quality and mapping-quality upgrades rather than missing contract coverage.
- Phase 8 audit command (`scripts/realism_scorecard/audit_proxy_quality.jl`) now generates ranked weakness artifacts at `docs/realism_scorecard/artifacts/proxy_quality/`.
