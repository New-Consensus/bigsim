# Step 0 Analysis Notes

Date: 2026-02-23
Scope: Long-term planning baseline assessment (no code changes)

## What Works Well
- Core simulator architecture is substantial and modular: `src/econsim/` has clear separation for types, markets, dynamics, orchestration, calibration, runtime config, and scorecard tooling.
- Runtime parameter merge order is explicit and validated (`defaults -> preset -> parameters.yaml -> explicit overrides`), with range checks and cross-field guards.
- Registry governance stack is mostly healthy:
  - `julia --project=. scripts/registry/validate_registries.jl --strict-data` passes.
  - `julia --project=. test/test_registry_sync.jl` passes (13/13).
  - `julia --project=. test/test_registry_schema.jl` passes (20/20).
  - `julia --project=. test/test_registry_invariants.jl` passes (23/23).
  - `julia --project=. test/test_registry_promotion_gate.jl` passes (32/32).
- Anchor/scorecard infrastructure exists and is actively used (`scripts/realism_scorecard/*`, artifact directories, seed policy, anchor/path contracts).
- Documentation depth is high (phase reports, scorecard contract, structure-gap diagnostics, registry references, meta-loop architecture).

## What Is Broken or Incomplete
- Package-level test entry point is broken for this repo shape:
  - `julia --project=. -e 'using Pkg; Pkg.test()'` fails because `Project.toml` has no package `name`/`uuid`.
- Latest anchor gate remains failing:
  - Artifact timestamp: `2026-02-23T01:43:25.795`.
  - Verdict: `FAIL`.
  - Hard-fail seeds: `5/5`.
  - Critical threshold failures: `3`.
  - Non-critical threshold failures: `8`.
  - Threshold-passing metrics: `1/12` (`anchor.housing.homeownership_rate` only).
- Baseline regression is currently failing:
  - `julia --project=. test/test_baseline_regression.jl` => 17/19 pass, 2 fail.
  - Failures are Year-40 U3 bounds (`final.unemployment_rate_u3` and trailing average below 2%).
- Directionality suite currently failing:
  - `julia --project=. test/test_registry_directionality.jl` => 90/95 pass, 5 fail.
  - Isolated failing case via direct runner: `firm.startup_capital_total_firm_debt` (firm slice), with non-monotonic sensitivity around baseline.
- Quick scenario smoke run shows severe mid-run instability (Year 7 unemployment spike to ~68%, large firm collapse) before later recovery, indicating structural brittleness.

## What Is Missing Entirely (or Not Yet Enforced)
- A single, authoritative hard-invariant gate covering the four conservation requirements cited by the meta-loop design (money, labor, goods clearing, flow-of-funds) as first-class release blockers.
- Full reconciliation between registry invariant coverage and anchor-gate hard-fail semantics (e.g., labor-state impossible and debt-explosion conditions are caught in anchor gating, but not yet unified as one invariant contract surface).
- Strong, high-confidence empirical mappings for some key scorecard metrics (firm stock/churn proxy, housing affordability proxy, U6-like backcast proxy).
- Complete ownership/evidence coverage in registry metadata is still partial (dashboard shows low owner/evidence linkage coverage for many parameter rows).

## Key Structural Issues (Evidence-Based)
- Labor-state mechanism/topology issue:
  - `labor_state_impossible` and `participation_state_impossible` hard-fail IDs appear on all 5 calibration seeds in latest anchor artifact.
  - Participation and U3 anchors are both 0/5 pass.
- Fiscal-labor coupling issue:
  - `debt_explosion` hard-fail appears on all 5 calibration seeds in latest anchor artifact.
  - Debt/GDP anchor remains 0/5 pass.
- Credit-depth under-scaling:
  - Bank loan stock anchor remains 0/5 pass, far below target band.
- Firm-population under-scaling/churn mismatch:
  - Establishment-count proxy remains 0/5 pass.
- Price-output transmission issue:
  - Inflation anchor remains deflationary and 0/5 pass; nominal and real GDP anchors also 0/5 pass.

## Data Quality Assessment
- Data/contract pipeline exists and is operational (source map, metric dictionaries, strict scorecard scripts, generated artifacts).
- Contract quality is mixed:
  - Strong: explicit units/bands/formulas and seeded policy process.
  - Weak spots: several high-impact metrics are explicitly low-confidence proxy mappings.
- Freshness checks for generated docs are functioning (`CHECK=1 julia --project=. scripts/generate_parameter_reference.jl` passed).
- Current documentation reflects active work, but test and gate outcomes are drifting from some narrative statements (for example, previously reported directionality pass vs current failing run).

## Commands Run (Key Outcomes)
- `julia --project=. -e 'using Pkg; Pkg.test()'` -> FAIL (project not package-structured for `Pkg.test()`).
- `find . -name "*anchor*" -o -name "*gate*" -o -name "*valid*" | head -20` -> confirms anchor/gate tooling and artifacts exist.
- `julia --project=. test/test_registry_invariants.jl` -> PASS (23/23).
- `julia --project=. test/test_registry_directionality.jl` -> FAIL (90/95).
- `julia --project=. test/test_runtime_parameters.jl` -> PASS (18/18).
- `julia --project=. test/test_baseline_regression.jl` -> FAIL (17/19; Year-40 U3 lower bound misses).
- `julia --project=. scripts/scenarios/test_phase1_quick.jl` -> completes but shows deep mid-run instability.
- `CHECK=1 julia --project=. scripts/generate_parameter_reference.jl` -> PASS (up to date).

