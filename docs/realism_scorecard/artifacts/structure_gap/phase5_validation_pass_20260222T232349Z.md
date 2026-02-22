# Phase 5 Validation Pass

- Timestamp (UTC): 20260222T232349Z
- Scope: Exit-criteria validation sweep in retained baseline state

## Command
`julia --project=. scripts/realism_scorecard/fetch_historical_series.jl --strict`

```text
Historical source fetch complete: 16 result(s), 0 failure(s).
```

## Command
`julia --project=. scripts/realism_scorecard/build_scorecard_snapshot.jl --strict`

```text
Scorecard snapshot build complete: 12 anchor metrics, 21 path metrics.
```

## Command
`julia --project=. scripts/realism_scorecard/evaluate_anchor_gate.jl --strict`

```text
Anchor gate evaluation complete: FAIL.
```

## Command
`julia --project=. test/test_registry_sync.jl`

```text
Test Summary:           | Pass  Total  Time
Registry Parameter Sync |   13     13  9.0s
```

## Command
`julia --project=. test/test_registry_schema.jl`

```text
Test Summary:              | Pass  Total  Time
Registry Schema Validation |   20     20  5.9s
```

## Command
`julia --project=. test/test_registry_invariants.jl`

```text
Test Summary:       | Pass  Total   Time
Registry Invariants |   23     23  16.8s
```

## Command
`julia --project=. test/test_registry_directionality.jl`

```text
Test Summary:           | Pass  Total   Time
Registry Directionality |   95     95  14.8s
```

## Command
`julia --project=. test/test_runtime_parameters.jl`

```text
Test Summary:                | Pass  Total  Time
Runtime Parameter Resolution |   18     18  4.0s
```

## Command
`julia --project=. test/test_baseline_regression.jl`

```text
Test Summary:                     | Pass  Total   Time
Baseline 40-year Regression Bands |   19     19  17.0s
```

## Command
`CHECK=1 julia --project=. scripts/generate_parameter_reference.jl`

```text
Parameter reference is up to date.
```

## Command
`CHECK=1 julia --project=. scripts/registry/generate_registry_docs.jl`

```text
Registry generated docs are up to date.
```

## Command
`scripts/ci/check_generated_docs.sh`

```text
[docs-freshness] Checking generated parameter reference
Parameter reference is up to date.
[docs-freshness] Checking generated registry docs
Registry generated docs are up to date.
[docs-freshness] Generated docs are up to date
```

