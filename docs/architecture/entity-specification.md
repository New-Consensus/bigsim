# BigSim Entity Specification

**Version:** 1.1  
**Target:** Rust rewrite of beforeit-sim  
**Scale:** 130M individuals (full US population)  
**Start:** 1986, monthly steps, 40+ simulated years

---

## DECIDED: Key Design Principles (2026-02-28)

These decisions are **locked in** per Zack:

1. **Homogeneous good** — single abstract product. Firms produce "units," households consume "units." No need to model what people buy. ✅ DECIDED

2. **Firm-level productivity, NOT individual worker productivity** — firms have different productivity levels. Workers have different *wage* levels determined by occupation, education, tenure, firm ability to pay, and labor market conditions. Two accountants at the same firm do the same work — wage differences come from negotiation/seniority, not individual productivity scores. ✅ DECIDED

3. **Preserve the SOC/NAICS calibration system** — the 23 SOC occupation types and 24 NAICS industry sectors with real BLS/BEA data are solid. Keep them and port to Rust. ✅ DECIDED

4. **Sector-weighted demand (future, not v1)** — households could allocate spending across sectors based on income level (poor spend more on necessities). Design the data model to allow it later, but not for v1. ✅ DECIDED

---

## Table of Contents

1. [Entity Catalog](#section-1-entity-catalog)
2. [Flow Map](#section-2-flow-map)
3. [Key Design Questions](#section-3-key-design-questions)

---

## Section 1: Entity Catalog

### Overview: From Julia to Rust

The current Julia implementation uses AoS (array-of-structs) layout. The Rust rewrite will use **SoA (struct-of-arrays)** for cache efficiency at 130M agent scale.

**Memory budget:** At 130M agents:
- 1 byte/agent = 130 MB
- 8 bytes/agent = 1.04 GB

---

### 1.1 Individual (NEW — split from Household)

The most significant change: **split Household into Individual + Household**. This enables individual-level granularity for labor markets, demographics, and policy analysis.

| Field | Rust Type | State/Config | Default | Source/Notes | SoA Array? |
|-------|-----------|--------------|---------|--------------|------------|
| `id` | `u64` | config | auto | Unique identifier | yes (index) |
| `age` | `u8` | state | 18-65 (dist) | Census age distribution | **yes** |
| `birth_month` | `u16` | config | random | For demographic dynamics | yes |
| `education` | `EducationLevel` | config | dist | HS/some college/BA/grad | **yes** |
| `occupation` | `Occupation` | state | random | SOC code broad category | yes |
| `employment_status` | `EmploymentStatus` | state | employed | employed/unemployed/NILF/caregiver | **yes** |
| `sector` | `Sector` | state | random | private/govt/nonprofit/etc. | yes |
| `wage` | `f64` | state | 1961.0 | Monthly wage (1986$) | **yes** |
| `reservation_wage` | `f64` | state | wage×1.05 | Minimum to accept job | yes |
| `prior_wage` | `f64` | config | wage | For UI calculations | no |
| `months_employed` | `u16` | state | 0 | Tenure at current job | yes |
| `months_unemployed` | `u16` | state | 0 | Unemployment duration | yes |
| `months_at_job` | `u16` | state | 0 | Months at current employer | yes |
| `health` | `u8` | state | good | 0-100 health score | yes |
| `is_caregiver` | `bool` | state | false | Primary caregiver status | yes |
| `caregiving_hours` | `f32` | state | 0.0 | Hours/week caregiving | yes |
| `skills` | `SkillVector` | state | random | Human capital / AI exposure | **yes** |
| `ai_exposure` | `f32` | state | 0.0 | 0-1 AI automation risk | yes |
| `individual_income` | `f64` | state | wage | Post-tax individual income | yes |
| `wealth_quintile` | `u8` | state | computed | 1-5 wealth quintile | yes |
| `credit_score` | `i16` | state | 650 | 300-850 credit score | yes |
| `eviction_credit_lockout` | `i16` | state | 0 | Months locked from buying | yes |
| `household_id` | `u64` | state | -1 | Link to containing HH | yes |
| `is_head` | `bool` | state | - | Primary earner flag | no |

**NEW vs EXISTS:** This is entirely new. The Julia Household has all fields mixed together.

**SoA Layout Considerations:**
- `skills` should be a fixed-size array `[f32; 4]` (4 skill dimensions) rather than Vec
- `age` as u8 saves 7 bytes vs u16 (130M × 7 = ~910MB savings)
- Consider `age_cohort: u4` (0-15 = 5-year cohorts) as alternative

---

### 1.2 Household (REWORKED — container for Individuals)

| Field | Rust Type | State/Config | Default | Source/Notes | SoA Array? |
|-------|-----------|--------------|---------|--------------|------------|
| `id` | `u64` | config | auto | Unique identifier | yes (index) |
| `individual_ids` | `Vec<u64>` | state | - | IDs of members | no |
| `head_id` | `u64` | state | - | Primary earner | no |
| `size` | `u8` | state | 1-4 | Number of members | **yes** |
| `income` | `f64` | state | sum(wages) | Pooled income | **yes** |
| `wealth` | `f64` | state | 38000 | Total household wealth | **yes** |
| `liquid_wealth` | `f64` | state | - | Cash + investments | yes |
| `home_value` | `f64` | state | 0 | Owner-occupied home value | **yes** |
| `mortgage_balance` | `f64` | state | 0 | Outstanding mortgage | yes |
| `mortgage_payment` | `f64` | state | 0 | Monthly P&I | yes |
| `ltv` | `f32` | state | 0.0 | Loan-to-value ratio | yes |
| `home_equity` | `f64` | state | home_value - mortgage | Owner equity | yes |
| `months_delinquent` | `u8` | state | 0 | Mortgage delinquency | yes |
| `investment_wealth` | `f64` | state | 0 | Stocks + bonds | **yes** |
| `shares_held` | `f64` | state | 0 | Stock market shares | yes |
| `cost_basis` | `f64` | state | 0 | Investment cost basis | yes |
| `unrealized_gain` | `f64` | state | 0 | Capital gains | yes |
| `rent_tier` | `RentTier` | state | standard | premium/standard/budget | yes |
| `back_rent_owed` | `f64` | state | 0 | Rental arrears | yes |
| `months_rent_delinquent` | `u8` | state | 0 | Rent delinquency | yes |
| `consumption` | `f64` | state | computed | Monthly spending | yes |
| `mpc` | `f32` | state | 0.7 | Marginal propensity to consume | yes |
| `is_homeowner` | `bool` | state | false | Homeownership status | **yes** |
| `is_landlord` | `bool` | state | computed | Owns rental property | yes |

**EXISTS in Julia:** These fields exist in `Household` but need reorganization.

**Key Changes:**
- Individual-level fields moved to Individual entity
- Household becomes a container with pooled finances
- Dynamic household formation becomes possible

---

### 1.3 Firm (ENHANCED)

| Field | Rust Type | State/Config | Default | Source/Notes | SoA Array? |
|-------|-----------|--------------|---------|--------------|------------|
| `id` | `u32` | config | auto | Unique identifier | yes |
| `name` | `String` | config | - | Firm name | no |
| `sector` | `Sector` | config | random | Industry sector | **yes** |
| `subsector` | `u8` | config | - | NAICS 2-digit | yes |
| `is_active` | `bool` | state | true | Firm status | **yes** |
| `age_months` | `u32` | state | 0 | Firm age | yes |
| `n_employees` | `i32` | state | random | Employee count | **yes** |
| `wage_offer` | `f64` | state | 1961 | Starting wage | **yes** |
| `productivity` | `f64` | state | 1.0 | TFP multiplier | **yes** |
| `revenue` | `f64` | state | 0 | Monthly revenue | **yes** |
| `costs` | `f64` | state | 0 | Monthly costs | yes |
| `profit` | `f64` | state | 0 | Monthly profit | **yes** |
| `cash` | `f64` | state | 40000 | Cash reserves | yes |
| `inventory` | `f64` | state | 2.9mo | Inventory (months) | yes |
| `capital` | `f64` | state | 50000 | Physical capital | yes |
| `debt` | `f64` | state | 0 | Total debt | **yes** |
| `debt_service_monthly` | `f64` | state | 0 | Monthly payment | yes |
| `markup` | `f32` | state | 0.28 | Price markup | yes |
| `price` | `f64` | state | 1.0 | Output price | yes |
| `target_inventory` | `f64` | state | 1.5 | Desired inventory | yes |
| `is_insolvent` | `bool` | state | false | Debt distress | yes |
| `insolvency_months` | `u8` | state | 0 | Months insolvent | yes |
| `bank_id` | `u8` | state | assigned | Primary bank | yes |
| `has_government_contract` | `bool` | state | false | Gov contractor | yes |
| `contract_revenue` | `f64` | state | 0 | Gov contract income | yes |
| `ai_adoption` | `f32` | state | 0.0 | AI automation level | yes |

**EXISTS in Julia:** 56 fields in `Firm.jl` — most carry over.

---

### 1.4 CommercialBank (EXISTS — 27 fields)

| Field | Rust Type | State/Config | Default | Source/Notes | SoA Array? |
|-------|-----------|--------------|---------|--------------|------------|
| `id` | `u8` | config | 1-14 | Bank identifier | yes |
| `name` | `String` | config | - | e.g., JPMorgan | no |
| `market_share` | `f32` | config | real data | US bank shares | yes |
| `assets` | `f64` | state | - | Total assets | **yes** |
| `mortgage_loans` | `f64` | state | - | Mortgage portfolio | **yes** |
| `firm_loans` | `f64` | state | - | Commercial loans | **yes** |
| `liabilities` | `f64` | state | - | Deposits | yes |
| `equity` | `f64` | state | - | Capital | **yes** |
| `capital_ratio` | `f32` | state | 0.10 | Equity/assets | yes |
| `is_insolvent` | `bool` | state | false | Insolvency status | yes |
| `bad_debt` | `f64` | state | 0 | Period losses | yes |
| `cumulative_bad_debt` | `f64` | state | 0 | Total losses | yes |
| `loan_loss_reserves` | `f64` | state | 1% assets | Loss provisions | yes |
| `interest_income` | `f64` | state | 0 | Period income | yes |
| `operating_costs` | `f64` | state | 0 | Period costs | yes |
| `dividends_paid` | `f64` | state | 0 | Period dividends | yes |
| `net_income` | `f64` | state | 0 | Period profit | yes |

**Rust Considerations:** 14 banks is small — standard structs fine.

---

### 1.5 FederalReserve (EXISTS — prune 60%+)

| Field | Rust Type | State/Config | Default | Notes |
|-------|-----------|--------------|---------|-------|
| `federal_funds_rate` | `f32` | state | 0.065 | Policy rate |
| `discount_rate` | `f32` | state | 0.07 | Lender of last resort |
| `total_reserves` | `f64` | state | - | Bank reserves |
| `monetary_base` | `f64` | state | - | M0 |
| `money_supply` | `f64` | state | - | M1 proxy |
| `is_in_crisis` | `bool` | state | false | Crisis mode |
| `is_doing_qe` | `bool` | state | false | Quantitative easing |
| `crisis_mode` | `CrisisMode` | state | normal | Active crisis type |
| `bailout_total` | `f64` | state | 0 | Cumulative bailouts |
| `foreclosure_moratorium` | `bool` | state | false | Moratorium active |

**EXISTS:** In `federal_reserve.jl` — **prune 60%+** fields for Rust.

---

### 1.6 Government (EXISTS — 45 fields)

| Field | Rust Type | State/Config | Default | Notes |
|-------|-----------|--------------|---------|-------|
| `spending` | `f64` | state | - | Total spending |
| `tax_revenue` | `f64` | state | - | Total tax income |
| `debt` | `f64` | state | 38.5% GDP | Government debt |
| `debt_gdp_ratio` | `f32` | state | 0.385 | Debt/GDP |
| `deficit` | `f64` | state | - | Monthly deficit |
| `income_tax_rate` | `f32` | state | 0.15 | Average rate |
| `corporate_tax_rate` | `f32` | state | 0.35 | Corp rate |
| `payroll_tax_rate` | `f32` | state | 0.153 | FICA |
| `transfer_spending` | `f64` | state | - | EITC/SNAP/UI |

---

### 1.7 StockMarket (EXISTS)

| Field | Rust Type | State/Config | Default | Notes |
|-------|-----------|--------------|---------|-------|
| `price_index` | `f64` | state | 100.0 | S&P 500 proxy |
| `pe_ratio` | `f32` | state | 17.0 | P/E ratio |
| `is_in_bubble` | `bool` | state | false | Bubble detection |
| `is_crashing` | `bool` | state | false | Crash status |
| `wealth_effect` | `f64` | state | 0.0 | Consumption impact |
| `dividend_yield` | `f32` | state | 0.02 | Cash yield |

---

### 1.8 HousingMarket (EXISTS)

| Field | Rust Type | State/Config | Default | Notes |
|-------|-----------|--------------|---------|-------|
| `price_index` | `f64` | state | 100.0 | Case-Shiller proxy |
| `price_to_income` | `f32` | state | 3.5 | P/I ratio |
| `is_in_bubble` | `bool` | state | false | Bubble detection |
| `is_crashing` | `bool` | state | false | Crash status |
| `homeownership_rate` | `f32` | state | 0.65 | Owner rate |
| `avg_ltv` | `f32` | state | 0.60 | Average LTV |
| `foreclosures_this_month` | `u32` | state | 0 | New forecls |

---

### 1.9 Landlord/REIT (NEW)

| Field | Rust Type | State/Config | Default | Notes |
|-------|-----------|--------------|---------|-------|
| `id` | `u64` | config | auto | Unique ID |
| `entity_type` | `LandlordType` | config | individual | indiv/corp/REIT |
| `n_properties` | `u32` | state | 1 | Rental count |
| `total_rent_income` | `f64` | state | 0 | Monthly rent |
| `total_property_value` | `f64` | state | - | Portfolio value |
| `total_mortgage_debt` | `f64` | state | 0 | Secured debt |
| `net_operating_income` | `f64` | state | 0 | NOI |
| `is_institutional` | `bool` | config | false | REIT/inst. investor |

---

### 1.10 PensionFund (NEW)

| Field | Rust Type | State/Config | Default | Notes |
|-------|-----------|--------------|---------|-------|
| `id` | `u8` | config | 1-5 | Fund ID |
| `name` | `String` | config | - | e.g., Vanguard |
| `fund_type` | `PensionType` | config | defined_benefit | DB/DC/401k |
| `total_assets` | `f64` | state | - | AUM |
| `n_participants` | `u32` | state | - | Members |
| `n_retirees` | `u32` | state | 0 | Benefit recipients |
| `contributions` | `f64` | state | 0 | Monthly inflow |
| `benefit_payments` | `f64` | state | 0 | Monthly outflow |
| `funded_ratio` | `f32` | state | 0.85 | Assets/liabilities |
| `equity_allocation` | `f32` | state | 0.60 | Stock/bond mix |

---

### 1.11 ForeignSector (NEW)

| Field | Rust Type | State/Config | Default | Notes |
|-------|-----------|--------------|---------|-------|
| `trade_balance` | `f64` | state | 0 | Exports - imports |
| `exports` | `f64` | state | - | Goods exports |
| `imports` | `f64` | state | - | Goods imports |
| `current_account` | `f64` | state | - | Current account |
| `exchange_rate` | `f32` | state | 1.0 | USD per unit |
| `real_exchange_rate` | `f32` | state | 1.0 | Inflation-adjusted |

---

### 1.12 LocalGovernment (NEW)

| Field | Rust Type | State/Config | Default | Notes |
|-------|-----------|--------------|---------|-------|
| `id` | `u32` | config | - | Jurisdiction ID |
| `name` | `String` | config | - | e.g., California |
| `level` | `GovtLevel` | config | state | state/county/city |
| `population` | `u32` | state | - | Residents |
| `spending` | `f64` | state | - | Expenditure |
| `property_tax_rate` | `f32` | state | 0.01 | ~1% avg |
| `property_tax_revenue` | `f64` | state | - | Property tax |
| `sales_tax_rate` | `f32` | state | 0.05 | Avg local |
| `fund_balance` | `f64` | state | - | Rainy day fund |

---

### 1.13 University/Education (NEW)

| Field | Rust Type | State/Config | Default | Notes |
|-------|-----------|--------------|---------|-------|
| `id` | `u32` | config | auto | Institution ID |
| `type` | `InstType` | config | 4yr | 2yr/4yr/grad/profit |
| `n_students` | `u32` | state | - | Enrollment |
| `tuition` | `f64` | state | 10000 | Annual tuition |
| `n_faculty` | `u16` | state | - | Tenure-track |
| `endowment` | `f64` | state | - | Assets |
| `graduation_rate` | `f32` | state | 0.60 | 6-year rate |
| `avg_student_debt` | `f64` | state | - | Borrowing |
| `default_rate` | `f32` | state | 0.05 | Cohort default |

---

### 1.14 GigWorker (Variant of Individual)

Implemented as `employment_type` flag on Individual:

| Field | Rust Type | State/Config | Default |
|-------|-----------|--------------|---------|
| `gig_income` | `f64` | state | 0 |
| `gig_hours` | `f32` | state | 0 |
| `platform` | `GigPlatform` | state | none |
| `has_benefits` | `bool` | state | false |

---

## Section 2: Flow Map

### Economic Circuit Diagram

```
        Individual <------ Wages ------ Firm
           |                              |
           | Income                      | Revenue
           | Tax                         | Costs
           v                              v
        Government <-- Corp Tax ----- Commercial Bank
           |                              |
           | <-- Transfers               | Interest
           |                              v
           |                    Household/Landlord
           +---------- Transfers -------- PensionFund
```

---

### 2.1 Labor & Income Flows

#### Flow 1: Wage Payment
| Property | Value |
|----------|-------|
| **Source** | Firm |
| **Dest** | Individual |
| **Trigger** | Monthly (employed) |
| **Amount** | wage_offer |
| **Frequency** | Monthly |

#### Flow 2: Income Tax
| Property | Value |
|----------|-------|
| **Source** | Individual |
| **Dest** | Government |
| **Trigger** | Monthly after wage |
| **Amount** | Progressive brackets |
| **Frequency** | Monthly |

#### Flow 3: Payroll Tax
| Property | Value |
|----------|-------|
| **Source** | Firm |
| **Dest** | Government |
| **Trigger** | Wage payment |
| **Amount** | wage × 0.153 |
| **Frequency** | Monthly |

#### Flow 4: Corporate Tax
| Property | Value |
|----------|-------|
| **Source** | Firm |
| **Dest** | Government |
| **Trigger** | Profit > 0 |
| **Amount** | profit × corp_rate |
| **Frequency** | Monthly |

---

### 2.2 Consumption & Investment

#### Flow 5: Consumption
| Property | Value |
|----------|-------|
| **Source** | Household |
| **Dest** | Firm |
| **Trigger** | Monthly |
| **Amount** | MPC × disposable |
| **Frequency** | Monthly |

#### Flow 6: Stock Investment
| Property | Value |
|----------|-------|
| **Source** | Household |
| **Dest** | StockMarket |
| **Trigger** | Monthly |
| **Amount** | savings × rate |
| **Frequency** | Monthly |

#### Flow 7: Dividends
| Property | Value |
|----------|-------|
| **Source** | StockMarket |
| **Dest** | Household |
| **Trigger** | Quarter end |
| **Amount** | shares × yield/4 |
| **Frequency** | Quarterly |

#### Flow 8: Capital Gains
| Property | Value |
|----------|-------|
| **Source** | StockMarket |
| **Dest** | Household |
| **Trigger** | Sale event |
| **Amount** | (price - basis) × shares |
| **Frequency** | Event |

---

### 2.3 Housing

#### Flow 9: Rent
| Property | Value |
|----------|-------|
| **Source** | Household |
| **Dest** | Landlord |
| **Trigger** | Monthly (renters) |
| **Amount** | rent × tier |
| **Frequency** | Monthly |

#### Flow 10: Mortgage
| Property | Value |
|----------|-------|
| **Source** | Household |
| **Dest** | CommercialBank |
| **Trigger** | Monthly |
| **Amount** | Fixed P&I |
| **Frequency** | Monthly |

#### Flow 11: Property Tax
| Property | Value |
|----------|-------|
| **Source** | Household/Landlord |
| **Dest** | LocalGovernment |
| **Trigger** | Monthly |
| **Amount** | value × rate/12 |
| **Frequency** | Monthly |
| **Note** | NOT IN JULIA - ADD |

#### Flow 12: New Mortgage
| Property | Value |
|----------|-------|
| **Source** | CommercialBank |
| **Dest** | Household |
| **Trigger** | Purchase approved |
| **Amount** | price - down |
| **Frequency** | Event |

---

### 2.4 Government Transfers

#### Flow 13: Unemployment Insurance
| Property | Value |
|----------|-------|
| **Source** | Government |
| **Dest** | Individual |
| **Trigger** | Unemployed |
| **Amount** | prior_wage × 0.5 |
| **Frequency** | Monthly |

#### Flow 14: EITC
| Property | Value |
|----------|-------|
| **Source** | Government |
| **Dest** | Household |
| **Trigger** | Low income |
| **Amount** | income × phase_in |
| **Frequency** | Monthly |

#### Flow 15: SNAP
| Property | Value |
|----------|-------|
| **Source** | Government |
| **Dest** | Household |
| **Trigger** | Income < 130% FPL |
| **Amount** | max - 0.3 × excess |
| **Frequency** | Monthly |

#### Flow 16: Stimulus Checks
| Property | Value |
|----------|-------|
| **Source** | Government |
| **Dest** | Household |
| **Trigger** | Discretionary |
| **Amount** | Flat - phaseout |
| **Frequency** | Event |

---

### 2.5 Banking

#### Flow 17: Deposit Interest
| Property | Value |
|----------|-------|
| **Source** | CommercialBank |
| **Dest** | Household |
| **Trigger** | Monthly |
| **Amount** | deposits × rate/12 |
| **Frequency** | Monthly |

#### Flow 18: Loan Interest
| Property | Value |
|----------|-------|
| **Source** | Firm |
| **Dest** | CommercialBank |
| **Trigger** | Monthly |
| **Amount** | balance × rate/12 |
| **Frequency** | Monthly |

#### Flow 19: Fed Funds
| Property | Value |
|----------|-------|
| **Source** | FederalReserve |
| **Dest** | CommercialBank |
| **Trigger** | Rate setting |
| **Amount** | reserves × rate/12 |
| **Frequency** | Monthly |

#### Flow 20: QE
| Property | Value |
|----------|-------|
| **Source** | FederalReserve |
| **Dest** | StockMarket/MBS |
| **Trigger** | Crisis mode |
| **Amount** | program/periods |
| **Frequency** | Monthly |

#### Flow 21: Bailouts
| Property | Value |
|----------|-------|
| **Source** | FederalReserve |
| **Dest** | CommercialBank |
| **Trigger** | Insolvency |
| **Amount** | To restore ratio |
| **Frequency** | Event |

---

### 2.6 Pension

#### Flow 22: Pension Contributions
| Property | Value |
|----------|-------|
| **Source** | Individual |
| **Dest** | PensionFund |
| **Trigger** | Payroll |
| **Amount** | wage × rate |
| **Frequency** | Monthly |
| **Note** | NOT IN JULIA - ADD |

#### Flow 23: Pension Payouts
| Property | Value |
|----------|-------|
| **Source** | PensionFund |
| **Dest** | Individual |
| **Trigger** | Retired |
| **Amount** | Benefit formula |
| **Frequency** | Monthly |
| **Note** | NOT IN JULIA - ADD |

---

### 2.7 Education

#### Flow 24: Tuition
| Property | Value |
|----------|-------|
| **Source** | Individual |
| **Dest** | University |
| **Trigger** | Enrollment |
| **Amount** | tuition / 12 |
| **Frequency** | Monthly |
| **Note** | NOT IN JULIA - ADD |

#### Flow 25: Student Loans
| Property | Value |
|----------|-------|
| **Source** | CommercialBank |
| **Dest** | Individual |
| **Trigger** | Enrollment |
| **Amount** | tuition - aid |
| **Frequency** | Semester |
| **Note** | NOT IN JULIA - ADD |

---

## Section 3: Key Design Questions

### Q1: Individual Granularity

**Question:** Continuous age (0-100) vs age cohorts (5-year bands)?

**Options:**
| Option | Pros | Cons |
|--------|------|------|
| **Continuous (u8)** | Most realistic, fine-grained dynamics | 130M × 1 byte = 130MB |
| **5-year cohorts (u4)** | 75% memory savings | Less precision |

**Recommendation:** Use **continuous u8** — 130MB is manageable, and age drives many critical dynamics (retirement, caregiving, health).

---

### Q2: Household Formation

**Question:** Static vs dynamic household composition?

| Option | Pros | Cons |
|--------|------|------|
| **Static** | Simpler, stable | Can't model marriage/divorce/death |
| **Dynamic** | Realistic life cycles | Complex, more state |

**Recommendation:** Start with **static** for v1, add dynamic in v2 if needed for specific scenarios (e.g., demographic shifts).

---

### Q3: Firm Diversity

**Question:** Behavioral subtypes vs parameter variation?

| Option | Pros | Cons |
|--------|------|------|
| **Subtypes** | Different logic per sector | More code |
| **Parameters** | Single behavior, varied inputs | May miss sector specifics |

**Recommendation:** Use **sector parameter variation** — the existing `sector` field already differentiates behavior.

---

### Q4: Number of Banks

**Question:** Individual banks (10-20) vs aggregate banking sector?

| Option | Pros | Cons |
|--------|------|------|
| **Individual** | Credit crunch dynamics, market share | More state |
| **Aggregate** | Simpler | Can't model bank failures |

**Recommendation:** Keep **14 individual banks** (exists in Julia) — critical for crisis modeling.

---

### Q5: Foreign Sector

**Question:** Closed economy vs open economy?

| Option | Pros | Cons |
|--------|------|------|
| **Closed** | Simpler, less state | Can't model trade |
| **Open** | Trade policy analysis | More complexity |

**Recommendation:** **Closed for v1** — add ForeignSector only if trade policy analysis is needed.

---

### Q6: Local Government

**Question:** Separate entity vs parameter on federal?

| Option | Pros | Cons |
|--------|------|------|
| **Separate** | Property tax, Medicaid split | More state |
| **Parameter** | Simpler | Can't model local fiscal |

**Recommendation:** **Separate entity** — property tax is critical for housing and school funding analysis.

---

### Q7: Landlords

**Question:** Separate entity vs Household flag?

| Option | Pros | Cons |
|--------|------|------|
| **Entity** | Institutional investor dynamics | More complexity |
| **Flag** | Simpler | Can't model iBuyers/REITs |

**Recommendation:** Start with **flag** (`is_landlord`), add entity if institutional landlords needed.

---

### Q8: Pension Funds

**Question:** Separate entity vs simplified?

| Option | Pros | Cons |
|--------|------|------|
| **Entity** | Demographic dynamics, stock stability | More state |
| **Simplified** | Aggregate only | Can't model retirees |

**Recommendation:** **Separate entity** — critical for demographic analysis (Boomer retirement) and stock market stability.

---

### Q9: Education

**Question:** Explicit universities vs human capital accumulation?

| Option | Pros | Cons |
|--------|------|------|
| **Entity** | Student debt, returns to education | More state |
| **Simplified** | Faster | Can't model college premium |

**Recommendation:** Start with **simplified** — add explicit entities if student debt policy analysis needed.

---

### Q10: Gig Economy

**Question:** Separate entity vs Individual flag?

| Option | Pros | Cons |
|--------|------|------|
| **Entity** | Platform dynamics | More complexity |
| **Flag** | Simpler | Less detail |

**Recommendation:** Use **flag** on Individual (`employment_type`) — gig work is a type of employment, not a separate entity.

---

## Summary: Entity Priority

| Priority | Entity | Rationale |
|----------|--------|-----------|
| **P0 (must)** | Individual | Core labor market |
| **P0 (must)** | Household | Consumption/savings |
| **P0 (must)** | Firm | Production |
| **P0 (must)** | CommercialBank | Banking crisis |
| **P0 (must)** | FederalReserve | Monetary policy |
| **P0 (must)** | Government | Fiscal policy |
| **P0 (must)** | StockMarket | Wealth effects |
| **P0 (must)** | HousingMarket | Housing dynamics |
| **P1 (should)** | Landlord/REIT | Rent cascade central to AI job loss → housing crisis (upgraded from P2) |
| **P1 (should)** | RetirementFund | $44T assets; wealth effect amplifier; DB→DC shift (expanded from PensionFund) |
| **P1 (should)** | MBSPool | Mortgage securitization; default cascade channel (NEW) |
| **P1 (should)** | University/Education | Degree friction + student debt constrains displaced workers (upgraded from P3) |
| **P1 (should)** | LocalGovernment | Property tax |
| **P2 (nice)** | GigEconomy | Shock absorber for displaced workers (upgraded from P3) |
| **P2 (nice)** | ForeignSector | Trade |

---

## Memory Budget Summary

| Entity | Count | Fields | Est. Size |
|--------|-------|--------|-----------|
| Individual | 130M | 24 | 130M × ~50B = ~6.5GB |
| Household | 35M | 24 | 35M × ~40B = ~1.4GB |
| Firm | 100K | 26 | ~100K × 200B = 20MB |
| Bank | 14 | 18 | ~3KB |
| FederalReserve | 1 | 10 | ~100B |
| Government | 1 | 9 | ~50B |
| StockMarket | 1 | 6 | ~50B |
| HousingMarket | 1 | 9 | ~50B |
| PensionFund | 5 | 12 | ~500B |
| LocalGovernment | 50K | 12 | 50K × 50B = 2.5MB |

**Total:** ~8-10GB for full population — needs careful SoA optimization.

---

## DECIDED: Demographics & Household Formation (2026-02-28)

These decisions are **locked in** per Zack:

5. **Aging** — Individuals age by 1 month each step. Computationally trivial (increment a u8). ✅ DECIDED

6. **Births & Deaths** — Actuarial mortality table by age (CDC data). Age-conditional fertility rate for women 20-40. Creates/removes Individuals from Households. ✅ DECIDED

7. **Household formation** — Probability-based transitions calibrated from Census/CDC data: ✅ DECIDED
   - **Leave home ~18-22**: probability ramp, creates new 1-person Household
   - **Marriage ~24-32**: age-conditional probability, merges two Households or adds partner. Pools income, shares housing costs
   - **Divorce**: age-conditional probability (~40-50% lifetime rate), splits Household, divides assets
   - **Children**: age-conditional fertility, adds new Individual to Household, triggers caregiving costs
   - **Death**: actuarial mortality by age, removes Individual, may dissolve Household

8. **Immigration** — Historical annual immigration numbers from DHS (legal) + estimates (total). ~800K-1.2M/year depending on era. Immigrants enter with age/education/occupation distribution from Census data. ✅ DECIDED

9. **Regional/state variation** — NOT for v1. Immigrants enter the national pool. State-level distribution is a future enhancement. ✅ DECIDED (deferred)

### New Individual Fields (Demographics)

| Field | Rust Type | State/Config | Default | Notes |
|-------|-----------|--------------|---------|-------|
| `marital_status` | `MaritalStatus` | state | single | single/married/divorced/widowed |
| `spouse_id` | `Option<u64>` | state | None | Link to partner Individual |
| `num_children` | `u8` | state | 0 | Number of dependent children |
| `immigration_year` | `Option<u16>` | config | None | Null for native-born |

### New Household Fields (Demographics)

| Field | Rust Type | State/Config | Default | Notes |
|-------|-----------|--------------|---------|-------|
| `formation_year` | `u16` | config | 1986 | When this household was created |

### Demographics Config Parameters (~10 params)

- Marriage rate curve by age (from Census ACS)
- Divorce rate by age/duration (CDC vital statistics)
- Fertility rate by age (CDC NCHS)
- Mortality table by age/sex (Social Security actuarial tables)
- Age-at-independence distribution (Census CPS)
- Immigration rate by year (DHS Yearbook of Immigration Statistics)
- Immigrant age/education/occupation distribution (Census ACS)

---

## DECIDED: Firms, Banks, Foreign Sector, Government (2026-02-28)

10. **Firm diversity via parameters, not subtypes** — One Firm struct with `org_type` enum: ✅ DECIDED
    - `ForProfit` — pays corporate tax, revenue from sales, produces output
    - `Nonprofit` — tax-exempt, grant/donation funded, employs people but may NOT produce output (think tanks, advocacy orgs)
    - `GovernmentAgency` — funded by government budget, stable employment
    - `Religious` — tax-exempt, donation funded, employs people, no economic output
    - `GovContractor` — for-profit but revenue from government contracts (Head Start, WIC providers)
    - Key parameter: `produces_output: bool` — nonprofits/religious institutions employ people and pay wages, but don't contribute to goods production
    - Industry diversity handled by existing NAICS codes

11. **Banks: 5 big + 1 community sector, no merger modeling** — ✅ DECIDED
    - 5 individually-modeled big banks (systemic risk, TBTF dynamics)
    - 1 aggregate community banking sector (thousands of small banks as one entity)
    - Relative sizes calibrated to starting year
    - No merger timeline — unnecessary historical detail
    - Future: model credit/debt exposure to AI companies for crash scenarios

12. **Foreign sector: yes, trade + capital flows** — ✅ DECIDED
    - Trade flows: exports (fraction of production sold abroad) + imports (foreign goods consumed)
    - Trade deficit calibrated to real BEA data (~2-5% of GDP by year)
    - Capital inflows: FDI, portfolio investment, Treasury purchases by foreign entities
    - Capital account surplus offsets current account deficit (why the dollar doesn't crash)
    - Homogeneous good: foreign sector consumes and contributes to same "units" as domestic
    - ~8-10 parameters, calibrated from BEA balance of payments (annual series from 1986)

13. **One Government entity, no subnational** — ✅ DECIDED
    - Single Government entity charges effective TOTAL tax rate (federal + state + local combined)
    - Pays out TOTAL benefits (federal + state + local combined: Social Security, Medicare, Medicaid, SNAP, UI, etc.)
    - Effective rates from CBO distributional analysis by income quintile
    - No state/local government entities — complexity not worth it for national-level macro
    - Future: could add state-level variation if regional analysis needed
