# Gap 5 Deflation Instability Envelope

Generated: 2026-02-23T22:04:09Z

## Scope
- Tier: calibration (`20000` households, `920` firms)
- Seeds: `42,123,456,789,101112`
- Scenarios: `baseline`, `pricing_markup_push`, `pricing_inventory_pressure`, `demand_output_push`, `demand_output_pullback`
- Monthly transmission artifact: `docs/realism_scorecard/artifacts/structure_gap/price_output_transmission_trace_20260223T215521.csv`

## Scenario Means (full horizon)
| scenario | axis | inflation_yoy_pct | nominal_gdp | real_gdp_proxy | avg_markup | inventory_pressure | demand_supply_ratio | avg_capacity_utilization | hard_deflation_share | overshoot_share |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| baseline | baseline | -0.640 | 4650.233 | 56915.174 | 0.331 | -1.000 | 295.214 | 0.951 | 0.338 | 0.009 |
| pricing_markup_push | pricing | -0.351 | 5865.440 | 81734.217 | 0.341 | -1.000 | 261.220 | 0.901 | 0.188 | 0.013 |
| pricing_inventory_pressure | pricing | -0.571 | 4737.931 | 58054.846 | 0.338 | -0.991 | 294.514 | 0.946 | 0.367 | 0.017 |
| demand_output_push | demand_output | -0.293 | 6282.722 | 80135.423 | 0.329 | -0.963 | 307.366 | 0.928 | 0.230 | 0.005 |
| demand_output_pullback | demand_output | -0.745 | 4467.297 | 53247.952 | 0.331 | -1.000 | 302.385 | 0.960 | 0.324 | 0.003 |

## Year-40 Joint Anchor Feasibility
- Inflation YoY band: `1.0..3.2`
- Nominal GDP band: `4300..4850`
- Real GDP band: `8200..9500`
| scenario | seeds_meeting_inflation | seeds_meeting_nominal_gdp | seeds_meeting_real_gdp | seeds_meeting_joint |
|---|---:|---:|---:|---:|
| baseline | 1 | 1 | 0 | 0 |
| pricing_markup_push | 0 | 1 | 0 | 0 |
| pricing_inventory_pressure | 1 | 1 | 0 | 0 |
| demand_output_push | 0 | 1 | 0 | 0 |
| demand_output_pullback | 0 | 0 | 0 | 0 |

## Instability Regions
- **Deflation slump**: `inflation_yoy_pct < -1.0` and `real_gdp_proxy < 60000`.
- **Nominal overshoot**: `inflation_yoy_pct > 3.2` or `nominal_gdp > 12000`.
| scenario | deflation_slump_month_share | nominal_overshoot_month_share |
|---|---:|---:|
| baseline | 0.272 | 0.017 |
| pricing_markup_push | 0.114 | 0.018 |
| pricing_inventory_pressure | 0.290 | 0.021 |
| demand_output_push | 0.155 | 0.008 |
| demand_output_pullback | 0.300 | 0.007 |

## Classification
- **Gap 5 classification: `rule-limited`**.

Rationale:
1. Bounded probes move inflation/output materially but still cannot satisfy joint seed-level closure under current transmission rule interactions.
2. Pricing-only probes mostly shift markup/inventory channels while demand/output probes mostly shift activity channels, but joint closure remains absent across seeds.
3. Transmission traces show instability envelope behavior: bounded probes remain in deflation regime or move into overshoot windows before anchor closure.
4. Best inflation lift vs baseline: `0.347` percentage points; best real-GDP lift vs baseline: `43.607%`.
5. Maximum instability region shares across scenarios: deflation slump `0.300`, nominal overshoot `0.021`.

## Code-Path Map
- `src/econsim/markets/goods_market.jl`: demand allocation and price-sensitive market clearing.
- `src/econsim/step_phases.jl`: ordering of pricing, production, consumption, and investment phases.
- `src/econsim/dynamics/investment.jl`: investment trigger and capital accumulation transmission into output capacity.
- `src/econsim/dynamics/inventory_dynamics.jl`: inventory coverage feedback into expected demand/production pressure.
- `src/econsim/dynamics/wage_dynamics.jl`: wage-cost pass-through channel into effective nominal dynamics.

## Phase 6 Implication
- Candidate slice: add an explicit nominal-demand anchoring mechanism that coordinates price-setting pressure with demand/output stabilization to avoid persistent deflation or overshoot under bounded settings.
