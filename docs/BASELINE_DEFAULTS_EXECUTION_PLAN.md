# Baseline Defaults Execution Plan

Status: In progress  
Owner: Codex + user  
Created: 2026-02-18

## Objective
Make the 40-year "real US economy" calibration workflow simple and reliable:

1. Use one active baseline for normal runs.
2. Tune behavior via parameter overrides (no code edits for routine calibration).
3. Change logic only when parameter tuning cannot explain data mismatch.
4. Keep docs and tests aligned so stale config and silent wiring bugs are caught early.

## Architecture Decision
For the current development phase:

1. Real-US baseline becomes the active default parameter set.
2. Non-active presets (`neolib_utopia`, `homeowner_bailout`) are archived, not deleted.
3. Override precedence is:
   struct defaults -> preset (if used) -> `config/parameters.yaml` -> explicit kwargs/API overrides.
4. If multiple baseline variants are needed later, reintroduce versioned baseline profiles.

## Phases

### Phase 1: Lock baseline architecture
- [x] Document baseline/default decision in architecture docs.
- [x] Define warmup behavior independent of "preset selected".
- [x] Identify all run entry points using presets and mark migration targets.

Acceptance:
- One clear, documented baseline policy.
- No hidden run behavior tied to old preset flags.

### Phase 2: Archive non-active presets safely
- [x] Remove archived presets from active list/API listing.
- [x] Keep compatibility aliases with deprecation warning for one cycle.
- [x] Verify scripts that previously referenced archived presets either migrate or fail clearly.

Acceptance:
- Active preset list only contains the baseline path (or no presets, if fully presetless).
- Legacy calls produce clear deprecation signal.

### Phase 3: External override pipeline
- [x] Add `config/parameters.yaml`.
- [x] Implement typed loader + validator for overrides.
- [x] Wire overrides into run entry points with precedence guarantees.
- [x] Validate unknown key/type/range failures early.

Acceptance:
- Calibration runs can tune parameters without editing Julia source.
- Invalid overrides fail fast with actionable error messages.

### Phase 4: Wiring tests and regression tests
- [x] Add parameter wiring tests (knob moved -> expected behavior changes).
- [x] Add tests for precedence order and override conflicts.
- [x] Add 40-year baseline regression tests on multiple seeds with target bands.

Acceptance:
- Silent ignored-parameter bugs are caught in CI.
- Baseline realism performance is measurable and reproducible.

### Phase 5: Docs reorganization and freshness
- [x] Make `docs/parameter-reference.md` generated from code defaults.
- [x] Keep `docs/PARAMETER_CATALOG.md` as human tuning guide (ranges, hypotheses).
- [x] Convert `docs/PARAMETERS.md` into short index + workflow page.
- [x] Add stale-doc check to CI.

Acceptance:
- Docs are current by construction.
- "Where is this value defined?" has a single clear answer.

### Phase 6: Logic catalog (model function map)
- [x] Document each major model rule: function path, controlling params, expected macro effect.
- [x] Cover step phases, labor, goods, credit, housing, fiscal, and Fed paths.

Acceptance:
- Team can quickly audit whether behavior mismatch is parameter or logic driven.

## Calibration Workflow (Operational Discipline)
For each realism cycle:

1. Form a hypothesis.
2. Run parameter override experiments across multiple seeds.
3. Compare against first-40-year realism targets.
4. Promote winning overrides into baseline defaults.
5. If no parameter set works, add/adjust model logic and expose new knob(s).
6. Add tests + docs with each logic change.

## Immediate Work Queue

1. Implement Phase 1.
2. Implement Phase 2.
3. Implement Phase 3.
4. Add Phase 4 test coverage before larger refactors.

## Session Log

### 2026-02-18
- Plan created and checkpointed in repo for cross-session continuity.
- Architecture doc updated to reflect active single-baseline workflow.
- Archived non-active presets under `src/econsim/presets/archived/` and kept compatibility aliases with warnings.
- Added `config/parameters.yaml` plus a typed runtime resolver with strict unknown-key/type validation.
- Wired merge precedence into API + quick 40-year script:
  `defaults -> preset -> parameters.yaml -> explicit overrides`.
