# Anchor Calibration Pass Plan (Phase 2)

Status: Active  
Owner: Codex + user  
Created: 2026-02-21  
Parent: `docs/HISTORICAL_REALISM_LONG_TERM_PLAN.md` (Phase 2)

## Objective

Calibrate the simulator so the **1986 anchor state** passes the scorecard contract with evidence-backed, plausible settings.

This phase focuses on anchor fit only (not full 40-year trajectory tuning).

## Inputs (Authoritative)

- Contract metrics: `docs/realism_scorecard/data/anchor_metrics.yaml`
- Seed policy: `docs/realism_scorecard/data/seed_batch_policy.yaml`
- Source mapping: `docs/realism_scorecard/data/source_map.yaml`
- Registry objects:
  - `docs/registry/data/parameters.yaml`
  - `docs/registry/data/rules.yaml`
  - `docs/registry/data/entities.yaml`
  - `docs/registry/data/flows.yaml`
  - `docs/registry/data/invariants.yaml`
  - `docs/registry/data/evidence.yaml`

## Scope

In scope:

1. Build/execute anchor evaluation harness.
2. Produce anchor gap reports by domain.
3. Apply bounded parameter/rule adjustments with evidence traceability.
4. Re-run integrity/invariant/directionality checks each tuning cycle.

Out of scope:

1. 40-year path calibration (Phase 3).
2. Major structure expansion (Phase 6) unless explicitly escalated as structure-gap candidate.

## Autonomous Loop Contract

Use this contract when running repeated autonomous executor loops against this plan.

Required every loop run:

1. Re-read `AGENTS.md`, this plan, and any files listed in the active task/session-log next-task line.
2. Check repo state with `git status --short --branch` before making edits.
3. Resume from the **first unchecked task** in plan order unless the latest session log explicitly says otherwise.
4. Execute work end-to-end (edit -> validate -> refresh artifacts -> update plan/session log) for the active task.
5. Run required checks for touched scope and report exact pass/fail.
6. Commit logical chunks and push at least every 2-3 commits.

Allowed stop states:

1. `CONTINUE`: task progressed and next actionable task is known.
2. `COMPLETE`: phase or plan exit criteria are satisfied.
3. `BLOCKED`: explicit blocker prevents further progress (must name blocker + first remaining unchecked task).

Loop response footer (for automation):

- `LOOP_STATUS: CONTINUE | COMPLETE | BLOCKED`
- `NEXT_TASK: <exact next unchecked task or none>`
- `LAST_COMMIT: <hash or none>`
- `PUSH_STATUS: <pushed / not pushed>`
- `BLOCKER: <none or exact blocker>`

## Exit Criteria

- [ ] Anchor gate passes for required metrics under calibration seed tier.
- [ ] No critical invariant regressions.
- [ ] No directionality regressions on touched domains.
- [ ] All tuned rows keep evidence/assumption traceability in registry.
- [ ] Phase report written with final misses (if any) and next-step recommendation.

## Anchor Pass Policy (Phase 2)

Use calibration tier baseline from scorecard seed policy:

- Scale: `N_HOUSEHOLDS=20000`, `N_FIRMS=920`
- Seeds: `[42, 123, 456, 789, 101112]`

Anchor pass rule for this phase:

1. Critical anchor metrics (`P0`) must pass in at least 80% of seeds.
2. Non-critical anchor metrics (`P1/P2`) must pass in at least 60% of seeds.
3. No hard-fail condition from seed policy may trigger.

## Work Phases

## Phase 2A: Anchor Gate Harness

- [x] Create executable evaluator script:
  - `scripts/realism_scorecard/evaluate_anchor_gate.jl`
- [x] Load `anchor_metrics.yaml` and evaluate each metric against simulation outputs per seed.
- [x] Support metric transforms used by anchor contract (`affine`, ratio, annual mean, inflation transform).
- [x] Emit machine-readable outputs:
  - `docs/realism_scorecard/artifacts/anchor_gate/anchor_gate_results.json`
  - `docs/realism_scorecard/artifacts/anchor_gate/anchor_gate_results.csv`
  - `docs/realism_scorecard/artifacts/anchor_gate/anchor_gate_summary.md`
