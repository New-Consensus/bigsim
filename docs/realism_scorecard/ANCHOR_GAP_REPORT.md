# Anchor Gap Report (Phase 2B Baseline)

Date: 2026-02-21  
Scope: Baseline anchor gap analysis only (no tuning changes).  
Inputs: `docs/realism_scorecard/artifacts/anchor_gate/anchor_gate_results.json`, `docs/realism_scorecard/data/anchor_metrics.yaml`, `docs/realism_scorecard/data/seed_batch_policy.yaml`

## Baseline Verdict

- Gate verdict: `FAIL`
- Seeds: `42, 123, 456, 789, 101112` (calibration tier, 20k households / 920 firms)
- Metric pass fractions: `0/12` metrics reached threshold
- Hard-fail seeds: `5/5`
- Hard-fail IDs observed:
  - `participation_state_impossible` on all 5 seeds
  - `debt_explosion` on all 5 seeds
  - `labor_state_impossible` on seed `42`

## Ranking Method

- Primary order: severity (`P0` before `P1`).
- Secondary order: mean absolute deviation from band, normalized by band width (`mean_abs_band_gap / (max - min)`).
- Tertiary context: direction of miss (`above` or `below` band) and observed range across seeds.

## Ranked Failing Metrics

| Rank | Metric ID | Severity | Direction | Mean observed (min..max) | Target band | Mean abs band gap | Normalized gap | Class |
|---:|---|---|---|---|---|---:|---:|---|
| 1 | `anchor.fiscal.debt_to_gdp` | P0 | above | 1.541 (1.382..1.858) | 0.40..0.52 | 1.021 | 8.506 | rule-tunable |
| 2 | `anchor.labor.participation` | P0 | below | 56.723 (54.916..58.593) | 64.5..66.0 | 7.777 | 5.185 | rule-tunable |
| 3 | `anchor.labor.unemployment_u3` | P0 | above | 14.854 (13.075..16.089) | 6.3..7.7 | 7.154 | 5.110 | parameter-tunable |
| 4 | `anchor.labor.unemployment_u6_like` | P1 | above | 50.856 (48.665..53.180) | 9.5..13.5 | 37.356 | 9.339 | potential structure gap |
| 5 | `anchor.firm.establishment_count_proxy` | P1 | below | 7031.691 (6370.525..8177.525) | 13000..15500 | 5968.309 | 2.387 | potential structure gap |
| 6 | `anchor.prices.inflation_yoy` | P1 | below | -4.136 (-4.965..-3.127) | 1.0..3.2 | 5.136 | 2.335 | parameter-tunable |
| 7 | `anchor.credit.bank_loans_stock` | P1 | below | 75.011 (71.731..78.943) | 430..600 | 354.989 | 2.088 | potential structure gap |
| 8 | `anchor.housing.price_to_income_proxy` | P1 | above | 3.976 (2.648..5.133) | 1.4..2.3 | 1.676 | 1.862 | rule-tunable |
| 9 | `anchor.labor.nominal_hourly_wage` | P1 | above | 13.143 (12.871..13.710) | 8.0..9.8 | 3.343 | 1.857 | parameter-tunable |
| 10 | `anchor.output.nominal_gdp_level` | P1 | below | 3356.706 (3087.320..3602.849) | 4300..4850 | 943.294 | 1.715 | parameter-tunable |
| 11 | `anchor.housing.homeownership_rate` | P1 | above | 68.496 (66.898..70.328) | 62.5..65.0 | 3.496 | 1.398 | parameter-tunable |
| 12 | `anchor.output.real_gdp_level` | P1 | below | 6870.441 (6405.291..7360.918) | 8200..9500 | 1329.559 | 1.023 | parameter-tunable |

## Domain Gaps

### Labor

