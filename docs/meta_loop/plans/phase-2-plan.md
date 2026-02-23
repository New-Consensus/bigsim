# Phase 2: Stock-Flow Reconciliation Backbone — Implementation Plan

## Current State Analysis

Current code has many local consistency fixes but no single authoritative stock-flow backbone. Core flow mutations occur directly in `step_phases.jl` (households, firms, government, commercial bank, banking sector sync, Fed/backstop), while `metrics.jl` mostly records endpoint snapshots. Existing tests in `test/test_registry_invariants.jl` cover useful slices, but they do not provide full step-level closure tracing.

The intermittent `government_channel_reconciliation` issue appears credible: government flow channels (`gf.*`) are finalized in Phase 9a, but `govt.spending` can be further mutated in later phases (UI fund backstop, stimulus disbursements, PPP, checks). That makes `sum(gf channels)` and final `govt.spending` semantically divergent in some runs.

## Approach

Build a minimal reconciliation backbone that is explicit, testable, and scoped to Phase 2:

1. Add a step-level reconciliation structure for fiscal/credit/housing channels with source/sink totals and residuals.
2. Wire it into simulation flow at stable points (post-Phase 9a and end-of-step) to isolate where drift enters.
3. Fix government-channel accounting semantics so invariants compare like-for-like values.
4. Extend invariant tests with deterministic cases that exercise late-phase fiscal mutations and verify closure.

Why this approach:
- It targets real drift diagnosis instead of tuning thresholds.
- It creates reusable accounting infrastructure for later hard-invariant phases.
- It keeps Phase 2 bounded to reconciliation plumbing rather than broad macro retuning.

## Steps

1. Define reconciliation data model and collection points.
Expected outcome: a new internal struct or tuple surface capturing, per step, at least:
- govt channel allocations,
- late-phase govt additions,
- total govt spending used for debt recurrence,
- credit stock deltas and sync totals,
- housing mortgage stock deltas and sync totals,
- computed residuals.

2. Instrument `step_phases.jl` for fiscal channel decomposition.
Expected outcome: explicit tracking of:
- Phase 9a channel spending base,
- Phase 15 supplemental spending components,
- final spending identity used for `govt.deficit`/`govt.debt`.

3. Fix government channel reconciliation contract.
Expected outcome: either:
- extend `GovtSpendingFlow`/metrics to include supplemental channels, or
- redefine invariant to compare `core_channel_spending` to `core_government_spending` and separately assert supplemental decomposition.
The key is eliminating semantic mismatch and intermittent false/real failures.

4. Add/extend metrics export for reconciliation visibility.
Expected outcome: `StepMetrics` (or companion artifact path) carries enough fields to debug stock-flow closure without reading raw state mutation paths.

5. Strengthen tests in `test/test_registry_invariants.jl`.
Expected outcome:
- deterministic fiscal reconciliation test that includes late-phase additions,
- tighter tolerance where appropriate after semantic fix,
- no intermittent behavior on repeated runs.

6. Validate with required command set + anchor gate.
Expected outcome:
- invariant suite stable,
- anchor gate baseline and post-change deltas documented,
- no new hard-invariant regressions.

## Risk Assessment

- Risk: Over-coupling reconciliation code to current phase ordering.
Mitigation: record both phase-local and final totals; document semantic boundaries.

- Risk: Breaking existing dashboards/artifacts that expect current `government_spending` semantics.
Mitigation: preserve existing fields and add explicit companion fields rather than destructive rename.

- Risk: Hidden double-counting in debt service or bank sync exposed by instrumentation.
Mitigation: isolate each channel with before/after snapshots and incremental residual checks.

## Validation Criteria

- Core invariant checks:
1. `julia --project=. test/test_registry_invariants.jl`
2. Re-run registry invariants multiple times (at least 3) to confirm no intermittent fiscal drift.

- Required AGENTS validation set after code changes:
1. `julia --project=. scripts/scenarios/test_phase1_quick.jl`
2. `julia --project=. test/test_runtime_parameters.jl`
3. `julia --project=. test/test_baseline_regression.jl`
4. `CHECK=1 julia --project=. scripts/generate_parameter_reference.jl`

- Anchor gate validation:
1. `julia --project=. scripts/realism_scorecard/fetch_historical_series.jl --strict`
2. `julia --project=. scripts/realism_scorecard/build_scorecard_snapshot.jl --strict`
3. `julia --project=. scripts/realism_scorecard/evaluate_anchor_gate.jl --strict`

- Phase-2 acceptance for this backbone:
- Government channel reconciliation is semantically correct and stable across repeated runs.
- Step-level reconciliation residuals are explicitly produced and bounded/explained.
- No regressions in existing hard-invariant contract execution.

## Estimated Iterations

4 to 6 inner iterations.
- Iteration 1: instrumentation + semantic model.
- Iteration 2: fiscal reconciliation fix.
- Iteration 3: tests hardening and intermittent reproduction closure.
- Iteration 4+: cleanup, artifact polish, full validation.
