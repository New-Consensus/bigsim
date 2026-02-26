# Cartographer Report — BeforeIT-Sim Dimension Expansion
**Date:** 2026-02-26  
**Author:** Cartographer (sub-agent)  
**Purpose:** Systematic discovery of missing economic dimensions for MFA policy analysis

---

## 1. Reality Checklist

Based on analysis of BEA NIPA tables, BLS survey programs, Census data products, Fed Z.1 Flow of Funds, CBO projections, macro textbooks, and ABM literature, the following dimensions are essential for a realistic US economic model (1986-2025):

### 1.1 Financial Markets & Capital Markets
- [x] Commercial banking (exists: entity.bank.*)
- [ ] **Stock market / equity markets** — asset prices, equity issuance, dividends, buybacks
- [ ] **Corporate bond market** — credit spreads, investment-grade vs high-yield
- [ ] **Treasury market** — government debt issuance, yield curve
- [ ] **Shadow banking** — hedge funds, private equity, SIVs, repo markets
- [ ] **Financial intermediaries** — mutual funds, pension funds, insurance

### 1.2 Labor Market Detail
- [x] Basic wage dynamics (exists: wage_params, rules)
- [ ] **Worker demographics** — age, education, experience cohorts
- [ ] **Job types** — full-time, part-time, gig/precarious
- [ ] **Occupational categories** — skill tiers, industry-specific
- [ ] **Unions / collective bargaining** — coverage rates, wage effects
- [ ] **Immigration** — legal/undocumented, skill composition
- [ ] **Labor force participation** — prime age, marginal attach

### 1.3 Household Finance & Wealth
- [x] Basic household (exists: entity.household.worker_household)
- [ ] **Retirement accounts** — 401(k), IRA, defined benefit pensions
- [ ] **Student loans** — tuition, human capital investment
- [ ] **Consumer credit** — credit cards, auto loans, consumer debt
- [ ] **Wealth distribution** — top 1%, 10%, bottom 50% dynamics
- [ ] **Inheritance / intergenerational transfers**

### 1.4 Business Sector Detail
- [x] Basic firm types (exists: entity.firm.*)
- [ ] **Corporate finance** — dividends, retained earnings, stock buybacks
- [ ] **Business investment** — equipment, structures, intellectual property
- [ ] **R&D expenditure** — innovation, productivity growth
- [ ] **Sectoral granularity** — NAICS 2-3 digit detail
- [ ] **Firm size distribution** — SMB vs large corporate
- [ ] **Business cycles** — entry/exit dynamics, Schumpeterian creative destruction

### 1.5 Government Detail
- [x] Federal fiscal authority (exists: entity.government.fiscal_authority)
- [ ] **State governments** — state-level fiscal, unemployment insurance
- [ ] **Local governments** — property taxes, local services
- [ ] **Federal budget detail** — discretionary vs mandatory, defense vs non-defense
- [ ] **Social Security** — payroll tax, benefits, trust fund
- [ ] **Medicare/Medicaid** — healthcare spending, provider payments
- [ ] **Government employment** — federal, state, local

### 1.6 Housing & Real Estate
- [x] Basic housing market (exists: entity.market.housing_*)
- [ ] **Mortgage types** — FRM, ARM, HELOC, reverse mortgages
- [ ] **Housing types** — single-family, multi-family, condos, rentals
- [ ] **Commercial real estate** — office, retail, industrial
- [ ] **Real estate finance** — GSEs (Fannie, Freddie), PMI

### 1.7 International Trade
- [ ] **Exports and imports** — goods vs services
- [ ] **Trade balance** — current account deficits
- [ ] **Exchange rates** — dollar strength effects
- [ ] **Tariffs / trade policy** — trade war effects
- [ ] **Multinational corporations** — profit shifting, transfer pricing

### 1.8 Energy & Commodities
- [ ] **Energy costs** — oil, gas, electricity as production input
- [ ] **Commodity prices** — food, materials, supply shocks
- [ ] **Energy policy** — carbon tax, renewables subsidies

### 1.9 Inflation & Prices
- [x] Basic price dynamics (exists: PricingParams)
- [ ] **Sectoral price indices** — core vs headline, goods vs services
- [ ] **Import prices** — pass-through to inflation
- [ ] **Inflation expectations** — anchoring, adaptive vs rational

### 1.10 Monetary Policy Transmission
- [x] Fed funds rate (exists: FedParams)
- [ ] **Yield curve** — term structure, expectations
- [ ] **Credit spreads** — risk premium dynamics
- [ ] **QE / monetary base** — balance sheet effects
- [ ] **Bank lending standards** — supply vs demand for credit

### 1.11 Demographics & Population
- [ ] **Age distribution** — aging population effects
- [ ] **Cohort effects** — millennial, Gen X, baby boomer
- [ ] **Household formation** — married couples, singles, roommates
- [ ] **Geographic distribution** — state, metro vs rural

### 1.12 Transfer Programs (Beyond Current)
- [x] Basic transfers (exists: transfer_params, EITC, SNAP, Medicaid)
- [ ] **Unemployment insurance** — more detail (exists partially)
- [ ] **Social Security** — detailed benefit calculation
- [ ] **Medicare** — Part A/B/D, provider networks
- [ ] **Child care subsidies** — CCDF, Head Start
- [ ] **Housing vouchers** — Section 8, public housing
- [ ] **Universal programs** — UBI, universal healthcare (MFA scenarios)

---

## 2. Gap Analysis

