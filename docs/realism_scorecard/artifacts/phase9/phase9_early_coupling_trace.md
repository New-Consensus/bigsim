# Phase 9 Step 5 Follow-up: Early Labor/Firm Coupling Trace

Generated: 2026-02-24T06:15:37Z

## Scope
- Seeds: `42,123,456,789,101112`
- Early coupling window: months `1..24`
- Trace CSV: `docs/realism_scorecard/artifacts/phase9/seed_regime_early_coupling_trace_20260224T061335.csv`
- Summary CSV: `docs/realism_scorecard/artifacts/phase9/seed_regime_early_coupling_summary_20260224T061335.csv`

## Coupled Stress Definition
- `coupling_score = positive_unemp_flow + entry_exit_inversion + debt_rising` (range `0..3`).
- `coupled_stress_signal = (coupling_score >= 2) AND (slack_state OR hiring_floor_binding)`.

## Seed-Level Early Coupling Summary
| seed | regime | first_coupled_month | coupled_stress_share_1_24 | avg_coupling_score_1_24 | peak_coupling_score_1_24 | inversion_share_1_24 | positive_unemp_flow_share_1_24 | debt_rising_share_1_24 | avg_u3_1_24 | avg_lfpr_1_24 | avg_debt_to_gdp_1_24 |
|---:|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| 42 | slack_labor | 2 | 0.542 | 1.833 | 3 | 0.500 | 0.375 | 0.958 | 13.464 | 65.804 | 0.683 |
| 123 | tight_labor | 0 | 0.000 | 0.458 | 2 | 0.042 | 0.208 | 0.208 | 2.859 | 71.845 | 0.192 |
| 456 | tight_labor | 0 | 0.000 | 0.792 | 2 | 0.000 | 0.375 | 0.417 | 5.311 | 63.026 | 0.417 |
| 789 | tight_labor | 6 | 0.042 | 2.042 | 3 | 0.792 | 0.333 | 0.917 | 8.822 | 60.288 | 0.509 |
| 101112 | mixed_transition | 4 | 0.708 | 1.792 | 3 | 0.708 | 0.125 | 0.958 | 15.376 | 52.694 | 0.919 |

Interpretation note:
- Earlier `first_coupled_month` and larger `coupled_stress_share_1_24` indicate tighter labor/fiscal/churn coupling during the bifurcation window.
