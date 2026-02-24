# Reservation Wage Parameter Audit

**Parameter Group:** WageParams.reservation_premium, WageParams.reservation_decay_rate  
**Location:** `/home/zack/repos/beforeit-sim/src/econsim/types/economy.jl`  
**Date:** 2026-02-24

## Current Values
- `reservation_premium`: 1.05 (5% above reference wage)
- `reservation_decay_rate`: 0.02 (2% per month)

## Empirical Evidence

### Krueger & Mueller (2016) - Primary Source
- Study of 6,025 unemployment insurance recipients in New Jersey, surveyed weekly for up to 24 weeks
- **Reservation wage decline rate: 0.05 to 0.14 percent per week**
- Equates to approximately **2.5-7% decline after one year** of unemployment
- The decline is driven mainly by:
  - Workers over age 51 (lower future labor market costs)
  - Those with personal savings over $10,000 (as assets deplete)
- **No decline observed for those relying solely on unemployment insurance benefits**, even near expiration

### European Studies
- European data shows reservation wages decline by approximately **0.4% per month** (5% per year)
- Some studies found "scant evidence of decline" in European countries with generous benefit durations
- The negative elasticity of reservation wage to duration is small: approximately -0.015

### Davis & Krokoliwski (2024)
- Later study finds reservation wages start ~25% below prior wages
- Confirms slower decline in longer-benefit contexts
- Notes that high prior-wage residuals accelerate decline

## Parameter Assessment

### Problem 1: Decay Rate Too Fast
| Metric | Current | Empirical Range | Verdict |
|--------|---------|-----------------|---------|
| Monthly decay | 2.0% | 0.2-0.6% | **10x too fast** |
| Annual decay | 24% | 2.5-7% | **~4-10x too fast** |

The current 2% monthly decay implies unemployed workers accept jobs at nearly any wage after ~1 year. Empirically, reservation wages remain stubborn and decline slowly.

### Problem 2: Initial Premium Plausibly Fine
- Current 5% premium is on the low end but defensible
- Some studies show initial reservation wages near or above prior wages
- 5% is conservative; could argue for 1.10-1.15

## Recommendation

### New Values
- `reservation_premium`: **1.10** (10% above reference — anchors to prior wage more strongly per Krueger & Mueller's finding that workers start "too high")
- `reservation_decay_rate`: **0.005** (0.5% per month — aligns with ~6% annual decline, mid-range of empirical estimates)

### Rationale
1. **10% premium** captures the empirical finding that workers anchor strongly to prior wages, often seeking at least what they made before
2. **0.5% monthly decay** sits in the middle of the empirical range (0.2-0.6%), producing ~6% annual decline — realistic for the US context
3. This creates a more stubborn reservation wage dynamic, matching the observed persistence of unemployment spells in real data

---

## What This Means (Plain English)

When you lose your job, what's the lowest salary you'd accept for a new one? Most people start picky — they want at least what they were making before, or more. But as the months pass and savings dwindle, that number comes down.

This is one of the most studied phenomena in labor economics. Krueger and Mueller (2016) tracked thousands of unemployed workers weekly and found that reservation wages barely move — maybe 2-7% lower after an entire year out of work. Workers with savings see the biggest drops. But here's the kicker: people on unemployment benefits don't budge at all, even as their benefits expire.

The old simulation had workers dramatically lowering their bar — 24% per year! — which would make them accept almost anything after a year unemployed. The real economy doesn't work that way. Workers hold out, which is one reason unemployment can stay elevated. The new parameters capture this stubbornness.

---

## References
- Krueger, A.B. & Mueller, A. (2016). "A Contribution to the Empirics of Reservation Wages." American Economic Journal: Economic Policy.
- Davis, J. & Krokoliwski, J. (2024). Cleveland Fed Working Paper.
- IZA DP 7957, 3289: European reservation wage studies.
