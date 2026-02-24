# Phase 9 Step 1: Seed Regime Map and Bifurcation Diagnostics

Generated: 2026-02-24T06:15:37Z

## Scope
- Tier: calibration (`20000` households, `920` firms)
- Horizon: `480` months after warmup (`240` months)
- Seeds: `42,123,456,789,101112`
- Snapshot interval: `60` months
- Monthly profile CSV: `docs/realism_scorecard/artifacts/phase9/seed_regime_monthly_profile_20260224T061335.csv`
- Snapshot CSV: `docs/realism_scorecard/artifacts/phase9/seed_regime_snapshots_20260224T061335.csv`
- Divergence CSV: `docs/realism_scorecard/artifacts/phase9/seed_regime_divergence_20260224T061335.csv`

## Bifurcation Timing (First Sustained 12-Month Crossing)
| indicator | threshold | first_month | sim_year | timing_bucket |
|---|---:|---:|---:|---|
| U3 range (pp) | 5.00 | 1 | 1986 | early_0_10y |
| LFPR range (pp) | 8.00 | 1 | 1986 | early_0_10y |
| Active firm count range | 500.00 | 342 | 2014 | late_25_40y |
| Nominal GDP max/min ratio | 1.50 | 1 | 1986 | early_0_10y |
| Debt/GDP range | 0.35 | 6 | 1986 | early_0_10y |

## Seed Regime Classification
Classification rules:
- `tight_labor`: `u3 <= 4.0%` and `lfpr >= 67.0%`
- `slack_labor`: `u3 >= 9.0%` or `lfpr <= 58.0%` or `debt/gdp >= 0.9`
- Reported `regime` = early-window class over months `1..120` (bifurcation phase).
- `dominant_regime` = occupancy-share class over full `480` post-warmup months (`>=60%` threshold).

| seed | regime | dominant_regime | early_u3 | early_lfpr | early_debt_to_gdp | tight_share | slack_share | mixed_share |
|---:|---|---|---:|---:|---:|---:|---:|---:|
| 42 | slack_labor | tight_labor | 11.974 | 60.264 | 1.707 | 0.790 | 0.210 | 0.000 |
| 123 | tight_labor | tight_labor | 1.325 | 78.373 | 0.282 | 0.988 | 0.000 | 0.013 |
| 456 | tight_labor | tight_labor | 1.903 | 76.355 | 0.475 | 0.967 | 0.017 | 0.017 |
| 789 | tight_labor | tight_labor | 3.607 | 73.378 | 0.497 | 0.912 | 0.013 | 0.075 |
| 101112 | mixed_transition | tight_labor | 5.474 | 67.797 | 0.890 | 0.885 | 0.115 | 0.000 |

## Labor and Firm Transition Signals (first 10y vs last 10y)
| seed | early_net_unemp_flow | late_net_unemp_flow | early_firm_net | late_firm_net |
|---:|---:|---:|---:|---:|
| 42 | -2017 | 74 | -180 | 23 |
| 123 | -883 | -50 | 203 | -35 |
| 456 | -2136 | -79 | 48 | 604 |
| 789 | -1412 | -84 | -102 | 813 |
| 101112 | -2111 | 129 | 20 | 507 |

Interpretation note:
- Positive `net_unemp_flow` means transitions are adding to unemployment states faster than they are draining.
- Positive `firm_net` means active establishments are expanding on net (`entries - exits`).

## Mechanism Search Focus
- Primary labor code path: `src/econsim/markets/labor_market.jl`, `src/econsim/markets/job_search.jl`, and labor-status handling in `src/econsim/step_phases.jl`.
- Primary firm churn code path: `src/econsim/dynamics/firm_dynamics.jl` and related churn metrics in `src/econsim/metrics.jl`.
- Next Step 2 objective: localize discontinuities around the first sustained divergence windows above.
