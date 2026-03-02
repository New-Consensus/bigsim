# BigSim Entity Specification — Expansion v2

**Date:** 2026-03-01
**Status:** DRAFT — awaiting Zack's review
**Scope:** Expanded specs for Landlord/REIT, Retirement/Pension, Education, and Gig Economy
**Context:** These four systems were identified as critical for modeling the AI transition cascade

---

## Priority Revision

| Entity | Old Priority | New Priority | Rationale |
|--------|-------------|-------------|-----------|
| Landlord/REIT | P2 ("nice") | **P1** | Rent cascade is central to AI job loss → housing crisis pipeline |
| RetirementFund | P1 ("should") | **P1** (expanded) | $44T in assets; wealth effect amplifier; DB→DC shift changes crash dynamics |
| University/Education | P3 ("optional") | **P1** | Degree friction + student debt constrains displaced workers |
| Gig Economy | P3 ("optional") | **P2** | Shock absorber — softens but doesn't prevent demand spiral |

---

## 1. Landlord/REIT (UPGRADED from P2 to P1)

### Why This Matters for AI Scenarios

When AI displaces workers:
1. Unemployed tenants can't pay rent → arrears accumulate → evictions spike
2. Landlords face cash flow collapse → small landlords default on mortgages → bank/MBS losses
3. Rents are **asymmetrically sticky** — go up with the market, resist coming down
4. Institutional landlords hold units vacant rather than lower rents (protects portfolio valuation)
5. Post-2008 wave of owner-occupied → rental conversion means more households are renters, amplifying the cascade

### Real-World Calibration Data

**Rental market structure (2017 AHS, latest detailed breakdown):**
- Total rental units: ~44 million
- Small landlords (1-4 units): **51%** of rental stock
- Mid-size operators (5-49 units): **26%**
- Institutional (50+ units, including REITs): **23%**
- Together, sub-50-unit owners control **77%** of rental housing

**Institutional single-family rental (SFR):**
- Institutions own ~0.5% of all US single-family homes (small nationally, but concentrated in Sun Belt metros)
- Invitation Homes (~80K homes), American Homes 4 Rent (~60K homes) are largest
- Growth was post-2008: Blackstone/others bought foreclosed homes at scale
- Local concentration matters more than national share — in some metros, institutional buyers are 5-10% of purchases

**Mortgage securitization:**
- 68% of outstanding mortgages funded via Agency MBS (Fannie/Freddie/Ginnie) as of 2023
- Up from 46% in 1990 — steady increase
- Banks originate but don't hold most mortgages
- MBS holders: pension funds, insurance companies, Fed (during QE), foreign central banks
- Private-label (non-agency) MBS is minimal post-2008 (~$7.7B vs trillions in agency)

### Entity Specification

#### 1.1 Landlord (NEW — separate entity, not just a Household flag)

| Field | Rust Type | State/Config | Default | Notes |
|-------|-----------|--------------|---------|-------|
| `id` | `u64` | config | auto | Unique ID |
| `landlord_type` | `LandlordType` | config | — | `SmallIndividual` / `MidSize` / `Institutional` / `REIT` |
| `household_id` | `Option<u64>` | config | — | Link to owner's household (SmallIndividual/MidSize only; None for REIT) |
| `n_properties` | `u32` | state | 1-4 | Number of rental units owned |
| `total_property_value` | `f64` | state | — | Portfolio market value |
| `total_mortgage_debt` | `f64` | state | — | Mortgage debt on rental properties |
| `mortgage_payment` | `f64` | state | — | Monthly P&I on rental mortgages |
| `total_rent_income` | `f64` | state | 0 | Gross monthly rent collected |
| `vacancy_rate` | `f32` | state | 0.07 | Fraction of units vacant |
| `vacancy_tolerance_months` | `u8` | config | varies | Months willing to hold vacant before lowering rent (SmallIndividual: 3-6, REIT: 6-12) |
| `rent_downward_stickiness` | `f32` | config | varies | Max % rent reduction per adjustment (SmallIndividual: 5%, REIT: 2-3%) |
| `operating_costs` | `f64` | state | — | Maintenance, insurance, property mgmt fees |
| `net_operating_income` | `f64` | state | — | Rent income - operating costs - mortgage |
| `months_negative_noi` | `u8` | state | 0 | Consecutive months of negative cash flow |
| `is_distressed` | `bool` | state | false | Can't cover mortgage from rental income |
| `tenant_household_ids` | `Vec<u64>` | state | — | Links to renting households |
| `evictions_this_month` | `u16` | state | 0 | Evictions filed |
| `arrears_owed` | `f64` | state | 0 | Total back-rent owed by all tenants |

