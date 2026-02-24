# Audit: `param.job_search.turnover_ema_alpha`

## Current Value
**0.3** (Float64)

## What This Means (Plain English)

This parameter controls how quickly companies *notice* changes in employee turnover. Think of it like a thermostat for tracking quit rates:

- **High alpha (near 1.0)**: Company pays attention to turnover data every single month — if quits spike this month, they "see" almost all of it immediately.
- **Low alpha (near 0)**: Company barely notices monthly changes — they'd need to see months of rising quits before it registers as a trend.

With α = 0.3, the smoothed turnover estimate puts about **50% weight on the last 2 months** and 50% on older data. In simulation time, this means firms react to turnover trends within a few months.

**The tricky part**: This isn't about how quickly companies *act* on turnover (that's a different parameter, likely involving wage adjustments). This is purely about how fast they *update their internal belief* about what turnover looks like. Even if they notice high turnover quickly, they might not change pay for another 6-12 months due to annual review cycles.

## Real-World Evidence

### How Firms Actually Track Turnover
- **HR analytics dashboards** typically update monthly or quarterly — turnover data is often lagged (reports generated after the month ends)
- Most firms conduct formal **compensation reviews annually**; some do biannual, very few do quarterly wage adjustments
- **Wage stickiness research** shows:
  - US hourly workers: ~18% probability of wage change per quarter → average wage fixed for **~1.4 years**
  - US salaried workers: ~5% per quarter → average wage fixed for **~5 years**
  - This suggests firms' *actions* are much slower than their *observations*

### The Gap: Observation vs. Action
- Firms can observe turnover data monthly (through HRIS, analytics tools)
- But they *act* on it annually (compensation review cycles) or even less frequently
- Academic research confirms wages respond slowly to labor market shocks due to search frictions, monopsony power, and stable wage policies

### Historical Consistency (1985-2025)
- Annual compensation review cycles have been standard throughout this period
- The "Great Resignation" (2021-2022) triggered more frequent off-cycle reviews in some firms, but annual remained the norm
- No evidence of dramatic shifts in how quickly firms track turnover over 40 years

## Historical Range (1985-2025)

| Period | Typical Review Cycle | Implied Alpha (observation speed) |
|--------|---------------------|-----------------------------------|
| 1985-2000 | Annual | 0.1-0.2 |
| 2000-2010 | Annual (some tech: biannual) | 0.1-0.25 |
| 2010-2020 | Annual (HR analytics improving) | 0.1-0.2 |
| 2020-2025 | Annual + more off-cycle triggers | 0.15-0.25 |

**Key insight**: Even with improved HR tech, the *action* gap (annual reviews) hasn't changed much. Some firms now track data faster, but compensation decisions remain periodic.

## Assessment

⚠️ **Too High (Too Responsive)**

The current α = 0.3 implies firms update their turnover beliefs every ~2 months. While firms *could* track turnover this quickly with modern HR systems, they *don't need to* for decision-making because:

1. **Compensation decisions are annual** — observing turnover monthly provides little benefit if you only act annually
2. **Wage stickiness is extreme** — research shows wages change every 1-5 years on average
3. **The parameter conflates observation with action** — α = 0.3 makes firms "react" to turnover trends within the same quarter they'll adjust wages, which overstates responsiveness

A value of 0.3 might be appropriate if the model separately handles:
- Fast turnover tracking (observation)
- Slow wage adjustments (action)

Without that separation, 0.3 makes firms appear to react to turnover in near-real-time, which isn't supported by evidence.

## Recommended Value

**0.15** (range: 0.10 - 0.20)

- Corresponds to ~4-6 month half-life for the smoothed turnover estimate
- Aligns with quarterly HR metric reviews
- Gives firms enough signal to notice trends before annual compensation decisions
- More consistent with wage stickiness research

## Sources

1. **Wage stickiness**: Boston Fed WP 2010, "Nominal Wage Rigidity in Hourly Earnings" — 18% quarterly change probability (~1.4 year duration)
2. **Compensation review cycles**: ERC (Employee Retention Center), Figures.hr, Journey Payroll HR surveys — annual is standard, 12-24 month baseline
3. **Turnover tracking**: HiBob, IBM Workforce Planning guides — monthly/quarterly HR analytics typical
4. **Wage-setting behavior**: Academic research (Card et al., AKM models) — slow pass-through from shocks to wages
5. **Historical quit rates**: BLS JOLTS, Economic History Encyclopedia — quit rates 1-3% for most of 1985-2020, spiking in 2021-2022
