# Gap 4 Firm Composition Dependency Map

Generated: 2026-02-23T00:34:57Z

## Scope
- Tier: calibration (`20000` households, `920` firms)
- Seeds: `42,123,456,789,101112`
- Scenarios: `baseline`, `scalar_churn_up`, `scalar_churn_down`, `cohort_micro_entry_push`, `cohort_survival_guard`
- Monthly decomposition artifact: `docs/realism_scorecard/artifacts/structure_gap/firm_churn_decomposition_20260223T003152.csv`

## Firm Churn Decomposition (scenario means)
| scenario | axis | active_firms | entries | exits | net_change | exit_debt_insolvent | exit_chronic_micro | private_share | self_employed_share |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|
| baseline | baseline | 341.880 | 4.052 | 4.784 | -0.732 | 0.000 | 0.000 | 0.733 | 0.189 |
| scalar_churn_up | scalar | 368.608 | 4.975 | 5.609 | -0.635 | 0.000 | 0.000 | 0.743 | 0.182 |
| scalar_churn_down | scalar | 358.150 | 3.326 | 3.869 | -0.543 | 0.000 | 0.000 | 0.740 | 0.180 |
| cohort_micro_entry_push | cohort | 417.560 | 5.194 | 5.679 | -0.485 | 0.000 | 0.000 | 0.750 | 0.147 |
| cohort_survival_guard | cohort | 368.382 | 4.585 | 5.098 | -0.513 | 0.000 | 0.000 | 0.727 | 0.184 |

## Year-40 Firm Anchor Feasibility (`anchor.firm.establishment_count_proxy`)
- Anchor band: `13000..15500`
| scenario | seeds_in_band | mean_year40_active_firms |
|---|---:|---:|
| baseline | 0 | 250.317 |
| scalar_churn_up | 0 | 287.667 |
| scalar_churn_down | 0 | 267.700 |
| cohort_micro_entry_push | 0 | 334.900 |
| cohort_survival_guard | 0 | 345.500 |

## Cross-Domain Dependency Signals
| scenario | mean_debt_to_gdp | mean_u3 | mean_participation | mean_home_price_to_income | mean_bank_loans_stock |
|---|---:|---:|---:|---:|---:|
| baseline | 0.820 | 5.792 | 82.752 | 2.012 | 11458721.900 |
| scalar_churn_up | 0.854 | 4.839 | 84.630 | 1.877 | 10091609.366 |
| scalar_churn_down | 0.726 | 4.296 | 85.720 | 1.809 | 19015119.306 |
| cohort_micro_entry_push | 1.208 | 8.760 | 73.751 | 1.974 | 14025317.993 |
| cohort_survival_guard | 0.931 | 7.389 | 78.364 | 2.352 | 9457357.433 |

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
