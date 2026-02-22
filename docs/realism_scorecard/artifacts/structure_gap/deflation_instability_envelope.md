# Gap 5 Deflation Instability Envelope

Generated: 2026-02-22T23:14:20Z

## Scope
- Tier: calibration (`20000` households, `920` firms)
- Seeds: `42,123,456,789,101112`
- Scenarios: `baseline`, `pricing_markup_push`, `pricing_inventory_pressure`, `demand_output_push`, `demand_output_pullback`
- Monthly transmission artifact: `docs/realism_scorecard/artifacts/structure_gap/price_output_transmission_trace_20260222T231131.csv`

## Scenario Means (full horizon)
| scenario | axis | inflation_yoy_pct | nominal_gdp | real_gdp_proxy | avg_markup | inventory_pressure | demand_supply_ratio | avg_capacity_utilization | hard_deflation_share | overshoot_share |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| baseline | baseline | -0.023 | 8777.667 | 74302.380 | 0.318 | -0.862 | 440.247 | 0.877 | 0.342 | 0.027 |
| pricing_markup_push | pricing | 0.751 | 9165.854 | 78484.898 | 0.333 | -0.909 | 425.195 | 0.882 | 0.265 | 0.080 |
| pricing_inventory_pressure | pricing | -0.264 | 8083.560 | 69213.270 | 0.325 | -0.876 | 402.897 | 0.891 | 0.368 | 0.020 |
| demand_output_push | demand_output | 0.821 | 9465.983 | 83210.828 | 0.316 | -0.852 | 427.942 | 0.863 | 0.193 | 0.028 |
| demand_output_pullback | demand_output | -0.385 | 7725.836 | 63905.042 | 0.327 | -0.973 | 431.764 | 0.907 | 0.504 | 0.077 |

## Year-40 Joint Anchor Feasibility
- Inflation YoY band: `1.0..3.2`
- Nominal GDP band: `4300..4850`
- Real GDP band: `8200..9500`
| scenario | seeds_meeting_inflation | seeds_meeting_nominal_gdp | seeds_meeting_real_gdp | seeds_meeting_joint |
|---|---:|---:|---:|---:|
| baseline | 4 | 0 | 0 | 0 |
| pricing_markup_push | 3 | 0 | 0 | 0 |
| pricing_inventory_pressure | 2 | 0 | 0 | 0 |
| demand_output_push | 1 | 0 | 0 | 0 |
| demand_output_pullback | 3 | 0 | 0 | 0 |

## Instability Regions
- **Deflation slump**: `inflation_yoy_pct < -1.0` and `real_gdp_proxy < 60000`.
- **Nominal overshoot**: `inflation_yoy_pct > 3.2` or `nominal_gdp > 12000`.
| scenario | deflation_slump_month_share | nominal_overshoot_month_share |
|---|---:|---:|
| baseline | 0.261 | 0.377 |
| pricing_markup_push | 0.177 | 0.370 |
| pricing_inventory_pressure | 0.239 | 0.235 |
| demand_output_push | 0.114 | 0.379 |
| demand_output_pullback | 0.429 | 0.328 |

## Classification
- **Gap 5 classification: `structure-limited`**.

Rationale:
1. Orthogonal bounded probes fail to close inflation-output anchors and do not produce sufficient independent movement in nominal stabilization vs real output channels.
2. Pricing-only probes mostly shift markup/inventory channels while demand/output probes mostly shift activity channels, but joint closure remains absent across seeds.
3. Transmission traces show instability envelope behavior: bounded probes remain in deflation regime or move into overshoot windows before anchor closure.
4. Best inflation lift vs baseline: `0.844` percentage points; best real-GDP lift vs baseline: `11.989%`.

## Code-Path Map
- `src/econsim/markets/goods_market.jl`: demand allocation and price-sensitive market clearing.
- `src/econsim/step_phases.jl`: ordering of pricing, production, consumption, and investment phases.
- `src/econsim/dynamics/investment.jl`: investment trigger and capital accumulation transmission into output capacity.
- `src/econsim/dynamics/inventory_dynamics.jl`: inventory coverage feedback into expected demand/production pressure.
- `src/econsim/dynamics/wage_dynamics.jl`: wage-cost pass-through channel into effective nominal dynamics.

## Phase 6 Implication
- Candidate slice: add an explicit nominal-demand anchoring mechanism that coordinates price-setting pressure with demand/output stabilization to avoid persistent deflation or overshoot under bounded settings.
