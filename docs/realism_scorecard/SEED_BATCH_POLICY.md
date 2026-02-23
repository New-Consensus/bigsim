# Seed-Batch Policy

Status: Active (first-pass)
Last updated: 2026-02-21

## Purpose

Define deterministic, automatable pass/fail rules for stochastic realism validation across smoke, calibration, and promotion tiers.

## Tier Definitions

| Tier | Use | Households | Firms | Years | Warmup Months | Seeds | Pass Fraction Min | Max Noncritical Outliers | Critical Failures Allowed |
|---|---|---:|---|---:|---:|---|---:|---:|---:|
| `smoke` | fast confidence check | 1000 | auto | 40 | 240 | `[42]` | 1.0 | 0 | 0 |
| `calibration` | day-to-day realism tuning | 20000 | 920 | 40 | 240 | `[42,123,456,789,101112]` | 0.8 | 1 | 0 |
| `promotion` | release gate | 20000 | 920 | 40 | 240 | `[11,29,42,73,101,123,211,307,456,509,677,709,811,907,1009,1201,1409,1601,1801,2003]` | 0.9 | 1 | 0 |

## Critical Metrics

The following metric IDs are hard-gated:

1. `anchor.labor.unemployment_u3`
2. `anchor.labor.participation`
3. `anchor.fiscal.debt_to_gdp`
4. `path.labor.unemployment_u3_mean`
5. `path.labor.unemployment_u3_peak`
6. `path.prices.inflation_yoy_mean`
7. `path.output.real_gdp_growth_mean`
8. `path.fiscal.debt_to_gdp_level`

## Hard-Fail Conditions

These conditions trigger immediate `FAIL` regardless of pass fraction:

1. `labor_state_impossible`: unemployment U-3 `< 0` or `> 35`.
   - Registry invariant: `inv.hard_invariant.labor_state_possible`
2. `participation_state_impossible`: labor force participation `< 40` or `> 85`.
   - Registry invariant: `inv.hard_invariant.participation_state_possible`
3. `debt_explosion`: debt-to-GDP ratio `> 2.0` for any sustained 12-month period.
   - Registry invariant: `inv.hard_invariant.debt_explosion_absent`

## Verdict Logic

- `PASS`: pass fraction threshold is met and no critical metric/hard-fail violation occurs.
- `PASS_WITH_WARNINGS`: critical/hard-fail checks pass, but noncritical outlier count exceeds preferred threshold while pass fraction is still met.
- `FAIL`: any hard-fail condition, any critical metric failure beyond allowance, or pass fraction below threshold.

## Escalation Rules

- Tune parameters when failures occur within plausible ranges and directionality remains coherent.
- Escalate to structure-gap candidate when repeated failures require implausible ranges or conflict with invariants/directionality.
