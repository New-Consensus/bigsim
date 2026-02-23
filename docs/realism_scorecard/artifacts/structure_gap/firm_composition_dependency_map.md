# Gap 4 Firm Composition Dependency Map

Generated: 2026-02-23T01:42:15Z

## Scope
- Tier: calibration (`20000` households, `920` firms)
- Seeds: `42,123,456,789,101112`
- Scenarios: `baseline`, `scalar_churn_up`, `scalar_churn_down`, `cohort_micro_entry_push`, `cohort_survival_guard`
- Monthly decomposition artifact: `docs/realism_scorecard/artifacts/structure_gap/firm_churn_decomposition_20260223T013920.csv`

## Firm Churn Decomposition (scenario means)
| scenario | axis | active_firms | entries | exits | net_change | exit_debt_insolvent | exit_chronic_micro | private_share | self_employed_share |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|
| baseline | baseline | 397.103 | 3.410 | 4.136 | -0.726 | 0.000 | 0.000 | 0.653 | 0.262 |
| scalar_churn_up | scalar | 417.084 | 3.816 | 4.270 | -0.454 | 0.000 | 0.000 | 0.686 | 0.246 |
| scalar_churn_down | scalar | 381.216 | 2.484 | 3.131 | -0.647 | 0.000 | 0.000 | 0.708 | 0.215 |
| cohort_micro_entry_push | cohort | 435.542 | 5.044 | 5.321 | -0.277 | 0.000 | 0.000 | 0.723 | 0.172 |
| cohort_survival_guard | cohort | 386.356 | 3.163 | 3.892 | -0.729 | 0.000 | 0.000 | 0.679 | 0.249 |

## Year-40 Firm Anchor Feasibility (`anchor.firm.establishment_count_proxy`)
- Anchor band: `13000..15500`
| scenario | seeds_in_band | mean_year40_active_firms |
|---|---:|---:|
| baseline | 0 | 325.717 |
| scalar_churn_up | 0 | 439.600 |
| scalar_churn_down | 0 | 331.517 |
| cohort_micro_entry_push | 0 | 477.967 |
| cohort_survival_guard | 0 | 312.983 |

## Cross-Domain Dependency Signals
| scenario | mean_debt_to_gdp | mean_u3 | mean_participation | mean_home_price_to_income | mean_bank_loans_stock |
|---|---:|---:|---:|---:|---:|
| baseline | 1.175 | 10.736 | 71.419 | 2.287 | 11736386.428 |
| scalar_churn_up | 1.203 | 10.100 | 73.181 | 2.380 | 10885031.098 |
| scalar_churn_down | 1.256 | 10.750 | 70.733 | 2.234 | 19832067.022 |
| cohort_micro_entry_push | 1.300 | 10.555 | 70.785 | 2.074 | 14550936.315 |
| cohort_survival_guard | 1.308 | 12.561 | 67.823 | 2.590 | 8758678.394 |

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
