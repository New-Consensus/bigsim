# Parameter Profiles

These files are optional YAML override profiles for simulation tuning runs.

Each profile uses the same schema as `config/parameters.yaml`:

```yaml
economy:
  base_markup: 0.30
stock_market:
  speculation_momentum: 0.25
```

Merge order at runtime is:

`struct defaults -> preset (if used) -> profile YAML -> explicit kwargs/API overrides`

Use with:

```bash
PROFILE=<profile_name_without_yaml> julia --project=. scripts/scenarios/run_parameter_profile.jl
```

Or point directly to any file:

```bash
PARAMETERS_FILE=/absolute/or/relative/path.yaml julia --project=. scripts/scenarios/run_parameter_profile.jl
```