```rust
enum LandlordType {
    SmallIndividual,  // 1-4 units, often a household with a rental property or two
    MidSize,          // 5-49 units, LLC operators
    Institutional,    // 50-999 units, property management companies
    REIT,             // 1000+ units, publicly traded or private equity
}
```

#### 1.2 MBS Pool (NEW — abstraction of mortgage-backed securities market)

Rather than modeling individual securities, one aggregate entity captures the securitization pipeline:

| Field | Rust Type | State/Config | Default | Notes |
|-------|-----------|--------------|---------|-------|
| `total_outstanding` | `f64` | state | — | Total MBS outstanding (agency + private-label) |
| `agency_share` | `f32` | state | 0.46 | Fraction that is agency MBS (starts 46% in 1986, rises to ~68% by 2023) |
| `monthly_principal_payments` | `f64` | state | — | Cash flow from mortgage payments |
| `monthly_prepayments` | `f64` | state | — | Refinancing prepayments |
| `monthly_defaults` | `f64` | state | — | Mortgage defaults absorbed |
| `default_rate` | `f32` | state | 0.002 | Monthly default rate on underlying mortgages |
| `fed_holdings` | `f64` | state | 0 | MBS held by Federal Reserve (QE) |
| `pension_fund_holdings` | `f64` | state | — | Held by retirement funds |
| `foreign_holdings` | `f64` | state | — | Held by foreign investors |
| `bank_retained` | `f64` | state | — | Held by originating banks (smaller share) |
| `spread_over_treasury` | `f32` | state | 0.015 | Risk premium / yield spread |

**Key flows:**
- Banks originate mortgages → sell to MBS pool (retain servicing fee ~0.25%)
- Household mortgage payments → flow through MBS pool → distributed to holders
- Defaults → losses distributed to holders (agency MBS: government absorbs most via Fannie/Freddie guarantee)
- During QE: Fed buys MBS → `fed_holdings` increases → lowers mortgage rates
- During crisis: default rate spikes → MBS value drops → pension fund losses → wealth effect

#### 1.3 Behavioral Rules — Landlord

**Rent setting:**
```
if vacancy_rate > market_avg + 0.05:
    months_high_vacancy += 1
    if months_high_vacancy > vacancy_tolerance_months:
        rent = rent * (1 - rent_downward_stickiness)
        months_high_vacancy = 0
elif vacancy_rate < market_avg:
    rent = rent * (1 + market_rent_growth_rate)
```

**Eviction logic (already exists in Julia — port it):**
```
if tenant.months_rent_delinquent >= 3:
    evict(tenant)
    tenant.credit_score -= 100
    tenant.eviction_credit_lockout = 84  // 7 years
```

**Distress cascade:**
```
if net_operating_income < 0 for 6 consecutive months:
    if SmallIndividual:
        // Try to sell property (may become foreclosure if can't)
        list_for_sale()
    if REIT:
        // Cut dividends, try to refinance
        cut_dividends()
        if months_negative_noi > 12:
            forced_sale_or_bankruptcy()
```

**Post-crisis institutional buying:**
```
when foreclosure_rate > threshold:
    institutional_buyers acquire foreclosed properties
    owner_occupied → rental conversion
    homeownership_rate decreases
```

### Initialization (1986)

| Parameter | Value | Source |
|-----------|-------|--------|
| Rental units | ~31M (1986) | Census |
| Homeownership rate | 63.8% | Census |
| Small landlord share | ~55% | AHS (higher in 1986 than today) |
| Institutional share | ~15% | AHS (lower in 1986 — grew significantly) |
| Avg landlord mortgage rate | 10.5% | FRED 30-yr fixed |
| Securitization rate | 46% | Agency MBS share 1990 (proxy for 1986) |

---

## 2. RetirementFund (EXPANDED — DB, DC/401k, IRA)

### Why This Matters for AI Scenarios

- **$44 trillion** in US retirement assets (2024) — 1.6x GDP
- 401(k)/IRA holders are directly exposed to stock market swings → wealth effect amplifier
- DB pension funds are massive equity buyers → provide structural bid support for stocks
- During bubbles: retirement account balances balloon → spending increases → more bubble
- During crashes: 401(k) balances evaporate → retirement delayed → older workers clog labor market → younger displaced workers can't find jobs
- The DB → DC shift (1986-present) means more individuals bear market risk personally

