# Historical Source Map

Status: Active (Phase 1B/1C/1D first-pass)
Last updated: 2026-02-21

## Source Catalog

| Source ID | Provider | Series ID | Frequency | Units | Default Start | Notes |
|---|---|---|---|---|---|---|
| `src.fred.unrate` | FRED/BLS | `UNRATE` | monthly | percent | 1948-01-01 | U-3 unemployment rate. |
| `src.fred.u6rate` | FRED/BLS | `U6RATE` | monthly | percent | 1994-01-01 | U-6 proxy with limited history vs 1986 anchor. |
| `src.fred.civpart` | FRED/BLS | `CIVPART` | monthly | percent | 1948-01-01 | Labor force participation. |
| `src.fred.cpi` | FRED/BLS | `CPIAUCSL` | monthly | index_1982_84_100 | 1947-01-01 | CPI index; inflation derived via transforms. |
| `src.fred.real_gdp` | FRED/BEA | `GDPC1` | quarterly | chained_2017_usd_billions | 1947-01-01 | Real GDP. |
| `src.fred.nominal_gdp` | FRED/BEA | `GDP` | quarterly | current_usd_billions | 1947-01-01 | Nominal GDP. |
| `src.fred.federal_debt` | FRED/Treasury | `GFDEBTN` | quarterly | current_usd_millions | 1940-01-01 | Federal debt stock. |
| `src.fred.homeownership` | FRED/Census | `RHORUSQ156N` | quarterly | percent | 1965-01-01 | US homeownership rate. |
| `src.fred.house_price_index` | FRED/FHFA | `USSTHPI` | quarterly | index_1980_100 | 1975-01-01 | Broad house price index (not yet active in current metric set). |
| `src.fred.bank_credit` | FRED/H.8 | `TOTBKCR` | weekly | current_usd_billions | 1973-01-01 | Bank credit aggregate (not yet active in current metric set). |

## Update Cadence Assumptions

- Monthly labor/price series: refreshed monthly with standard BLS/FRED lag behavior.
- Quarterly macro/fiscal/housing series: refreshed quarterly.
- Weekly banking series: downsample/aggregate when used by monthly/quarterly path metrics.

## Metric Mapping (Current Scorecard Metrics)

### Anchor Metrics

| Metric ID | Historical Definition | Source IDs | Transform / Formula | Coverage | Confidence | Assumption Notes |
|---|---|---|---|---|---|---|
| `anchor.labor.unemployment_u3` | 1986 annual average U-3 | `src.fred.unrate` | `annual_mean(1986-01..1986-12)` | Full | high | Direct mapping. |
| `anchor.labor.participation` | 1986 annual average LFPR | `src.fred.civpart` | `annual_mean(1986-01..1986-12)` | Full | high | Direct mapping. |
| `anchor.prices.cpi_level` | 1986 annual average CPI | `src.fred.cpi` | `annual_mean(1986-01..1986-12)` | Full | medium | Simulator uses price proxy units, not CPI units directly. |
| `anchor.output.real_gdp_level` | 1986 annual average real GDP | `src.fred.real_gdp` | `annual_mean(1986Q1..1986Q4)` | Full | medium | Simulator output is proxy-mapped to real activity. |
| `anchor.fiscal.debt_to_gdp` | 1986 annual mean debt/GDP ratio | `src.fred.federal_debt`, `src.fred.nominal_gdp` | `(debt_millions * 1.0) / (gdp_billions * 1000.0)` then annual mean | Full | medium | Explicit unit scaling required. |
| `anchor.housing.homeownership_rate` | 1986 annual average homeownership | `src.fred.homeownership` | `annual_mean(1986Q1..1986Q4)` | Full | high | Direct mapping. |

### Path Metrics

| Metric ID | Historical Definition | Source IDs | Transform / Formula | Coverage | Confidence | Assumption Notes |
|---|---|---|---|---|---|---|
| `path.labor.unemployment_u3_mean` | Mean U-3 over 1986-2025 | `src.fred.unrate` | `mean(window)` | Full | high | Direct mapping. |
| `path.labor.unemployment_u3_peak` | Max U-3 over 1986-2025 | `src.fred.unrate` | `max(window)` | Full | high | Date-agnostic event matching policy. |
| `path.prices.inflation_yoy_mean` | Mean CPI YoY inflation | `src.fred.cpi` | `mean(((CPI_t/CPI_t-12)-1)*100)` | Full after 12-month lag | medium | CPI-to-simulator mapping remains proxy-level. |
| `path.output.real_gdp_growth_mean` | Mean annualized real GDP growth | `src.fred.real_gdp` | `growth_q=(GDP_t/GDP_t-1)-1; annualized=((1+growth_q)^4-1)*100; statistic=mean(annualized)` | Full | medium | Quarterly growth transformed to annualized percent. |
| `path.fiscal.debt_to_gdp_level` | Mean debt/GDP over window | `src.fred.federal_debt`, `src.fred.nominal_gdp` | `(debt_millions * 1.0) / (gdp_billions * 1000.0)` then mean | Full | medium | Explicit unit scaling required. |
| `path.housing.homeownership_mean` | Mean homeownership over 1986-2025 | `src.fred.homeownership` | `mean(window)` | Full | medium | Direct historical source; simulator linkage still broad. |

## Weak/Proxy Mappings (Explicit)

1. `anchor.prices.cpi_level` and `path.prices.inflation_yoy_mean` are compared to simulator price proxies, not literal CPI components.
2. `anchor.output.real_gdp_level` and `path.output.real_gdp_growth_mean` map to simulator aggregate output proxies.
3. Debt/GDP required an explicit scale transform; raw series units are not directly commensurate.
