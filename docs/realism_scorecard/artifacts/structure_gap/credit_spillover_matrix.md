# Gap 3 Credit Spillover Matrix

Generated: 2026-02-22T22:44:15Z

## Scope
- Tier: calibration (`20000` households, `920` firms)
- Seeds: `42,123,456,789,101112`
- Scenarios: `baseline`, `demand_investment_pull`, `demand_investment_credit_bias`, `supply_credit_looser`, `supply_credit_tighter`
- Monthly pipeline artifact: `docs/realism_scorecard/artifacts/structure_gap/credit_segment_pipeline_20260222T224126.csv`

## Scenario Means (full horizon)
| scenario | axis | bank_loans_stock | working_capital_stock | investment_loan_stock | approval_rate_proxy | request_coverage_ratio | demand_block_expected | supply_block_collateral | supply_block_bank_capacity | loans_created | loan_destruction |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| baseline | baseline | 12966900.443 | 3089664.743 | 60568.948 | 0.053 | 0.252 | 0.000 | 33.727 | 42.695 | 448759.720 | 412807.251 |
| demand_investment_pull | demand | 12175088.040 | 2846036.175 | 18274.008 | 0.040 | 0.250 | 0.000 | 36.572 | 49.641 | 451740.307 | 420094.563 |
| demand_investment_credit_bias | demand | 13043149.532 | 3069264.039 | 71878.743 | 0.063 | 0.294 | 0.000 | 35.110 | 44.330 | 462896.501 | 430307.457 |
| supply_credit_looser | supply | 11198947.140 | 2333811.692 | 13426.661 | 0.034 | 0.224 | 0.000 | 37.307 | 61.090 | 291449.383 | 266482.581 |
| supply_credit_tighter | supply | 13508748.065 | 3261603.310 | 78108.155 | 0.062 | 0.257 | 0.000 | 35.398 | 61.436 | 542388.882 | 505810.960 |

## Cross-Domain Spillovers
| scenario | mean_home_price_to_income | mean_debt_to_gdp | mean_u3 | mean_participation |
|---|---:|---:|---:|---:|
| baseline | 1.826 | 0.749 | 4.577 | 85.749 |
| demand_investment_pull | 1.853 | 0.873 | 4.981 | 84.131 |
| demand_investment_credit_bias | 1.891 | 0.759 | 4.727 | 84.713 |
| supply_credit_looser | 1.876 | 0.842 | 5.722 | 83.171 |
| supply_credit_tighter | 1.757 | 0.727 | 5.025 | 84.981 |

## Year-40 Credit Anchor Feasibility (`anchor.credit.bank_loans_stock`)
- Anchor band (billions): `430..600`
| scenario | seeds_in_band | mean_year40_loans_billion |
|---|---:|---:|
| baseline | 0 | 0.023 |
| demand_investment_pull | 0 | 0.021 |
| demand_investment_credit_bias | 0 | 0.022 |
| supply_credit_looser | 0 | 0.018 |
| supply_credit_tighter | 0 | 0.023 |

## Quantified Attribution
- Best demand-side relative loan-stock uplift vs baseline: `0.588%`.
- Best supply-side relative loan-stock uplift vs baseline: `4.179%`.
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
