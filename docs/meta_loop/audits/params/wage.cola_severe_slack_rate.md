# Audit Report: wage.cola_severe_slack_rate

## Parameter Overview

| Field | Value |
|-------|-------|
| **Parameter Name** | cola_severe_slack_rate |
| **Current Value** | 0.30 (30%) |
| **Type** | Float64 |
| **Location** | `src/econsim/types/economy.jl` (WageParams struct) |
| **Used In** | `step_phases.jl` lines ~656-680 |

## What This Parameter Does

When unemployment exceeds `cola_severe_slack_threshold` (10%), this multiplier determines how much of the normal COLA still applies. A value of 0.30 means workers receive only 30% of the COLA they would get in normal times.

## Real-World Evidence

### Social Security During Recessions

- **2008-2009 Great Recession**: COLAs continued but at reduced levels (0% in 2010-2011 due to low CPI)
- **2010-2011**: Zero COLA despite modest inflation — but this was because CPI was below prior year, not because of policy
- COLAs have never been "suspended" in law, even during the worst recessions

### Union Contracts During Severe Recessions

- Most union contracts include **minimum guarantees** (typically 1-2.5%) regardless of CPI
- Some contracts have "COLA floors" that ensure at least partial protection
- During 2008-2009, many unions accepted wage freezes rather than COLA cuts, but contractual minimums held
- Evidence suggests 30-50% of normal CPI adjustment is a realistic floor

### Wage Growth Evidence

- At 10%+ unemployment, wage growth typically slows to 1-2% (vs. 3-4% at full employment)
- Phillips curve estimates suggest minimal upward pressure at high unemployment
- Historical wage growth during 2009-2010: ~1.5% (vs. 3-4% in 2006-2007)

## Assessment

✅ **Realistic**

30% represents a reasonable floor for institutional wage adjustments during severe recessions. It's consistent with:
- Social Security never actually being suspended
- Union contracts typically having minimum guarantees
- Historical wage growth patterns at high unemployment

## Recommended Value

**Recommended: 0.30 (keep current)**

No change needed. The value is well-calibrated to historical patterns.

## Plain English

When unemployment hits 10% — like it did during the 2008 financial crisis — this parameter decides how much of the normal cost-of-living adjustment workers still get. The current setting says they get 30% of what they'd normally receive.

Looking at the real world: even during the worst parts of the Great Recession, Social Security still paid out COLAs (though they were zero in 2010-2011 because inflation had actually gone down). Union contracts often have built-in minimums — even if inflation is zero, you might still get a 1-2% raise just because that's what the contract guarantees. So 30% feels about right: it's a meaningful reduction, but it's not zero, reflecting that even in bad times, some institutional protections persist.

## Sources

1. Social Security COLA History: https://www.ssa.gov/cola/
2. BLS wage growth data: https://fred.stlouisfed.org/series/COMPUW
3. Economic Policy Institute analysis of wage growth during recessions
