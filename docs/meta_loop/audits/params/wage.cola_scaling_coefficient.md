# Audit Report: wage.cola_scaling_coefficient

## Parameter Overview

| Field | Value |
|-------|-------|
| **Parameter Name** | cola_scaling_coefficient |
| **Current Value** | 0.70 |
| **Type** | Float64 |
| **Location** | `src/econsim/types/economy.jl` (WageParams struct) |
| **Used In** | `step_phases.jl` lines ~656-680 |

## What This Parameter Does

This coefficient controls how steeply COLA scales down as unemployment rises between the scaling threshold (4.5%) and the severe slack threshold (10%). The formula is:

```
COLA_multiplier = 1.0 - 0.70 * (unemployment - 0.045) / 0.04
```

A higher coefficient means COLA drops off faster as unemployment rises.

## Real-World Evidence

### How the Scaling Works

| Unemployment | COLA Multiplier |
|--------------|-----------------|
| 4.5% (threshold) | 1.00 (100%) |
| 6.5% | 1 - 0.70 × (0.065-0.045)/0.04 = 0.65 (65%) |
| 8.5% (severe slack) | 1 - 0.70 × (0.085-0.045)/0.04 = 0.30 (30%) |

### Wage Growth Evidence

- **At 4.5% unemployment**: Wage growth typically 3-4% (full employment dynamics)
- **At 6.5% unemployment**: Moderate slack, wage growth slows to 2-2.5%
- **At 8.5% unemployment**: Significant slack, wage growth near 1%
- **At 10%+ unemployment**: Severe, wage growth ~0-1%

### Phillips Curve Slope

- Pre-1980: Slope ~0.67 (steep — small unemployment changes had big inflation effects)
- Post-2000: Slope ~0.03 (flat — unemployment changes have minimal inflation effects)

The coefficient of 0.70 represents a moderately steep response, which is appropriate for institutional wage dynamics (which are stickier than pure market wages).

## Assessment

✅ **Realistic**

The coefficient of 0.70 produces a reasonable scaling curve:
- At 6.5% unemployment: 65% of full COLA (wage growth slowed but still meaningful)
- At 8.5% unemployment: 30% of full COLA (approaching severe slack minimum)

This mirrors actual wage behavior: even in moderate recessions, institutional wage protections (union contracts, minimum wages) provide some floor, but by the time unemployment hits 8-10%, that floor is very low.

## Recommended Value

**Recommended: 0.70 (keep current)**

No change needed. The value produces sensible interpolation between full COLA and severe-slack COLA.

## Plain English

This parameter controls how fast COLA gets cut as unemployment rises. Think of it like a sliding scale: the worse the job market, the less employers can afford to give workers cost-of-living adjustments.

The current setting of 0.70 means that when unemployment goes from 4.5% up to 8.5%, the COLA gradually drops from 100% down to 30%. At 6.5% unemployment (roughly what we saw in 2012-2013 after the Great Recession), workers would still get about 65% of their normal COLA — not full, but not nothing either.

This matches what you'd expect in the real world: during a mild recession, union contracts and minimum wage laws still provide some protection, but as things get worse, employers have to freeze or cut wages. The 0.70 coefficient captures that realistic gradual decline.

## Sources

1. BLS wage growth data: https://fred.stlouisfed.org/series/COMPUW
2. Phillips curve research: https://www.nber.org/digest/sep19/phillips-curve-still-useful-guide-policymakers
3. Ball & Mankiw (1995) on menu costs and price rigidity
