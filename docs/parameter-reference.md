# CrashLab Parameter Reference

> **Generated**: Feb 7, 2026  
> **Source**: `src/econsim/types/` and `src/econsim/step.jl`  
> **Version**: Phase 14 (Scenario Presets)

This document catalogs every parameter struct, every field, its type, default value, description, and which presets override it. Parameters are grouped by economic domain.

---

## Table of Contents

1. [Economy & Initialization](#1-economy--initialization)
2. [Multi-Sector Economy](#2-multi-sector-economy)
3. [Labor Market — Wages](#3-labor-market--wages)
4. [Labor Market — Job Search](#4-labor-market--job-search)
5. [Labor Force Participation](#5-labor-force-participation)
6. [Production & Inventory](#6-production--inventory)
7. [Pricing](#7-pricing)
8. [Credit & Commercial Banking](#8-credit--commercial-banking)
9. [Investment](#9-investment)
10. [Productivity](#10-productivity)
11. [Firm Dynamics (Entry/Exit)](#11-firm-dynamics-entryexit)
12. [Firm Debt & Insolvency](#12-firm-debt--insolvency)
13. [Housing — Rental Sector](#13-housing--rental-sector)
14. [Housing — Market & Mortgages](#14-housing--market--mortgages)
15. [Stock Market](#15-stock-market)
16. [Banking Sector (Individual Banks)](#16-banking-sector-individual-banks)
17. [Federal Reserve — Rate Policy](#17-federal-reserve--rate-policy)
18. [Federal Reserve — Quantitative Easing](#18-federal-reserve--quantitative-easing)
19. [Federal Reserve — Bailouts](#19-federal-reserve--bailouts)
20. [Federal Reserve — Foreclosure Dynamics](#20-federal-reserve--foreclosure-dynamics)
21. [Fiscal Policy — Government](#21-fiscal-policy--government)
22. [Fiscal Stimulus](#22-fiscal-stimulus)
23. [Government Transfers (EITC, SNAP, Medicaid)](#23-government-transfers-eitc-snap-medicaid)
24. [Unemployment Fund (Legacy)](#24-unemployment-fund-legacy)
25. [Central Bank (Legacy)](#25-central-bank-legacy)
26. [Housing Params (UNUSED)](#26-housing-params-unused)

---

## Legend

- **NL** = Neolib Utopia preset override
- **RUS** = Real US Economy preset override  
- **HB** = Homeowner Bailout preset override (inherits from RUS unless noted)
- **—** = not overridden (uses default)
- Fields marked ⚠️ are hardcoded in step.jl rather than parameterized

---

## 1. Economy & Initialization

**Struct**: `EconomyParams` (economy.jl)

| Field | Type | Default | Description | Valid Range | NL | RUS | HB |
|---|---|---|---|---|---|---|---|
| `n_households` | Int | 1000 | Number of households | ≥100 | — | — | — |
| `n_firms` | Int | 80 | Number of firms | ≥10 | — | — | — |
| `base_wage` | Float64 | 10.0 | Starting wage level | >0 | — | — | — |
| `base_productivity` | Float64 | 1.0 | Output per worker | >0 | — | — | — |
| `base_markup` | Float64 | 0.28 | Initial firm markup (28%) | [0.05, 0.50] | — | — | — |
| `initial_wealth` | Float64 | 100.0 | Mean household wealth | >0 | — | — | — |
| `wealth_inequality` | Float64 | 0.5 | Std dev of log-normal wealth | [0, 3] | — | — | — |
| `initial_firm_cash` | Float64 | 800.0 | Starting cash per firm | >0 | — | — | — |
| `output_buffer` | Float64 | 0.2 | Extra production beyond expected demand (20%) | [0, 1] | — | — | — |
| `init_employment_rate` | Float64 | 0.930 | Initial employment rate (93%) | [0.5, 1.0] | — | — | — |
| `init_inventory_months` | Float64 | 2.9 | Initial inventory months of demand | [0, 12] | — | — | — |
| `init_debt_multiplier` | Float64 | 7.0 | Initial govt debt as multiple of monthly GDP | [0, 50] | — | — | — |
| `init_loan_fraction` | Float64 | 0.40 | Fraction of firms with initial loans | [0, 1] | — | — | — |
| `init_loan_months` | Float64 | 3.0 | Loan size in months of wage bill | [0, 24] | — | — | — |
| `init_retained_earnings` | Float64 | 1.5 | Retained earnings as multiple of firm cash | [0, 10] | — | — | — |
| `init_borrower_cash` | Float64 | 1.0 | Cash multiplier for borrowing firms | [0.1, 5] | — | — | — |
| `sector_params` | SectorParams | SectorParams() | Sub-struct for multi-sector config | — | — | — | — |

---

## 2. Multi-Sector Economy

**Struct**: `SectorParams` (economy.jl)

### Employment Shares (must sum to ~1.0)

| Field | Type | Default | Description | NL | RUS | HB |
|---|---|---|---|---|---|---|
| `private_employment_share` | Float64 | 0.695 | Private sector share (~66%) | — | — | — |
| `contractor_employment_share` | Float64 | 0.058 | Government contractor share | — | — | — |
| `nonprofit_employment_share` | Float64 | 0.080 | Nonprofit sector share | — | — | — |
| `government_employment_share` | Float64 | 0.140 | Government sector share | — | — | — |
| `religious_employment_share` | Float64 | 0.014 | Religious organization share | — | — | — |
| `self_employed_share` | Float64 | 0.014 | Self-employed share | — | — | — |

### Government Spending Flow (must sum to 1.0)

| Field | Type | Default | Description | NL | RUS | HB |
|---|---|---|---|---|---|---|
| `govt_direct_payroll_share` | Float64 | 0.50 | To government establishments (50%) | — | — | — |
| `govt_grants_share` | Float64 | 0.20 | To nonprofit grants (20%) | — | — | — |
| `govt_contracts_share` | Float64 | 0.20 | To contractor firms (20%) | — | — | — |
| `govt_transfers_share` | Float64 | 0.10 | To household transfers (10%) | — | — | — |

### Wage Multipliers (relative to market)

| Field | Type | Default | NL | RUS | HB |
|---|---|---|---|---|---|
| `private_wage_mult` | Float64 | 1.0 | — | — | — |
| `contractor_wage_mult` | Float64 | 1.0 | — | — | — |
| `nonprofit_wage_mult` | Float64 | 0.85 | — | — | — |
| `government_wage_mult` | Float64 | 0.90 | — | — | — |
| `religious_wage_mult` | Float64 | 0.70 | — | — | — |
| `self_employed_wage_mult` | Float64 | 0.80 | — | — | — |

### Hiring/Firing Speed Multipliers (1.0 = normal)

| Field | Type | Default | Description | NL | RUS | HB |
|---|---|---|---|---|---|---|
| `private_hiring_speed` | Float64 | 1.0 | | — | — | — |
| `contractor_hiring_speed` | Float64 | 1.0 | | — | — | — |
| `nonprofit_hiring_speed` | Float64 | 0.5 | 50% slower | — | — | — |
| `government_hiring_speed` | Float64 | 0.7 | 30% slower | — | — | — |
| `religious_hiring_speed` | Float64 | 0.3 | 70% slower | — | — | — |
| `private_firing_speed` | Float64 | 1.0 | | — | — | — |
| `contractor_firing_speed` | Float64 | 1.0 | | — | — | — |
| `nonprofit_firing_speed` | Float64 | 0.5 | | — | — | — |
| `government_firing_speed` | Float64 | 0.3 | 70% slower | — | — | — |
| `religious_firing_speed` | Float64 | 0.5 | | — | — | — |

### Entry/Exit Rates (annual)

| Field | Type | Default | NL | RUS | HB |
|---|---|---|---|---|---|
| `private_entry_rate` | Float64 | 0.10 | — | — | — |
| `private_exit_rate` | Float64 | 0.08 | — | — | — |
| `contractor_entry_rate` | Float64 | 0.05 | — | — | — |
| `contractor_exit_rate` | Float64 | 0.03 | — | — | — |
| `nonprofit_entry_rate` | Float64 | 0.03 | — | — | — |
| `nonprofit_exit_rate` | Float64 | 0.02 | — | — | — |
| `enable_sectors` | Bool | true | Enable multi-sector | — | — | — |

---

## 3. Labor Market — Wages

**Struct**: `WageParams` (economy.jl)

| Field | Type | Default | Description | Valid Range | NL | RUS | HB |
|---|---|---|---|---|---|---|---|
| `base_wage` | Float64 | 10.0 | Reference wage level | >0 | — | — | — |
| `min_wage` | Float64 | 5.0 | Minimum allowed wage | >0 | — | — | — |
| `wage_adjustment_speed` | Float64 | 0.02 | Max adjustment per period (2%) | [0, 0.20] | — | — | — |
| `max_wage_increase` | Float64 | 0.003 | Max 0.3% monthly (~3.6%/yr) | [0, 0.05] | — | — | — |
| `max_wage_decrease` | Float64 | 0.005 | Max 0.5% monthly decline | [0, 0.05] | — | — | — |
| `downward_stickiness` | Float64 | 0.5 | Wages fall 50% slower than they rise | [0, 1] | — | — | — |
| `reservation_premium` | Float64 | 1.05 | Workers want 5% premium over current | [1.0, 1.5] | — | — | — |
| `reservation_decay_rate` | Float64 | 0.02 | Reservation wage decay per month | [0, 0.10] | — | — | — |

### ⚠️ Hardcoded COLA Parameters (step.jl)

These wage dynamics are embedded in step.jl and cannot be changed without editing source:

| Value | Description | Suggested Location |
|---|---|---|
| `0.002` | Target COLA monthly rate (2.4%/year) | WageParams.cola_target_monthly |
| `0.10` | Unemployment threshold for COLA suppression | WageParams.cola_severe_slack_threshold |
| `0.30` | COLA scaling at severe slack | WageParams.cola_severe_slack_rate |
| `0.06` | Unemployment transition for COLA scaling | WageParams.cola_moderate_slack_threshold |
| `0.10` | Profit margin threshold for full COLA | WageParams.cola_margin_threshold |

---

## 4. Labor Market — Job Search

**Struct**: `JobSearchParams` (economy.jl)

| Field | Type | Default | Description | Valid Range | NL | RUS | HB |
|---|---|---|---|---|---|---|---|
| `employed_search_prob` | Float64 | 0.10 | 10% of employed search/month | [0, 1] | — | — | — |
| `unemployed_search_prob` | Float64 | 1.0 | All unemployed search | [0, 1] | — | — | — |
| `search_sample_size` | Int | 3 | Firms sampled per search | [1, 20] | — | — | — |
| `quit_threshold` | Float64 | 0.10 | Quit if offer is 10% better | [0, 1] | — | — | — |
| `min_tenure_to_quit` | Int | 3 | Months before worker can quit | [0, 24] | — | — | — |
| `wage_posting_adjustment` | Float64 | 0.005 | Max 0.5% posted wage change/period | [0, 0.10] | — | — | — |
| `target_turnover` | Float64 | 0.02 | 2% monthly turnover is "normal" | [0, 0.20] | — | — | — |
| `turnover_ema_alpha` | Float64 | 0.3 | Smoothing for turnover rate | [0, 1] | — | — | — |
| `raise_existing_wages` | Bool | true | Raise wages for current employees | — | — | — | — |
| `existing_wage_catch_up` | Float64 | 0.3 | Existing wages move 30% toward posted/month | [0, 1] | — | — | — |

---

## 5. Labor Force Participation

**Struct**: `LaborForceParams` (economy.jl)

| Field | Type | Default | Description | Valid Range | NL | RUS | HB |
|---|---|---|---|---|---|---|---|
| `init_caregiver_rate` | Float64 | 0.07 | 7% start as caregivers | [0, 0.20] | — | — | — |
| `init_discouraged_rate` | Float64 | 0.03 | 3% start as discouraged | [0, 0.10] | — | — | — |
| `employed_to_caregiver` | Float64 | 0.001 | 0.1% monthly transition rate | [0, 0.01] | — | — | — |
| `caregiver_to_unemployed` | Float64 | 0.012 | 1.2% monthly re-entry | [0, 0.05] | — | — | — |
| `unemployed_to_discouraged_base` | Float64 | 0.04 | 4% monthly base rate | [0, 0.20] | — | — | — |
| `unemployed_to_discouraged_6mo` | Float64 | 0.05 | 5% after 6mo unemployed | [0, 0.20] | — | — | — |
| `unemployed_to_discouraged_12mo` | Float64 | 0.10 | 10% after 12mo unemployed | [0, 0.30] | — | — | — |
| `discouraged_to_unemployed_base` | Float64 | 0.01 | 1% monthly in normal times | [0, 0.10] | — | — | — |
| `discouraged_to_unemployed_boom` | Float64 | 0.03 | 3% when unemp < 4% | [0, 0.10] | — | — | — |
| `discouraged_to_unemployed_random` | Float64 | 0.005 | 0.5% spontaneous re-entry | [0, 0.05] | — | — | — |

---

## 6. Production & Inventory

**Struct**: `InventoryParams` (economy.jl)

| Field | Type | Default | Description | Valid Range | NL | RUS | HB |
|---|---|---|---|---|---|---|---|
| `target_months` | Float64 | 1.5 | Desired inventory coverage (months) | [0.5, 6] | — | — | — |
| `min_months` | Float64 | 0.5 | Urgent restocking threshold | [0, 2] | — | — | — |
| `max_months` | Float64 | 4.0 | Urgent cutback threshold | [2, 12] | — | — | — |
| `depreciation_rate` | Float64 | 0.02 | Monthly spoilage/obsolescence (2%) | [0, 0.10] | — | — | — |
| `production_adjustment_speed` | Float64 | 0.2 | Max production change per period | [0, 1] | — | — | — |

### ⚠️ Hardcoded Production Parameters (step.jl)

| Value | Location | Description | Suggested Location |
|---|---|---|---|
| `0.30` | step.jl:599 | Inventory replenishment speed (30% of gap/period) | InventoryParams |
| `0.05` | step.jl:603 | Production buffer above expected demand (5%) | InventoryParams |
| `0.50` | step.jl:606 | Minimum production floor (50% of expected demand) | InventoryParams |

---

## 7. Pricing

**Struct**: `PricingParams` (economy.jl)

| Field | Type | Default | Description | Valid Range | NL | RUS | HB |
|---|---|---|---|---|---|---|---|
| `min_markup` | Float64 | 0.10 | Floor (10%) | [0, 0.30] | — | — | — |
| `max_markup` | Float64 | 0.35 | Ceiling (35%) | [0.10, 1.0] | — | — | — |
| `target_markup` | Float64 | 0.28 | Anchor markup (28%) | [min, max] | — | — | — |
| `markup_adjustment_speed` | Float64 | 0.002 | Inventory-based adjustment (0.2%/period) | [0, 0.05] | — | — | — |
| `markup_reversion_speed` | Float64 | 0.10 | 10% of gap toward target/period | [0, 1] | — | — | — |
| `high_inventory_threshold` | Float64 | 3.0 | Cut prices above 3 months inventory | [1, 12] | — | — | — |
| `low_inventory_threshold` | Float64 | 0.5 | Raise prices below 0.5 months | [0, 2] | — | — | — |

### ⚠️ Hardcoded Pricing Parameters (step.jl)

| Value | Location | Description | Suggested Location |
|---|---|---|---|
| `0.50` | step.jl:646 | Price adjustment speed upward (fast) | PricingParams |
| `0.25` | step.jl:648 | Price adjustment speed downward (sticky) | PricingParams |
| `0.5` | step.jl:553 | Downward markup adjustment speed multiplier | PricingParams |

---

## 8. Credit & Commercial Banking

**Struct**: `CreditParams` (economy.jl)

| Field | Type | Default | Description | Valid Range | NL | RUS | HB |
|---|---|---|---|---|---|---|---|
| `max_single_loan` | Float64 | 10,000.0 | Maximum loan to one firm | >0 | — | — | — |
| `max_loan_to_value` | Float64 | 0.8 | Max loan as fraction of assets | [0, 1] | — | — | — |
| `spread` | Float64 | 0.02 | Lending rate = base + spread | [0, 0.10] | — | — | — |
| `deposit_spread` | Float64 | 0.01 | Deposit rate = base - spread | [0, 0.05] | — | — | — |
| `reserve_ratio` | Float64 | 0.10 | Required reserve ratio (10%) | [0, 0.50] | — | — | — |
| `capital_requirement` | Float64 | 0.08 | Basel-like capital ratio (8%) | [0.04, 0.20] | — | — | — |
| `initial_bank_capital` | Float64 | 10,000.0 | Starting commercial bank capital | >0 | — | — | — |

**Struct**: `CommercialBank` (commercial_bank.jl) — entity with inline defaults

| Field | Type | Default | Description |
|---|---|---|---|
| `deposits` | Float64 | 0.0 | Total household deposits |
| `reserves` | Float64 | 0.0 | Cash reserves |
| `loans_outstanding` | Float64 | 0.0 | Business loans |
| `capital` | Float64 | 10,000.0 | Bank equity |
| `reserve_ratio` | Float64 | 0.10 | Required reserves (duplicates CreditParams) |
| `capital_requirement` | Float64 | 0.08 | Capital ratio (duplicates CreditParams) |
| `max_loan_to_value` | Float64 | 0.80 | Max LTV |
| `deposit_rate` | Float64 | 0.03 | Annual rate to depositors (3%) |
| `lending_rate` | Float64 | 0.07 | Annual rate on loans (7%) |

---

## 9. Investment

**Struct**: `InvestmentParams` (economy.jl)

| Field | Type | Default | Description | Valid Range | NL | RUS | HB |
|---|---|---|---|---|---|---|---|
| `profit_threshold` | Float64 | 0.02 | Min profit rate to invest (2%) | [0, 0.20] | — | — | — |
| `capacity_gap_threshold` | Float64 | 0.75 | Invest when capacity util > 75% | [0.5, 1.0] | — | — | — |
| `investment_rate` | Float64 | 0.12 | Fill 12% of capacity gap/period | [0, 0.50] | — | — | — |
| `depreciation_rate` | Float64 | 0.010 | 1%/month = ~11%/year capital depreciation | [0, 0.05] | — | — | — |
| `capital_productivity` | Float64 | 0.5 | Output per unit capital | [0.1, 5.0] | — | — | — |
| `max_leverage` | Float64 | 0.8 | Max debt/equity ratio | [0, 5] | — | — | — |
| `internal_finance_rate` | Float64 | 0.20 | 20% from retained earnings | [0, 1] | — | — | — |
| `investment_loan_rate` | Float64 | 0.05 | 5% annual on investment loans | [0, 0.20] | — | — | — |
| `dividend_rate` | Float64 | 0.40 | 40% of profits as dividends | [0, 1] | — | — | — |

### ⚠️ Hardcoded Investment Parameters (step.jl)

| Value | Location | Description | Suggested Location |
|---|---|---|---|
| `0.12` | step.jl:1688 | Depreciation cost per unit as fraction of wage_offer | InvestmentParams |

---

## 10. Productivity

**Struct**: `ProductivityParams` (economy.jl)

| Field | Type | Default | Description | Valid Range | NL | RUS | HB |
|---|---|---|---|---|---|---|---|
| `base_growth_rate` | Float64 | 0.00025 | 0.025%/month ≈ 0.3%/year TFP growth | [0, 0.01] | — | — | — |
| `investment_boost` | Float64 | 0.001 | Productivity gain from investment | [0, 0.01] | — | — | — |
| `max_productivity` | Float64 | 10.0 | Cap to prevent runaway | [1, 100] | — | — | — |

---

## 11. Firm Dynamics (Entry/Exit)

**Struct**: `FirmDynamicsParams` (economy.jl)

| Field | Type | Default | Description | Valid Range | NL | RUS | HB |
|---|---|---|---|---|---|---|---|
| `entry_profit_threshold` | Float64 | 0.05 | 5% avg profit rate attracts entry | [0, 0.30] | — | — | — |
| `exit_loss_months` | Int | 24 | Exit after 24 months of losses | [1, 60] | — | — | — |
| `min_entry_credit` | Float64 | 2000.0 | Need 2000 credit available | >0 | — | — | — |
| `startup_capital` | Float64 | 500.0 | New firm capital | >0 | — | — | — |
| `startup_cash` | Float64 | 500.0 | New firm cash | >0 | — | — | — |
| `min_unemployment_for_entry` | Float64 | 0.02 | Need 2% unemployed | [0, 0.20] | — | — | — |
| `max_firms` | Int | 0 | Cap (0 = auto: 1.5× n_firms) | ≥0 | — | — | — |
| `entry_rate` | Float64 | 0.015 | Max 1.5% of firms can enter/period | [0, 0.10] | — | — | — |
| `min_firm_employees` | Int | 5 | Minimum employees for viability | [1, 20] | — | — | — |

---

## 12. Firm Debt & Insolvency

**Struct**: `FirmDebtParams` (economy.jl)

| Field | Type | Default | Description | Valid Range | NL | RUS | HB |
|---|---|---|---|---|---|---|---|
| `max_debt_to_revenue` | Float64 | 3.0 | Max debt = 3× annual revenue | [1, 10] | 3.0 | **4.0** | 4.0 |
| `principal_repayment_rate` | Float64 | 0.01 | 1%/month principal paydown | [0, 0.05] | — | **0.008** | 0.008 |
| `base_interest_rate` | Float64 | 0.05 | 5% annual base rate | [0, 0.20] | — | — | — |
| `insolvency_months` | Int | 6 | Months of distress before failure | [1, 24] | **3** | **4** | 4 |
| `distress_cash_threshold` | Float64 | 0.5 | Distressed if cash < 0.5× debt service | [0, 5] | — | — | — |

---

## 13. Housing — Rental Sector

**Struct**: `HousingSector` (housing.jl) — mutable entity, not a pure param struct

| Field | Type | Default | Description |
|---|---|---|---|
| `total_units` | Int | 0 | Set during initialization |
| `occupied_units` | Int | 0 | Currently rented units |
| `vacancy_rate` | Float64 | 0.05 | 5% natural vacancy |
| `base_rent` | Float64 | 0.0 | Set based on wages |
| `current_rent` | Float64 | 0.0 | Current monthly rent |
| `rent_growth_rate` | Float64 | 0.0 | Recent rent inflation |
| `operating_costs_rate` | Float64 | 0.80 | 80% of rent recirculates (maintenance, etc.) |
| `construction_rate` | Float64 | 0.002 | 0.2%/month new units (~2.4%/year) |
| `construction_cost_multiplier` | Float64 | 24.0 | Cost = 24 months of rent |
| `price_to_rent_ratio` | Float64 | 200.0 | Home price = 200× monthly rent |

---

## 14. Housing — Market & Mortgages

**Struct**: `HousingMarketParams` (housing_market.jl)

### Appreciation & Volatility

| Field | Type | Default | Description | NL | RUS | HB |
|---|---|---|---|---|---|---|
| `base_appreciation` | Float64 | 0.045 | 4.5%/year normal appreciation | **0.04** | **0.05** | 0.05 |
| `appreciation_volatility` | Float64 | 0.004 | Monthly volatility | — | **0.008** | 0.008 |

### Homeownership

| Field | Type | Default | Description | NL | RUS | HB |
|---|---|---|---|---|---|---|
| `homeownership_rate` | Float64 | 0.65 | 65% target ownership | — | — | — |
| `initial_ltv_mean` | Float64 | 0.80 | Mean LTV for new buyers | — | — | — |
| `initial_ltv_std` | Float64 | 0.10 | Std dev of initial LTV | — | — | — |
| `ltv_seasoning_rate` | Float64 | 0.002 | Monthly LTV reduction | — | — | — |

### Bubble Detection

| Field | Type | Default | Description | NL | RUS | HB |
|---|---|---|---|---|---|---|
| `bubble_growth_threshold` | Float64 | 0.12 | 12%+ annual = bubble | 0.12 | **0.08** | 0.08 |
| `bubble_years_trigger` | Int | 4 | Years of overheating before risk | — | **2** | 2 |
| `price_to_income_bubble` | Float64 | 5.5 | P/I ratio indicating bubble | — | **4.0** | 4.0 |

### Crash Mechanics

| Field | Type | Default | Description | NL | RUS | HB |
|---|---|---|---|---|---|---|
| `crash_prob_base` | Float64 | 0.002 | 0.2% monthly when in bubble | **0.001** | **0.004** | 0.004 |
| `crash_duration_years_min` | Float64 | 3.0 | Minimum crash duration | — | 3.0 | 3.0 |
| `crash_duration_years_max` | Float64 | 5.0 | Maximum crash duration | — | **6.0** | 6.0 |
| `crash_magnitude_mean` | Float64 | -0.20 | Mean crash: -20% | **-0.15** | **-0.25** | -0.25 |
| `crash_magnitude_std` | Float64 | 0.05 | Std dev of crash magnitude | — | **0.10** | 0.10 |
| `crash_floor` | Float64 | -0.30 | Max crash: -30% | — | **-0.40** | -0.40 |
| `recovery_years` | Float64 | 5.0 | Average recovery time | — | — | — |

### Wealth Effect

| Field | Type | Default | Description | NL | RUS | HB |
|---|---|---|---|---|---|---|
| `wealth_effect_mpc` | Float64 | 0.07 | 7% MPC on housing wealth | — | — | — |
| `wealth_effect_loss_mult` | Float64 | 1.3 | Losses hurt 30% more | — | — | — |

### Mortgage

| Field | Type | Default | Description | NL | RUS | HB |
|---|---|---|---|---|---|---|
| `mortgage_rate` | Float64 | 0.065 | 6.5% annual rate | — | — | — |
| `mortgage_term_years` | Int | 30 | 30-year mortgage | — | — | — |
| `foreclosure_months` | Int | 12 | Months before foreclosure | — | — | — |

### Home Buying

| Field | Type | Default | Description | NL | RUS | HB |
|---|---|---|---|---|---|---|
| `home_purchase_rate` | Float64 | 0.06 | 6% of eligible renters buy/month | — | — | — |
| `min_employment_months_to_buy` | Int | 4 | Job stability requirement | — | — | — |
| `housing_turnover_rate` | Float64 | 0.004 | 0.4%/month (~5%/yr) | — | — | — |
| `base_price_to_income` | Float64 | 3.5 | Home price = 3.5× annual income | — | — | — |
| `min_down_payment_pct` | Float64 | 0.20 | 20% minimum down payment | — | — | — |

### Speculation (Phase 14)

| Field | Type | Default | Description | NL | RUS | HB |
|---|---|---|---|---|---|---|
| `speculation_momentum` | Float64 | 0.0 | 0 = stable, 0.03+ = realistic | 0.0 | **0.05** | 0.05 |
| `momentum_persistence` | Float64 | 0.9 | Housing momentum stickiness | — | **0.93** | 0.93 |

---

## 15. Stock Market

**Struct**: `StockMarketParams` (stock_market.jl)

### Valuation

| Field | Type | Default | Description | NL | RUS | HB |
|---|---|---|---|---|---|---|
| `base_pe` | Float64 | 17.0 | Historical average P/E | 17.0 | 17.0 | 17.0 |
| `earnings_smoothing` | Float64 | 0.20 | EMA alpha for earnings | — | — | — |

### Bubble Detection

| Field | Type | Default | Description | NL | RUS | HB |
|---|---|---|---|---|---|---|
| `pe_bubble_threshold` | Float64 | 25.0 | Elevated territory | 25.0 | **22.0** | 22.0 |
| `pe_severe_bubble` | Float64 | 35.0 | Dot-com level | 35.0 | **32.0** | 32.0 |
| `growth_bubble_threshold` | Float64 | 0.15 | 15%+ annual = bubble | — | 0.15 | 0.15 |
| `bubble_years_trigger` | Int | 3 | Years of overheating | — | **2** | 2 |

### Crash Mechanics

| Field | Type | Default | Description | NL | RUS | HB |
|---|---|---|---|---|---|---|
| `crash_prob_base` | Float64 | 0.02 | 2% monthly in bubble | **0.015** | 0.02 | 0.02 |
| `crash_prob_severe` | Float64 | 0.08 | 8% in severe bubble | **0.05** | **0.10** | 0.10 |
| `crash_mean` | Float64 | -0.35 | Mean crash: -35% | **-0.30** | **-0.40** | -0.40 |
| `crash_std` | Float64 | 0.10 | Std dev of crash magnitude | — | **0.15** | 0.15 |
| `crash_floor` | Float64 | -0.55 | Max crash: -55% | — | **-0.60** | -0.60 |
| `recovery_years` | Float64 | 4.0 | Average recovery time | — | — | — |

### Wealth Effect

| Field | Type | Default | Description | NL | RUS | HB |
|---|---|---|---|---|---|---|
| `wealth_effect_mpc` | Float64 | 0.03 | 3% MPC on paper gains | — | — | — |
| `wealth_effect_loss_mult` | Float64 | 1.5 | Losses hurt 50% more | — | — | — |

### Normal Dynamics

| Field | Type | Default | Description | NL | RUS | HB |
|---|---|---|---|---|---|---|
| `base_return` | Float64 | 0.10 | 10% annual expected return | — | — | — |
| `volatility` | Float64 | 0.04 | 4% monthly std dev | — | **0.05** | 0.05 |
| `pe_adjustment_speed` | Float64 | 0.10 | Speed of P/E adjustment | — | **0.15** | 0.15 |

### Speculation (Phase 14)

| Field | Type | Default | Description | NL | RUS | HB |
|---|---|---|---|---|---|---|
| `speculation_momentum` | Float64 | 0.0 | 0 = no momentum, 0.05 = realistic | 0.0 | **0.30** | 0.30 |
| `momentum_persistence` | Float64 | 0.8 | Momentum stickiness | 0.0 | **0.95** | 0.95 |

### ⚠️ Hardcoded Stock Market Parameters (step.jl)

| Value | Location | Description |
|---|---|---|
| `0.10` | step.jl:1965 | Assumed profit margin for earnings proxy |

---

## 16. Banking Sector (Individual Banks)

**Struct**: `BankingParams` (banking_sector.jl)

### Capital Requirements

| Field | Type | Default | Description | NL | RUS | HB |
|---|---|---|---|---|---|---|
| `min_capital_ratio` | Float64 | 0.04 | 4% regulatory minimum (Basel) | — | 0.04 | 0.04 |
| `target_capital_ratio` | Float64 | 0.10 | 10% healthy target | — | 0.10 | 0.10 |

### Credit Crunch

| Field | Type | Default | Description | NL | RUS | HB |
|---|---|---|---|---|---|---|
| `stress_capital_ratio` | Float64 | 0.06 | Below 6% = stressed | — | — | — |
| `credit_reduction_rate` | Float64 | 0.20 | 20% less lending per 1% shortfall | — | — | — |

### Bad Debt Recovery

| Field | Type | Default | Description | NL | RUS | HB |
|---|---|---|---|---|---|---|
| `foreclosure_recovery_rate` | Float64 | 0.60 | 60% recovery on foreclosures | — | — | — |
| `firm_default_recovery_rate` | Float64 | 0.30 | 30% recovery on firm defaults | — | — | — |

### Interest & Profit

| Field | Type | Default | Description | NL | RUS | HB |
|---|---|---|---|---|---|---|
| `net_interest_margin` | Float64 | 0.025 | 2.5% annual NIM | — | — | — |
| `bank_operating_cost_rate` | Float64 | 0.0 | Operating cost rate (disabled) | — | — | — |
| `bank_dividend_payout_rate` | Float64 | 0.40 | 40% of net income as dividends | — | — | — |

### Credit Procyclicality (Phase 14)

| Field | Type | Default | Description | NL | RUS | HB |
|---|---|---|---|---|---|---|
| `credit_procyclicality` | Float64 | 0.0 | 0 = none, 0.3 = realistic | 0.0 | **0.30** | 0.30 |
| `max_ltv_base` | Float64 | 0.80 | Base max LTV (80%) | 0.80 | 0.80 | 0.80 |
| `max_ltv_boom_adjustment` | Float64 | 0.15 | Can rise to 95% in booms | **0.0** | 0.15 | 0.15 |
| `max_debt_to_revenue_adjustment` | Float64 | 1.0 | Firm leverage growth in booms | **0.0** | **1.5** | 1.5 |

---

## 17. Federal Reserve — Rate Policy

**Struct**: `FedParams` (federal_reserve.jl)

| Field | Type | Default | Description | NL | RUS | HB |
|---|---|---|---|---|---|---|
| `normal_rate` | Float64 | 0.05 | 5% normal Fed funds rate | 0.05 | **0.04** | 0.04 |
| `rate_floor` | Float64 | 0.0 | Zero lower bound | — | 0.0 | 0.0 |
| `rate_ceiling` | Float64 | 0.20 | 20% ceiling | — | — | — |
| `rate_cut_unemployment_trigger` | Float64 | 0.06 | 6% triggers cuts | 0.06 | **0.08** | 0.08 |
| `rate_cut_stock_trigger` | Float64 | -0.20 | 20% stock decline | -0.20 | -0.20 | -0.20 |
| `rate_cut_housing_trigger` | Float64 | -0.10 | 10% housing decline | — | -0.10 | -0.10 |
| `rate_cut_increment` | Float64 | 0.0025 | 25bp per meeting | — | **0.005** | 0.005 |
| `rate_hike_increment` | Float64 | 0.0025 | 25bp hikes | — | 0.0025 | 0.0025 |
| `emergency_cut_increment` | Float64 | 0.0075 | 75bp emergency cuts | — | **0.01** | 0.01 |
| `mortgage_spread` | Float64 | 0.015 | Mortgage = Fed + 1.5% | — | 0.015 | 0.015 |
| `corporate_spread_base` | Float64 | 0.02 | Corporate = Fed + 2% | — | — | — |
| `inflation_target` | Float64 | 0.02 | 2% target inflation | — | — | — |
| `neutral_unemployment` | Float64 | 0.05 | 5% natural rate | — | — | — |
| `taylor_inflation_weight` | Float64 | 0.5 | Weight on inflation gap | — | — | — |
| `taylor_unemployment_weight` | Float64 | 0.5 | Weight on unemp gap | — | — | — |

---

## 18. Federal Reserve — Quantitative Easing

**Struct**: `QEParams` (federal_reserve.jl)

| Field | Type | Default | Description | NL | RUS | HB |
|---|---|---|---|---|---|---|
| `trigger_rate` | Float64 | 0.0025 | Start QE at 0.25% | 0.0025 | **0.005** | 0.005 |
| `trigger_unemployment` | Float64 | 0.08 | And unemp > 8% | — | — | — |
| `monthly_purchases` | Float64 | 85.0 | $85B/month | **50.0** | **100.0** | 100.0 |
| `max_balance_sheet` | Float64 | 9000.0 | $9T cap | **6000.0** | **10000.0** | 10000.0 |
| `mbs_share` | Float64 | 0.60 | 60% MBS | — | 0.60 | 0.60 |
| `treasury_share` | Float64 | 0.40 | 40% Treasuries | — | — | — |
| `taper_unemployment` | Float64 | 0.065 | Taper when unemp < 6.5% | — | — | — |
| `taper_rate` | Float64 | 0.10 | 10% reduction/month | — | — | — |

---

## 19. Federal Reserve — Bailouts

**Struct**: `BailoutParams` (federal_reserve.jl)

### Bank Bailout Tiers (TBTF)

| Field | Type | Default | Description | NL | RUS | HB |
|---|---|---|---|---|---|---|
| `tier1_threshold` | Float64 | 0.05 | >5% market share = Tier 1 | — | — | — |
| `tier2_threshold` | Float64 | 0.02 | 2-5% = Tier 2 | — | — | — |
| `bailout_trigger_ratio` | Float64 | 0.04 | Equity < 4% triggers bailout | — | — | — |
| `tier1_coverage` | Float64 | 1.0 | 100% recap for Tier 1 | 1.0 | 1.0 | 1.0 |
| `tier2_coverage` | Float64 | 0.80 | 80% for Tier 2 | 0.80 | **0.85** | **0.85** |
| `tier3_coverage` | Float64 | 0.0 | Tier 3 can fail | — | — | — |
| `forced_merger_enabled` | Bool | true | Allow forced mergers | — | true | true |
| `merger_sweetener` | Float64 | 0.20 | 20% bad asset guarantee | — | — | — |

### Homeowner Bailout (Counterfactual)

| Field | Type | Default | Description | NL | RUS | HB |
|---|---|---|---|---|---|---|
| `homeowner_bailout_enabled` | Bool | false | Enable HAMP/principal reduction | false | false | **true** |
| `hamp_target_dti` | Float64 | 0.31 | Reduce payments to 31% income | — | — | 0.31 |
| `principal_reduction_ltv` | Float64 | 1.0 | Reduce to 100% LTV | — | — | 1.0 |
| `homeowner_bailout_income_cap` | Float64 | 75000.0 | Income eligibility cap | — | — | **150000.0** |

---

## 20. Federal Reserve — Foreclosure Dynamics

**Struct**: `ForeclosureParams` (federal_reserve.jl)

| Field | Type | Default | Description | Valid Range | NL | RUS | HB |
|---|---|---|---|---|---|---|---|
| `fire_sale_price_impact` | Float64 | 0.001 | Each foreclosure drops prices 0.1% | [0, 0.01] | — | — | — |
| `max_monthly_price_impact` | Float64 | 0.02 | Max 2% monthly impact | [0, 0.10] | — | — | — |
| `reo_liquidation_rate` | Float64 | 0.10 | 10% of REO sold/month | [0, 1] | — | — | — |
| `reo_discount` | Float64 | 0.35 | REO sells at 65% of value | [0, 1] | — | — | — |

---

## 21. Fiscal Policy — Government

**Struct**: `Government` (government.jl) — mutable entity with inline params

| Field | Type | Default | Description |
|---|---|---|---|
| `income_tax_rate` | Float64 | 0.22 | 22% effective tax rate |
| `corporate_tax_rate` | Float64 | 0.12 | 12% corporate profits tax |
| `base_spending` | Float64 | 0.17 | 17% of potential GDP baseline |
| `target_unemployment` | Float64 | 0.05 | 5% natural unemployment rate |
| `spending_response` | Float64 | 8.0 | +8% spending per 1pp above target |
| `potential_gdp` | Float64 | 0.0 | Set at initialization |

### ⚠️ Hardcoded Fiscal Parameters (step.jl)

| Value | Location | Description |
|---|---|---|
| `5.0` | step.jl:1012 | Spending surplus multiplier (boom spending reduction) |
| `0.70` | step.jl:1013 | Minimum spending floor in boom (70% of base) |
| `0.50` | step.jl:1018 | Max spending cap (50% of monthly potential GDP) |
| `0.6, 1.0, 1.5` | step.jl:1034-1041 | Debt consolidation thresholds (60%, 100%, 150% GDP) |
| `2.0, 2.5` | step.jl:1047-1049 | Sovereign stress thresholds (200%, 250% GDP) |
| `3.0` | step.jl:2677 | Hard debt cap (300% of GDP) |
| `0.20` | step.jl:3055 | Post-warmup debt reset (20% of GDP) |

---

## 22. Fiscal Stimulus

**Struct**: `StimulusParams` (fiscal_stimulus.jl)

### Unemployment Insurance

| Field | Type | Default | Description | NL | RUS | HB |
|---|---|---|---|---|---|---|
| `ui_weeks` | Int | 26 | Standard 26 weeks | — | 26 | 26 |
| `ui_replacement_rate` | Float64 | 0.50 | 50% of prior wage | — | 0.50 | 0.50 |
| `ui_payroll_tax_rate` | Float64 | 0.006 | 0.6% FUTA rate | — | — | — |
| `ui_max_weekly_benefit` | Float64 | 500.0 | Weekly cap | — | — | — |
| `ui_enabled` | Bool | true | Toggle UI | true | true | true |

### Progressive Taxation

| Field | Type | Default | Description | NL | RUS | HB |
|---|---|---|---|---|---|---|
| `progressive_tax_enabled` | Bool | false | Optional enhancement | — | — | — |
| `tax_brackets` | Vec{Float64} | [2500, 8333, 16667] | Monthly thresholds | — | — | — |
| `tax_rates` | Vec{Float64} | [0.10, 0.22, 0.32, 0.37] | Marginal rates | — | — | — |

### Discretionary Stimulus Triggers

| Field | Type | Default | Description | NL | RUS | HB |
|---|---|---|---|---|---|---|
| `stimulus_unemployment_trigger` | Float64 | 0.08 | 8% unemployment activates | — | — | — |
| `stimulus_gdp_decline_trigger` | Float64 | -0.02 | OR -2% GDP growth | — | — | — |
| `stimulus_cooldown_months` | Int | 24 | Months before reactivation | — | — | — |

### ARRA-Style Package

| Field | Type | Default | Description | NL | RUS | HB |
|---|---|---|---|---|---|---|
| `stimulus_gdp_share` | Float64 | 0.05 | 5% of annual GDP | — | — | — |
| `stimulus_tax_share` | Float64 | 0.33 | 33% as tax rebates | — | — | — |
| `stimulus_spending_share` | Float64 | 0.40 | 40% as infrastructure | — | — | — |
| `stimulus_safety_net_share` | Float64 | 0.27 | 27% as transfers | — | — | — |
| `stimulus_duration_months` | Int | 24 | Spread over 24 months | — | — | — |

### Multipliers

| Field | Type | Default | Description | NL | RUS | HB |
|---|---|---|---|---|---|---|
| `tax_multiplier` | Float64 | 0.75 | Tax cut multiplier | — | — | — |
| `spending_multiplier` | Float64 | 1.70 | Infrastructure multiplier | — | — | — |
| `transfer_multiplier` | Float64 | 1.50 | Transfer multiplier | — | — | — |

### Enhanced UI (Crisis Mode)

| Field | Type | Default | Description | NL | RUS | HB |
|---|---|---|---|---|---|---|
| `enhanced_ui_enabled` | Bool | false | $600/week CARES-style | false | false | false |
| `ui_bonus` | Float64 | 600.0 | Weekly bonus amount | — | — | — |
| `ui_extension_weeks` | Int | 13 | Extra weeks (39 total) | — | — | — |

### Stimulus Checks

| Field | Type | Default | Description | NL | RUS | HB |
|---|---|---|---|---|---|---|
| `stimulus_check_amount` | Float64 | 0.0 | 0 = disabled | 0.0 | 0.0 | 0.0 |
| `stimulus_income_cutoff` | Float64 | 75000.0 | Phase-out starts | — | — | — |
| `stimulus_income_phaseout` | Float64 | 25000.0 | Full phase-out range | — | — | — |

### PPP-Style Firm Support

| Field | Type | Default | Description | NL | RUS | HB |
|---|---|---|---|---|---|---|
| `ppp_enabled` | Bool | false | Toggle PPP grants | false | false | false |
| `ppp_months_covered` | Int | 2 | Months of payroll covered | — | — | — |
| `ppp_forgiveness_rate` | Float64 | 1.0 | 100% forgiven if headcount kept | — | — | — |
| `ppp_eligibility_threshold` | Float64 | 500.0 | Max employees for eligibility | — | — | — |
| `ppp_headcount_tolerance` | Float64 | 0.10 | 10% headcount drop allowed | — | — | — |

---

## 23. Government Transfers (EITC, SNAP, Medicaid)

**Struct**: `TransferParams` (economy.jl)

### EITC + Child Tax Credit

| Field | Type | Default | Description | Valid Range | NL | RUS | HB |
|---|---|---|---|---|---|---|---|
| `eitc_enabled` | Bool | true | Enable EITC | — | — | — | — |
| `eitc_income_threshold` | Float64 | 0.80 | Eligible if income < 80% median | [0, 1.5] | — | — | — |
| `eitc_max_benefit_rate` | Float64 | 0.15 | Max benefit = 15% of median/month | [0, 0.50] | — | — | — |
| `eitc_phase_out_start` | Float64 | 0.40 | Phase out at 40% of median | [0, 1] | — | — | — |
| `eitc_phase_out_rate` | Float64 | 0.20 | Reduces by 20¢/$1 above start | [0, 1] | — | — | — |

### SNAP (Food Assistance)

| Field | Type | Default | Description | Valid Range | NL | RUS | HB |
|---|---|---|---|---|---|---|---|
| `snap_enabled` | Bool | true | Enable SNAP | — | — | — | — |
| `snap_income_threshold` | Float64 | 0.50 | Eligible if income < 50% median | [0, 1] | — | — | — |
| `snap_max_benefit` | Float64 | 0.08 | Max = 8% of median/month | [0, 0.30] | — | — | — |
| `snap_benefit_reduction_rate` | Float64 | 0.30 | Reduces by 30¢/$1 of income | [0, 1] | — | — | — |
| `snap_recession_multiplier` | Float64 | 0.15 | +15%/pp unemployment above baseline | [0, 1] | — | — | — |
| `snap_baseline_unemployment` | Float64 | 0.05 | Baseline for recession calc | [0.02, 0.10] | — | — | — |

### Medicaid

| Field | Type | Default | Description | Valid Range | NL | RUS | HB |
|---|---|---|---|---|---|---|---|
| `medicaid_enabled` | Bool | true | Enable Medicaid | — | — | — | — |
| `medicaid_income_threshold` | Float64 | 0.55 | Eligible if income < 55% median | [0, 1] | — | — | — |
| `medicaid_consumption_boost` | Float64 | 0.05 | Increases disposable income by 5% | [0, 0.20] | — | — | — |

---

## 24. Unemployment Fund (Legacy)

**Struct**: `UnemploymentFund` (fund.jl) — mutable entity

| Field | Type | Default | Description |
|---|---|---|---|
| `balance` | Float64 | 10,000.0 | Current fund reserves |
| `benefit_rate` | Float64 | 0.70 | Benefit as fraction of avg wage (70%) — used as fallback when UI disabled |
| `contribution_rate` | Float64 | 0.03 | Payroll tax rate (3%) — superseded by StimulusParams.ui_payroll_tax_rate |

---

## 25. Central Bank (Legacy)

**Struct**: `CentralBank` (bank.jl) — Phase 1 lender of last resort

| Field | Type | Default | Description |
|---|---|---|---|
| `reserves` | Float64 | 100,000.0 | Monetary base |
| `loans_outstanding` | Float64 | 0.0 | Total loans to firms |
| `base_interest_rate` | Float64 | 0.05 | Policy rate (5%) |
| `deposit_rate` | Float64 | 0.04 | Rate on deposits (4%) |
| `lending_rate` | Float64 | 0.07 | Rate on firm loans (7%) |
| `bad_debt` | Float64 | 0.0 | Cumulative write-offs |
| `money_supply` | Float64 | 100,000.0 | M1 approximation |

---

## 26. Housing Params (UNUSED)

**Struct**: `HousingParams` (economy.jl)

> ⚠️ **WARNING**: This struct is defined and exported but **never consumed** by step.jl or any housing function. The housing sector uses `HousingSector` fields and hardcoded values instead. See audit for details.

| Field | Type | Default | Description |
|---|---|---|---|
| `rent_to_income_target` | Float64 | 0.30 | 30% of income to rent |
| `vacancy_target` | Float64 | 0.05 | 5% natural vacancy |
| `construction_rate` | Float64 | 0.002 | 0.2% new units/month |
| `operating_cost_rate` | Float64 | 0.30 | 30% of rent is costs (**conflicts with HousingSector.operating_costs_rate = 0.80**) |
| `landlord_share` | Float64 | 0.30 | Top 30% are landlords |
| `max_rent_increase` | Float64 | 0.01 | Max 1%/month rent increase |
| `max_rent_decrease` | Float64 | 0.005 | Max 0.5%/month rent decrease |

---

## Appendix: Goods Market

**Struct**: `MarketParams` (economy.jl)

| Field | Type | Default | Description | Valid Range | NL | RUS | HB |
|---|---|---|---|---|---|---|---|
| `price_sensitivity` | Float64 | 2.0 | β in logit demand model | [0.1, 10] | — | — | — |
| `rationing_threshold` | Float64 | 1.01 | Demand/supply ratio for rationing | [1.0, 2.0] | — | — | — |

---

## Appendix: Parameter Count Summary

| Domain | Struct | # Fields | Overridden by Presets? |
|---|---|---|---|
| Economy | EconomyParams | 17 | No |
| Sectors | SectorParams | 30 | No |
| Wages | WageParams | 8 | No |
| Job Search | JobSearchParams | 10 | No |
| Labor Force | LaborForceParams | 10 | No |
| Inventory | InventoryParams | 5 | No |
| Pricing | PricingParams | 7 | No |
| Goods Market | MarketParams | 2 | No |
| Credit | CreditParams | 7 | No |
| Investment | InvestmentParams | 9 | No |
| Productivity | ProductivityParams | 3 | No |
| Firm Dynamics | FirmDynamicsParams | 9 | No |
| Firm Debt | FirmDebtParams | 5 | Yes (NL, RUS) |
| Housing Rental | HousingSector | 10 | No |
| Housing Market | HousingMarketParams | 26 | Yes (NL, RUS) |
| Stock Market | StockMarketParams | 17 | Yes (NL, RUS) |
| Banking | BankingParams | 12 | Yes (NL, RUS) |
| Fed Rate | FedParams | 14 | Yes (NL, RUS) |
| QE | QEParams | 8 | Yes (NL, RUS) |
| Bailouts | BailoutParams | 11 | Yes (NL, RUS, HB) |
| Foreclosures | ForeclosureParams | 4 | No |
| Government | Government | 6 | No |
| Fiscal Stimulus | StimulusParams | 28 | Partially (NL, RUS) |
| Transfers | TransferParams | 11 | No |
| Unemp Fund | UnemploymentFund | 3 | No |
| Central Bank | CentralBank | 7 | No |
| Comm. Bank | CommercialBank | 10 | No |
| **UNUSED** | HousingParams | 7 | **N/A** |
| **TOTAL** | | **~345** | |
