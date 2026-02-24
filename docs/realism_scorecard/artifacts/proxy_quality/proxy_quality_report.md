# Proxy Quality Audit

Generated: 2026-02-24T03:04:49Z

## Summary
- Total metrics audited: `33`
- Risk bands: high=`10`, medium=`3`, low=`20`
- Confidence distribution: `high=7, low=6, medium=20`

## Highest-Risk Metric Mappings
| rank | metric_id | set | confidence | risk_score | reasons | anchor_pass_fraction | seed_cv |
|---:|---|---|---|---:|---|---:|---:|
| 1 | anchor.labor.unemployment_u6_like | anchor | low | 18.0 | confidence_low, proxy_mapping, backcast_mapping, short_window_lt_10y, anchor_zero_pass_fraction, high_cross_seed_variability | 0.0 | 0.2783 |
| 2 | anchor.housing.price_to_income_proxy | anchor | low | 14.0 | confidence_low, derived_source_mapping, proxy_mapping, short_window_lt_10y, anchor_zero_pass_fraction | 0.0 | 0.0927 |
| 3 | anchor.firm.establishment_count_proxy | anchor | low | 13.0 | confidence_low, proxy_mapping, annual_source_frequency, short_window_lt_10y, anchor_zero_pass_fraction | 0.0 | 0.0499 |
| 4 | anchor.fiscal.debt_to_gdp | anchor | medium | 11.0 | confidence_medium, derived_source_mapping, short_window_lt_10y, anchor_zero_pass_fraction, high_cross_seed_variability | 0.0 | 0.5097 |
| 5 | anchor.output.nominal_gdp_level | anchor | medium | 11.0 | confidence_medium, proxy_mapping, short_window_lt_10y, anchor_zero_pass_fraction, high_cross_seed_variability | 0.0 | 0.4789 |
| 6 | anchor.output.real_gdp_level | anchor | medium | 11.0 | confidence_medium, proxy_mapping, short_window_lt_10y, anchor_zero_pass_fraction, high_cross_seed_variability | 0.0 | 0.479 |
| 7 | anchor.credit.bank_loans_stock | anchor | medium | 10.0 | confidence_medium, proxy_mapping, short_window_lt_10y, anchor_low_pass_fraction, high_cross_seed_variability | 0.2 | 0.295 |
| 8 | path.housing.price_to_income_proxy_mean | path | low | 10.0 | confidence_low, derived_source_mapping, proxy_mapping | - | - |
| 9 | path.firm.business_applications_mean | path | low | 9.0 | confidence_low, proxy_mapping, late_start_window | - | - |
| 10 | path.firm.establishment_count_mean | path | low | 9.0 | confidence_low, proxy_mapping, annual_source_frequency | - | - |
| 11 | anchor.labor.nominal_hourly_wage | anchor | medium | 8.0 | confidence_medium, proxy_mapping, short_window_lt_10y, anchor_zero_pass_fraction | 0.0 | 0.0374 |
| 12 | anchor.labor.unemployment_u3 | anchor | high | 7.0 | short_window_lt_10y, anchor_zero_pass_fraction, high_cross_seed_variability | 0.0 | 0.5691 |

## Recommended Next Focus
- `anchor.labor.unemployment_u6_like`: Replace backcast with reconstructed or archival pre-1994 broad-underutilization series.
- `anchor.housing.price_to_income_proxy`: Replace index-ratio affordability proxy with direct house-price to household-income mapping.
- `anchor.firm.establishment_count_proxy`: Upgrade to establishment birth/death and stock series aligned with simulator firm semantics.
- `anchor.fiscal.debt_to_gdp`: Document and validate derived transform against an independently reproducible benchmark.
- `anchor.output.nominal_gdp_level`: Add mapping evidence and validate source-window coverage against metric semantics.