# Realism Scorecard Scaffold

This folder hosts the machine-readable realism scorecard contract data and generated snapshots.

## Purpose

The scorecard defines historical targets for:

1. 1986 anchor realism.
2. 40-year path realism.
3. Seed-batch acceptance policy.

## Directory Layout

- `data/source_map.yaml`
  - Canonical mapping from scorecard metrics to external historical data series.
- `data/anchor_metrics.yaml`
  - Anchor metrics and target bands.
- `data/path_metrics.yaml`
  - Path metrics and target bands/statistics.
- `data/seed_batch_policy.yaml`
  - Batch pass/fail policy for stochastic runs.
- `HISTORICAL_SCORECARD_CONTRACT.md`
  - Human-readable contract with anchor/path tables and governance notes.
- `SOURCE_MAP.md`
  - Human-readable source catalog and transform notes.
- `SEED_BATCH_POLICY.md`
  - Human-readable gate policy and escalation logic.
- `METRIC_DICTIONARY.md`
  - ID-level definitions for all active scorecard metrics.
- `OPEN_QUESTIONS.md`
  - Backlog and known weak-proxy areas for next realism passes.
- `artifacts/`
  - Generated output snapshots and manifests.

## First-Pass Scripts

- `scripts/realism_scorecard/fetch_historical_series.jl`
  - Fetches historical source series defined in `source_map.yaml` (`fred` + `census_bds`).
  - Enforces source freshness/history policy from `source_map.yaml` in strict mode.
  - Saves raw payloads + normalized JSON artifacts with traceability metadata.
- `scripts/realism_scorecard/build_scorecard_snapshot.jl`
  - Computes observed historical values/statistics against anchor/path templates.
  - Enforces metric-window coverage checks; low-coverage mappings fail in strict mode.
  - Emits JSON snapshots for review and future gate integration.
- `scripts/realism_scorecard/audit_proxy_quality.jl`
  - Audits anchor/path metric mappings and ranks weakest proxy surfaces.
  - Emits `proxy_quality_report.json` and `proxy_quality_report.md` for Phase 8 triage.

## Notes

1. This scaffold is intentionally lightweight and deterministic.
2. Keep source freshness/traceability metadata current when adding series.
3. Keep formulas and assumptions explicit in YAML fields.
