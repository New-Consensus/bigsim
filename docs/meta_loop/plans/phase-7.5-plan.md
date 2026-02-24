# Phase 7.5: Debt Stabilization Revisit (Post-Output Repair) — Implementation Plan

## Current State Analysis

- Strict anchor baseline (`2026-02-24T02:19:03Z`) is `FAIL` with `1/12` threshold metrics passing and `0/5` hard-fail seeds.
- Debt/GDP anchor (`0.40..0.52`) is `0/5` pass fraction with strong seed heterogeneity:
  - high-debt seeds: `0.97`, `1.02`, `0.77`, `0.70`
  - low-debt outlier: `0.12` (seed `789`)
- Phase 4 fiscal channels already exist and are accounting-wired:
  1. debt revenue stabilizer (default **on**)
  2. debt primary-balance guardrail (default **on**)
  3. debt stock levy (default **off**)
  4. debt surplus-target spending cap (default **off**)
- Channel ordering in fiscal flow is coherent: revenue-side measures feed `govt.tax_revenue`; spending-side measures cut `govt.spending`; debt recurrence remains `debt += spending - revenue`.
- Hard-floor safety (`debt_explosion` hard-fail `0/5`) is the key retained improvement from Phases 5-7 and must not regress.

## Approach

Use conservative retuning of existing Phase 4 channels only, with bounded state-contingent behavior and strict non-regression checks after each change.

Why this approach:

- Directive requires revisiting existing channels before adding new mechanisms.
- Current problem is heterogeneity/mis-centering, not universal explosion, so aggressive global tightening is likely harmful.
- Existing channels already have tests and runtime validations, enabling low-risk bounded adjustments.

Guiding policy:

- Keep stock levy and surplus-target channels off unless lighter retuning fails and a narrowly-scoped activation shows clear benefit without hard-fail regression.
- Prefer late activation and moderate slopes to avoid over-correcting low-debt seeds.
- Validate strict anchor after each behavioral change; reject any slice that increases hard-fail seeds above `0/5`.

## Steps

1. Formal closure housekeeping (Phase 4.5)
- Mark Phase 4.5 complete in `docs/meta_loop/state/current-state.json` and `docs/LONG_TERM_PLAN.md`.
- Expected outcome: plan/state consistency before Phase 7.5 tuning.

2. Establish fiscal-channel baseline diagnostics
- Capture baseline debt/GDP distribution and channel defaults from strict anchor artifact.
- Expected outcome: explicit comparison point for each tuning slice.

3. Retune revenue stabilizer shape (bounded)
- Adjust only `debt_revenue_start/full/max_surtax` and relief-floor shape to reduce over-broad pressure while preserving high-debt response.
- Expected outcome: debt/GDP moves toward center in high seeds without worsening low seed or hard-fail status.

4. Retune primary-balance guardrail shape (bounded)
- Adjust `debt_primary_balance_start/full/max_cut` and relief-floor only after Step 3 results.
- Expected outcome: improved debt control on high seeds with minimal labor-side distortion.

5. Optional fallback: narrow stock-levy pilot (default-off unless needed)
- If Steps 3-4 are insufficient, trial very-late, low-rate levy activation with strong U3 relief floor.
- Expected outcome: incremental high-debt compression only; immediately reject if hard-fails regress.

6. Optional fallback: narrow surplus-target pilot (default-off unless needed)
- If still insufficient, trial very-late, low-intensity surplus target.
- Expected outcome: modest cap on late-stage deficits; reject on any hard-fail regression.

7. Validation and retention
- Run required verification commands plus strict anchor.
- Record final before/after debt/GDP seed values and hard-invariant status in notes.

## Risk Assessment

- Risk: debt hard-fail regression from overly aggressive fiscal tightening.
  - Mitigation: strict anchor after each behavioral change; immediate rollback of regressive slices.

- Risk: improved high-debt seeds worsen low-debt outlier (seed `789`) away from target.
  - Mitigation: prefer late activation thresholds and avoid globally high baseline pressure.

- Risk: labor realism drift from spending cuts.
  - Mitigation: retain U3 relief taper and floors; keep spending-side changes moderate.

- Risk: parameter retuning cannot resolve denominator-driven heterogeneity.
  - Mitigation: explicitly classify residual as cross-domain if bounded slices fail while hard floors remain intact.

## Validation Criteria

Per behavioral step:

1. `julia --project=. scripts/realism_scorecard/evaluate_anchor_gate.jl --strict`
2. Hard-fail seeds must remain `0/5`.
3. Debt/GDP seed distribution must not worsen materially (especially avoid new >1.1 or further collapse of low seed).

Final phase validation:

1. `julia --project=. scripts/scenarios/test_phase1_quick.jl`
2. `julia --project=. test/test_runtime_parameters.jl`
3. `julia --project=. test/test_baseline_regression.jl`
4. `CHECK=1 julia --project=. scripts/generate_parameter_reference.jl`
5. `julia --project=. scripts/realism_scorecard/evaluate_anchor_gate.jl --strict`

## Estimated Iterations

- 4-6 inner iterations:
  1. baseline + Step 3 slice
  2. Step 4 slice
  3. optional Step 5 or 6 fallback
  4. retention validation and documentation