### Real-World Calibration Data

**Retirement asset breakdown (Q4 2024):**
| Category | Assets | Notes |
|----------|--------|-------|
| IRAs | $17.0T | 38% in mutual funds |
| 401(k) plans | $8.9T | 60% in mutual funds, mostly equity |
| Other DC plans (403b, TSP, 457) | $3.5T | Government + nonprofit employees |
| Government DB plans | $8.9T | Federal + state + local |
| Private-sector DB plans | $3.3T | Legacy corporate pensions |
| Annuity reserves | $2.5T | Insurance products |
| **Total** | **$44.1T** | 34% of US household financial assets |

**DB pension participation (private sector):**
| Year | Private workers with DB | Private workers with DC |
|------|------------------------|------------------------|
| ~1986 | ~38% | ~20% |
| 2000 | ~20% | ~40% |
| 2010 | ~15% | ~43% |
| 2024 | ~9% | ~49% |

**Government workers:** ~80-90% still have DB pensions (federal, state, local). This hasn't changed much.

**Asset allocation (typical):**
- DB pension funds: ~60% equities, ~25% bonds, ~15% alternatives
- 401(k) target-date funds: varies by age (young: ~90% equity, near-retirement: ~40% equity)
- This means DB funds are massive structural equity buyers

### Entity Specification

#### 2.1 RetirementFund (REWORKED — replaces PensionFund)

| Field | Rust Type | State/Config | Default | Notes |
|-------|-----------|--------------|---------|-------|
| `id` | `u8` | config | 1-10 | Fund ID |
| `fund_type` | `RetirementFundType` | config | — | See enum below |
| `name` | `String` | config | — | e.g., "Public DB Pool", "401k Equity Fund" |
| `total_assets` | `f64` | state | — | AUM |
| `equity_allocation` | `f32` | state | varies | Fraction in stocks (0.0-1.0) |
| `bond_allocation` | `f32` | state | varies | Fraction in bonds |
| `alternative_allocation` | `f32` | state | varies | Fraction in alternatives/real estate |
| `mbs_holdings` | `f64` | state | 0 | Mortgage-backed securities held |
| `n_active_participants` | `u32` | state | — | Currently contributing workers |
| `n_retirees` | `u32` | state | 0 | Currently receiving benefits |
| `monthly_contributions` | `f64` | state | 0 | Payroll inflows |
| `monthly_benefit_payments` | `f64` | state | 0 | Outflows to retirees |
| `monthly_investment_income` | `f64` | state | 0 | Dividends + interest + gains |
| `funded_ratio` | `f32` | state | varies | Assets / present value of liabilities (DB only) |
| `is_underfunded` | `bool` | state | false | funded_ratio < 0.80 (DB only) |
| `employer_contribution_rate` | `f32` | config | varies | Employer match/contribution as % of wages |
| `employee_contribution_rate` | `f32` | config | varies | Employee contribution as % of wages |
| `benefit_formula_pct` | `f32` | config | 0.0 | DB only: % of final salary per year of service |

```rust
enum RetirementFundType {
    PublicDB,           // Government defined-benefit (federal, state, local)
    PrivateDB,          // Legacy corporate defined-benefit (declining)
    DC401k_Equity,      // 401(k) invested primarily in equities (S&P 500 proxy)
    DC401k_Balanced,    // 401(k) in target-date / balanced funds
    DC401k_Bond,        // 401(k) in fixed income / stable value
    DC403b,             // Nonprofit / education sector
    FederalTSP,         // Thrift Savings Plan
    IRA_Equity,         // Individual retirement accounts — equity heavy
    IRA_Bond,           // Individual retirement accounts — bond heavy
}
```

**Simplification for v1:** Model 5-6 aggregate fund pools rather than individual fund companies:

| Fund Pool | Starting Assets (1986) | Type | Equity % | Who Participates |
|-----------|----------------------|------|----------|------------------|
| Public DB | ~$0.8T | PublicDB | 40% | Government workers |
| Private DB | ~$1.0T | PrivateDB | 50% | Legacy corporate (declining enrollment) |
| 401k Equity | ~$0.1T | DC401k_Equity | 90% | Private sector, risk-tolerant |
| 401k Balanced | ~$0.05T | DC401k_Balanced | 60% | Private sector, moderate risk |
| 401k Bond | ~$0.02T | DC401k_Bond | 10% | Private sector, risk-averse / near retirement |
| IRA | ~$0.2T | IRA_Equity | 60% | Rollovers from job changes |

