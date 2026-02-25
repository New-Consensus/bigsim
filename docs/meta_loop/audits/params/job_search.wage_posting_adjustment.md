# Parameter Audit: `param.job_search.wage_posting_adjustment`

## Current Value
- **Value:** 0.005 (0.5% per month)
- **Annualized cap:** ~6% per year
- **Description:** Maximum amount a firm can adjust its posted wage offer in a single month

## Plain English
This parameter puts a speed limit on how fast firms can change the wages they offer new hires. At 0.5% per month (capped at 6% annually), it's designed to prevent unrealistic wage-price spirals where wages and prices feed on each other. Interestingly, the evidence suggests this cap barely matters in practice — academic research shows firms typically change their posted wages only every 15-18 months, not monthly. During normal times, wage growth runs 2-4% per year, well below the 6% cap. Even during the 2021-2022 inflation spike, Indeed data showed posted wages growing at 9% annually, but that happened gradually over months, not because firms were adjusting 6% every month. So while the cap was designed as a safeguard, real-world wage rigidity actually keeps adjustments far slower than this limit would ever allow.

## Real-World Evidence

### Evidence Type 1: Indeed Wage Tracker (Posted Wages)
The Indeed Wage Tracker measures wage growth in job postings—directly comparable to "wage postings" in the model:
- **2021-Early 2022:** Posted wage growth peaked at **9.3% YoY** (January 2022)
- **2022:** Declined from ~9% to 6.5% by November 2022
- **2023:** Further declined to 4.3-5.3% YoY
- **Pre-pandemic (2019):** ~3.1% YoY

### Evidence Type 2: Employment Cost Index (ECI)
The BLS ECI measures total labor costs:
- **2021-2022 peak:** 6.1% annualized
- **2022:** 5.1-5.2% YoY
- **2023:** 4.3-4.8% YoY
- **Normal times (1990s-2000s):** 4-5% average
- **Great Recession (2009):** 1.3% (bottom)

### Evidence Type 3: Academic Research on Wage Rigidity
Key finding: **Firms adjust posted wages typically every 5-6 quarters (15-18 months)**, not monthly. This is wage posting rigidity—the frequency of adjustment, not the magnitude.

Additional findings:
- Posted wages are **4x more likely to rise than fall** (strong downward rigidity)
- Individual wage growth (Atlanta Fed Tracker): Currently ~3.6% YoY (2025)
- Pre-pandemic normal: 3-4% YoY

## Historical Range (1985-2025)

| Period | Wage Growth (YoY) | Notes |
|--------|-------------------|-------|
| 1980s (pre-range) | 6-7% | Pre-modern era |
| 1990s | 4-5% | Strong economy |
| 2000s | 3-4% | Productivity slowdown |
| 2008-2010 | 1-2% | Great Recession |
| 2010-2019 | 2-3% | Sluggish recovery |
| 2021 | 6-9% | Post-COVID inflation |
| 2022 | 5-6% | Peak inflation |
| 2023 | 4-5% | Moderating |
| 2024-2025 | 3-4% | Normalizing |

## Assessment

### Comparison to Reality

The parameter caps wage posting adjustments at **6% per year**. Let's compare:

1. **Normal times (3-4% YoY):** The cap of 6% is **not binding**—firms naturally adjust slower than this.

2. **Inflation period (2021-2022, 6-9% YoY):** The cap **would be binding** if firms tried to adjust faster, but evidence shows they didn't actually adjust that fast in practice.

3. **Wage rigidity evidence:** Academic research shows firms change posted wages every 15-18 months on average, implying much slower effective adjustment than 6%/year. The 6% cap essentially allows behavior that rarely occurs in the real world.

4. **Downward adjustment:** During the Great Recession, wage growth fell from ~3.6% to 1.3%—a drop of ~2.3 percentage points over ~2 years (~1%/year). The 6% cap is more than sufficient for downward adjustments.

### The Core Issue

The parameter seems designed to **prevent wage-price spirals** by capping adjustment speed. However:

- Real-world wage adjustments are **much slower** than 6%/year due to inherent rigidity (adjusting every 15-18 months)
- The 6% cap is essentially **unconstraining** for normal behavior
- During inflation, firms didn't actually adjust at 6%/year anyway—the Indeed data shows 9% YoY growth in posted wages, but that occurred over months of gradual accumulation, not a sudden jump

## Verdict

🟡 **NEEDS REVIEW**

The current value of 0.5%/month (6%/year) is **not clearly unrealistic**, but it's not well-grounded in the evidence:

- **For normal times:** The cap is non-binding (real growth is 2-4%)
- **For inflation times:** The cap *might* bind, but real firms adjusted slower than 6%/year anyway due to rigidity
- **For recession times:** The cap is more than sufficient for downward adjustments

The parameter seems designed to prevent an unrealistic scenario, but it may not accurately reflect how wage postings actually behave.

## Recommended Value

If the goal is to match real-world wage posting dynamics:

| Scenario | Recommended Value | Rationale |
|----------|-------------------|-----------|
| **Conservative (default)** | 0.02-0.03 (2-3%/month, ~25-40%/year) | Allows faster adjustment when needed (inflation) without artificial caps binding too often |
| **Realistic rigidity** | Remove cap OR use 0.10 (10%/month) | Let the model's other mechanisms (search, matching) handle dynamics; academic evidence suggests firms adjust every 15-18 months anyway |
| **Tight constraint** | 0.01 (1%/month, ~12%/year) | If specifically trying to prevent wage-price spiral |

**Suggested starting point:** **0.02-0.03** (2-3% per month) if keeping the cap, or **remove the cap entirely** and rely on other labor market frictions in the model.

## Sources

1. **Indeed Wage Tracker:** https://www.hiringlab.org/2022/12/08/growth-in-us-posted-wages-is-strong-but-slowing/
2. **BLS Employment Cost Index:** https://www.dol.gov/newsroom/economicdata/eci_10312023.pdf
3. **Atlanta Fed Wage Growth Tracker:** https://www.atlantafed.org/research-and-data/data/wage-growth-tracker
4. **BLS Average Hourly Earnings:** https://www.bls.gov/opub/ted/2023/real-average-hourly-earnings-up-1-2-percent-from-june-2022-to-june-2023.htm
5. **Academic Research on Wage Rigidity:** 
   - "Posted Wage Rigidity" (Hazard et al.): Firms adjust posted wages every 5-6 quarters
   - https://docs.iza.org/dp16512.pdf
   - https://jadhazell.github.io/website/Downward_Rigidity.pdf
6. **Historical wage data:** Social Security Average Wage Index, BLS CES series
7. **Great Recession wage data:** https://www.clevelandfed.org/publications/economic-commentary/2017/ec-201704-wage-growth-after-great-recession
