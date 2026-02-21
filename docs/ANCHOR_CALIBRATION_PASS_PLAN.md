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

- [ ] Create executable evaluator script:
  - `scripts/realism_scorecard/evaluate_anchor_gate.jl`
- [ ] Load `anchor_metrics.yaml` and evaluate each metric against simulation outputs per seed.
- [ ] Support metric transforms used by anchor contract (`affine`, ratio, annual mean, inflation transform).
- [ ] Emit machine-readable outputs:
  - `docs/realism_scorecard/artifacts/anchor_gate/anchor_gate_results.json`
  - `docs/realism_scorecard/artifacts/anchor_gate/anchor_gate_results.csv`
  - `docs/realism_scorecard/artifacts/anchor_gate/anchor_gate_summary.md`
- [ ] Add strict mode (`--strict`) that fails on unsupported metric mapping or missing data.

Acceptance:

- [ ] Script runs deterministically for fixed seed set and returns per-seed/per-metric PASS/FAIL.

## Phase 2B: Baseline Anchor Gap Report

- [ ] Run anchor gate without tuning changes.
- [ ] Produce domain gap report:
  - labor
  - prices/output
  - fiscal
  - credit
  - housing
  - firm structure/churn proxies
- [ ] Rank misses by severity and deviation magnitude.
- [ ] Mark each miss as:
  - parameter-tunable
  - rule-tunable
  - potential structure gap

Artifacts:

- [ ] `docs/realism_scorecard/ANCHOR_GAP_REPORT.md`

Acceptance:

- [ ] Every failing anchor metric has owner + proposed remediation path.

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

Acceptance:

- [ ] At least one full loop completed per failing domain.

## Phase 2D: Regression and Consistency Guards

Required checks each tuning cycle:

- [ ] `julia --project=. scripts/realism_scorecard/fetch_historical_series.jl --strict`
- [ ] `julia --project=. scripts/realism_scorecard/build_scorecard_snapshot.jl --strict`
- [ ] `julia --project=. scripts/realism_scorecard/evaluate_anchor_gate.jl --strict`
- [ ] `julia --project=. test/test_registry_sync.jl`
- [ ] `julia --project=. test/test_registry_schema.jl`
- [ ] `julia --project=. test/test_registry_invariants.jl`
- [ ] `julia --project=. test/test_registry_directionality.jl`
- [ ] `julia --project=. test/test_runtime_parameters.jl`
- [ ] `julia --project=. test/test_baseline_regression.jl`
- [ ] `CHECK=1 julia --project=. scripts/generate_parameter_reference.jl`
- [ ] `CHECK=1 julia --project=. scripts/registry/generate_registry_docs.jl`
- [ ] `scripts/ci/check_generated_docs.sh`

Acceptance:

- [ ] No new regressions introduced by anchor tuning cycle.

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

### Session Log Template

- Date:
- Scope:
- Tasks completed:
- Files changed:
- Commands run:
- Exact results:
- Blockers:
- Next task:
