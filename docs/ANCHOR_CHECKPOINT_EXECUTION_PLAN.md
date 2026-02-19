# 1986 Anchor Checkpoint Execution Plan

Status: Completed (Phase 9 delivered)  
Owner: Codex + user (single-agent execution)  
Created: 2026-02-19

## Objective
Eliminate baseline warmup runtime by starting normal runs from a calibrated, fully consistent "1986 anchor checkpoint" that already contains required pre-history and previous-step state.

## Scope
- [x] Preserve warmup path for rebuilding anchor checkpoints only.
- [x] Make checkpoint-start the default baseline workflow for scripts/tests/API.
- [x] Ensure deterministic replay and accounting integrity are preserved.

## Architecture Constraints (Code-Grounded)
- Warmup currently discards metrics, then mutates/reset state before recorded run start in `src/econsim/step.jl`.
- Required rolling state includes:
  - firm sales history (6 months)
  - firm profit history (12 months)
  - stock index history/counters (12 months + crash/bubble state)
  - housing index history/counters (36 months + crash/bubble state)
- `last_metrics` is required for previous-step inflation/stimulus/Fed logic.
- Existing checkpoint format in `scripts/scenarios/generate_phase1_checkpoint.jl` already serializes `economy`, `rng`, `params`, `last_metrics`, `summary`.

## Phase Plan

### Phase 1: Anchor Target Contract
- [x] Add `config/anchors/anchor_1986.yaml`.
- [x] Define targets, tolerances, and weights:
  - unemployment, inflation, debt/GDP, wage level, price level
  - firm count, housing ratio metrics, stock ratio metrics
- [x] Add schema validation for anchor target file.

Acceptance:
- Anchor target file is parseable, validated, and versioned.
- Any missing target/tolerance fails with a clear error.

### Phase 2: Checkpoint Schema + Validation
- [x] Add `src/econsim/checkpointing.jl` with explicit versioned schema (`AnchorCheckpointV1`).
- [x] Implement save/load helpers with strict field checks.
- [x] Add migration/compat path for legacy phase1 checkpoint files (read-only compatibility if feasible).

Acceptance:
- Loader fails fast on schema/version mismatch.
- Loader confirms required fields for checkpoint-start mode before simulation begins.

### Phase 3: State Dependency Manifest Checker
- [x] Add `scripts/scenarios/check_anchor_state_manifest.jl`.
- [x] Encode required state checks:
  - history vector presence + expected minimum lengths
  - crash/bubble counters and momentum state presence
  - `last_metrics` presence with required fields
- [x] Produce machine-readable report (pass/fail + missing fields list).

Acceptance:
- Manifest checker blocks invalid anchor checkpoints.
- Report gives actionable missing-state diagnostics.

### Phase 4: Anchor Generator (Seed Batch)
- [x] Add `scripts/scenarios/generate_1986_anchor_checkpoint.jl`.
- [x] Reuse existing generation pattern from `generate_phase1_checkpoint.jl`.
- [x] Run candidate seed batch with warmup path; score candidates against anchor targets.
- [x] Keep top-K candidates + write ranking report.

Acceptance:
- Fixed seed list yields deterministic ranking.
- Generator outputs checkpoint package + scored report artifacts.

### Phase 5: Constrained Adjustment + Settle Pass
- [x] Add `scripts/scenarios/adjust_1986_anchor_checkpoint.jl`.
- [x] Apply bounded macro adjustments only (document allowed knobs and bounds).
- [x] Run short settle simulation (default 12 months) after adjustments.
- [x] Re-score adjusted checkpoint and compare with pre-adjust score.

Acceptance:
- Post-settle score improves or adjustments are rejected.
- No accounting identity violations introduced by adjustment.

### Phase 6: Runtime Init Mode (No Warmup Start)
- [x] Extend `run_simulation_with_economy` in `src/econsim/step.jl` to support:
  - `init_mode = :scratch | :checkpoint`
  - `checkpoint_path` (or injected checkpoint state object)
- [x] In checkpoint mode:
  - load `economy`, `rng`, `last_metrics` from checkpoint
  - skip warmup loop and warmup reset mutations
- [x] Keep scratch mode behavior unchanged.