#### 2.2 Individual Fields (additions for retirement)

Add to Individual entity:

| Field | Rust Type | State/Config | Default | Notes |
|-------|-----------|--------------|---------|-------|
| `retirement_fund_id` | `Option<u8>` | state | — | Which fund pool they're in |
| `retirement_balance` | `f64` | state | 0 | DC/401k: individual account balance |
| `contribution_rate` | `f32` | state | 0.06 | % of wage contributed (DC only) |
| `vested_db_benefit` | `f64` | state | 0 | DB: monthly benefit earned so far |
| `is_retired` | `bool` | state | false | Receiving retirement benefits |
| `retirement_income` | `f64` | state | 0 | Monthly pension/401k withdrawal |

#### 2.3 Behavioral Rules — Retirement

**DB to DC transition (1986-2010):**
```
each year:
    // Private sector DB enrollment gradually closes
    private_db_new_enrollment_rate *= 0.95  // ~5% annual decline
    dc_enrollment_rate = 1 - private_db_new_enrollment_rate
    // By ~2005, virtually no new private DB enrollment
    // Existing DB participants keep their plans until retirement
```

**401(k) wealth effect:**
```
stock_market_return = stock_market.price_change / stock_market.price_index
for each individual with DC retirement:
    retirement_balance *= (1 + stock_market_return * equity_allocation)
    perceived_wealth_change = retirement_balance - prior_balance
    // Wealth effect on consumption (weaker than liquid wealth)
    consumption_boost = perceived_wealth_change * 0.02  // 2c per $1 of retirement wealth change
```

**Retirement fund as structural equity buyer:**
```
each month:
    total_contributions = sum(participant.wage * participant.contribution_rate)
    equity_purchase = total_contributions * fund.equity_allocation
    stock_market.buy_pressure += equity_purchase
    // This creates constant upward pressure on stock prices
    // During mass layoffs: contributions drop -> buy pressure drops -> stock prices fall faster
```

**DB funding crisis:**
```
if public_db.funded_ratio < 0.70:
    // State/local governments must increase contributions
    // This crowds out other government spending
    government.required_pension_contribution += shortfall_amortization
    government.discretionary_spending -= shortfall_amortization
```

**Retirement delay after crash:**
```
if individual.age >= 62 and individual.retirement_balance < needed_for_retirement:
    individual.delays_retirement = true
    // Stays in labor force, competing with younger workers
    // This is a real post-2008 phenomenon
```

### Initialization (1986)

| Parameter | Value | Source |
|-----------|-------|--------|
| Total retirement assets | ~$2.4T | ICI historical |
| Private DB participation | ~38% of private workers | BLS |
| Public DB participation | ~85% of govt workers | BLS |
| DC/401k participation | ~20% of private workers | BLS |
| 401(k) avg balance | ~$5,000 | (plans were new — 401k started 1978, took off mid-80s) |
| Public DB funded ratio | ~95% | (mostly well-funded in 1986) |
| Private DB funded ratio | ~85% | DOL |

---

## 3. University/Education (UPGRADED from P3 to P1)

### Why This Matters for AI Scenarios

- Degree requirements create **occupational friction** — displaced knowledge workers resist taking physical labor jobs
- Student debt constrains consumption for decades (like a mortgage with no house)
- Universities are major employers themselves (especially in college towns)
- The college wage premium drives the "get a degree" pipeline — but if AI eliminates knowledge work, the premium collapses
- For-profit colleges exploit displaced workers seeking retraining (GI Bill, Title IV funds)

### Real-World Calibration Data

**Enrollment (1986-present):**
| Year | Total Enrollment | Notes |
|------|-----------------|-------|
| 1986 | ~12.5M | Steady growth phase |
| 1990 | ~13.8M | |
| 2000 | ~15.3M | |
| 2010 | ~21.0M | **Peak** — recession drove enrollment up |
| 2015 | ~20.0M | Post-peak decline begins |
| 2020 | ~19.7M | COVID dip |
| 2024 | ~19.3M | Structural decline |

**Student debt (cumulative outstanding):**
| Year | Total Outstanding | Notes |
|------|------------------|-------|
| 1986 | ~$150B | Mostly federal Stafford loans |
| 2000 | ~$240B | |
| 2007 | ~$500B | Pre-crisis |
| 2010 | ~$800B | Recession enrollment boom |
| 2015 | ~$1.2T | |
| 2020 | ~$1.7T | |
| 2024 | ~$1.78T | ~91% federal, ~9% private |

