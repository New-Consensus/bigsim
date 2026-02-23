# Phase 5: Price-Output Transmission Stabilization — Implementation Plan

## Current State Analysis

Baseline strict anchor run (`2026-02-23T20:31:49.140`) remains `FAIL` with `0/12` metrics passing and `4/5` hard-fail seeds (`debt_explosion`).  
Phase-5 target metrics are all `0/5` pass fraction:

- `anchor.prices.inflation_yoy`
- `anchor.output.nominal_gdp_level`
- `anchor.output.real_gdp_level`

Observed seed pattern is bifurcated, not one-directional:

- Some seeds overshoot output levels while inflation remains too low.
- Others remain in deep deflation with nominal and real GDP undershoot.

Existing structure-gap evidence already classifies this as `structure-limited` under bounded probes, so pure scalar tuning is unlikely to close the gap.

## Approach

Implement structural repairs that tighten the same-step coupling between:

1. realized demand,
2. inventory state and production response,
3. markup/price adjustment,
4. demand recirculation channels that currently bypass core clearing pressure.

This approach is preferred over parameter-only tuning because diagnostics show no joint closure under bounded orthogonal perturbations, and current failure mode includes instability between deflation and overshoot.

## Specific Structural Repairs Proposed

1. Goods-market payment/revenue consistency hardening
- Ensure recorded private-sector sales revenue does not exceed realized payer debits in the same step.
- Keep existing consumption-floor intent but route any non-funded component through explicit tracked flow fields instead of implicit residuals.
- Rationale: remove ambiguous nominal leakage and strengthen reliable demand signal for pricing/inventory responses.

2. Integrate post-clearing demand channels with inventory/price signal path
- Rework investment/contract/maintenance/overhead demand additions so they contribute coherently to the same demand-pressure state used by inventory and markup logic.
- Preserve accounting and avoid double-depletion of inventory for to-order/service flows, but expose an explicit effective-demand pressure metric.
- Rationale: currently these channels can raise revenue without equivalent contemporaneous quantity pressure.

3. Tighten production-response coupling to realized demand pressure
- Add bounded blending of expected demand with recent realized sales pressure when setting production target and/or expected-demand updates.
- Keep smoothing to avoid whiplash, but reduce one-step lag amplification between market clear and inventory controller.
- Rationale: current lag structure can create oscillatory under/overshoot regime shifts.

4. Stabilize markup-price response around explicit nominal-demand anchor
- Keep mean reversion and asymmetric stickiness, but add bounded state-aware damping:
  - reduce markup-upward pressure when demand weakness is broad and persistent,
  - reduce aggressive markdown drift during temporary inventory spikes when nominal demand is already weak.
- Rationale: avoid self-reinforcing deflation loops without forcing inflation mechanically.

5. Add diagnostics/tests for transmission closure
- Add assertions/tests for:
  - household debit vs private revenue consistency in goods-market phase envelope,
  - effective-demand pressure trace behavior under seeded runs,
  - boundedness of markup/price adjustments.
- Rationale: Phase 5 needs repeatable mechanistic diagnostics, not only end-state macro metrics.

## Steps

1. Build transmission diagnostics scaffolding (no behavior change first)
- Add step-level trace fields for effective demand pressure and payment/revenue closure residuals.
- Expected outcome: can verify where signal is lost before changing behavior.

2. Repair goods-market accounting path
- Implement explicit handling for any gap between intended consumption and realized payment.
- Expected outcome: no untracked nominal gap in household-demand clearing.

3. Reconcile appended demand channels with pressure signals
- Introduce unified demand-pressure aggregation used by production/pricing.
- Expected outcome: investment/government/housing recirculation affects quantity/price pressure coherently.

4. Adjust production/inventory coupling
- Blend expected demand with realized pressure under bounded smoothing.
- Expected outcome: reduced lag-driven oscillation and better output response stability.

5. Adjust markup/price coupling
- Add bounded state-contingent damping around demand weakness/excess.
- Expected outcome: less persistent deflation in weak-demand regimes without overshoot in strong-demand regimes.

6. Add/refresh tests and diagnostics
- Update inventory/goods-market tests to match current implementation behavior and new invariants.
- Expected outcome: regression coverage for new transmission mechanics.

7. Validate and retain
- Run required command set + strict anchor gate + hard invariants after each major step.
- Expected outcome: improved inflation/nominal-GDP/real-GDP pass fractions with no new hard-invariant failures.

## Risk Assessment

1. Risk: Inflation overshoot while fixing deflation
- Why: stronger nominal anchoring can overcorrect in already-hot seeds.
- Mitigation: bounded damping, seed-batch validation, no one-seed retention.

2. Risk: Reduced output via over-conservative demand consistency enforcement
- Why: stricter payment/revenue closure may remove implicit demand support.
- Mitigation: preserve explicit consumption-floor policy through tracked channels instead of deleting support.

3. Risk: Inventory/production whiplash
- Why: tighter coupling can increase short-cycle oscillation if smoothing is too weak.
- Mitigation: capped response coefficients and lag-aware blending.

4. Risk: Cross-phase regressions (debt/labor)
- Why: GDP denominator and fiscal ratios are highly coupled to Phase 5 behavior.
- Mitigation: run full strict anchor and hard invariant checks after each major change; reject changes that worsen hard-fail profile.

5. Risk: Scope creep into Phase 6/7 mechanisms
- Why: credit depth and firm-count misses are adjacent.
- Mitigation: defer credit/firms structural redesign; only touch their interfaces as required for Phase 5 transmission consistency.

## Validation Criteria

1. Hard invariants (must remain clean)
- No new failures in conservation/consistency invariants.
- `debt_explosion` may remain initially but must not worsen by retained changes.

2. Required verification set (AGENTS)
- `julia --project=. scripts/scenarios/test_phase1_quick.jl`
- `julia --project=. test/test_runtime_parameters.jl`
- `julia --project=. test/test_baseline_regression.jl`
- `CHECK=1 julia --project=. scripts/generate_parameter_reference.jl`

3. Phase target gate checks
- `julia --project=. scripts/realism_scorecard/evaluate_anchor_gate.jl --strict`
- Monitor specifically:
  - `anchor.prices.inflation_yoy`
  - `anchor.output.nominal_gdp_level`
  - `anchor.output.real_gdp_level`

4. Diagnostic stability checks
- `julia --project=. scripts/realism_scorecard/structure_gap/diagnose_gap5_price_output.jl`
- Confirm reduced time in deflation-slump/overshoot regions and improved seed-level joint feasibility.

## Estimated Iterations

6-7 inner-loop iterations:

1. Diagnostic scaffolding and accounting trace
2. Goods-market payment/revenue consistency repair
3. Demand-channel integration into pressure metrics
4. Production/inventory coupling update
5. Markup-price stabilization update
6. Test/diagnostic hardening
7. Full validation and retention decision
