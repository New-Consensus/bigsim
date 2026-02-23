# Anchor Gate Summary

Generated: 2026-02-23T04:07:14Z

## Configuration
- Tier: `calibration`
- Scale: `20000` households, `920` firms
- Seeds: `42, 123, 456, 789, 101112`
- Horizon: `40` years (`480` months), warmup `240` months
- Reference year: `1986` (lookback years: `1`)
- Strict mode: `true`

## Verdict
- Gate verdict: **FAIL**
- Hard-fail seeds: `5`
- Critical metrics below threshold: `3`
- Non-critical metrics below threshold: `8`
- Strict errors: `0`

## Per-Seed Results
| seed | metric_pass | metric_total | hard_fail | hard_fail_ids | hard_invariant_ids |
|---:|---:|---:|---|---|---|
| 42 | 0 | 12 | YES | labor_state_impossible, participation_state_impossible, debt_explosion | inv.hard_invariant.labor_state_possible, inv.hard_invariant.participation_state_possible, inv.hard_invariant.debt_explosion_absent |
| 123 | 2 | 12 | YES | labor_state_impossible, participation_state_impossible, debt_explosion | inv.hard_invariant.labor_state_possible, inv.hard_invariant.participation_state_possible, inv.hard_invariant.debt_explosion_absent |
| 456 | 1 | 12 | YES | labor_state_impossible, participation_state_impossible, debt_explosion | inv.hard_invariant.labor_state_possible, inv.hard_invariant.participation_state_possible, inv.hard_invariant.debt_explosion_absent |
| 789 | 1 | 12 | YES | labor_state_impossible, participation_state_impossible, debt_explosion | inv.hard_invariant.labor_state_possible, inv.hard_invariant.participation_state_possible, inv.hard_invariant.debt_explosion_absent |
| 101112 | 2 | 12 | YES | labor_state_impossible, participation_state_impossible, debt_explosion | inv.hard_invariant.labor_state_possible, inv.hard_invariant.participation_state_possible, inv.hard_invariant.debt_explosion_absent |

## Metric Pass Fractions
| metric_id | severity | critical | pass_count | seed_count | pass_fraction | required | threshold_passed |
|---|---|---|---:|---:|---:|---:|---|
| anchor.credit.bank_loans_stock | P1 | NO | 0 | 5 | 0.000 | 0.600 | FAIL |
| anchor.firm.establishment_count_proxy | P1 | NO | 0 | 5 | 0.000 | 0.600 | FAIL |
| anchor.fiscal.debt_to_gdp | P0 | YES | 0 | 5 | 0.000 | 0.800 | FAIL |
| anchor.housing.homeownership_rate | P1 | NO | 4 | 5 | 0.800 | 0.600 | PASS |
| anchor.housing.price_to_income_proxy | P1 | NO | 2 | 5 | 0.400 | 0.600 | FAIL |
| anchor.labor.nominal_hourly_wage | P1 | NO | 0 | 5 | 0.000 | 0.600 | FAIL |
| anchor.labor.participation | P0 | YES | 0 | 5 | 0.000 | 0.800 | FAIL |
| anchor.labor.unemployment_u3 | P0 | YES | 0 | 5 | 0.000 | 0.800 | FAIL |
| anchor.labor.unemployment_u6_like | P1 | NO | 0 | 5 | 0.000 | 0.600 | FAIL |
| anchor.output.nominal_gdp_level | P1 | NO | 0 | 5 | 0.000 | 0.600 | FAIL |
| anchor.output.real_gdp_level | P1 | NO | 0 | 5 | 0.000 | 0.600 | FAIL |
| anchor.prices.inflation_yoy | P1 | NO | 0 | 5 | 0.000 | 0.600 | FAIL |