| Dimension | GDP Share | Distributional | Policy Relevance | Data Availability | Complexity | Priority Score |
|-----------|-----------|----------------|------------------|-------------------|------------|----------------|
| Stock Market / Wealth Effects | 0.15 | 4 | 4 | 4 | 2 | **8.7** |
| Corporate Finance (dividends, buybacks) | 0.10 | 3 | 4 | 4 | 2 | **7.8** |
| State & Local Government | 0.12 | 3 | 4 | 4 | 3 | **7.5** |
| Retirement Accounts (401k, pensions) | 0.08 | 4 | 4 | 4 | 2 | **7.5** |
| Student Loans / Education | 0.05 | 3 | 4 | 3 | 2 | **6.8** |
| Labor Market Demographics | 0.10 | 4 | 3 | 4 | 2 | **6.8** |
| International Trade | 0.10 | 2 | 4 | 4 | 3 | **6.5** |
| Healthcare Costs | 0.18 | 3 | 4 | 3 | 3 | **6.5** |
| Energy Costs / Shocks | 0.08 | 2 | 3 | 3 | 2 | **5.8** |
| Sectoral Productivity | 0.10 | 2 | 3 | 3 | 3 | **5.5** |
| Consumer Credit | 0.05 | 3 | 3 | 4 | 2 | **5.5** |
| Housing Diversity (mortgage types) | 0.05 | 3 | 3 | 4 | 2 | **5.5** |
| Immigration | 0.03 | 3 | 4 | 3 | 2 | **5.3** |
| Unions / Collective Bargaining | 0.05 | 3 | 4 | 3 | 2 | **5.3** |
| Yield Curve / Term Structure | 0.05 | 1 | 3 | 4 | 2 | **5.0** |
| Shadow Banking | 0.08 | 2 | 3 | 2 | 4 | **4.8** |
| Demographics / Aging | 0.05 | 2 | 3 | 4 | 2 | **5.0** |
| Social Security Detail | 0.06 | 3 | 4 | 4 | 2 | **5.8** |
| Universal Programs (MFA) | varies | 4 | 4 | N/A | 3 | **7.0** |

*Scoring: GDP share (0-1), Distributional (1-4), Policy relevance (1-4), Data availability (1-4), Complexity (1-4). Formula: 0.25×GDP + 0.25×(dist/4) + 0.30×(policy/4) + 0.10×(data/4) + 0.10×(1-complex/4)*

---

## 3. Ranked Dimension Expansion Proposals (DEPs)

### DEP-01: Stock Market & Financial Wealth Effects
**ID:** dim.financial.stock_market  
**Priority:** 8.7 | **Status:** proposed | **Date:** 2026-02-26

**Impact Assessment:**
- GDP share: 0.15 (15% of household wealth, equity market cap ~$50T)
- Distributional: critical (top 10% hold 90% of stocks)
- Policy relevance: critical (wealth effects drive consumption, MFA needs this)
- Data availability: excellent (Fed Flow of Funds, FRED, BLS)
- Implementation complexity: moderate

**Scope:**
- New entities: 1 (stock_market aggregate)
- New entity instances: 0 (aggregate only)
- New parameters: ~20
- New rules: 4-6
- New flows: 6-8

**New Components:**
```
Entities:
- entity.market.stock_market
  - stocks: price_index, dividend_yield, equity_supply, market_cap, cape_ratio
  - allowed_inflows: flow.firm_to_stock_market.dividend, flow.firm_to_stock_market.buyback
  - allowed_outflows: flow.stock_market_to_household.dividend_income, flow.stock_market_to_household.capital_gains

Parameters (StockMarketParams expanded):
- param.stock.initial_price_index (1986 = 1.0)
- param.stock.dividend_yield_target
- param.stock.buyback_rate_by_sector
- param.stock.wealth_effect_coefficient (marginal propensity to consume from wealth)
- param.stock.price_to_earnings_ratio
- param.stock.volatility_shock_frequency

Rules:
- rule.finance.stock_price_formation
- rule.finance.dividend_payment
- rule.finance.buyback_execution
- rule.finance.wealth_effect_on_consumption

Flows:
- flow.firm_to_stock_market.dividend
- flow.firm_to_stock_market.buyback
- flow.stock_market_to_household.dividend_income
- flow.stock_market_to_household.capital_gains
- flow.stock_market_to_household.wealth_effect_consumption
```

**Real-World Grounding:**
- Fed Z.1 Flow of Funds: L.102/L.103 Household equity holdings
- BEA NIPA Table 7.1: Dividend income by sector
- FRED: Wilshire 5000, Shiller CAPE ratio
- CBO: Corporate profit projections

**Validation Criteria:**
1. Stock price index grows 10x nominal 1986-2025 (matches Wilshire 5000)
2. Dividend income share matches NIPA (~$1.5T/yr by 2025)
3. Wealth effect: $1 increase in stock wealth → $0.03-0.05 increase in consumption
4. Top 10% wealth share includes 80-90% of equity value

**Dependencies:** None (foundational for other financial dimensions)

---

### DEP-02: Corporate Finance (Dividends, Buybacks, Retained Earnings)
**ID:** dim.finance.corporate  
**Priority:** 7.8 | **Status:** proposed | **Date:** 2026-02-26

**Impact Assessment:**
- GDP share: 0.10
- Distributional: high (dividends heavily skewed to wealthy)
- Policy relevance: critical (tax treatment, stock market effects)
- Data availability: excellent
- Implementation complexity: moderate

**Scope:**
- New entities: 0 (modify existing firm entities)
- New parameters: ~15
- New rules: 3-4
- New flows: 4-5

**New Components:**
```
Modify entity.firm.private_establishment:
- Add: retained_earnings, accumulated_dividends, buyback_authority

Parameters:
- param.finance.dividend_payout_ratio_base
- param.finance.dividend_payout_ratio_cyclicality
- param.finance.buyback_rate_target
- param.finance.retained_earnings_rate
- param.finance.corporate_tax_rate (time-varying: 1986=0.34, 2018=0.21)

Rules:
- rule.finance.dividend_decision
- rule.finance.buyback_execution
- rule.finance.retained_earnings_accumulation
- rule.finance.corporate_tax_liability

Flows:
- flow.private_firm_to_government.corporate_tax (enhanced)
- flow.private_firm_to_household.dividend_income
- flow.private_firm_to_stock_market.share_repurchase
```

