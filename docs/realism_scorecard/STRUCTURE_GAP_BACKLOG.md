# Structure Gap Backlog (Phase 5 Evidence Final)

Date: 2026-02-22  
Source decision: `docs/realism_scorecard/ANCHOR_PHASE_DECISION.md`  
Primary evidence:
- `docs/realism_scorecard/artifacts/anchor_gate/anchor_gate_summary.md` (generated `2026-02-22T23:05:08Z`)
- `docs/realism_scorecard/artifacts/structure_gap/structure_gap_coupling_matrix.md`

## Purpose

Finalize ranked structure candidates after completing all five Phase 5 diagnostic bundles, with classification-backed implementation order for Phase 6.

## Ranking Method

Ranking is evidence-weighted on:

1. Hard-fail dominance and P0 anchor blockage.
2. 5-seed closure failure under bounded gap-local probes.
3. Cross-domain coupling intensity from synthesis matrix.
4. Implementation complexity for a bounded first slice.

Complexity scale:
- `M`: medium (bounded redesign in existing rule paths).
- `L`: large (new mechanism/state-flow surfaces and wider registry touches).

## Current Baseline Gate Snapshot

- Gate verdict: `FAIL`
- Hard-fail seeds: `5/5`
- Hard-fail ids: `participation_state_impossible` (5/5), `debt_explosion` (4/5)
- Critical metrics below threshold: `3`
- Non-critical metrics below threshold: `8`

## Ranked Backlog (Evidence-Backed)

| Rank | Backlog ID | Gap mapping | Classification | Anchor/problem evidence | Expected impact | Complexity | Candidate owners | Phase 6 slice direction |
|---:|---|---|---|---|---|---|---|---|
| 1 | `sgap.fiscal_labor_stock_flow_coupling` | Gap 2 | `structure-limited` | Debt/labor joint closure remains `0/5` in every bounded fiscal scenario; debt explosion persists `24/25` scenario-seed runs. | Very high (P0 hard-fail relief) | `L` | `src/econsim/step_phases.jl`, `src/econsim/types/government.jl`, `src/econsim/markets/labor_market.jl` | Add decoupled, state-contingent fiscal stabilization control surface that can reduce debt pressure without collapsing labor support. |
| 2 | `sgap.credit_demand_supply_depth` | Gap 3 | `structure-limited` | Year-40 credit closure `0/5` in every scenario; best bounded lift limited (demand `+0.588%`, supply `+4.179%`) before spillovers. | High | `L` | `src/econsim/credit.jl`, `src/econsim/types/banking_sector.jl`, `src/econsim/dynamics/investment.jl` | Introduce segmented borrower-purpose channels and decoupled creation/destruction dynamics. |
| 3 | `sgap.firm_population_composition_churn` | Gap 4 | `structure-limited` | Year-40 firm closure `0/5`; mean active firms `289.817..444.900` vs anchor `13000..15500` under bounded scalar+cohort probes. | High | `L` | `src/econsim/dynamics/firm_dynamics.jl`, `src/econsim/initialize.jl` | Add composition-aware entry/exit viability states instead of global churn scalars. |
| 4 | `sgap.price_output_transmission` | Gap 5 | `structure-limited` | Joint inflation+nominal GDP+real GDP closure `0/5` in all scenarios; instability envelope persists under orthogonal probes. | High | `L` | `src/econsim/markets/goods_market.jl`, `src/econsim/dynamics/investment.jl`, `src/econsim/dynamics/inventory_dynamics.jl` | Add nominal-demand anchoring logic to stabilize price-output transmission. |
| 5 | `sgap.labor_transition_feasibility_rules` | Gap 1 | `rule-limited` | Participation impossible-state hard-fail appears in `25/25` labor scenario-seed runs (onset months `112..214`) despite transition-feasibility accounting. | Medium-high | `M` | `src/econsim/step.jl`, `src/econsim/markets/labor_market.jl`, `src/econsim/metrics.jl` | Redesign labor transition semantics and guardrails to prevent impossible LFPR states. |

## Dependency-Aware Execution Sequence

1. `sgap.fiscal_labor_stock_flow_coupling`
2. `sgap.credit_demand_supply_depth`
3. `sgap.firm_population_composition_churn`
4. `sgap.price_output_transmission`
5. `sgap.labor_transition_feasibility_rules`

## Entry Criteria For Next Phase 6 Slice

For rank 1 (`sgap.fiscal_labor_stock_flow_coupling`), implementation should begin only after:

1. Registry touch list is declared across `parameters`, `rules`, `entities`, `flows`, `invariants`, `evidence`.
2. New invariant candidates are specified before code changes.
3. Directionality expectations are specified before code changes.
