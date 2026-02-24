# Parameter Audit: `param.job_search.existing_wage_catch_up`

## Current Value
**0.3 (30% per month)**

---

## What This Means (Plain English)

When a company starts offering new hires more money than existing employees earn, how quickly do those existing employees catch up? This parameter says the gap closes by **30% every month**.

Here's what that looks like in practice:
- If a new hire is offered $100/hour but you're earning $80/hour, you've got a $20 gap
- After 1 month: Your wage rises by $6 (30% of $20) → you now earn $86
- After 2 months: Gap is now $14, you get $4.20 more → $90.20
- After 3 months: → $93.14
- After 6 months: → $98.77 (you've closed 94% of the gap)
- After 12 months: → $99.96

**The tricky part:** This assumes the company actively adjusts existing employee wages every single month to match new-hire rates. In reality, most companies don't work this way. They typically give raises once a year during performance reviews, not monthly.

---

## Real-World Evidence

### 1. Wage Stickiness (How Often Wages Actually Change)
Research shows wages are far more "sticky" than this parameter assumes:
- **Only about half of wages adjust annually** — not monthly (Federal Reserve research)
- **~20% of workers experience zero wage changes** in a given year (especially during low-inflation periods)
- Nominal wage cuts are extremely rare (<1% incidence)

### 2. Standard Compensation Practice
- **85% of U.S. workers** receive base pay increases **once per year**
- Typical merit increases: 3-5% of salary annually
- Off-cycle/mid-year adjustments exist but are the exception, not the rule

### 3. Salary Compression Resolution
When new hires earn more than incumbents (wage compression):
- Companies typically address it through **annual merit cycles**
- Resolution often takes **multiple years**, not months
- Survey data shows 60%+ of organizations experienced compression in 2022, with adjustments phased over 12-24 months

### 4. Academic Research on Adjustment Speed
- Wages adjust **sporadically due to renegotiation costs** rather than continuously
- Internal promotions generate wage gains, but these happen during promotion events, not monthly
- Research on firm-level wage-setting shows adjustments are concentrated in annual cycles

---

## Historical Range (1985-2025)

| Period | Wage Flexibility | Zero Wage Changes |
|--------|------------------|-------------------|
| 1980s | Higher dispersion | ~11% (1982) |
| 1990s | Rising rigidity | ~20% (1994) |
| 2000s | Moderate | ~11% (2008) |
| 2010s | High rigidity | ~20% (post-2009) |
| 2020s | Mixed (tight labor market) | Declining briefly |

**Key insight:** Wage flexibility has generally **decreased** over time, with more frozen wages in recent decades. The 1980s were more flexible; the 1990s-2010s saw increased rigidity.

---

## Assessment

### ⚠️ **VERDICT: Unrealistic — Value is 5-10x Too Fast**

The 30% monthly catch-up rate dramatically overstates how quickly real-world wages adjust. Here's why:

1. **Monthly vs. Annual cadence mismatch**: The model assumes monthly wage adjustments. Reality: annual (at most).

2. **Quantifying the gap**:
   - Current: 30%/month → 90% catch-up in 6 months
   - More realistic: If annual, ~30-50%/year → 30-50% catch-up in 6 months
   - Even more conservative: 15-25%/year (typical merit + market adjustments)

3. **Evidence hierarchy**:
   - Strong evidence: Wage change frequency data (annual cycles dominate)
   - Medium evidence: HR compensation surveys (compression resolution takes 1-2 years)
   - Weak evidence: Direct "catch-up speed" studies (rare, but consistent with annual timing)

4. **The mechanism is wrong**: The model assumes firms actively adjust wages toward new-hire rates each month. In reality, wage compression often persists for years because:
   - Annual budget cycles
   - Merit matrices tied to performance, not market rates
   - Resistance to acknowledging "we underpay our staff"

---

## Recommended Value

### If keeping monthly time step:
**0.02 to 0.04 (2-4% per month)**

This translates to ~25-40% catch-up per year, consistent with aggressive but realistic annual merit + market adjustments.

### If adjusting time step to annual:
**0.30 to 0.50 (30-50% per year)**

This reflects what a firm might do in year 1 after recognizing significant compression.

### Conservative estimate (most realistic):
**0.015-0.025 (1.5-2.5% per month)**

This captures the slow bleed of market adjustment + merit increases over time, with ~90% catch-up taking 7-10 years rather than 6 months.

---

## Sources

1. **Federal Reserve research on wage stickiness**: Regional and aggregate wage flexibility analysis (Federal Reserve Bank of Chicago, 2019)
2. **Payscale Salary Budget Survey 2025**: 85% of workers receive annual base pay increases
3. **MIT wage compression research (2024)**: Low-wage labor market compression trends 2015-2023
4. **Federal Reserve Bank of Cleveland**: Real wage growth data across wage distribution
5. **NBER/economic literature on downward nominal wage rigidity**: Wage change frequency ~once per year
6. **Sullivan & Alpert (1989-2019)**: Historical wage flexibility trends across decades
7. **Pearl Meyer College Graduate Survey (2022)**: Salary compression incidence and resolution timelines
8. **Atlanta Fed Wage Growth Tracker**: Individual wage growth for job-stayers vs. switchers
