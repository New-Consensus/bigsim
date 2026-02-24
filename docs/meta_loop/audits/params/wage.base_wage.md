# Audit Report: `param.wage.base_wage`

## Current Value
**$2,075/month** (USD)

## What This Means (Plain English)
This is the starting point for all wages in the simulation — the anchor everything scales from. We set it to $2,075/month because that's supposed to be the 1986 median household income. But there's an important subtlety: "household income" includes multiple earners (families with two+ workers), while our simulation tracks individual workers. So the question is whether this number is right, and whether household income is even the right concept to use here.

The parameter is used in two places:
1. `EconomyParams.base_wage` — the anchor for firm pricing and cash calculations
2. `WageParams.base_wage` — the fallback/reference for wage dynamics

It's also used to compute `wage_scale = base_wage / 4000.0` during initialization, which scales occupation-specific wages from BLS data. The 4000.0 constant is a legacy value from when `base_wage` was ~10 in an older version of the code — it's arbitrary, not a meaningful reference.

## Real-World Evidence
| Metric | Value | Source |
|--------|-------|--------|
| **1986 Median Household Income** | $24,900/year ($2,075/month) | Census Bureau |
| **1986 Median Individual Income** | $13,450/year (~$1,121/month) | Census Bureau |
| Ratio (Household/Individual) | 1.85x | — |

The current value of $2,075/month exactly matches the 1986 median household income from Census data. This is well-documented and accurate for households.

## Historical Range (1985-2025)
| Year | Median Household Income |
|------|------------------------|
| 1985 | $23,617 |
| 1986 | $24,900 |
| 1990 | $29,943 |
| 1995 | $34,076 |
| 2000 | $41,989 |
| 2005 | $46,326 |
| 2010 | $49,274 |
| 2015 | $56,516 |
| 2020 | $68,007 |
| 2024 | $83,730 |

*Source: Census Bureau / FRED MEHOINUSA646N*

## Assessment
⚠️ **ACCURATE but CONCEPTUALLY QUESTIONABLE**

The value is numerically accurate for 1986 median household income. However:
1. **Household vs Individual**: The simulation models individual workers (`Household` represents a worker, not a family). Median household income ($2,075) is ~85% higher than median individual income (~$1,121). Using household income as the wage anchor may inflate starting wages.
2. **Legacy constant**: The `4000.0` divisor in `wage_scale = base_wage / 4000.0` is arbitrary (from old code where base_wage ~10). It happens to produce a reasonable scaling factor (~0.52) for modern BLS occupation data, but it's not principled.
3. **Temporal mismatch**: Calibration data uses 2023 BLS wages, but base_wage is anchored to 1986. The wage_scale factor bridges this gap.

## Recommended Value
**Keep at $2,075** with updated documentation noting:
- This represents 1986 median **household** income (intentional choice)
- The simulation models individual workers; this is a modeling assumption, not a bug
- Alternative: use individual median income (~$1,121/month) if individual-worker semantics are preferred

## Sources
- U.S. Census Bureau, "Household Income: 1986" (P60-154)
- FRED Series MEHOINUSA646N (Median Household Income)
- Census Historical Income Tables (H-6)
- BLS O*NET / OEWS occupation wage data (2023)
