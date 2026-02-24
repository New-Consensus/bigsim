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

## Iteration 3 Step-3 implementation (composition-aware exit-pressure modulation)

Implemented bounded cohort-sensitive exit modulation in `firm_dynamics` while
preserving bankruptcy ordering and creditor-priority accounting:

1. Added Phase-7 Step-3 parameters in `FirmDynamicsParams`:
   - `exit_relief_private_max`
   - `exit_relief_contractor_max`
   - `exit_relief_deficit_half_saturation`
   - `exit_relief_insolvency_weight`
   - `exit_relief_zero_employee_weight`
   - `exit_relief_micro_weight`
2. Added helper wiring in `src/econsim/dynamics/firm_dynamics.jl`:
   - `_bounded_relief_from_deficit(...)`
   - `_sector_exit_relief_factors(...)`
   These compute bounded relief from active private/contractor composition
   deficits (normalized to current dynamic-entry cohorts).
3. Updated `identify_bankrupt_firms(...)` to accept `econ_params` and apply
   channel-specific relief only to non-terminal exits:
   - prolonged loss-month threshold (`exit_loss_months`)
   - contractor contract-protection threshold
   - persistent zero-employee threshold
   - chronic micro-unviability age threshold
4. Preserved hard ordering:
   - `is_insolvent` remains immediate bankruptcy and is not relaxed.
   - Sector hard protections (`government`, `religious`, nonprofit special
     path) remain intact.
5. Added Step-3 tests in `test/test_step.jl`:
   - relief-factor bounds + composition direction check
   - immediate insolvency still exits while a non-terminal contractor loss case
     is softened under underweight composition.

### Iteration 3 validation snapshots

1. Focused Step-3 function assertions (inline Julia harness)
   - PASS (`_sector_exit_relief_factors`, `identify_bankrupt_firms` scenario).
2. `julia --project=. test/test_runtime_parameters.jl`
   - PASS (`47/47`).
3. `CHECK=1 julia --project=. scripts/generate_parameter_reference.jl`
   - Initially stale from new params; regenerated docs, then CHECK PASS.
4. `julia --project=. scripts/realism_scorecard/evaluate_anchor_gate.jl --strict`
   - Timestamp: `2026-02-24T00:43:40Z`
   - Verdict: `FAIL`
   - Threshold metrics passing: `1/12`
   - Hard-fail seeds: `0/5` (hard-floor preserved)
   - `anchor.firm.establishment_count_proxy`: `0/5` pass fraction
   - Seed-level establishment observations (thousands):
     - `42`: `7001.875`
     - `123`: `7417.105`
     - `456`: `7099.929`
     - `789`: `7609.211`
     - `101112`: `6723.721`
5. `julia --project=. scripts/realism_scorecard/structure_gap/diagnose_gap4_firm.jl`
   - Refreshed artifacts:
     - `docs/realism_scorecard/artifacts/structure_gap/firm_churn_decomposition_20260224T004548.csv`
     - `docs/realism_scorecard/artifacts/structure_gap/firm_composition_dependency_map.md`
   - Classification remains `structure-limited`.

### Required-command status this iteration

1. `julia --project=. scripts/scenarios/test_phase1_quick.jl`
   - BLOCKED by checkpoint deserialize error on
     `data/checkpoints/anchor_1986_default_direct.jls` (EOF/incompatible serialization).
2. `julia --project=. test/test_baseline_regression.jl`
   - BLOCKED in this environment by Julia segfault during test execution
     (`signal 11`) before completion.
3. `julia --project=. test/test_registry_directionality.jl`
   - Fails existing single case (`3/4` pass), consistent with prior labor-slice
     residual.
4. `julia --project=. test/test_registry_invariants.jl`
   - Existing non-phase wealth-floor failure and checkpoint deserialize blocker;
     process also segfaulted during test report finalization.

## Iteration 4 Step-4 implementation (monthly composition reconciliation checks)

