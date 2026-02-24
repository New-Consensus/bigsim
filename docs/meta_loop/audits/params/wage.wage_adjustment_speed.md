# Parameter Audit: `param.wage.wage_adjustment_speed`

## Current Value
- **Value:** `0.02` (2% per period/month)
- **Type:** Float64
- **Location:** `/home/zack/repos/beforeit-sim/src/econsim/types/economy.jl` in `WageParams` struct
- **Comment in code:** "Moderate adjustment (reduced from 0.03 to prevent wage-price spiral at scale)."

## What This Means (Plain English)

This is how fast the economy's overall wage level moves toward where it "should" be based on labor market conditions. Think of it like a thermostat for wages — if unemployment is low, wages should rise, but how quickly?

At 2% per month, wages could theoretically move roughly 24% per year toward their target level. However, there's a critical detail: the model also has a **max_wage_increase** cap of 0.3% per month. This means the actual wage adjustment is governed by whichever is smaller — the speed parameter or the cap.

The parameter was deliberately "tuned down" from 3% to 2% to prevent a wage-price spiral in the simulation (where rising wages drive up costs, which drive up prices, which drive up wages, etc.).

## Real-World Evidence

### Evidence 1: Wage Stickiness ( BLS & Academic Literature)
- Wages for most U.S. workers change **annually**, not monthly. Survey evidence shows the median worker receives a wage adjustment once per year (Homebase payroll data, Pew Research).
- New Keynesian models typically calibrate wage stickiness using a **Calvo parameter of ~0.75**, implying an expected duration of ~4 quarters (1 year) between wage adjustments.
- This suggests wages adjust much slower than 2% per month in the real world.

### Evidence 2: Atlanta Fed Wage Growth Tracker
- Current nominal wage growth: **3.6%** year-over-year (January 2026)
- Historical range (2018-2025): 3-7% depending on labor market tightness
- Job-stayers: ~3.5-4.5% annual growth; job-switchers: higher but less frequent
- This implies monthly wage changes averaging ~0.3% (annualized ~3.6%), which aligns remarkably well with the model's max_wage_increase cap of 0.3%.

### Evidence 3: Phillips Curve Dynamics
- Pre-pandemic (1990s-2019): Phillips curve was "flat" — weak response of inflation to unemployment gap
- Post-pandemic (2021-2024): Steepening observed, but real wage growth still fell 3.5-4.4 pp below pre-pandemic trends (BLS ECI)
- This suggests slower-than-expected wage adjustment to labor market tightness

## Historical Range

| Period | Wage Growth (Annual) | Implied Monthly Speed |
|--------|---------------------|----------------------|
| 1980s (high inflation) | 5-8% | ~0.4-0.7% |
| 1990s-2010s (stable) | 2.5-4% | ~0.2-0.3% |
| 2021-2022 (hot labor market) | 5-7% | ~0.4-0.6% |
| 2024-2025 (normalizing) | 3-4% | ~0.25-0.35% |

**Key insight:** The model's effective cap of 0.3% per month (~3.6% annually) aligns with the "normal" range observed in 1990s-2010s stable periods.

## Assessment

⚖️ **Verdict: REASONABLE (with caveats)**

The current setup is broadly realistic because:

1. **The cap binds:** The `max_wage_increase = 0.003` (0.3% per month) is the *actual* constraint on wage growth, not the speed parameter. Even with `wage_adjustment_speed = 0.02`, wages can't rise faster than 3.6% annually.

2. **Aligns with data:** 3.6% annual wage growth matches the Atlanta Fed's recent readings (~3.6%) and historical norms for "non-overheating" labor markets (2% inflation + ~1.5% productivity).

3. **Prevents extremes:** The reduced speed (from 0.03 to 0.02) and the cap together prevent wage-price spirals in the simulation.

**However, the speed parameter is somewhat academic** since it rarely "activates" — the cap is so tight that adjustment never reaches 2%. In a truly extreme labor market (e.g., 2% unemployment), you might want wages to adjust faster than 3.6% to capture historical episodes like 2021-2022.

## Recommended Value

**Keep at 0.02** — The parameter serves as a theoretical maximum that gets modulated by unemployment gap, but the cap is what matters in practice. If you want faster wage adjustment in boom periods, consider **increasing `max_wage_increase`** (currently 0.003 = 3.6% cap) rather than changing the speed parameter.

If anything, consider:
- `max_wage_increase = 0.005` (~6% annually) for capturing hot labor markets
- But this is outside the scope of this specific audit

## Sources

1. **Atlanta Fed Wage Growth Tracker:** https://www.atlantafed.org/research-and-data/data/wage-growth-tracker
2. **BLS Employment Cost Index:** https://www.bls.gov/opub/mlr/2023/beyond-bls/a-nonlinear-phillips-curve-wage-rigidities-unemployment-and-inflation.htm
3. **Pew Research (wage changes):** https://www.pewresearch.org/social-trends/2022/07/28/majority-of-u-s-workers-changing-jobs-are-seeing-real-wage-gains/
4. **Chicago Fed Letter (Phillips curve):** https://www.chicagofed.org/publications/chicago-fed-letter/2023/475
5. **New Keynesian wage calibration:** https://sites.nd.edu/esims/files/2024/05/notes_wage_stickiness_sp2024.pdf
6. **Homebase payroll data analysis:** https://www.stlouisfed.org/on-the-economy/2024/jan/revisiting-wage-growth-in-2023
