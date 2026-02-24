# Phase 9: Cross-Seed Regime Convergence — Implementation Plan

## Current State Analysis

- Former Phase 9 (parameter calibration pass) is closed as Partial with known residual after 8 bounded iterations and no retainable calibration improvements.
- Cross-seed regime bifurcation is large enough to invalidate parameter-only retention confidence:
  - U3 dispersion: `1.9%..13.8%`
  - Nominal GDP dispersion: `$2.6T..$6.4T` scale-equivalent
- Universal mechanism biases persist across all seeds:
  - Inflation remains deflationary (`-2.5%..-5.6%`) vs anchor target band (`+1.0%..+3.2%`)
  - Homeownership remains overshot (`+8..+10pp`)
- Conclusion: bounded parameter tuning is currently blocked by structural dynamics and seed-sensitive tipping points.

## Approach

Phase 9 is diagnosis-first and mechanism-focused:

1. Reproduce and classify seed regimes with deterministic diagnostics.
2. Identify the specific transition points and feedback loops that split seeds into divergent labor/debt/output states.
3. Design narrow structural interventions for each universal mechanism bias (deflation, homeownership overshoot) and for bifurcation drivers.
4. Validate each retained structural change against cross-seed dispersion reduction and hard invariants.
5. Defer all broad parameter retuning to Phase 9.5 after convergence criteria are met.

## Steps

1. Regime map and bifurcation diagnostics
- Build a seed-regime profiling artifact for the calibration seed set, including trajectory snapshots around divergence windows.
- Partition seeds into regime classes (tight labor, slack labor, mixed/transition).
- Expected outcome: reproducible regime taxonomy with explicit bifurcation timing.

2. Tipping-point mechanism tracing
- Instrument labor-market and firm-entry/exit transitions to locate discontinuities and strong nonlinearities.
- Trace debt/GDP denominator collapse pathways by seed class (output-side vs debt-side contribution).
- Expected outcome: ranked list of mechanism-level bifurcation drivers with code-level loci.

3. Universal deflation bias diagnosis (structure, not scalar tuning)
- Decompose price/wage/demand transmission by seed class to identify persistent downward-price pressure sources.
- Test hypothesis-level structural alternatives in bounded toggles (without broad global retuning).
- Expected outcome: at least one retained mechanism adjustment that reduces universal deflation pressure directionally.

4. Universal homeownership overshoot diagnosis (mechanism)
- Trace ownership transitions, affordability checks, and housing stock/flow constraints to locate overshoot path.
- Evaluate mechanism-level fixes (eligibility/transition/stock-friction structure), not simple target overrides.
- Expected outcome: at least one retained mechanism adjustment that moves homeownership toward anchor band directionally across seeds.

5. Cross-seed convergence package
- Combine retained structural fixes from steps 2-4 into a minimal package.
- Re-run strict anchor diagnostics to evaluate dispersion reduction and regime convergence.
- Expected outcome: narrower cross-seed dispersion on U3, nominal GDP, and debt/GDP with no new hard-fail conditions.

6. Phase handoff criteria for Phase 9.5
- Freeze a convergence baseline artifact and document what changed structurally.
- Define bounded calibration corridors that are now safe to explore in Phase 9.5.
- Expected outcome: explicit go/no-go criteria for re-entering parameter calibration.

## Risk Assessment

- Structural coupling risk: targeted mechanism changes may move multiple domains in opposite directions.
- Identification risk: false attribution of bifurcation cause can waste iterations and mask root drivers.
- Throughput risk: seed-wise structural diagnostics are expensive; instrumentation must stay focused.
- Retention risk: improvements in one regime class may regress another unless convergence is measured explicitly.

## Validation Criteria

- Regime reproducibility:
  - Same `(params, seed)` must reproduce identical regime classification and anchor-window signatures.

- Convergence indicators:
  - Cross-seed spread narrows meaningfully for U3, nominal GDP, and debt/GDP versus Phase 9 closeout baseline.
  - No universal deflation across all seeds after retained structural adjustments.
  - Homeownership overshoot directionally reduced across the majority of seeds.

- Invariant safety:
  - Hard invariants 9-12 remain pass (money, labor, goods, flow-of-funds consistency).

- Phase-gate criterion:
  - Structural convergence evidence is sufficient to justify resuming calibration in Phase 9.5.

## Estimated Iterations

- Expected inner-loop iterations for Phase 9: `6-10`
- Iteration 1 target: regime map + tipping-point instrumentation plan + first diagnostic artifact.
