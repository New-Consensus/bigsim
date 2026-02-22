# Phase 2 Evaluation Report (Anchor Calibration Pass)

Date: 2026-02-22  
Program: Historical Realism Long-Term Plan, Phase 2 (1986 anchor calibration)  
Primary evidence sources:
- `docs/ANCHOR_CALIBRATION_PASS_PLAN.md`
- `docs/realism_scorecard/artifacts/anchor_gate/anchor_gate_summary.md` (generated `2026-02-22T19:48:41Z`)
- `docs/realism_scorecard/ANCHOR_PHASE_DECISION.md`
- `docs/realism_scorecard/ANCHOR_GAP_REPORT.md`

## 1. Executive Summary

Phase 2 set out to close the 1986 anchor realism gaps using bounded, evidence-constrained parameter/rule tuning without breaking invariants or directionality. The loop executed 43+ documented sessions (47 session entries in the plan log) across labor, fiscal, housing, credit, firm structure/churn, and prices/output.

Bottom-line result: **Phase 2 did not pass the anchor gate**. Final anchor verdict remains **FAIL** on all 5 calibration seeds, with **5/5 hard-fail seeds**, **3 critical metrics below threshold**, and **8 non-critical metrics below threshold**. The tuning program found local improvements, but no retained configuration that closes critical anchors without cross-domain regression.

## 2. What Was Tried

Phase 2 domain loops were executed in planned order and then extended with additional bounded fiscal-labor stabilizer probes.

### Labor loop (Phase 2C #1)

Tuned areas and parameters/rules:
- `src/econsim/markets/labor_market.jl` private-sector hiring mechanics (`process_hiring!`)
- Labor-force transition overrides in `config/parameters.yaml` (caregiver flow rates)

Observed movement from baseline (Session 4):
- U3: `14.854 -> 13.696`
- Participation: `56.723 -> 58.157`
- U6-like: `50.856 -> 49.687`
- Nominal wage: `13.143 -> 12.816`

Status: improved directionally, still far off contract bands.

### Fiscal loop (Phase 2C #1 + follow-up probes)

Initial fiscal loop tuning:
- Transfer-program intensity overrides (`transfer` group) in `config/parameters.yaml`

Initial fiscal loop result (Session 5):
- Debt/GDP mean: `1.368 -> 1.017`
- `debt_explosion` hard-fail seeds: `5/5 -> 3/5`

Extended bounded fiscal-labor stabilizer probes (Sessions 32-43; 12 probe rounds, 24 candidates total):
- `stab_a`, `stab_b`: (`u3_response_gain`, `debt_brake_start`, `debt_brake_full`, `max_transfer_uplift`)
- `shape_a`, `shape_b`: (`u3_target`, `smoothing_months`)
- `brake_a`, `brake_b`: (`debt_brake_start`, `debt_brake_full`)
- `resp_a`, `resp_b`: (`u3_response_gain`, `max_transfer_uplift`)
- `pair_a`, `pair_b`: (`u3_target`, `max_transfer_uplift`)
- `smooth_a`, `smooth_b`: (`smoothing_months`, `max_transfer_uplift`)
- `mix_a`, `mix_b`: (`debt_brake_start`, `max_transfer_uplift`)
- `full_a`, `full_b`: (`debt_brake_full`, `max_transfer_uplift`)
- `gain_full_a`, `gain_full_b`: (`u3_response_gain`, `debt_brake_full`)
- `target_start_a`, `target_start_b`: (`u3_target`, `debt_brake_start`)
- `target_full_a`, `target_full_b`: (`u3_target`, `debt_brake_full`)
- `target_uplift_a`, `target_uplift_b`: (`u3_target`, `max_transfer_uplift`)

Status: no probe reduced hard-fail seed count below 5/5 in retained state.

### Housing loop (Phase 2C #1)

Tuned areas and parameters:
- `housing_market.base_appreciation: 0.05 -> 0.0495`

Result (Session 6):
- Homeownership pass fraction: `2/5 -> 4/5`
- Price-to-income pass fraction: stayed `4/5`, and max reduced `3.358 -> 2.444`

