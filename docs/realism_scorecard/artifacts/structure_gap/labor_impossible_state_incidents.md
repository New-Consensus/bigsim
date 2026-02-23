# Gap 1 Labor Impossible-State Incidents

Generated: 2026-02-23T17:56:14Z

## Scope
- Tier: calibration (`20000` households, `920` firms)
- Seeds: `42,123,456,789,101112`
- Scenarios: `baseline`

## Hard-Fail Onset by Scenario/Seed
| scenario | seed | first_hard_fail_month | reason | lfpr_at_onset |
|---|---:|---:|---|---:|
| baseline | 42 | none | - | - |
| baseline | 123 | none | - | - |
| baseline | 456 | none | - | - |
| baseline | 789 | none | - | - |
| baseline | 101112 | none | - | - |

## Divergence Window (12 months preceding first hard-fail)
| scenario | seed | pre_fail_months_used | mean_lfpr | mean_u3 | mean_u6 | mean_discouraged_share |
|---|---:|---:|---:|---:|---:|---:|
| baseline | 42 | 0 | - | - | - | - |
| baseline | 123 | 0 | - | - | - | - |
| baseline | 456 | 0 | - | - | - | - |
| baseline | 789 | 0 | - | - | - | - |
| baseline | 101112 | 0 | - | - | - | - |

## Transition Feasibility Checks
- Note: transition row feasibility is stored in matrix CSV. Any non-feasible row indicates accounting inconsistency in tracked transitions.
- State-level employed/status mismatch count is exported per month in `labor_transition_trace_states_*.csv`.

## Code-Path Map
- `src/econsim/step_phases.jl`: `wage_and_labor_phase!` (Phase 7 + 7b ordering and post-transition sync)
- `src/econsim/step.jl`: `process_labor_transitions!` (status transition rules)
- `src/econsim/markets/labor_market.jl`: `run_labor_market!`, `process_layoffs!`, hiring path transitions
- `src/econsim/metrics.jl`: `collect_metrics` (U3/U6/LFPR formulas and labor-state aggregation)
- `scripts/realism_scorecard/evaluate_anchor_gate.jl`: `_hard_fail_participation_state_impossible` (LFPR hard-fail contract)
