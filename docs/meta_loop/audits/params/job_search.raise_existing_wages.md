# Parameter Audit: `param.job_search.raise_existing_wages`

## Current Value

**`true`** (boolean)

---

## What This Means (Plain English)

This is the "do existing employees get a raise when the company offers new hires more?" question.

Anyone who's ever found out a new coworker makes more than them knows this is a real issue. The tricky part is: **in the real world, they usually don't.**

When a company posts a higher salary to attract new talent, most firms do NOT automatically bump up what they pay existing employees in the same role. Instead, existing employees typically get their annual 3-5% merit increase (if that), while new hires command whatever the current market rate is—which is often 15-40% more. This creates "salary compression" or "wage compression," where tenured workers can end up earning less than newcomers.

The simulation's parameter asks: should we model firms as automatically catching up existing wages whenever they raise posted wages? The answer in reality is a firm "no"—it's rare, not standard.

---

## Real-World Evidence

### The Baseline: Firms Do NOT Automatically Raise Incumbent Wages

Multiple sources confirm that companies do NOT automatically adjust existing employee wages when posting higher salaries for new hires:

- **Pay compression is the norm, not the exception**: In 2022, 60.9% of organizations reported salary compression (Pearl Meyer survey). This is where new hires earn more than existing employees in similar roles.
- **Annual raise budgets are capped**: Companies typically have fixed raise budgets (often 5% max per year), while new hire salaries are set by current market rates with no cap.
- **Reactive, not proactive**: Firms may address compression after it becomes a retention problem, but they don't automatically adjust wages when posting rates rise.

### Specific Findings

| Evidence | Source |
|----------|--------|
| 60.9% of organizations reported salary compression in 2022 | Pearl Meyer |
| New hires switching jobs saw 27.4% average pay increases; existing employees typically get 3-5% | Economic data |
| Pay transparency laws (CO, NY, CA) require disclosure of pay ranges but **do NOT** mandate wage increases for existing employees | State laws |
| Only ~33% of organizations used mid-year/off-cycle raises in 2022 to address compression | HR surveys |

### Pay Transparency Laws Don't Force Adjustments

Despite significant pay transparency legislation (Colorado 2021, New York 2023, California 2023), these laws:
- Require disclosure of pay ranges in job postings
- Ban salary history inquiries
- **Do NOT** require companies to raise existing employee wages

The laws address hiring transparency, not incumbent compensation.

---

## Historical Range (1985-2025)

### 1980s-2000s: Compression Exists but Less Documented
- Wage compression has been a persistent phenomenon since at least the 1980s
- Driven by minimum wage increases, tight labor markets, and technology boom (1990s-2000s)
- Internal equity concerns existed but enforcement was weak

### 2010s: Compression Worsens
- Post-2010 recovery saw stagnant wages for existing employees
- Market rates for new hires began outpacing internal adjustments

### 2020-2022: Peak Compression
- **2022**: 60.9% of organizations reported salary compression (peak)
- "Great Resignation" drove new hire premiums
- Job-switchers saw 27.4% average pay increases vs. 3-5% for stayers

### 2023-2025: Easing but Persistent
- Wage growth for new hires slowed
- Broader wage compression narrowed somewhat
- But salary compression remains widespread
- Pay transparency laws added disclosure requirements but not mandated adjustments

---

## Assessment

### ❌ **Verdict: Current Value is NOT Realistic**

**Reasoning:**

The parameter `raise_existing_wages = true` assumes firms **always** raise existing employee wages toward the new posting rate. This is NOT how the real world works:

1. **Firms rarely auto-adjust**: Companies do NOT automatically bump existing wages when posting rates rise. This is well-documented across HR literature, compensation surveys, and economic research.

2. **Compression is the documented norm**: 60%+ of organizations experienced salary compression in recent years—precisely because existing wages don't keep up with new hire rates.

3. **Pay transparency didn't change this**: Even with new laws, companies are not required to adjust incumbent wages—only to disclose ranges.

4. **The "catch-up" is reactive, not automatic**: Firms may eventually do market adjustments or off-cycle increases, but this happens:
   - After compression is identified
   - Often too late (employees have already left)
   - With significant lag (annual review cycles)

The simulation's assumption of automatic catch-up would produce a labor market that is **more egalitarian** than reality—reducing wage dispersion within firms in a way that doesn't match US labor market dynamics.

---

## Recommended Value

**`false`** — Firms do NOT automatically raise existing employee wages when they raise posted wages for new hires.

### Why False is More Realistic:

- Matches the documented behavior of salary compression in the US economy
- Aligns with the finding that 60%+ of organizations experience this phenomenon
- Reflects that pay transparency laws don't mandate incumbent adjustments
- Produces realistic wage dispersion within firms

### If More Nuance is Needed:

If the simulation wants to model some catch-up behavior (e.g., eventual adjustment), consider:
- A **probability parameter**: e.g., 20-30% chance of catch-up per period
- A **lagged adjustment**: catch-up happens with significant delay (1-2 years)
- A **speed parameter** (like `existing_wage_catch_up`): even when true, make it slow (0.1-0.2 per year)

But the current "always true" setting is not supported by evidence.

---

## Sources

1. Pearl Meyer (2022). "Salary Compression Driven by Tight Labor Market and Higher Starting Pay." https://pearlmeyer.com/insights-and-research/blog/salary-compression-driven-by-tight-labor-market-and-higher-starting-pay

2. BambooHR (2024). "2024 Compensation Trends." https://www.bamboohr.com/resources/data-at-work/data-stories/2024-compensation-trends

3. Harvard Business Review (2024). "When New Hires Get Paid More, Top Performers Resign First." https://hbr.org/2024/03/when-new-hires-get-paid-more-top-performers-resign-first

4. U.S. DOL. "Your Rights to Discuss Wages." https://www.nlrb.gov/about-nlrb/rights-we-protect/your-rights/your-rights-to-discuss-wages

5. Factorial HR. "Pay Raise Guide." https://factorialhr.com/blog/pay-raise-guide/

6. Bloomberry. "Why New Hires Often Get Paid More Than Existing Employees." https://bloomberry.com/blog/why-new-hires-often-get-paid-more-than-existing-employees/

7. Cleveland Fed (2025). "Compression in Wage Distribution During Post-COVID-19 Labor Market." https://www.clevelandfed.org/-/media/project/clevelandfedtenant/clevelandfedsite/publications/economic-commentary/2025/ec-202506-compression-in-wage-distribution-during-post-covid-19-labor-market/ec-202506.pdf

8. HR Morning. "Pay Transparency Laws by State: Definitive Guide." https://www.hrmorning.com/articles/pay-transparency-laws-by-state-definitive-guide/

9. Wikipedia. "Wage Compression." https://en.wikipedia.org/wiki/Wage_compression

10. Economic Policy Institute (2024). "Strong Wage Growth for Low-Wage Workers Bucks the Historic Trend." https://www.epi.org/publication/strong-wage-growth-for-low-wage-workers-bucks-the-historic-trend/
