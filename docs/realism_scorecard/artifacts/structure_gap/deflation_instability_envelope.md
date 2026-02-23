# Gap 5 Deflation Instability Envelope

Generated: 2026-02-23T00:01:17Z

## Scope
- Tier: calibration (`20000` households, `920` firms)
- Seeds: `42,123,456,789,101112`
- Scenarios: `baseline`, `pricing_markup_push`, `pricing_inventory_pressure`, `demand_output_push`, `demand_output_pullback`
- Monthly transmission artifact: `docs/realism_scorecard/artifacts/structure_gap/price_output_transmission_trace_20260222T235829.csv`

## Scenario Means (full horizon)
| scenario | axis | inflation_yoy_pct | nominal_gdp | real_gdp_proxy | avg_markup | inventory_pressure | demand_supply_ratio | avg_capacity_utilization | hard_deflation_share | overshoot_share |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| baseline | baseline | -0.376 | 7789.819 | 65022.152 | 0.318 | -0.876 | 417.874 | 0.888 | 0.328 | 0.001 |
| pricing_markup_push | pricing | 1.012 | 9791.497 | 83096.529 | 0.332 | -0.875 | 438.246 | 0.882 | 0.163 | 0.050 |
| pricing_inventory_pressure | pricing | 0.161 | 9546.244 | 83820.267 | 0.325 | -0.865 | 445.200 | 0.865 | 0.314 | 0.072 |
| demand_output_push | demand_output | 0.751 | 9281.778 | 79431.315 | 0.318 | -0.859 | 434.047 | 0.867 | 0.183 | 0.012 |
| demand_output_pullback | demand_output | -0.624 | 7337.626 | 56701.586 | 0.327 | -0.981 | 440.019 | 0.919 | 0.561 | 0.072 |

## Year-40 Joint Anchor Feasibility
- Inflation YoY band: `1.0..3.2`
- Nominal GDP band: `4300..4850`
- Real GDP band: `8200..9500`
| scenario | seeds_meeting_inflation | seeds_meeting_nominal_gdp | seeds_meeting_real_gdp | seeds_meeting_joint |
|---|---:|---:|---:|---:|
| baseline | 2 | 0 | 0 | 0 |
| pricing_markup_push | 3 | 0 | 0 | 0 |
| pricing_inventory_pressure | 3 | 0 | 0 | 0 |
| demand_output_push | 1 | 0 | 0 | 0 |
| demand_output_pullback | 3 | 0 | 0 | 0 |

## Instability Regions
- **Deflation slump**: `inflation_yoy_pct < -1.0` and `real_gdp_proxy < 60000`.
- **Nominal overshoot**: `inflation_yoy_pct > 3.2` or `nominal_gdp > 12000`.
| scenario | deflation_slump_month_share | nominal_overshoot_month_share |
|---|---:|---:|
| baseline | 0.246 | 0.151 |
| pricing_markup_push | 0.111 | 0.403 |
| pricing_inventory_pressure | 0.193 | 0.444 |
| demand_output_push | 0.111 | 0.247 |
| demand_output_pullback | 0.488 | 0.285 |

## Classification
- **Gap 5 classification: `structure-limited`**.

Rationale:
1. Bounded orthogonal probes fail to produce any joint seed-level closure and still traverse both deflation-slump and nominal-overshoot instability regions, indicating missing nominal-demand stabilizing structure.
2. Pricing-only probes mostly shift markup/inventory channels while demand/output probes mostly shift activity channels, but joint closure remains absent across seeds.
3. Transmission traces show instability envelope behavior: bounded probes remain in deflation regime or move into overshoot windows before anchor closure.
4. Best inflation lift vs baseline: `1.388` percentage points; best real-GDP lift vs baseline: `28.910%`.
5. Maximum instability region shares across scenarios: deflation slump `0.488`, nominal overshoot `0.444`.

## Code-Path Map
- `src/econsim/markets/goods_market.jl`: demand allocation and price-sensitive market clearing.
- `src/econsim/step_phases.jl`: ordering of pricing, production, consumption, and investment phases.
- `src/econsim/dynamics/investment.jl`: investment trigger and capital accumulation transmission into output capacity.
- `src/econsim/dynamics/inventory_dynamics.jl`: inventory coverage feedback into expected demand/production pressure.
- `src/econsim/dynamics/wage_dynamics.jl`: wage-cost pass-through channel into effective nominal dynamics.

## Phase 6 Implication
- Candidate slice: add an explicit nominal-demand anchoring mechanism that coordinates price-setting pressure with demand/output stabilization to avoid persistent deflation or overshoot under bounded settings.