- [x] Add strict mode (`--strict`) that fails on unsupported metric mapping or missing data.

Acceptance:

- [x] Script runs deterministically for fixed seed set and returns per-seed/per-metric PASS/FAIL.

## Phase 2B: Baseline Anchor Gap Report

- [x] Run anchor gate without tuning changes.
- [x] Produce domain gap report:
  - labor
  - prices/output
  - fiscal
  - credit
  - housing
  - firm structure/churn proxies
- [x] Rank misses by severity and deviation magnitude.
- [x] Mark each miss as:
  - parameter-tunable
  - rule-tunable
  - potential structure gap

Artifacts:

- [x] `docs/realism_scorecard/ANCHOR_GAP_REPORT.md`

Acceptance:

- [x] Every failing anchor metric has owner + proposed remediation path.

## Phase 2C: Calibration Loop (Bounded)

Iteration loop (repeat):

1. Select one domain batch (highest impact first).
2. Apply minimal logical change set (smallest plausible move).
3. Update registry metadata links/assumption notes if behavioral meaning changed.
4. Run validation gates.
5. Record outcomes and decide continue/escalate.

Domain order:

1. Labor (U3/U6-like/participation/wage level)
2. Fiscal (debt/GDP)
3. Housing (ownership/price-to-income)
4. Credit (bank loan stock)
5. Firm stock proxy
6. Prices/output anchors

Progress:

- [x] Labor domain loop #1 completed (2026-02-21): bounded labor rule/parameter tuning + full validation rerun.
- [x] Fiscal domain loop #1 completed (2026-02-22): bounded transfer-program intensity tuning + full validation rerun; debt/GDP mean improved while labor-loop gains were preserved.
- [x] Housing domain loop #1 completed (2026-02-22): bounded housing price-drift tuning (`housing_market.base_appreciation: 0.05 -> 0.0495`) + full validation rerun; homeownership pass fraction improved (`2/5 -> 4/5`) while price-to-income pass fraction stayed at threshold (`4/5`).
- [x] Credit domain loop #1 completed (2026-02-22): executed bounded credit parameter/rule sweeps for `anchor.credit.bank_loans_stock`; no non-regressive retained setting found, so baseline was restored and artifacts refreshed to preserve prior housing gains.

Acceptance:

- [ ] At least one full loop completed per failing domain.

## Phase 2D: Regression and Consistency Guards

Required checks each tuning cycle:

- [x] `julia --project=. scripts/realism_scorecard/fetch_historical_series.jl --strict`
- [x] `julia --project=. scripts/realism_scorecard/build_scorecard_snapshot.jl --strict`
- [x] `julia --project=. scripts/realism_scorecard/evaluate_anchor_gate.jl --strict`
- [x] `julia --project=. test/test_registry_sync.jl`
- [x] `julia --project=. test/test_registry_schema.jl`
- [x] `julia --project=. test/test_registry_invariants.jl`
- [x] `julia --project=. test/test_registry_directionality.jl`
- [x] `julia --project=. test/test_runtime_parameters.jl`
- [x] `julia --project=. test/test_baseline_regression.jl`
- [x] `CHECK=1 julia --project=. scripts/generate_parameter_reference.jl`
- [x] `CHECK=1 julia --project=. scripts/registry/generate_registry_docs.jl`
- [x] `scripts/ci/check_generated_docs.sh`

Acceptance:

- [x] No new regressions introduced by anchor tuning cycle.

## Phase 2E: Decision Gate (Tune vs Structure Gap)

Escalate to structure-gap candidate when any condition persists after bounded tuning attempts:

- [ ] Critical anchor metric fails unless implausible parameter values are used.
- [ ] Directionality expectations are repeatedly violated by required adjustments.
- [ ] Invariant-safe runs still cannot match anchor bands.

Artifacts:

- [ ] `docs/realism_scorecard/ANCHOR_PHASE_DECISION.md`

