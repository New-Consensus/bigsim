# Wage Parameter Audit: reservation_decay_rate

## Current Value
- **Value:** 0.005 (0.5% per month)
- **Type:** Float64 monthly decay rate
- **Where Used:** `src/econsim/dynamics/wage_dynamics.jl` line 318:
  ```julia
  decay = params.reservation_decay_rate * h.months_unemployed
  h.reservation_wage *= (1.0 - decay)  # capped at 50% total reduction
  ```

## Real-World Evidence

### Empirical Decline Rates
| Study | Decline Rate | Conversion |
|-------|-------------|------------|
| Krueger & Mueller (2016) | 0.05-0.14% per week | 2.5-7% per year |
| Other cited studies | 0.4% per month | ~5% per year |
| Davis & Krolikowski (2024) | 0.3% per week | ~12% per year (shorter UI) |

### Key Findings
- **Krueger & Mueller (2016):** Reservation wages decline slowly — only 2.5-7% after a full year of unemployment
- Initial reservation wages start **too high** (anchored to prior wages) and decline **too slowly** compared to theoretical models
- Decline is driven primarily by **older workers** and those with **savings**; those relying solely on UI show little adjustment
- Elasticity estimates range from **-0.002 to -0.015** (very small effects per month of unemployment)

## Assessment
✅ **Realistic**

The current value of 0.5% per month (~6% per year) is **well-aligned with empirical evidence**:
- Krueger & Mueller: 2.5-7% annual decline → current 6% is midpoint
- Other studies: ~5% annual decline → very close

The model also includes a **50% cap** on total reduction (floor at min_wage * 0.8), which matches the empirical observation that reservation wages rarely fall below 50-80% of prior wages.

**Recommended Value:** **0.005 (keep current)**

No change needed — this parameter is well-calibrated.

## Plain English

When people are unemployed for a long time, they gradually accept lower-paying jobs. This parameter controls how fast their "minimum acceptable wage" drops each month.

Currently, after 6 months of unemployment, a worker's reservation wage would drop by about 3% (0.5% × 6). After a year, about 6%. This matches real-world studies that find unemployed workers slowly adjust their expectations downward — only about 2-7% lower after a full year out of work.

We keep this as-is. It's one of the better-calibrated parameters in the model, matching actual human behavior fairly closely.

## Sources
- Krueger & Mueller (2016) "A Contribution to the Empirics of Reservation Wages" — AEJ: Economic Policy
- IZA DP 7957 (replication)
- NBER Working Paper W19772
- Davis & Krolikowski (2024) Cleveland Fed Working Paper WP-2423
- Labor Economics (2021) journal article on reservation wage duration elasticity
