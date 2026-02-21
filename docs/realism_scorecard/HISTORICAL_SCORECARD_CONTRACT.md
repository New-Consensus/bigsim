# Historical Scorecard Contract

Status: Active (Phase 1A-1F implementation pass)
Version: 0.2.0
Owner: Core simulator team
Last updated: 2026-02-21

## Purpose

This contract defines machine-readable realism targets for:

1. 1986 anchor alignment.
2. 40-year path realism.
3. Seed-batch acceptance logic.
4. Registry-linked diagnostics for tuning vs structural-gap decisions.

Machine-readable contract tables live in:

- `docs/realism_scorecard/data/anchor_metrics.yaml`
- `docs/realism_scorecard/data/path_metrics.yaml`
- `docs/realism_scorecard/data/seed_batch_policy.yaml`

## Governance Conventions

### Metric IDs

- Anchor metrics: `anchor.<domain>.<metric>`
- Path metrics: `path.<domain>.<metric>`

### Units and Normalization

- `percent`: percentage points.
- `ratio`: unitless fraction.
- `annualized_percent`: annualized growth in percentage points.
- `percent_drawdown`: peak-to-trough decline in percent.
- `ratio_per_year`: slope in ratio units per year.
- `percent_points_per_year`: slope in pp/year.
- `chained_2017_usd_billions`, `current_usd_billions`, `current_usd_per_hour`, and proxy index units.

### Allowed Band Types

- Level band.
- Trend/slope band.
- Volatility band.
- Crisis-tail/event-severity band.

### Confidence Labels

- `high`: direct source metric with minimal transform.
- `medium`: transformed/proxy mapping with explicit assumptions.
- `low`: weak proxy or limited-coverage series.

### Proxy Policy

Proxy metrics are accepted only when:

1. Exact historical concepts are unavailable in simulator outputs or source history windows.
2. Transform formulas and limitations are explicit.
3. Confidence is set to `medium` or `low`.

## Anchor Contract (1986)

Default anchor evaluation settings:

- Population scale: `N_HOUSEHOLDS=20000`, `N_FIRMS=920`.
- Default seed: `42`.
- Evaluation window: `1986-01-01` through `1986-12-31`.
- Fail severities: `P0` critical, `P1` important, `P2` advisory.

| Metric ID | Historical Target | Acceptable Band | Units | Source ID | Simulator Mapping | Confidence | Severity |
|---|---:|---:|---|---|---|---|---|
| `anchor.labor.unemployment_u3` | 7.0 | 6.3 - 7.7 | `percent` | `src.fred.unrate` | `history.unemployment_rate_u3` | `high` | `P0` |
| `anchor.labor.unemployment_u6_like` | 11.4781 | 9.5 - 13.5 | `percent` | `src.fred.unrate` | `history.unemployment_rate_u6` | `low` | `P1` |
| `anchor.labor.participation` | 65.2417 | 64.5 - 66.0 | `percent` | `src.fred.civpart` | `history.labor_force_participation` | `high` | `P0` |
| `anchor.prices.inflation_yoy` | 1.9503 | 1.0 - 3.2 | `percent` | `src.fred.cpi` | `derived.inflation_yoy_from_history_avg_price` | `medium` | `P1` |
| `anchor.output.real_gdp_level` | 8832.6113 | 8200.0 - 9500.0 | `chained_2017_usd_billions` | `src.fred.real_gdp` | `history.gdp_real_proxy` | `medium` | `P1` |
| `anchor.output.nominal_gdp_level` | 4579.6325 | 4300.0 - 4850.0 | `current_usd_billions` | `src.fred.nominal_gdp` | `history.gdp_nominal_proxy` | `medium` | `P1` |
| `anchor.fiscal.debt_to_gdp` | 0.4576 | 0.4 - 0.52 | `ratio` | `derived.debt_to_gdp.federal` | `history.government_debt_to_gdp` | `medium` | `P0` |
| `anchor.labor.nominal_hourly_wage` | 8.9242 | 8.0 - 9.8 | `current_usd_per_hour` | `src.fred.nominal_hourly_wage` | `history.avg_wage` | `medium` | `P1` |
| `anchor.firm.establishment_count_proxy` | 14170.25 | 13000.0 - 15500.0 | `establishments_thousands` | `src.fred.business_count_proxy` | `history.active_firm_count` | `low` | `P1` |
| `anchor.housing.homeownership_rate` | 63.775 | 62.5 - 65.0 | `percent` | `src.fred.homeownership` | `history.homeownership_rate` | `high` | `P1` |
| `anchor.housing.price_to_income_proxy` | 1.8183 | 1.4 - 2.3 | `ratio` | `derived.house_price_to_compensation_ratio` | `history.home_price_to_income` | `low` | `P1` |
| `anchor.credit.bank_loans_stock` | 513.3189 | 430.0 - 600.0 | `current_usd_billions` | `src.fred.bank_loans` | `history.bank_loans` | `medium` | `P1` |

## Path Contract (1986-2025)

Measurement policy:

- Historical window: `1986-01-01` through `2025-12-31` unless metric-specific windows override.
- Simulation warmup policy for path gates: discard first 240 months for long-run metrics.
- Non-timing-specific matching: crisis date alignment is not required; distributional shape is required.

Crisis/event interpretation rules:

- Evaluate crash severity via peak metrics and drawdown bands.
- Evaluate crash plausibility via percentile-tail and volatility behavior.
- Do not require exact historical event timestamps.