Acceptance:
- Checkpoint mode starts recorded run immediately.
- Scratch mode remains behaviorally identical to current baseline.

### Phase 7: Thread Init Mode Through Runners + API
- [x] Update scenario runners to accept/forward `init_mode` and `checkpoint_path`:
  - `scripts/scenarios/run_parameter_profile.jl`
  - `scripts/scenarios/run_regime_scenario.jl`
  - `scripts/scenarios/test_phase1_quick.jl`
  - `scripts/scenarios/phase2_ubi.jl`
- [x] Update API/server request plumbing:
  - `src/econsim_server.jl` (`handle_simulate`, `run_simulation_api`)
- [x] Add clear defaults:
  - checkpoint mode defaults to `data/checkpoints/anchor_1986_default_direct.jls`
  - baseline runners/API default to checkpoint start; scratch remains explicit override

Acceptance:
- CLI + API can both run from checkpoint or scratch deterministically.
- Flags are documented and validated.

### Phase 8: Validation Suite Expansion
- [x] Extend `test/test_simulation.jl`:
  - deterministic checkpoint resume/replay test
  - accounting identity checks across resumed runs
- [x] Extend `test/test_baseline_regression.jl`:
  - Year-1 anchor closeness assertions
  - stronger Year-40 stability assertions
- [x] Add dedicated checkpoint smoke test file if needed (`test/test_checkpoint.jl`). (Not needed; covered by `test/test_simulation.jl` additions plus explicit checkpoint smoke command.)

Acceptance:
- Deterministic replay passes with strict equality/tolerance.
- Anchor-start baseline satisfies Year-1 and Year-40 guardrails.

### Phase 9: Flip Baseline Workflow
- [x] Make checkpoint-start default in baseline scripts/tests.
- [x] Keep warmup flows only in checkpoint rebuild/update scripts.
- [x] Document operational workflow for rebuilding anchor checkpoints.

Acceptance:
- Normal baseline runs avoid warmup cost.
- Rebuild/update workflow remains explicit and reproducible.

## Required Verification Commands
Run after each major phase merge:

1. `julia --project=. scripts/scenarios/test_phase1_quick.jl`
2. `julia --project=. test/test_runtime_parameters.jl`
3. `julia --project=. test/test_baseline_regression.jl`
4. `CHECK=1 julia --project=. scripts/generate_parameter_reference.jl`

## Work Sequencing (Single-Agent)
1. Phase 1 + 2 together (target contract + schema foundations)
2. Phase 3 (manifest checker)
3. Phase 4 + 5 (generator + adjustment loop)
4. Phase 6 + 7 (runtime/API/runners wiring)
5. Phase 8 (tests)
6. Phase 9 (default flip + docs)

## Risks To Watch
- [ ] Hidden warmup-coupled fields not covered by manifest checks.
- [ ] Schema drift between generator output and runtime loader.
- [ ] Divergence between CLI and API init-mode behavior.
- [ ] Over-adjustment producing short-term fit but unstable long-run dynamics.

## Session Log

### 2026-02-19
- Plan created and saved for cross-session execution.
- Multi-agent option evaluated and intentionally rejected for this project thread.
- Execution approach fixed to single-agent phased delivery.
- Phase 1 and Phase 2 implemented:
  - added `config/anchors/anchor_1986.yaml` contract file (versioned targets/tolerances/weights)
  - added `src/econsim/checkpointing.jl` with:
    - `AnchorTargetSpec` + strict YAML contract validation
    - `AnchorCheckpointV1` + strict checkpoint validation
    - versioned save/load helpers
    - legacy phase1 tuple checkpoint compatibility conversion (read-only)
  - wired exports/includes in `src/econsim/EconSim.jl`
  - added tests in `test/test_checkpointing.jl`
- Verification run:
  - `julia --project=. test/test_checkpointing.jl` ✅
  - `julia --project=. test/test_runtime_parameters.jl` ✅
- Phase 3 implemented:
  - added `scripts/scenarios/check_anchor_state_manifest.jl`
  - emits machine-readable JSON report with per-check pass/fail and failed-check details
  - validates rolling buffers, counters, and previous-step `last_metrics` dependencies
  - supports both `AnchorCheckpointV1` and legacy tuple checkpoints (when deserializable)
  - added deserialize error guidance for incompatible legacy Julia serialization artifacts