| Metric | Baseline gap | Class | Owner | Proposed remediation path |
|---|---|---|---|---|
| `anchor.labor.unemployment_u3` | Mean 14.854 vs band 6.3..7.7 (above by 7.154) | parameter-tunable | Labor calibration owner (`src/econsim/markets/labor_market.jl`, `src/econsim/markets/job_search.jl`) | In Phase 2C labor batch, tune transition-rate and matching-friction parameters first (bounded moves), then rerun seed batch before touching structural rules. |
| `anchor.labor.participation` | Mean 56.723 vs band 64.5..66.0 (below by 7.777) | rule-tunable | Labor-force transitions owner (`src/econsim/step_phases.jl`, `src/econsim/markets/job_search.jl`) | Rebalance discouraged-worker inflow/outflow rule logic (not just constants), then recheck hard-fail `participation_state_impossible`. |
| `anchor.labor.unemployment_u6_like` | Mean 50.856 vs band 9.5..13.5 (above by 37.356) | potential structure gap | Labor underutilization owner (`src/econsim/markets/labor_market.jl`) | Keep as structure-gap candidate while testing bounded labor tuning; if still extreme, add explicit underemployment/part-time mechanism in later phase. |
| `anchor.labor.nominal_hourly_wage` | Mean 13.143 vs band 8.0..9.8 (above by 3.343) | parameter-tunable | Wage dynamics owner (`src/econsim/dynamics/wage_dynamics.jl`) | Reduce wage drift via bounded adjustments to wage adjustment speed/COLA anchors after unemployment/participation moves are staged. |

### Prices/Output

| Metric | Baseline gap | Class | Owner | Proposed remediation path |
|---|---|---|---|---|
| `anchor.prices.inflation_yoy` | Mean -4.136 vs band 1.0..3.2 (below by 5.136) | parameter-tunable | Goods-price calibration owner (`src/econsim/markets/goods_market.jl`) | Tune price elasticity / markup pressure parameters in small increments while preserving inventory stability checks. |
| `anchor.output.real_gdp_level` | Mean 6870.441 vs band 8200..9500 (below by 1329.559) | parameter-tunable | Output calibration owner (`src/econsim/dynamics/investment.jl`, `src/econsim/markets/goods_market.jl`) | After labor/firms adjustments, retune productivity and demand-side parameters to close level gap without forcing unemployment target. |
| `anchor.output.nominal_gdp_level` | Mean 3356.706 vs band 4300..4850 (below by 943.294) | parameter-tunable | Output-flow owner (`src/econsim/step_phases.jl`) | Reconcile nominal flow scaling after labor + pricing adjustments; keep accounting invariants as hard constraints. |

### Fiscal

| Metric | Baseline gap | Class | Owner | Proposed remediation path |
|---|---|---|---|---|
| `anchor.fiscal.debt_to_gdp` | Mean 1.541 vs band 0.40..0.52 (above by 1.021) | rule-tunable | Fiscal stock-flow owner (`src/econsim/types/government.jl`, `src/econsim/step_phases.jl`) | Prioritize fiscal flow-allocation rule audit (tax/transfer/borrowing recurrence) before parameter sweeps; this is tied to hard-fail `debt_explosion`. |

### Credit

| Metric | Baseline gap | Class | Owner | Proposed remediation path |
|---|---|---|---|---|
| `anchor.credit.bank_loans_stock` | Mean 75.011 vs band 430..600 (below by 354.989) | potential structure gap | Credit/banking owner (`src/econsim/credit.jl`, `src/econsim/types/banking_sector.jl`) | Run bounded LTV/procyclicality tuning first; if loan stock remains deeply under-scale, escalate as missing credit-demand/supply structure. |

### Housing

| Metric | Baseline gap | Class | Owner | Proposed remediation path |
|---|---|---|---|---|
| `anchor.housing.homeownership_rate` | Mean 68.496 vs band 62.5..65.0 (above by 3.496) | parameter-tunable | Housing calibration owner (`src/econsim/housing_market.jl`) | Retune baseline ownership and renter-to-owner transition parameters, preserving bounds invariant behavior. |
| `anchor.housing.price_to_income_proxy` | Mean 3.976 vs band 1.4..2.3 (above by 1.676) | rule-tunable | Housing dynamics owner (`src/econsim/housing_market.jl`, `src/econsim/step_phases.jl`) | Audit bubble/crash price rule sensitivity and affordability feedback; then apply bounded rule-coefficient changes. |

### Firm Structure/Churn Proxies

| Metric | Baseline gap | Class | Owner | Proposed remediation path |
|---|---|---|---|---|
| `anchor.firm.establishment_count_proxy` | Mean 7031.691 vs band 13000..15500 (below by 5968.309) | potential structure gap | Firm dynamics owner (`src/econsim/dynamics/firm_dynamics.jl`, `src/econsim/initialize.jl`) | First tune entry/exit boundedly; if proxy remains far below band, escalate as firm composition/churn structure gap candidate. |

## Phase 2B Completion Note

Every failing anchor metric is now classified and mapped to an owner plus remediation path, satisfying the Phase 2B acceptance requirement. This report intentionally makes no tuning edits; it is a baseline diagnosis for Phase 2C batches.