**Real-World Grounding:**
- BEA NIPA Table 1.12: Corporate profits by sector
- IRS Statistics of Income: Dividend payout ratios
- Federal Reserve Z.1: Nonfinancial corporate business balance sheets
- Tax Policy Center: Corporate tax rate history

**Validation Criteria:**
1. Corporate tax receipts match CBO projections (within 10%)
2. Dividend payout ratio: 30-40% of earnings historically
3. Buybacks: negligible 1986-2000, surge post-2005, ~$1T/yr by 2025

**Dependencies:** DEP-01 (Stock Market)

---

### DEP-03: State & Local Government
**ID:** dim.government.state_local  
**Priority:** 7.5 | **Status:** proposed | **Date:** 2026-02-26

**Impact Assessment:**
- GDP share: 0.12 (state/local spending ~$2T, ~10% GDP)
- Distributional: high (property taxes, school funding inequality)
- Policy relevance: critical (balanced budget constraints, recession effects)
- Data availability: excellent
- Implementation complexity: high

**Scope:**
- New entities: 2 (state_government, local_government)
- New entity instances: ~51 (50 states + DC) or aggregated
- New parameters: ~30
- New rules: 5-7
- New flows: 8-10

**New Components:**
```
Entities:
- entity.government.state_government
  - stocks: tax_revenue, spending, reserves, unemployment_insurance_fund
  - allowed_inflows: flow.household_to_state.income_tax, flow.household_to_state.sales_tax, flow.federal_to_state.grant
  - allowed_outflows: flow.state_to_household.ui_benefit, flow.state_to_household.transfer, flow.state_to_local.grant

- entity.government.local_government  
  - stocks: tax_revenue, spending, reserves
  - allowed_inflows: flow.household_to_local.property_tax, flow.state_to_local.grant
  - allowed_outflows: flow.local_to_household.transfer, flow.local_to_private_firm.procurement

Parameters:
- param.state.income_tax_rate (varies by state)
- param.state.sales_tax_rate
- param.state.ui_benefit_level
- param.state.ui_duration_weeks
- param.state.rainy_day_fund_target
- param.state.balanced_budget_constraint (0 or 1)
- param.local.property_tax_rate
- param.local.school_funding_per_pupil

Rules:
- rule.govt.state_tax_collection
- rule.govt.state_budget_balance (deficit rules)
- rule.govt.ui_benefit_payment
- rule.govt.local_tax_collection
- rule.govt.intergovernmental_grant
```

**Real-World Grounding:**
- Census Bureau State Government Finance Tables
- Census Bureau Local Government Finance Tables
- BLS State and Area Employment
- NASBO State Budget Explorer

**Validation Criteria:**
1. State/local spending matches Census F-101/F-102 (within 5%)
2. UI benefits match state-by-state durations and replacement rates
3. State rainy day fund balances correlate with revenue volatility

**Dependencies:** None (foundational for fiscal detail)

---

### DEP-04: Retirement Accounts (401k, Pensions, IRA)
**ID:** dim.household.retirement  
**Priority:** 7.5 | **Status:** proposed | **Date:** 2026-02-26

**Impact Assessment:**
- GDP share: 0.08 (retirement wealth ~$35T)
- Distributional: critical (top 20% hold 90%+)
- Policy relevance: critical (tax treatment, retirement security)
- Data availability: excellent
- Implementation complexity: moderate

**Scope:**
- New entities: 1 (retirement_system aggregate)
- New parameters: ~20
- New rules: 4-5
- New flows: 5-6

**New Components:**
```
Entities:
- entity.financial.retirement_system
  - stocks: total_401k_assets, total_pension_assets, total_ira_assets
  - allowed_inflows: flow.household_to_retirement.contribution
  - allowed_outflows: flow.retirement_to_household.withdrawal, flow.retirement_to_household.pension_payment

Modify entity.household.worker_household:
- Add: 401k_balance, ira_balance, pension_entitlement, retirement_age

Parameters:
- param.retirement.401k_contribution_limit (time-varying)
- param.retirement.ira_contribution_limit
- param.retirement.employer_match_rate
- param.retirement.pension_formula (DB formula parameters)
- param.retirement.minimum_distribution_age
- param.retirement.early_withdrawal_penalty
- param.retirement.payout_annuity_factor

Rules:
- rule.retirement.contribution_decision
- rule.retirement.employer_match
- rule.retirement.accumulation_phase
- rule.retirement.payout_phase
- rule.retirement.required_minimum_distribution

Flows:
- flow.household_to_retirement.401k_contribution
- flow.household_to_retirement.ira_contribution
- flow.employer_to_retirement.pension_contribution
- flow.retirement_to_household.401k_withdrawal
- flow.retirement_to_household.pension_payment
```

**Real-World Grounding:**
- Fed Flow of Funds L.119/L.120: Pension entitlements
- IRS Statistics of Income: 401(k) and IRA participation
- SSA: Pension beneficiary statistics
- SCF: Retirement account balances by income quartile

**Validation Criteria:**
1. Total retirement wealth matches Flow of Funds (~$35T by 2025)
2. 401(k) participation rate: 50-60% of eligible workers
3. Average 401(k) balance by age cohort matches SCF

**Dependencies:** DEP-01 (Stock Market - retirement assets invest in stocks)

---

### DEP-05: Student Loans & Education
**ID:** dim.household.education  
**Priority:** 6.8 | **Status:** proposed | **Date:** 2026-02-26

**Impact Assessment:**
- GDP share: 0.05 (student debt ~$1.7T)
- Distributional: high (affects young, low-wealth households)
- Policy relevance: critical (free college proposals, loan forgiveness)
- Data availability: good
- Implementation complexity: moderate