Acceptance:

- [ ] Decision documented: proceed to Phase 3 path calibration or handoff to Phase 5 structure-gap diagnosis.

## Operating Constraints

- [ ] Do not brute-force anchors by broadening bands.
- [ ] Do not tune to a single seed.
- [ ] Do not break invariants/directionality for anchor wins.
- [ ] Keep every realism-impacting change linked to evidence or explicit assumption note.

## Git and Reporting Discipline

- [ ] Commit after each logical domain tuning batch.
- [ ] Push at least every 2-3 commits.
- [ ] Keep commits scoped to realism/registry/scorecard artifacts.
- [ ] Append session log after each work session with exact command results.

## Definition of Done (Phase 2)

Phase 2 is done when:

- [ ] Anchor gate pass policy is satisfied at calibration seed tier.
- [ ] Registry/invariant/directionality checks are green.
- [ ] Anchor gap report and decision memo are complete.
- [ ] Remaining misses (if any) are explicitly marked with next-phase owner.

## Session Log

### 2026-02-21

- Created Phase 2 execution plan.
- Next task: Phase 2A anchor gate harness implementation.

### 2026-02-21 (Session 2)

- Date: 2026-02-21
- Scope: Phase 2A anchor gate harness implementation and validation.
- Tasks completed:
  - Implemented `scripts/realism_scorecard/evaluate_anchor_gate.jl`.
  - Wired calibration-tier seed policy loading (`seed_batch_policy.yaml`) and anchor contract loading (`anchor_metrics.yaml`).
  - Added deterministic per-seed simulation evaluation at calibration scale.
  - Added strict mode (`--strict`) checks for unsupported mapping / missing data.
  - Added hard-fail condition evaluation (`labor_state_impossible`, `participation_state_impossible`, `debt_explosion`).
  - Emitted required artifacts under `docs/realism_scorecard/artifacts/anchor_gate/`.
  - Ran full required validation command set.
- Files changed:
  - `scripts/realism_scorecard/evaluate_anchor_gate.jl`
  - `docs/realism_scorecard/artifacts/anchor_gate/anchor_gate_results.json`
  - `docs/realism_scorecard/artifacts/anchor_gate/anchor_gate_results.csv`
  - `docs/realism_scorecard/artifacts/anchor_gate/anchor_gate_summary.md`
  - `docs/ANCHOR_CALIBRATION_PASS_PLAN.md`
- Commands run:
  - `julia --project=. scripts/realism_scorecard/fetch_historical_series.jl --strict`
  - `julia --project=. scripts/realism_scorecard/build_scorecard_snapshot.jl --strict`
  - `julia --project=. scripts/realism_scorecard/evaluate_anchor_gate.jl --strict`
  - `julia --project=. test/test_registry_sync.jl`
  - `julia --project=. test/test_registry_schema.jl`
  - `julia --project=. test/test_registry_invariants.jl`
  - `julia --project=. test/test_registry_directionality.jl`
  - `julia --project=. test/test_runtime_parameters.jl`
  - `julia --project=. test/test_baseline_regression.jl`
  - `CHECK=1 julia --project=. scripts/generate_parameter_reference.jl`
  - `CHECK=1 julia --project=. scripts/registry/generate_registry_docs.jl`
  - `scripts/ci/check_generated_docs.sh`
- Exact results:
  - `fetch_historical_series --strict`: PASS (`16 result(s), 0 failure(s)`).
  - `build_scorecard_snapshot --strict`: PASS (`12 anchor metrics, 21 path metrics`).
  - `evaluate_anchor_gate --strict`: PASS (execution + strict checks) with gate verdict `FAIL` and `0` strict errors; outputs written.
  - `test_registry_sync.jl`: PASS (`13/13`).
  - `test_registry_schema.jl`: PASS (`20/20`).
  - `test_registry_invariants.jl`: PASS (`21/21`).
  - `test_registry_directionality.jl`: PASS (`89/89`).
  - `test_runtime_parameters.jl`: PASS (`18/18`).
  - `test_baseline_regression.jl`: PASS (`19/19`).
  - `generate_parameter_reference.jl` (`CHECK=1`): PASS (`Parameter reference is up to date.`).
  - `generate_registry_docs.jl` (`CHECK=1`): PASS (`Registry generated docs are up to date.`).
  - `check_generated_docs.sh`: PASS (`Generated docs are up to date`).
