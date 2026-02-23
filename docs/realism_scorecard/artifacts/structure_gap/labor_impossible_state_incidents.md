# Gap 1 Labor Impossible-State Incidents

Generated: 2026-02-23T00:09:42Z

## Scope
- Tier: calibration (`20000` households, `920` firms)
- Seeds: `42,123,456,789,101112`
- Scenarios: `baseline`, `discouragement_softened`, `reentry_accelerated`, `caregiver_outflow_stress`, `caregiver_reentry_boost`

## Hard-Fail Onset by Scenario/Seed
| scenario | seed | first_hard_fail_month | reason | lfpr_at_onset |
|---|---:|---:|---|---:|
| baseline | 42 | 143 | lfpr_above_85 | 85.290 |
| baseline | 123 | 155 | lfpr_above_85 | 85.080 |
| baseline | 456 | 137 | lfpr_above_85 | 85.280 |
| baseline | 789 | 153 | lfpr_above_85 | 85.160 |
| baseline | 101112 | 147 | lfpr_above_85 | 85.240 |
| discouragement_softened | 42 | 207 | lfpr_above_85 | 85.015 |
| discouragement_softened | 123 | 129 | lfpr_above_85 | 85.105 |
| discouragement_softened | 456 | 144 | lfpr_above_85 | 85.030 |
| discouragement_softened | 789 | 132 | lfpr_above_85 | 85.300 |
| discouragement_softened | 101112 | 123 | lfpr_above_85 | 85.220 |
| reentry_accelerated | 42 | 109 | lfpr_above_85 | 85.025 |
| reentry_accelerated | 123 | 187 | lfpr_above_85 | 85.115 |
| reentry_accelerated | 456 | 88 | lfpr_above_85 | 85.540 |
| reentry_accelerated | 789 | 144 | lfpr_above_85 | 85.005 |
| reentry_accelerated | 101112 | 160 | lfpr_above_85 | 85.405 |
| caregiver_outflow_stress | 42 | 160 | lfpr_above_85 | 85.280 |
| caregiver_outflow_stress | 123 | 154 | lfpr_above_85 | 85.130 |
| caregiver_outflow_stress | 456 | 146 | lfpr_above_85 | 85.175 |
| caregiver_outflow_stress | 789 | 113 | lfpr_above_85 | 85.200 |
| caregiver_outflow_stress | 101112 | 127 | lfpr_below_40 | 39.875 |
| caregiver_reentry_boost | 42 | 145 | lfpr_above_85 | 85.130 |
| caregiver_reentry_boost | 123 | 139 | lfpr_above_85 | 85.035 |
| caregiver_reentry_boost | 456 | 163 | lfpr_above_85 | 85.135 |
| caregiver_reentry_boost | 789 | 127 | lfpr_above_85 | 85.230 |
| caregiver_reentry_boost | 101112 | 113 | lfpr_above_85 | 85.010 |

## Divergence Window (12 months preceding first hard-fail)
| scenario | seed | pre_fail_months_used | mean_lfpr | mean_u3 | mean_u6 | mean_discouraged_share |
|---|---:|---:|---:|---:|---:|---:|
| baseline | 42 | 12 | 82.618 | 1.933 | 18.764 | 0.17118 |
| baseline | 123 | 12 | 82.386 | 2.495 | 19.454 | 0.17347 |
| baseline | 456 | 12 | 82.670 | 2.461 | 19.155 | 0.17071 |
| baseline | 789 | 12 | 82.565 | 2.293 | 19.103 | 0.17156 |
| baseline | 101112 | 12 | 82.635 | 2.660 | 19.308 | 0.17053 |
| discouragement_softened | 42 | 12 | 81.971 | 2.142 | 19.582 | 0.17781 |
| discouragement_softened | 123 | 12 | 82.228 | 2.571 | 19.657 | 0.17487 |
| discouragement_softened | 456 | 12 | 81.907 | 1.842 | 19.392 | 0.17834 |
| discouragement_softened | 789 | 12 | 82.056 | 2.003 | 19.371 | 0.17677 |
| discouragement_softened | 101112 | 12 | 82.486 | 2.781 | 19.602 | 0.17258 |
| reentry_accelerated | 42 | 12 | 79.855 | 3.161 | 22.481 | 0.19921 |
| reentry_accelerated | 123 | 12 | 79.458 | 3.243 | 22.965 | 0.20363 |
| reentry_accelerated | 456 | 12 | 80.332 | 3.836 | 22.512 | 0.19399 |
| reentry_accelerated | 789 | 12 | 79.734 | 2.765 | 22.316 | 0.20073 |
| reentry_accelerated | 101112 | 12 | 80.446 | 3.370 | 22.107 | 0.19365 |
| caregiver_outflow_stress | 42 | 12 | 82.615 | 2.568 | 19.067 | 0.16841 |
| caregiver_outflow_stress | 123 | 12 | 82.470 | 2.402 | 19.012 | 0.16912 |
| caregiver_outflow_stress | 456 | 12 | 82.671 | 2.165 | 18.652 | 0.16757 |
| caregiver_outflow_stress | 789 | 12 | 82.417 | 1.731 | 18.549 | 0.17015 |
| caregiver_outflow_stress | 101112 | 12 | 40.449 | 22.651 | 68.616 | 0.59243 |
| caregiver_reentry_boost | 42 | 12 | 82.377 | 2.287 | 19.395 | 0.17485 |
| caregiver_reentry_boost | 123 | 12 | 82.057 | 2.761 | 20.128 | 0.17843 |
| caregiver_reentry_boost | 456 | 12 | 82.416 | 2.550 | 19.574 | 0.17447 |
| caregiver_reentry_boost | 789 | 12 | 82.086 | 2.113 | 19.530 | 0.17767 |
| caregiver_reentry_boost | 101112 | 12 | 81.853 | 1.587 | 19.347 | 0.18020 |

## Transition Feasibility Checks
- Note: transition row feasibility is stored in matrix CSV. Any non-feasible row indicates accounting inconsistency in tracked transitions.
- State-level employed/status mismatch count is exported per month in `labor_transition_trace_states_*.csv`.

## Code-Path Map
- `src/econsim/step_phases.jl`: `wage_and_labor_phase!` (Phase 7 + 7b ordering and post-transition sync)
- `src/econsim/step.jl`: `process_labor_transitions!` (status transition rules)
- `src/econsim/markets/labor_market.jl`: `run_labor_market!`, `process_layoffs!`, hiring path transitions
- `src/econsim/metrics.jl`: `collect_metrics` (U3/U6/LFPR formulas and labor-state aggregation)
- `scripts/realism_scorecard/evaluate_anchor_gate.jl`: `_hard_fail_participation_state_impossible` (LFPR hard-fail contract)
