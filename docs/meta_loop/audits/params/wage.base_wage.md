# Wage Parameter Audit: base_wage

## Current Value
- **Value:** 2075.0
- **Type:** Float64
- **Location:** `src/econsim/types/economy.jl` - WageParams struct, line ~420
- **Description:** "1986 US median monthly household income ($24,900/yr, Census)"

## Real-World Evidence

| Year | Median Household Income (Annual) | Source |
|------|----------------------------------|--------|
| 1985 | $22,260 | Census Bureau |
| 1986 | $23,530 | Census Bureau March 1987 CPS |
| 1987 | $24,744 | Census Bureau |

**1986 Monthly:** $23,530 / 12 = **$1,960.83**

Sources:
- Census Bureau "Money Income of Households, Families, and Persons in the U.S.: 1986" (P60-159)
- https://dqydj.com/household-income-by-year/
- https://www.census.gov/library/publications/1988/demo/p60-159.html

## Historical Range (1985-2025)
- 1986: $23,530 (~$62k in 2025 dollars)
- 2000: ~$42k
- 2020: ~$67k  
- 2024: ~$80k

## Assessment
🔴 **Current value is TOO HIGH**

The code claims $24,900/yr but real 1986 median was $23,530/yr. The current value of $2,075/month = $24,900/yr overstates the true 1986 median by ~$1,368/year (5.8% too high).

## Recommended Value
- **New value:** 1960.83 (monthly) or 1961 (rounded)
- **Rationale:** Use actual 1986 Census median household income ($23,530/yr ÷ 12 = $1,960.83)

## Code Change Required
**YES.** 

Change in `src/econsim/types/economy.jl`:
- Line ~421: `base_wage::Float64 = 2075.0` → `base_wage::Float64 = 1961.0` (or 1960.83 for precision)
- Also update EconomyParams base_wage default on line ~206

## Plain English
This parameter sets the baseline "normal" wage level in the economy. It's used as a reference point when calculating average wages and serves as a fallback when no one is employed. We originally set it to $2,075/month based on a rough estimate of $24,900/year, but the actual 1986 Census median was $23,530/year. Using the correct value ensures our simulation starts with historically accurate wage levels.

---

## Sources
1. U.S. Census Bureau (1988). "Money Income of Households, Families, and Persons in the U.S.: 1986" (P60-159). https://www.census.gov/library/publications/1988/demo/p60-159.html
2. DQYDJ. "Household Income by Year: 1986." https://dqydj.com/household-income-by-year/
3. FRED. "Median Household Income by State." https://fred.stlouisfed.org/
