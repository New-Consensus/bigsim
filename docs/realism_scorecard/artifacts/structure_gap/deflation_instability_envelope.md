# Gap 5 Deflation Instability Envelope

Generated: 2026-02-22T23:33:45Z

## Scope
- Tier: calibration (`20000` households, `920` firms)
- Seeds: `42,123,456,789,101112`
- Scenarios: `baseline`, `pricing_markup_push`, `pricing_inventory_pressure`, `demand_output_push`, `demand_output_pullback`
- Monthly transmission artifact: `docs/realism_scorecard/artifacts/structure_gap/price_output_transmission_trace_20260222T233058.csv`

## Scenario Means (full horizon)
| scenario | axis | inflation_yoy_pct | nominal_gdp | real_gdp_proxy | avg_markup | inventory_pressure | demand_supply_ratio | avg_capacity_utilization | hard_deflation_share | overshoot_share |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| baseline | baseline | -0.516 | 7827.282 | 66628.899 | 0.321 | -0.909 | 405.884 | 0.890 | 0.376 | 0.024 |
| pricing_markup_push | pricing | 0.673 | 9220.475 | 85668.502 | 0.328 | -0.813 | 406.991 | 0.856 | 0.214 | 0.023 |
| pricing_inventory_pressure | pricing | -0.909 | 7123.695 | 63314.526 | 0.330 | -0.926 | 381.506 | 0.897 | 0.477 | 0.009 |
| demand_output_push | demand_output | 0.414 | 9265.740 | 84940.083 | 0.315 | -0.821 | 412.072 | 0.857 | 0.249 | 0.024 |
| demand_output_pullback | demand_output | -0.720 | 7650.677 | 63058.179 | 0.326 | -0.963 | 433.607 | 0.899 | 0.509 | 0.056 |

## Year-40 Joint Anchor Feasibility
- Inflation YoY band: `1.0..3.2`
- Nominal GDP band: `4300..4850`
- Real GDP band: `8200..9500`
| scenario | seeds_meeting_inflation | seeds_meeting_nominal_gdp | seeds_meeting_real_gdp | seeds_meeting_joint |
|---|---:|---:|---:|---:|
| baseline | 3 | 0 | 0 | 0 |
| pricing_markup_push | 3 | 0 | 0 | 0 |
| pricing_inventory_pressure | 1 | 0 | 0 | 0 |
| demand_output_push | 0 | 0 | 0 | 0 |
| demand_output_pullback | 3 | 0 | 0 | 0 |

## Instability Regions
- **Deflation slump**: `inflation_yoy_pct < -1.0` and `real_gdp_proxy < 60000`.
- **Nominal overshoot**: `inflation_yoy_pct > 3.2` or `nominal_gdp > 12000`.
| scenario | deflation_slump_month_share | nominal_overshoot_month_share |
|---|---:|---:|
| baseline | 0.247 | 0.143 |
| pricing_markup_push | 0.148 | 0.348 |
| pricing_inventory_pressure | 0.279 | 0.095 |
| demand_output_push | 0.138 | 0.359 |
| demand_output_pullback | 0.387 | 0.262 |

## Classification
- **Gap 5 classification: `rule-limited`**.

Rationale:
1. Bounded probes move inflation/output materially but still cannot satisfy joint seed-level closure under current transmission rule interactions.
2. Pricing-only probes mostly shift markup/inventory channels while demand/output probes mostly shift activity channels, but joint closure remains absent across seeds.
3. Transmission traces show instability envelope behavior: bounded probes remain in deflation regime or move into overshoot windows before anchor closure.
4. Best inflation lift vs baseline: `1.189` percentage points; best real-GDP lift vs baseline: `28.576%`.

## Code-Path Map
- `src/econsim/markets/goods_market.jl`: demand allocation and price-sensitive market clearing.
- `src/econsim/step_phases.jl`: ordering of pricing, production, consumption, and investment phases.
- `src/econsim/dynamics/investment.jl`: investment trigger and capital accumulation transmission into output capacity.
- `src/econsim/dynamics/inventory_dynamics.jl`: inventory coverage feedback into expected demand/production pressure.
- `src/econsim/dynamics/wage_dynamics.jl`: wage-cost pass-through channel into effective nominal dynamics.

## Phase 6 Implication
- Candidate slice: add an explicit nominal-demand anchoring mechanism that coordinates price-setting pressure with demand/output stabilization to avoid persistent deflation or overshoot under bounded settings.
