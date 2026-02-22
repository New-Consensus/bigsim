# Structure Gap Backlog (Phase 5 Kickoff)

Date: 2026-02-22  
Source decision: `docs/realism_scorecard/ANCHOR_PHASE_DECISION.md`  
Primary evidence: `docs/realism_scorecard/artifacts/anchor_gate/anchor_gate_results.json` (`generated_at: 2026-02-22T18:05:11.096`)

## Purpose

Rank unresolved realism misses that persisted through bounded Phase 2 tuning and require structure-gap diagnosis before Phase 3 path calibration.

## Ranking Method

Ranking uses:

1. Anchor severity and hard-fail relevance (`P0` and hard-fail coupling first).
2. Cross-domain coupling (how many domains regress when tuning the metric).
3. Residual miss magnitude at retained baseline.
4. Estimated implementation complexity for a first bounded structure slice.

Complexity scale:

- `M`: medium (bounded extension in existing rule paths).
- `L`: large (new mechanism + new state/flow coupling).

## Retained Baseline Snapshot

- Gate verdict: `FAIL`
- Hard-fail seeds: `5/5`
- Hard-fail ids on all seeds: `participation_state_impossible`, `debt_explosion`
- Critical metrics below threshold: `3`
- Non-critical metrics below threshold: `7`

## Ranked Backlog

| Rank | Backlog ID | Problem statement | Anchor evidence (mean, pass) | Expected impact | Complexity | Candidate owners | Initial slice hypothesis |
|---:|---|---|---|---|---|---|---|
| 1 | `sgap.fiscal_labor_stock_flow_coupling` | Fiscal and labor-state hard-fails co-occur across all seeds; bounded parameter/rule moves improved one side but created multi-domain regressions. | `anchor.fiscal.debt_to_gdp=1.080` (`0/5`, band `0.40..0.52`), `anchor.labor.participation=59.014` (`0/5`, band `64.5..66.0`), `anchor.labor.unemployment_u3=12.659` (`0/5`, band `6.3..7.7`) | Unblocks all P0 anchors and removes persistent hard-fail pressure. | `L` | Fiscal + labor backbone (`src/econsim/step_phases.jl`, `src/econsim/types/government.jl`, `src/econsim/markets/labor_market.jl`) | Add explicit fiscal stabilization regime with bounded automatic adjustment channel linked to labor slack, instead of static transfer intensity only. |
| 2 | `sgap.credit_demand_supply_depth` | Loan stock remains deeply under-band after bounded credit tuning, with improvements tending to hurt housing/fiscal guardrails. | `anchor.credit.bank_loans_stock=90.565` (`0/5`, band `430..600`) | High impact on investment, firm scaling, and output level realism. | `L` | Credit/banking (`src/econsim/credit.jl`, `src/econsim/types/banking_sector.jl`) | Introduce segmented credit demand and underwriting queues (working-capital vs household credit) with bounded supply constraints. |
| 3 | `sgap.firm_population_composition_churn` | Establishment-count proxy remains far below band; bounded entry/exit sweeps improved count only with unacceptable side effects. | `anchor.firm.establishment_count_proxy=6726.522` (`0/5`, band `13000..15500`) | Medium-high impact on labor matching, output capacity, and credit demand channels. | `M` | Firm dynamics/init (`src/econsim/dynamics/firm_dynamics.jl`, `src/econsim/initialize.jl`) | Add composition-aware entry cohorts and differentiated exit conditions instead of single global entry/exit knobs. |
| 4 | `sgap.price_output_transmission` | Baseline remains deflationary and under-output; candidate price/markup sweeps either regressed guardrails or overshot into implausible macro states. | `anchor.prices.inflation_yoy=-4.046` (`0/5`, band `1.0..3.2`), `anchor.output.real_gdp_level=6785.653` (`0/5`, band `8200..9500`), `anchor.output.nominal_gdp_level=3313.902` (`0/5`, band `4300..4850`) | High impact on macro realism and path dynamics stability. | `L` | Goods/output (`src/econsim/markets/goods_market.jl`, `src/econsim/dynamics/investment.jl`) | Add an explicit nominal-demand anchor and price-setting floor logic to prevent persistent deflation spirals at baseline. |
| 5 | `sgap.labor_underemployment_representation` | U6-like underutilization remains extreme even after bounded labor tuning, suggesting missing underemployment structure. | `anchor.labor.unemployment_u6_like=48.354` (`0/5`, band `9.5..13.5`) | Medium impact, but needed for labor quality realism and policy sensitivity. | `M` | Labor/search (`src/econsim/markets/labor_market.jl`, `src/econsim/markets/job_search.jl`) | Add explicit part-time/underemployed agent state to separate slack intensity from binary employment status. |

## Sequencing Recommendation

1. Start with `sgap.fiscal_labor_stock_flow_coupling` because it is directly tied to all-seed hard-fails and all P0 misses.
2. Run `sgap.credit_demand_supply_depth` second to support firm and output scaling.
3. Address `sgap.firm_population_composition_churn` and `sgap.price_output_transmission` as coordinated slices because both couple strongly to labor and credit.
4. Land `sgap.labor_underemployment_representation` after core labor-state stabilization, unless it blocks Phase 3 metric contract updates earlier.

## Entry Criteria For First Phase 6 Slice

For `sgap.fiscal_labor_stock_flow_coupling`, start implementation only after:

1. Registry object touch-list is enumerated across parameters/rules/entities/flows/invariants/evidence.
2. At least one new invariant candidate is defined for the added stabilization channel.
3. Directionality expectations are written for the new mechanism before code edits.
