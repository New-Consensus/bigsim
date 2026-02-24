# Gap 4 Firm Composition Dependency Map

Generated: 2026-02-24T02:02:20Z

## Scope
- Tier: calibration (`20000` households, `920` firms)
- Seeds: `42,123,456,789,101112`
- Scenarios: `baseline`, `scalar_churn_up`, `scalar_churn_down`, `cohort_micro_entry_push`, `cohort_survival_guard`
- Monthly decomposition artifact: `docs/realism_scorecard/artifacts/structure_gap/firm_churn_decomposition_20260224T015222.csv`

## Firm Churn Decomposition (scenario means)
| scenario | axis | active_firms | entries | exits | net_change | exit_debt_insolvent | exit_chronic_micro | private_share | self_employed_share |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|
| baseline | baseline | 636.125 | 10.663 | 9.615 | 1.048 | 0.000 | 0.113 | 0.714 | 0.195 |
| scalar_churn_up | scalar | 803.643 | 19.550 | 18.222 | 1.328 | 0.000 | 0.210 | 0.777 | 0.132 |
| scalar_churn_down | scalar | 510.526 | 5.312 | 4.605 | 0.707 | 0.000 | 0.015 | 0.699 | 0.214 |
| cohort_micro_entry_push | cohort | 793.126 | 15.232 | 13.745 | 1.487 | 0.000 | 0.297 | 0.800 | 0.113 |
| cohort_survival_guard | cohort | 683.942 | 14.453 | 13.205 | 1.248 | 0.000 | 0.098 | 0.787 | 0.122 |

## Year-40 Firm Anchor Feasibility (`anchor.firm.establishment_count_proxy`)
- Anchor band: `13000..15500`
| scenario | seeds_in_band | mean_year40_active_firms |
|---|---:|---:|
| baseline | 0 | 1121.617 |
| scalar_churn_up | 0 | 1238.850 |
| scalar_churn_down | 0 | 799.150 |
| cohort_micro_entry_push | 0 | 1275.900 |
| cohort_survival_guard | 0 | 1086.950 |

## Cross-Domain Dependency Signals
| scenario | mean_debt_to_gdp | mean_u3 | mean_participation | mean_home_price_to_income | mean_bank_loans_stock |
|---|---:|---:|---:|---:|---:|
| baseline | 0.736 | 2.436 | 78.743 | 3.118 | 10208041.816 |
| scalar_churn_up | 0.619 | 2.007 | 79.671 | 3.273 | 8143229.756 |
| scalar_churn_down | 0.659 | 2.459 | 77.576 | 3.590 | 9267347.633 |
| cohort_micro_entry_push | 0.733 | 2.474 | 78.271 | 3.613 | 8150195.360 |
| cohort_survival_guard | 0.628 | 1.911 | 79.835 | 2.987 | 7781541.170 |

## Classification
- **Gap 4 classification: `structure-limited`**.

Rationale:
1. Both global-scalar and cohort-style bounded probes fail to move firm-count scale anywhere near anchor closure across all seeds.
2. Global scalar entry/exit shifts do not close seed-level feasibility.
3. Cohort-style startup/survival shifts alter churn composition but still fail to close Year-40 establishment scale.

## Code-Path Map
- `src/econsim/dynamics/firm_dynamics.jl`: `identify_bankrupt_firms`, `process_firm_exits!`, `can_create_new_firm`, `process_firm_entry!`.
- `src/econsim/initialize.jl`: `generate_sector_firms` and initial sector composition.
- `src/econsim/metrics.jl`: `collect_metrics` (`active_firm_count`, sector firm counts, employment linkage).
- `src/econsim/step_phases.jl`: placement of firm dynamics inside macro stock-flow pipeline.

## Phase 6 Implication
- Candidate slice: composition-aware entry/exit structure with sector/cohort-specific viability states, replacing global scalar churn controls.
