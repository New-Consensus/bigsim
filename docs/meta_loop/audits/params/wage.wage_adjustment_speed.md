# Wage Parameter Audit: wage_adjustment_speed

## Current Value
- **Value:** 0.02
- **Type:** Float64
- **Location:** `src/econsim/types/economy.jl` - WageParams struct, line ~423
- **Description:** "Moderate adjustment (reduced from 0.03 to prevent wage-price spiral at scale)"

## How It's Used
In `wage_dynamics.jl`, this parameter controls the base rate of wage adjustment:
- Multiplied by `tight_strength` (0-1 scale) when unemployment is below natural rate
- Multiplied by `slack_strength` × `downward_stickiness` when unemployment is above natural rate
- Example: If tight_strength = 0.5, adjustment = 0.02 × 0.5 = 1% wage increase

## Real-World Evidence

**Empirical Studies on Wage Adjustment:**

| Study/Source | Key Finding |
|--------------|-------------|
| St. Louis Fed (2024) | Quarterly wage disequilibrium corrects by ~22% in specific contexts (e.g., healthcare) |
| New York Fed Staff Report 1128 | V/ES (vacancies per effective searcher) strongly correlates with wage growth; 1 SD rise → 0.20 pp higher quarterly wage growth |
| Cleveland Fed | Wage growth surged 2020-2023: 4.8% annual vs 2.8% pre-pandemic |
| Atlanta Fed Wage Tracker | Median year-over-year wage growth ~3.6% in 2025-2026 |

**Interpretation:**
- A 0.02 (2%) monthly base adjustment speed means:
  - At full tightness (tight_strength = 1.0): 2% wage change per month
  - At half tightness: 1% wage change per month
  - Annualized at full: ~27% (but capped by max_wage_increase)

This is consistent with empirical evidence showing wage adjustments happen, but not instantaneously. The 2% monthly base allows meaningful but not explosive wage dynamics.

## Historical Range
- Pre-pandemic (2010-2019): ~2-3% annual wage growth
- Post-pandemic boom (2021-2022): 5-7% annual wage growth
- 2023-2024: 4-5% annual wage growth (moderating)
- Maximum on record: 15.54% (April 2021)

## Assessment
🟡 **Value is reasonable but on the high side**

The current value of 0.02 (2% monthly) is on the higher end of empirical estimates but reasonable for an agent-based model that needs faster dynamics than real-world time. However:
- At scale (10K+ agents), this can create wage-price spirals
- The comment notes it was already reduced from 0.03 for this reason

## Recommended Value
- **New value:** 0.015 (1.5% monthly base)
- **Rationale:** 
  - Still allows meaningful wage adjustment
  - Reduces risk of wage-price spiral at scale
  - Closer to empirical quarterly correction rate (~22% ≈ 8% monthly, but we apply multipliers)

**Alternative:** Keep at 0.02 but ensure `max_wage_increase` cap is binding to prevent runaway dynamics.

## Code Change Required
**RECOMMENDED (not required).**

If keeping current dynamics: No change needed if max_wage_increase cap is working properly.

If adjusting: Change in `src/econsim/types/economy.jl`:
- Line ~423: `wage_adjustment_speed::Float64 = 0.02` → `wage_adjustment_speed::Float64 = 0.015`

## Plain English
This parameter controls how quickly wages respond to labor market conditions. Think of it as the "speed limit" for wage changes — when jobs are plentiful (low unemployment), wages rise; when jobs are scarce, wages fall. We set it to 2% per month as a base rate, which is then scaled based on how tight or slack the labor market is. This is faster than real-world adjustment (which happens over quarters), but agent-based models need faster dynamics to produce interesting behavior within reasonable simulation timeframes. The parameter was already reduced from 3% to prevent wage-price spirals when running at scale.

---

## Sources
1. St. Louis Federal Reserve. "Nominal Wage Adjustments in High-Inflation Tight Labor Markets." Review, October 2024. https://www.stlouisfed.org/publications/review/2024/oct/nominal-wage-adjustments-high-inflation-tight-labor-markets
2. New York Fed. "Labor Market Tightness and Wage Growth." Staff Report 1128. https://www.newyorkfed.org/medialibrary/media/research/staff_reports/sr1128.pdf
3. Atlanta Federal Reserve. "Wage Growth Tracker." https://www.atlantafed.org/research-and-data/data/wage-growth-tracker
4. Cleveland Fed. "Wage Growth, Labor Market Tightness, and Inflation." 2024. https://www.clevelandfed.org/publications/economic-commentary/2024/ec-202415-wage-growth-labor-market-tightness-and-inflation