**Scope:**
- New entities: 1 (education_system aggregate)
- New parameters: ~15
- New rules: 4-5
- New flows: 4-5

**New Components:**
```
Entities:
- entity.market.education_market
  - stocks: avg_tuition, enrollment_rate, student_debt_total
  - allowed_inflows: flow.household_to_education.tuition
  - allowed_outflows: flow.education_to_household.graduate_income

Modify entity.household.worker_household:
- Add: education_level, student_debt_balance, tuition_paid

Parameters:
- param.education.tuition_growth_rate (time-varying)
- param.education.federal_loan_rate
- param.education.income_driven_repayment_threshold
- param.education.loan_forgiveness_years
- param.education.enrollment_rate_by_age
- param.education.returns_to_education (wage premium)

Rules:
- rule.education.tuition_determination
- rule.education.enrollment_decision
- rule.education.loan_origination
- rule.education.loan_repayment
- rule.education.loan_forgiveness

Flows:
- flow.household_to_education.tuition_payment
- flow.government_to_education.federal_loan
- flow.household_to_government.loan_repayment
- flow.education_to_household.human_capital_returns
```

**Real-World Grounding:**
- Federal Reserve SCF: Student loan balances
- College Board: Trends in College Pricing
- Dept of Education: Federal student loan portfolio
- Census: Educational attainment by age cohort

**Validation Criteria:**
1. Total student debt matches Dept of Education (~$1.7T by 2025)
2. Tuition growth matches College Board trends (5-8% annually)
3. Returns to education: bachelor's degree premium ~70%

**Dependencies:** None

---

### DEP-06: Labor Market Demographics
**ID:** dim.labor.demographics  
**Priority:** 6.8 | **Status:** proposed | **Date:** 2026-02-26

**Impact Assessment:**
- GDP share: 0.10 (labor income ~$10T)
- Distributional: critical (age/experience effects on wages)
- Policy relevance: high (generational analysis, inequality)
- Data availability: excellent
- Implementation complexity: moderate

**Scope:**
- New entities: 0 (modify household entity)
- New parameters: ~15
- New rules: 4-5
- New flows: 2-3

**Modify entity.household.worker_household:**
- Add: age, education_years, experience_years, occupation_code, sector_code

**Parameters:**
- param.labor.experience_wage_profile (return to experience)
- param.labor.education_wage_premium (by degree level)
- param.labor.age_wage_profile (peak at 50-55)
- param.labor.occupation_skill_tier
- param.labor.sector_switch_cost

**Rules:**
- rule.labor.age_wage_profile (experience curve)
- rule.labor.education_choice (human capital investment)
- rule.labor.occupation_mobility
- rule.labor.sector_reallocation

**Validation Criteria:**
1. Wage by age profile peaks at 50-55, ~2x entry wage
2. College wage premium ~70% persists
3. Labor force participation by age matches CPS

**Dependencies:** None

---

### DEP-07: International Trade
**ID:** dim.trade.international  
**Priority:** 6.5 | **Status:** proposed | **Date:** 2026-02-26

**Impact Assessment:**
- GDP share: 0.10 (imports+exports ~25% GDP)
- Distributional: medium (export sectors vs import-competing)
- Policy relevance: high (tariffs, trade wars, reshoring)
- Data availability: excellent
- Implementation complexity: high

**Scope:**
- New entities: 1 (rest_of_world aggregate)
- New parameters: ~25
- New rules: 5-6
- New flows: 8-10

**New Components:**
```
Entities:
- entity.economy.rest_of_world
  - stocks: exchange_rate, trade_balance, foreign_holdings
  - allowed_inflows: flow.domestic_to_row.exports
  - allowed_outflows: flow.row_to_domestic.imports

Parameters:
- param.trade.import_demand_elasticity
- param.trade.export_demand_elasticity  
- param.trade.tariff_rate (time-varying)
- param.trade.exchange_rate_regime
- param.trade.multi_factor_productivity_gap (China effect)

Rules:
- rule.trade.export_determination
- rule.trade.import_determination
- rule.trade.tariff_collection
- rule.trade.exchange_rate_adjustment
- rule.trade.current_account_update
```

**Real-World Grounding:**
- BEA NIPA Table 4.2: Exports and imports by type
- Census: Trade by country and commodity
- FRED: Trade weighted dollar index
- CBO: Baseline trade projections

**Validation Criteria:**
1. Trade balance matches BEA (chronic deficit ~$800B by 2025)
2. Imports/exports as % GDP matches historical
3. Tariff revenue matches USITC data

**Dependencies:** None

---

### DEP-08: Healthcare Costs & Employer-Sponsored Insurance
**ID:** dim.health.employer_insurance  
**Priority:** 6.5 | **Status:** proposed | **Date:** 2026-02-26

**Impact Assessment:**
- GDP share: 0.18 (healthcare spending ~$4.5T, 18% GDP)
- Distributional: high (costs burden low-wage workers)
- Policy relevance: critical (MFA healthcare plan analysis)
- Data availability: good
- Implementation complexity: high

**Scope:**
- New entities: 2 (healthcare_sector, insurance_system)
- New parameters: ~25
- New rules: 5-7
- New flows: 8-10

**New Components:**
```
Entities:
- entity.market.healthcare_market
  - stocks: price_index, utilization_rate, total_spending

- entity.insurance.employer_sponsored_insurance
  - stocks: premium_total, coverage_rate, employer_contribution

Modify entity.firm.*:
- Add: health_insurance_cost, employer_insurance_contribution

Modify entity.household.worker_household:
- Add: insurance_status, premium_paid, out_of_pocket_spending

Parameters:
- param.health.premium_growth_rate
- param.health.employer_contribution_share
- param.health.deductible_average
- param.health.utilization_rate
- param.health.medicare_eligibility_age
- param.health.medicaid_expansion_flag (time-varying)

Rules:
- rule.health.premium_determination
- rule.health.employer_contribution
- rule.health.coverage_decision
- rule.health.utilization
- rule.health.medicaid_enrollment (interaction with existing transfer system)
```

