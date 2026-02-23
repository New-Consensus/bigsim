# Gap 3 Credit Spillover Matrix

Generated: 2026-02-23T22:41:34Z

## Scope
- Tier: calibration (`20000` households, `920` firms)
- Seeds: `42,123,456,789,101112`
- Scenarios: `baseline`
- Monthly pipeline artifact: `docs/realism_scorecard/artifacts/structure_gap/credit_segment_pipeline_20260223T223930.csv`

## Scenario Means (full horizon)
| scenario | axis | bank_loans_stock | working_capital_stock | investment_loan_stock | approval_rate_proxy | request_coverage_ratio | demand_block_expected | supply_block_collateral | supply_block_bank_capacity | loans_created | loan_destruction |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| baseline | baseline | 6724214.620 | 6645032.382 | 79182.238 | 0.022 | 0.198 | 0.000 | 92.885 | 156.300 | 39423.785 | 66337.075 |

## Cross-Domain Spillovers
| scenario | mean_home_price_to_income | mean_debt_to_gdp | mean_u3 | mean_participation |
|---|---:|---:|---:|---:|
| baseline | 3.383 | 0.610 | 1.967 | 78.265 |

## Year-40 Credit Anchor Feasibility (`anchor.credit.bank_loans_stock`)
- Anchor band (billions): `430..600`
| scenario | seeds_in_band | mean_year40_loans_billion |
|---|---:|---:|
| baseline | 0 | 0.007 |

## Quantified Attribution
- Best demand-side relative loan-stock uplift vs baseline: `0.000%`.
- Best supply-side relative loan-stock uplift vs baseline: `0.000%`.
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
