# Gap 1 Labor Impossible-State Incidents

Generated: 2026-02-22T22:22:23Z

## Scope
- Tier: calibration (`20000` households, `920` firms)
- Seeds: `42,123,456,789,101112`
- Scenarios: `baseline`, `discouragement_softened`, `reentry_accelerated`, `caregiver_outflow_stress`, `caregiver_reentry_boost`

## Hard-Fail Onset by Scenario/Seed
| scenario | seed | first_hard_fail_month | reason | lfpr_at_onset |
|---|---:|---:|---|---:|
| baseline | 42 | 148 | lfpr_above_85 | 85.155 |
| baseline | 123 | 123 | lfpr_below_40 | 39.980 |
| baseline | 456 | 144 | lfpr_above_85 | 85.005 |
| baseline | 789 | 209 | lfpr_above_85 | 85.075 |
| baseline | 101112 | 140 | lfpr_above_85 | 85.025 |
| discouragement_softened | 42 | 151 | lfpr_above_85 | 85.395 |
| discouragement_softened | 123 | 112 | lfpr_above_85 | 85.240 |
| discouragement_softened | 456 | 127 | lfpr_above_85 | 85.060 |
| discouragement_softened | 789 | 156 | lfpr_above_85 | 85.295 |
| discouragement_softened | 101112 | 157 | lfpr_above_85 | 85.300 |
| reentry_accelerated | 42 | 150 | lfpr_above_85 | 85.510 |
| reentry_accelerated | 123 | 120 | lfpr_above_85 | 85.015 |
| reentry_accelerated | 456 | 125 | lfpr_above_85 | 85.425 |
| reentry_accelerated | 789 | 118 | lfpr_above_85 | 85.515 |
| reentry_accelerated | 101112 | 131 | lfpr_above_85 | 85.465 |
| caregiver_outflow_stress | 42 | 141 | lfpr_above_85 | 85.190 |
| caregiver_outflow_stress | 123 | 151 | lfpr_above_85 | 85.185 |
| caregiver_outflow_stress | 456 | 214 | lfpr_above_85 | 85.390 |
| caregiver_outflow_stress | 789 | 143 | lfpr_above_85 | 85.335 |
| caregiver_outflow_stress | 101112 | 193 | lfpr_above_85 | 85.310 |
| caregiver_reentry_boost | 42 | 144 | lfpr_above_85 | 85.140 |
| caregiver_reentry_boost | 123 | 166 | lfpr_above_85 | 85.235 |
| caregiver_reentry_boost | 456 | 145 | lfpr_above_85 | 85.245 |
| caregiver_reentry_boost | 789 | 154 | lfpr_above_85 | 85.095 |
| caregiver_reentry_boost | 101112 | 206 | lfpr_above_85 | 85.090 |

## Divergence Window (12 months preceding first hard-fail)
| scenario | seed | pre_fail_months_used | mean_lfpr | mean_u3 | mean_u6 | mean_discouraged_share |
|---|---:|---:|---:|---:|---:|---:|
| baseline | 42 | 12 | 82.256 | 2.252 | 19.355 | 0.17445 |
| baseline | 123 | 12 | 40.403 | 23.343 | 68.978 | 0.59434 |
| baseline | 456 | 12 | 82.309 | 2.531 | 19.552 | 0.17416 |
| baseline | 789 | 12 | 82.123 | 2.342 | 19.591 | 0.17625 |
| baseline | 101112 | 12 | 82.591 | 2.509 | 19.277 | 0.17156 |
| discouragement_softened | 42 | 12 | 82.418 | 1.937 | 18.988 | 0.17349 |
| discouragement_softened | 123 | 12 | 82.363 | 1.950 | 19.001 | 0.17345 |
| discouragement_softened | 456 | 12 | 81.889 | 2.207 | 19.692 | 0.17827 |
| discouragement_softened | 789 | 12 | 82.511 | 2.332 | 19.169 | 0.17190 |
| discouragement_softened | 101112 | 12 | 82.395 | 2.405 | 19.328 | 0.17285 |
| reentry_accelerated | 42 | 12 | 80.368 | 3.292 | 22.048 | 0.19346 |
| reentry_accelerated | 123 | 12 | 79.742 | 3.245 | 22.649 | 0.20025 |
| reentry_accelerated | 456 | 12 | 80.457 | 3.109 | 21.861 | 0.19317 |
| reentry_accelerated | 789 | 12 | 80.293 | 3.238 | 22.115 | 0.19479 |
| reentry_accelerated | 101112 | 12 | 80.353 | 2.453 | 21.446 | 0.19440 |
| caregiver_outflow_stress | 42 | 12 | 82.469 | 1.626 | 18.441 | 0.17006 |
| caregiver_outflow_stress | 123 | 12 | 82.457 | 2.824 | 19.379 | 0.16932 |
| caregiver_outflow_stress | 456 | 12 | 82.961 | 2.216 | 18.441 | 0.16502 |
| caregiver_outflow_stress | 789 | 12 | 82.890 | 2.620 | 18.888 | 0.16625 |
| caregiver_outflow_stress | 101112 | 12 | 82.508 | 2.547 | 19.112 | 0.16904 |
| caregiver_reentry_boost | 42 | 12 | 82.410 | 2.196 | 19.296 | 0.17461 |
| caregiver_reentry_boost | 123 | 12 | 82.405 | 2.768 | 19.766 | 0.17455 |
| caregiver_reentry_boost | 456 | 12 | 82.569 | 2.890 | 19.713 | 0.17300 |
| caregiver_reentry_boost | 789 | 12 | 82.181 | 2.174 | 19.523 | 0.17717 |
| caregiver_reentry_boost | 101112 | 12 | 82.401 | 2.478 | 19.572 | 0.17515 |

## Transition Feasibility Checks
- Note: transition row feasibility is stored in matrix CSV. Any non-feasible row indicates accounting inconsistency in tracked transitions.
- State-level employed/status mismatch count is exported per month in `labor_transition_trace_states_*.csv`.

## Code-Path Map
- `src/econsim/step_phases.jl`: `wage_and_labor_phase!` (Phase 7 + 7b ordering and post-transition sync)
- `src/econsim/step.jl`: `process_labor_transitions!` (status transition rules)
- `src/econsim/markets/labor_market.jl`: `run_labor_market!`, `process_layoffs!`, hiring path transitions
- `src/econsim/metrics.jl`: `collect_metrics` (U3/U6/LFPR formulas and labor-state aggregation)
- `scripts/realism_scorecard/evaluate_anchor_gate.jl`: `_hard_fail_participation_state_impossible` (LFPR hard-fail contract)
