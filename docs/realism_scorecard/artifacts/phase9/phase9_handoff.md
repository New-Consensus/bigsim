# Phase 9 Step 6: Convergence Handoff Baseline

Generated: 2026-02-24T06:15:38Z

## Decision
- Handoff status: **NO_GO**
- Blocking reasons:
  - hard-fail seeds present (1/5)
  - critical anchor pass fractions below threshold (u3=0.2, lfpr=0.2, debt=0.2)
  - universal deflation persists across all seeds
  - universal homeownership overshoot persists across all seeds

## Convergence Baseline Snapshot
- Seed tier: `42,123,456,789,101112` at `20000` households / `920` firms.
- Anchor hard-fail seeds: `1/5`
- Critical pass fractions: `u3=0.2`, `lfpr=0.2`, `debt_to_gdp=0.2`
- Universal-bias pass fractions: `inflation=0.0`, `homeownership=0.0`
- Early-window mean dispersion (months 1..24): `u3_range=13.412pp`, `debt_to_gdp_range=0.727`, `nominal_gdp_ratio=2.244x`
- Late-window mean dispersion (months 421..480): `u3_range=0.864pp`, `debt_to_gdp_range=0.204`, `nominal_gdp_ratio=1.201x`
- Early bifurcation pressure shares: `labor_split=0.4`, `entry_exit_inversion=0.4`
- Universal mechanism flags: `deflation=true`, `homeownership_overshoot=true`

## Phase 9.5 Safe Calibration Corridors (bounded)
- `pricing.target_markup`: keep within `[base, base + 0.01]` where `base=0.28`; avoid larger global shifts until labor/debt critical fractions are >= 0.60.
- `pricing.markup_reversion_speed`: keep within `[base, base + 0.02]` where `base=0.06`; do not pair with labor-force corridor edits in the same run.
- `labor_force.feasible_u3_ceiling`, `labor_force.feasible_lfpr_floor`, `labor_force.feasible_lfpr_ceiling`: freeze at baseline (`0.3`, `0.45`, `0.8`) until hard-fail seeds are zero.
- `housing_market.homeownership_rate`: freeze baseline target (`0.65`) and prioritize structural transition-friction edits before any target-level retuning.
- Debt-state fiscal switches (`debt_stock_levy_*`, `debt_revenue_*`): no new sweeps in Phase 9.5 while debt driver remains debt-stock-dominant in early window.

## Go/No-Go Criteria For Re-entry
- Required GO conditions:
  - hard-fail seeds = 0
  - critical pass fractions (`u3`, `lfpr`, `debt_to_gdp`) each >= 0.80
  - non-universal deflation (`deflation_share_full` < 0.50 in at least one seed)
  - non-universal homeownership overshoot (`overshoot_share_full` < 0.95 in at least one seed)
- Current status: **NO_GO**
