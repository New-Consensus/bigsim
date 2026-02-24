# Phase 7 Notes — Firm Population Dynamics Repair

Date: 2026-02-24
Engineer: Codex inner-loop iteration 1

## Step 1 Evidence (No simulation logic changes)

### Mandatory context/docs reviewed

1. `AGENTS.md`
2. `docs/LONG_TERM_PLAN.md` (Phase 7 goal, dependencies, success criteria)
3. `docs/realism_scorecard/PHASE6_SLICE_PLAN_FIRM_CHURN.md`
4. `docs/realism_scorecard/artifacts/structure_gap/firm_composition_dependency_map.md`
5. `scripts/realism_scorecard/structure_gap/diagnose_gap4_firm.jl`

### Core code paths reviewed

1. `src/econsim/dynamics/firm_dynamics.jl`
   - `identify_bankrupt_firms`
   - `process_bankruptcy!`
   - `process_firm_exits!`
   - `can_create_new_firm`
   - `create_new_firm`
   - `process_firm_entry!`
   - `run_firm_dynamics!`
2. `src/econsim/initialize.jl`
   - `generate_sector_firms`
3. `src/econsim/step_phases.jl`
   - Firm-dynamics phase call-site and downstream spending/reconciliation handoff
4. `src/econsim/types/economy.jl`
   - `FirmDynamicsParams` defaults and comments
5. `scripts/registry/run_sensitivity_smoke.jl`
   - `DEFAULT_FIRM_CASES` directionality coverage

### Related tests reviewed

1. `test/test_registry_directionality.jl`
2. `test/test_baseline_regression.jl`
3. `test/test_step.jl` (firm-count usage + bankruptcy-path unit assertions)

## Fresh baseline anchor gate run (required)

Command:

`julia --project=. scripts/realism_scorecard/evaluate_anchor_gate.jl --strict`

Result:

- Generated timestamp: `2026-02-24T00:09:56Z`
- Verdict: `FAIL`
- Threshold metrics passing: `1/12`
- Hard-fail seeds: `0/5`
- `anchor.firm.establishment_count_proxy`: `0/5` pass fraction

Seed-level establishment observations (thousands):

- `42`: `5523.056`
- `123`: `5963.300`
- `456`: `6914.827`
- `789`: `6624.666`
- `101112`: `7363.075`

Target band: `13000–15500`.

## Current implementation observations (Phase 7 focus)

### 1) Entry is still global-scalar with narrow monthly throughput

`process_firm_entry!` computes one `max_new_firms` scalar and then runs a single loop with stochastic acceptance.
Even in crisis mode this is tied to `active_count * entry_rate` and then throttled by crowding penalties.
There is no cohort-level entry budget or sector-replacement target tied to missing composition shares.

### 2) Exit path is rule-rich but not composition-balanced

`identify_bankrupt_firms` includes sector-specific protections and multiple insolvency/zombie checks.
However, exit pressure remains mostly condition-threshold based and does not include explicit cohort survival guardrails that preserve establishment-scale composition when one cohort collapses.

### 3) Initialization composition and runtime churn are weakly coupled

`generate_sector_firms` creates a rich initial composition and size distribution, but runtime entry only creates `:private`, `:contractor` (10% chance), and `:self_employed` firms.
`nonprofit`, `government`, and `religious` have no dynamic re-entry path in `firm_dynamics`.
This likely contributes to persistent under-scaling after warmup despite substantial initial diversity.

### 4) Directionality contract has known firm residual

Current firm directionality includes:
- `firm.startup_cash_total_firm_cash` (passing)
- `firm.startup_capital_total_firm_debt` (known pre-existing failure)
- one inventory case in the firm slice

This is not enough to protect composition-aware churn behavior required by Phase 7.

### 5) Existing diagnostics already classify firm gap as structure-limited

Prior gap-4 decomposition artifacts show bounded scalar and cohort probes both failing Year-40 firm-anchor closure (`0/5`).
This supports a structural redesign approach instead of additional scalar tuning of `entry_rate`/`exit_loss_months`.

## Step-1 conclusion

Phase 7 should prioritize composition-aware entry/exit structure (cohort/sector survival and replacement accounting), with explicit reconciliation and directionality/invariant expansion. This aligns with the long-term-plan dependency chain and with Phase 6 closeout learning that firm under-scaling is now the highest-leverage downstream blocker.

## Iteration 1 Step-1 implementation (diagnostics only, no behavior change)

Implemented observational scaffolding for monthly firm-composition churn:

