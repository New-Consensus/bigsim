# Phase 9 Step 3: Universal Deflation Bias Diagnostics

Generated: 2026-02-24T06:15:37Z

## Scope
- Seeds: `42,123,456,789,101112`
- Deflation trace CSV: `docs/realism_scorecard/artifacts/phase9/seed_regime_deflation_trace_20260224T061335.csv`
- Deflation summary CSV: `docs/realism_scorecard/artifacts/phase9/seed_regime_deflation_summary_20260224T061335.csv`
- Early diagnostic window: months `1..120`

## Ranked Deflation Pressure Drivers
| rank | driver | affected_seed_share | code_locus | trigger_proxy |
|---:|---|---:|---|---|
| 1 | Wage drift below price stabilization floor | 0.400 | src/econsim/dynamics/wage_dynamics.jl | `early120_wage_slack_share > 0.40` |
| 2 | Markup compression under persistent slack | 0.200 | src/econsim/markets/goods_market.jl | `early120_markup_compression_share > 0.40` |
| 3 | Weak nominal demand growth | 0.000 | src/econsim/markets/goods_market.jl; src/econsim/step_phases.jl | `early120_demand_weak_share > 0.40` |
| 4 | Inventory overhang and supply-demand gap | 0.000 | src/econsim/dynamics/inventory_dynamics.jl; src/econsim/markets/goods_market.jl | `early120_inventory_overhang_share > 0.40` |

## Seed-Level Deflation Summary
| seed | deflation_share_1_120 | deflation_share_full | demand_weak_share_1_120 | wage_slack_share_1_120 | markup_compression_share_1_120 | inventory_overhang_share_1_120 | avg_monthly_inflation_1_120 | avg_monthly_inflation_y35_40 |
|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| 42 | 0.933 | 0.650 | 0.308 | 0.742 | 0.400 | 0.000 | -0.247 | -0.043 |
| 123 | 0.892 | 0.781 | 0.292 | 0.242 | 0.275 | 0.000 | -0.155 | -0.030 |
| 456 | 0.842 | 0.744 | 0.117 | 0.375 | 0.158 | 0.000 | -0.123 | -0.048 |
| 789 | 0.975 | 0.798 | 0.083 | 0.308 | 0.433 | 0.000 | -0.144 | -0.097 |
| 101112 | 0.925 | 0.671 | 0.058 | 0.458 | 0.392 | 0.000 | -0.203 | -0.163 |

## Step 3 Hypothesis Toggles (Design Only)
- `goods_market`: damp weak-demand markdown feedback and add markup reversion floor under multi-month inventory overhang.
- `wage_dynamics`: add recession-state wage floor guard that prevents wage declines when inflation is already negative and margins are above survivability threshold.
- `inventory_dynamics`: tighten positive-inventory target adjustments when demand growth is negative for multiple months.
- These are mechanism-level hypotheses only; no structural change is retained in this diagnostic step.
