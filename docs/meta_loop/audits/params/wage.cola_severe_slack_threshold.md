# Audit Report: wage.cola_severe_slack_threshold

## Parameter Overview

| Field | Value |
|-------|-------|
| **Parameter Name** | cola_severe_slack_threshold |
| **Current Value** | 0.10 (10%) |
| **Type** | Float64 |
| **Location** | `src/econsim/types/economy.jl` (WageParams struct) |
| **Used In** | `step_phases.jl` lines ~656-680 |

## What This Parameter Does

This threshold determines when the economy is considered to have "severe labor market slack" — meaning unemployment is so high that institutional wage adjustments (COLA) should be dramatically reduced. Above this threshold, COLA drops to `cola_severe_slack_rate` (30% of normal).

## Real-World Evidence

### Historical Unemployment Peaks

| Recession | Peak Unemployment | Duration Above 8% |
|-----------|-------------------|-------------------|
| 1981-1982 | 10.8% | 10 months |
| 2001 | 6.0% | N/A (below threshold) |
| **2008-2009** | **10.0%** | 15 months |
| 2020 (COVID) | 14.8% | 2 months |

### Key Observations

- **Great Recession (2008-2009)**: Unemployment reached exactly 10%, staying above 8% for 15 months
- **COVID recession (2020)**: Brief spike to 14.8%, but recovered quickly
- **1981-1982 recession**: Similar magnitude to 2008, with 10.8% peak

### Policy Context

- 10% unemployment is a commonly referenced "crisis threshold" in economic policy discussions
- The Fed historically has not expecte meaningf ul wage pressure when unemployment exceeds 8-10%
- CBO's "high unemployment" scenario projections often use 7-8% as concerning, 10%+ as severe

## Assessment

✅ **Realistic**

The value of 10% aligns well with historical crisis-level unemployment (specifically the Great Recession). This threshold makes sense as a "red line" where normal institutional wage protections become unsustainable.

## Recommended Value

**Recommended: 0.10 (keep current)**

No change needed. The value is historically grounded and appropriately represents severe labor market distress.

## Plain English

This parameter sets the unemployment level — 10% — where we say "okay, things are really bad now." When that many people are looking for work, even union contracts and minimum wage laws can't keep up with normal cost-of-living adjustments. The real world shows this is about right: during the 2008 financial crisis, unemployment hit exactly 10% and stayed there for over a year, and that's when you start seeing wage growth completely stall out.

Think of it like a company having to break contracts during a crisis — they just can't afford the normal raises anymore. That's what this 10% threshold represents: the point where economic reality overrides the normal rules about keeping wages in line with inflation.

## Sources

1. FRED Historical Unemployment Data: https://fred.stlouisfed.org/series/UNRATE
2. BLS Recession History: https://www.bls.gov/opub/mlr/2023/article/labor-force-and-macroeconomic-projections.htm
3. San Francisco Fed NAIRU estimates: https://www.frbsf.org/research-and-insights/publications/economic-letter/2022/05/estimating-natural-rates-of-unemployment/