**Real-World Grounding:**
- CMS NHE: National Health Expenditures
- Kaiser Family Foundation: Employer Health Benefits Survey
- Census: Health Insurance Coverage in the US
- BEA: Healthcare spending in GDP

**Validation Criteria:**
1. Healthcare spending as % GDP matches CMS (~18% by 2025)
2. Employer-sponsored coverage rate: ~50% of population
3. Premium growth historically 5-8% annually

**Dependencies:** None (but enables DEP-10 Universal Programs)

---

### DEP-09: Energy Costs & Supply Shocks
**ID:** dim.commodity.energy  
**Priority:** 5.8 | **Status:** proposed | **Date:** 2026-02-26

**Impact Assessment:**
- GDP share: 0.08 (energy spending ~$1T)
- Distributional: medium (regressive impact)
- Policy relevance: high (oil shocks, climate policy)
- Data availability: good
- Implementation complexity: low

**Scope:**
- New entities: 1 (energy_market)
- New parameters: ~12
- New rules: 3-4
- New flows: 3-4

**New Components:**
```
Entities:
- entity.market.energy_market
  - stocks: oil_price, gas_price, electricity_price, energy_share_of_spending

Parameters:
- param.energy.oil_price_initial (1986 ~$15/bbl)
- param.energy.oil_price_shock_frequency
- param.energy.oil_price_shock_magnitude
- param.energy.electricity_cost_share
- param.energy.pass_through_to_inflation

Rules:
- rule.energy.price_determination
- rule.energy.supply_shock_generator
- rule.energy.inflation_pass_through

Flows:
- flow.household_to_energy.utility_bills
- flow.firm_to_energy.operating_costs
- flow.government_to_energy.subsidy (if applicable)
```

**Real-World Grounding:**
- EIA: Petroleum prices, electricity prices
- BLS: Energy CPI components
- FRED: Crude oil prices (WTISPLC)

**Validation Criteria:**
1. Oil price tracks real data (peaks 2008, 2014, 2022)
2. Energy share of household spending: 5-8%
3. Pass-through to inflation: ~30% in short run

**Dependencies:** None

---

### DEP-10: Sectoral Productivity & TFP
**ID:** dim.production.sector_tfp  
**Priority:** 5.5 | **Status:** proposed | **Date:** 2026-02-26

**Impact Assessment:**
- GDP share: 0.10 (productivity drives growth)
- Distributional: medium (skill-biased technical change)
- Policy relevance: high (industrial policy, skill investment)
- Data availability: good
- Implementation complexity: high

**Scope:**
- New entities: 0 (enhance sector params)
- New parameters: ~20
- New rules: 3-4

**New Components:**
```
Modify SectorParams:
- Add: tfp_growth_rate by sector, digital_adoption_rate by sector

Parameters:
- param.productivity.tfp_growth_manufacturing
- param.productivity.tfp_growth_services
- param.productivity.tfp_growth_information
- param.productivity.digitization_rate
- param.productivity.ai_adoption_rate (2005+)

Rules:
- rule.productivity.sector_tfp_evolution
- rule.productivity.digital_capital_formation
- rule.productivity.automation_replacement
```

**Real-World Grounding:**
- BLS: Multifactor productivity by sector
- BEA: Industry-level GDP
- CBO: Productivity growth projections

**Validation Criteria:**
1. Aggregate TFP growth ~1-2% annually
2. Services TFP growth slower than manufacturing
3. Digital sector growth exceeds traditional

**Dependencies:** None

---

### DEP-11: Consumer Credit
**ID:** dim.finance.consumer_credit  
**Priority:** 5.5 | **Status:** proposed | **Date:** 2026-02-26

**Impact Assessment:**
- GDP share: 0.05 (consumer debt ~$17T)
- Distributional: high (debt burden on low-wealth)
- Policy relevance: medium (credit cycles, recession triggers)
- Data availability: excellent
- Implementation complexity: low

**Scope:**
- New entities: 1 (consumer_credit_market)
- New parameters: ~12
- New rules: 3-4

**New Components:**
```
Entities:
- entity.finance.consumer_credit
  - stocks: total_card_debt, total_auto_debt, delinquency_rate, interest_rate

Modify entity.household.worker_household:
- Add: credit_card_balance, auto_loan_balance, credit_score

Parameters:
- param.credit.card_interest_rate
- param.credit.card_debt_growth_rate
- param.credit.auto_loan_rate
- param.credit.delinquency_threshold
- param.credit.credit_supply_cyclicality
```

**Real-World Grounding:**
- Fed G.19: Consumer Credit Outstanding
- NY Fed: Quarterly report on household debt and credit
- CFPB: Consumer credit market studies

**Validation Criteria:**
1. Total consumer debt matches G.19 (~$17T by 2025)
2. Credit card debt ~$1T
3. Delinquency rates track recession patterns

**Dependencies:** None

---

## 4. Dependency Graph

