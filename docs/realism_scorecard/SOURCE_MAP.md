# Historical Source Map

Status: Active (Phase 8 hardened)
Last updated: 2026-02-24

## Source Catalog

| Source ID | Provider | Series ID / Metric | Frequency | Units | Default Start | Notes |
|---|---|---|---|---|---|---|
| `src.fred.unrate` | FRED/BLS | `UNRATE` | monthly | percent | 1948-01-01 | U-3 unemployment rate. |
| `src.fred.u6rate` | FRED/BLS | `U6RATE` | monthly | percent | 1994-01-01 | Direct U-6 series (limited pre-1994 history). |
| `src.fred.part_time_economic_reasons` | FRED/BLS | `LNS12032194` | monthly | thousands_persons | 1955-05-01 | Involuntary part-time level used for broad underutilization reconstruction. |
| `src.fred.civilian_labor_force_level` | FRED/BLS | `CLF16OV` | monthly | thousands_persons | 1948-01-01 | Labor-force denominator for reconstruction formulas. |
| `src.fred.civpart` | FRED/BLS | `CIVPART` | monthly | percent | 1948-01-01 | Labor-force participation. |
| `src.fred.cpi` | FRED/BLS | `CPIAUCSL` | monthly | index_1982_84_100 | 1947-01-01 | CPI index (inflation via transform). |
| `src.fred.nominal_hourly_wage` | FRED/BLS | `AHETPI` | monthly | current_usd_per_hour | 1964-01-01 | Nominal hourly wage proxy. |
| `src.fred.compensation_per_hour` | FRED/BLS | `COMPRNFB` | quarterly | index_2017_100 | 1947-01-01 | Compensation index; retained for proxy cross-checks. |
| `src.fred.real_gdp` | FRED/BEA | `GDPC1` | quarterly | chained_2017_usd_billions | 1947-01-01 | Real GDP level/growth. |
| `src.fred.nominal_gdp` | FRED/BEA | `GDP` | quarterly | current_usd_billions | 1947-01-01 | Nominal GDP level/growth. |
| `src.fred.federal_debt` | FRED/Treasury | `GFDEBTN` | quarterly | current_usd_millions | 1940-01-01 | Debt stock for debt/GDP ratio. |
| `src.fred.business_count_proxy` | FRED/OECD | `USNUM` | annual | establishments_thousands | 1984-01-01 | Legacy annual business-count proxy (kept for compatibility checks). |
| `src.census.bds_establishment_count` | Census BDS | `ESTAB` | annual | establishments_count | 1978-01-01 | Primary establishment stock mapping (US, NAICS total). |
| `src.census.bds_establishment_entry` | Census BDS | `ESTABS_ENTRY` | annual | establishments_count | 1978-01-01 | Primary establishment entry-flow mapping (US, NAICS total). |
| `src.fred.business_applications` | FRED/Census | `BABATOTALSAUS` | monthly | count | 2004-07-01 | Post-2004 business applications proxy. |
| `src.fred.homeownership` | FRED/Census | `RHORUSQ156N` | quarterly | percent | 1965-01-01 | Homeownership rate. |
| `src.fred.house_price_index` | FRED/FHFA | `USSTHPI` | quarterly | index_1980_100 | 1975-01-01 | Broad house-price index (secondary mapping). |
| `src.fred.median_house_price` | FRED/Census | `MSPUS` | quarterly | current_usd | 1963-01-01 | Direct price numerator for housing affordability ratio. |
| `src.fred.median_household_income` | FRED/Census | `MEHOINUSA646N` | annual | current_usd | 1984-01-01 | Direct household-income denominator for affordability ratio. |
| `src.fred.bank_loans` | FRED/H.8 | `BUSLOANS` | monthly | current_usd_billions | 1947-01-01 | C&I loan stock proxy. |
| `src.fred.bank_credit` | FRED/H.8 | `TOTBKCR` | weekly | current_usd_billions | 1973-01-01 | Broad bank-credit aggregate. |
| `src.fred.mortgage_rate_30y` | FRED/Freddie Mac | `MORTGAGE30US` | weekly | percent | 1971-04-01 | Mortgage-rate path check source. |

## Freshness Policy Defaults

- Monthly: `120` days max staleness
- Quarterly: `500` days max staleness
- Annual: `1300` days max staleness
- Weekly: `45` days max staleness

Strict mode also enforces configured `min_history_start` coverage per source.

## Transform Library (Current)

1. Debt/GDP ratio:
   - `(federal_debt_millions * numerator_scale) / (nominal_gdp_billions * denominator_scale)`
2. CPI inflation YoY:
   - `((CPI_t / CPI_t-12) - 1) * 100`
3. Growth annualization:
   - `((1 + period_growth)^periods_per_year - 1) * 100`
4. Slope annualization:
   - OLS slope over time where time is expressed in years.
5. Drawdown max:
   - `max((running_peak - value) / running_peak * 100)`
6. U-6-like broad-underutilization reconstruction (1986-compatible):
   - `UNRATE + 100 * (LNS12032194 / CLF16OV)` with overlap-calibrated affine offset.
7. Housing affordability direct ratio:
   - `MSPUS / MEHOINUSA646N`.

## Active Proxy/Confidence Notes

1. `anchor.labor.unemployment_u6_like` remains confidence `medium` because it is reconstructed (not direct pre-1994 U6).
2. Firm dynamism still includes mixed-frequency evidence (`annual` BDS + post-2004 applications proxy).
3. Several macro anchors remain confidence `medium` due to mapping semantics and unresolved cross-seed model variance, not source freshness failures.
