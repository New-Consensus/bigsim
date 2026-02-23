# Gap 3 Credit Spillover Matrix

Generated: 2026-02-23T00:26:51Z

## Scope
- Tier: calibration (`20000` households, `920` firms)
- Seeds: `42,123,456,789,101112`
- Scenarios: `baseline`, `demand_investment_pull`, `demand_investment_credit_bias`, `supply_credit_looser`, `supply_credit_tighter`
- Monthly pipeline artifact: `docs/realism_scorecard/artifacts/structure_gap/credit_segment_pipeline_20260223T002401.csv`

## Scenario Means (full horizon)
| scenario | axis | bank_loans_stock | working_capital_stock | investment_loan_stock | approval_rate_proxy | request_coverage_ratio | demand_block_expected | supply_block_collateral | supply_block_bank_capacity | loans_created | loan_destruction |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| baseline | baseline | 13926151.087 | 2521066.533 | 71893.607 | 0.084 | 0.253 | 0.000 | 36.185 | 69.858 | 400500.090 | 374202.837 |
| demand_investment_pull | demand | 13760746.355 | 2892350.744 | 31236.649 | 0.050 | 0.273 | 0.000 | 38.161 | 62.697 | 432940.856 | 400732.118 |
| demand_investment_credit_bias | demand | 12297900.304 | 2977476.803 | 7204.142 | 0.041 | 0.270 | 0.000 | 35.019 | 47.742 | 461304.347 | 429907.633 |
| supply_credit_looser | supply | 11971831.984 | 2624019.987 | 39251.886 | 0.038 | 0.271 | 0.000 | 34.559 | 63.443 | 351236.293 | 324892.071 |
| supply_credit_tighter | supply | 11371705.340 | 2476120.837 | 40002.591 | 0.041 | 0.215 | 0.000 | 37.331 | 93.768 | 407596.192 | 382171.681 |

## Cross-Domain Spillovers
| scenario | mean_home_price_to_income | mean_debt_to_gdp | mean_u3 | mean_participation |
|---|---:|---:|---:|---:|
| baseline | 1.842 | 0.707 | 4.716 | 85.362 |
| demand_investment_pull | 1.940 | 0.814 | 5.738 | 82.620 |
| demand_investment_credit_bias | 2.087 | 0.863 | 5.673 | 82.897 |
| supply_credit_looser | 1.956 | 0.772 | 5.195 | 83.946 |
| supply_credit_tighter | 2.146 | 0.889 | 5.259 | 84.075 |

## Year-40 Credit Anchor Feasibility (`anchor.credit.bank_loans_stock`)
- Anchor band (billions): `430..600`
| scenario | seeds_in_band | mean_year40_loans_billion |
|---|---:|---:|
| baseline | 0 | 0.020 |
| demand_investment_pull | 0 | 0.022 |
| demand_investment_credit_bias | 0 | 0.021 |
| supply_credit_looser | 0 | 0.019 |
| supply_credit_tighter | 0 | 0.018 |

## Quantified Attribution
- Best demand-side relative loan-stock uplift vs baseline: `-1.188%`.
- Best supply-side relative loan-stock uplift vs baseline: `-14.033%`.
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
