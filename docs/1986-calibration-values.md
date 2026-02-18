# 1986 US Economic Calibration Values

Reference data for initializing the CrashLab simulation at 1986 conditions.
The 40-year warm-up (Phase 1) represents 1986→2026.

## Macro
- **Nominal GDP**: ~$4.46 trillion
- **GDP per capita**: $19,028 (nominal)
- **Unemployment**: 7.0% (BLS)
- **Inflation (CPI)**: 1.9%
- **Federal funds rate**: ~6.0-6.5% (Volcker era declining)
- **Federal debt/GDP**: 38.5% (multpl.com/FRED)
- **Fed balance sheet**: ~$230-250 billion (~5% of GDP)

## Households
- **Median household income**: $24,900/year = **$2,075/month** (Census, real terms)
  - Nominal: $23,530/year = $1,961/month
- **Median family income**: $29,460/year (Census)
- **Per capita income**: $11,670/year (Census)
- **Median household net worth**: ~$44,000 (1989 SCF, closest available; in 1986 dollars ~$38,000)
- **Homeownership rate**: ~64%
- **Median home price**: $88,000-$95,000 (Census/NAR)
  - Average: $111,800 (UPI)
- **Federal minimum wage**: $3.35/hour → ~$558/month at 167 hrs/mo

## Firms
- **Average small business startup cost**: ~$30,000-$50,000 (estimated from SBA data, adjusted)
- **Average working capital**: ~6-12 months of expenses
- **Average SBA loan**: ~$100,000-$150,000 (estimated)
- **Corporate borrowing rate**: ~9-10% (prime rate was ~8.5% in 1986)

## Simulation Mapping (10,000 households)
Each sim household represents ~23,000 real US households (230M pop / 10k).
Each sim firm represents ~500 real firms (5M firms / 10k scale).

### Key parameter settings:
- `base_wage = 2075` (1986 median monthly HH income)
- `wage_scale = 2075/4000 = 0.519` (deflates 2023 BLS wages to ~1986 levels)
- `min_wage = 558` (federal minimum 1986)
- `initial_wealth = 38000` (approx 1986 median HH net worth)
- `init_debt_multiplier` → target 38.5% debt/GDP
- Fed funds rate → start at 6.0%

## 2026 Success Criteria (Year 40 Targets)
| Metric | Target Range | Source |
|---|---|---|
| Median monthly wage | $5,500–$7,000 | Census/BLS 2024-2025 |
| Median home price | $350,000–$450,000 | Census/NAR 2024-2025 |
| Unemployment | 3–6% | BLS |
| Debt/GDP | 100–140% | Treasury/FRED |
| Inflation (monthly) | 0.1–0.3% (1.5–4% annual) | BLS CPI |
| GDP per capita (annual) | $65,000–$90,000 | BEA |
| Homeownership | 60–68% | Census |
| Fed funds rate | 2–6% | FRED |