- Blockers:
  - None for Phase 2A harness completion.
- Next task:
  - Phase 2B baseline anchor gap report (`docs/realism_scorecard/ANCHOR_GAP_REPORT.md`) with ranked domain misses and remediation tags.

### 2026-02-21 (Session 3)

- Date: 2026-02-21
- Scope: Phase 2B baseline anchor gap analysis, reporting, and full validation rerun.
- Tasks completed:
  - Re-ran baseline anchor gate at calibration tier with no tuning edits.
  - Generated baseline anchor-gap diagnosis report with domain sections (labor, prices/output, fiscal, credit, housing, firm structure/churn proxies).
  - Ranked failing metrics by severity + normalized deviation magnitude.
  - Classified each miss as parameter-tunable, rule-tunable, or potential structure gap.
  - Assigned owner + remediation path for every failing anchor metric.
  - Updated Phase 2B checklist and acceptance state.
  - Re-ran the full required 12-command validation set.
- Files changed:
  - `docs/realism_scorecard/ANCHOR_GAP_REPORT.md`
  - `docs/realism_scorecard/artifacts/anchor_gate/anchor_gate_results.json`
  - `docs/realism_scorecard/artifacts/anchor_gate/anchor_gate_summary.md`
  - `docs/ANCHOR_CALIBRATION_PASS_PLAN.md`
- Commands run:
  - `julia --project=. scripts/realism_scorecard/fetch_historical_series.jl --strict`
  - `julia --project=. scripts/realism_scorecard/build_scorecard_snapshot.jl --strict`
  - `julia --project=. scripts/realism_scorecard/evaluate_anchor_gate.jl --strict`
  - `julia --project=. test/test_registry_sync.jl`
  - `julia --project=. test/test_registry_schema.jl`
  - `julia --project=. test/test_registry_invariants.jl`
  - `julia --project=. test/test_registry_directionality.jl`
  - `julia --project=. test/test_runtime_parameters.jl`
  - `julia --project=. test/test_baseline_regression.jl`
  - `CHECK=1 julia --project=. scripts/generate_parameter_reference.jl`
  - `CHECK=1 julia --project=. scripts/registry/generate_registry_docs.jl`
  - `scripts/ci/check_generated_docs.sh`
- Exact results:
  - `fetch_historical_series --strict`: PASS (`16 result(s), 0 failure(s)`).
  - `build_scorecard_snapshot --strict`: PASS (`12 anchor metrics, 21 path metrics`).
  - `evaluate_anchor_gate --strict`: PASS (execution + strict checks) with gate verdict `FAIL`; outputs written.
  - `test_registry_sync.jl`: PASS (`13/13`).
  - `test_registry_schema.jl`: PASS (`20/20`).
  - `test_registry_invariants.jl`: PASS (`21/21`).
  - `test_registry_directionality.jl`: PASS (`89/89`).
  - `test_runtime_parameters.jl`: PASS (`18/18`).
  - `test_baseline_regression.jl`: PASS (`19/19`).
  - `generate_parameter_reference.jl` (`CHECK=1`): PASS (`Parameter reference is up to date.`).
  - `generate_registry_docs.jl` (`CHECK=1`): PASS (`Registry generated docs are up to date.`).
  - `check_generated_docs.sh`: PASS (`Generated docs are up to date`).
- Blockers:
  - None.
- Next task:
  - Start Phase 2C bounded calibration loop (labor domain first per plan order).

### 2026-02-21 (Session 4)