1. Added `FirmCompositionDiagnostics` state on `Economy` with:
   - entry attempts / successful entries / exits by sector
   - active composition before/after dynamics by sector
   - age-bucket counts (0-12, 13-60, 61+) before/after/exits
   - age-bucket survival and post-step active-share contribution
2. Extended `run_firm_dynamics!` to populate this state each month.
3. Extended `StepMetrics`/`collect_metrics` to expose diagnostics in history rows.
4. Added `test/test_step.jl` consistency checks for diagnostics accounting.

Behavioral policy/rules were not altered in this step: entry/exit decision logic remains unchanged.

### Post-change strict anchor sanity check

Command:

`julia --project=. scripts/realism_scorecard/evaluate_anchor_gate.jl --strict`

Result (`2026-02-24T00:21:25Z`):

- Verdict: `FAIL` (unchanged)
- Threshold metrics passing: `1/12` (unchanged)
- Hard-fail seeds: `0/5` (unchanged; hard floor preserved)
- `anchor.firm.establishment_count_proxy`: `0/5` pass fraction (unchanged, as expected for diagnostics-only step)

## Iteration 2 Step-2 implementation (composition-aware entry allocation)

Implemented bounded composition-aware entry allocation in `firm_dynamics`:

1. Added Phase-7 entry allocation weights to `FirmDynamicsParams`:
   - `entry_replacement_weight`
   - `entry_expansion_weight`
   - `entry_floor_weight`
2. Added `_allocate_entry_sector_budgets(...)` helper to allocate monthly
   entry budget from:
   - replacement pressure (recent exits),
   - expansion pressure (share deficits),
   - small floor pressure (avoid zero-allocation degeneracy).
3. Wired `run_firm_dynamics!` to pass `exits_by_sector` into
   `process_firm_entry!`, and rewired entry attempts to follow the allocated
   plan rather than a single scalar loop.
4. Added a bounded rollout guardrail:
   - dynamic entry currently applies to `:private` and `:contractor` only,
   - contractor allocation is capped to `25%` of monthly entry budget,
   - overflow budget is reassigned to private entry.
   This avoided debt-stress regressions observed in the first broad-sector
   rollout.
5. Added allocator test coverage in `test/test_step.jl`:
   - total budget conservation,
   - contractor cap behavior,
   - non-enabled sectors pinned to zero in this bounded rollout.

### Iteration 2 strict-anchor validation snapshots

1. First broad-sector allocation attempt:
   - strict anchor timestamp `2026-02-24T00:27:34Z`
   - hard-fail seeds regressed to `4/5` (debt_explosion), rejected.
2. Intermediate narrowed rollout (private/contractor only):
   - strict anchor timestamp `2026-02-24T00:30:57Z`
   - hard-fail seeds `1/5`, still above baseline, rejected.
3. Retained bounded rollout (private/contractor + contractor cap):
   - strict anchor timestamp `2026-02-24T00:33:37Z`
   - hard-fail seeds restored to `0/5` (meets hard-floor constraint).
   - `anchor.firm.establishment_count_proxy` remained `0/5`, but seed-level
     establishment values shifted to:
     - `42`: `7452.124`
     - `123`: `6739.730`
     - `456`: `7795.314`
     - `789`: `7190.979`
     - `101112`: `6641.675`
   Relative to iteration-1 baseline (`5523..7363`), this is directional
   uplift in 4/5 seeds while preserving hard-invariant safety.

### Required-command status this iteration

1. `julia --project=. test/test_runtime_parameters.jl`
   - PASS (`47/47`).
2. `julia --project=. test/test_baseline_regression.jl`
   - BLOCKED by checkpoint deserialize error on
     `data/checkpoints/anchor_1986_default_direct.jls` (EOF/incompatible serialization).
3. `CHECK=1 julia --project=. scripts/generate_parameter_reference.jl`
   - Initially stale due new params; regenerated docs with
     `julia --project=. scripts/generate_parameter_reference.jl`,
     then CHECK passed.
4. `julia --project=. scripts/scenarios/test_phase1_quick.jl`
   - BLOCKED by same checkpoint deserialize error.

### Registry checks (supporting)

1. `julia --project=. test/test_registry_invariants.jl`
   - One non-phase-specific wealth-floor failure plus checkpoint deserialize blocker.
2. `julia --project=. test/test_registry_directionality.jl`
   - One failing case in labor slice (`labor.wage_max_wage_increase`); firm
     directionality slice passes (`3/3`) under direct rerun.