Status: strongest domain-level success during core Phase 2C.

### Credit loop (Phase 2C #1)

Tuned areas and candidate types:
- Credit spread
- Loan-capacity limits
- Debt amortization behavior
- Working-capital repayment rule variants

Result (Session 7):
- Aggressive credit-lift candidates improved loan stock but regressed housing guardrails.
- Lower-impact candidates produced no meaningful credit lift or regressed credit.
- No retained non-regressive setting.

Status: unresolved; persistent under-scaling remained.

### Firm structure/churn loops

Loop set #1 candidate:
- `entry_rate=0.0225`, `exit_loss_months=30`
- Firm proxy mean improved `6726.522 -> 7139.951` but guardrails regressed sharply (housing, debt/GDP, U3, bank loans).

Loop set #2 candidates:
- Candidate A: `entry_rate=0.0160`, `exit_loss_months=25`
- Candidate B: `entry_rate=0.0170`, `exit_loss_months=25`
- Additional sweep set: `0.0175/26`, `0.0185/27`, `0.0200/28`

Status: all rejected due to no pass-fraction improvement and/or broad guardrail regressions.

### Prices/output loop

Candidates tested:
- `prices_a`: `market.demand_price_elasticity=-0.35`, `pricing.target_markup=0.30`
- `prices_b`: `market.demand_price_elasticity=-0.30`, `pricing.target_markup=0.305`, `pricing.price_adjustment_speed_down=0.20`

Results:
- `prices_a`: inflation improved but still deflationary; output worsened; housing and firm guardrails regressed.
- `prices_b`: inflation improved but still below band; output overshot; U3/debt fell into implausible undershoot range.

Status: both rejected.

## 3. What Worked

Documented improvements that were real but insufficient:
- Labor first-pass improvements in U3/participation/U6-like/wage direction.
- Fiscal first-pass debt/GDP improvement and temporary `debt_explosion` reduction.
- Housing was the clearest success domain in core loop execution, reaching `4/5` pass on both housing anchors in retained state at that stage.
- Validation integrity held throughout (registry/schema/invariants/directionality/runtime tests remained green in retained runs).

## 4. What Did Not Work and Why

Cross-domain regression dominated outcomes:
- Changes that improved one miss typically worsened at least two other anchors.
- Firm and credit lift attempts repeatedly damaged housing/fiscal/labor guardrails.
- Price/output candidates either failed to close deflation or produced implausible macro states.
- Fiscal-labor stabilizer probes improved select means in isolated cases, but **never** reduced hard-fail seed count below 5/5.

Why parameter tuning alone failed in this pass:
- The misses are coupled through shared stock-flow channels (labor state, fiscal deficit/debt accumulation, demand/price feedback, and credit depth).
- Scalar knob adjustments moved the same coupled channels in conflicting directions.
- The current model topology lacks sufficient independent control surfaces to satisfy all anchor constraints simultaneously.

## 5. Current Anchor Gate State

Source: `docs/realism_scorecard/artifacts/anchor_gate/anchor_gate_results.json` (`generated_at: 2026-02-22T19:48:41.137`) and `anchor_gate_summary.md`.

Gate summary:
- Verdict: `FAIL`
- Hard-fail seeds: `5/5`
- Hard-fail IDs:
  - `participation_state_impossible` on all seeds
  - `debt_explosion` on seeds `42, 123, 456, 101112`
- Critical metric threshold failures: `3`
- Non-critical metric threshold failures: `8`

