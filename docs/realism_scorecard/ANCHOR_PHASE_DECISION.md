# Anchor Phase 2 Decision

Date: 2026-02-22  
Plan: `docs/ANCHOR_CALIBRATION_PASS_PLAN.md` (Phase 2E)  
Scope: Decision gate after bounded Phase 2C domain loops.

## Decision

Decision: **handoff to Phase 5 structure-gap diagnosis** before any Phase 3 path-calibration work.

Rationale: all bounded domain loops were executed at calibration tier (`N_HOUSEHOLDS=20000`, `N_FIRMS=920`, seeds `42,123,456,789,101112`), but critical anchors and multiple major P1 anchors remain outside contract bands in all seeds. Candidate settings that improve one miss typically create unacceptable cross-domain regressions or implausible states.

## Current Retained Baseline Evidence

Source: `docs/realism_scorecard/artifacts/anchor_gate/anchor_gate_results.json` generated `2026-02-22T18:05:11.096`.

- Gate verdict: `FAIL`
- Hard-fail seeds: `5/5`
- Hard-fail ids: `participation_state_impossible`, `debt_explosion` on every seed
- Critical metric failures: `3`
- Non-critical metric failures: `7`

### Critical Metrics (P0)

| Metric | Mean (min..max) | Band | Pass fraction |
|---|---|---|---|
| `anchor.labor.unemployment_u3` | `12.659` (`11.544..13.954`) | `6.3..7.7` | `0/5` |
| `anchor.labor.participation` | `59.014` (`58.221..59.716`) | `64.5..66.0` | `0/5` |
| `anchor.fiscal.debt_to_gdp` | `1.080` (`0.979..1.137`) | `0.40..0.52` | `0/5` |

### Persistent P1 Misses

- `anchor.credit.bank_loans_stock`: mean `90.565` vs band `430..600`, pass `0/5`
- `anchor.firm.establishment_count_proxy`: mean `6726.522` vs band `13000..15500`, pass `0/5`
- `anchor.prices.inflation_yoy`: mean `-4.046` vs band `1.0..3.2`, pass `0/5`
- `anchor.output.real_gdp_level`: mean `6785.653` vs band `8200..9500`, pass `0/5`
- `anchor.output.nominal_gdp_level`: mean `3313.902` vs band `4300..4850`, pass `0/5`
- `anchor.labor.nominal_hourly_wage`: mean `12.569` vs band `8.0..9.8`, pass `0/5`
- `anchor.labor.unemployment_u6_like`: mean `48.354` vs band `9.5..13.5`, pass `0/5`

### Metrics Currently Passing

- `anchor.housing.homeownership_rate`: pass `4/5`
- `anchor.housing.price_to_income_proxy`: pass `4/5`

## Escalation Condition Evaluation (Phase 2E)

1. Critical anchor metrics still fail unless implausible settings are used: **TRUE**
- Prices/output candidate runs that moved inflation/output toward targets produced implausible unemployment and debt outcomes (`U3` and debt/GDP undershoot) or severe cross-domain regressions.

2. Directionality expectations repeatedly violated by required adjustments: **NOT PROVEN**
- Registry directionality tests remained green in retained baseline validation cycles.
- However, bounded candidate tuning repeatedly produced unacceptable trade-offs across domains.

3. Invariant-safe runs still cannot match anchor bands: **TRUE**
- Full validation suites stayed green, yet critical anchors and major P1 anchors remained out of band at retained baseline.

## Domain Outcome Summary From Bounded Loops

- Labor loop: improved means but remained far from contract bands.
- Fiscal loop: debt/GDP improved versus early baseline but still above target and hard-fail debt pressure persisted.
- Housing loop: achieved `4/5` pass on both housing anchors.
- Credit loop: no non-regressive lift retained; credit stayed deeply under-band.
- Firm loop: candidate sweeps failed guardrails or failed to improve pass fraction.
- Prices/output loop: candidates either worsened guardrails or overshot into implausible macro states.

## Handoff Recommendation

Proceed to Phase 5 structure-gap diagnosis with priority backlog:

1. Joint labor-force participation and unemployment mechanism realism (including underemployment representation).
2. Fiscal stock-flow channel structure behind persistent debt pressure.
3. Credit demand/supply structure producing chronic loan-stock under-scaling.
4. Firm composition/churn structure linked to establishment-count proxy under-scaling.
5. Price-output transmission structure that avoids simultaneous deflation and output under-scaling at baseline.

Phase 3 path calibration should resume only after Phase 5 produces a bounded structure slice plan for the highest-impact gaps above.
