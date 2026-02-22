# Gap 1 Diagnosis Summary: Labor Participation/Unemployment Mechanism

Date: 2026-02-22  
Plan reference: `docs/STRUCTURE_GAP_DIAGNOSIS_PLAN.md` (Phase 5, Gap 1)

## Scope Executed

- Calibration tier runs (`20000` households, `920` firms)
- Seeds: `42, 123, 456, 789, 101112`
- Baseline + bounded labor-transition perturbations only:
  - `baseline`
  - `discouragement_softened`
  - `reentry_accelerated`
  - `caregiver_outflow_stress`
  - `caregiver_reentry_boost`

## Evidence Artifacts

- `docs/realism_scorecard/artifacts/structure_gap/labor_transition_trace_matrix_20260222T221928.csv`
- `docs/realism_scorecard/artifacts/structure_gap/labor_transition_trace_states_20260222T221928.csv`
- `docs/realism_scorecard/artifacts/structure_gap/labor_impossible_state_incidents.md`

## Findings

1. Participation hard-fail is persistent across all perturbations and all seeds.
2. Hard-fail onset is systematic and occurs mid-run (`month 112` to `214`) in every scenario/seed pair.
3. Dominant failure mode is LFPR exceeding the hard upper bound (`>85`) after divergence build-up.
4. Transition accounting is internally consistent (no row-feasibility violations; no employed/status mismatch).
5. Transition-level decomposition shows a critical rule-path pattern: sustained `caregiver -> employed` transitions are high across all scenarios (mean transition probability range ≈ `0.026` to `0.053`), despite the transition control being named `caregiver_to_unemployed`.

## Root-Cause Path (Code-Path Mapped)

- `src/econsim/step_phases.jl` runs labor matching, then labor transitions (`wage_and_labor_phase!`).
- `src/econsim/step.jl` function `process_labor_transitions!` applies transition rules.
- In `process_labor_transitions!`, the `caregiver` branch writes `h.labor_status = :employed` under `caregiver_to_unemployed` probability.
- `src/econsim/metrics.jl` computes LFPR from labor force counts; this transition behavior pushes participation dynamics toward impossible-state bounds.
- `scripts/realism_scorecard/evaluate_anchor_gate.jl` flags these trajectories through `participation_state_impossible`.

## Classification

- **Gap 1 classification: `rule-limited`**.

Rationale:
- Bounded parameter perturbations on labor-transition controls did not remove the impossible-state failure across the 5-seed batch.
- Evidence points to a rule-path semantics/implementation limitation inside existing labor-state transitions, not merely insufficient parameter search.
- For this specific impossible-state mechanism, a new labor-state entity is **not required** to explain the failure mode.

## Phase 6 Implication

- Prioritize a bounded labor-transition rule-path correction slice before any additional labor parameter sweeps.
- Registry touch list candidate domains: rules, invariants, evidence (and directionality expectations tied to participation hard-fail behavior).
