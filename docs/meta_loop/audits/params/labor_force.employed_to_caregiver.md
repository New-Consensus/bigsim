# Parameter Audit: `param.labor_force.employed_to_caregiver`

## Current Value
**0.001** (0.1% monthly probability)

## What This Means (Plain English)
Every month, some working people have to quit their jobs to take care of a family member — a new baby, an aging parent, a sick spouse. This parameter controls how often that happens.

At 0.1% per month, that means about 1 in 1,000 workers leave for caregiving each month, or roughly **1.2% per year**. For context, the US has ~170 million employed workers, so this translates to ~170,000 people per month or ~2 million per year leaving employment for caregiving.

The question is whether that matches reality.

## Real-World Evidence

### Survey Data on Caregiver Employment Exits
- **~6% of caregivers quit their jobs annually** (Caregiver.org, AARP-NAC data)
- **16% of family caregivers have stopped working entirely** at some point due to caregiving
- **39% of caregivers have left a job at some point** to have more time for caregiving
- **42% of women who voluntarily left the workforce** in 2025 cited caregiving as the reason

### Employment Rates Among Caregivers
- **61% of caregivers were employed** in 2020 (AARP-NAC)
- **70% of caregivers were employed** in 2025 (AARP-NAC Caregiving in the U.S. 2025)

This means **30-39% of caregivers are not employed** — a mix of those who left the workforce for caregiving, never entered, or retired.

### BLS "Not in Labor Force" Data
BLS categorizes caregiving as a reason for being "not in the labor force." The "NILF other reasons" category (which includes caregiving) shows ~8% monthly transition rate *back to employment*, but this doesn't give us direct exit rates.

## Historical Range (1985-2025)
- **1985-2000**: Lower caregiver exit rates due to younger population, less elderly care demand
- **2000-2015**: Increasing awareness, but limited paid leave
- **2015-2025**: Rising female labor force participation, more dual-earner households, increasing eldercare demands with aging population
- **2020-present**: COVID-19 significantly impacted caregiving dynamics, with many leaving workforce to care for children or immunocompromised family members

The trend has been **upward** over time as:
1. More women in workforce (more potential caregivers)
2. Aging population requiring more eldercare
3. Increased awareness and self-identification as caregivers

## Assessment

⚠️ **The current value of 0.1% monthly (1.2% annually) appears TOO LOW**

**Key reasoning:**
1. Survey data suggests ~6% of caregivers quit their jobs *annually*, not 1.2%
2. If we assume ~15-20% of the workforce are caregivers at any given time, even a small fraction leaving each year would exceed 1.2%
3. The parameter should capture the *flow* from employment to full-time caregiving (leaving labor force), which is distinct from part-time caregiving or reduce-hours arrangements

**Underestimation magnitude:** The current rate may be ~3-5x too low.

## Recommended Value

**0.005** (0.5% monthly, or ~6% annually)

This aligns with:
- Survey data showing ~6% annual quit rate among caregivers
- Historical increase in caregiving-related labor force exits
- Realistic expectation that a significant fraction of employed adults transition to full-time caregiving each year

Alternatively, a more conservative estimate would be **0.003-0.004** (0.3-0.4% monthly), but **0.005** is better grounded in the empirical data.

## Sources

1. **AARP-NAC Caregiving in the U.S. 2020 & 2025** — National surveys on family caregivers
2. **Caregiver.org** — Caregiver statistics: work and caregiving
3. **BLS Current Population Survey (CPS)** — Labor force classification and "not in labor force" data
4. **National Partnership for Women & Families** — Paid leave projections
5. **Pew Research Center** — Paid family leave surveys
6. **DOL FMLA Usage Data** (2018) — Family leave statistics