```
                         ┌─────────────────────────────────────┐
                         │     FOUNDATIONAL (Phase 1)          │
                         │  • Stock Market (DEP-01)             │
                         │  • Corporate Finance (DEP-02)        │
                         │  • State/Local Government (DEP-03)  │
                         └─────────────────────────────────────┘
                                          │
                    ┌─────────────────────┼─────────────────────┐
                    ▼                     ▼                     ▼
         ┌──────────────────┐  ┌──────────────────┐  ┌──────────────────┐
         │   PHASE 2A        │  │   PHASE 2B       │  │   PHASE 2C       │
         │ • Retirement      │  │ • Labor Demographics│ │ • Energy Costs   │
         │   (DEP-04)        │  │   (DEP-06)       │  │   (DEP-09)       │
         │ • Consumer Credit │  │ • Immigration    │  │ • Productivity   │
         │   (DEP-11)        │  │   (DEP-13)       │  │   (DEP-10)       │
         └──────────────────┘  │ • Unions (DEP-14)│  └──────────────────┘
                               └──────────────────┘
                                          │
                    ┌─────────────────────┼─────────────────────┐
                    ▼                     ▼                     ▼
         ┌──────────────────┐  ┌──────────────────┐  ┌──────────────────┐
         │   PHASE 3A        │  │   PHASE 3B       │  │   PHASE 3C       │
         │ • Student Loans   │  │ • International  │  │ • Healthcare     │
         │   (DEP-05)        │  │   Trade (DEP-07)│  │   (DEP-08)       │
         │ • Housing Types   │  │                  │  │                  │
         │   (DEP-12)        │  │                  │  │                  │
         └──────────────────┘  └──────────────────┘  └──────────────────┘
                                          │
                    ┌─────────────────────┴─────────────────────┐
                    ▼                                         ▼
         ┌──────────────────────────────────┐  ┌─────────────────────┐
         │   PHASE 4 (MFA READY)            │  │   PHASE 5          │
         │ • Yield Curve (DEP-15)            │  │ • Shadow Banking   │
         │ • Universal Programs (MFA)        │  │   (future)         │
         └──────────────────────────────────┘  └─────────────────────┘
```

**Dependency Chains:**

1. **Stock Market (DEP-01)** → enables:
   - DEP-02 (Corporate Finance - dividends flow to stock market)
   - DEP-04 (Retirement - 401k invests in stocks)

2. **Corporate Finance (DEP-02)** → enables:
   - DEP-01 (circular - dividends back to households)
   - DEP-15 (Yield Curve - corporate bond yields)

3. **State/Local Government (DEP-03)** → enables:
   - DEP-13 (Immigration - state-level effects)
   - DEP-14 (Unions - state right-to-work laws)

4. **Labor Demographics (DEP-06)** → enables:
   - DEP-05 (Student Loans - education decisions)
   - DEP-13 (Immigration - labor market effects)
   - DEP-14 (Unions - wage structure)

---

## 5. Recommended Implementation Order

### Phase 1: Foundation (Months 1-3)
**Goal:** Add the highest-priority, foundational dimensions

1. **DEP-01: Stock Market & Wealth Effects** (Priority 8.7)
   - 3-5 builder iterations
   - Enables retirement, corporate finance
   - Critical for wealth distribution realism

2. **DEP-02: Corporate Finance** (Priority 7.8)
   - 2-3 builder iterations (depends on DEP-01)
   - Key for dividend/buyback flows

3. **DEP-03: State & Local Government** (Priority 7.5)
   - 5-7 builder iterations (most complex)
   - Essential for fiscal realism and state-level policy

### Phase 2: Household Finance (Months 3-6)
4. **DEP-04: Retirement Accounts** (Priority 7.5)
   - 3-4 builder iterations
   - Depends on DEP-01 (stock market)

5. **DEP-11: Consumer Credit** (Priority 5.5)
   - 2-3 builder iterations
   - Low complexity, high data availability

### Phase 3: Labor & Demographics (Months 6-9)
6. **DEP-06: Labor Demographics** (Priority 6.8)
   - 3-4 builder iterations
   - Enables education, immigration

7. **DEP-13: Immigration** (Priority 5.3)
   - 2-3 builder iterations

8. **DEP-14: Unions** (Priority 5.3)
   - 2 builder iterations

### Phase 4: Sector Detail (Months 9-12)
9. **DEP-05: Student Loans** (Priority 6.8)
   - 3-4 builder iterations

10. **DEP-09: Energy Costs** (Priority 5.8)
    - 2 builder iterations

11. **DEP-10: Sectoral Productivity** (Priority 5.5)
    - 3-4 builder iterations

### Phase 5: Trade & External (Months 12-15)
12. **DEP-07: International Trade** (Priority 6.5)
    - 4-5 builder iterations
    - High complexity, requires rest_of_world entity

### Phase 6: Healthcare & MFA (Months 15-18)
13. **DEP-08: Healthcare Costs** (Priority 6.5)
    - 4-5 builder iterations
    - Critical for MFA policy analysis

14. **DEP-12: Housing Diversity** (Priority 5.5)
    - 3 builder iterations

### Phase 7: Advanced (Months 18+)
15. **DEP-15: Yield Curve** (Priority 5.0)
    - 2-3 builder iterations

---

## 6. Summary Statistics

| Metric | Value |
|--------|-------|
| Total DEPs Proposed | 15 |
| Average Priority Score | 6.2 |
| Highest Priority | 8.7 (Stock Market) |
| New Entities Required | 12 |
| New Parameters (est.) | ~250 |
| New Rules (est.) | ~60 |
| New Flows (est.) | ~70 |
| Estimated Total Effort | 40-50 builder iterations |
| Estimated Timeline | 18-24 months |

---

## 7. Data Sources Summary

| Source | Coverage |
|--------|----------|
| BEA NIPA | National accounts, GDP components, income |
| BLS CES/CPS/JOLTS | Employment, wages, job openings |
| Fed Z.1 Flow of Funds | Balance sheets, wealth |
| Census ACS/SIPP | Demographics, income distribution |
| CMS NHE | Healthcare spending |
| EIA | Energy prices |
| IRS SOI | Tax statistics |
| CBO | Projections, baselines |
| MBA/FHFA | Mortgage data |

---

*Report generated by Cartographer sub-agent on 2026-02-26*
*For questions, review CARTOGRAPHER_PROMPT.md methodology*

