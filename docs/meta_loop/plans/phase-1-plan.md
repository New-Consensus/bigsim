# Phase 1: Hard-Invariant Contract Unification — Implementation Plan

## Current State Analysis

Baseline evidence from this iteration:
- Registry invariant suite: `23/23` pass (`julia --project=. test/test_registry_invariants.jl`).
- Anchor gate strict evaluation: `FAIL` with `5/5` hard-fail seeds and hard-fail IDs `labor_state_impossible`, `participation_state_impossible`, `debt_explosion` (`julia --project=. scripts/realism_scorecard/evaluate_anchor_gate.jl --strict`).

Root cause of ambiguity:
- Hard-fail rules are defined and executed only inside the anchor gate pipeline (`seed_batch_policy.yaml` + local functions in `evaluate_anchor_gate.jl`).
- Registry invariants are defined and executed in a different system (`invariants.yaml` + `test/test_registry_invariants.jl`).
- No single authoritative hard-invariant contract ID set, no shared evaluator, and no unified artifact field spanning anchor and path-related outputs.

## Approach

Use the registry invariant system as canonical identity/governance surface, and create one shared executable evaluator for hard invariants that all scorecard/gate pipelines call.

Why this approach:
- Registry already provides immutable IDs, metadata, ownership, and cross-links.
- A shared evaluator eliminates duplicate threshold logic and drift between scripts.
- Anchor artifacts can preserve backward compatibility while adding a new contract-first payload keyed by registry invariant IDs.
- Path-side artifacts can start carrying invariant status now (via snapshot artifacts) even before a dedicated path-gate evaluator exists.

## Steps

1. Define canonical hard-invariant IDs in registry data.
Expected outcome: `invariants.yaml` explicitly contains P0 hard invariants corresponding to current hard-fail conditions.

2. Implement shared hard-invariant evaluator module.
Expected outcome: one reusable entrypoint that evaluates supported hard invariants on simulation rows and returns deterministic pass/fail plus evidence metadata.

3. Wire anchor gate to shared evaluator.
Expected outcome: `evaluate_anchor_gate.jl` no longer owns hard-fail predicate logic; it consumes shared evaluator outputs and records hard-invariant status by invariant ID in JSON/CSV/MD artifacts.

4. Record hard-invariant status in path-related artifact surface.
Expected outcome: `build_scorecard_snapshot.jl` writes a `hard_invariants` section in snapshot output (status metadata + contract IDs) so every produced anchor/path artifact includes explicit hard-invariant state surface.

5. Add/extend tests for contract alignment.
Expected outcome:
- Seed policy hard-fail entries resolve to registry hard-invariant IDs.
- Shared evaluator handles all configured hard invariants.
- Existing registry invariant suite remains green.

6. Run required validation and capture before/after gate status.
Expected outcome:
- No schema/regression break in registry or scorecard scripts.
- Baseline vs post-change anchor gate results captured and comparable.

## Risk Assessment

- Backward compatibility risk: downstream tooling may rely on current `hard_fail_ids` semantics.
  - Mitigation: keep legacy fields while adding canonical `hard_invariant_*` fields.
- Contract drift risk: seed policy may continue using non-registry IDs.
  - Mitigation: enforce ID mapping checks in tests.
- Runtime cost risk: additional invariant evaluation overhead during seed batches.
  - Mitigation: evaluate on already-materialized monthly rows; avoid extra simulation passes.
- Scope creep risk: trying to implement full new conservation math in Phase 1.
  - Mitigation: unify and operationalize existing hard invariants first; defer new invariant math to Phase 2.

## Validation Criteria

- Registry and schema checks:
  - `julia --project=. scripts/registry/validate_registries.jl --strict-data`
  - `julia --project=. test/test_registry_schema.jl`

- Invariant/gate checks:
  - `julia --project=. test/test_registry_invariants.jl`
  - `julia --project=. scripts/realism_scorecard/evaluate_anchor_gate.jl --strict`

- Required repo validation set (AGENTS.md):
  - `julia --project=. scripts/scenarios/test_phase1_quick.jl`
  - `julia --project=. test/test_runtime_parameters.jl`
  - `julia --project=. test/test_baseline_regression.jl`
  - `CHECK=1 julia --project=. scripts/generate_parameter_reference.jl`

- Artifact contract checks:
  - Anchor artifact includes hard-invariant contract section keyed by registry invariant IDs.
  - Path-related scorecard snapshot artifact includes hard-invariant status section.

## Estimated Iterations

- Estimated inner-loop iterations: `3` to `5`.
  - Iteration 1: contract + shared evaluator + anchor integration.
  - Iteration 2: path-artifact integration + test hardening.
  - Iteration 3: cleanup, compatibility, and full validation.