- Additional verification run:
  - `CHECKPOINT=<temp_anchor_v1.jls> julia --project=. scripts/scenarios/check_anchor_state_manifest.jl` ✅
- Phase 4 implemented:
  - added `scripts/scenarios/generate_1986_anchor_checkpoint.jl`
  - generator now:
    - loads `config/anchors/anchor_1986.yaml` via strict contract loader
    - runs warmup seed batch and applies warmup-equivalent post-reset mutations
    - computes weighted/tolerance-based anchor distance score per seed
    - serializes candidates as `AnchorCheckpointV1`
    - selects best candidate and writes default checkpoint aliases
    - writes ranking reports (`.txt` + `.json`)
    - writes per-seed summary JSON artifacts
- Phase 4 smoke verification run:
  - `N_RUNS=2 BASE_SEED=11 TOP_K=1 WARMUP_MONTHS=24 N_HOUSEHOLDS=1000 PRESET=real_us_economy julia --project=. scripts/scenarios/generate_1986_anchor_checkpoint.jl` ✅
  - `CHECKPOINT=/Users/zvxy/repos/beforeit-sim/data/checkpoints/anchor_1986_default.jls julia --project=. scripts/scenarios/check_anchor_state_manifest.jl` ✅
- Required verification command set (post-Phase 4 updates):
  - `julia --project=. test/test_checkpointing.jl` ✅
  - `julia --project=. test/test_runtime_parameters.jl` ✅
  - `julia --project=. test/test_baseline_regression.jl` ✅
  - `CHECK=1 julia --project=. scripts/generate_parameter_reference.jl` ✅
- Phase 5 implemented:
  - added `scripts/scenarios/adjust_1986_anchor_checkpoint.jl`
  - supports top-candidate adjustment from ranking output or explicit candidate paths
  - applies bounded nudges to macro stocks/levels:
    - government debt stock
    - wage level
    - firm price level
    - stock P/E valuation state
    - housing price-to-income valuation state
  - runs settle simulation (`SETTLE_MONTHS`, default 12)
  - performs in-pass integrity guards:
    - accounting identity gap check on debt flow update
    - in-memory manifest-style state checks
  - saves adjusted checkpoints and ranking reports:
    - `data/checkpoints/anchor_1986/adjusted/anchor_1986_adjusted_seed_*.jls`
    - `data/checkpoints/anchor_1986/adjusted/anchor_1986_adjusted_ranking.{txt,json}`
    - canonical adjusted default: `data/checkpoints/anchor_1986_default_adjusted.jls`
- Phase 5 smoke verification run:
  - `TOP_K=1 SETTLE_MONTHS=6 ADJUST_INTENSITIES=0.0,0.5,1.0 julia --project=. scripts/scenarios/adjust_1986_anchor_checkpoint.jl` ✅
  - `CHECKPOINT=/Users/zvxy/repos/beforeit-sim/data/checkpoints/anchor_1986_default_adjusted.jls julia --project=. scripts/scenarios/check_anchor_state_manifest.jl` ✅
- Required verification command set (post-Phase 5 updates):
  - `julia --project=. scripts/scenarios/test_phase1_quick.jl` ✅
  - `julia --project=. test/test_runtime_parameters.jl` ✅
  - `julia --project=. test/test_baseline_regression.jl` ✅
  - `CHECK=1 julia --project=. scripts/generate_parameter_reference.jl` ✅