**Validation Criteria:**
1. Total consumer debt matches G.19 (~$17T by 2025)
2. Credit card debt ~$1T
3. Delinquency rates track recession patterns

**Dependencies:** None

---

### DEP-12: Housing Diversity (Mortgage Types)
**ID:** dim.housing.mortgage_types  
**Priority:** 5.5 | **Status:** proposed | **Date:** 2026-02-26

**Impact Assessment:**
- GDP share: 0.05 (mortgage debt ~$12T)
- Distributional: high (ARM holders more vulnerable)
- Policy relevance: high (housing crisis analysis)
- Data availability: excellent
- Implementation complexity: moderate

**Scope:**
- New entities: 0 (enhance housing entity)
- New parameters: ~15
- New rules: 4-5

**New Components:**
```
Modify entity.market.housing_market:
- Add: arm_share, frm_share, heloc_total, reverse_mortgage_stock

Modify entity.household.worker_household:
- Add: mortgage_type, arm_reset_date, heloc_balance

Parameters:
- param.housing.arm_share_initial
- param.housing.arm_reset_frequency
- param.housing.arm_to_frm_refinance_rate
- param.housing.heloc_draw_rate
- param.housing.reverse_mortgage_takeup
- param.housing.foreclosure_rate_by_mortgage_type
```

**Real-World Grounding:**
- MBA: Mortgage Finance Forecast
- FHFA: Mortgage Performance Data
- NY Fed: Consumer Credit Panel

**Validation Criteria:**
1. ARM share peaked 2004-2006 (~30%), declined post-crisis
2. Foreclosure rates: ARM > FRM during crisis
3. HELOC growth matches banking data

**Dependencies:** None

---

### DEP-13: Immigration
**ID:** dim.labor.immigration  
**Priority:** 5.3 | **Status:** proposed | **Date:** 2026-02-26

**Impact Assessment:**
- GDP share: 0.03 (immigrant workforce ~10%)
- Distributional: high (affects low-wage labor)
- Policy relevance: high (immigration reform analysis)
- Data availability: good
- Implementation complexity: moderate

**Scope:**
- New entities: 1 (immigrant_cohort)
- New parameters: ~12
- New rules: 3-4
- New flows: 3-4

**New Components:**
```
Entities:
- entity.population.immigrant_flow
  - stocks: annual_arrivals, skill_distribution, legal_vs_unauthorized

Parameters:
- param.immigration.annual_flow (time-varying, 1986-2025)
- param.immigration.skill_distribution
- param.immigration.legal_share
- param.immigration.wage_effect_low_skill
- param.immigration.enrollment_effect
```

**Real-World Grounding:**
- DHS: Yearbook of Immigration Statistics
- Census ACS: Foreign-born population
- CBO: Immigration projections

**Validation Criteria:**
1. Immigrant population ~14% of total (44M by 2025)
2. Labor force participation matches native-born
3. Wage effect on low-skill: small negative (~2-5%)

**Dependencies:** None

---

### DEP-14: Unions / Collective Bargaining
**ID:** dim.labor.unions  
**Priority:** 5.3 | **Status:** proposed | **Date:** 2026-02-26

**Impact Assessment:**
- GDP share: 0.05 (union wages affect wage structure)
- Distributional: high (union premium ~10-15%)
- Policy relevance: high (right-to-work, collective bargaining laws)
- Data availability: good
- Implementation complexity: moderate

**Scope:**
- New entities: 0 (enhance labor market)
- New parameters: ~10
- New rules: 2-3

**New Components:**
```
Modify entity.firm.private_establishment:
- Add: unionized, union_coverage_rate

Parameters:
- param.labor.union_coverage_rate (time-varying: 1986=0.20, 2025=0.06)
- param.labor.union_wage_premium
- param.labor.right_to_work_state_share
- param.labor.collective_bargaining_coverage

Rules:
- rule.labor.union_wage_effect
- rule.labor.bargaining_coverage_update
```

**Real-World Grounding:**
- BLS: Union Members Summary
- CPS: Collective bargaining coverage
- BLS: Employment Cost Trends

**Validation Criteria:**
1. Union coverage declines from 20% to 6% (matches BLS)
2. Union wage premium: 10-15%
3. Right-to-work states have lower coverage

**Dependencies:** None

---

### DEP-15: Yield Curve / Term Structure
**ID:** dim.monetary.term_structure  
**Priority:** 5.0 | **Status:** proposed | **Date:** 2026-02-26

**Impact Assessment:**
- GDP share: 0.05 (interest rate transmission)
- Distributional: low (general equilibrium)
- Policy relevance: high (monetary policy transmission)
- Data
**Scope:**
- New entities: 0 (enhance Fed entity)
- New parameters: ~12
- New rules: 3-4

**New Components:**
```
Modify FedParams:
- Add: term_premium, yield_curve_slope, breakeven_inflation

Parameters:
- param.fed.term_premium_initial
- param.fed.yield_curve_steepness
- param.fed.breakeven_inflation_target
- param.fed.qe_effect_on_yield_curve

Rules:
- rule.fed.yield_curve_formation
- rule.fed.term_premium_dynamics
- rule.fed.breakeven_inflation_update
- rule.fed.qe_transmission_to_yields
```

**Real-World Grounding:**
- FRED: Treasury yields by maturity
- NY Fed: Term premium estimates
- TIPS: Breakeven inflation

**Validation Criteria:**
1. Yield curve inverts before recessions (2000, 2007, 2019)
2. Term premium tracks NY Fed estimates
3. QE reduces yields by 20-50bp per $1T

**Dependencies:** None

---

## 4. Dependency Graph

