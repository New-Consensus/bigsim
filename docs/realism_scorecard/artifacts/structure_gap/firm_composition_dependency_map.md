# Gap 4 Firm Composition Dependency Map

Generated: 2026-02-22T22:54:18Z

## Scope
- Tier: calibration (`20000` households, `920` firms)
- Seeds: `42,123,456,789,101112`
- Scenarios: `baseline`, `scalar_churn_up`, `scalar_churn_down`, `cohort_micro_entry_push`, `cohort_survival_guard`
- Monthly decomposition artifact: `docs/realism_scorecard/artifacts/structure_gap/firm_churn_decomposition_20260222T225120.csv`

## Firm Churn Decomposition (scenario means)
| scenario | axis | active_firms | entries | exits | net_change | exit_debt_insolvent | exit_chronic_micro | private_share | self_employed_share |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|
| baseline | baseline | 356.706 | 4.430 | 4.803 | -0.373 | 0.000 | 0.000 | 0.736 | 0.180 |
| scalar_churn_up | scalar | 392.710 | 5.340 | 5.796 | -0.456 | 0.000 | 0.000 | 0.741 | 0.173 |
| scalar_churn_down | scalar | 368.527 | 3.850 | 4.361 | -0.511 | 0.000 | 0.000 | 0.752 | 0.173 |
| cohort_micro_entry_push | cohort | 401.321 | 5.205 | 5.647 | -0.442 | 0.000 | 0.000 | 0.733 | 0.152 |
| cohort_survival_guard | cohort | 365.563 | 4.411 | 4.957 | -0.546 | 0.000 | 0.000 | 0.744 | 0.177 |

## Year-40 Firm Anchor Feasibility (`anchor.firm.establishment_count_proxy`)
- Anchor band: `13000..15500`
| scenario | seeds_in_band | mean_year40_active_firms |
|---|---:|---:|
| baseline | 0 | 402.817 |
| scalar_churn_up | 0 | 444.900 |
| scalar_churn_down | 0 | 289.817 |
| cohort_micro_entry_push | 0 | 320.683 |
| cohort_survival_guard | 0 | 348.383 |

## Cross-Domain Dependency Signals
| scenario | mean_debt_to_gdp | mean_u3 | mean_participation | mean_home_price_to_income | mean_bank_loans_stock |
|---|---:|---:|---:|---:|---:|
| baseline | 0.873 | 5.688 | 82.894 | 1.875 | 9269397.051 |
| scalar_churn_up | 1.015 | 7.574 | 78.477 | 2.224 | 8330573.547 |
| scalar_churn_down | 0.660 | 4.589 | 85.334 | 1.804 | 19966837.510 |
| cohort_micro_entry_push | 1.106 | 7.833 | 76.067 | 1.976 | 13281319.322 |
| cohort_survival_guard | 0.926 | 6.978 | 80.102 | 2.052 | 7586508.529 |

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