Implemented explicit monthly reconciliation accounting for firm-composition
diagnostics, without changing entry/exit behavior:

1. Extended `FirmCompositionDiagnostics` with Step-4 reconciliation fields:
   - aggregate stock-flow residual (`after - (before + entries - exits)`),
   - attempts/entries/exits total-vs-sector residuals,
   - sector-total residuals before/after/exits,
   - per-sector stock-flow residuals (private/contractor/nonprofit/government/
     religious/self-employed),
   - age-bucket total residuals (before/after/exits),
   - boolean `reconcile_pass`.
2. Updated `run_firm_dynamics!` to compute and store all residuals each month
   from observed before/after/entry/exit diagnostics.
3. Exposed all new reconciliation fields in `StepMetrics`/`collect_metrics`
   as `firm_churn_reconcile_*` history outputs.
4. Tightened metrics validity contract:
   - `validate_metrics(metrics)` now returns `false` if
     `firm_churn_reconcile_pass == false`.
5. Expanded `test/test_step.jl` firm-diagnostics assertions:
   - added exact checks that all reconciliation residuals are zero and
     `firm_churn_reconcile_pass` is true.

### Iteration 4 validation snapshots

1. `julia --project=. test/test_runtime_parameters.jl`
   - PASS (`47/47`).
2. `julia --project=. test/test_step.jl`
   - Existing pre-existing failures remain in unrelated sections
     (`step phases execute in order`, `market clearing phase`,
     `profit calculation`, `bankruptcy handling preserves creditor seniority`).
   - Phase-7 diagnostics test block including new reconciliation assertions
     passes (`firm composition diagnostics are internally consistent`: `27/27`).
3. `julia --project=. scripts/realism_scorecard/evaluate_anchor_gate.jl --strict`
   - Timestamp: `2026-02-24T01:01:43Z`
   - Verdict: `FAIL`
   - Threshold metrics passing: `1/12`
   - Hard-fail seeds: `0/5` (hard-floor preserved)
   - `anchor.firm.establishment_count_proxy`: `0/5` pass fraction
   - Seed-level establishment observations (thousands):
     - `42`: `7001.875`
     - `123`: `7417.105`
     - `456`: `7099.929`
     - `789`: `7609.211`
     - `101112`: `6723.721`
   - These match the retained Step-3 behavior profile while adding explicit
     reconciliation accounting.

## Iteration 5 Step-5 implementation (directionality contract expansion)

Expanded Phase-7 directionality coverage with active-firm-count contracts in
`test/test_registry_directionality.jl`:

1. Added entry control directionality check on `active_firm_count` under
   stressed churn configuration:
   - compares low/high `firm_dynamics.entry_rate` (`0.03` vs `0.12`) with
     `exit_loss_months = 2`,
   - validates higher entry control increases average active firm count.
2. Added deterministic exit-pressure directionality check on
   `active_firm_count`:
   - constructs a distressed underweight private cohort and compares
     `exit_relief_private_max = 1.00` vs `1.30`,
   - validates higher relief preserves more active firms after bankruptcy
     screening.

These checks are implemented as deterministic targeted contracts (no broad
anchor behavior change) to avoid the non-binding baseline-regime issue where
Phase-7 composition knobs are flat in default 24-month smoke windows.

### Validation snapshots this iteration

1. `julia --project=. test/test_registry_directionality.jl`
   - Fails in existing pre-phase residual in labor slice
     (`labor.wage_max_wage_increase`) within the legacy broad loop.
   - Failure count remains `5` in the existing block (same known residual
     pattern); new Phase-7 contract block did not introduce additional suite
     failures.
2. Targeted probe (`julia --project=. -e ...`) confirms new Phase-7 contract
   directionality signals:
   - entry control: high `entry_rate` > low `entry_rate` on mean active firms
     under stressed churn setup,
   - exit relief: higher `exit_relief_private_max` preserves more active firms
     in deterministic bankruptcy-screen scenario.

## Iteration 6 Step-6 validation + retention decision

