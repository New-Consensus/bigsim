# Phase 4: Fiscal-Labor Coupling Redesign — Implementation Plan

## Current State Analysis

Baseline calibration-tier anchor gate remains `FAIL` (`2026-02-23T18:01:44Z`) with `4/5` hard-fail seeds, all due to `debt_explosion` and no labor hard-fails. This confirms the Phase 3 labor-feasibility controls are currently holding while fiscal/debt dynamics remain structurally unstable.

Current fiscal-labor coupling has two high-impact properties:

1. Labor support channels feed deficit through mixed accounting paths:
- EITC/SNAP/Medicaid reduce `govt.tax_revenue` directly (rather than incrementing `govt.spending`).
- UI backstop and discretionary stimulus channels increment `govt.spending`.
- Debt recurrence then absorbs both effects via `deficit = spending - revenue`.

2. Debt brakes mostly modulate spending intensity/composition, not a robust state-contingent debt-stabilization mechanism:
- transfer uplift is debt-braked and bounded,
- spending has fiscal-space and consolidation dampeners,
- but recurring deficit pressure still produces prolonged debt-stock growth in failing seeds.

Structure-gap evidence already classifies this as `structure-limited`, with bounded stabilizer probes unable to achieve joint debt/labor closure.

## Approach

Implement a bounded fiscal redesign that introduces an explicit counter-cyclical debt-stabilization channel on the revenue side (or debt-service side), while preserving labor support channels and existing flow accounting identities.

Why this approach over alternatives:
- Pure transfer/UI austerity would likely improve debt mechanically but risks regressing labor feasibility and realism.
- Existing spending-side brakes are already active but insufficient in seed-batch evidence.
- A state-contingent, explicit stabilizer that is orthogonal to transfer eligibility can decouple debt control from labor support effectiveness.

## Steps

1. Lock baseline artifacts and invariants for comparison.
Expected outcome: reference anchor/debt diagnostics for before-vs-after and explicit no-regression checks on labor hard-fails.

2. Add fiscal redesign surface in parameters with clear bounds and documented assumptions.
Expected outcome: new knobs are explicit, bounded, runtime-validated, and traceable in docs/registry surfaces.

3. Implement state-contingent debt-stabilization channel in fiscal phase.
Expected outcome:
- activates only when debt ratio exceeds configurable thresholds,
- scales progressively,
- preserves existing transfer/UI channels,
- writes through existing accounting fields so invariants remain testable.

4. Integrate channel into spending/revenue recurrence path without double-counting.
Expected outcome: debt recurrence identity remains exact under `test_government_debt_recurrence` logic; no hidden flow leakage.

5. Add/extend tests for fiscal-labor coupling and debt dynamics.
Expected outcome:
- regression coverage for new channel activation behavior,
- guardrails for transfer/UI support continuity,
- existing registry invariant tests remain green.

6. Run phased validation and iterate.
Expected outcome:
- smoke/required tests pass,
- calibration anchor hard-fail seed count for `debt_explosion` moves toward `0/5`,
- no reintroduction of labor hard-fails.

7. Retain only changes that improve debt hard-fail outcomes with labor-feasibility preserved.
Expected outcome: final retained patch reduces structural debt failure mode without violating hard invariants.

## Risk Assessment

- Risk: Debt stabilization channel over-tightens and suppresses demand, worsening unemployment/output.
Mitigation: activate only above debt stress thresholds, smooth transitions, and enforce labor no-regression checks each iteration.

- Risk: Accounting inconsistency from mixing revenue-side and spending-side interventions.
Mitigation: preserve single debt recurrence equation and extend reconciliation tests before retention.

- Risk: Parameter proliferation creates brittle tuning.
Mitigation: minimal parameter surface, bounded ranges, registry/runtime validation, and explicit rationale comments.

- Risk: Hidden coupling with discretionary stimulus/PPP/UI backstops causes unexpected deficit jumps.
Mitigation: include supplemental flow channels in diagnostics and inspect decomposition residuals per seed.

## Validation Criteria

For each implementation step, require:

1. Hard invariants and fiscal stock-flow checks:
- `julia --project=. test/test_registry_invariants.jl`
- no regressions in government flow reconciliation, debt recurrence, stabilizer bounds.

2. Required command set (AGENTS):
- `julia --project=. scripts/scenarios/test_phase1_quick.jl`
- `julia --project=. test/test_runtime_parameters.jl`
- `julia --project=. test/test_baseline_regression.jl`
- `CHECK=1 julia --project=. scripts/generate_parameter_reference.jl`

3. Anchor/hard-fail target checks:
- `julia --project=. scripts/realism_scorecard/evaluate_anchor_gate.jl --strict`
- Success target for Phase 4: `debt_explosion` eliminated on calibration seeds (`0/5`) while labor hard-fails remain absent.

4. Fiscal structure diagnostics:
- `julia --project=. scripts/realism_scorecard/structure_gap/diagnose_gap2_fiscal.jl`
- confirm improvement in debt-explosion onset/count and debt-flow decomposition behavior.

## Estimated Iterations

5 inner-loop iterations:
1. Implement parameter surface + core fiscal channel scaffold.
2. Reconcile accounting/tests and fix regressions.
3. Tune bounded activation/slope shape for debt stability without labor regressions.
4. Run full validation + anchor/decomposition checks.
5. Final retention pass, docs/state updates, and self-review.
