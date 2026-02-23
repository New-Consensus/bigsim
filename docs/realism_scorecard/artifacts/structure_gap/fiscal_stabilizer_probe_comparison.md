# Gap 2 Fiscal Stabilizer Probe Comparison

Generated: 2026-02-23T01:25:35Z

## Scope
- Tier: calibration (`20000` households, `920` firms)
- Seeds: `42,123,456,789,101112`
- Scenarios: `baseline`, `stab_gain_uplift_a`, `brake_earlier_a`, `target_uplift_a`, `shape_smoothing_fast`
- Monthly decomposition artifact: `docs/realism_scorecard/artifacts/structure_gap/fiscal_debt_flow_decomposition_20260223T012250.csv`

## Debt-Explosion Onset
| scenario | seed | first_debt_explosion_month |
|---|---:|---:|
| baseline | 42 | 36 |
| baseline | 123 | 36 |
| baseline | 456 | 40 |
| baseline | 789 | 35 |
| baseline | 101112 | 38 |
| stab_gain_uplift_a | 42 | 36 |
| stab_gain_uplift_a | 123 | 35 |
| stab_gain_uplift_a | 456 | 45 |
| stab_gain_uplift_a | 789 | 34 |
| stab_gain_uplift_a | 101112 | 41 |
| brake_earlier_a | 42 | 37 |
| brake_earlier_a | 123 | 36 |
| brake_earlier_a | 456 | 40 |
| brake_earlier_a | 789 | 51 |
| brake_earlier_a | 101112 | 55 |
| target_uplift_a | 42 | 36 |
| target_uplift_a | 123 | 38 |
| target_uplift_a | 456 | 35 |
| target_uplift_a | 789 | 37 |
| target_uplift_a | 101112 | 36 |
| shape_smoothing_fast | 42 | 38 |
| shape_smoothing_fast | 123 | 34 |
| shape_smoothing_fast | 456 | none |
| shape_smoothing_fast | 789 | 36 |
| shape_smoothing_fast | 101112 | 48 |

## Stabilizer Activation and Debt/Labor Coupling
| scenario | debt_explosion_seed_count | mean_debt_ratio | mean_u3 | mean_lfpr | debt_brake_active_share | mean_transfer_uplift |
|---|---:|---:|---:|---:|---:|---:|
| baseline | 5 | 1.102 | 9.184 | 74.143 | 0.808 | 1.002 |
| stab_gain_uplift_a | 5 | 1.087 | 9.614 | 74.039 | 0.777 | 1.002 |
| brake_earlier_a | 5 | 1.070 | 9.161 | 74.792 | 0.822 | 1.001 |
| target_uplift_a | 5 | 1.139 | 10.914 | 71.316 | 0.764 | 1.002 |
| shape_smoothing_fast | 4 | 0.877 | 7.850 | 78.374 | 0.639 | 1.002 |

## Stress-Window Transfer/UI Ratios (`debt_ratio_actual >= 1.5`)
| scenario | stress_months | mean_transfers_flow | mean_ui_flow | mean_ui_to_transfer_ratio |
|---|---:|---:|---:|---:|
| baseline | 840 | 2683611.659 | 0.000 | 0.000 |
| stab_gain_uplift_a | 774 | 2921698.025 | 0.000 | 0.000 |
| brake_earlier_a | 753 | 2428862.846 | 0.000 | 0.000 |
| target_uplift_a | 844 | 2827265.237 | 0.000 | 0.000 |
| shape_smoothing_fast | 616 | 2676878.466 | 0.000 | 0.000 |

## Joint Anchor Feasibility (Year-40 window)
- Debt anchor band: `0.40..0.52` debt/GDP
- Labor anchors: U3 `6.3..7.7`, participation `64.5..66.0`
| scenario | seeds_meeting_debt_band | seeds_meeting_labor_bands | seeds_meeting_joint_debt_labor |
|---|---:|---:|---:|
| baseline | 0 | 0 | 0 |
| stab_gain_uplift_a | 0 | 0 | 0 |
| brake_earlier_a | 0 | 0 | 0 |
| target_uplift_a | 0 | 0 | 0 |
| shape_smoothing_fast | 0 | 0 | 0 |

## Classification
- **Gap 2 classification: `structure-limited`**.

Rationale:
1. Across bounded stabilizer probes, debt-explosion behavior persists and debt/GDP remains materially above anchor windows.
2. Debt-brake activation remains broad while transfer-uplift channels still cannot deliver joint debt+labor anchor feasibility at seed-batch level.
3. Decomposition residuals indicate debt stock change is dominated by deficit-linked accumulation, while denominator effects are secondary.
4. The current stabilizer family adjusts transfer intensity but cannot independently target debt reduction without eroding labor support, indicating missing structure-level control surfaces.

## Phase 6 Implication
- Candidate slice should add a bounded, state-contingent fiscal channel that decouples debt stabilization from labor-support transfer efficacy (for example automatic revenue-side or debt-service state logic), with registry touches across rules, flows, invariants, and directionality.
