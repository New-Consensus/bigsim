# Parameter Profile Runner

This project now supports a YAML-first tuning workflow so you do not need long kwargs command lines.

## Core idea

Merge order at runtime:

`defaults -> preset (if used) -> parameters/profile YAML -> explicit kwargs/API overrides`

If you disable presets (`PRESET=none`), practical merge order is:

`defaults -> YAML -> explicit overrides`

## Quick start

1. Edit `/Users/zvxy/repos/beforeit-sim/config/parameters.yaml` (or a profile file).
2. Run:

```bash
julia --project=. scripts/scenarios/test_phase1_quick.jl
```

## Recommended daily workflow

Use YAML files as named scenario definitions:

1. Keep `/Users/zvxy/repos/beforeit-sim/config/parameters.yaml` as your current baseline tuning file.
2. Create scenario files in `/Users/zvxy/repos/beforeit-sim/config/parameter_profiles/` (for example `high_tax.yaml`, `low_markup.yaml`, `credit_tightening.yaml`).
3. Run each scenario by name with `PROFILE=<name>`.

This gives the same control as long kwargs chains, but in auditable, versioned files.

## Named profile runs

Create a file in `/Users/zvxy/repos/beforeit-sim/config/parameter_profiles/`, for example:

`/Users/zvxy/repos/beforeit-sim/config/parameter_profiles/my_trial.yaml`

Then run:

```bash
PROFILE=my_trial julia --project=. scripts/scenarios/run_parameter_profile.jl
```

## Optional top-layer overrides (kwargs style)

These still work and always win over YAML:

```bash
PRESET=none PROFILE=my_trial N_HOUSEHOLDS=500 N_FIRMS=50 SEEDS=42,123 julia --project=. scripts/scenarios/run_parameter_profile.jl
```

## Multi-seed regression check

Run Year-40 target-band checks across seeds:

```bash
julia --project=. scripts/scenarios/baseline_multi_seed_regression.jl
```

By default, this now runs the **real-batch** tier:
- `N_HOUSEHOLDS=20000`
- auto-scaled `N_FIRMS=920` (unless explicitly set)
- `WARMUP_MONTHS=240`
- 20 deterministic seeds

Automated test version (same target-band intent):

```bash
julia --project=. test/test_baseline_regression.jl
```

Example with profile:

```bash
PRESET=none PROFILE=my_trial SEEDS=42,123,456 julia --project=. scripts/scenarios/baseline_multi_seed_regression.jl
```

### What `SEEDS=42,123,456` means

- `SEEDS` is a comma-separated list of random seeds.
- Each seed runs one full simulation path with the same parameters but different random draws.
- Example: `SEEDS=42,123,456` runs 3 simulations (seed 42, then 123, then 456).

### Recommended run tiers

1. `quick-smoke` (fast code-health check, not realism):

```bash
julia --project=. scripts/scenarios/test_phase1_quick.jl
```

2. `scale-smoke` (realism scale, one seed; faster than batch):

```bash
N_HOUSEHOLDS=20000 N_FIRMS=920 SEEDS=42 WARMUP_MONTHS=240 julia --project=. scripts/scenarios/baseline_multi_seed_regression.jl
```

3. `real-batch` (default realism gate):

```bash
julia --project=. scripts/scenarios/baseline_multi_seed_regression.jl
```

### Batch pass policy (default)

The regression script now evaluates unemployment with 3 gates:

1. `target` band (`TARGET_UNEMP_MIN/MAX`, default `4%-8%`):
   at least `80%` of seeds must pass (`MIN_TARGET_PASS_FRACTION=0.80`).
2. `acceptable` band (`ACCEPTABLE_UNEMP_MIN/MAX`, default `3%-15%`):
   all but 1 seed must pass (`MAX_ACCEPTABLE_OUTLIERS=1`).
3. `hard` limit (`HARD_UNEMP_MAX`, default `25%`):
   no hard-limit violations allowed (`MAX_HARD_LIMIT_VIOLATIONS=0`).

Structural hard checks remain in place for every seed:
- active firms must be at least `TARGET_MIN_ACTIVE_FIRMS` (default `1`)
- annual GDP must stay positive

## Diagnostics now follow the same workflow

Both scripts below now read preset/profile/YAML through the same runtime resolver:

- `scripts/full_diagnostic.jl`
- `scripts/multi_seed_diagnostic.jl`

Example:

```bash
PRESET=none PROFILE=my_trial julia --project=. scripts/full_diagnostic.jl
```

## File selection precedence

For `run_parameter_profile.jl`:

1. `PARAMETERS_FILE` (exact file path)
2. `PROFILE` (maps to `config/parameter_profiles/<name>.yaml`)
3. default `config/parameters.yaml`

## Regime scenarios

For scheduled multi-year policy interventions, use YAML regime files:

- `docs/REGIME_SCENARIOS.md`
- runner: `scripts/scenarios/run_regime_scenario.jl`
