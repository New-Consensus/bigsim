# Gap 5 Deflation Instability Envelope

Generated: 2026-02-22T23:46:25Z

## Scope
- Tier: calibration (`20000` households, `920` firms)
- Seeds: `42,123,456,789,101112`
- Scenarios: `baseline`, `pricing_markup_push`, `pricing_inventory_pressure`, `demand_output_push`, `demand_output_pullback`
- Monthly transmission artifact: `docs/realism_scorecard/artifacts/structure_gap/price_output_transmission_trace_20260222T234339.csv`

## Scenario Means (full horizon)
| scenario | axis | inflation_yoy_pct | nominal_gdp | real_gdp_proxy | avg_markup | inventory_pressure | demand_supply_ratio | avg_capacity_utilization | hard_deflation_share | overshoot_share |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| baseline | baseline | -0.110 | 8281.195 | 66517.346 | 0.319 | -0.874 | 432.257 | 0.896 | 0.337 | 0.024 |
| pricing_markup_push | pricing | 0.490 | 8364.279 | 75894.489 | 0.335 | -0.959 | 386.255 | 0.882 | 0.235 | 0.049 |
| pricing_inventory_pressure | pricing | -0.787 | 6907.126 | 61792.717 | 0.332 | -0.964 | 373.016 | 0.900 | 0.378 | 0.007 |
| demand_output_push | demand_output | 0.792 | 8896.908 | 77297.009 | 0.321 | -0.898 | 418.358 | 0.881 | 0.157 | 0.015 |
| demand_output_pullback | demand_output | -0.834 | 6930.516 | 55627.330 | 0.327 | -0.976 | 440.190 | 0.922 | 0.579 | 0.054 |

## Year-40 Joint Anchor Feasibility
- Inflation YoY band: `1.0..3.2`
- Nominal GDP band: `4300..4850`
- Real GDP band: `8200..9500`
| scenario | seeds_meeting_inflation | seeds_meeting_nominal_gdp | seeds_meeting_real_gdp | seeds_meeting_joint |
|---|---:|---:|---:|---:|
| baseline | 2 | 0 | 0 | 0 |
| pricing_markup_push | 2 | 0 | 0 | 0 |
| pricing_inventory_pressure | 1 | 0 | 0 | 0 |
| demand_output_push | 3 | 0 | 0 | 0 |
| demand_output_pullback | 1 | 0 | 0 | 0 |

## Instability Regions
- **Deflation slump**: `inflation_yoy_pct < -1.0` and `real_gdp_proxy < 60000`.
- **Nominal overshoot**: `inflation_yoy_pct > 3.2` or `nominal_gdp > 12000`.
| scenario | deflation_slump_month_share | nominal_overshoot_month_share |
|---|---:|---:|
| baseline | 0.241 | 0.224 |
| pricing_markup_push | 0.147 | 0.255 |
| pricing_inventory_pressure | 0.276 | 0.051 |
| demand_output_push | 0.122 | 0.225 |
| demand_output_pullback | 0.512 | 0.234 |

## Classification
- **Gap 5 classification: `structure-limited`**.

Rationale:
1. Bounded orthogonal probes fail to produce any joint seed-level closure and still traverse both deflation-slump and nominal-overshoot instability regions, indicating missing nominal-demand stabilizing structure.
2. Pricing-only probes mostly shift markup/inventory channels while demand/output probes mostly shift activity channels, but joint closure remains absent across seeds.
3. Transmission traces show instability envelope behavior: bounded probes remain in deflation regime or move into overshoot windows before anchor closure.
4. Best inflation lift vs baseline: `0.902` percentage points; best real-GDP lift vs baseline: `16.206%`.
5. Maximum instability region shares across scenarios: deflation slump `0.512`, nominal overshoot `0.255`.

## Code-Path Map
- `src/econsim/markets/goods_market.jl`: demand allocation and price-sensitive market clearing.
- `src/econsim/step_phases.jl`: ordering of pricing, production, consumption, and investment phases.
- `src/econsim/dynamics/investment.jl`: investment trigger and capital accumulation transmission into output capacity.
- `src/econsim/dynamics/inventory_dynamics.jl`: inventory coverage feedback into expected demand/production pressure.
- `src/econsim/dynamics/wage_dynamics.jl`: wage-cost pass-through channel into effective nominal dynamics.

## Phase 6 Implication
- Candidate slice: add an explicit nominal-demand anchoring mechanism that coordinates price-setting pressure with demand/output stabilization to avoid persistent deflation or overshoot under bounded settings.
