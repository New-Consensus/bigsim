# Gap 5 Deflation Instability Envelope

Generated: 2026-02-23T21:51:13Z

## Scope
- Tier: calibration (`20000` households, `920` firms)
- Seeds: `42,123,456,789,101112`
- Scenarios: `baseline`, `pricing_markup_push`, `pricing_inventory_pressure`, `demand_output_push`, `demand_output_pullback`
- Monthly transmission artifact: `docs/realism_scorecard/artifacts/structure_gap/price_output_transmission_trace_20260223T214154.csv`

## Scenario Means (full horizon)
| scenario | axis | inflation_yoy_pct | nominal_gdp | real_gdp_proxy | avg_markup | inventory_pressure | demand_supply_ratio | avg_capacity_utilization | hard_deflation_share | overshoot_share |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| baseline | baseline | -0.338 | 5932.766 | 75832.532 | 0.331 | -1.000 | 290.652 | 0.913 | 0.189 | 0.005 |
| pricing_markup_push | pricing | -0.387 | 5676.611 | 75275.319 | 0.339 | -0.989 | 281.455 | 0.915 | 0.226 | 0.006 |
| pricing_inventory_pressure | pricing | -0.535 | 5011.479 | 61671.197 | 0.338 | -1.000 | 304.580 | 0.942 | 0.320 | 0.020 |
| demand_output_push | demand_output | -0.178 | 6291.184 | 77081.847 | 0.330 | -1.000 | 318.492 | 0.926 | 0.172 | 0.015 |
| demand_output_pullback | demand_output | -0.904 | 3733.513 | 42137.825 | 0.331 | -1.000 | 301.192 | 0.958 | 0.444 | 0.010 |

## Year-40 Joint Anchor Feasibility
- Inflation YoY band: `1.0..3.2`
- Nominal GDP band: `4300..4850`
- Real GDP band: `8200..9500`
| scenario | seeds_meeting_inflation | seeds_meeting_nominal_gdp | seeds_meeting_real_gdp | seeds_meeting_joint |
|---|---:|---:|---:|---:|
| baseline | 1 | 1 | 0 | 0 |
| pricing_markup_push | 1 | 1 | 0 | 0 |
| pricing_inventory_pressure | 0 | 0 | 0 | 0 |
| demand_output_push | 0 | 0 | 0 | 0 |
| demand_output_pullback | 0 | 1 | 0 | 0 |

## Instability Regions
- **Deflation slump**: `inflation_yoy_pct < -1.0` and `real_gdp_proxy < 60000`.
- **Nominal overshoot**: `inflation_yoy_pct > 3.2` or `nominal_gdp > 12000`.
| scenario | deflation_slump_month_share | nominal_overshoot_month_share |
|---|---:|---:|
| baseline | 0.116 | 0.006 |
| pricing_markup_push | 0.162 | 0.009 |
| pricing_inventory_pressure | 0.286 | 0.032 |
| demand_output_push | 0.135 | 0.020 |
| demand_output_pullback | 0.447 | 0.017 |

## Classification
- **Gap 5 classification: `structure-limited`**.

Rationale:
1. Orthogonal bounded probes fail to close inflation-output anchors and do not produce sufficient independent movement in nominal stabilization vs real output channels.
2. Pricing-only probes mostly shift markup/inventory channels while demand/output probes mostly shift activity channels, but joint closure remains absent across seeds.
3. Transmission traces show instability envelope behavior: bounded probes remain in deflation regime or move into overshoot windows before anchor closure.
4. Best inflation lift vs baseline: `0.160` percentage points; best real-GDP lift vs baseline: `1.647%`.
5. Maximum instability region shares across scenarios: deflation slump `0.447`, nominal overshoot `0.032`.

## Code-Path Map
- `src/econsim/markets/goods_market.jl`: demand allocation and price-sensitive market clearing.
- `src/econsim/step_phases.jl`: ordering of pricing, production, consumption, and investment phases.
- `src/econsim/dynamics/investment.jl`: investment trigger and capital accumulation transmission into output capacity.
- `src/econsim/dynamics/inventory_dynamics.jl`: inventory coverage feedback into expected demand/production pressure.
- `src/econsim/dynamics/wage_dynamics.jl`: wage-cost pass-through channel into effective nominal dynamics.

## Phase 6 Implication
- Candidate slice: add an explicit nominal-demand anchoring mechanism that coordinates price-setting pressure with demand/output stabilization to avoid persistent deflation or overshoot under bounded settings.