- Added runtime-parameter precedence/validation tests in `test/test_runtime_parameters.jl`.
- Added YAML profile runner: `scripts/scenarios/run_parameter_profile.jl`.
- Added profile scaffolding under `config/parameter_profiles/` and documented YAML-first run workflow.
- Added multi-seed regression checker script:
  `scripts/scenarios/baseline_multi_seed_regression.jl`.
- Added runtime range + finite-value validation for high-impact parameter fields
  (without forcing outcomes), plus cross-field sector-share checks.
- Migrated `scripts/full_diagnostic.jl` and `scripts/multi_seed_diagnostic.jl` to the
  central runtime resolver + YAML/profile flow.
- Added YAML regime scenario runner (`scripts/scenarios/run_regime_scenario.jl`) with
  scheduled post-baseline intervention events, replacing need for new preset architecture.
- Fixed AI-regime runtime path bugs discovered during 550-step scenario validation:
  - `count` usage bug in `src/econsim/ai_disruption.jl`
  - early `housing_market` reference ordering bug in `src/econsim/step_phases.jl`
- Validated required baseline script run and profile/regime runners after fixes:
  - `scripts/scenarios/test_phase1_quick.jl`
  - `scripts/scenarios/baseline_multi_seed_regression.jl`
  - `scripts/scenarios/run_regime_scenario.jl` (baseline + AI transition examples)
- Expanded runner docs for YAML-first scenario operations:
  - `docs/PARAMETER_PROFILE_RUNNER.md`
  - `docs/REGIME_SCENARIOS.md`
- Added automated baseline regression test:
  - `test/test_baseline_regression.jl` (40-year, multi-seed Year-40 target bands)
- Hardened seeded reproducibility for YAML-first experiment runners/tests by seeding
  global RNG before each seeded run where required:
  - `scripts/scenarios/run_parameter_profile.jl`
  - `scripts/scenarios/baseline_multi_seed_regression.jl`
  - `test/test_baseline_regression.jl`
- Added generated parameter-reference pipeline:
  - `scripts/generate_parameter_reference.jl`
  - regenerated `docs/parameter-reference.md`
  - freshness check mode: `CHECK=1 julia --project=. scripts/generate_parameter_reference.jl`
- Replaced `docs/PARAMETER_CATALOG.md` with a YAML-first human tuning guide
  (hypothesis/sweep oriented, with generated defaults delegated to
  `docs/parameter-reference.md`).
- Added generated-doc freshness enforcement path for CI-style workflows:
  - `scripts/ci/check_generated_docs.sh`
  - `.github/workflows/docs-freshness.yml`
- Added initial Phase 6 function map:
  - `docs/LOGIC_CATALOG.md`
  - includes step-phase, labor, goods, credit, housing, fiscal, and Fed rule coverage.

## Migration Inventory (Phase 1)

### Preset definition and registry
- `src/econsim/presets/presets.jl`
- `src/econsim/presets/real_us_economy.jl`
- `src/econsim/presets/archived/neolib_utopia.jl`
- `src/econsim/presets/archived/homeowner_bailout.jl`

### Preset application paths
- `src/econsim_server.jl` (`run_simulation_request`)
- `scripts/quick_preset_test.jl`
- `scripts/scenarios/test_presets_50yr.jl`
- `scripts/full_diagnostic.jl`
- `scripts/multi_seed_diagnostic.jl`
- `scripts/scenarios/run_parameter_profile.jl` (new YAML/profile-first path)

### Core run loop and parameter wiring
- `src/econsim/step.jl` (`run_simulation_with_economy`, `step!`)

### Warmup behavior migration target (resolved)
- `src/econsim_server.jl` now defaults to `warmup_months = 240` when `warmup_months = -1`,
  independent of preset selection.

### Known wiring mismatch (resolved in runtime resolver path)
- `real_us_economy` includes `labor_force_params`; this now flows through the central
  `resolve_runtime_parameter_set` path into `step!` kwargs.