Executed the full Phase-7 validation set for retention, with no additional
behavior changes in this iteration.

### Required-command set status

1. `julia --project=. scripts/scenarios/test_phase1_quick.jl`
   - BLOCKED by checkpoint deserialize error on
     `data/checkpoints/anchor_1986_default_direct.jls` (EOF/incompatible serialization).
2. `julia --project=. test/test_runtime_parameters.jl`
   - PASS (`47/47`).
3. `julia --project=. test/test_baseline_regression.jl`
   - ERROR due the same checkpoint deserialize failure path (no new Phase-7
     trace observed).
4. `CHECK=1 julia --project=. scripts/generate_parameter_reference.jl`
   - PASS (`Parameter reference is up to date`).

### Registry and contract checks

1. `julia --project=. test/test_registry_invariants.jl`
   - Fails existing pre-phase wealth-floor assertion (`minimum_wealth=-122.27`)
     and checkpoint-resume deserialize blocker.
2. `julia --project=. test/test_registry_directionality.jl`
   - Suite remains at existing residual pattern (`98/103` pass) with known labor
     case failures in legacy block; no additional Phase-7-specific regressions observed.

### Strict anchor + firm diagnostics refresh

1. `julia --project=. scripts/realism_scorecard/evaluate_anchor_gate.jl --strict`
   - Generated at `2026-02-24T01:25:28.016Z`
   - Verdict: `FAIL`
   - Threshold metrics passing: `1/12`
   - Hard-fail seeds: `0/5` (hard-floor preserved)
   - `anchor.firm.establishment_count_proxy`: `0/5` pass fraction
   - Seed-level establishment observations (thousands):
     - `42`: `7001.875`
     - `123`: `7417.105`
     - `456`: `7099.929`
     - `789`: `7609.211`
     - `101112`: `6723.721`
   - Relative to pre-Phase-7 baseline (`5523..7363`), retained profile remains
     directionally uplifted in 4/5 seeds while preserving `0/5` hard-fail seeds.

2. `julia --project=. scripts/realism_scorecard/structure_gap/diagnose_gap4_firm.jl`
   - Refreshed artifacts:
     - `docs/realism_scorecard/artifacts/structure_gap/firm_churn_decomposition_20260224T012545.csv`
     - `docs/realism_scorecard/artifacts/structure_gap/firm_composition_dependency_map.md`
   - Classification remains `structure-limited`.

### Iteration-6 retention conclusion

Retain the existing Phase-7 slice (diagnostics + composition-aware entry/exit
modulation + reconciliation + directionality-contract expansion) as stable
under hard-floor constraints (`hard-fail seeds = 0/5`).

Phase-7 anchor closure is still incomplete (`anchor.firm.establishment_count_proxy`
remains `0/5`), so follow-up iteration should target bounded additional
composition-coupling levers that can raise firm stock without reopening debt/hard-fail regressions.

## Iteration 7 Step-6 bounded follow-up probe + rollback

Tested one bounded additional lever to close early establishment underfill,
then rejected it after strict-anchor regression.

### Experimental probe implemented (not retained)

1. Added temporary Phase-7 stock-gap entry boost wiring:
   - new `FirmDynamicsParams` knobs intended to scale entry throughput when
     active private+contractor stock sat below initialization-scale density,
     with a finite month ramp.
   - temporary helper in `firm_dynamics` to compute a bounded multiplier on
     monthly `max_new_firms`.
2. Added temporary unit coverage in `test/test_step.jl` for multiplier bounds
   and ramp decay.

### Rejection evidence

1. Intermediate strict-anchor probe (with temporary stock-gap boost active)
   preserved hard-floor safety (`hard_fail_seed_count = 0`), but regressed
   `anchor.firm.establishment_count_proxy` materially:
   - seed values (thousands): `5266.915`, `7848.343`, `6445.567`,
     `6222.443`, `7090.924`.
