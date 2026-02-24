# Phase 9 Step 2: Tipping-Point Mechanism Trace

Generated: 2026-02-24T06:15:37Z

## Scope
- Seeds: `42,123,456,789,101112`
- Tipping trace CSV: `docs/realism_scorecard/artifacts/phase9/seed_regime_tipping_trace_20260224T061335.csv`
- Tipping summary CSV: `docs/realism_scorecard/artifacts/phase9/seed_regime_tipping_summary_20260224T061335.csv`
- Short window: months `1..24`
- Long window: months `1..120`

## Ranked Bifurcation Drivers
| rank | driver | affected_seed_share | code_locus | trigger_proxy |
|---:|---|---:|---|---|
| 1 | Early labor-state split (U3/LFPR corridor) | 0.400 | src/econsim/markets/labor_market.jl:560; src/econsim/markets/labor_market.jl:700 | `early24_high_u3_share or early24_low_lfpr_share > 0.50` |
| 2 | Entry/exit inversion (churn pressure) | 0.400 | src/econsim/dynamics/firm_dynamics.jl:878 | `early24_entry_exit_inversion_share > 0.50` |
| 3 | Tight hiring-cap floor activation | 0.000 | src/econsim/markets/labor_market.jl:560 | `early24_hiring_floor_share > 0.50` |
| 4 | Firm-entry unemployment gate blocked | 0.000 | src/econsim/dynamics/firm_dynamics.jl:690 | `early24_entry_gate_block_share > 0.50` |
| 5 | Debt/GDP rise dominated by GDP denominator collapse | 0.000 | src/econsim/step_phases.jl:1189; src/econsim/metrics.jl:405 | `early120_dominant_debt_driver == gdp_denominator` |

## Seed-Level Tipping Summary
| seed | regime | high_u3_share_1_24 | low_lfpr_share_1_24 | entry_block_share_1_24 | entry_exit_inversion_share_1_24 | debt_driver_1_120 | debt_rise_pp_1_120 | debt_side_pp | gdp_side_pp |
|---:|---|---:|---:|---:|---:|---|---:|---:|---:|
| 42 | slack_labor | 1.000 | 0.000 | 0.000 | 0.500 | debt_stock | 331.403 | 280.109 | 123.146 |
| 123 | tight_labor | 0.000 | 0.000 | 0.000 | 0.042 | debt_stock | 66.370 | 60.832 | 11.383 |
| 456 | tight_labor | 0.208 | 0.333 | 0.000 | 0.000 | debt_stock | 54.249 | 63.493 | 9.551 |
| 789 | tight_labor | 0.250 | 0.000 | 0.000 | 0.792 | debt_stock | 49.454 | 61.106 | 8.242 |
| 101112 | mixed_transition | 1.000 | 1.000 | 0.000 | 0.708 | debt_stock | 153.102 | 183.669 | 13.853 |

Interpretation note:
- `debt_side_pp` and `gdp_side_pp` are decomposition components of positive debt-ratio drift over months `1..120`; larger `gdp_side_pp` implies denominator-driven deterioration.
