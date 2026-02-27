# Archived: rules.yaml

Moved here on 2026-02-27 during cleanup.

## Why archived

The declarative rules system (rules.yaml → parser.jl → ModelConfig.rules) was
designed but never wired into the simulation engine. The 12 rules describe
agent behaviors that are actually implemented as hardcoded Julia in:

- src/econsim/step.jl
- src/econsim/step_phases.jl (17 phase functions)

ModelConfig.rules is populated during config loading but never read by any
simulation code. The rules describe what the code does, but they don't drive it.

## If we want declarative rules later

The parsing infrastructure still exists in config/parser.jl and config/schema.jl.
To revive this, you'd need to:
1. Have step_phases read from ModelConfig.rules instead of hardcoding behavior
2. Or use rules.yaml as documentation only (in which case, move it to docs/)

For now, the 17 phase functions in step_phases.jl ARE the rules.
