# EconSim Parameters

Index page for parameter tuning workflow.

## Source Documents

- Code-derived defaults and field inventory:
  `/Users/zvxy/repos/beforeit-sim/docs/parameter-reference.md`
- Human tuning ranges/hypotheses:
  `/Users/zvxy/repos/beforeit-sim/docs/PARAMETER_CATALOG.md`
- Profile runner usage:
  `/Users/zvxy/repos/beforeit-sim/docs/PARAMETER_PROFILE_RUNNER.md`
- Regime scenario usage:
  `/Users/zvxy/repos/beforeit-sim/docs/REGIME_SCENARIOS.md`

## Generation and Freshness

Regenerate parameter reference:

```bash
julia --project=. scripts/generate_parameter_reference.jl
```

Check generated-doc freshness (CI/local):

```bash
scripts/ci/check_generated_docs.sh
```

Equivalent direct check:

```bash
CHECK=1 julia --project=. scripts/generate_parameter_reference.jl
```

## Runtime Merge Order

`defaults -> preset (if used) -> config/parameters.yaml/profile YAML -> explicit kwargs/API overrides`

## YAML-First Workflow

1. Edit `/Users/zvxy/repos/beforeit-sim/config/parameters.yaml` for baseline tuning.
2. Create named profiles in `/Users/zvxy/repos/beforeit-sim/config/parameter_profiles/`.
3. Run scenario variants by profile or explicit file.
4. Use regime files in `/Users/zvxy/repos/beforeit-sim/config/regimes/` for scheduled interventions.

Quick baseline run:

```bash
julia --project=. scripts/scenarios/test_phase1_quick.jl
```

Named profile run:

```bash
PROFILE=my_trial julia --project=. scripts/scenarios/run_parameter_profile.jl
```

Regime run:

```bash
REGIME_FILE=config/regimes/ai_transition_example.yaml julia --project=. scripts/scenarios/run_regime_scenario.jl
```

## Validation Notes

Runtime override validation is strict:

- unknown groups and keys fail fast,
- type mismatches fail fast,
- configured range violations fail fast,
- NaN/Inf values fail fast.

For realism gating, use multi-seed checks:

```bash
julia --project=. scripts/scenarios/baseline_multi_seed_regression.jl
julia --project=. test/test_baseline_regression.jl
```
