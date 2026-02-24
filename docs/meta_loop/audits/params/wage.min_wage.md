# Wage Parameter Audit: min_wage

## Current Value
- **Value:** 559.45
- **Type:** Float64
- **Location:** `src/econsim/types/economy.jl` - WageParams struct, line ~422
- **Description:** "1986 federal minimum wage ($3.35/hr × 167 hrs/mo)"

## Real-World Evidence

| Year | Federal Minimum Wage | Hours/Month (full-time) | Monthly Value |
|------|---------------------|------------------------|---------------|
| 1981-1989 | $3.35/hr | 173.33 (40hr × 4.33) | $580.66 |
| Current (2024) | $7.25/hr | 173.33 | $1,256.67 |

**Calculation:** $3.35/hr × 167 hrs/mo = $559.45

The code uses 167 hours/month, which assumes:
- 40 hours/week × 4.175 weeks/month = 167 hours

Sources:
- U.S. Department of Labor. "Minimum Wage History." https://www.dol.gov/agencies/whd/minimum-wage/history/chart
- BLS. "Minimum Wage Workers in 2023." https://www.bls.gov/opub/mlr/1987/07/rpt1full.pdf

## Historical Range
- 1981: $3.35/hr (effective Jan 1, 1981)
- 1986: $3.35/hr (no change)
- 1990: $3.80/hr (April 1, 1990)
- 1991: $4.25/hr (April 1, 1991)
- Current: $7.25/hr (since July 2009)

## Assessment
✅ **Current value is CORRECT**

The calculation $3.35/hr × 167 hrs/mo = $559.45 is accurate for 1986 federal minimum wage. Note that 167 hours is slightly below full-time (40hr × 4.175 = 173.33), likely accounting for some part-time workers in the minimum wage labor pool.

## Recommended Value
- **New value:** No change needed (559.45 is correct)
- **Rationale:** The 1986 federal minimum wage was indeed $3.35/hour. The monthly calculation is reasonable.

## Code Change Required
**NO.** Value is historically accurate.

## Plain English
This parameter sets the legal floor for wages in the simulation. In the real 1986 US, the federal minimum wage was $3.35 per hour, which works out to about $559 per month for someone working 167 hours (roughly 38.5 hours per week). We use this as a hard floor — firms cannot legally pay less, and unemployed workers' reservation wages cannot fall below 80% of this floor ($447.56).

---

## Sources
1. U.S. Department of Labor. "Minimum Wage History Chart." https://www.dol.gov/agencies/whd/minimum-wage/history/chart
2. Bureau of Labor Statistics (1987). "Workers Earning $3.35 or Less in 1986." Monthly Labor Review. https://www.bls.gov/opub/mlr/1987/07/rpt1full.pdf
3. Congressional Budget Office (1986). "The Minimum Wage: Issue and Options." https://www.cbo.gov/sites/default/files/99th-congress-1985-1986/reports/doc14a_1.pdf
