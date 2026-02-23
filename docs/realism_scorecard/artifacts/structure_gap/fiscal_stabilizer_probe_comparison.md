# Gap 2 Fiscal Stabilizer Probe Comparison

Generated: 2026-02-23T20:00:21Z

## Scope
- Tier: calibration (`20000` households, `920` firms)
- Seeds: `42,123,456,789,101112`
- Scenarios: `baseline`, `stab_gain_uplift_a`, `brake_earlier_a`, `target_uplift_a`, `shape_smoothing_fast`
- Monthly decomposition artifact: `docs/realism_scorecard/artifacts/structure_gap/fiscal_debt_flow_decomposition_20260223T195147.csv`

## Debt-Explosion Onset
| scenario | seed | first_debt_explosion_month |
|---|---:|---:|
| baseline | 42 | none |
| baseline | 123 | 60 |
| baseline | 456 | 31 |
| baseline | 789 | 44 |
| baseline | 101112 | none |
| stab_gain_uplift_a | 42 | 41 |
| stab_gain_uplift_a | 123 | none |
| stab_gain_uplift_a | 456 | none |
| stab_gain_uplift_a | 789 | 44 |
| stab_gain_uplift_a | 101112 | 72 |
| brake_earlier_a | 42 | 38 |
| brake_earlier_a | 123 | 54 |
| brake_earlier_a | 456 | 52 |
| brake_earlier_a | 789 | 38 |
| brake_earlier_a | 101112 | 44 |
| target_uplift_a | 42 | 53 |
| target_uplift_a | 123 | 37 |
| target_uplift_a | 456 | none |
| target_uplift_a | 789 | 46 |
| target_uplift_a | 101112 | 45 |
| shape_smoothing_fast | 42 | 38 |
| shape_smoothing_fast | 123 | 338 |
| shape_smoothing_fast | 456 | 52 |
| shape_smoothing_fast | 789 | 44 |
| shape_smoothing_fast | 101112 | 39 |

## Stabilizer Activation and Debt/Labor Coupling
| scenario | debt_explosion_seed_count | mean_debt_ratio | mean_u3 | mean_lfpr | debt_brake_active_share | mean_transfer_uplift |
|---|---:|---:|---:|---:|---:|---:|
| baseline | 3 | 1.039 | 5.685 | 72.837 | 0.933 | 1.001 |
| stab_gain_uplift_a | 3 | 1.098 | 6.216 | 71.360 | 0.967 | 1.001 |
| brake_earlier_a | 5 | 1.306 | 10.568 | 66.525 | 1.000 | 1.001 |
| target_uplift_a | 4 | 1.118 | 6.891 | 70.606 | 0.975 | 1.002 |
| shape_smoothing_fast | 5 | 1.266 | 8.982 | 69.274 | 0.940 | 1.001 |

## Stress-Window Transfer/UI Ratios (`debt_ratio_actual >= 1.5`)
| scenario | stress_months | mean_transfers_flow | mean_ui_flow | mean_ui_to_transfer_ratio |
|---|---:|---:|---:|---:|
| baseline | 486 | 1719334.360 | 0.000 | 0.000 |
| stab_gain_uplift_a | 608 | 1756524.296 | 0.000 | 0.000 |
| brake_earlier_a | 837 | 1935046.496 | 0.000 | 0.000 |
| target_uplift_a | 566 | 1915104.472 | 0.000 | 0.000 |
| shape_smoothing_fast | 866 | 1927355.649 | 0.000 | 0.000 |

## Joint Anchor Feasibility (Year-40 window)
- Debt anchor band: `0.40..0.52` debt/GDP
- Labor anchors: U3 `6.3..7.7`, participation `64.5..66.0`
| scenario | seeds_meeting_debt_band | seeds_meeting_labor_bands | seeds_meeting_joint_debt_labor |
|---|---:|---:|---:|
| baseline | 1 | 0 | 0 |
| stab_gain_uplift_a | 0 | 0 | 0 |
| brake_earlier_a | 0 | 0 | 0 |
| target_uplift_a | 1 | 0 | 0 |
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
