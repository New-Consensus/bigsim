# Phase 7: Firm Population Dynamics Repair — Implementation Plan

## Current State Analysis

Baseline strict anchor (`2026-02-24T00:03:56Z`) is `FAIL` with `1/12` threshold metrics passing and `0/5` hard-fail seeds.

Phase-7 target metric remains fully missed:

- `anchor.firm.establishment_count_proxy`: `0/5` pass fraction
- Seed range (thousands): `5523.056..7363.075` vs target `13000–15500`

From code and existing structure-gap diagnostics:

1. Runtime entry is governed by a global scalar gate (`entry_rate` + crowding penalty), not composition-aware targets.
2. Exit criteria are rich but not coordinated with cohort/sector replenishment, so losses can accumulate in specific cohorts.
3. Initialization has multi-sector composition, but runtime entry is restricted to private/contractor/self-employed; other sectors do not have dynamic replenishment paths.
4. Existing directionality coverage has a known firm residual (`firm.startup_capital_total_firm_debt`) and lacks composition-specific contracts.
5. Gap-4 diagnostics classify the firm-count miss as `structure-limited`, with bounded scalar/cohort probes unable to close Year-40 feasibility.

## Approach

Implement a bounded structural repair for firm-population dynamics by introducing composition-aware churn controls rather than further scalar tuning.

Why this approach:

- Scalar `entry_rate`/`exit_loss_months` probes have already shown limited and non-closing uplift.
- The anchor gap is large enough that cohort/sector composition dynamics must be first-class state, not incidental side effects.
- Firm-population repair has high leverage across labor, credit demand, and output channels, matching the Phase 6 closeout learning.

## Steps

1. Add Phase-7 diagnostics scaffolding for composition churn (no behavior change first).
   - Track monthly cohort/sector entry attempts, successful entries, exits, and net stock change.
   - Track cohort age-bucket survival rates and contribution to aggregate active firms.
   - Expected outcome: clear visibility into where the firm stock is leaking.

2. Add composition-aware entry allocation surfaces.
   - Replace single scalar entry loop with bounded cohort allocation (for example: replacement, expansion, micro-startup buckets).
   - Keep total monthly entries bounded by existing macro safety limits.
   - Expected outcome: controlled ability to refill under-scaled cohorts without runaway entry.

3. Add composition-aware exit-pressure modulation.
   - Introduce cohort-specific survival modifiers tied to fragility channels (debt distress, chronic micro unviability, persistent zero-employee states).
   - Preserve existing bankruptcy ordering and creditor-priority accounting.
   - Expected outcome: lower structural net-negative churn while preserving realism.

4. Add monthly composition reconciliation checks.
   - Reconcile cohort/sector counts to `active_firm_count` and to sector metrics collected in scorecard outputs.
   - Keep non-negativity and count-consistency explicit.
   - Expected outcome: auditable population accounting with no hidden drift.

5. Expand tests and directionality for firm-population mechanics.
   - Add unit/regression tests for composition entry/exit accounting and reconciliation.
   - Add directionality cases for at least one entry-allocation knob and one exit-pressure knob on `active_firm_count`.
   - Resolve or replace the known residual firm directionality case as part of the new contract.
   - Expected outcome: firm-population behavior is regression-protected.

6. Validate and retain.
   - Run required AGENTS command set + registry checks + strict anchor + gap-4 diagnosis refresh.
   - Retain only if hard invariants are preserved and firm metric improves materially without new hard-fails.

## Risk Assessment

1. Risk: Entry uplift causes demand fragmentation and weaker per-firm viability.
- Mitigation: cap cohort entry budgets and pair entry changes with cohort survival safeguards.

2. Risk: Firm-count gains regress labor/fiscal stability.
- Mitigation: re-run strict anchor after each major slice and reject any slice that increases hard-fail seeds.

3. Risk: New composition state diverges from aggregate metrics.
- Mitigation: enforce explicit monthly reconciliation checks and tests.

4. Risk: Scope creep into price/labor/credit redesign.
- Mitigation: confine Phase 7 changes to firm dynamics, initialization composition linkage, and firm diagnostics/tests.

5. Risk: Checkpoint-path instability masks validation coverage.
- Mitigation: record checkpoint blockers explicitly while still using strict anchor + scratch-path diagnostics for directional retention.

## Validation Criteria

1. Hard invariants (must not regress)
- No new hard-invariant/hard-fail violations in strict anchor output.
- Hard-fail seed count must not increase above current retained baseline (`0/5`).

2. Required AGENTS command set
- `julia --project=. scripts/scenarios/test_phase1_quick.jl`
- `julia --project=. test/test_runtime_parameters.jl`
- `julia --project=. test/test_baseline_regression.jl`
- `CHECK=1 julia --project=. scripts/generate_parameter_reference.jl`

3. Registry/firm integrity checks
- `julia --project=. test/test_registry_invariants.jl`
- `julia --project=. test/test_registry_directionality.jl`

4. Anchor + firm diagnostics
- `julia --project=. scripts/realism_scorecard/evaluate_anchor_gate.jl --strict`
- `julia --project=. scripts/realism_scorecard/structure_gap/diagnose_gap4_firm.jl`
- Focus metrics:
  - `anchor.firm.establishment_count_proxy`
  - monthly entry/exit/net decomposition
  - sector/cohort share stability and reconciliation

## Estimated Iterations

6-8 inner iterations:

1. Diagnostics scaffolding
2. Entry-allocation structure
3. Exit-pressure structure
4. Reconciliation wiring
5. Tests + directionality additions
6. Full validation + retention decision
7. Optional bounded follow-up if improvement is directional but below target
