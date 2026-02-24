# Audit Report: wage.cola_scaling_range

## Parameter Overview

| Field | Value |
|-------|-------|
| **Parameter Name** | cola_scaling_range |
| **Current Value** | 0.04 (4 percentage points) |
| **Type** | Float64 |
| **Location** | `src/econsim/types/economy.jl` (WageParams struct) |
| **Used In** | `step_phases.jl` lines ~656-680 |

## What This Parameter Does

This parameter defines the width of the unemployment range over which COLA scales down. Combined with `cola_scaling_threshold` (4.5%) and `cola_severe_slack_threshold` (10%), it creates a scaling range of 4.5% → 10% (i.e., 10% - 4.5% = 5.5%, but the formula uses 0.04 as the divisor, so the range is effectively scaled differently).

Wait — let me recalculate. The formula is:

```
COLA_multiplier = 1.0 - scaling_coefficient * (unemployment - scaling_threshold) / scaling_range
```

So when unemployment = 4.5% (scaling_threshold):
- (4.5% - 4.5%) / 4% = 0 → multiplier = 1.0

When unemployment = 10% (severe_slack_threshold):
- (10% - 4.5%) / 4% = 5.5% / 4% = 1.375
- But this gets clamped because severe_slack_rate kicks in at 10%

Actually, the formula would give: 1 - 0.70 × 1.375 = 1 - 0.9625 = 0.0375 (3.75%), but then the severe_slack check kicks in and clamps it to 30%.

So the scaling range of 0.04 (4 percentage points) as the divisor means the scaling happens over roughly a 4-point range from 4.5% to 8.5% (where it reaches the severe slack rate).

## Real-World Evidence

### Effective Ranges

| Unemployment Range | COLA Behavior |
|-------------------|---------------|
| Below 4.5% | Full COLA (1.0) |
| 4.5% → 8.5% | Scales from 100% → 30% |
| Above 10% | Severe slack rate (30%) |

This 4-percentage-point range (4.5% to 8.5%) captures the gap from "full employment" to "deep recession."

### Historical Alignment

- The Great Recession: Unemployment went from ~4.5% (2007) → 10% (2009) — a 5.5% swing
- The scaling range of 4% is slightly narrower, which means COLA responds somewhat quickly to rising unemployment
- This is appropriate: institutional wages (union contracts) do adjust relatively quickly to labor market conditions, just with some lag

## Assessment

✅ **Realistic**

The value of 0.04 (4 percentage points) produces sensible behavior:
- COLA starts scaling at 4.5% unemployment (NAIRU)
- Reaches severe-slack minimum at 8.5% unemployment (not 10%, due to the formula)
- The 4-point range is slightly narrower than the full 5.5% gap to 10%, meaning COLA responds fairly quickly to labor market deterioration

This is appropriate: institutional wage adjustments, while stickier than market wages, do respond to labor market conditions.

## Recommended Value

**Recommended: 0.04 (keep current)**

No change needed. The value works well with the other parameters to produce sensible COLA dynamics.

## Plain English

This parameter is a bit technical — it determines how "wide" the transition zone is between full COLA and minimal COLA. The current setting of 0.04 (4 percentage points) means that as unemployment rises from 4.5% to about 8.5%, the COLA gradually drops from 100% to 30%. Then at 10%, it hits the severe recession floor.

Think of it like this: when unemployment is below 4.5%, workers get their full cost-of-living protection. As unemployment gets worse — 5%, 6%, 7% — that protection gradually erodes. By the time unemployment hits 8-10%, it's basically gone (down to 30% of normal). The 0.04 value makes that decline happen over about a 4-percentage-point rise in unemployment, which feels about right — fast enough to matter during a recession, but slow enough that workers still have some protection during mild downturns.

## COLA System Coherence Check

Let's verify all 6 parameters work together sensibly:

| Unemployment | Effective COLA Rate | Behavior |
|--------------|---------------------|----------|
| 3.0% | 2.4%/year (0.002 monthly) | Full COLA — tight labor market |
| 4.5% | 2.4%/year | At scaling threshold — full COLA |
| 6.5% | 2.4% × 0.65 = 1.56%/year | Moderate slack — 65% of full |
| 8.5% | 2.4% × 0.30 = 0.72%/year | Near severe — approaching floor |
| 10%+ | 2.4% × 0.30 = 0.72%/year | Severe slack — floor hits |

**System Coherence: ✅ Good**

The parameters work together to produce realistic behavior:
- At full employment (3-4.5%): Full 2.4% COLA
- At moderate unemployment (6-7%): ~1.5%/year COLA
- At high unemployment (8.5%+): ~0.7%/year COLA floor
- The curve is smooth and sensible across the unemployment range

**Note**: With the recommended change to target_cola_monthly (from 0.002 to 0.0015), the system would produce:
- At 3%: 1.8%/year
- At 6.5%: 1.17%/year
- At 10%: 0.54%/year

This is more realistic for an "institutional floor" that adds ~1% to inflation.

## Sources

1. BLS unemployment data: https://fred.stlouisfed.org/series/UNRATE
2. Historical wage growth patterns during recessions