- Date: 2026-02-21
- Scope: Phase 2C labor domain loop #1 (bounded tuning), validation rerun, and artifact refresh.
- Tasks completed:
  - Applied bounded labor rule tuning in private-sector hiring mechanics (`process_hiring!`) and restored long-run stability constraints.
  - Added bounded labor-force transition overrides in baseline YAML (`config/parameters.yaml`) for caregiver flow rates.
  - Re-ran anchor gate at calibration tier and refreshed anchor artifacts.
  - Completed full required 12-command validation set after tuning.
  - Confirmed labor-domain directional movement vs Phase 2B baseline (still FAIL, but improved means):
    - `anchor.labor.unemployment_u3`: `14.854 -> 13.696`
    - `anchor.labor.participation`: `56.723 -> 58.157`
    - `anchor.labor.unemployment_u6_like`: `50.856 -> 49.687`
    - `anchor.labor.nominal_hourly_wage`: `13.143 -> 12.816`
- Files changed:
  - `src/econsim/markets/labor_market.jl`
  - `config/parameters.yaml`
  - `docs/realism_scorecard/artifacts/anchor_gate/anchor_gate_results.json`
  - `docs/realism_scorecard/artifacts/anchor_gate/anchor_gate_results.csv`
  - `docs/realism_scorecard/artifacts/anchor_gate/anchor_gate_summary.md`
  - `docs/ANCHOR_CALIBRATION_PASS_PLAN.md`
- Commands run:
  - `julia --project=. scripts/realism_scorecard/fetch_historical_series.jl --strict`
  - `julia --project=. scripts/realism_scorecard/build_scorecard_snapshot.jl --strict`
  - `julia --project=. scripts/realism_scorecard/evaluate_anchor_gate.jl --strict`
  - `julia --project=. test/test_registry_sync.jl`
  - `julia --project=. test/test_registry_schema.jl`
  - `julia --project=. test/test_registry_invariants.jl`
  - `julia --project=. test/test_registry_directionality.jl`
  - `julia --project=. test/test_runtime_parameters.jl`
  - `julia --project=. test/test_baseline_regression.jl`
  - `CHECK=1 julia --project=. scripts/generate_parameter_reference.jl`
  - `CHECK=1 julia --project=. scripts/registry/generate_registry_docs.jl`
  - `scripts/ci/check_generated_docs.sh`
- Exact results:
  - `fetch_historical_series --strict`: PASS (`16 result(s), 0 failure(s)`).
  - `build_scorecard_snapshot --strict`: PASS (`12 anchor metrics, 21 path metrics`).
  - `evaluate_anchor_gate --strict`: PASS (execution + strict checks) with gate verdict `FAIL`; outputs written.
  - `test_registry_sync.jl`: PASS (`13/13`).
  - `test_registry_schema.jl`: PASS (`20/20`).
  - `test_registry_invariants.jl`: PASS (`21/21`).
  - `test_registry_directionality.jl`: PASS (`89/89`).
  - `test_runtime_parameters.jl`: PASS (`18/18`).
  - `test_baseline_regression.jl`: PASS (`19/19`).
  - `generate_parameter_reference.jl` (`CHECK=1`): PASS (`Parameter reference is up to date.`).
  - `generate_registry_docs.jl` (`CHECK=1`): PASS (`Registry generated docs are up to date.`).
  - `check_generated_docs.sh`: PASS (`Generated docs are up to date`).
- Blockers:
  - None (labor loop completed and stable), but anchor gate remains FAIL across domains.
- Next task:
  - Phase 2C fiscal domain loop (debt/GDP) while preserving labor improvements and regression stability.

### 2026-02-22 (Session 5)

