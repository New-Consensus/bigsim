# Gap 5 Deflation Instability Envelope

Generated: 2026-02-22T23:51:22Z

## Scope
- Tier: calibration (`20000` households, `920` firms)
- Seeds: `42,123,456,789,101112`
- Scenarios: `baseline`, `pricing_markup_push`, `pricing_inventory_pressure`, `demand_output_push`, `demand_output_pullback`
- Monthly transmission artifact: `docs/realism_scorecard/artifacts/structure_gap/price_output_transmission_trace_20260222T234836.csv`

## Scenario Means (full horizon)
| scenario | axis | inflation_yoy_pct | nominal_gdp | real_gdp_proxy | avg_markup | inventory_pressure | demand_supply_ratio | avg_capacity_utilization | hard_deflation_share | overshoot_share |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| baseline | baseline | -0.287 | 8126.563 | 68147.862 | 0.316 | -0.826 | 412.253 | 0.881 | 0.384 | 0.030 |
| pricing_markup_push | pricing | 0.640 | 9150.577 | 80862.408 | 0.329 | -0.827 | 419.637 | 0.865 | 0.240 | 0.048 |
| pricing_inventory_pressure | pricing | -0.619 | 7594.356 | 63434.766 | 0.328 | -0.883 | 406.616 | 0.892 | 0.404 | 0.018 |
| demand_output_push | demand_output | 0.329 | 8648.946 | 81225.160 | 0.319 | -0.871 | 397.150 | 0.864 | 0.272 | 0.050 |
| demand_output_pullback | demand_output | -0.610 | 6336.470 | 56605.774 | 0.328 | -1.000 | 383.406 | 0.925 | 0.528 | 0.077 |

## Year-40 Joint Anchor Feasibility
- Inflation YoY band: `1.0..3.2`
- Nominal GDP band: `4300..4850`
- Real GDP band: `8200..9500`
| scenario | seeds_meeting_inflation | seeds_meeting_nominal_gdp | seeds_meeting_real_gdp | seeds_meeting_joint |
|---|---:|---:|---:|---:|
| baseline | 3 | 0 | 0 | 0 |
| pricing_markup_push | 2 | 0 | 0 | 0 |
| pricing_inventory_pressure | 2 | 0 | 0 | 0 |
| demand_output_push | 2 | 0 | 0 | 0 |
| demand_output_pullback | 1 | 0 | 0 | 0 |

## Instability Regions
- **Deflation slump**: `inflation_yoy_pct < -1.0` and `real_gdp_proxy < 60000`.
- **Nominal overshoot**: `inflation_yoy_pct > 3.2` or `nominal_gdp > 12000`.
| scenario | deflation_slump_month_share | nominal_overshoot_month_share |
|---|---:|---:|
| baseline | 0.252 | 0.200 |
| pricing_markup_push | 0.170 | 0.391 |
| pricing_inventory_pressure | 0.276 | 0.108 |
| demand_output_push | 0.144 | 0.233 |
| demand_output_pullback | 0.495 | 0.220 |

## Classification
- **Gap 5 classification: `structure-limited`**.

Rationale:
1. Bounded orthogonal probes fail to produce any joint seed-level closure and still traverse both deflation-slump and nominal-overshoot instability regions, indicating missing nominal-demand stabilizing structure.
2. Pricing-only probes mostly shift markup/inventory channels while demand/output probes mostly shift activity channels, but joint closure remains absent across seeds.
3. Transmission traces show instability envelope behavior: bounded probes remain in deflation regime or move into overshoot windows before anchor closure.
4. Best inflation lift vs baseline: `0.927` percentage points; best real-GDP lift vs baseline: `19.190%`.
5. Maximum instability region shares across scenarios: deflation slump `0.495`, nominal overshoot `0.391`.

## Code-Path Map
- `src/econsim/markets/goods_market.jl`: demand allocation and price-sensitive market clearing.
- `src/econsim/step_phases.jl`: ordering of pricing, production, consumption, and investment phases.
- `src/econsim/dynamics/investment.jl`: investment trigger and capital accumulation transmission into output capacity.
- `src/econsim/dynamics/inventory_dynamics.jl`: inventory coverage feedback into expected demand/production pressure.
- `src/econsim/dynamics/wage_dynamics.jl`: wage-cost pass-through channel into effective nominal dynamics.

## Phase 6 Implication
- Candidate slice: add an explicit nominal-demand anchoring mechanism that coordinates price-setting pressure with demand/output stabilization to avoid persistent deflation or overshoot under bounded settings.
