# Gap 5 Deflation Instability Envelope

Generated: 2026-02-23T00:43:15Z

## Scope
- Tier: calibration (`20000` households, `920` firms)
- Seeds: `42,123,456,789,101112`
- Scenarios: `baseline`, `pricing_markup_push`, `pricing_inventory_pressure`, `demand_output_push`, `demand_output_pullback`
- Monthly transmission artifact: `docs/realism_scorecard/artifacts/structure_gap/price_output_transmission_trace_20260223T004019.csv`

## Scenario Means (full horizon)
| scenario | axis | inflation_yoy_pct | nominal_gdp | real_gdp_proxy | avg_markup | inventory_pressure | demand_supply_ratio | avg_capacity_utilization | hard_deflation_share | overshoot_share |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| baseline | baseline | -0.160 | 8493.225 | 71273.472 | 0.319 | -0.867 | 424.266 | 0.881 | 0.345 | 0.024 |
| pricing_markup_push | pricing | 0.352 | 8764.781 | 78493.596 | 0.333 | -0.917 | 396.458 | 0.877 | 0.239 | 0.028 |
| pricing_inventory_pressure | pricing | -0.171 | 8270.129 | 66665.732 | 0.331 | -0.936 | 420.899 | 0.892 | 0.314 | 0.009 |
| demand_output_push | demand_output | 0.353 | 8598.792 | 78167.283 | 0.322 | -0.914 | 400.759 | 0.877 | 0.276 | 0.036 |
| demand_output_pullback | demand_output | -0.551 | 7375.237 | 60707.819 | 0.327 | -0.984 | 417.579 | 0.913 | 0.497 | 0.058 |

## Year-40 Joint Anchor Feasibility
- Inflation YoY band: `1.0..3.2`
- Nominal GDP band: `4300..4850`
- Real GDP band: `8200..9500`
| scenario | seeds_meeting_inflation | seeds_meeting_nominal_gdp | seeds_meeting_real_gdp | seeds_meeting_joint |
|---|---:|---:|---:|---:|
| baseline | 1 | 0 | 0 | 0 |
| pricing_markup_push | 0 | 0 | 0 | 0 |
| pricing_inventory_pressure | 1 | 0 | 0 | 0 |
| demand_output_push | 2 | 0 | 0 | 0 |
| demand_output_pullback | 1 | 0 | 0 | 0 |

## Instability Regions
- **Deflation slump**: `inflation_yoy_pct < -1.0` and `real_gdp_proxy < 60000`.
- **Nominal overshoot**: `inflation_yoy_pct > 3.2` or `nominal_gdp > 12000`.
| scenario | deflation_slump_month_share | nominal_overshoot_month_share |
|---|---:|---:|
| baseline | 0.227 | 0.172 |
| pricing_markup_push | 0.145 | 0.219 |
| pricing_inventory_pressure | 0.236 | 0.188 |
| demand_output_push | 0.162 | 0.251 |
| demand_output_pullback | 0.440 | 0.245 |

## Classification
- **Gap 5 classification: `structure-limited`**.

Rationale:
1. Bounded orthogonal probes fail to produce any joint seed-level closure and still traverse both deflation-slump and nominal-overshoot instability regions, indicating missing nominal-demand stabilizing structure.
2. Pricing-only probes mostly shift markup/inventory channels while demand/output probes mostly shift activity channels, but joint closure remains absent across seeds.
3. Transmission traces show instability envelope behavior: bounded probes remain in deflation regime or move into overshoot windows before anchor closure.
4. Best inflation lift vs baseline: `0.514` percentage points; best real-GDP lift vs baseline: `10.130%`.
5. Maximum instability region shares across scenarios: deflation slump `0.440`, nominal overshoot `0.251`.

## Code-Path Map
- `src/econsim/markets/goods_market.jl`: demand allocation and price-sensitive market clearing.
- `src/econsim/step_phases.jl`: ordering of pricing, production, consumption, and investment phases.
- `src/econsim/dynamics/investment.jl`: investment trigger and capital accumulation transmission into output capacity.
- `src/econsim/dynamics/inventory_dynamics.jl`: inventory coverage feedback into expected demand/production pressure.
- `src/econsim/dynamics/wage_dynamics.jl`: wage-cost pass-through channel into effective nominal dynamics.

## Phase 6 Implication
- Candidate slice: add an explicit nominal-demand anchoring mechanism that coordinates price-setting pressure with demand/output stabilization to avoid persistent deflation or overshoot under bounded settings.
