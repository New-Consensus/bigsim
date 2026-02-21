# Realism Scorecard Changelog

## 2026-02-21

### Added

- Created `docs/realism_scorecard/HISTORICAL_SCORECARD_CONTRACT.md` with first-pass governance conventions, anchor/path tables, and explicit proxy notes.
- Created `docs/realism_scorecard/SOURCE_MAP.md` with source catalog, cadence assumptions, and metric mapping formulas.
- Created `docs/realism_scorecard/SEED_BATCH_POLICY.md` with tiered seed policy and verdict logic.

### Changed

- Filled `target_value`, `acceptable_min`, and `acceptable_max` for all current metrics in:
  - `docs/realism_scorecard/data/anchor_metrics.yaml`
  - `docs/realism_scorecard/data/path_metrics.yaml`
- Added explicit unit-scaling fields to derived debt/GDP metric definitions in anchor and path YAML.
- Updated `docs/realism_scorecard/data/seed_batch_policy.yaml` from placeholder wording to active policy wording and added explicit hard-fail conditions.

### Fixed

- Updated `scripts/realism_scorecard/build_scorecard_snapshot.jl` derived-ratio evaluation to apply component scaling (`numerator_scale`, `denominator_scale`) so mixed-unit ratios (millions vs billions) are computed correctly.

### Validation Run

- Re-ran historical fetch and snapshot scripts after updates:
  - `julia --project=. scripts/realism_scorecard/fetch_historical_series.jl`
  - `julia --project=. scripts/realism_scorecard/build_scorecard_snapshot.jl`
