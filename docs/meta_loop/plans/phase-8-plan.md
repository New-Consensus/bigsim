# Phase 8: Data Pipeline and Proxy Hardening — Implementation Plan

## Current State Analysis

The scorecard pipeline is functional (fetch -> snapshot -> anchor gate), but mapping quality governance is mostly descriptive. Low-confidence proxy flags exist in YAML and docs, yet there is no executable artifact that ranks weak mappings using consistent criteria. This makes it hard to distinguish model error from measurement/proxy error when cross-seed behavior diverges (for example debt/GDP heterogeneity with seed 789).

## Approach

Build a deterministic proxy-quality audit layer that reads existing scorecard contracts and latest anchor artifacts, then emits ranked weakness reports (JSON + Markdown). Keep the first pass non-invasive: no threshold rewrites, no metric removals, no simulator mechanism changes. Add tests so the new quality surface is gateable.

Why this approach:

- It directly addresses Phase 8's goal (hardening data pipeline/proxy interpretability) without destabilizing simulation dynamics.
- It creates a concrete decision aid for future proxy replacement work.
- It preserves strict hard-invariant and anchor workflows while improving diagnosis quality.

## Steps

1. Close Phase 7.5 in plan/state and move active phase to 8
- Update `docs/LONG_TERM_PLAN.md` and `docs/meta_loop/state/current-state.json`.
- Expected outcome: Phase 7.5 closure and sequencing are explicit.

2. Implement proxy-quality audit script
- Add `scripts/realism_scorecard/audit_proxy_quality.jl`.
- Inputs: anchor/path metric YAML, source map, anchor gate artifact.
- Outputs: ranked weak-mapping report with reasons and remediation hints.
- Expected outcome: reproducible machine-readable weakness ranking.

3. Add tests for audit contract
- Add `test/test_proxy_quality_audit.jl` (smoke + key row expectations).
- Expected outcome: audit output structure and key weak metrics are regression-protected.

4. Wire documentation to the new artifact
- Update realism scorecard docs to include the new command and artifact path.
- Expected outcome: phase users can run and consume the audit consistently.

5. Run validation suite and retain
- Run required commands and strict anchor gate; capture results in notes.
- Expected outcome: Phase 8 hardening lands without hard-invariant regressions.

## Risk Assessment

- Risk: scoring heuristic overstates/understates specific proxy weaknesses.
- Mitigation: keep scoring explicit and reason-tagged; avoid hidden weights.

- Risk: report depends on missing anchor artifact.
- Mitigation: degrade gracefully when anchor artifact is unavailable; still produce proxy-only ranking.

- Risk: documentation drift between scripts and policy docs.
- Mitigation: include command/output locations in docs and enforce via tests.

## Validation Criteria

1. `julia --project=. test/test_proxy_quality_audit.jl` passes.
2. `julia --project=. scripts/realism_scorecard/audit_proxy_quality.jl` produces JSON + Markdown artifacts.
3. Required command set executes:
- `julia --project=. scripts/scenarios/test_phase1_quick.jl`
- `julia --project=. test/test_runtime_parameters.jl`
- `julia --project=. test/test_baseline_regression.jl`
- `CHECK=1 julia --project=. scripts/generate_parameter_reference.jl`
4. Strict anchor gate rerun keeps hard-fail seeds at `0/5`.

## Estimated Iterations

- 2-4 inner iterations:
1. script + tests
2. docs + closeout metadata
3. full validation and retention notes

## Iteration 2 Addendum (2026-02-24)

Executed scope expansion per Taskmaster directive:

1. Investigate seed-789 bifurcation (proxy artifact vs model instability).
2. Harden top-3 weak mappings (U6 reconstruction, housing direct ratio, establishment BDS alignment).
3. Add freshness + coverage enforcement to fetch/snapshot pipeline with strict-mode failures.

Remaining for Phase 8 closeout:

- Regenerate any dependent human-readable source catalog docs if required by docs freshness checks.
- Package final phase summary and commit retained slice.
