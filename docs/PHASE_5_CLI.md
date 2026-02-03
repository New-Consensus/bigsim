# Phase 5: CLI Integration

*Command-line interface for running scenarios and comparing outcomes.*

## Goal

Run CrashLab simulations from command line:
```bash
julia --project=. run_scenario.jl \
  --scenarios baseline,ai_displacement,ai_with_ubi \
  --runs 5 \
  --criteria stable_economy,shared_prosperity \
  --output results/experiment_001/
```

## Status

- [ ] Create integrated runner combining all phases
- [ ] CLI argument parsing
- [ ] Progress reporting
- [ ] JSON output for results
- [ ] Markdown report generation
- [ ] Comparison tables
- [ ] Tests

## Architecture

```
┌─────────────────────────────────────────────────────────────┐
│                      CLI Entry Point                         │
│                    run_scenario.jl                           │
└─────────────────────────────────────────────────────────────┘
                              │
                              ▼
┌─────────────────────────────────────────────────────────────┐
│                   ExperimentRunner                           │
│  - Load configs (scenarios, criteria)                       │
│  - Run multiple scenarios                                   │
│  - Collect results                                          │
│  - Generate reports                                         │
└─────────────────────────────────────────────────────────────┘
                              │
              ┌───────────────┼───────────────┐
              ▼               ▼               ▼
        ┌──────────┐    ┌──────────┐    ┌──────────┐
        │ Scenario │    │ Scenario │    │ Scenario │
        │    1     │    │    2     │    │    3     │
        └──────────┘    └──────────┘    └──────────┘
              │               │               │
              ▼               ▼               ▼
        ┌─────────────────────────────────────────┐
        │           Results Aggregation            │
        │  - Success criteria scoring              │
        │  - Comparison across scenarios           │
        │  - Statistical analysis                  │
        └─────────────────────────────────────────┘
                              │
                              ▼
        ┌─────────────────────────────────────────┐
        │              Output Formats              │
        │  - JSON (machine-readable)              │
        │  - Markdown (human-readable)            │
        │  - Console table                        │
        └─────────────────────────────────────────┘
```

## Output Example

```
┌─────────────────────┬─────────┬─────────┬─────────┐
│ Scenario            │ Stable  │ Shared  │ Overall │
├─────────────────────┼─────────┼─────────┼─────────┤
│ baseline            │ 85/100  │ 72/100  │ 78/100  │
│ ai_displacement     │ 12/100  │  8/100  │ 10/100  │
│ ai_with_ubi         │ 45/100  │ 38/100  │ 42/100  │
│ ai_public_ownership │ 78/100  │ 85/100  │ 81/100  │
└─────────────────────┴─────────┴─────────┴─────────┘
```

## Files

- `src/econsim/config/runner.jl` - ExperimentRunner
- `run_scenario.jl` - CLI entry point
- `test/test_runner.jl` - Integration tests
