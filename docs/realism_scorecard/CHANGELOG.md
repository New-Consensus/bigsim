# Realism Scorecard Changelog

## 2026-02-21

### Added

- Created `docs/realism_scorecard/HISTORICAL_SCORECARD_CONTRACT.md` with first-pass governance conventions, anchor/path tables, and explicit proxy notes.
- Created `docs/realism_scorecard/SOURCE_MAP.md` with source catalog, cadence assumptions, and metric mapping formulas.
- Created `docs/realism_scorecard/SEED_BATCH_POLICY.md` with tiered seed policy and verdict logic.
- Added expanded source coverage and metric families for wage, firm, housing-affordability, and credit-cycle realism checks:
  - `src.fred.nominal_hourly_wage`, `src.fred.compensation_per_hour`, `src.fred.business_count_proxy`, `src.fred.business_applications`, `src.fred.bank_loans`, `src.fred.mortgage_rate_30y`.
- Added full required anchor/path metric coverage in machine-readable YAML:
  - anchor table: 12 metrics
  - path table: 21 metrics
- Added new scorecard statistic support in snapshot builder:
  - `percentile_*`, `yoy_std`, `slope_annualized`, `drawdown_max_pct`, `growth_annualized_std`
  - optional affine transforms for backcast proxy metrics.

### Changed

- Filled `target_value`, `acceptable_min`, and `acceptable_max` for all current metrics in:
  - `docs/realism_scorecard/data/anchor_metrics.yaml`
  - `docs/realism_scorecard/data/path_metrics.yaml`
- Added explicit unit-scaling fields to derived debt/GDP metric definitions in anchor and path YAML.
- Updated `docs/realism_scorecard/data/seed_batch_policy.yaml` from placeholder wording to active policy wording and added explicit hard-fail conditions.
- Populated registry linkages (`rule_ids`, `param_ids`, `invariant_ids`, `evidence_ids`) for all scorecard metrics.
- Updated hard-gated critical metrics to include participation, inflation, and real-growth checks.
- Updated contract/source-map docs to match expanded machine-readable coverage.

### Fixed

- Updated `scripts/realism_scorecard/build_scorecard_snapshot.jl` derived-ratio evaluation to apply component scaling (`numerator_scale`, `denominator_scale`) so mixed-unit ratios (millions vs billions) are computed correctly.

### Validation Run

- Re-ran historical fetch and snapshot scripts after updates:
  - `julia --project=. scripts/realism_scorecard/fetch_historical_series.jl`
  - `julia --project=. scripts/realism_scorecard/build_scorecard_snapshot.jl`
- Re-ran strict variants after expansion:
  - `julia --project=. scripts/realism_scorecard/fetch_historical_series.jl --strict`
  - `julia --project=. scripts/realism_scorecard/build_scorecard_snapshot.jl --strict`