**Bachelor's degree attainment (adults 25+):**
| Year | % with BA+ |
|------|-----------|
| 1986 | ~19% |
| 2000 | ~26% |
| 2010 | ~30% |
| 2020 | ~35% |
| 2024 | ~38% |

**Average tuition (annual, 4-year public, inflation-adjusted to 2024$):**
| Year | Tuition | Notes |
|------|---------|-------|
| 1986 | ~$3,800 | In 1986 dollars: ~$1,400 |
| 2000 | ~$6,500 | |
| 2010 | ~$9,400 | |
| 2024 | ~$11,300 | Tripled in real terms since 1986 |

**Occupation-education mapping (BLS, approximate):**
| Education Required | % of Jobs | Example Occupations |
|-------------------|-----------|---------------------|
| Graduate degree | ~12% | Lawyers, physicians, professors, engineers |
| Bachelor's degree | ~23% | Management, finance, IT, marketing |
| Associate's / some college | ~15% | Healthcare support, technicians, trades |
| HS diploma or less | ~50% | Construction, transportation, food service, retail, manufacturing |

### Entity Specification

#### 3.1 University (NEW — a type of Firm with org_type = University)

Rather than a completely separate entity, Universities are modeled as firms with `org_type = University` and additional education-specific fields:

| Field | Rust Type | State/Config | Default | Notes |
|-------|-----------|--------------|---------|-------|
| `institution_type` | `InstitutionType` | config | — | See enum |
| `n_students` | `u32` | state | — | Current enrollment |
| `max_enrollment` | `u32` | config | — | Capacity |
| `annual_tuition` | `f64` | state | varies | In simulation dollars |
| `tuition_growth_rate` | `f32` | config | 0.03 | Real annual tuition inflation (above CPI) |
| `graduation_rate_4yr` | `f32` | config | varies | 4-year completion rate |
| `graduation_rate_6yr` | `f32` | config | varies | 6-year completion rate |
| `avg_financial_aid` | `f64` | state | — | Average aid per student |
| `endowment` | `f64` | state | varies | Investment assets |
| `n_faculty` | `u16` | state | — | Employees (also counted as firm employees) |
| `avg_student_debt_at_graduation` | `f64` | state | — | Tracking metric |
| `cohort_default_rate` | `f32` | state | 0.05 | Student loan default rate |

```rust
enum InstitutionType {
    CommunityCollege,   // 2-year, low tuition, no dorms typically
    Public4Year,        // State universities — moderate tuition, large enrollment
    Private4Year,       // Private universities — high tuition, smaller
    ForProfit,          // Exploitative sector — grew 2000s, high default rates
    GraduateSchool,     // Professional/graduate programs (simplification)
}
```

**v1 Simplification:** Model 5 aggregate "institution pools" rather than individual universities:

| Pool | Starting Count (1986) | Avg Enrollment | Avg Tuition (1986$) |
|------|----------------------|----------------|---------------------|
| Community College | ~1,200 | 3,500 | $500/yr |
| Public 4-Year | ~600 | 8,000 | $1,400/yr |
| Private 4-Year | ~1,500 | 2,500 | $6,500/yr |
| For-Profit | ~300 | 500 | $3,000/yr |
| Graduate Programs | ~500 | 1,000 | $4,000/yr |

#### 3.2 Individual Fields (additions for education)

Add to Individual entity:

| Field | Rust Type | State/Config | Default | Notes |
|-------|-----------|--------------|---------|-------|
| `is_enrolled` | `bool` | state | false | Currently in school |
| `enrolled_institution_id` | `Option<u32>` | state | None | Which school |
| `enrollment_months` | `u8` | state | 0 | Months enrolled (24 = AA, 48 = BA, 72+ = grad) |
| `student_debt_balance` | `f64` | state | 0 | Outstanding student loans |
| `student_debt_payment` | `f64` | state | 0 | Monthly payment (after graduation + grace period) |
| `student_debt_delinquent_months` | `u8` | state | 0 | Months behind on payments |
| `degree_in_progress` | `Option<EducationLevel>` | state | None | What they're working toward |

#### 3.3 Behavioral Rules — Education

