# Parameter Audit: `param.job_search.unemployed_search_prob`

## Current Value
**1.0 (100%)**

---

## What This Means (Plain English)

This parameter controls whether unemployed workers in the simulation look for a job each month. A value of 1.0 means every single unemployed person searches for work every month, no exceptions.

Here's the tricky part: The U.S. government already built this assumption into how it defines "unemployed." To count as unemployed in the official statistics (the U-3 unemployment rate), you must have actively searched for work in the past 4 weeks. So by the government's own definition, 100% of officially unemployed workers have searched within the last month.

However, there's a subtlety. The BLS also tracks "marginally attached" workers—about 1.5 to 2 million people who want a job, are available to work, and searched at some point in the last 12 months—but NOT in the last 4 weeks. These people aren't counted as "unemployed" in the official rate, even though they're close to the labor market.

Our parameter at 1.0 essentially says: "Everyone who is unemployed stays in active search mode every single month." This matches the BLS definition, but it may overstate search continuity for longer-term unemployed workers, who often reduce search intensity.

---

## Real-World Evidence

### BLS Definition (Definitional)
- **U-3 (official unemployment rate)**: Requires active job search in prior 4 weeks
- By definition, ~100% of "unemployed" workers have searched in the last month

### Marginally Attached Workers (The Gap)
- **January 2026**: 1.7 million marginally attached workers
- **December 2025**: 1.75 million marginally attached
- These workers searched in the prior 12 months but NOT the last 4 weeks
- They are excluded from the "unemployed" count but included in broader measures (U-5, U-6)

### Search Intensity Varies
Research shows that among unemployed workers actively searching:
- Average of ~11 job applications per search spell
- Intensity declines with unemployment duration
- UI (unemployment insurance) recipients search more intensely than non-recipients
- Some send 0-5 applications; others send 10+ (right-skewed distribution)

---

## Historical Range (1985-2025)

| Period | U-3 (Official Unemployment) | U-5 (Broader Measure) | Gap (Marginally Attached) |
|--------|---------------------------|----------------------|--------------------------|
| 1990 | ~5.5-7.5% | ~6.8% | ~1-2% of labor force |
| 2000 | ~4.0% | ~3.5% | Minimal |
| 2010 | ~9.5-10% | ~10.5% | ~1-2% |
| 2020 (COVID peak) | ~14.7% | ~15% | ~1-2% |
| 2024-2025 | ~4.0-4.3% | ~5.3% | ~1% |

**Key insight**: The gap between U-3 and U-5 (marginally attached workers) has remained relatively stable at 1-2% of the labor force over 40 years. This represents workers who wanted work, were available, but didn't search in the last 4 weeks.

---

## Assessment

🟡 **Needs Review**

**Reasoning**: 
- The value of 1.0 (100%) is defensible because the BLS definition of "unemployed" already requires job search in the last 4 weeks
- However, this assumes continuous monthly search, which may not match reality for longer-duration unemployed workers who often reduce search effort
- The marginally attached population (~1.5-2 million) represents real workers who are close to the labor force but don't search every month
- A value slightly below 1.0 might better capture: (a) the marginally attached who cycle in/out of active search, and (b) reduced search intensity among long-term unemployed

**The core tension**: The BLS definition gives you "searched in last 4 weeks" = 100% by definition. But the simulation asks about monthly search probability. If someone searched in Week 1 of a month, do they definitely search in Weeks 2, 3, and 4? Probably not—they've already met the BLS threshold.

---

## Recommended Value

**Suggested range: 0.90 - 0.95** (90-95%)

**Rationale**:
- 90-95% captures the small fraction of officially unemployed who may have gaps in monthly search (e.g., health issues, family emergencies, brief discouragement)
- It accounts for the marginally attached who temporarily stop searching but remain attached to the labor force
- It better matches the empirical observation that search intensity varies and declines with duration
- The gap between U-3 and U-5 (~1-2% of labor force) provides a floor for the adjustment

---

## Sources

1. **BLS Current Population Survey (CPS) Definitions**: https://www.bls.gov/cps/definitions.htm
2. **BLS Employment Situation Reports**: https://www.bls.gov/news.release/empsit.nr0.htm
3. **FRED U-5 Rate Series**: https://fred.stlouisfed.org/series/U5RATE
4. **FRED U-6 Rate Series**: https://fred.stlouisfed.org/series/U6RATE
5. **BLS Alternative Measures of Labor Underutilization**: https://www.bls.gov/charts/employment-situation/alternative-measures-of-labor-underutilization.htm
6. **Richmond Fed - Job Finding Rates**: https://www.richmondfed.org/research/national_economy/macro_minute/2024/job_finding_rates_are_falling_20241008
7. **Labor Economics Research on Job Search Intensity**: NBER working papers and MIT search-matching lectures
