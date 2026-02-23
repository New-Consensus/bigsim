# Gap 2 Fiscal Stabilizer Probe Comparison

Generated: 2026-02-23T00:18:29Z

## Scope
- Tier: calibration (`20000` households, `920` firms)
- Seeds: `42,123,456,789,101112`
- Scenarios: `baseline`, `stab_gain_uplift_a`, `brake_earlier_a`, `target_uplift_a`, `shape_smoothing_fast`
- Monthly decomposition artifact: `docs/realism_scorecard/artifacts/structure_gap/fiscal_debt_flow_decomposition_20260223T001534.csv`

## Debt-Explosion Onset
| scenario | seed | first_debt_explosion_month |
|---|---:|---:|
| baseline | 42 | 38 |
| baseline | 123 | 42 |
| baseline | 456 | 36 |
| baseline | 789 | 37 |
| baseline | 101112 | 40 |
| stab_gain_uplift_a | 42 | 45 |
| stab_gain_uplift_a | 123 | 57 |
| stab_gain_uplift_a | 456 | 51 |
| stab_gain_uplift_a | 789 | 52 |
| stab_gain_uplift_a | 101112 | none |
| brake_earlier_a | 42 | 42 |
| brake_earlier_a | 123 | 44 |
| brake_earlier_a | 456 | 44 |
| brake_earlier_a | 789 | 56 |
| brake_earlier_a | 101112 | none |
| target_uplift_a | 42 | 46 |
| target_uplift_a | 123 | 60 |
| target_uplift_a | 456 | 48 |
| target_uplift_a | 789 | 39 |
| target_uplift_a | 101112 | 49 |
| shape_smoothing_fast | 42 | 46 |
| shape_smoothing_fast | 123 | 61 |
| shape_smoothing_fast | 456 | none |
| shape_smoothing_fast | 789 | 41 |
| shape_smoothing_fast | 101112 | none |

## Stabilizer Activation and Debt/Labor Coupling
| scenario | debt_explosion_seed_count | mean_debt_ratio | mean_u3 | mean_lfpr | debt_brake_active_share | mean_transfer_uplift |
|---|---:|---:|---:|---:|---:|---:|
| baseline | 5 | 0.863 | 6.075 | 81.825 | 0.711 | 1.002 |
| stab_gain_uplift_a | 4 | 0.849 | 5.739 | 83.014 | 0.774 | 1.002 |
| brake_earlier_a | 4 | 0.797 | 5.341 | 83.786 | 0.735 | 1.001 |
| target_uplift_a | 5 | 0.930 | 6.165 | 81.790 | 0.774 | 1.002 |
| shape_smoothing_fast | 3 | 0.569 | 4.052 | 86.916 | 0.554 | 1.001 |

## Stress-Window Transfer/UI Ratios (`debt_ratio_actual >= 1.5`)
| scenario | stress_months | mean_transfers_flow | mean_ui_flow | mean_ui_to_transfer_ratio |
|---|---:|---:|---:|---:|
| baseline | 556 | 2733013.109 | 0.000 | 0.000 |
| stab_gain_uplift_a | 490 | 2437658.424 | 0.000 | 0.000 |
| brake_earlier_a | 475 | 2622165.844 | 0.000 | 0.000 |
| target_uplift_a | 590 | 2449714.354 | 0.000 | 0.000 |
| shape_smoothing_fast | 305 | 2740673.677 | 0.000 | 0.000 |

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