**Enrollment decision (age 18-22):**
```
enrollment_probability = f(
    household.income,           // Higher income -> higher probability
    parent.education,           // College-educated parents -> higher probability
    college_wage_premium,       // If premium is high -> more enrollment
    unemployment_rate,          // High unemployment -> counter-cyclical enrollment
    tuition_cost,               // Higher tuition -> lower probability (modulated by aid)
)
// ~65% of HS graduates enroll in some postsecondary (2024)
// ~40% in 1986
// Trend upward over time
```

**Completion:**
```
each semester (6 months):
    dropout_probability = f(
        institution_type,       // Community college: ~35% complete; 4yr public: ~60%; private: ~70%
        household.income,       // Low income -> higher dropout
        is_working_while_enrolled,
    )
    if dropout and enrollment_months >= 12:
        education = SomeCollege  // Debt but no degree
```

**Student debt accumulation:**
```
each semester:
    cost = tuition - financial_aid - family_contribution
    if cost > 0:
        student_debt_balance += cost
        // Federal loan: capped at ~$5,500-$7,500/year (undergrad), more for grad
        // Private loans for excess
```

**Post-graduation debt service:**
```
if graduated and months_since_graduation > 6:  // 6-month grace period
    student_debt_payment = standard_repayment(student_debt_balance, rate, 120_months)
    // ~10-year standard repayment
    // This reduces disposable income -> lower consumption
    // Default after 9+ months delinquent -> credit score damage -> can't get mortgage
```

**Degree friction for displaced workers:**
```
if individual.education >= BA and individual.employment_status == Unemployed:
    // Reservation wage decays slower for degree holders
    reservation_wage_decay_rate = 0.02  // vs 0.05 for non-degree
    // Won't take jobs below education-required level for longer
    if months_unemployed < 12:
        eligible_occupations = filter(occupation.requires_degree >= individual.education)
    else:
        // Eventually accept lower-level work, but at a psychological/wage penalty
        eligible_occupations = all_occupations
        // Still tend to avoid physical labor
        physical_labor_acceptance_probability = 0.3  // vs 1.0 for non-degree holders
```

**Counter-cyclical enrollment:**
```
if unemployment_rate > 0.07:
    // Laid-off workers go back to school (retraining)
    for_profit_enrollment_boost = 1.5  // For-profits aggressively recruit displaced workers
    community_college_enrollment_boost = 1.3
    // This was a huge post-2008 phenomenon
```

**Tuition growth:**
```
each year:
    tuition *= (1 + cpi_inflation + tuition_growth_rate)
    // Tuition grows faster than inflation — ~3% real growth historically
    // This is a key driver of student debt growth
```

### Initialization (1986)

| Parameter | Value | Source |
|-----------|-------|--------|
| Total enrollment | ~12.5M | NCES |
| BA attainment (25+) | ~19% | Census |
| Student debt outstanding | ~$150B | Federal Reserve |
| Average tuition (public 4yr) | $1,400/yr | NCES |
| College enrollment rate (HS grads) | ~40% | BLS |
| For-profit share | ~3% of enrollment | NCES |
| Average student debt at graduation | ~$8,000 | approximate |

---

## 4. Gig Economy (UPGRADED from P3 to P2)

### Why This Matters for AI Scenarios

The gig economy acts as a **shock absorber** during the AI transition:
- Displaced workers can immediately start earning (no job search delay)
- But at sharply reduced income (~50-70% of prior wage), no benefits, no employer retirement contributions
- This softens the demand crash (not zero income) but doesn't prevent it
- The gig economy itself may be disrupted by AI (autonomous vehicles -> no Uber drivers)
- Gig work is a "bridge" that keeps people consuming at reduced levels

### Real-World Calibration Data

**Gig economy timeline:**
| Period | Gig % of Workforce | Notes |
|--------|-------------------|-------|
| Pre-2010 | ~10-15% | Traditional freelancing, consultants, day labor |
| 2012-2015 | ~20-25% | Uber (2012), Lyft (2012), TaskRabbit pivot |
| 2016-2019 | ~30-35% | DoorDash (2013->scale), Instacart, Fiverr |
| 2020-2024 | ~36-38% | COVID accelerated; 64M Americans |

**Key characteristics:**
- Gig income averages 50-70% of equivalent W-2 employment
- No employer-provided health insurance
- No employer 401(k) match
- No employer payroll tax contribution (worker pays full self-employment tax)
- No unemployment insurance eligibility (usually)
- Rapid entry: can start within days of signing up
- Independent contractors: 300K/month (2019) -> 450K/month (2024)

