# Phase 3: Success Criteria Evaluation

*Scoring simulation outcomes against defined success criteria.*

## Goal

Evaluate simulation results against criteria like:
```yaml
criteria:
  stable_economy:
    metrics:
      unemployment:
        target: 0.04
        acceptable_range: [0.02, 0.08]
        weight: 0.3
    hard_constraints:
      - "unemployment < 0.30"
```

## Status

- [x] Design scoring algorithm
- [x] Implement metric collectors (AggregatedMetrics)
- [x] Implement hard constraint checker
- [x] Implement weighted scoring
- [x] Create result types (CriteriaResult, EvaluationReport)
- [x] Tests (34 passing)
- [ ] Integration with run_simulation (Phase 5)

## Completed: 2026-02-02

## Architecture

```
┌─────────────────────────────────────────────────────────────┐
│                    Simulation History                        │
│              Vector{StepMetrics} (600 months)               │
└─────────────────────────────────────────────────────────────┘
                              │
                              ▼
┌─────────────────────────────────────────────────────────────┐
│                   Metric Aggregation                         │
│  - Average unemployment over last 12/60/120 months          │
│  - GDP growth rate (annualized)                             │
│  - Inflation (annualized)                                   │
│  - Gini coefficient                                         │
│  - Debt-to-GDP ratio                                        │
└─────────────────────────────────────────────────────────────┘
                              │
                              ▼
┌─────────────────────────────────────────────────────────────┐
│                   Criteria Evaluation                        │
│  - Check hard constraints (pass/fail)                       │
│  - Score each metric (0-100 based on target/range)          │
│  - Weighted average → overall score                         │
└─────────────────────────────────────────────────────────────┘
                              │
                              ▼
┌─────────────────────────────────────────────────────────────┐
│                    CriteriaResult                            │
│  - passed: Bool                                             │
│  - score: Float64 (0-100)                                   │
│  - metric_scores: Dict{String, Float64}                     │
│  - failed_constraints: Vector{String}                       │
└─────────────────────────────────────────────────────────────┘
```

## Scoring Algorithm

For each metric:
1. Get aggregated value from simulation history
2. If within acceptable_range: score based on distance from target
3. If outside acceptable_range: score = 0

```
score = 100 * (1 - |value - target| / half_range)
score = clamp(score, 0, 100)
```

Where `half_range = (max - min) / 2`

## Metric Aggregations

| Metric | Aggregation | Window |
|--------|-------------|--------|
| unemployment | mean | last 60 months |
| gdp_growth | CAGR | full period |
| inflation | mean | last 12 months |
| gini | mean | last 12 months |
| debt_to_gdp | final value | — |

## Hard Constraints

Hard constraints are boolean expressions that must be true:
- `"unemployment < 0.30"` → at no point should unemployment exceed 30%
- `"gdp > 0.50 * peak_gdp"` → GDP never falls below 50% of peak

Constraints checked against every step in history (any violation = fail).

## Files

- `src/econsim/config/success.jl` - Evaluation logic
- `test/test_success.jl` - Tests

## Example Output

```julia
result = evaluate_criteria(history, criteria)

# result.passed = true
# result.score = 78.5
# result.metric_scores = Dict(
#   "unemployment" => 85.0,
#   "gdp_growth" => 72.0,
#   "inflation" => 80.0,
#   "gini" => 65.0
# )
# result.failed_constraints = []
```
