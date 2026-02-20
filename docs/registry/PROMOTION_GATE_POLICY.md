# Registry Promotion Gate Policy

This document defines Phase 9 promotion thresholds and release policy.

## Single-Command Gate

Run:

```bash
julia --project=. scripts/registry/run_promotion_gate.jl
```

This command is the release gate for baseline calibration/default promotion readiness.

## Required Gates and Thresholds

All required gates are hard-fail.

1. `baseline_regression` (`test/test_baseline_regression.jl`)
- Threshold: all assertions in `Baseline 40-year Regression Bands` must pass.
- Includes Year-1 anchor-closeness checks and Year-40 stability checks.

2. `registry_schema_integrity` (`scripts/registry/validate_registries.jl --strict-data`)
- Threshold: command exits `0` (no schema/integrity errors).

3. `registry_parameter_coverage` (`scripts/registry/check_registry_coverage.jl`)
- Threshold: command exits `0` with exact runtime coverage (no missing/extra paths, no ID/group mismatches).

4. `registry_invariants` (`test/test_registry_invariants.jl`)
- Threshold: command exits `0` (all invariant tests pass).

5. `registry_directionality` (`test/test_registry_directionality.jl`)
- Threshold: command exits `0` (all directional sensitivity assertions pass).

6. `generated_docs_freshness` (`scripts/ci/check_generated_docs.sh`)
- Threshold: command exits `0` (parameter-reference and registry generated docs are fresh).

## Release Policy

- `READY`: all required gates pass. Baseline calibration/default promotion is allowed.
- `BLOCKED`: any required gate fails. Baseline calibration/default promotion is not allowed.

`--warn-only` mode exists for advisory runs, but does not change the policy for promotions.
