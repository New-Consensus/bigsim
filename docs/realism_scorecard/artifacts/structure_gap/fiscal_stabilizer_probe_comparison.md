# Gap 2 Fiscal Stabilizer Probe Comparison

Generated: 2026-02-22T22:33:14Z

## Scope
- Tier: calibration (`20000` households, `920` firms)
- Seeds: `42,123,456,789,101112`
- Scenarios: `baseline`, `stab_gain_uplift_a`, `brake_earlier_a`, `target_uplift_a`, `shape_smoothing_fast`
- Monthly decomposition artifact: `docs/realism_scorecard/artifacts/structure_gap/fiscal_debt_flow_decomposition_20260222T223031.csv`

## Debt-Explosion Onset
| scenario | seed | first_debt_explosion_month |
|---|---:|---:|
| baseline | 42 | 41 |
| baseline | 123 | 47 |
| baseline | 456 | 43 |
| baseline | 789 | 57 |
| baseline | 101112 | 43 |
| stab_gain_uplift_a | 42 | 42 |
| stab_gain_uplift_a | 123 | 44 |
| stab_gain_uplift_a | 456 | 60 |
| stab_gain_uplift_a | 789 | 55 |
| stab_gain_uplift_a | 101112 | 40 |
| brake_earlier_a | 42 | 44 |
| brake_earlier_a | 123 | 42 |
| brake_earlier_a | 456 | 40 |
| brake_earlier_a | 789 | none |
| brake_earlier_a | 101112 | 48 |
| target_uplift_a | 42 | 46 |
| target_uplift_a | 123 | 52 |
| target_uplift_a | 456 | 37 |
| target_uplift_a | 789 | 54 |
| target_uplift_a | 101112 | 43 |
| shape_smoothing_fast | 42 | 38 |
| shape_smoothing_fast | 123 | 43 |
| shape_smoothing_fast | 456 | 43 |
| shape_smoothing_fast | 789 | 44 |
| shape_smoothing_fast | 101112 | 41 |

## Stabilizer Activation and Debt/Labor Coupling
| scenario | debt_explosion_seed_count | mean_debt_ratio | mean_u3 | mean_lfpr | debt_brake_active_share | mean_transfer_uplift |
|---|---:|---:|---:|---:|---:|---:|
| baseline | 5 | 0.835 | 5.880 | 82.849 | 0.684 | 1.002 |
| stab_gain_uplift_a | 5 | 0.854 | 5.141 | 84.776 | 0.777 | 1.002 |
| brake_earlier_a | 4 | 0.826 | 5.630 | 82.523 | 0.752 | 1.001 |
| target_uplift_a | 5 | 1.018 | 6.560 | 81.283 | 0.832 | 1.002 |
| shape_smoothing_fast | 5 | 0.986 | 6.811 | 80.496 | 0.797 | 1.002 |

## Stress-Window Transfer/UI Ratios (`debt_ratio_actual >= 1.5`)
| scenario | stress_months | mean_transfers_flow | mean_ui_flow | mean_ui_to_transfer_ratio |
|---|---:|---:|---:|---:|
| baseline | 523 | 2591445.514 | 0.000 | 0.000 |
| stab_gain_uplift_a | 478 | 2666552.277 | 0.000 | 0.000 |
| brake_earlier_a | 509 | 2581722.408 | 0.000 | 0.000 |
| target_uplift_a | 574 | 3111885.078 | 0.000 | 0.000 |
| shape_smoothing_fast | 603 | 2701637.294 | 0.000 | 0.000 |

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
