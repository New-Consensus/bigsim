# Historical Scorecard Contract

Status: Active (Phase 1C/1D first-pass)
Version: 0.1.0
Owner: Core simulator team
Last updated: 2026-02-21

## Purpose

This contract defines machine-readable realism targets for:

1. 1986 anchor alignment.
2. 40-year path realism.
3. Seed-batch acceptance logic.

This revision covers the current scorecard metric set (6 anchor metrics, 6 path metrics).

## Governance Conventions

### Metric IDs

- Anchor metrics: `anchor.<domain>.<metric>`
- Path metrics: `path.<domain>.<metric>`

### Units and Normalization

- `percent`: percentage points (for example `7.0` means 7%).
- `ratio`: unitless fraction in `[0, +inf)` (for example `0.4576` = 45.76%).
- `chained_2017_usd_billions`: BEA real GDP units from `GDPC1`.
- `index_1982_84_100`: CPI base index units from `CPIAUCSL`.

### Allowed Band Types

- Level band (point/mean with min/max).
- Trend/slope band.
- Volatility band.
- Event-frequency/event-severity band.

### Confidence Labels

- `high`: direct source metric with minimal transform.
- `medium`: transformed or proxy mapping with explicit assumptions.
- `low`: weak proxy or partial-coverage mapping.

### Proxy-Accepted Policy

Proxy metrics are allowed only when:

1. The exact historical concept is unavailable in the simulator output.
2. The proxy formula and limitations are stated explicitly.
3. Confidence is marked `medium` or `low`.

## Anchor Contract (1986)

Default anchor evaluation settings:

- Population scale: `N_HOUSEHOLDS=20000`, `N_FIRMS=920`.
- Default seed: `42`.
- Evaluation window: `1986-01-01` through `1986-12-31`.
- Fail severities: `P0` critical, `P1` important, `P2` advisory.

| Metric ID | Historical Target | Acceptable Band | Units | Source / Transform | Simulator Mapping | Confidence | Severity | Notes |
|---|---:|---:|---|---|---|---|---|---|
| `anchor.labor.unemployment_u3` | 7.0000 | 6.3 - 7.7 | percent | `src.fred.unrate`, annual mean (1986) | `history.unemployment_rate_u3` | high | P0 | Direct historical anchor. |
| `anchor.labor.participation` | 65.2417 | 64.5 - 66.0 | percent | `src.fred.civpart`, annual mean (1986) | `history.labor_force_participation` | high | P0 | Direct historical anchor. |
| `anchor.prices.cpi_level` | 109.6917 | 105.0 - 115.0 | index_1982_84_100 | `src.fred.cpi`, annual mean (1986) | `derived.price_index_proxy` | medium | P1 | Proxy mapping; simulator price units are internal. |
| `anchor.output.real_gdp_level` | 8832.6113 | 8200.0 - 9500.0 | chained_2017_usd_billions | `src.fred.real_gdp`, annual mean (1986) | `derived.real_gdp_proxy` | medium | P1 | Proxy mapping to simulator activity scale. |
| `anchor.fiscal.debt_to_gdp` | 0.4576 | 0.40 - 0.52 | ratio | `src.fred.federal_debt` / `src.fred.nominal_gdp` with scale normalization (`millions` over `billions*1000`) | `history.government_debt_to_gdp` | medium | P0 | Explicit unit-scale transform in YAML components. |
| `anchor.housing.homeownership_rate` | 63.7750 | 62.5 - 65.0 | percent | `src.fred.homeownership`, annual mean (1986) | `history.homeownership_rate` | high | P1 | Direct anchor level. |

## Path Contract (1986-2025)

Measurement policy:

- Historical window: `1986-01-01` through `2025-12-31`.
- Simulation warmup policy for path gates: discard first 240 months for long-run metrics.
- Non-timing-specific matching: crisis date alignment is not required; distributional shape is required.

Crisis/event interpretation rules:

- Evaluate crash severity via peak metrics and drawdown bands.
- Evaluate crash plausibility via frequency and tail behavior over the full window.
- Do not require exact historical event timestamps.

| Metric ID | Statistic | Historical Target | Acceptable Band | Units | Source / Transform | Simulator Mapping | Confidence | Severity | Notes |
|---|---|---:|---:|---|---|---|---|---|---|
| `path.labor.unemployment_u3_mean` | mean | 5.7077 | 4.8 - 6.6 | percent | `src.fred.unrate`, mean | `history.unemployment_rate_u3` | high | P0 | Long-run labor slack baseline. |
| `path.labor.unemployment_u3_peak` | max | 14.8000 | 12.0 - 16.5 | percent | `src.fred.unrate`, max | `history.unemployment_rate_u3` | high | P0 | Peak severity; date-agnostic. |
| `path.prices.inflation_yoy_mean` | yoy_mean | 2.8134 | 2.0 - 3.6 | percent | `src.fred.cpi`, mean of YoY rates | `derived.inflation_yoy_proxy` | medium | P1 | Derived from CPI t/t-12 transform. |
| `path.output.real_gdp_growth_mean` | growth_annualized_mean | 2.6725 | 1.8 - 3.4 | percent | `src.fred.real_gdp`, annualized quarterly growth mean | `derived.real_gdp_growth_annualized` | medium | P1 | Captures long-run growth tendency. |
| `path.fiscal.debt_to_gdp_level` | mean | 0.7833 | 0.65 - 0.95 | ratio | debt/GDP derived ratio with explicit unit scales | `history.government_debt_to_gdp` | medium | P0 | Mean level constraint over full path window. |
| `path.housing.homeownership_mean` | mean | 65.7225 | 63.5 - 68.0 | percent | `src.fred.homeownership`, mean | `history.homeownership_rate` | medium | P1 | Broad housing tenure path check. |

## Registry Linkage Status

- Registry link fields exist in scorecard YAML for each metric.
- Current status: placeholders (`[]`) pending Phase 1F linkage review.
- Requirement for next pass: add `param.*`, `rule.*`, `inv.*`, and `ev.*` IDs where applicable.

## Known Gaps (Remaining Required Metrics)

The long-term plan includes additional required metrics (for example U6-like underutilization, nominal GDP anchor/path decomposition, wage-level and wage-trend metrics, firm churn metrics, housing affordability stress metrics, credit-cycle stress metrics). These remain open and are tracked in `docs/HISTORICAL_SCORECARD_CONTRACT_PLAN.md`.