- Date: 2026-02-22
- Scope: Phase 2C fiscal domain loop #1 (debt/GDP), artifact refresh, and full validation rerun.
- Tasks completed:
  - Diagnosed fiscal anchor dynamics from current labor-loop baseline and confirmed debt/GDP remained the largest critical fiscal miss.
  - Tested bounded fiscal calibration candidates and retained the stable fiscal-tuning set that preserved labor behavior.
  - Added moderate transfer-program intensity overrides in baseline YAML (`transfer` group) to reduce persistent fiscal deficits without destabilizing labor-loop improvements.
  - Re-ran anchor gate at calibration tier and refreshed anchor artifacts.
  - Re-ran the full required 12-command validation set.
  - Confirmed fiscal and labor movement vs prior labor-loop baseline:
    - `anchor.fiscal.debt_to_gdp`: `1.368 -> 1.017` (improved, still above band `0.40..0.52`)
    - `anchor.labor.unemployment_u3`: `13.696 -> 11.426` (improved)
    - `anchor.labor.participation`: `58.157 -> 58.566` (slight improvement)
    - `anchor.labor.unemployment_u6_like`: `49.687 -> 47.908` (improved, still high)
    - `anchor.labor.nominal_hourly_wage`: `12.816 -> 12.067` (improved, still above band)
  - Reduced fiscal hard-fail pressure:
    - `debt_explosion` hard-fail seeds: `5/5 -> 3/5`.
- Files changed:
  - `config/parameters.yaml`
  - `docs/realism_scorecard/artifacts/anchor_gate/anchor_gate_results.json`
  - `docs/realism_scorecard/artifacts/anchor_gate/anchor_gate_results.csv`
  - `docs/realism_scorecard/artifacts/anchor_gate/anchor_gate_summary.md`
  - `docs/ANCHOR_CALIBRATION_PASS_PLAN.md`
- Commands run:
  - `julia --project=. scripts/realism_scorecard/fetch_historical_series.jl --strict`
  - `julia --project=. scripts/realism_scorecard/build_scorecard_snapshot.jl --strict`
  - `julia --project=. scripts/realism_scorecard/evaluate_anchor_gate.jl --strict`
  - `julia --project=. test/test_registry_sync.jl`
  - `julia --project=. test/test_registry_schema.jl`
  - `julia --project=. test/test_registry_invariants.jl`
  - `julia --project=. test/test_registry_directionality.jl`
  - `julia --project=. test/test_runtime_parameters.jl`
  - `julia --project=. test/test_baseline_regression.jl`
  - `CHECK=1 julia --project=. scripts/generate_parameter_reference.jl`
  - `CHECK=1 julia --project=. scripts/registry/generate_registry_docs.jl`
  - `scripts/ci/check_generated_docs.sh`
- Exact results:
  - `fetch_historical_series --strict`: PASS (`16 result(s), 0 failure(s)`).
  - `build_scorecard_snapshot --strict`: PASS (`12 anchor metrics, 21 path metrics`).
  - `evaluate_anchor_gate --strict`: PASS (execution + strict checks) with gate verdict `FAIL`; outputs written.
  - `test_registry_sync.jl`: PASS (`13/13`).
  - `test_registry_schema.jl`: PASS (`20/20`).
  - `test_registry_invariants.jl`: PASS (`21/21`).
  - `test_registry_directionality.jl`: PASS (`89/89`).
  - `test_runtime_parameters.jl`: PASS (`18/18`).
  - `test_baseline_regression.jl`: PASS (`19/19`).
  - `generate_parameter_reference.jl` (`CHECK=1`): PASS (`Parameter reference is up to date.`).
  - `generate_registry_docs.jl` (`CHECK=1`): PASS (`Registry generated docs are up to date.`).
  - `check_generated_docs.sh`: PASS (`Generated docs are up to date`).
- Blockers:
  - None for fiscal loop #1 completion. Anchor gate remains overall `FAIL` due unresolved multi-domain misses (including debt/GDP still above band in 5/5 seeds).
- Next task:
  - Start Phase 2C housing domain loop #1 (`anchor.housing.homeownership_rate`, `anchor.housing.price_to_income_proxy`) while preserving labor and fiscal-loop improvements.

### 2026-02-22 (Session 6)

