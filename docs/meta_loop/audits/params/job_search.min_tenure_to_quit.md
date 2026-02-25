# Parameter Audit: `param.job_search.min_tenure_to_quit`

## Current Value
**3 months** (Int)

## Plain English
This parameter acts like a mandatory waiting period before workers can quit their jobs. In the real world, there's no such legal barrier — American workers can quit anytime under "at-will employment" (49 states). The 3-month wait in the model effectively blocks 20-40% of real-world early job quits from happening. Research shows 20-40% of new hires quit within their first 90 days, and 70% of workers decide whether they like their job within the first month. A 3-month minimum tenure creates a fictional labor market where people can't move to better opportunities early in their tenure — which contradicts how actual job markets work, especially for young workers and career-changers who frequently job-hop early in their careers.

## Description
Minimum number of months a worker must be at their current job before they're allowed to quit for a better offer.

## How It's Used
In `job_search.jl` line 176: `if h.months_at_job >= params.min_tenure_to_quit` — workers can only start searching after 3 months tenure.

---

## Real-World Evidence

### Early Turnover Is Significant
- **20-40% of new hires quit within first 90 days** (SHRM, HR industry surveys)
- **33-38% of all hires quit within their first year** (Work Institute)
- **40% of first-year quits occur in first 90 days** (industry data)
- **70% of workers decide job fit within the first month** (Gallup/enboarder)

### BLS Tenure Data (January 2024)
- **22.2% of all workers have tenure of 12 months or less**
- **Nearly 30% of workers have 2 years or less tenure**
- Median tenure: 3.9 years overall; 2.7 years for ages 25-34

### At-Will Employment Context
- **49 US states** operate under at-will employment doctrine
- Workers can quit **at any time, for any reason**, without legal notice
- 90-day probation periods are employer-side (for evaluation), not worker restrictions

### Probation Periods
- Standard: **90 days** (employer probation, not worker restriction)
- Shorter: 30 days for entry-level/high-turnover jobs
- Montana: 6 months (only state with wrongful-discharge exceptions)

---

## Historical Range (1985-2025)

| Period | Median Tenure (25+) | Median Tenure (25-34) |
|--------|---------------------|----------------------|
| 1983   | ~5.0 years         | ~3.0 years          |
| 2000   | ~5.0 years         | ~2.8 years          |
| 2024   | ~5.0 years         | ~2.7 years          |

**Key finding**: Tenure has been remarkably stable over 40 years. Young workers (25-34) consistently show ~2.7-3 years median tenure, indicating frequent job changes in early career. No evidence of dramatic changes in early-tenure quitting patterns.

---

## Assessment

### Verdict: 🔴 **UNREALISTIC**

**Problem**: The 3-month minimum tenure restriction effectively prevents ~20-40% of real-world early quits from occurring in the simulation. 

Real workers:
- **Can and do quit before 3 months** — 20-40% quit in first 90 days
- **Face no legal barrier** under at-will employment
- **Are actively job searching within the first month** (70% decide fit within 30 days)

A 3-month wait essentially models a world where early job switching doesn't exist, which contradicts empirical data on new-hire turnover.

---

## Recommended Value

### Suggested: **0 months** (or **1 month** with friction)

**Rationale**:
- **0 months**: Fully matches reality — at-will employment means no tenure requirement. Allows immediate job search, consistent with 20-40% early turnover rates.
- **1 month**: Adds mild friction reflecting onboarding time + some job search latency, but still allows bulk of early quits to occur.

If the parameter exists to model **search costs** or **onboarding commitment**, consider:
- Using a different parameter (`job_search.start_delay` or similar) rather than a hard prohibition
- Setting value to **0-1 month** range for realism

---

## Sources

1. BLS "Median tenure with current employer was 3.9 years in January 2024" — https://www.bls.gov/opub/ted/2024/median-tenure-with-current-employer-was-3-9-years-in-january-2024.htm
2. SHRM / HR Industry Data — 90-day turnover rates (20-40%)
3. Work Institute — First-year turnover 33-38%
4. EBRI "Trends in Employee Tenure 1983-2024" — https://www.ebri.org/content/trends-in-employee-tenure--1983-2024
5. At-will employment — https://www.indeed.com/hire/c/info/probationary-periods-for-new-employees
6. USAFacts — Job tenure statistics — https://usafacts.org/articles/how-long-do-americans-stay-at-their-jobs/
