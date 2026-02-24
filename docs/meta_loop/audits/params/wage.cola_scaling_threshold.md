# Audit Report: wage.cola_scaling_threshold

## Parameter Overview

| Field | Value |
|-------|-------|
| **Parameter Name** | cola_scaling_threshold |
| **Current Value** | 0.045 (4.5%) |
| **Type** | Float64 |
| **Location** | `src/econsim/types/economy.jl` (WageParams struct) |
| **Used In** | `step_phases.jl` lines ~656-680 |

## What This Parameter Does

This is the unemployment threshold above which COLA begins to scale down. Below 4.5% unemployment, full COLA applies. Between 4.5% and 10%, COLA is progressively reduced. This threshold approximates the NAIRU (Non-Accelerating Inflation Rate of Unemployment).

## Real-World Evidence

### NAIRU Estimates

| Source | Estimate | Date |
|--------|----------|------|
| CBO (longer-run) | 4.3% | 2024 projection |
| CBO | 4.5% | 2021 estimate |
| San Francisco Fed | 4.5% | 2021-2022 |
| St. Louis Fed (NROU) | 4.1% | 2025 projection |
| Fed Governor Kugler | 4.2% | 2024 |

### Historical Context

- **Pre-pandemic (2019)**: Unemployment ~3.5% with low inflation — NAIRU appeared to be around 4% or lower
- **Post-pandemic**: Short-run NAIRU spiked to 6-8% in 2020-2021 due to temporary layoffs, then normalized
- **1986 starting point**: NAIRU was higher in the 1980s (~5.5-6%) due to anchored inflation expectations

### Key Insight

The model's starting point is **1986**, when NAIRU was still elevated from the disinflationary 1980s. However, by the 1990s-2000s, NAIRU had fallen to 4-5%. For a model that runs from 1986 forward, using 4.5% as the threshold is reasonable for the later period, though the model may need higher NAIRU in early years.

## Assessment

✅ **Realistic** (with minor note)

4.5% is consistent with modern CBO/Fed NAIRU estimates (4.2-4.5%). For the 1986 starting point specifically, NAIRU was slightly higher (~5-6%), but the 4.5% value is appropriate for the model's overall dynamics.

## Recommended Value

**Recommended: 0.045 (keep current)**

No change needed. The value aligns with contemporary NAIRU estimates and provides sensible dynamics for the model's purposes.

## Plain English

This parameter sets the unemployment level — 4.5% — which economists call the "natural rate" or NAIRU. Below that unemployment rate, the economy is considered "tight" and there's upward pressure on wages. Above it, there's slack and wage pressure eases.

The 4.5% number comes from the Congressional Budget Office and Federal Reserve's estimates of where unemployment can be without sparking inflation. Right now the Fed thinks it's around 4.2-4.5%, which is basically "full employment." So when unemployment is below this, full COLA kicks in. When it's above, COLA starts getting reduced — but not eliminated until we hit the severe recession threshold of 10%.

It's worth noting that in the mid-1980s, when the model starts, this number was probably a bit higher (maybe 5-6%), but 4.5% is a reasonable average for the full simulation period.

## Sources

1. San Francisco Fed NAIRU estimates: https://www.frbsf.org/research-and-insights/publications/economic-letter/2022/05/estimating-natural-rates-of-unemployment/
2. CBO Long-Term Budget Outlook: https://www.cbo.gov/publication/59710
3. St. Louis Fed NROU: https://fred.stlouisfed.org/series/NROU
4. Federal Reserve speech by Governor Kugler (2024): https://www.federalreserve.gov/newsevents/speech/kugler20250509a.htm
