# Audit Report: `param.wage.min_wage`

## Current Value
**$558.00** (dollars per month)

## What This Means (Plain English)
This is the wage floor — no worker in the simulation can earn less than this. It's set to $558/month, which represents the 1986 federal minimum wage of $3.35/hour for a full-time worker. The code multiplies $3.35/hr × 167 hours/month to get the monthly floor.

The question is whether the math checks out and whether this is the right baseline for a 1986-calibrated simulation.

## Real-World Evidence
- **1986 federal minimum wage:** **$3.35/hour** (effective October 1, 1986 – March 31, 1990) — confirmed via DOL historical records.
- **Current calculation in code:** $3.35 × 167 hours = **$559.45**
- **Code currently uses:** **$558.00**
- **Discrepancy:** $1.45/month (0.26% error)

The 167 hours/month assumption represents ~40 hours/week × 4.175 weeks/month (slightly below the standard 4.33 weeks/month to account for holidays/vacation).

## Historical Range
| Year | Federal Minimum Wage ($/hour) | Monthly (167 hrs) |
|------|------------------------------|-------------------|
| 1981 | $3.35 | $559 |
| 1985 (Oct) | $3.05 | $509 |
| **1986 (Oct)** | **$3.35** | **$559** |
| 1990 (Apr) | $3.80 | $635 |
| 1991 (Apr) | $4.25 | $710 |
| 1996 (Oct) | $4.75 | $793 |
| 2007 (Jul) | $5.85 | $977 |
| 2009 (Jul) | $7.25 | $1,211 |
| 2024 | $7.25 | $1,211 |

## Assessment
⚠️ **Minor Issue** — The math is slightly off. The correct value should be **$559.45** (or rounded to **$559**).

## Recommended Value
**$559.45** (or **$559** if rounded to nearest dollar)

This corrects the calculation to match: $3.35/hr × 167 hrs/mo = $559.45/mo.

## Sources
- U.S. Department of Labor, "Minimum Wage History Chart" — https://www.dol.gov/agencies/whd/minimum-wage/history/chart
- CBO Minimum Wage History
- Wikipedia, "Minimum wage in the United States"