- Phase 6 and Phase 7 implemented:
  - `src/econsim/step.jl`
    - added runtime init mode plumbing: `init_mode`, `checkpoint_path`, `checkpoint_state`
    - added checkpoint-start path using `load_anchor_checkpoint`
    - checkpoint mode now starts from checkpoint `economy/rng/last_metrics` and skips warmup/reset mutations
    - scratch mode remains existing warmup + post-warmup reset behavior
    - added runtime default checkpoint path helper:
      - `default_runtime_checkpoint_path() -> data/checkpoints/anchor_1986_default_adjusted.jls`
  - `scripts/scenarios/run_parameter_profile.jl`
    - added env plumbing for `INIT_MODE` + `CHECKPOINT_PATH`
    - forwards init-mode inputs into `run_simulation_with_economy`
  - `scripts/scenarios/run_regime_scenario.jl`
    - added env/YAML plumbing for `INIT_MODE` + `CHECKPOINT_PATH`
    - supports checkpoint initialization (loads anchor checkpoint state) and bypasses warmup in checkpoint mode
  - `scripts/scenarios/test_phase1_quick.jl`
    - added env plumbing for `INIT_MODE` + `CHECKPOINT_PATH`
    - supports scratch or checkpoint initialization paths
  - `scripts/scenarios/phase2_ubi.jl`
    - migrated to `INIT_MODE` + `CHECKPOINT_PATH` names
    - retained legacy aliases (`FROM_SCRATCH`, `CHECKPOINT`) for backward compatibility
    - checkpoint loading now goes through `load_anchor_checkpoint`
  - `src/econsim_server.jl`
    - request fields added: `init_mode`, `checkpoint_path`
    - API plumbing forwards to `run_simulation_with_economy`
    - checkpoint mode defaults to `default_runtime_checkpoint_path()` when path is omitted
- Phase 6/7 verification run set:
  - `julia --project=. scripts/scenarios/test_phase1_quick.jl` ✅
  - `julia --project=. test/test_runtime_parameters.jl` ✅
  - `julia --project=. test/test_baseline_regression.jl` ✅
  - `CHECK=1 julia --project=. scripts/generate_parameter_reference.jl` ✅
- Checkpoint-start smoke run:
  - `INIT_MODE=checkpoint N_STEPS=12 SEEDS=42 julia --project=. scripts/scenarios/run_parameter_profile.jl` ✅
  - key output: unemployment `3.32%`, active firms `53`, annual GDP `30,416,948`, debt/GDP `19.4%`
- Phase 4 and Phase 5 re-run at calibration scale (`N_HOUSEHOLDS=20000`, `N_FIRMS=920`):
  - Phase 4 command:
    - `N_HOUSEHOLDS=20000 N_FIRMS=920 N_RUNS=12 BASE_SEED=1 TOP_K=5 WARMUP_MONTHS=240 PRESET=real_us_economy julia --project=. scripts/scenarios/generate_1986_anchor_checkpoint.jl`
  - Phase 4 result:
    - best seed `5`, score `99.8199`, pass `3/9`
    - ranking report: `data/checkpoints/anchor_1986/anchor_1986_ranking.txt`
  - Phase 5 command:
    - `USE_RANKING=true TOP_K=5 SETTLE_MONTHS=12 ADJUST_INTENSITIES=0.0,0.35,0.7,1.0 julia --project=. scripts/scenarios/adjust_1986_anchor_checkpoint.jl`
  - Phase 5 result:
    - selected adjusted default seed `5`, selected score `99.9362`, pass `4/9`
    - adjusted ranking report: `data/checkpoints/anchor_1986/adjusted/anchor_1986_adjusted_ranking.txt`
    - canonical adjusted default: `data/checkpoints/anchor_1986_default_adjusted.jls`
  - Manifest verification:
    - `CHECKPOINT=/Users/zvxy/repos/beforeit-sim/data/checkpoints/anchor_1986_default_adjusted.jls julia --project=. scripts/scenarios/check_anchor_state_manifest.jl` ✅ (`23/23` checks passed)
  - Anchor-fit snapshot for adjusted default (seed 5, step 252):
    - pass `4/9`; in tolerance: `avg_wage`, `home_price_to_income`, `homeownership_rate`, `stock_pe_ratio`
    - out of tolerance: `unemployment_rate` (`53.24%`), `inflation` (`-0.32%/mo`), `debt_to_gdp` (`75.31%`), `avg_price` (`605.56`), `active_firm_ratio` (`53.04%`)
- Checkpoint-start smoke at calibration scale:
  - `INIT_MODE=checkpoint CHECKPOINT_PATH=/Users/zvxy/repos/beforeit-sim/data/checkpoints/anchor_1986_default_adjusted.jls N_HOUSEHOLDS=20000 N_FIRMS=920 N_STEPS=12 SEEDS=5 julia --project=. scripts/scenarios/run_parameter_profile.jl` ✅
  - key output: unemployment `51.88%`, active firms `445`, annual GDP `248,150,804`, debt/GDP `114.5%`
