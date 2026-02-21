# Historical Source Map

Status: Active (Phase 1B-1F expanded)
Last updated: 2026-02-21

## Source Catalog

| Source ID | Provider | Series ID | Frequency | Units | Default Start | Notes |
|---|---|---|---|---|---|---|
| `src.fred.unrate` | FRED/BLS | `UNRATE` | monthly | percent | 1948-01-01 | U-3 unemployment rate. |
| `src.fred.u6rate` | FRED/BLS | `U6RATE` | monthly | percent | 1994-01-01 | U-6 underutilization (limited pre-1994 history). |
| `src.fred.civpart` | FRED/BLS | `CIVPART` | monthly | percent | 1948-01-01 | Labor-force participation. |
| `src.fred.cpi` | FRED/BLS | `CPIAUCSL` | monthly | index_1982_84_100 | 1947-01-01 | CPI index; inflation via YoY transform. |
| `src.fred.nominal_hourly_wage` | FRED/BLS | `AHETPI` | monthly | current_usd_per_hour | 1964-01-01 | Nominal hourly wage proxy. |
| `src.fred.compensation_per_hour` | FRED/BLS | `COMPRNFB` | quarterly | index_2017_100 | 1947-01-01 | Compensation index for affordability proxy denominator. |
| `src.fred.real_gdp` | FRED/BEA | `GDPC1` | quarterly | chained_2017_usd_billions | 1947-01-01 | Real GDP level and growth. |
| `src.fred.nominal_gdp` | FRED/BEA | `GDP` | quarterly | current_usd_billions | 1947-01-01 | Nominal GDP level and growth. |
| `src.fred.federal_debt` | FRED/Treasury | `GFDEBTN` | quarterly | current_usd_millions | 1940-01-01 | Debt stock for debt/GDP derived ratio. |
| `src.fred.business_count_proxy` | FRED/OECD | `USNUM` | annual | establishments_thousands | 1984-01-01 | Establishment/enterprise stock proxy. |
| `src.fred.business_applications` | FRED/Census | `BABATOTALSAUS` | monthly | count | 2004-07-01 | Post-2004 entry-flow proxy. |
| `src.fred.homeownership` | FRED/Census | `RHORUSQ156N` | quarterly | percent | 1965-01-01 | Homeownership rate. |
| `src.fred.house_price_index` | FRED/FHFA | `USSTHPI` | quarterly | index_1980_100 | 1975-01-01 | House-price index for affordability proxies. |
| `src.fred.bank_loans` | FRED/H.8 | `BUSLOANS` | monthly | current_usd_billions | 1947-01-01 | C&I loan stock and credit-cycle path metrics. |
| `src.fred.bank_credit` | FRED/H.8 | `TOTBKCR` | weekly | current_usd_billions | 1973-01-01 | Broad bank-credit aggregate (reserved for secondary checks). |
| `src.fred.mortgage_rate_30y` | FRED/Freddie Mac | `MORTGAGE30US` | weekly | percent | 1971-04-01 | Mortgage stress/affordability proxy. |

## Update Cadence Assumptions

- Monthly labor/price/wage/loan series: refreshed monthly.
- Quarterly macro/fiscal/housing series: refreshed quarterly.
- Weekly mortgage/credit series: aggregated where needed by metric transform.
- Annual establishment proxy series: refreshed annually.

## Transform Library (Used by Contract Metrics)

1. Debt/GDP ratio:
   - `(federal_debt_millions * 1.0) / (nominal_gdp_billions * 1000.0)`
2. CPI inflation YoY:
   - `((CPI_t / CPI_t-12) - 1) * 100`
3. Growth annualization:
   - `annualized = ((1 + period_growth)^periods_per_year - 1) * 100`
4. Slope annualization:
   - OLS slope of metric over time, with time in years.
5. Drawdown max:
   - max of `((running_peak - value) / running_peak) * 100`.
6. Housing affordability proxy:
   - `house_price_index / compensation_per_hour_index`.
7. U6-like 1986 backcast:
   - `UNRATE + mean(U6RATE - UNRATE, 1994-2025)`.

## Metric Coverage by Domain

### Labor

- Anchor: U3, U6-like backcast, participation, nominal wage level.
- Path: U3 mean/p90/p95/peak, wage-growth trend, participation slope.

### Prices and Output

- Anchor: inflation YoY, real GDP level, nominal GDP level.
- Path: inflation mean+volatility, real GDP growth+drawdown, nominal GDP growth.

### Fiscal and Credit

- Anchor: debt/GDP level, bank-loan stock.
- Path: debt/GDP mean+slope, bank-loan growth mean+volatility+drawdown.

### Housing and Firms

- Anchor: homeownership, housing price-to-income proxy, establishment stock proxy.
- Path: homeownership mean, housing price-to-income proxy mean, mortgage-rate mean, establishment stock mean, business-applications mean.

## Weak/Proxy Mappings (Explicit)

1. `anchor.labor.unemployment_u6_like` is a backcast proxy because U6 starts in 1994.
2. Firm/churn metrics use low-confidence proxy series (`USNUM`, `BABATOTALSAUS`) and need upgraded establishment birth/death data.
3. Housing affordability uses index-ratio proxies; direct house-price-to-household-income series mapping is still preferred.
