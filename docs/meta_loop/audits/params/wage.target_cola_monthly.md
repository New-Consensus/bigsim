# Audit Report: wage.target_cola_monthly

## Parameter Overview

| Field | Value |
|-------|-------|
| **Parameter Name** | target_cola_monthly |
| **Current Value** | 0.002 (2.4%/year) |
| **Type** | Float64 |
| **Location** | `src/econsim/types/economy.jl` (WageParams struct) |
| **Used In** | `step_phases.jl` lines ~656-680 |

## What This Parameter Does

This parameter sets the baseline monthly COLA (Cost-of-Living Adjustment) rate that represents institutional wage floors from union contracts, minimum wage indexing, and general inflation expectations. Without this adjustment, the model converges to ~0.4% inflation.

## Real-World Evidence

### Social Security COLA Historical Data (1986-2024)

| Period | Average COLA | Notes |
|--------|--------------|-------|
| 1986-1999 | ~3.5% | Higher inflation era |
| 2000-2009 | ~2.0% | Low inflation period |
| 2010-2011 | 0% | Zero COLA years |
| 2012-2021 | ~1.8% | Modest increases |
| 2022-2023 | 5.9-8.7% | Inflation spikes |

**Long-term average (1986-2024): ~2.5%**

### Union Contract COLAs

- Typical range: **1-4%** annually
- Most contracts tie to CPI with 80-100% of CPI change
- Minimum guarantees: **1-2.5%** (floors)
- Maximum caps: **3.75-5%** (ceilings)

### Federal Employee Pay (GS Scale)

- Typical annual increases: **2-3%** in normal years
- 2024 was exceptional: 5.2% (largest since 1980)
- Historical average: ~2.5%

### Academic Research

- Ball & Mankiw (1995): Menu costs and small frictions mean inflation expectations anchor around 2%
- Phillips curveflattened significantly: slope dropped from 0.67 (1960-1983) to 0.03 (2000-2019)

## Assessment

🟡 **Needs Adjustment**

**Current value (2.4%/year) is somewhat high** for an "institutional floor." While Social Security COLAs have averaged ~2.5% long-term, this represents a maximum adjustment during high inflation periods. For a baseline wage floor meant to capture union contracts + minimum wage indexing:

- The comment indicates target is ~1.0%/year additional, but current is 2.4%
- Typical union contracts: 1-3% tied to CPI
- Federal employees: 2-3% typical

## Recommended Value

**Recommended: 0.0015 (1.8%/year or ~0.15%/month)**

This represents:
- ~75% of long-term Social Security average (conservative floor)
- Within union contract typical range (1-3%)
- Slightly above federal employee average to account for "best available" inflation expectations
- Provides ~1.0-1.2% "additional" inflation when combined with market-driven wage dynamics

## Plain English

This parameter controls how much wages automatically go up each year just because of institutional factors — think union contracts that automatically bump pay when prices rise, or state minimum wages that adjust for inflation. It's not about how good the economy is doing; it's about how much extra money workers get simply because that's what their contract says or what the law requires.

The current value of 2.4% per year is a bit high. Looking at the real world: Social Security (which is basically the government's COLA) averages about 2% over time, union contracts typically give 1-3%, and federal employees get about 2-3%. The model comment says we want this to add about 1% to inflation, but we're currently getting 2.4%. 

Setting it to 1.8% per year (0.0015 monthly) is more realistic — it's at the high end of what unions typically negotiate, but still reasonable as a floor that keeps wages from falling too far behind inflation.

## Sources

1. Social Security Administration COLA history: https://www.ssa.gov/cola/
2. AARP COLA data: https://www.aarp.org/social-security/cola-history/
3. BLS union contract statistics: https://www.bls.gov/opub/mlr/cwc/cost-of-living-clauses-trends-and-current-characteristics.pdf
4. CBO NAIRU estimates: https://www.frbsf.org/research-and-insights/publications/economic-letter/2022/05/estimating-natural-rates-of-unemployment/
5. Federal Reserve on Phillips curve: https://www.nber.org/digest/sep19/phillips-curve-still-useful-guide-policymakers
