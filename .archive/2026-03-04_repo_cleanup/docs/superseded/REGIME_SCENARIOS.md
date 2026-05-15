# Regime Scenarios (YAML)

Use YAML regime files for multi-year policy regimes instead of reintroducing presets.

This keeps one baseline architecture while letting you define multiple scenario variants
as data files.

## Runner

`/Users/zvxy/repos/beforeit-sim/scripts/scenarios/run_regime_scenario.jl`

## Why this fits current architecture

- Baseline years remain emergent from parameter settings.
- You can schedule explicit interventions by step (for scenario analysis).
- No macro outcome is brute-forced.
- Multiple scenarios are represented as multiple YAML files, not multiple hardcoded presets.

## Merge model

Base runtime still follows:

`defaults -> preset (if used) -> parameters/profile YAML -> explicit overrides`

Regime events then update policy/parameter layers at specific steps.

## Regime file examples

- `/Users/zvxy/repos/beforeit-sim/config/regimes/baseline_real_us.yaml`
- `/Users/zvxy/repos/beforeit-sim/config/regimes/ai_transition_example.yaml`

## Run commands

Baseline regime:

```bash
julia --project=. scripts/scenarios/run_regime_scenario.jl
```

Specific regime file:

```bash
REGIME_FILE=config/regimes/ai_transition_example.yaml julia --project=. scripts/scenarios/run_regime_scenario.jl
```

Override baseline preset/profile at runtime:

```bash
REGIME_FILE=config/regimes/ai_transition_example.yaml PRESET=none PARAMETERS_FILE=config/parameter_profiles/template.yaml julia --project=. scripts/scenarios/run_regime_scenario.jl
```

## Choosing profiles vs regimes

- Use `config/parameter_profiles/*.yaml` for static scenario variants (same policy rules for all years).
- Use `config/regimes/*.yaml` when you need scheduled policy changes by year/step (for example post-year-40 AI layoffs or year-46 UBI-like transfer shifts).
- Keep kwargs/env overrides for one-off run controls (seed, household count, firm count, temporary top-layer tweaks).

## Event schema

Each event supports:

- `step` (required, 1-based),
- `label` (optional),
- `overrides` (optional runtime parameter overrides),
- `ai_disruption` (optional patch to `AIDisruptionParams` on live economy).

Example:

```yaml
events:
  - step: 481
    label: "Activate AI disruption"
    ai_disruption:
      enabled: true
      start_step: 481
      layoff_rate: 0.25
  - step: 541
    label: "Transfer policy shift"
    overrides:
      stimulus:
        stimulus_check_amount: 1200.0
        enhanced_ui_enabled: true
```

## UBI note

Current core model does not yet expose a dedicated native UBI parameter block in `step!`.
For now, regime files can represent UBI-like policy shifts via `stimulus` overrides.