### Entity Specification

#### 4.1 Implementation: Flags on Individual (not a separate entity)

The spec already has this right — gig work is an employment mode, not a separate entity type. Expand the existing Individual fields:

| Field | Rust Type | State/Config | Default | Notes |
|-------|-----------|--------------|---------|-------|
| `employment_type` | `EmploymentType` | state | W2FullTime | See enum |
| `gig_monthly_income` | `f64` | state | 0 | Monthly gig earnings |
| `gig_hours_weekly` | `f32` | state | 0 | Hours working gig jobs |
| `gig_platform_type` | `GigPlatform` | state | None | What kind of gig work |
| `has_employer_benefits` | `bool` | state | true | Health/retirement from employer |
| `months_in_gig` | `u16` | state | 0 | Duration in gig work |

```rust
enum EmploymentType {
    W2FullTime,         // Traditional full-time employment
    W2PartTime,         // Traditional part-time
    GigPrimary,         // Gig work is primary income source
    GigSupplemental,    // Gig work supplements W2 income
    SelfEmployed,       // Small business owner / traditional freelance
    Unemployed,         // Looking for work
    NILF,               // Not in labor force
}

enum GigPlatform {
    None,
    RideShare,          // Uber, Lyft — vulnerable to autonomous vehicles
    Delivery,           // DoorDash, Instacart — vulnerable to delivery robots
    TaskBased,          // TaskRabbit, Handy — physical tasks, less AI-vulnerable
    KnowledgeGig,       // Fiverr, Upwork — very AI-vulnerable
    Other,
}
```

#### 4.2 GigEconomy (system-level entity — market conditions)

| Field | Rust Type | State/Config | Default | Notes |
|-------|-----------|--------------|---------|-------|
| `platform_availability` | `f32` | state | varies | 0.0 (pre-2010) -> 1.0 (post-2020), ramps up |
| `avg_hourly_rate` | `f64` | state | — | Average gig wage |
| `demand_multiplier` | `f32` | state | 1.0 | Consumer demand for gig services |
| `n_active_gig_workers` | `u32` | state | 0 | Currently working gig |
| `saturation_factor` | `f32` | state | 1.0 | When too many workers -> lower earnings (supply/demand) |

#### 4.3 Behavioral Rules — Gig Economy

**Platform availability ramp (time-dependent):**
```
// Gig platforms didn't exist before ~2010
if year < 2010:
    platform_availability = 0.05  // Only traditional freelancing
elif year < 2012:
    platform_availability = 0.10
elif year < 2015:
    platform_availability = 0.30  // Uber/Lyft scaling
elif year < 2018:
    platform_availability = 0.60  // DoorDash, Instacart joining
elif year < 2020:
    platform_availability = 0.80
else:
    platform_availability = 1.0   // Fully available
```

**Gig entry decision (when laid off):**
```
if individual.employment_status == Unemployed:
    gig_entry_probability = f(
        platform_availability,          // Must exist
        individual.reservation_wage,    // If gig pays too little, won't do it
        months_unemployed,              // Longer unemployed -> more willing
        individual.education,           // Degree holders less willing initially
        unemployment_benefits_remaining, // If still getting UI, less urgency
    )
    // Key: entry is FAST — within 1 month, not the 3-6 month job search
    if enters_gig:
        gig_monthly_income = prior_wage * gig_wage_ratio * saturation_factor
        // gig_wage_ratio: ~0.50-0.70
        has_employer_benefits = false
        retirement_fund_contributions = 0  // No employer 401k match
```

**Gig income saturation:**
```
// When mass layoffs push many into gig work, earnings per worker drop
gig_supply = n_active_gig_workers
gig_demand = aggregate_consumption * gig_services_share
saturation_factor = min(1.0, gig_demand / (gig_supply * baseline_demand_per_worker))
// More workers chasing same demand -> lower earnings each
```

**Gig to W2 transition:**
```
if gig_worker and job_offer.wage > gig_monthly_income * 1.2:
    // Will take W2 job if pays meaningfully more
    accept_w2_job()
    gig_monthly_income = 0
```

**AI disruption of gig work itself:**
```
// Autonomous vehicles eliminate ride-share gig work
// Delivery robots eliminate delivery gig work
// AI eliminates knowledge-gig work (Fiverr/Upwork)
when ai_adoption[RideShare] > threshold:
    gig_platform[RideShare].demand_for_human_workers *= (1 - ai_adoption_rate)
    // Gig workers in affected platform get displaced AGAIN
```

