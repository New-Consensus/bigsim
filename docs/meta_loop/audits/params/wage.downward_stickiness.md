# Wage Parameter Audit: downward_stickiness

## Current Value
- **Value:** 0.5 (downward adjustments at 50% of upward speed)
- **Type:** Float64 multiplier (0-1)
- **Where Used:** `src/econsim/dynamics/wage_dynamics.jl` line 187:
  ```julia
  adjustment = params.wage_adjustment_speed * slack_strength * params.downward_stickiness
  ```

## Real-World Evidence

### Nominal Wage Rigidity
- ** Schmitt-Grohé & Uribe (2012):** Only ~2.5% of workers experience nominal wage cuts annually
- **CPS/SIPP microdata:** Nominal wage cuts are rare; rigidity increases during recessions
- **Bewley (1999):** Wage cuts cause severe morale/hiring problems; firms prefer layoffs

### Asymmetric Adjustment Evidence
| Finding | Source |
|---------|--------|
| Wage decreases: ~2x elasticity of increases | Estonian firm data (ECB WP 1340) |
| Firms respond **faster** to negative shocks | Multiple studies |
| Collective agreements intensify downward rigidity | IZA DP 16684 |
| DNWR amplifies employment losses in recessions | Fed research |

### Key Distinction
**Nominal downward rigidity** (wages don't fall in dollar terms) ≠ **Asymmetric speed** (wages adjust slower downward)

The evidence suggests:
1. **Nominal cuts are rare** — true, ~2.5% of workers
2. **But when adjustments happen**, firms often respond faster to negative shocks (protecting margins)
3. The current parameter models speed asymmetry, not nominal floors

## Assessment
🟡 **Needs Adjustment (Direction May Be Wrong)**

The current parameter assumes **downward adjustments are slower** than upward (0.5 = half speed). However:

1. Evidence suggests firms often respond **faster** to negative shocks (protecting margins)
2. The 0.5 value is aggressive — it makes wages very rigid downward
3. The parameter interacts with `wage_adjustment_speed` (0.02) and `max_wage_decrease` (0.001), creating very slow decline

**Recommended Value:** **0.7 or higher** (or reconsider the interpretation)

If the model intends 0.5 to mean "downward is 50% of upward," evidence suggests this is too conservative. A value closer to 0.7-0.8 would allow faster downward adjustment to reflect firms' margin-protection behavior.

**Alternative interpretation:** If the code already includes nominal floor mechanisms (`max_wage_decrease` at 0.1%/month), the stickiness parameter may be redundant or overly restrictive.

## Plain English

This parameter controls how slowly wages fall during bad economic times compared to how fast they rise during good times. The idea is that employers are reluctant to cut pay — they'd rather lay off workers instead.

The current setting says wages fall at half the speed they rise. Research shows employers do indeed rarely cut nominal wages (only about 2.5% of workers get pay cuts in a typical year). However, studies also find that when firms do adjust wages, they often react *faster* to negative shocks to protect their margins — the opposite of what this parameter assumes.

We recommend adjusting this upward to 0.7-0.8, or reconsidering whether the separate `max_wage_decrease` parameter already captures the nominal rigidity this was meant to model. The combination of both may be creating unrealistically slow wage declines during recessions.

## Sources
- Schmitt-Grohé & Uribe (2012) "What's News in Business Cycles" — NBER
- Bewley (1999) "Why Wages Don't Fall During a Recession"
- ECB Working Paper 1340 "Asymmetric Wage Adjustment"
- Federal Reserve Bank of San Francisco WP 2013-08
- IZA DP 16684 "Asymmetric Wage Adjustment and Employment"
- Cleveland Fed Working Paper 2023
