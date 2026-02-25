# Parameter Audit: `param.job_search.quit_threshold`

## Current Value
**Value:** 0.10 (10%)  
**Type:** Float64  
**Location:** `job_search.jl` line 269: `threshold = current_wage * (1.0 + params.quit_threshold)`

## Plain English
This parameter sets the bar for how much better a new job offer must be before someone decides to quit their current job. At 10%, a worker making $50,000 would need an offer above $55,000 to leave. This "quit threshold" exists because switching jobs isn't free — there's risk of landing in a worse situation, interview time costs, possible relocation, and the stress of learning a new role. Research from the Atlanta Fed shows job switchers typically see 8-10% wage gains in tight labor markets (2021-2022) but only 0.5-3% in normal times. The 10% threshold is on the high side, meaning workers are pickier about when to switch — which reduces turnover but also slows wage growth through job changes. It's a reasonable choice for modeling risk-averse workers, though 8% might better match normal-market behavior.

## Description
An employed worker will quit their current job if they find an offer paying more than current_wage × (1 + 0.10), i.e., 10% more than current wage.

---

## Real-World Evidence

### Observed Wage Gains from Job Switching

| Period | Median Wage Gain (Job Switchers) | Job Stayers | Premium |
|--------|----------------------------------|-------------|---------|
| Apr 2021 – Mar 2022 | +9.7% (real, top half) | -1.7% (real) | ~11.4 pp |
| July 2022 (peak) | +8.5% YoY | +5.9% YoY | +2.6 pp |
| Aug 2025 | ~4.4% | ~3.8% | +0.6 pp |
| Jan 2026 | 4.7% | 3.5% | +1.2 pp |
| Historical avg (~1997-2025) | ~4.0% | ~3.5% | ~0.5 pp |

**Source:** Atlanta Fed Wage Growth Tracker; Pew Research (2022)

### Key Findings

1. **The 10% threshold is plausible as a decision threshold.** Workers require a meaningful premium to offset:
   - Risk of bad match (new job could be worse)
   - Search costs and interviewing time
   - Loss of firm-specific human capital
   - Relocation or commute changes
   - Uncertainty about new employer

2. **Actual wage gains vary dramatically by labor market conditions:**
   - **Tight markets (2021-2022):** 8-10% real gains common; 60% of switchers saw gains
   - **Normal/soft markets (2010s, 2023-2025):** 0.5-2.6 pp premium; sometimes stayers outpace switchers
   - **Recessions:** Quits drop sharply (1.2% rate in 2009), ladder "shuts down"

3. **Academic context (Moscarini & Postel-Vinay):** The job ladder model implies workers accept offers above a reservation wage threshold, climbing to higher-productivity firms. Their model doesn't prescribe a specific number, but selectivity in EE (employer-to-employer) transitions implies a meaningful threshold.

4. **Quits rate as proxy:** BLS JOLTS shows quits rate averaging 2.0% (2000-2025), peaking at 3.0% in Nov 2021, dipping to 1.2% in Aug 2009. Higher quits correlate with tighter labor markets and better opportunities.

---

## Historical Range (1985-2025)

| Era | Labor Market | Expected Quit Threshold |
|-----|--------------|-------------------------|
| 1985-2000 | Moderate | ~8-12% |
| 2000-2007 | Expansion | ~8-10% |
| 2008-2009 | Great Recession | N/A (few quits) |
| 2010-2019 | Recovery | ~8-10% |
| 2020-2022 | Tight (COVID aftermath) | ~10-15% (high opportunity) |
| 2023-2025 | Normalizing | ~8-10% |

**Note:** JOLTS data begins Dec 2000. Pre-2000 estimates based on similar structural patterns.

---

## Assessment

### 🟡 Needs Review

**Rationale:**
- A **10% threshold is plausible** as a behavioral parameter — workers do need meaningful premiums to offset switching costs and risk
- However, the **observed wage gains** from job switching are typically **5-10% in good times** and **0-3% in normal times**
- The 10% threshold may be **slightly high for normal labor markets** but reasonable for recessions/shaky periods when risk is higher
- The key question: **Is this a friction parameter or an equilibrium target?** If it's meant to match observed behavior in normal times, 7-8% might be more accurate. If it's meant to capture worker risk aversion across all conditions, 10% is defensible.

---

## Recommended Value

**Recommended:** **0.08 – 0.10 (8-10%)**

- **Lower bound (8%):** Better matches observed switcher premiums in normal labor markets (2010-2019, 2023-2025)
- **Upper bound (10%):** Appropriate for tight labor markets or when modeling higher worker risk aversion

**Suggested default:** **0.08 (8%)** for baseline simulations, with sensitivity analysis at 10% to test robustness.

---

## Sources

1. **Atlanta Fed Wage Growth Tracker** — Job switcher vs. stayer wage growth data (1997-present): https://www.atlantafed.org/research-and-data/data/wage-growth-tracker
2. **Pew Research (2022)** — "Majority of U.S. Workers Changing Jobs Are Seeing Real Wage Gains": https://www.pewresearch.org/social-trends/2022/07/28/majority-of-u-s-workers-changing-jobs-are-seeing-real-wage-gains/
3. **BLS JOLTS** — Quits rate historical data (2000-present): https://www.bls.gov/jlt/
4. **Fallick & Fleischman (2001-2004)** — Employer-to-employer flows in US labor market: https://www.federalreserve.gov/econres/feds/employer-to-employer-flows-in-the-us-labor-market.htm
5. **Moscarini & Postel-Vinay** — Job ladder model and threshold behavior: https://www.aeaweb.org/articles?id=10.1257%2Fmac.20210076
6. **Fujita, Moscarini, Postel-Vinay** — Employer-to-employer transition probability: https://www.philadelphiafed.org/surveys-and-data/macroeconomic-data/employer-to-employer-transition-probability

---

## Verdict

| Criteria | Assessment |
|----------|------------|
| Matches real-world decision thresholds | ✅ Plausible (8-10% typical) |
| Consistent with observed wage gains | 🟡 Marginally high for normal markets |
| Historical stability | ✅ Reasonable range across cycles |
| Overall | 🟡 **Needs Review** — consider 8% as baseline |