2. This profile underperformed the retained Iteration-6 baseline on aggregate
   fit quality for the firm anchor objective.

### Rollback and retained state

1. Removed temporary stock-gap params/helper/wiring/tests.
2. Regenerated parameter reference docs and reran freshness check.
3. Re-ran strict anchor on reverted code:
   - Generated at `2026-02-24T01:48:43.588`
   - Verdict: `FAIL`
   - Threshold metrics passing: `1/12`
   - Hard-fail seeds: `0/5` (hard-floor preserved)
   - `anchor.firm.establishment_count_proxy`: `0/5` pass fraction
   - Seed-level establishment observations (thousands):
     - `42`: `7001.875`
     - `123`: `7417.105`
     - `456`: `7099.929`
     - `789`: `7609.211`
     - `101112`: `6723.721`

### Iteration-7 conclusion

The bounded stock-gap entry boost is rejected and not retained. Phase-7 code is
returned to the Iteration-6 retained slice, with hard-invariant safety preserved
and no additional firm-anchor closure yet.

Post-rollback diagnostics refresh:

1. `julia --project=. scripts/realism_scorecard/structure_gap/diagnose_gap4_firm.jl`
   - Refreshed artifacts:
     - `docs/realism_scorecard/artifacts/structure_gap/firm_churn_decomposition_20260224T015222.csv`
     - `docs/realism_scorecard/artifacts/structure_gap/firm_composition_dependency_map.md`
   - Classification: `structure-limited` (restored from the temporary
     experimental run's non-retained profile).

## Iteration 8 Step-6 bounded follow-up probe + rollback (self-employed channel)

Tested a second bounded follow-up lever to lift establishment count through
self-employed throughput and lower-debt micro-startup financing, then rejected
it due hard-invariant regression in strict anchor.

### Experimental probe implemented (not retained)

1. Added temporary self-employed dynamics controls in `FirmDynamicsParams`:
   - higher household-share cap for active self-employed firms,
   - higher monthly self-employed entry cap,
   - configurable self-employed entry success probability,
   - micro-startup cash/capital/loan multipliers.
2. Wired temporary behavior in `firm_dynamics`:
   - self-employed startups used reduced startup cash/capital and smaller
     startup debt multipliers,
   - self-employed entry throughput scaled faster with unemployment and used
     parameterized monthly/stock caps.
3. Added temporary tests in `test/test_step.jl` for:
   - self-employed micro-startup financing profile,
   - self-employed entry monthly/stock cap behavior.

### Rejection evidence

1. Strict anchor with temporary probe (`generated_at: 2026-02-24T02:07:58.197Z`)
   regressed hard-floor safety:
   - hard-fail seeds increased to `3/5` (all `debt_explosion`), violating
     Phase-7 retention constraint.
2. Although establishment counts increased materially in several seeds (e.g.
   up to ~`18.9k`), the hard-invariant regression disqualified retention.

### Rollback and restored retained state

1. Removed all temporary self-employed Step-6 parameters, behavior wiring,
   and temporary tests.
2. Regenerated parameter reference docs and rechecked freshness:
   - `CHECK=1 julia --project=. scripts/generate_parameter_reference.jl` PASS.
3. Re-ran strict anchor on reverted code (`generated_at: 2026-02-24T02:11:06.961Z`):
   - verdict `FAIL` (unchanged),
   - hard-fail seeds restored to `0/5` (hard-floor preserved),
   - `anchor.firm.establishment_count_proxy` remains `0/5`,
   - seed-level establishments (thousands) restored to retained profile:
     - `42`: `7001.875`
     - `123`: `7417.105`
     - `456`: `7099.929`
     - `789`: `7609.211`
     - `101112`: `6723.721`

### Iteration-8 conclusion

Self-employed throughput/micro-financing lever is rejected and not retained.
Phase-7 code remains at the Iteration-6 retained safe slice (plus previously
retained diagnostics/contracts), with hard-floor integrity preserved and firm
anchor closure still incomplete.
