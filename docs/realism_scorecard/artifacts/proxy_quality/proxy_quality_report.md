# Proxy Quality Audit

Generated: 2026-02-24T03:20:34Z

## Summary
- Total metrics audited: `33`
- Risk bands: high=`5`, medium=`5`, low=`23`
- Confidence distribution: `high=7, medium=26`

## Highest-Risk Metric Mappings
| rank | metric_id | set | confidence | risk_score | reasons | anchor_pass_fraction | seed_cv |
|---:|---|---|---|---:|---|---:|---:|
| 1 | anchor.fiscal.debt_to_gdp | anchor | medium | 11.0 | confidence_medium, derived_source_mapping, short_window_lt_10y, anchor_zero_pass_fraction, high_cross_seed_variability | 0.0 | 0.5097 |
| 2 | anchor.labor.unemployment_u6_like | anchor | medium | 11.0 | confidence_medium, derived_source_mapping, short_window_lt_10y, anchor_zero_pass_fraction, high_cross_seed_variability | 0.0 | 0.2783 |
| 3 | anchor.output.nominal_gdp_level | anchor | medium | 11.0 | confidence_medium, proxy_mapping, short_window_lt_10y, anchor_zero_pass_fraction, high_cross_seed_variability | 0.0 | 0.4789 |
| 4 | anchor.output.real_gdp_level | anchor | medium | 11.0 | confidence_medium, proxy_mapping, short_window_lt_10y, anchor_zero_pass_fraction, high_cross_seed_variability | 0.0 | 0.479 |
| 5 | anchor.credit.bank_loans_stock | anchor | medium | 10.0 | confidence_medium, proxy_mapping, short_window_lt_10y, anchor_low_pass_fraction, high_cross_seed_variability | 0.2 | 0.295 |
| 6 | anchor.housing.price_to_income_proxy | anchor | medium | 8.0 | confidence_medium, derived_source_mapping, short_window_lt_10y, anchor_zero_pass_fraction | 0.0 | 0.0927 |
| 7 | anchor.labor.nominal_hourly_wage | anchor | medium | 8.0 | confidence_medium, proxy_mapping, short_window_lt_10y, anchor_zero_pass_fraction | 0.0 | 0.0374 |
| 8 | anchor.firm.establishment_count_proxy | anchor | medium | 7.0 | confidence_medium, annual_source_frequency, short_window_lt_10y, anchor_zero_pass_fraction | 0.0 | 0.0499 |
| 9 | anchor.labor.unemployment_u3 | anchor | high | 7.0 | short_window_lt_10y, anchor_zero_pass_fraction, high_cross_seed_variability | 0.0 | 0.5691 |
| 10 | anchor.prices.inflation_yoy | anchor | medium | 7.0 | confidence_medium, short_window_lt_10y, anchor_zero_pass_fraction, moderate_cross_seed_variability | 0.0 | 0.1614 |
| 11 | anchor.labor.participation | anchor | high | 5.0 | short_window_lt_10y, anchor_zero_pass_fraction, moderate_cross_seed_variability | 0.0 | 0.1308 |
| 12 | path.firm.business_applications_mean | path | medium | 5.0 | confidence_medium, proxy_mapping, annual_source_frequency | - | - |

## Recommended Next Focus
- `anchor.fiscal.debt_to_gdp`: Document and validate derived transform against an independently reproducible benchmark.
- `anchor.labor.unemployment_u6_like`: Document and validate derived transform against an independently reproducible benchmark.
- `anchor.output.nominal_gdp_level`: Add mapping evidence and validate source-window coverage against metric semantics.
- `anchor.output.real_gdp_level`: Add mapping evidence and validate source-window coverage against metric semantics.
- `anchor.credit.bank_loans_stock`: Add mapping evidence and validate source-window coverage against metric semantics.