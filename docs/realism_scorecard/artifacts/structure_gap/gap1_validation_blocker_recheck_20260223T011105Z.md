# Gap 1 Validation Blocker Recheck (2026-02-23T01:11:05Z)

Scope: Re-check previously observed post-diagnostic validation blockers before starting another gap refresh loop.

## Commands

1. `julia --project=. test/test_registry_directionality.jl`
2. `julia --project=. test/test_baseline_regression.jl`

## Results

- `test/test_registry_directionality.jl`: **FAIL** (`90/95` pass).
  - Representative failing assertions:
    - `result.summary.failed_cases == 0` evaluated as `1 == 0`
    - `result.summary.passed_cases == result.summary.total_cases` evaluated as `2 == 3`
- `test/test_baseline_regression.jl`: **FAIL** (`17/19` pass).
  - Failing checks remain U3 lower-bound assertions:
    - Year-40 final U3: `0.01320571223831704` vs required lower bound `0.02`
    - Year-40 trailing-average U3: `0.00970054945202556` vs required lower bound `0.02`

## Diagnostic Decision Impact

- Gap classification remains unchanged:
  - Gap 1: `rule-limited` (retained)
  - Gap 2-5: unchanged from retained Phase 5 classifications
- Loop status for this session: blocker state persists; no new retuning or structure edits performed.
- Evidence reconciliation:
  - Existing untracked Gap 1 trace artifacts from the prior rerun attempt are retained as evidence:
    - `docs/realism_scorecard/artifacts/structure_gap/labor_transition_trace_matrix_20260223T005105.csv`
    - `docs/realism_scorecard/artifacts/structure_gap/labor_transition_trace_states_20260223T005105.csv`
