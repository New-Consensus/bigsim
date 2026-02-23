# Phase 3: Labor-State Feasibility Repair — Implementation Plan

## Current State Analysis

Baseline anchor gate is full hard-fail on all calibration seeds for labor feasibility (`labor_state_impossible`, `participation_state_impossible`) and debt (`debt_explosion`). Refreshed labor diagnostics confirm the labor subsystem enters impossible ranges in both directions: LFPR drifts below 40% and above 85%, and U3 can exceed 35%.

The transition implementation itself is structurally coherent (no employed/status mismatch or orphan caregiver employer references in baseline traces). The failure is not primarily an identity arithmetic bug; it is transition drift under open-loop rates.

### Current labor-state transition logic

- Transition rules are applied in `process_labor_transitions!` (`src/econsim/step.jl`) after labor matching each step.
- Rules are currently mostly fixed-rate, with limited conditioning:
  - `employed -> caregiver` fixed probability.
  - `caregiver -> unemployed` fixed probability.
  - `unemployed -> discouraged` duration-conditioned probability.
  - `discouraged -> unemployed` U3-conditioned probability.
- Post-rule sync sets `h.employed=true` for `:employed` and `:caregiver` (`src/econsim/step_phases.jl`).

### Where impossible states arise

- Hard-fail logic in `scripts/realism_scorecard/hard_invariant_contract.jl`:
  - U3 must remain within `[0, 35]%`.
  - LFPR must remain within `[40, 85]%`.
- Current transitions can reduce discouraged stock too far (LFPR > 85) or increase discouraged stock too far (LFPR < 40), and can push U3 above 35% in low-LFPR/high-slack branches.

### Identity / conservation laws affected

- Labor metric identities currently pass by design (registry invariant layer), but feasibility constraints fail:
  - `LFPR = (employed + unemployed)/N` / equivalent nonparticipant identity
  - `U3 <= U6`, `U6 == unemployment_rate`
- Phase 3 target is to restore feasibility while preserving these identities and without altering fiscal stock-flow accounting rules.

## Approach

Introduce bounded, explicit labor-state feasibility feedback inside transition logic, so transition flows self-dampen near hard-fail boundaries instead of drifting into impossible regions.

Why this approach:
- It directly addresses Phase 3 hard-fail conditions.
- It keeps scope tight to labor-state transitions and labor metric coherence.
- It avoids Phase 4 debt-channel redesign and fiscal parameter retuning.

## Steps

1. Add labor feasibility feedback parameters and guards.
Expected outcome: `LaborForceParams` gains bounded guardrail controls (target band + soft buffers) documented as feasibility controls, not macro tuning knobs.

2. Refactor `process_labor_transitions!` to be state-aware each step.
Expected outcome:
- Compute current labor-state shares before applying transitions.
- Modulate transitions by current LFPR/U3 position:
  - suppress re-entry to labor force when LFPR is near/above upper bound,
  - suppress discouragement/caregiver outflow when LFPR is near/below lower bound,
  - dampen transitions that worsen U3 when U3 approaches hard-fail ceiling.
- Keep all transitions probabilistic and bounded (no hard forcing).

3. Preserve existing labor identities and sync contracts.
Expected outcome: no mismatch between `labor_status`, `h.employed`, and metrics formulas; no changes to hard-invariant contract thresholds.

4. Add/adjust tests for transition feasibility behavior.
Expected outcome:
- Existing invariant tests continue to pass.
- Add focused test(s) covering new feasibility feedback behavior in transition logic (unit-level or integration-level, whichever is most stable in current harness).

5. Run required validation suite and anchor gate.
Expected outcome:
- Required AGENTS validation commands pass.
- Anchor gate hard-fail incidence for labor impossible states improves materially (target: eliminate `labor_state_impossible` and `participation_state_impossible`; debt_explosion tracked but not solved in this phase).

6. Update phase docs/state and record residual risk.
Expected outcome:
- Phase 2 marked complete in long-term/current-state docs.
- Phase 3 notes updated with before/after evidence and explicit Phase 4 carryover risk (`debt_explosion` coupling).

## Scope Boundaries vs Phase 4

In scope for Phase 3:
- Labor transition rules and labor-state feasibility controls.
- Labor metric coherence and tests.

Out of scope for Phase 3:
- Debt recurrence equation changes.
- Fiscal-labor stabilizer redesign (`debt_brake`, transfer-uplift functional form).
- Debt hard-fail threshold/policy changes.

## Risk Assessment

- Risk: Over-constraining labor transitions creates artificial labor immobility.
Mitigation: use soft probabilistic dampening, not deterministic state forcing.

- Risk: Labor-feasibility improvements worsen debt dynamics via transfer/UI channels.
Mitigation: treat debt changes as monitored side effects; do not retune fiscal channels in this phase.

- Risk: Additional parameters become hidden calibration knobs.
Mitigation: keep parameter count minimal, document purpose as feasibility guardrails with bounded defaults.

## Validation Criteria

Required commands after implementation:
1. `julia --project=. scripts/scenarios/test_phase1_quick.jl`
2. `julia --project=. test/test_runtime_parameters.jl`
3. `julia --project=. test/test_baseline_regression.jl`
4. `CHECK=1 julia --project=. scripts/generate_parameter_reference.jl`

Phase-specific validation:
1. `julia --project=. scripts/realism_scorecard/evaluate_anchor_gate.jl`
2. `SCENARIO_ID=baseline julia --project=. scripts/realism_scorecard/structure_gap/diagnose_gap1_labor.jl`

Acceptance for this phase:
- `labor_state_impossible` and `participation_state_impossible` are no longer triggered on calibration seeds, or are reduced with explicit residual blocker documentation if full closure is not achieved in this iteration.
- No violation of existing labor identity invariants.
- No fiscal/debt-rule redesign introduced.

## Estimated Iterations

5 inner iterations:
1. Implement transition feedback controls.
2. Stabilize behavior and fix regressions.
3. Add tests and docs updates.
4. Run full required validations.
5. Final cleanup + self-review + state/report updates.
