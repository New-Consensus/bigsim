# Gap 3 Credit Spillover Matrix

Generated: 2026-02-23T01:34:04Z

## Scope
- Tier: calibration (`20000` households, `920` firms)
- Seeds: `42,123,456,789,101112`
- Scenarios: `baseline`, `demand_investment_pull`, `demand_investment_credit_bias`, `supply_credit_looser`, `supply_credit_tighter`
- Monthly pipeline artifact: `docs/realism_scorecard/artifacts/structure_gap/credit_segment_pipeline_20260223T013117.csv`

## Scenario Means (full horizon)
| scenario | axis | bank_loans_stock | working_capital_stock | investment_loan_stock | approval_rate_proxy | request_coverage_ratio | demand_block_expected | supply_block_collateral | supply_block_bank_capacity | loans_created | loan_destruction |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| baseline | baseline | 13400208.032 | 2854340.525 | 55085.820 | 0.058 | 0.267 | 0.000 | 42.155 | 65.188 | 426930.431 | 397742.011 |
| demand_investment_pull | demand | 12631182.051 | 2761368.775 | 23959.878 | 0.134 | 0.272 | 0.000 | 48.860 | 52.729 | 446993.159 | 418489.328 |
| demand_investment_credit_bias | demand | 12802070.169 | 2842544.434 | 16175.165 | 0.147 | 0.286 | 0.000 | 46.898 | 58.053 | 468736.324 | 438559.503 |
| supply_credit_looser | supply | 13088343.209 | 3086076.758 | 14425.784 | 0.107 | 0.298 | 0.000 | 47.485 | 46.591 | 418727.433 | 384936.014 |
| supply_credit_tighter | supply | 11911889.306 | 2784812.891 | 37782.387 | 0.131 | 0.267 | 0.000 | 46.586 | 55.193 | 514626.500 | 489142.327 |

## Cross-Domain Spillovers
| scenario | mean_home_price_to_income | mean_debt_to_gdp | mean_u3 | mean_participation |
|---|---:|---:|---:|---:|
| baseline | 2.248 | 0.956 | 7.814 | 78.230 |
| demand_investment_pull | 2.145 | 1.252 | 11.568 | 69.502 |
| demand_investment_credit_bias | 2.682 | 1.283 | 12.669 | 67.492 |
| supply_credit_looser | 1.955 | 1.157 | 9.962 | 72.827 |
| supply_credit_tighter | 2.267 | 1.273 | 12.155 | 68.759 |

## Year-40 Credit Anchor Feasibility (`anchor.credit.bank_loans_stock`)
- Anchor band (billions): `430..600`
| scenario | seeds_in_band | mean_year40_loans_billion |
|---|---:|---:|
| baseline | 0 | 0.021 |
| demand_investment_pull | 0 | 0.020 |
| demand_investment_credit_bias | 0 | 0.021 |
| supply_credit_looser | 0 | 0.022 |
| supply_credit_tighter | 0 | 0.018 |

## Quantified Attribution
- Best demand-side relative loan-stock uplift vs baseline: `-4.464%`.
- Best supply-side relative loan-stock uplift vs baseline: `-2.327%`.
- Interpretation: under-scaling attribution is to **both demand and supply path limits** when neither bounded axis closes seed-level anchor feasibility.

## Classification
- **Gap 3 classification: `structure-limited`**.

Rationale:
1. Bounded demand-side and supply-side probes both leave bank-loan scale far below anchor with zero seed-level pass closure; uplift magnitudes remain limited and offset by destruction/spillovers.
2. Loan creation is repeatedly offset by repayment/writeoff destruction, limiting stock accumulation under bounded probes.
3. Scenario spillovers appear before anchor closure (housing, fiscal, or labor movement), indicating coupled constraints.

## Code-Path Map
- `src/econsim/credit.jl`: `process_loan_requests!`, `process_loan_payments!` (working-capital demand/approval and amortization).
- `src/econsim/dynamics/investment.jl`: `run_investment_phase!` (investment-loan demand channel).
- `src/econsim/types/commercial_bank.jl`: `lending_capacity`, `make_loan!`, `receive_loan_payment!` (supply/capacity constraints and destruction flow).
- `src/econsim/step_phases.jl`: production phase sequencing of payments, requests, and investment financing.

## Phase 6 Implication
- Candidate slice: add segmented credit channels with explicit borrower-purpose states (working capital vs investment vs household) and decoupled amortization/creation controls so anchor-scale loan stock can be targeted without forcing collateral regressions.