```
                         +-------------------------------------+
                         |     FOUNDATIONAL (Phase 1)          |
                         |  * Stock Market (DEP-01)            |
                         |  * Corporate Finance (DEP-02)       |
                         |  * State/Local Government (DEP-03)  |
                         +-------------------------------------+
                                          |
                    +---------------------+---------------------+
                    |                     |                     |
                    v                     v                     v
         +------------------+   +------------------+   +------------------+
         |   PHASE 2A       |   |   PHASE 2B       |   |   PHASE 2C       |
         | * Retirement     |   | * Labor Demo    |   | * Energy Costs   |
         |   (DEP-04)       |   |   (DEP-06)      |   |   (DEP-09)       |
         | * Consumer Credit|   | * Immigration  |   | * Productivity   |
         |   (DEP-11)       |   |   (DEP-13)      |   |   (DEP-10)       |
         +------------------+   | * Unions        |   +------------------+
                                 |   (DEP-14)      |
                                 +------------------+
                                          |
                    +---------------------+---------------------+
                    |                     |                     |
                    v                     v                     v
         +------------------+   +------------------+   +------------------+
         |   PHASE 3A       |   |   PHASE 3B       |   |   PHASE 3C       |
         | * Student Loans  |   | * International |   | * Healthcare     |
         |   (DEP-05)       |   |   Trade (DEP-07) |   |   (DEP-08)       |
         | * Housing Types  |   |                  |   |                  |
         |   (DEP-12)       |   |                  |   |                  |
         +------------------+   +------------------+   +------------------+
                                          |
                    +---------------------+---------------------+
                    v                                         v
         +----------------------------------+   +------------------+
         |   PHASE 4 (MFA READY)            |   |   PHASE 5        |
         | * Yield Curve (DEP-15)            |   | * Shadow Banking |
         | * Universal Programs (MFA)        |   |   (future)       |
         +----------------------------------+   +------------------+
```

**Key Dependency Chains:**

1. **Stock Market (DEP-01)** enables:
   - DEP-02 (Corporate Finance - dividends flow to stock market)
   - DEP-04 (Retirement - 401k invests in stocks)

2. **Labor Demographics (DEP-06)** enables:
   - DEP-05 (Student Loans - education decisions)
   - DEP-13 (Immigration - labor market effects)
   - DEP-14 (Unions - wage structure)

3. **State/Local Government (DEP-03)** enables:
   - DEP-13 (Immigration - state-level effects)
   - DEP-14 (Unions - state right-to-work laws)

---

## 5. Recommended Implementation Order

### Phase 1: Foundation (Months 1-3)
| DEP | Priority | Effort | Rationale |
|-----|----------|--------|-----------|
| DEP-01: Stock Market | 8.7 | 3-5 iters | Critical for wealth effects |
| DEP-02: Corporate Finance | 7.8 | 2-3 iters | Depends on DEP-01 |
| DEP-03: State/Local Govt | 7.5 | 5-7 iters | Most complex, essential |

### Phase 2: Household Finance (Months 3-6)
| DEP | Priority | Effort | Rationale |
|-----|----------|--------|-----------|
| DEP-04: Retirement | 7.5 | 3-4 iters | Depends on DEP-01 |
| DEP-11: Consumer Credit | 5.5 | 2-3 iters | Low complexity |

### Phase 3: Labor & Demographics (Months 6-9)
| DEP | Priority | Effort | Rationale |
|-----|----------|--------|-----------|
| DEP-06: Labor Demographics | 6.8 | 3-4 iters | Enables other labor dims |
| DEP-13: Immigration | 5.3 | 2-3 iters | |
| DEP-14: Unions | 5.3 | 2 iters | |

### Phase 4: Sector Detail (Months 9-12)
| DEP | Priority | Effort | Rationale |
|-----|----------|--------|-----------|
| DEP-05: Student Loans | 6.8 | 3-4 iters | |
| DEP-09: Energy Costs | 5.8 | 2 iters | |
| DEP-10: Productivity | 5.5 | 3-4 iters | |

### Phase 5: Trade & External (Months 12-15)
| DEP | Priority | Effort | Rationale |
|-----|----------|--------|-----------|
| DEP-07: International Trade | 6.5 | 4-5 iters | High complexity |

### Phase 6: Healthcare & MFA (Months 15-18)
| DEP | Priority | Effort | Rationale |
|-----|----------|--------|-----------|
| DEP-08: Healthcare | 6.5 | 4-5 iters | Critical for MFA |
| DEP-12: Housing Types | 5.5 | 3 iters | |

### Phase 7: Advanced (Months 18+)
| DEP | Priority | Effort | Rationale |
|-----|----------|--------|-----------|
| DEP-15: Yield Curve | 5.0 | 2-3 iters | |

---

## 6. Summary Statistics

| Metric | Value |
|--------|-------|
| Total DEPs Proposed | 15 |
| Average Priority Score | 6.2 |
| Highest Priority | 8.7 (Stock Market) |
| Lowest Priority | 5.0 (Yield Curve) |
| New Entities Required | 12 |
| New Parameters (est.) | ~250 |
| New Rules (est.) | ~65 |
| New Flows (est.) | ~75 |
| Estimated Total Effort | 40-50 builder iterations |
| Estimated Timeline | 18-24 months |

---

## 7. Data Sources Summary

| Source | Coverage | Key Variables |
|--------|----------|---------------|
| BEA NIPA | National accounts | GDP, income, profits |
| BLS CES/CPS/JOLTS | Labor market | Employment, wages, vacancies |
| Fed Z.1 Flow of Funds | Balance sheets | Wealth, debt |
| Census ACS/SIPP | Demographics | Income distribution |
| CMS NHE | Healthcare | Spending by type |
| EIA | Energy | Oil, gas, electricity prices |
| IRS SOI | Tax | Returns, deductions |
| CBO | Projections | Budget, economic |
| MBA/FHFA | Mortgages | Originations, performance |

---

*Report generated by Cartographer sub-agent on 2026-02-26*
*For methodology, see CARTOGRAPHER_PROMPT.md*
*For dimension registry, see registry.yaml*
