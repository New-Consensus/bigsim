# Gap 1 Labor Impossible-State Incidents

Generated: 2026-02-23T01:03:50Z

## Scope
- Tier: calibration (`20000` households, `920` firms)
- Seeds: `42,123,456,789,101112`
- Scenarios: `baseline`, `discouragement_softened`, `reentry_accelerated`, `caregiver_outflow_stress`, `caregiver_reentry_boost`

## Hard-Fail Onset by Scenario/Seed
| scenario | seed | first_hard_fail_month | reason | lfpr_at_onset |
|---|---:|---:|---|---:|
| baseline | 42 | 156 | lfpr_below_40 | 39.950 |
| baseline | 123 | 167 | lfpr_above_85 | 85.355 |
| baseline | 456 | 120 | lfpr_below_40 | 39.850 |
| baseline | 789 | 155 | lfpr_above_85 | 85.015 |
| baseline | 101112 | 157 | lfpr_above_85 | 85.170 |
| discouragement_softened | 42 | 217 | lfpr_above_85 | 85.275 |
| discouragement_softened | 123 | 100 | lfpr_below_40 | 39.895 |
| discouragement_softened | 456 | 107 | lfpr_below_40 | 39.970 |
| discouragement_softened | 789 | 116 | lfpr_below_40 | 39.935 |
| discouragement_softened | 101112 | 111 | lfpr_below_40 | 39.825 |
| reentry_accelerated | 42 | 146 | lfpr_above_85 | 85.715 |
| reentry_accelerated | 123 | 126 | lfpr_above_85 | 85.455 |
| reentry_accelerated | 456 | 1 | lfpr_above_85 | 98.260 |
| reentry_accelerated | 789 | 116 | lfpr_below_40 | 39.895 |
| reentry_accelerated | 101112 | 175 | lfpr_above_85 | 85.570 |
| caregiver_outflow_stress | 42 | 95 | lfpr_below_40 | 39.890 |
| caregiver_outflow_stress | 123 | 135 | lfpr_below_40 | 39.820 |
| caregiver_outflow_stress | 456 | 91 | lfpr_below_40 | 39.790 |
| caregiver_outflow_stress | 789 | 92 | lfpr_below_40 | 39.845 |
| caregiver_outflow_stress | 101112 | 100 | lfpr_below_40 | 39.950 |
| caregiver_reentry_boost | 42 | 99 | lfpr_below_40 | 39.885 |
| caregiver_reentry_boost | 123 | 99 | lfpr_below_40 | 39.845 |
| caregiver_reentry_boost | 456 | 85 | lfpr_below_40 | 39.765 |
| caregiver_reentry_boost | 789 | 93 | lfpr_below_40 | 39.900 |
| caregiver_reentry_boost | 101112 | 148 | lfpr_above_85 | 85.110 |

## Divergence Window (12 months preceding first hard-fail)
| scenario | seed | pre_fail_months_used | mean_lfpr | mean_u3 | mean_u6 | mean_discouraged_share |
|---|---:|---:|---:|---:|---:|---:|
| baseline | 42 | 12 | 40.416 | 25.266 | 69.744 | 0.59434 |
| baseline | 123 | 12 | 82.554 | 2.545 | 19.351 | 0.17203 |
| baseline | 456 | 12 | 40.679 | 23.801 | 68.967 | 0.59203 |
| baseline | 789 | 12 | 82.085 | 2.129 | 19.465 | 0.17670 |
| baseline | 101112 | 12 | 82.512 | 2.339 | 19.224 | 0.17249 |
| discouragement_softened | 42 | 12 | 82.602 | 2.509 | 19.264 | 0.17143 |
| discouragement_softened | 123 | 12 | 41.085 | 34.280 | 72.966 | 0.58800 |
| discouragement_softened | 456 | 12 | 41.114 | 31.691 | 71.890 | 0.58795 |
| discouragement_softened | 789 | 12 | 40.855 | 32.576 | 72.411 | 0.58992 |
| discouragement_softened | 101112 | 12 | 40.833 | 33.256 | 72.703 | 0.59008 |
| reentry_accelerated | 42 | 12 | 80.517 | 2.534 | 21.355 | 0.19281 |
| reentry_accelerated | 123 | 12 | 80.366 | 2.163 | 21.181 | 0.19414 |
| reentry_accelerated | 456 | 0 | - | - | - | - |
| reentry_accelerated | 789 | 12 | 40.815 | 34.782 | 73.357 | 0.59085 |
| reentry_accelerated | 101112 | 12 | 80.440 | 2.444 | 21.324 | 0.19321 |
| caregiver_outflow_stress | 42 | 12 | 41.213 | 25.777 | 69.321 | 0.58495 |
| caregiver_outflow_stress | 123 | 12 | 40.624 | 26.655 | 70.125 | 0.59117 |
| caregiver_outflow_stress | 456 | 12 | 41.047 | 24.837 | 69.052 | 0.58647 |
| caregiver_outflow_stress | 789 | 12 | 40.901 | 25.173 | 69.301 | 0.58806 |
| caregiver_outflow_stress | 101112 | 12 | 41.375 | 25.160 | 68.926 | 0.58292 |
| caregiver_reentry_boost | 42 | 12 | 41.083 | 25.643 | 69.434 | 0.58857 |
| caregiver_reentry_boost | 123 | 12 | 41.183 | 25.191 | 69.171 | 0.58760 |
| caregiver_reentry_boost | 456 | 12 | 40.815 | 24.547 | 69.179 | 0.59108 |
| caregiver_reentry_boost | 789 | 12 | 41.093 | 25.745 | 69.469 | 0.58858 |
| caregiver_reentry_boost | 101112 | 12 | 82.346 | 2.625 | 19.696 | 0.17504 |

## Transition Feasibility Checks
- Note: transition row feasibility is stored in matrix CSV. Any non-feasible row indicates accounting inconsistency in tracked transitions.
- State-level employed/status mismatch count is exported per month in `labor_transition_trace_states_*.csv`.

## Code-Path Map
- `src/econsim/step_phases.jl`: `wage_and_labor_phase!` (Phase 7 + 7b ordering and post-transition sync)
- `src/econsim/step.jl`: `process_labor_transitions!` (status transition rules)
- `src/econsim/markets/labor_market.jl`: `run_labor_market!`, `process_layoffs!`, hiring path transitions
- `src/econsim/metrics.jl`: `collect_metrics` (U3/U6/LFPR formulas and labor-state aggregation)
- `scripts/realism_scorecard/evaluate_anchor_gate.jl`: `_hard_fail_participation_state_impossible` (LFPR hard-fail contract)