- Direct-construction anchor path implemented (no long warmup):
  - added script: `scripts/scenarios/generate_1986_anchor_checkpoint_direct.jl`
    - builds checkpoints from initialized equilibrium state
    - synthesizes previous-step `last_metrics` lookback (inflation reference)
    - supports optional short settle (`SETTLE_MONTHS`)
    - emits ranking reports + per-seed summary artifacts
  - calibration-scale run:
    - `N_HOUSEHOLDS=20000 N_FIRMS=920 N_RUNS=12 BASE_SEED=1 TOP_K=5 SETTLE_MONTHS=0 PRESET=real_us_economy julia --project=. scripts/scenarios/generate_1986_anchor_checkpoint_direct.jl`
    - best seed `3`, score `4.4159`, pass `9/9`
    - output default: `data/checkpoints/anchor_1986_direct/anchor_1986_default.jls`
    - direct canonical: `data/checkpoints/anchor_1986_default_direct.jls`
  - direct checkpoint verification:
    - `CHECKPOINT=/Users/zvxy/repos/beforeit-sim/data/checkpoints/anchor_1986_default_direct.jls julia --project=. scripts/scenarios/check_anchor_state_manifest.jl` ✅ (`23/23`)
    - anchor-fit snapshot (via `collect_metrics(economy, last_metrics)`): pass `9/9`
  - direct checkpoint smoke run:
    - `INIT_MODE=checkpoint CHECKPOINT_PATH=/Users/zvxy/repos/beforeit-sim/data/checkpoints/anchor_1986_default_direct.jls N_HOUSEHOLDS=20000 N_FIRMS=920 N_STEPS=12 SEEDS=3 julia --project=. scripts/scenarios/run_parameter_profile.jl` ✅
    - key output: unemployment `4.91%`, active firms `974`, annual GDP `553,166,668`, debt/GDP `6.6%`
- Phase 8 + Phase 9 implemented (checkpoint-first baseline defaults + validation expansion):
  - runtime default checkpoint promoted to direct artifact:
    - `src/econsim/step.jl` now resolves `default_runtime_checkpoint_path()` to `data/checkpoints/anchor_1986_default_direct.jls`
  - baseline workflow flipped to checkpoint-start by default (explicit scratch override preserved):
    - `scripts/scenarios/run_parameter_profile.jl`
    - `scripts/scenarios/run_regime_scenario.jl`
    - `scripts/scenarios/test_phase1_quick.jl`
    - `src/econsim_server.jl`
    - `test/test_baseline_regression.jl`
  - checkpoint-mode scale defaults now derive from checkpoint params in scenario runners unless `N_HOUSEHOLDS`/`N_FIRMS` are explicitly set.
  - warmup rebuild/update path retained in:
    - `scripts/scenarios/generate_1986_anchor_checkpoint.jl`
    - `scripts/scenarios/adjust_1986_anchor_checkpoint.jl`
  - Phase 8 test additions:
    - `test/test_simulation.jl`: deterministic checkpoint replay/resume assertions and accounting-residual consistency across resumed runs.
    - `test/test_baseline_regression.jl`: Year-1 anchor-closeness assertions and stronger Year-40 stability guardrails.
- Required verification commands (post-Phase 8/9):
  - `julia --project=. scripts/scenarios/test_phase1_quick.jl` ✅
    - default checkpoint-start run at `20000/920` completed; Year-40 summary: unemployment `4.7%`, active firms `388`, annual GDP `704,077,767`, debt/GDP `62.8%`.
  - `julia --project=. test/test_runtime_parameters.jl` ✅ (`18/18`)
  - `julia --project=. test/test_baseline_regression.jl` ✅ (`18/18`)
  - `CHECK=1 julia --project=. scripts/generate_parameter_reference.jl` ✅ (`Parameter reference is up to date.`)
- Deterministic resume/replay smoke verification (Phase 8 focus):
  - `julia --project=. -e '<checkpoint replay/resume smoke>'` ✅
  - results: `deterministic_full=true`, `deterministic_residuals=true`, `resume_history_match=true`, `resume_residual_match=true`, `residuals_finite=true`
