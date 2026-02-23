# Phase 4.5: Checkpoint Infrastructure Repair — Implementation Plan

## Current State Analysis
- Required command baseline is 2/4 passing.
- `test/test_baseline_regression.jl` fails on checkpoint deserialize (`EOFError`) for `data/checkpoints/anchor_1986_default_direct.jls`.
- `scripts/scenarios/test_phase1_quick.jl` fails with a Julia segfault while surfacing checkpoint-load failure on the same file path.
- Runtime parameter and docs-generation checks pass, so breakage is localized to checkpoint-start paths.
- Additional inspection shows other historical `.jls` artifacts are also potentially incompatible across Julia versions/struct layouts (e.g., `phase1_default.jls` type mismatch), reinforcing need for explicit checkpoint artifact refresh and guardrails.

## Approach
Use a two-part infrastructure fix:
1. **Artifact repair**: Regenerate the canonical direct checkpoint with the current toolchain so default checkpoint-start runs have a valid artifact.
2. **Reliability guardrail**: Add a lightweight checkpoint integrity test for the runtime default checkpoint path so future artifact drift is detected by tests before phase work proceeds.

Why this approach:
- It directly addresses the observed root cause (invalid default checkpoint artifact).
- It avoids changing simulation economics logic.
- It makes failure mode explicit and CI-detectable, reducing recurrence risk.

## Steps
1. Regenerate `anchor_1986_default_direct.jls` via direct checkpoint generator under current environment.
Expected outcome: default runtime checkpoint deserializes successfully.

2. Add/extend test coverage to assert default runtime checkpoint can be loaded (schema-valid, usable core fields present).
Expected outcome: checkpoint artifact validity becomes a first-class verification signal.

3. Re-run the four required verification commands.
Expected outcome: all four complete without checkpoint deserialize crashes/segfaults.

4. Record outcomes in phase notes and self-review against infrastructure-only scope.
Expected outcome: clean handoff with clear before/after evidence.

## Risk Assessment
- Regenerated checkpoint quality may fail baseline-regression behavioral thresholds even if loading succeeds.
Mitigation: generate multiple seeds (default script behavior) and keep best-ranked output.

- Artifact-only repair could hide future drift.
Mitigation: add explicit default-checkpoint load test.

- Toolchain-specific segfaults may still appear if any checkpoint error is thrown.
Mitigation: ensure required command path uses valid checkpoint and avoid deserialize errors entirely.

## Validation Criteria
- `julia --project=. scripts/scenarios/test_phase1_quick.jl` passes from default checkpoint path.
- `julia --project=. test/test_runtime_parameters.jl` remains passing.
- `julia --project=. test/test_baseline_regression.jl` passes from default checkpoint path.
- `CHECK=1 julia --project=. scripts/generate_parameter_reference.jl` remains passing.
- New/updated checkpoint integrity test passes.

## Estimated Iterations
- 2-3 inner-loop iterations (artifact regeneration, test guardrail, full verification rerun).