- Date: 2026-02-22
- Scope: Phase 2C housing domain loop #1 (homeownership + price-to-income), bounded tuning, anchor artifact refresh, and full validation rerun.
- Tasks completed:
  - Ran bounded housing calibration sweeps and rejected candidate settings that failed directionality checks or introduced larger cross-domain drift.
  - Applied final housing-loop tuning in baseline YAML: `housing_market.base_appreciation: 0.0495` (from preset value `0.05`).
  - Re-ran anchor gate at calibration tier and refreshed `anchor_gate` artifacts.
  - Re-ran the full required 12-command validation set.
  - Confirmed housing movement vs fiscal-loop baseline (`d2bf0e9` artifacts):
    - `anchor.housing.homeownership_rate`: mean `64.284 -> 63.487`, pass fraction `2/5 -> 4/5`.
    - `anchor.housing.price_to_income_proxy`: mean `2.138 -> 2.146`, pass fraction `4/5 -> 4/5`, max reduced `3.358 -> 2.444`.
  - Recorded labor/fiscal side-effects to carry into next domain loop:
    - `anchor.labor.unemployment_u3`: mean `11.426 -> 12.659`.
    - `anchor.fiscal.debt_to_gdp`: mean `1.017 -> 1.080`.
    - `debt_explosion` hard-fail seeds: `3/5 -> 5/5`.
- Files changed:
  - `config/parameters.yaml`
  - `docs/realism_scorecard/artifacts/anchor_gate/anchor_gate_results.json`
  - `docs/realism_scorecard/artifacts/anchor_gate/anchor_gate_results.csv`
  - `docs/realism_scorecard/artifacts/anchor_gate/anchor_gate_summary.md`
  - `docs/ANCHOR_CALIBRATION_PASS_PLAN.md`
- Commands run:
  - `julia --project=. scripts/realism_scorecard/fetch_historical_series.jl --strict`
  - `julia --project=. scripts/realism_scorecard/build_scorecard_snapshot.jl --strict`
  - `julia --project=. scripts/realism_scorecard/evaluate_anchor_gate.jl --strict`
  - `julia --project=. test/test_registry_sync.jl`
  - `julia --project=. test/test_registry_schema.jl`
  - `julia --project=. test/test_registry_invariants.jl`
  - `julia --project=. test/test_registry_directionality.jl`
  - `julia --project=. test/test_runtime_parameters.jl`
  - `julia --project=. test/test_baseline_regression.jl`
  - `CHECK=1 julia --project=. scripts/generate_parameter_reference.jl`
  - `CHECK=1 julia --project=. scripts/registry/generate_registry_docs.jl`
  - `scripts/ci/check_generated_docs.sh`
- Exact results:
  - `fetch_historical_series --strict`: PASS (`16 result(s), 0 failure(s)`).
  - `build_scorecard_snapshot --strict`: PASS (`12 anchor metrics, 21 path metrics`).
  - `evaluate_anchor_gate --strict`: PASS (execution + strict checks) with gate verdict `FAIL`; outputs written.
  - `test_registry_sync.jl`: PASS (`13/13`).
  - `test_registry_schema.jl`: PASS (`20/20`).
  - `test_registry_invariants.jl`: PASS (`21/21`).
  - `test_registry_directionality.jl`: PASS (`89/89`).
  - `test_runtime_parameters.jl`: PASS (`18/18`).
  - `test_baseline_regression.jl`: PASS (`19/19`).
  - `generate_parameter_reference.jl` (`CHECK=1`): PASS (`Parameter reference is up to date.`).
  - `generate_registry_docs.jl` (`CHECK=1`): PASS (`Registry generated docs are up to date.`).
  - `check_generated_docs.sh`: PASS (`Generated docs are up to date`).
- Blockers:
  - No validation blockers for the housing loop #1 change set.
  - Anchor gate remains overall `FAIL` with unresolved critical labor/fiscal misses and elevated fiscal hard-fail pressure.
- Next task:
  - Start Phase 2C credit domain loop #1 (`anchor.credit.bank_loans_stock`) while monitoring fiscal/labor side-effects from housing calibration.

### 2026-02-22 (Session 7)

