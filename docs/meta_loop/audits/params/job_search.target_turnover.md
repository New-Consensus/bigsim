# Parameter Audit: `param.job_search.target_turnover`

## Current Value
**0.02** (2% monthly turnover)

## What This Means (Plain English)

This parameter sets the "normal" monthly employee turnover rate that firms consider acceptable. Think of it as the Goldilocks zone for employee churn — not so high that they're constantly hiring replacements (expensive), not so low that they're overpaying to keep people who might be more productive elsewhere.

When actual turnover exceeds this target, firms get nervous about retention and raise wages. When turnover falls below it, they feel comfortable lowering wage offers (or at least holding the line).

**The tricky part:** "Turnover" can mean different things. The BLS tracks two main metrics:
- **Quits** = voluntary departures (employees leaving on their own)
- **Total Separations** = quits + layoffs + discharges + retirements

The 2% value corresponds closely to the *quits* rate (voluntary turnover), not total separations.

---

## Real-World Evidence

### JOLTS Quits Rate (Monthly, Seasonally Adjusted)

| Period | Quits Rate |
|--------|------------|
| Pre-pandemic (2018-2019) | 2.2–2.3% |
| Pandemic low (Apr 2020) | 1.6% |
| Great Resignation peak (Nov–Dec 2021) | **3.0%** (record high) |
| 2022 | 2.5–2.8% |
| 2023–2024 | 1.9–2.1% |
| Current (Dec 2025) | **2.0%** |

### JOLTS Total Separations Rate (Monthly)

| Year | Annual Avg |
|------|------------|
| 2020 | 4.7% |
| 2021 | 3.9% |
| 2022 | 3.9% |
| 2023 | 3.6% |
| 2024 | 3.3% |

---

## Historical Range (1985–2025)

**Data limitation:** JOLTS only began in December 2000, so we have ~25 years of direct monthly data, not 40.

### Pre-JOLTS Era (1985–2000)
Using CPS gross labor force flows:
- 1980s: Higher volatility, separation rates ~3–4% monthly during recession periods
- 1990s: Gradual decline, averaging ~2.5–3% by late decade
- 1999–2000: Approaching modern levels (~2.2% quits)

### JOLTS Era (2001–2025)
- **2001–2007**: Stable around 2.0–2.3%
- **2008–2009 (Great Recession)**: Quits dropped to ~1.3–1.5%, total separations spiked due to layoffs
- **2010–2019 (expansion)**: Gradual rise from 1.5% to 2.3%
- **2020**: Pandemic disruption — quits collapsed to 1.6%, separations spiked
- **2021–2022**: Great Resignation, quits peaked at 3.0%
- **2023–2025**: Normalization to ~2.0%

---

## Assessment

**✅ PLAUSIBLE** — The 2% monthly target is well-grounded in real-world data.

**Reasoning:**
1. **Current reality matches:** The latest quits rate (Dec 2025) is exactly 2.0% — a direct hit
2. **Historical normal:** Pre-pandemic (2018–2019) quits rates were ~2.2–2.3%, so 2% is slightly conservative but reasonable
3. **Great Resignation context:** The 3.0% peak in 2021 was an extreme event; a 2% target correctly represents "normal" labor market conditions
4. **Total separations vs quits:** If the model means *total* turnover (including layoffs), 2% is low — total separations run 3.3–3.9% normally. But given the parameter name `job_search.target_turnover` and the "retain workers" framing, it almost certainly refers to *voluntary* quits, where 2% is accurate.

---

## Recommended Value

**Keep at 0.02 (2%)** — This is already well-calibrated to post-pandemic labor market norms.

**If you want to match pre-pandemic (2018–2019) norms more closely:** Consider **0.022–0.023** (2.2–2.3%).

**For a "cyclical neutral" value averaging across regimes:** **0.02–0.025** (2.0–2.5%) depending on how you model the business cycle.

---

## Sources

1. BLS JOLTS (Job Openings and Labor Turnover Survey) — https://www.bls.gov/jlt/
2. FRED Series JTSQUR (Quits Rate) — https://fred.stlouisfed.org/series/JTSQUR
3. BLS JOLTS Table 4 — https://www.bls.gov/news.release/jolts.t04.htm
4. BLS Employment Situation (historical releases) — https://www.bls.gov/news.release/archives/jolts_02042025.pdf
5. "The Great Resignation in Perspective" (BLS Monthly Labor Review, 2022) — https://www.bls.gov/opub/mlr/2022/article/the-great-resignation-in-perspective.htm
6. CPS Gross Labor Force Flows — https://www.bls.gov/webapps/legacy/cpsflowstab.htm
7. Philadelphia Fed "What Explains the Great Resignation" (2024) — https://www.philadelphiafed.org/-/media/frbp/assets/economy/articles/economic-insights/2024/q2/eiq224-what-explains-the-great-resignation.pdf