| Metric ID | Sim mean (min..max) | Target band | Pass fraction | Required | Threshold |
|---|---|---|---:|---:|---|
| `anchor.labor.unemployment_u3` | `12.704` (`9.948..13.971`) | `6.3..7.7` | `0/5` (`0.000`) | `0.800` | FAIL |
| `anchor.labor.participation` | `58.123` (`56.845..60.562`) | `64.5..66.0` | `0/5` (`0.000`) | `0.800` | FAIL |
| `anchor.fiscal.debt_to_gdp` | `1.131` (`0.873..1.219`) | `0.40..0.52` | `0/5` (`0.000`) | `0.800` | FAIL |
| `anchor.credit.bank_loans_stock` | `82.213` (`75.989..88.518`) | `430..600` | `0/5` (`0.000`) | `0.600` | FAIL |
| `anchor.firm.establishment_count_proxy` | `6652.081` (`6224.445..7075.916`) | `13000..15500` | `0/5` (`0.000`) | `0.600` | FAIL |
| `anchor.housing.homeownership_rate` | `63.694` (`62.712..64.837`) | `62.5..65.0` | `5/5` (`1.000`) | `0.600` | PASS |
| `anchor.housing.price_to_income_proxy` | `2.301` (`1.621..2.587`) | `1.4..2.3` | `1/5` (`0.200`) | `0.600` | FAIL |
| `anchor.labor.nominal_hourly_wage` | `12.902` (`11.809..14.006`) | `8.0..9.8` | `0/5` (`0.000`) | `0.600` | FAIL |
| `anchor.labor.unemployment_u6_like` | `49.133` (`45.356..50.611`) | `9.5..13.5` | `0/5` (`0.000`) | `0.600` | FAIL |
| `anchor.output.nominal_gdp_level` | `3336.588` (`2963.045..3629.079`) | `4300..4850` | `0/5` (`0.000`) | `0.600` | FAIL |
| `anchor.output.real_gdp_level` | `6822.292` (`6124.393..7358.931`) | `8200..9500` | `0/5` (`0.000`) | `0.600` | FAIL |
| `anchor.prices.inflation_yoy` | `-3.966` (`-4.659..-3.578`) | `1.0..3.2` | `0/5` (`0.000`) | `0.600` | FAIL |

## 6. Root Cause Analysis

Observed structural symptoms:
- Labor participation and unemployment co-miss with impossible-state hard-fails across all seeds.
- Fiscal debt pressure remains above anchor band despite multiple debt-brake/transfer-response combinations.
- Credit stock and firm-count proxy remain deeply under-scale and resist bounded lift without collateral damage.
- Deflation and output under-scaling persist together, indicating unstable nominal-demand/price-output transmission.

Structural diagnosis (from Phase 2 evidence):
1. **Labor-state representation is over-constrained**: participation/unemployment transitions produce recurrent impossible-state flags under attempted calibration.
2. **Fiscal stock-flow control is not sufficiently state-contingent**: transfer and brake knobs alone cannot stabilize debt while supporting labor participation.
3. **Credit depth is structurally shallow**: demand and underwriting pathways are too weak to reach historical loan-stock scale.
4. **Firm population dynamics are under-specified**: global entry/exit scalars do not create realistic establishment scaling under existing guardrails.
5. **Price-output transmission lacks robust nominal anchor behavior**: attempts to end deflation either fail or overshoot into implausible macro states.

## 7. Lessons Learned

1. Bounded scalar tuning is effective for local correction, not for resolving coupled structural misses.
2. Cross-domain guardrails are correctly preventing false wins; they exposed real coupling constraints.
3. The anchor gate and hard-fail diagnostics are working as intended and should remain strict.
4. Housing responsiveness indicates some mechanisms are calibratable; the failure is selective, not universal.
5. The remaining misses are not independent; sequencing must prioritize shared structure channels before additional path fitting.

## 8. Recommendation

Proceed to **Phase 5 (Structure Gap Diagnosis)** before any Phase 3 path-calibration work.

Rationale:
- Phase 2 tuning exhausted bounded, evidence-plausible parameter/rule sweeps across all domains.
- Critical anchors and hard-fail conditions persist on all seeds.
- Additional tuning without structure diagnosis is likely to continue cycling through regressions.

Decision alignment:
- Consistent with `docs/realism_scorecard/ANCHOR_PHASE_DECISION.md` handoff recommendation.
- Next required artifact is an executable Phase 5 diagnosis plan that can be run autonomously in Ralph loops.
