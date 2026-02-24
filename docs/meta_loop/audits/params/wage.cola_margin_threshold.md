# Wage Parameter Audit: cola_margin_threshold

## Current Value
- **Value:** 0.05 (5% profit margin threshold)
- **Type:** Float64 (profit margin as fraction)
- **Where Used:** `src/econsim/step_phases.jl` line 681:
  ```julia
  cola_scale = clamp(f_margin / wage_params.cola_margin_threshold, 0.0, 1.0)
  effective_cola = cola_rate * cola_scale
  ```

## Real-World Evidence

### Corporate Profit Margins
| Period | Average Margin | Source |
|--------|---------------|--------|
| 1979-2019 (historical) | ~13% | St. Louis Fed |
| 2021-2022 (post-pandemic) | 15-16% | EPI analysis |
| 2023 (normalizing) | ~9% | NY Fed |
| Small/medium firms | 5-8% | Various estimates |

### Key Findings
- **Historical average:** Non-financial corporate sectors ~13% profit margin
- **Recent spike:** Margins reached 15-16% in 2021-2022, contributing 40-50% to price inflation
- **2023 normalization:** Margins fell to ~9%, near pre-pandemic levels
- **Small firm margins:** Typically 5-8% — the comment in code notes "Average corporate margins are 5-8%, not 10%"

### COLA in Practice
- Social Security COLA averages 2-2.5% annually (1985-2025)
- Most private sector COLA is informal/market-driven, not contractual
- Firms with thin margins (5-10%) face pressure to skip/defer wage increases

## Assessment
✅ **Realistic**

The current value of 5% is **reasonable**:
- Aligns with the lower bound of average firm margins (5-8%)
- Allows marginally profitable firms to receive partial COLA
- Above-threshold firms get full COLA, matching most corporate practice
- The code comment explicitly acknowledges margins are "5-8%, not 10%"

**Recommended Value:** **0.05 (keep current)**

No change needed. This threshold appropriately gates COLA on firm profitability:
- Firms with >5% margin: full COLA
- Firms with <5% margin: proportionally reduced
- Unprofitable firms (margin ≤ 0): no COLA

This mechanism prevents COLA from pushing marginally profitable firms into losses — a reasonable real-world constraint.

## Plain English

This parameter decides how profitable a company needs to be before it can afford to give workers a cost-of-living raise (COLA). Think of it as a "can we afford this?" check.

The current setting says a company needs at least 5% profit margin to give full COLA. If they only make 2.5% profit, they can only give half the COLA. If they're losing money, no COLA.

Research shows average company margins are 5-13%, so 5% is a sensible threshold — it lets even fairly lean companies give modest raises, but protects the really struggling ones from being forced into unsustainable labor costs.

We keep this as-is. It's well-calibrated.

## Sources
- Economic Policy Institute (EPI) "Profits and Price Inflation"
- St. Louis Fed corporate profit data
- NY Fed "Do Corporate Profits Increase When Inflation Increases?" (July 2022)
- Yale SOM Insights "Big Companies Are Not the Inflation Villain"
- Cato Institute "New Nonsense on Profit-Driven Inflation"
- BLS / Social Security Administration COLA historical data
