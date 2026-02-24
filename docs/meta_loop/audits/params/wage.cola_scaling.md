# Audit Report: COLA Scaling Parameters Under Labor Slack

**Parameter Group:** `param.wage.cola_scaling_*` (5 parameters)
**Date:** 2026-02-24
**Status:** AUDIT COMPLETE

---

## Current Parameters

| Parameter | Current Value | Description |
|-----------|---------------|-------------|
| `cola_scaling_threshold` | 0.06 (6%) | Unemployment above which COLA starts scaling down |
| `cola_scaling_coefficient` | 0.70 | Interpolation coefficient for COLA scaling |
| `cola_scaling_range` | 0.04 | Range (as divisor) over which COLA scales (6% → 10%) |
| `cola_severe_slack_threshold` | 0.10 (10%) | Unemployment above which → severe slack regime |
| `cola_severe_slack_rate` | 0.30 (30%) | COLA multiplier in severe slack |

**Location:** `/home/zack/repos/beforeit-sim/src/econsim/types/economy.jl` → `WageParams` struct

---

## Research Findings

### 1. Wage Phillips Curve Elasticity
Empirical estimates of the wage Phillips curve elasticity in the US range from **0.18 to 0.5**, depending on the time period and model specification (source: Federal Reserve Bank of Philadelphia, Chicago Fed, BLS). Post-2020 data suggests the curve has steepened.

### 2. Great Recession Evidence (2009-2010)
- **Unemployment peak:** 10.0% (October 2009)
- **Wage growth (ECI):** Dropped from 3.6% (March 2007) to **1.3%** (December 2009)
- **Implied multiplier:** 1.3/3.6 ≈ **36%** of pre-recession wage growth
- This is remarkably close to the current model's severe slack rate of 30%

### 3. Downward Nominal Wage Rigidity
- Workers strongly resist nominal wage cuts
- Firms respond with **wage freezes** rather than cuts
- This creates a "ratchet effect" where wage growth falls during recessions but doesn't recover as quickly

### 4. State-Level Phillips Curve Evidence
- State-level regression shows slope of **-0.24** (Federal Reserve Bank of St. Louis)
- At higher unemployment, probability and magnitude of wage increases both decline
- At 10% unemployment, average monthly wage increases were ~0.3-0.4% vs 0.5%+ at lower rates

### 5. COLA Prevalence
- Only ~9% of US workers have explicit COLA provisions
- Most wage growth comes from general raises, promotions, and job-switching
- The model's COLA is a stylized representation of institutional wage-setting

---

## Analysis

### Current Scaling Behavior

The model implements:
- **Full COLA** when unemployment < 6%
- **Linear interpolation** from 6% to 10% unemployment
- **Severe slack floor** at 30% of COLA above 10% unemployment

### Issues Identified

**Issue 1: Threshold Too High**
The `cola_scaling_threshold` of 6% is above the estimated natural rate of unemployment (NAIRU ≈ 4-5%). The wage Phillips curve relationship should begin affecting wage growth well before unemployment reaches 6%. Empirically, wage growth begins decelerating around 4-5% unemployment and slows significantly by 6%.

**Issue 2: Scaling Range Reasonable**
The 4-percentage-point range (6% → 10%) aligns with historical patterns. During the Great Recession, wage growth fell sharply between 2008-2010 as unemployment rose from ~5% to 10%.

**Issue 3: Severe Slack Rate Reasonable**
The 30% floor is well-supported by Great Recession data (actual was ~36%). It captures the reality that even in severe downturns, some wage growth persists due to:
- Seniority-based raises
- Promotions
- Job-switching
- Institutional inertia

---

## Recommendation

**Adjust `cola_scaling_threshold` from 6% to 4.5%**

Rationale:
1. The natural rate (NAIRU) is estimated at 4-5% in modern US data
2. Wage growth begins decelerating below the natural rate (wage pressure builds)
3. At 4.5% unemployment, labor markets are tight enough that full COLA is appropriate
4. This brings the model closer to empirical Phillips curve behavior

**No changes to other parameters:**
- `cola_severe_slack_rate` = 30% is well-calibrated to Great Recession evidence (~36%)
- `cola_scaling_range` = 4% is reasonable for the interpolation window
- `cola_scaling_coefficient` = 0.70 controls the interpolation shape appropriately

---

## What This Means (Plain English)

When lots of people are out of work, even companies that want to give cost-of-living raises start holding back. This is the Phillips Curve in action — high unemployment puts downward pressure on wages. Our model captures this by reducing COLA raises as unemployment rises: full raises below 6%, partial raises from 6-10%, and only 30% of normal raises above 10%.

The question is whether these thresholds match how wages actually behave in downturns. Our research shows that wage growth actually starts slowing earlier than 6% unemployment — around 4-5% is when labor markets tighten enough to push wages up. So we're adjusting the threshold down to 4.5% to better match the real world.

The 30% floor at very high unemployment (10%+) is actually pretty accurate. During the Great Recession, when unemployment hit 10%, wage growth fell to about a third of its pre-recession level. Even in bad times, some raises still happen — people get promoted, switch jobs, or have seniority. Our model captures this.

---

## Verdict

| Parameter | Old Value | New Value | Change |
|-----------|-----------|-----------|--------|
| `cola_scaling_threshold` | 0.06 (6%) | 0.045 (4.5%) | -1.5pp |

**Verdict:** ADJUST NEEDED — threshold too high relative to NAIRU

---

## Summary

The COLA scaling threshold should be lowered from 6% to 4.5% to align with empirical estimates of the natural rate of unemployment and wage Phillips curve behavior. The severe slack rate of 30% is well-calibrated to Great Recession evidence.