| Metric ID | Historical Target | Acceptable Band | Units | Source ID | Simulator Mapping | Confidence | Severity |
|---|---:|---:|---|---|---|---|---|
| `path.labor.unemployment_u3_mean` | 5.7077 | 4.8 - 6.6 | `percent` | `src.fred.unrate` | `history.unemployment_rate_u3` | `high` | `P0` |
| `path.labor.unemployment_u3_percentile_90` | 8.02 | 7.0 - 9.6 | `percent` | `src.fred.unrate` | `history.unemployment_rate_u3` | `high` | `P1` |
| `path.labor.unemployment_u3_peak` | 14.8 | 12.0 - 16.5 | `percent` | `src.fred.unrate` | `history.unemployment_rate_u3` | `high` | `P0` |
| `path.labor.unemployment_u3_percentile_95` | 9.12 | 7.8 - 10.9 | `percent` | `src.fred.unrate` | `history.unemployment_rate_u3` | `high` | `P1` |
| `path.prices.inflation_yoy_mean` | 2.7917 | 2.0 - 3.6 | `percent` | `src.fred.cpi` | `derived.inflation_yoy_from_history_avg_price` | `medium` | `P1` |
| `path.prices.inflation_yoy_std` | 1.6 | 0.9 - 2.8 | `percent` | `src.fred.cpi` | `derived.inflation_yoy_volatility` | `medium` | `P1` |
| `path.output.real_gdp_growth_mean` | 2.6725 | 1.8 - 3.4 | `annualized_percent` | `src.fred.real_gdp` | `derived.real_gdp_growth_annualized` | `medium` | `P1` |
| `path.output.real_gdp_drawdown_max_pct` | 9.0894 | 6.0 - 12.5 | `percent_drawdown` | `src.fred.real_gdp` | `derived.real_gdp_drawdown_max_pct` | `medium` | `P1` |
| `path.output.nominal_gdp_growth_mean` | 5.1258 | 3.8 - 6.8 | `annualized_percent` | `src.fred.nominal_gdp` | `derived.nominal_gdp_growth_annualized` | `medium` | `P1` |
| `path.fiscal.debt_to_gdp_level` | 0.7833 | 0.65 - 0.95 | `ratio` | `derived.debt_to_gdp.federal` | `history.government_debt_to_gdp` | `medium` | `P0` |
| `path.fiscal.debt_to_gdp_slope_annual` | 0.02 | 0.005 - 0.04 | `ratio_per_year` | `derived.debt_to_gdp.federal` | `derived.government_debt_to_gdp_slope_annual` | `medium` | `P1` |
| `path.labor.wage_nominal_growth_mean` | 3.3079 | 2.0 - 5.0 | `annualized_percent` | `src.fred.nominal_hourly_wage` | `derived.avg_wage_growth_annualized` | `medium` | `P1` |
| `path.labor.participation_slope_annual` | -0.132 | -0.25 - -0.02 | `percent_points_per_year` | `src.fred.civpart` | `derived.labor_force_participation_slope_annual` | `medium` | `P1` |
| `path.firm.establishment_count_mean` | 8412.3741 | 7000.0 - 9800.0 | `establishments_thousands` | `src.fred.business_count_proxy` | `history.active_firm_count` | `low` | `P1` |
| `path.firm.business_applications_mean` | 287013.6783 | 200000.0 - 450000.0 | `count` | `src.fred.business_applications` | `derived.firm_entry_flow_level_proxy` | `low` | `P2` |
| `path.housing.homeownership_mean` | 65.7225 | 63.5 - 68.0 | `percent` | `src.fred.homeownership` | `history.homeownership_rate` | `medium` | `P1` |
| `path.housing.price_to_income_proxy_mean` | 3.3726 | 2.6 - 4.3 | `ratio` | `derived.house_price_to_compensation_ratio` | `history.home_price_to_income` | `low` | `P1` |
| `path.housing.mortgage_rate_mean` | 6.4399 | 4.0 - 9.0 | `percent` | `src.fred.mortgage_rate_30y` | `history.mortgage_rate` | `medium` | `P2` |
| `path.credit.bank_loans_growth_mean` | 5.5389 | 3.0 - 9.0 | `annualized_percent` | `src.fred.bank_loans` | `derived.bank_loans_growth_annualized` | `medium` | `P1` |
| `path.credit.bank_loans_growth_std` | 21.9555 | 14.0 - 30.0 | `annualized_percent` | `src.fred.bank_loans` | `derived.bank_loans_growth_volatility_annualized` | `medium` | `P1` |
| `path.credit.bank_loans_drawdown_max_pct` | 25.314 | 15.0 - 35.0 | `percent_drawdown` | `src.fred.bank_loans` | `derived.bank_loans_drawdown_max_pct` | `medium` | `P1` |

## Registry Linkage Status

- Registry-link fields (`rule_ids`, `param_ids`, `invariant_ids`, `evidence_ids`) are now populated for all scorecard metrics in anchor/path YAML.
- Linkage validation was run against registry datasets to confirm referenced IDs exist.
- High-impact metrics with weak proxies are listed in `docs/realism_scorecard/OPEN_QUESTIONS.md` for follow-on refinement.

## Remaining Caveats

1. U6 1986 anchor is a backcast proxy (pre-1994 direct U6 history unavailable).
2. Firm stock/churn metrics use low-confidence proxy series and should be upgraded with richer establishment/birth-death data.
3. Affordability proxy uses index-ratio transforms; a direct house-price-to-household-income historical pair is preferred for Phase 2.
