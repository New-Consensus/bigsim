# Historical Realism Long-Term Plan

Status: Draft  
Owner: Core simulator team  
Last updated: 2026-02-21

## Mission

Make the simulator reliably produce:

1. A plausible **1986 starting state** (anchor realism).
2. Plausible **40-year macro/sector trajectories** (path realism).
3. Plausible **crash behavior** in shape/frequency/severity bands, without forcing exact historical dates.

The model should fit historical ranges through realistic assumptions, not through brittle parameter tricks.

## Why This Plan Exists

The registry program is now structurally complete. The next step is empirical realism:

1. Confirm each high-impact assumption is plausible.
2. Confirm resulting behavior resembles the US economy over the last ~40 years.
3. Detect where calibration is insufficient and additional model structure is required.

## What Already Exists (Foundation)

The following capabilities are already in place:

1. **Integrity checks**
   - Schema validation, cross-registry link validation, and runtime path/function existence checks.
   - Prevents broken references and silent registry drift.

2. **Invariants**
   - Executable accounting/consistency constraints with severity levels.
   - Prevents invalid internal states even when outcomes look plausible.

3. **Directionality harness**
   - Sensitivity checks that test whether parameter perturbations move outputs in expected directions.
   - Prevents sign errors and mechanism inversions.

4. **Promotion gate**
   - Composite pass/fail gate combining baseline checks + registry checks + invariants + directionality + docs freshness.
   - Prevents unverified baseline promotions.

5. **Initial evidence mapping for high-impact areas**
   - Core fiscal/labor/credit/housing/firm rows are linked to evidence records or explicit assumptions.
   - Provides traceability for key realism decisions.

## Current Gap

We have strong structural governance, but we do not yet have a complete historical calibration contract that tightly binds:

1. 1986 anchor levels.
2. 40-year path statistics.
3. Multi-seed acceptance criteria for realism.

## Program Strategy

Use a two-stage realism strategy:

1. **Calibrate within plausible structure first.**
2. **If realism still fails, treat this as a structure gap** and add entities/flows/rules.

Do not brute-force outputs with unrealistic parameter values.

## Phased Roadmap

## Phase 1: Historical Scorecard Contract

Goal: Define the measurable realism contract.

Deliverables:

1. 1986 anchor targets + acceptable bands.
2. 40-year path targets + acceptable bands.
3. Seed-batch acceptance policy (for example, pass fraction thresholds instead of all-seed pass).
4. Metric definitions and data source mapping.

Exit criteria:

1. Contract is versioned in docs.
2. All tracked metrics have explicit formulas, data source IDs, and pass bands.

## Phase 2: Anchor Calibration Pass (1986)

Goal: Align initial state to realistic 1986 ranges.

Deliverables:

1. Anchor-specific calibration runs.
2. Gap report by domain: labor, prices, fiscal, credit, housing, firm composition.
3. Parameter/rule updates with evidence references.

Exit criteria:

1. 1986 anchor gate passes for required metrics at target seed set.

## Phase 3: Path Calibration Pass (1986–~2026 behavior)

Goal: Match stylized trajectory behavior over 40 years.

Deliverables:

1. Multi-seed path evaluation harness.
2. Path realism report (trend, volatility, regime transitions, crash statistics).
3. Recalibration updates with bounded, evidence-backed adjustments.

Exit criteria:

1. Path gate passes under batch policy.
2. No critical invariant/directionality regressions.

## Phase 4: Domain-by-Domain Registry Audit

Goal: Audit each high-impact registry object for realism quality.

Priority order:

1. Labor and wage formation.
2. Fiscal/transfers/tax channels.
3. Credit/debt/banking dynamics.
4. Housing/wealth distribution.
5. Firm entry/exit/inventory dynamics.

For each domain:

1. Verify parameter units/ranges/scaling class.
2. Verify rule intent and expected direction.
3. Verify entity-flow accounting completeness.
4. Verify invariant adequacy and evidence quality.

Exit criteria:

1. Domain audit checklist complete.
2. Unjustified assumptions reduced or explicitly marked.

## Phase 5: Structure Gap Diagnosis

Goal: Identify where realistic calibration cannot satisfy the scorecard.

Signals of a true structure gap:

1. Required fit only possible with implausible parameter values.
2. Directionality repeatedly conflicts with historical stylized facts.
3. Invariant-safe runs still miss key path features systematically.

Deliverables:

1. Ranked structure-gap backlog with expected impact and complexity.

## Phase 6: Structure Expansion (If Needed)

Goal: Add missing entities/flows/rules in controlled slices.

Process:

1. Implement one structure slice at a time.
2. Add/extend registry rows across all six registries.
3. Add invariants and directionality cases for new mechanisms.
4. Re-run anchor/path gates.

Exit criteria:

1. Added structure closes targeted realism gaps without destabilizing other domains.

## Phase 7: Hardening and Promotion Policy

Goal: Convert realism contract into durable release gates.

Deliverables:

1. Anchor gate and path gate integrated into promotion workflow.
2. Batch-based reliability thresholds codified in CI policy.
3. Freshness checks tied to scorecard and generated reports.

Exit criteria:

1. No baseline promotion without anchor/path gate pass.

## Phase 8: Ongoing Governance

Goal: Keep realism quality stable over time.

Practices:

1. Quarterly evidence refresh for high-impact rows.
2. Regular re-baselining reviews when methodology changes.
3. Change logs for realism-impacting updates.

## Operating Rules

1. Never tune to a single seed.
2. Never accept realism wins that break invariants or accounting coherence.
3. Never hide weak evidence; mark assumptions explicitly.
4. Prefer broad plausibility bands over false precision.
5. Treat crash timing as stochastic; evaluate crash distribution and severity envelopes.

## Core Artifacts to Maintain

1. Scorecard contract document.
2. Anchor and path validation reports.
3. Domain audit checklists.
4. Structure-gap backlog.
5. Promotion gate policy updates.

## Immediate Next Action

Start Phase 2 anchor calibration execution via:

1. `docs/ANCHOR_CALIBRATION_PASS_PLAN.md`
2. Anchor gate harness implementation (`scripts/realism_scorecard/evaluate_anchor_gate.jl`)
3. Baseline anchor gap report and bounded domain calibration loop.
