# Phase 9 Step 4: Homeownership Overshoot Diagnostics

Generated: 2026-02-24T06:15:37Z

## Scope
- Seeds: `42,123,456,789,101112`
- Homeownership trace CSV: `docs/realism_scorecard/artifacts/phase9/seed_regime_homeownership_trace_20260224T061335.csv`
- Homeownership summary CSV: `docs/realism_scorecard/artifacts/phase9/seed_regime_homeownership_summary_20260224T061335.csv`
- Early diagnostic window: months `1..120`
- Overshoot flag: `homeownership_gap_pp > 5.0`

## Ranked Overshoot Drivers
| rank | driver | affected_seed_share | code_locus | trigger_proxy |
|---:|---|---:|---|---|
| 1 | Target-feedback overshoot persistence | 1.000 | src/econsim/types/housing_market.jl:592 | `early120_overshoot_share > 0.40` |
| 2 | Foreclosure correction too weak during overshoot | 1.000 | src/econsim/types/housing_market.jl:514; src/econsim/step_phases.jl:1791 | `early120_low_foreclosure_share > 0.60 AND early120_overshoot_share > 0.40` |
| 3 | Net owner additions while already overshot | 0.600 | src/econsim/types/housing_market.jl:614; src/econsim/types/housing_market.jl:634 | `early120_overshoot_growth_share > 0.20` |
| 4 | Price-to-income stretch during overshoot | 0.600 | src/econsim/types/housing_market.jl:636; src/econsim/types/housing_market.jl:667 | `early120_price_income_stretch_share > 0.40` |
| 5 | High homeowner leverage (LTV channel) | 0.000 | src/econsim/types/housing_market.jl:700; src/econsim/step_phases.jl:1906 | `early120_high_ltv_share > 0.40` |

## Seed-Level Homeownership Summary
| seed | avg_homeownership_1_120 | avg_homeownership_y35_40 | avg_gap_pp_1_120 | avg_gap_pp_y35_40 | overshoot_share_1_120 | overshoot_share_full | overshoot_growth_share_1_120 | price_income_stretch_share_1_120 | high_ltv_share_1_120 | low_foreclosure_share_1_120 |
|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| 42 | 73.081 | 77.931 | 8.081 | 12.931 | 1.000 | 1.000 | 0.083 | 1.000 | 0.000 | 0.925 |
| 123 | 74.436 | 77.572 | 9.436 | 12.572 | 1.000 | 1.000 | 0.692 | 0.675 | 0.000 | 0.942 |
| 456 | 74.507 | 78.329 | 9.507 | 13.329 | 1.000 | 1.000 | 0.242 | 0.183 | 0.000 | 0.942 |
| 789 | 73.258 | 78.398 | 8.258 | 13.398 | 1.000 | 1.000 | 0.325 | 0.325 | 0.000 | 0.883 |
| 101112 | 74.730 | 79.410 | 9.730 | 14.410 | 1.000 | 1.000 | 0.092 | 0.517 | 0.000 | 0.942 |

## Step 4 Hypothesis Toggles (Design Only)
- `housing_market`: reduce ownership-gap feedback gain above target (asymmetric taper) to prevent persistent overshoot while preserving recovery below target.
- `housing_market`: tighten purchase-flow ceiling under overshoot when affordability stretch (`price_to_income`) is elevated.
- `housing_market`: add overshoot-state frictions on renter-to-owner transitions (eligibility or pacing), rather than direct target forcing.
- These are mechanism-level hypotheses only; no structural change is retained in this diagnostic step.