- Date: 2026-02-22
- Scope: Phase 2C credit domain loop #1 (`anchor.credit.bank_loans_stock`) bounded tuning sweeps, guardrail evaluation, artifact refresh, and full validation rerun.
- Tasks completed:
  - Ran bounded credit-loop sweeps across credit spread, loan-capacity, debt amortization, and working-capital repayment rule candidates.
  - Evaluated each candidate against credit improvement and cross-domain guardrails (housing/labor/fiscal).
  - Found that aggressive credit-lift candidates improved bank-loan stock mean but created unacceptable housing pass-fraction regressions; lower-impact candidates either regressed credit or produced no meaningful gain.
  - Reverted exploratory code/config changes and retained the prior baseline configuration to preserve housing-loop improvements.
  - Refreshed anchor-gate artifacts from retained baseline state.
  - Re-ran the full required 12-command validation set.
- Files changed:
  - `docs/realism_scorecard/artifacts/anchor_gate/anchor_gate_results.json`
  - `docs/realism_scorecard/artifacts/anchor_gate/anchor_gate_summary.md`
  - `docs/ANCHOR_CALIBRATION_PASS_PLAN.md`
- Commands run:
  - Exploratory sweeps (credit loop diagnostics):
    - `julia --project=. scripts/realism_scorecard/evaluate_anchor_gate.jl --strict` (repeated across bounded candidate settings)
  - Final required validation sequence:
    - `julia --project=. scripts/realism_scorecard/fetch_historical_series.jl --strict`
    - `julia --project=. scripts/realism_scorecard/build_scorecard_snapshot.jl --strict`
    - `julia --project=. scripts/realism_scorecard/evaluate_anchor_gate.jl --strict`
    - `julia --project=. test/test_registry_sync.jl`
    - `julia --project=. test/test_registry_schema.jl`
    - `julia --project=. test/test_registry_invariants.jl`
    - `julia --project=. test/test_registry_directionality.jl`
    - `julia --project=. test/test_runtime_parameters.jl`
    - `julia --project=. test/test_baseline_regression.jl`
    - `CHECK=1 julia --project=. scripts/generate_parameter_reference.jl`
    - `CHECK=1 julia --project=. scripts/registry/generate_registry_docs.jl`
    - `scripts/ci/check_generated_docs.sh`
- Exact results:
  - `fetch_historical_series --strict`: PASS (`16 result(s), 0 failure(s)`).
  - `build_scorecard_snapshot --strict`: PASS (`12 anchor metrics, 21 path metrics`).
  - `evaluate_anchor_gate --strict`: PASS (execution + strict checks) with gate verdict `FAIL`; outputs written.
  - `test_registry_sync.jl`: PASS (`13/13`).
  - `test_registry_schema.jl`: PASS (`20/20`).
  - `test_registry_invariants.jl`: PASS (`21/21`).
  - `test_registry_directionality.jl`: PASS (`89/89`).
  - `test_runtime_parameters.jl`: PASS (`18/18`).
  - `test_baseline_regression.jl`: PASS (`19/19`).
  - `generate_parameter_reference.jl` (`CHECK=1`): PASS (`Parameter reference is up to date.`).
  - `generate_registry_docs.jl` (`CHECK=1`): PASS (`Registry generated docs are up to date.`).
  - `check_generated_docs.sh`: PASS (`Generated docs are up to date`).
  - Retained baseline anchor snapshot after credit loop:
    - `anchor.credit.bank_loans_stock`: mean `90.565`, pass fraction `0/5` (target band `430..600`).
    - `anchor.housing.homeownership_rate`: pass fraction `4/5`.
    - `anchor.housing.price_to_income_proxy`: pass fraction `4/5`.
- Blockers:
  - No invariant/schema/directionality blockers.
  - Credit anchor remains deeply under-band; bounded candidates with meaningful credit lift introduced housing-regression risk, indicating potential structure-gap pressure for Phase 2E.
- Next task:
  - Proceed to Phase 2C firm stock proxy loop #1 while carrying `anchor.credit.bank_loans_stock` as an unresolved potential structure-gap candidate for decision-gate escalation.

### Session Log Template

- Date:
- Scope:
- Tasks completed:
- Files changed:
- Commands run:
- Exact results:
- Blockers:
- Next task:
