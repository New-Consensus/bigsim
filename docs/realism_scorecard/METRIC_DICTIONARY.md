# Scorecard Metric Dictionary

Status: Active
Last updated: 2026-02-21

This dictionary defines each active scorecard metric ID, the historical statistic being targeted,
and the simulator-side mapping used for gate evaluation.

## Anchor Metrics (1986)

- `anchor.labor.unemployment_u3`: UNRATE annual mean; maps to `history.unemployment_rate_u3`.
- `anchor.labor.unemployment_u6_like`: U3 plus fixed historical U6-U3 spread backcast; maps to `history.unemployment_rate_u6`.
- `anchor.labor.participation`: CIVPART annual mean; maps to `history.labor_force_participation`.
- `anchor.prices.inflation_yoy`: CPI YoY mean for 1986 observation set; maps to `derived.inflation_yoy_from_history_avg_price`.
- `anchor.output.real_gdp_level`: GDPC1 annual mean; maps to `history.gdp_real_proxy`.
- `anchor.output.nominal_gdp_level`: GDP annual mean; maps to `history.gdp_nominal_proxy`.
- `anchor.fiscal.debt_to_gdp`: GFDEBTN/GDP ratio annual mean; maps to `history.government_debt_to_gdp`.
- `anchor.labor.nominal_hourly_wage`: AHETPI annual mean; maps to `history.avg_wage`.
- `anchor.firm.establishment_count_proxy`: USNUM annual mean; maps to `history.active_firm_count`.
- `anchor.housing.homeownership_rate`: RHORUSQ156N annual mean; maps to `history.homeownership_rate`.
- `anchor.housing.price_to_income_proxy`: USSTHPI/COMPRNFB annual mean ratio; maps to `history.home_price_to_income`.
- `anchor.credit.bank_loans_stock`: BUSLOANS annual mean; maps to `history.bank_loans`.

## Path Metrics (1986-2025)

- `path.labor.unemployment_u3_mean`: UNRATE mean; maps to `history.unemployment_rate_u3`.
- `path.labor.unemployment_u3_percentile_90`: UNRATE p90; maps to `history.unemployment_rate_u3`.
- `path.labor.unemployment_u3_peak`: UNRATE max; maps to `history.unemployment_rate_u3`.
- `path.labor.unemployment_u3_percentile_95`: UNRATE p95; maps to `history.unemployment_rate_u3`.
- `path.prices.inflation_yoy_mean`: CPI YoY mean; maps to `derived.inflation_yoy_from_history_avg_price`.
- `path.prices.inflation_yoy_std`: CPI YoY std; maps to `derived.inflation_yoy_volatility`.
- `path.output.real_gdp_growth_mean`: GDPC1 annualized growth mean; maps to `derived.real_gdp_growth_annualized`.
- `path.output.real_gdp_drawdown_max_pct`: GDPC1 maximum drawdown; maps to `derived.real_gdp_drawdown_max_pct`.
- `path.output.nominal_gdp_growth_mean`: GDP annualized growth mean; maps to `derived.nominal_gdp_growth_annualized`.
- `path.fiscal.debt_to_gdp_level`: GFDEBTN/GDP mean ratio; maps to `history.government_debt_to_gdp`.
- `path.fiscal.debt_to_gdp_slope_annual`: annualized trend slope of GFDEBTN/GDP; maps to `derived.government_debt_to_gdp_slope_annual`.
- `path.labor.wage_nominal_growth_mean`: AHETPI annualized growth mean; maps to `derived.avg_wage_growth_annualized`.
- `path.labor.participation_slope_annual`: annualized CIVPART slope; maps to `derived.labor_force_participation_slope_annual`.
- `path.firm.establishment_count_mean`: USNUM mean; maps to `history.active_firm_count`.
- `path.firm.business_applications_mean`: BABATOTALSAUS mean (2004+); maps to `derived.firm_entry_flow_level_proxy`.
- `path.housing.homeownership_mean`: RHORUSQ156N mean; maps to `history.homeownership_rate`.
- `path.housing.price_to_income_proxy_mean`: mean USSTHPI/COMPRNFB ratio; maps to `history.home_price_to_income`.
- `path.housing.mortgage_rate_mean`: MORTGAGE30US mean; maps to `history.mortgage_rate`.
- `path.credit.bank_loans_growth_mean`: BUSLOANS annualized growth mean; maps to `derived.bank_loans_growth_annualized`.
- `path.credit.bank_loans_growth_std`: BUSLOANS annualized growth std; maps to `derived.bank_loans_growth_volatility_annualized`.
- `path.credit.bank_loans_drawdown_max_pct`: BUSLOANS maximum drawdown; maps to `derived.bank_loans_drawdown_max_pct`.

## Notes

- Authoritative thresholds and linkage metadata are maintained in YAML files under `docs/realism_scorecard/data/`.
- This dictionary is documentation-only and should be kept synchronized with those YAML definitions.
