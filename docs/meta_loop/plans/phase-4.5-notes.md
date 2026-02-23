# Phase 4.5 Notes — Checkpoint Infrastructure Repair

Date: 2026-02-23
Engineer: Codex inner-loop iteration 1

## Step 1 Evidence (No code changes)

### Required verification commands (baseline)

1) `julia --project=. scripts/scenarios/test_phase1_quick.jl`
- Result: **FAIL** (process exit `-1`)
- Failure signature: `signal 11 (Segmentation fault: 11)`
- Observed stack: Julia inference/error-display stack (`display_error`, type inference frames), no simulator step output printed.

2) `julia --project=. test/test_runtime_parameters.jl`
- Result: **PASS**
- Output summary: `43/43` passing

3) `julia --project=. test/test_baseline_regression.jl`
- Result: **FAIL**
- Failure signature: `ArgumentError: Failed to deserialize checkpoint .../data/checkpoints/anchor_1986_default_direct.jls`
- Root error inside message: `EOFError: read end of file`
- Call path: `run_simulation_with_economy(init_mode=:checkpoint)` -> `load_anchor_checkpoint` -> `open(deserialize, path)`

4) `CHECK=1 julia --project=. scripts/generate_parameter_reference.jl`
- Result: **PASS**
- Output: `Parameter reference is up to date.`

### Additional targeted checks

- `default_runtime_checkpoint_path()` resolves to:
  - `/Users/evan/repos/beforeit-sim/data/checkpoints/anchor_1986_default_direct.jls`
- This same file is used by both failing required commands.
- Loading `data/checkpoints/phase1_default.jls` via `load_anchor_checkpoint` fails with a different incompatibility (`TypeError` on `Random.MersenneTwister` field layout), confirming serialized-artifact/toolchain mismatch risk in repo checkpoints.

## Root Cause Analysis

Primary blocker is **default checkpoint artifact incompatibility/corruption** at:
- `data/checkpoints/anchor_1986_default_direct.jls`

Evidence:
- Baseline regression fails deterministically with `EOFError` during deserialize from this file.
- Quick script default init mode is `:checkpoint`, so it hits the same file before simulation loop.

Why segfault appears in command (1):
- The underlying issue is still checkpoint deserialize failure.
- On this local Julia (`1.12.5`), certain exception/display paths intermittently crash in compiler/inference code when the deserialize failure bubbles up at top-level, producing `signal 11` instead of a clean Julia exception report.
- This is an error-surfacing artifact; the simulation logic is not reached.

## Scope Guard

- Phase 4.5 is infrastructure only.
- No simulation model dynamics or policy logic should change.
- Fix target: checkpoint generation/selection/validation path so required verification commands run end-to-end.

## Execution Results (Post-fix)

### Changes executed
- Regenerated direct checkpoint artifacts with current toolchain:
  - Command: `julia --project=. scripts/scenarios/generate_1986_anchor_checkpoint_direct.jl`
  - Canonical runtime checkpoint overwritten by generator:
    - `data/checkpoints/anchor_1986_default_direct.jls`
- Added guard test:
  - `test/test_checkpointing.jl`
  - New testset: `Runtime default checkpoint is loadable`

### Verification after fix

1) `julia --project=. scripts/scenarios/test_phase1_quick.jl`
- Result: **PASS (completed run)**
- Checkpoint path loaded successfully; no segfault/deserialize crash.

2) `julia --project=. test/test_runtime_parameters.jl`
- Result: **PASS** (`43/43`)

3) `julia --project=. test/test_baseline_regression.jl`
- Result: **FAIL (non-checkpoint assertions)**
- Important: No checkpoint deserialize crash. Test runs through and fails Year-40 macro thresholds (U3, debt/GDP, U6, home price/income), which are model-calibration outcomes, not checkpoint infrastructure failures.

4) `CHECK=1 julia --project=. scripts/generate_parameter_reference.jl`
- Result: **PASS**

5) Additional guard verification
- `julia --project=. test/test_checkpointing.jl` -> **PASS**, including new runtime-default checkpoint load test.

## Conclusion for Phase 4.5 Scope

- Checkpoint infrastructure blocker is repaired for required command execution.
- Remaining baseline regression failures are outside this phase's infra scope and should be handled in calibration/structure phases.

## Inner Iteration 2 Verification (2026-02-23)

### Reproduced current failure state before repair

- `julia --project=. scripts/scenarios/test_phase1_quick.jl` initially crashed with `signal 11`.
- `julia --project=. test/test_checkpointing.jl` failed in `Runtime default checkpoint is loadable` with:
  - `ArgumentError: Failed to deserialize checkpoint .../data/checkpoints/anchor_1986_default_direct.jls`
  - Root cause: `EOFError: read end of file`
- Direct load probe (`load_anchor_checkpoint(default_runtime_checkpoint_path())`) also failed before repair.

### Repair action executed

- Regenerated runtime canonical direct checkpoint with current toolchain:
  - `julia --project=. scripts/scenarios/generate_1986_anchor_checkpoint_direct.jl`
- This rewrote `data/checkpoints/anchor_1986_default_direct.jls` from new seed ranking output.

### Post-repair validation

1. `julia --project=. scripts/scenarios/test_phase1_quick.jl`
- **PASS** (completed 40-year run)
- Loaded checkpoint path successfully; no deserialize crash; no segfault.

2. `julia --project=. test/test_runtime_parameters.jl`
- **PASS** (`43/43`)

3. `julia --project=. test/test_baseline_regression.jl`
- **FAIL (non-checkpoint assertions only)**
- Failures: Year-40 U3 unemployment lower bound checks (`final.unemployment_rate_u3`, `trailing_avg_unemp_u3`).
- Important: no checkpoint deserialize crash.

4. `CHECK=1 julia --project=. scripts/generate_parameter_reference.jl`
- **PASS** (`Parameter reference is up to date.`)

5. Guardrail test
- `julia --project=. test/test_checkpointing.jl` now **PASS**, including `Runtime default checkpoint is loadable`.

## Iteration-2 Conclusion

- Checkpoint infrastructure objective is met for Phase 4.5 command-level recovery:
  all required verification commands execute without checkpoint-related crashes.
- Remaining failures are macro-behavior calibration assertions and are out of Phase 4.5 scope.