### Initialization (1986)

| Parameter | Value | Source |
|-----------|-------|--------|
| Gig/freelance share of workforce | ~10% | BLS (traditional freelancing only) |
| Platform availability | 0.05 | Platforms don't exist yet |
| Self-employed (non-farm) | ~8.5M | BLS |
| Average self-employment income | ~80% of W2 equivalent | IRS |

---

## 5. Cross-Entity Interactions

### The AI Layoff Cascade (how these entities interact)

```
1. AI adoption -> mass layoffs in knowledge work
   |
2. Displaced workers:
   a. Some enter gig economy immediately (reduced income, no benefits)
   b. Some go back to school (counter-cyclical enrollment)
   c. Degree holders resist taking lower-status jobs (reservation wage friction)
   d. All stop contributing to 401(k) -> retirement fund inflows drop
   |
3. Reduced household income -> can't pay rent
   |
4. Landlords face:
   a. Rising arrears -> evictions
   b. Cash flow collapse -> small landlords default on mortgages
   c. REITs hold rents high -> vacancy rises -> eventually forced to cut
   |
5. Mortgage defaults -> MBS losses
   a. Banks: direct losses on retained mortgages
   b. Pension funds: losses on MBS holdings -> funded ratio drops
   c. Fed may intervene (buy MBS, foreclosure moratorium)
   |
6. Stock market decline (from reduced earnings + sentiment):
   a. 401(k) balances crash -> wealth effect reverses -> more consumption cuts
   b. DB pension funded ratios drop -> government budgets strained
   c. Near-retirees delay retirement -> labor market clogging
   |
7. Feedback loop:
   a. Lower consumption -> firm revenue drops -> more layoffs
   b. Gig economy saturates -> earnings per worker decline
   c. Student debt payments still due -> consumption further constrained
   d. Universities see enrollment spike but also funding stress
```

### New Flow Summary (additions to Section 2 of main spec)

| # | Flow | Source | Dest | Trigger |
|---|------|--------|------|---------|
| 26 | Rent to Landlord | Household | Landlord | Monthly |
| 27 | Landlord mortgage payment | Landlord | MBS Pool/Bank | Monthly |
| 28 | MBS cash flow distribution | MBS Pool | Pension funds/investors | Monthly |
| 29 | 401(k) contribution | Individual | RetirementFund | Monthly (employed only) |
| 30 | 401(k) withdrawal | RetirementFund | Individual | Retirement/hardship |
| 31 | DB pension benefit | RetirementFund | Individual | Monthly (retirees) |
| 32 | Retirement fund equity purchases | RetirementFund | StockMarket | Monthly |
| 33 | Tuition payment | Individual | University (Firm) | Monthly (enrolled) |
| 34 | Student loan origination | Bank/Government | Individual | Enrollment |
| 35 | Student loan repayment | Individual | Bank/Government | Monthly (post-graduation) |
| 36 | Gig platform revenue | Household (consumer) | Individual (gig worker) | Monthly |
| 37 | Self-employment tax | Individual (gig) | Government | Monthly |
| 38 | Property foreclosure -> institutional purchase | Bank | Landlord (REIT) | Crisis event |

---

## 6. Implementation Notes

### Memory Impact

| Entity | Count | Additional Memory |
|--------|-------|-------------------|
| Landlord | ~10M (small) + ~50K (institutional) | ~10M x 40B = ~400MB |
| MBS Pool | 1 | Negligible |
| RetirementFund | 6-10 pools | Negligible |
| Individual (new fields) | 130M | 130M x 16B (retirement + education) = ~2GB |
| University | ~4,000 (or 5 pools) | Negligible |
| GigEconomy | 1 (system) | Negligible |

**Total additional memory:** ~2.5GB on top of the ~8-10GB base estimate. Manageable.

### Implementation Order

1. **RetirementFund** — affects every employed individual, drives wealth effect
2. **Education (Individual fields + University)** — degree requirements affect labor market from day 1
3. **Landlord/MBS** — housing cascade is mid-simulation dynamics
4. **Gig Economy** — mainly post-2010 dynamics, can be added last

### What Can Be Deferred to v2

- Individual university modeling (use pools in v1)
- MBS tranche-level detail (one aggregate pool in v1)
- Gig platform competition dynamics
- For-profit college regulatory cycle
- Student loan forgiveness programs
- REIT stock price / dividend dynamics
