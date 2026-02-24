# Wage Parameter Audit: max_wage_increase

## Current Value
- **Value:** 0.007
- **Type:** Float64
- **Location:** `src/econsim/types/economy.jl` - WageParams struct, line ~424
- **Description:** "Max 0.7% monthly = ~8.4% annual cap (captures 2021-2023 peak wage growth: BLS AHE 5.1%, ECI 6.1%, Atlanta Fed 6.7%, low-wage 7.5%)"

## How It's Used
In `wage_dynamics.jl`:
- When tight labor market (unemployment < natural rate), wage adjustments are capped at this rate
- Applied as: `adjustment = min(calculated_adjustment, params.max_wage_increase)`
- Acts as a hard ceiling to prevent runaway wage growth

## Real-World Evidence

| Period | Annual Wage Growth | Source |
|--------|-------------------|--------|
| 1986-2000 (pre-tech) | 2.5-4% | BLS |
| 2000-2010 | 2-3% | BLS |
| 2010-2019 | 2.5-3.5% | BLS AHE |
| 2020 | -6.12% (COVID crash) | BEA |
| 2021 | 15.54% (record peak) | BEA |
| 2022 | 8-9% | BLS AHE |
| 2023 | 5-6% | BLS |
| 2024 | 4-5% | BLS |
| 2025 | 3.6% | Atlanta Fed |

**Historical Maximums:**
- Peak annual: 15.54% (April 2021)
- Typical boom (1999-2000): 4-5%
- COVID recovery (2021-2022): 5-8%

Sources:
- BEA Wage Growth data: https://tradingeconomics.com/united-states/wage-growth
- BLS Average Hourly Earnings: https://www.bls.gov/charts/usual-weekly-earnings/
- Atlanta Fed Wage Tracker: https://www.atlantafed.org/research-and-data/data/wage-growth-tracker

## Historical Range
- Normal times: 2-4% annual
- Tight labor market: 4-6% annual  
- Extreme boom (2021): 8-15% annual
- Recession: Negative (rare)

## Assessment
🟡 **Current value is reasonable but may be restrictive during extreme booms**

The current cap of 0.7% monthly = 8.4% annual:
- ✅ Captures typical boom periods (4-6%)
- ✅ Prevents runaway inflation
- ⚠️ Would cap at 8.4% during extreme 2021-type boom (actual was 15.5%)
- ⚠️ Comment cites sources showing 5.1-7.5% but caps at 8.4%

The comment already acknowledges the 2021-2023 peak data and appears to have set the cap intentionally at 8.4% rather than higher.

## Recommended Value
- **New value:** 0.012 (1.2% monthly = ~15% annual) — if we want to capture historical extremes
- **OR keep at 0.007** (8.4%) — if normal operation is the goal

**Rationale:** 
- 8.4% annual cap is above normal booms but would truncate extreme historical periods
- If the goal is to capture historical extremes, raise to ~15% annual (0.012 monthly)
- If "normal" economy behavior is the goal, 8.4% is reasonable

## Code Change Required
**OPTIONAL — No immediate need to change.**

The current value is a reasonable choice depending on goals:
- For normal economy simulation: Current 0.007 (8.4%) is fine
- For capturing historical extremes: Change to 0.012 (15%)

If changing:
- Line ~424: `max_wage_increase::Float64 = 0.007` → `max_wage_increase::Float64 = 0.012`

## Plain English
This parameter puts a ceiling on how fast wages can rise in a tight labor market. We set it to 0.7% per month, which works out to about 8.4% per year — well above normal wage growth of 2-4%, but below the extreme 15% peaks seen during the post-COVID inflation. This prevents the simulation from producing unrealistic hyperinflation while still allowing wages to rise meaningfully during good times. The cap works together with the wage_adjustment_speed parameter: the speed determines how much wages *want* to change, and this cap determines the maximum they *can* change.

---

## Sources
1. Trading Economics. "United States Wage Growth." https://tradingeconomics.com/united-states/wage-growth
2. Bureau of Labor Statistics. "Usual Weekly Earnings." https://www.bls.gov/charts/usual-weekly-earnings/
3. Atlanta Federal Reserve. "Wage Growth Tracker." https://www.atlantafed.org/research-and-data/data/wage-growth-tracker
4. Bureau of Labor Statistics. "Employment Cost Index." https://www.bls.gov/charts/employment-cost-index/wages-and-salaries-and-benefits-in-private-industry-12-month-percent-change.htm
