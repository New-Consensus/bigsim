# BigSim Regime & Event System

**Date:** 2026-03-01
**Status:** DRAFT — awaiting Zack's review
**Purpose:** Define the data model for historical events, structural changes, and policy shifts 1986-2026, how they transmit through actor decisions, and how they can be toggled on/off for counterfactual analysis

---

## Design Philosophy

### Three Categories of Events

**Category 1 — Policy/Institutional Changes (always exogenous)**
These are human decisions that can't emerge from the model. Tax law changes, trade agreements, deregulation. They happened because politicians decided. The model needs to inject them.

**Category 2 — Crises & Bubbles (hybrid — seedable + emergent)**
The interesting ones. A housing bubble CAN emerge from the model if lending standards loosen, rates drop, and speculation begins. But historically, specific catalysts mattered. The model should be able to:
- Let bubbles emerge naturally from conditions (if the mechanics are right)
- **Seed** conditions that make a bubble likely (lower lending standards, cut rates)
- **Force** a bubble/crash at a specific time for historical validation
- Toggle each approach per scenario

**Category 3 — Structural Trends (gradual parameter shifts)**
Union decline, gig economy rise, financialization, market concentration. These aren't events — they're slow-moving changes to the rules of the game. Modeled as parameter trajectories that can be accelerated, paused, or reversed.

### The Toggle System

Every event/trend has a `mode`:
```rust
enum EventMode {
    Enabled,    // Event fires at historical timing with historical parameters
    Disabled,   // Event never fires — counterfactual: "what if this didn't happen?"
    Seeded,     // Conditions are set up, but outcome emerges from model dynamics
    Modified,   // Event fires but with altered parameters (e.g., "what if bailout was bigger?")
    Emergent,   // No injection — model must produce it naturally or not at all
}
```

This is the key for counterfactual analysis. Want "What if no Greenspan put?" → set all Fed crisis interventions to `Disabled`. Want "What if Obama bailed out homeowners?" → set 2008 crisis response to `Modified` with `redirect_to: homeowners`.

---

## 1. Stock Buybacks (NEW — structural change)

### Why It Matters
Buybacks are the primary mechanism by which corporate profits flow to shareholders instead of workers. They inflate stock prices, concentrate wealth, and reduce business investment. This is arguably the single biggest structural change in corporate behavior since 1986.

### Calibration Data

| Year | S&P 500 Buybacks ($B) | Buybacks as % of Profits | Key Event |
|------|----------------------|-------------------------|-----------|
| 1982 | ~0 | — | SEC Rule 10b-18 adopted (safe harbor) |
| 1990 | ~$20B | ~15% | Early adoption phase |
| 1995 | ~$60B | ~20% | Growing |
| 2000 | ~$125B | ~30% | Dot-com era peak |
| 2005 | ~$350B | ~45% | Post-tax-cut acceleration |
| 2007 | ~$590B | ~55% | Pre-crisis peak |
| 2009 | ~$140B | — | Crisis collapse |
| 2010 | ~$275B | ~40% | Recovery begins |
| 2015 | ~$525B | ~55% | ZIRP-fueled buybacks |
| 2018 | $806B | ~65% | **Tax Cuts and Jobs Act** — record |
| 2020 | $520B | ~50% | COVID pullback |
| 2021 | $882B | ~60% | Record (post-COVID stimulus) |
| 2024 | ~$1,000B | ~60% | New normal |

### Data Model

Add to **Firm** entity:

| Field | Rust Type | State/Config | Default | Notes |
|-------|-----------|--------------|---------|-------|
| `buyback_propensity` | `f32` | state | varies | Fraction of excess cash allocated to buybacks (0.0 in 1986, ~0.60 by 2020s) |
| `buyback_spending` | `f64` | state | 0 | Monthly buyback expenditure |
| `reinvestment_rate` | `f32` | state | varies | Fraction of profit reinvested in capacity/R&D |
| `dividend_payout_ratio` | `f32` | state | varies | Fraction of profit paid as dividends |

Add to **StockMarket** entity:

| Field | Rust Type | State/Config | Default | Notes |
|-------|-----------|--------------|---------|-------|
| `total_monthly_buybacks` | `f64` | state | 0 | Aggregate buyback spending |
| `buyback_price_support` | `f64` | state | 0 | Additional bid pressure from buybacks |

### Behavioral Rules

**Firm profit allocation decision:**
```
excess_cash = profit - debt_service - required_investment
if excess_cash > 0:
    buyback_amount = excess_cash * buyback_propensity
    dividend_amount = excess_cash * dividend_payout_ratio
    reinvestment = excess_cash * reinvestment_rate
    // Note: buyback_propensity + dividend_payout_ratio + reinvestment_rate ~ 1.0
    
    stock_market.buyback_pressure += buyback_amount
    // Buybacks reduce shares outstanding → EPS increases → P/E looks better
    // This is HOW profits flow to the top 10% who own 90% of stocks
```

**Buyback propensity trajectory (structural trend):**
```
// This is a regime parameter — increases over time
// Can be disabled for counterfactual: "what if buybacks stayed illegal?"
buyback_propensity_schedule = {
    1982: 0.00,   // Illegal before Rule 10b-18
    1986: 0.05,   // Early adoption
    1995: 0.15,
    2000: 0.25,
    2005: 0.40,   // Accelerating
    2010: 0.35,   // Post-crisis dip
    2015: 0.50,
    2018: 0.60,   // Tax cut windfall → record buybacks
    2024: 0.60,   // New steady state
}
```

**Stock market impact:**
```
// Buybacks provide constant bid support
// This inflates P/E ratios beyond what fundamentals justify
stock_price_from_buybacks = total_monthly_buybacks / shares_outstanding * multiplier
// During AI transition: profitable AI firms do massive buybacks
// Stock market stays elevated even as employment collapses
// This is the "K-shaped recovery" mechanism
```

---

## 2. Market Concentration (structural trend)

### Calibration Data

| Year | Top 4 Firm Revenue Share (economy-wide) | Avg Markup | Notes |
|------|----------------------------------------|-----------|-------|
| 1986 | ~25% | ~1.18 | Baseline |
| 1995 | ~28% | ~1.22 | Walmart, consolidation beginning |
| 2000 | ~32% | ~1.28 | Tech consolidation |
| 2010 | ~35% | ~1.35 | Post-crisis "too big to fail" |
| 2020 | ~38% | ~1.42 | FAANG dominance |
| 2024 | ~40% | ~1.45 | AI concentration beginning |

### Data Model

Add to **Firm** entity:

| Field | Rust Type | State/Config | Default | Notes |
|-------|-----------|--------------|---------|-------|
| `market_share` | `f32` | state | varies | Firm's share of sector revenue |
| `pricing_power` | `f32` | state | 1.0 | Multiplier on markup (from market position) |

Add sector-level config:

| Field | Rust Type | State/Config | Default | Notes |
|-------|-----------|--------------|---------|-------|
| `concentration_index` | `f32` | state | varies | HHI proxy (0-1 normalized) |
| `barriers_to_entry` | `f32` | config | varies | Higher → harder for new firms to enter |
| `winner_take_all` | `f32` | config | varies | Network effects / scale advantage (tech: high, retail: medium, services: low) |

### Behavioral Rules

```
// As concentration increases, large firms can charge higher markups
if firm.market_share > sector.top_quartile_threshold:
    firm.pricing_power = 1.0 + (sector.concentration_index * 0.3)
    // More concentrated → higher markups → higher profits → more buybacks → richer shareholders

// Concentration makes entry harder
new_firm_entry_probability *= (1.0 - sector.barriers_to_entry * sector.concentration_index)

// AI accelerates concentration — firms that adopt AI first gain market share
if firm.ai_adoption > sector_avg.ai_adoption:
    firm.market_share *= 1.01  // Monthly advantage compounds
    // Winner-take-all in AI: first movers capture most of the market
```

---

## 3. Union Decline (structural trend)

### Calibration Data

| Year | Private Union Rate | Public Union Rate | Overall |
|------|-------------------|-------------------|---------|
| 1986 | ~15% | ~36% | ~17% |
| 1990 | ~12% | ~37% | ~16% |
| 2000 | ~9% | ~37% | ~13% |
| 2010 | ~7% | ~36% | ~12% |
| 2020 | ~6% | ~34% | ~11% |
| 2024 | ~6% | ~33% | ~10% |

### Data Model

Add to **Firm** entity:

| Field | Rust Type | State/Config | Default | Notes |
|-------|-----------|--------------|---------|-------|
| `union_density` | `f32` | state | varies | Fraction of workers unionized |
| `union_wage_premium` | `f32` | state | 0.15 | Union workers earn ~15% more than equivalent non-union |

### Behavioral Rules

```
// Union density affects wage floor, layoff friction, and benefits
if firm.union_density > 0.3:
    firm.min_wage_offer = max(firm.min_wage_offer, sector_median_wage * 1.10)
    layoff_friction = 1.5  // Harder to lay off union workers (contracts, seniority)
    has_pension = true      // Union contracts often include DB pension
    
// Union decline is a regime parameter trajectory
private_union_density_schedule = {
    1986: 0.15,
    1990: 0.12,
    2000: 0.09,
    2010: 0.07,
    2020: 0.06,
    2024: 0.06,
}

// Counterfactual: "What if unions hadn't declined?"
// Set mode = Disabled → union_density stays at 1986 levels
// Effect: higher wages, more DB pensions, harder layoffs, possibly lower corporate profits
```

---

## 4. Healthcare Costs (structural trend)

### Calibration Data

| Year | Healthcare % of GDP | Avg Employer Premium (annual) | Notes |
|------|--------------------|-----------------------------|-------|
| 1986 | ~10% | ~$2,000 | |
| 1990 | ~12% | ~$3,000 | |
| 2000 | ~13% | ~$6,000 | |
| 2010 | ~17% | ~$13,000 | ACA passed |
| 2020 | ~18% | ~$21,000 | |
| 2024 | ~18% | ~$24,000 | |

### Data Model

System-level parameter (not a separate entity):

| Field | Rust Type | State/Config | Default | Notes |
|-------|-----------|--------------|---------|-------|
| `healthcare_cost_share` | `f32` | state | 0.10 | % of household income going to healthcare |
| `employer_health_cost` | `f64` | state | varies | Per-employee annual cost to firm |

### Behavioral Rules

```
// Healthcare costs reduce disposable income
household.disposable_income -= household.income * healthcare_cost_share

// Healthcare costs increase firm labor costs (beyond wages)
firm.total_labor_cost = firm.wages + (firm.n_employees * employer_health_cost / 12)

// Gig workers / unemployed lose employer coverage
// → either uninsured (no cost but health risk) or buy individual (higher cost)
if individual.has_employer_benefits == false:
    healthcare_cost_share *= 1.5  // Individual market more expensive

// ACA (2010): Enabled individual market, employer mandate
// Counterfactual: "What if no ACA?" → uninsured rate stays at ~15% instead of dropping to ~8%
```

---

## 5. Passive Investing / Index Fund Rise (structural trend)

### Calibration Data

| Year | Passive % of US Equity Fund Assets | Notes |
|------|------------------------------------|-------|
| 1986 | ~1% | Vanguard 500 exists but tiny |
| 1995 | ~5% | |
| 2000 | ~10% | Growing steadily |
| 2010 | ~20% | Post-crisis acceleration (active funds failed to protect) |
| 2015 | ~35% | |
| 2020 | ~45% | |
| 2024 | ~50%+ | Majority of equity fund assets |

### Data Model

Add to **StockMarket** entity:

| Field | Rust Type | State/Config | Default | Notes |
|-------|-----------|--------------|---------|-------|
| `passive_share` | `f32` | state | 0.01 | Fraction of equity investment that is passive/index |
| `passive_inflow` | `f64` | state | 0 | Monthly passive fund purchases |

### Behavioral Rules

```
// Passive funds buy proportional to market cap — no judgment about valuation
// This removes a natural price correction mechanism
passive_buy = retirement_fund_contributions * passive_share
// Passive buys regardless of P/E ratio — amplifies bubbles
stock_market.passive_bid += passive_buy

// Active share can sell when valuations are high → stabilizer
// As passive_share increases, this stabilizer weakens
active_sell_pressure = active_fund_assets * valuation_concern_factor * (1 - passive_share)

// During bubble: passive keeps buying, active share too small to correct
// During crash: passive doesn't sell (long-term holders), but 401k withdrawals can force selling
```

---

## 6. The Historical Event Timeline

This is the master timeline. Each event has a `mode` toggle and behavioral transmission rules.

### Regime Data Structure

```rust
struct Regime {
    events: Vec<RegimeEvent>,
    trends: Vec<StructuralTrend>,
}

struct RegimeEvent {
    id: String,                     // "greenspan_put_1987", "china_wto_2001"
    name: String,                   // Human-readable name
    category: EventCategory,
    start_year: u16,
    start_month: u8,
    end_year: Option<u16>,          // None for instantaneous, Some for duration
    end_month: Option<u8>,
    mode: EventMode,                // Enabled/Disabled/Seeded/Modified/Emergent
    parameters: HashMap<String, f64>,  // Event-specific parameters
    modified_parameters: Option<HashMap<String, f64>>,  // For mode=Modified
    description: String,
    counterfactual_description: String,  // What it means to disable this
    transmissions: Vec<Transmission>,   // How it affects actors
}

struct StructuralTrend {
    id: String,                     // "buyback_rise", "union_decline"
    name: String,
    schedule: Vec<(u16, f64)>,      // (year, value) keyframes
    mode: EventMode,
    target_parameter: String,       // Which model parameter this drives
    interpolation: Interpolation,   // Linear, step, smooth
}

struct Transmission {
    target_entity: String,          // "firm", "household", "bank", etc.
    target_field: String,           // Which field is affected
    effect: TransmissionEffect,     // How
    magnitude: f64,                 // How much
    duration_months: Option<u16>,   // Temporary or permanent
}

enum TransmissionEffect {
    SetValue,          // Directly set a parameter
    Multiply,          // Multiply existing value
    Add,               // Add to existing value
    ShiftDistribution, // Change the distribution of a parameter across agents
    EnableBehavior,    // Turn on a behavioral rule
    DisableBehavior,   // Turn off a behavioral rule
    AdjustProbability, // Change probability of agent decisions
}

enum EventCategory {
    TaxPolicy,
    MonetaryPolicy,
    FinancialRegulation,
    TradePolicy,
    LaborPolicy,
    TechShock,
    CrisisResponse,
    HealthcarePolicy,
    HousingPolicy,
    FiscalStimulus,
}
```

### Master Event List

#### 6.1 Tax Reform Act of 1986

```yaml
id: tax_reform_1986
category: TaxPolicy
start: 1986-10
mode: Enabled
counterfactual: "What if top rates stayed at 50%?"
transmissions:
  - target: government
    field: income_tax_brackets
    effect: SetValue
    detail: "Top rate 50% → 28%, simplified brackets"
  - target: government
    field: corporate_tax_rate
    effect: SetValue
    detail: "46% → 34%"
  - target: firm
    field: after_tax_profit
    effect: Multiply
    magnitude: 1.18  # Lower corp rate → higher after-tax profits
  - target: household (high income)
    field: disposable_income
    effect: Multiply
    magnitude: 1.15  # Top earners keep more
```

#### 6.2 Greenspan Put / Fed Crisis Intervention Doctrine

```yaml
id: greenspan_put_1987
category: MonetaryPolicy
start: 1987-10  # Black Monday
mode: Enabled  # Disable for "what if no Fed put?"
description: "Fed cuts rates aggressively after market crashes, creating implicit floor"
counterfactual: "Markets correct more sharply but don't build to 2008 scale?"
transmissions:
  - target: federal_reserve
    field: crisis_response_aggressiveness
    effect: SetValue
    magnitude: 0.8  # How aggressively Fed cuts in crisis
  - target: stock_market
    field: investor_risk_tolerance
    effect: Multiply
    magnitude: 1.2  # Investors take more risk knowing Fed has their back
  - target: firm
    field: leverage_tolerance
    effect: Multiply
    magnitude: 1.15  # Firms lever up more knowing rates will be cut in downturn
  - target: household (investors)
    field: risk_appetite
    effect: AdjustProbability
    detail: "More likely to be in equities vs bonds"
```

#### 6.3 S&L Crisis (1989-1991)

```yaml
id: sl_crisis_1989
category: CrisisResponse
start: 1989-01
end: 1991-12
mode: Seeded  # Set conditions, let model produce the crisis
# Seeded conditions: deregulated S&Ls + high interest rates + real estate speculation
seed_parameters:
  bank_lending_standards: 0.3  # Very loose
  commercial_real_estate_speculation: high
  interest_rate_volatility: high
transmissions:
  - target: commercial_bank (small)
    field: bad_debt
    effect: Multiply
    magnitude: 5.0  # ~1000 banks fail
  - target: housing_market
    field: price_index
    effect: Multiply
    magnitude: 0.85  # Regional housing downturn
  - target: government
    field: spending
    effect: Add
    detail: "RTC resolution costs ~$130B"
```

#### 6.4 NAFTA (1994)

```yaml
id: nafta_1994
category: TradePolicy
start: 1994-01
mode: Enabled
counterfactual: "No NAFTA — less outsourcing but higher consumer prices"
transmissions:
  - target: foreign_sector
    field: trade_openness
    effect: Multiply
    magnitude: 1.3
  - target: firm (manufacturing)
    field: labor_demand
    effect: Multiply
    magnitude: 0.95  # Gradual manufacturing job loss
  - target: firm (manufacturing)
    field: input_costs
    effect: Multiply
    magnitude: 0.90  # Cheaper imported inputs
```

#### 6.5 Glass-Steagall Repeal (1999)

```yaml
id: glass_steagall_repeal_1999
category: FinancialRegulation
start: 1999-11
mode: Enabled
counterfactual: "Banks stay separated from investment banks. 2008 crisis smaller or doesn't happen?"
transmissions:
  - target: commercial_bank
    field: allowed_activities
    effect: EnableBehavior
    detail: "Banks can now do securities trading, MBS creation at scale"
  - target: commercial_bank
    field: max_leverage_ratio
    effect: Multiply
    magnitude: 1.5  # Can take on more risk
  - target: commercial_bank
    field: mbs_creation_rate
    effect: Multiply
    magnitude: 3.0  # Massive increase in securitization capacity
```

#### 6.6 China WTO Entry (2001)

```yaml
id: china_wto_2001
category: TradePolicy
start: 2001-12
mode: Enabled
description: "The China Shock — 2-2.4M manufacturing jobs lost 1999-2011"
counterfactual: "No China shock — manufacturing employment stays higher, middle class larger, but consumer prices higher"
transmissions:
  - target: foreign_sector
    field: imports
    effect: Multiply
    magnitude: 2.5  # Imports from China surge over 10 years
  - target: firm (manufacturing)
    field: competitive_pressure
    effect: Multiply
    magnitude: 2.0  # Domestic firms face intense import competition
  - target: firm (manufacturing)
    field: n_employees
    effect: ShiftDistribution
    detail: "Manufacturing employment declines ~30% over 10 years"
  - target: household
    field: consumption_purchasing_power
    effect: Multiply
    magnitude: 1.05  # Cheaper goods offset some wage loss
```

#### 6.7 Bush Tax Cuts (2001, 2003)

```yaml
id: bush_tax_cuts_2001_2003
category: TaxPolicy
start: 2001-06
mode: Enabled
counterfactual: "Clinton-era rates continue. Higher revenue, potentially less debt, less inequality growth"
transmissions:
  - target: government
    field: income_tax_brackets
    effect: SetValue
    detail: "Top rate 39.6% → 35%"
  - target: government
    field: capital_gains_rate
    effect: SetValue
    detail: "20% → 15% (2003)"
  - target: government
    field: dividend_tax_rate
    effect: SetValue
    detail: "Ordinary income → 15% (2003)"
  - target: household (high income)
    field: disposable_income
    effect: Multiply
    magnitude: 1.05
  - target: stock_market
    field: dividend_attractiveness
    effect: Multiply
    magnitude: 1.3  # Lower dividend tax → stocks more attractive
```

#### 6.8 SEC Leverage Rule Change (2004)

```yaml
id: sec_leverage_2004
category: FinancialRegulation
start: 2004-04
mode: Enabled
counterfactual: "Investment banks stay at 12:1 leverage. 2008 crisis far less severe"
transmissions:
  - target: commercial_bank (large)
    field: max_leverage_ratio
    effect: SetValue
    magnitude: 0.033  # 30:1 leverage (from ~12:1)
  - target: commercial_bank (large)
    field: mbs_holdings
    effect: Multiply
    magnitude: 3.0  # Banks massively increase MBS positions
```

#### 6.9 Housing Bubble (2003-2007)

```yaml
id: housing_bubble_2003_2007
category: HousingPolicy  
start: 2003-01
end: 2007-06
mode: Seeded  # Conditions set, dynamics emerge
# Multiple converging factors create the bubble:
seed_parameters:
  fed_funds_rate: 0.01  # 1% — too low for too long
  lending_standards: 0.2  # Extremely loose (subprime, NINJA loans)
  mbs_creation_rate: 5.0  # Massive securitization demand
  bank_leverage: 30:1  # Post-2004 SEC rule
  housing_speculation_enabled: true  # Households buying homes as investments
transmissions:
  - target: commercial_bank
    field: lending_standards
    effect: SetValue
    magnitude: 0.2  # Approval rate near 100%
  - target: household
    field: home_purchase_probability
    effect: Multiply
    magnitude: 2.0  # Everyone's buying
  - target: housing_market
    field: speculation_share
    effect: SetValue
    magnitude: 0.25  # 25% of purchases are speculative
  - target: landlord
    field: entry_rate
    effect: Multiply
    magnitude: 3.0  # Small landlords buying investment properties with easy mortgages
```

#### 6.10 Financial Crisis & Response (2008-2009)

```yaml
id: financial_crisis_2008
category: CrisisResponse
start: 2008-09
end: 2010-06
mode: Enabled
counterfactual: "What if different response? Bail out homeowners instead of banks?"
# In Modified mode, you can change the response:
modified_variants:
  homeowner_bailout:
    description: "Redirect TARP funds to mortgage principal reduction"
    parameters:
      bank_bailout_amount: 0  # No bank bailout
      homeowner_principal_reduction: 700_000_000_000  # $700B to homeowners
      # Effects: fewer foreclosures, maintained consumption, but banks may fail
  no_intervention:
    description: "No TARP, no QE — let it burn"
    parameters:
      bank_bailout_amount: 0
      qe_amount: 0
      # Effects: deeper crash, more bank failures, faster deleveraging?
transmissions:
  - target: commercial_bank
    field: bad_debt
    effect: Multiply
    magnitude: 20.0  # MBS losses cascade
  - target: federal_reserve
    field: is_doing_qe
    effect: SetValue
    magnitude: true
  - target: federal_reserve
    field: qe_purchases_monthly
    effect: SetValue
    magnitude: 85_000_000_000  # $85B/month
  - target: government
    field: stimulus_spending
    effect: Add
    magnitude: 787_000_000_000  # ARRA stimulus
  - target: government
    field: bank_bailout
    effect: Add
    magnitude: 700_000_000_000  # TARP
  - target: housing_market
    field: foreclosure_rate
    effect: Multiply
    magnitude: 10.0  # Foreclosures spike
  - target: landlord (institutional)
    field: acquisition_enabled
    effect: EnableBehavior
    detail: "Institutional buyers enter SFR market, buying foreclosed homes"
```

#### 6.11 ZIRP Era (2009-2015)

```yaml
id: zirp_era_2009
category: MonetaryPolicy
start: 2009-01
end: 2015-12
mode: Enabled
counterfactual: "What if Fed raised rates sooner (2011-2012)?"
transmissions:
  - target: federal_reserve
    field: federal_funds_rate
    effect: SetValue
    magnitude: 0.0025  # Near zero
  - target: stock_market
    field: investor_risk_tolerance
    effect: Multiply
    magnitude: 1.5  # TINA — "there is no alternative" to stocks
  - target: retirement_fund
    field: equity_allocation
    effect: Multiply
    magnitude: 1.1  # Pension funds forced into stocks for returns
  - target: household
    field: savings_interest_rate
    effect: SetValue
    magnitude: 0.001  # Savers get nothing
  - target: firm
    field: debt_cost
    effect: SetValue
    magnitude: very_low  # Cheap borrowing → leverage up, buybacks with borrowed money
```

#### 6.12 Gig Economy Birth (2010-2020)

```yaml
id: gig_economy_2010
category: TechShock
start: 2010-01
mode: Enabled  # Part of structural trend system
counterfactual: "What if platform gig economy never developed?"
# This is really a structural trend — see Section 4 of expansion-v2.md
# The regime event sets the platform_availability ramp
transmissions:
  - target: gig_economy
    field: platform_availability
    effect: SetValue
    schedule: {2010: 0.05, 2012: 0.10, 2015: 0.30, 2018: 0.60, 2020: 1.0}
  - target: individual (unemployed)
    field: gig_entry_option
    effect: EnableBehavior
    detail: "Rapid entry to gig work becomes available"
```

#### 6.13 Institutional SFR Buying Wave (2012-2015)

```yaml
id: institutional_sfr_2012
category: HousingPolicy
start: 2012-01
end: 2015-12
mode: Enabled
counterfactual: "What if institutional buyers were blocked from bulk SFR purchases?"
transmissions:
  - target: landlord (REIT)
    field: acquisition_rate
    effect: Multiply
    magnitude: 10.0  # Massive entry
  - target: housing_market
    field: homeownership_rate
    effect: Add
    magnitude: -0.02  # 2% decline as homes convert to rentals
  - target: housing_market
    field: rental_supply
    effect: Multiply
    magnitude: 1.05  # More rental stock, but rents don't fall (institutional pricing power)
```

#### 6.14 Tax Cuts and Jobs Act (2017)

```yaml
id: tcja_2017
category: TaxPolicy
start: 2018-01
mode: Enabled
counterfactual: "What if corporate rate stayed at 35%? $1T+ less in buybacks?"
transmissions:
  - target: government
    field: corporate_tax_rate
    effect: SetValue
    magnitude: 0.21  # 35% → 21%
  - target: firm
    field: after_tax_profit
    effect: Multiply
    magnitude: 1.22  # ~22% more after-tax profit
  - target: firm
    field: buyback_propensity
    effect: Multiply
    magnitude: 1.3  # Windfall goes to buybacks (this is what actually happened)
  - target: government
    field: revenue
    effect: Multiply
    magnitude: 0.85  # Revenue loss
  - target: government
    field: debt
    effect: Add
    detail: "~$2T additional debt over 10 years"
```

#### 6.15 COVID & Response (2020-2021)

```yaml
id: covid_2020
category: CrisisResponse
start: 2020-03
end: 2021-12
mode: Enabled
counterfactual: "What if no lockdowns? What if no stimulus? What if UBI instead of PPP?"
modified_variants:
  no_stimulus:
    parameters:
      stimulus_checks: 0
      ppp_loans: 0
      enhanced_ui: 0
  ubi_instead:
    parameters:
      stimulus_checks: 0
      ppp_loans: 0
      ubi_monthly: 2000  # $2K/month to all adults for 18 months
transmissions:
  - target: firm (services, hospitality)
    field: revenue
    effect: Multiply
    magnitude: 0.3  # 70% revenue loss for affected sectors
  - target: government
    field: transfer_spending
    effect: Add
    magnitude: 5_000_000_000_000  # ~$5T total stimulus
  - target: household
    field: stimulus_income
    effect: Add
    detail: "$1200 + $600 + $1400 per person"
  - target: federal_reserve
    field: qe_purchases_monthly
    effect: SetValue
    magnitude: 120_000_000_000  # $120B/month MBS + Treasuries
  - target: housing_market
    field: eviction_moratorium
    effect: EnableBehavior
    detail: "No evictions for 18 months"
  - target: individual
    field: remote_work_enabled
    effect: SetValue
    magnitude: 0.35  # ~35% of workers go remote
```

#### 6.16 Rate Hike Cycle (2022-2023)

```yaml
id: rate_hikes_2022
category: MonetaryPolicy
start: 2022-03
end: 2023-07
mode: Enabled
transmissions:
  - target: federal_reserve
    field: federal_funds_rate
    schedule: {2022-03: 0.0025, 2022-06: 0.015, 2022-12: 0.0425, 2023-07: 0.055}
  - target: housing_market
    field: mortgage_rate
    effect: follows fed_funds + spread
    detail: "Mortgage rates 3% → 7.5%"
  - target: housing_market
    field: transaction_volume
    effect: Multiply
    magnitude: 0.5  # Market freezes — "lock-in effect"
  - target: commercial_bank (regional)
    field: bond_portfolio_losses
    effect: SetValue
    detail: "SVB-style unrealized losses on long-duration bonds"
```

#### 6.17 AI Deployment (2024-20??)

```yaml
id: ai_deployment_2024
category: TechShock
start: 2024-01
mode: Enabled  # This is the scenario we're actually modeling
# Parameters are the main scenario variables:
parameters:
  ai_adoption_rate: varies  # How fast firms adopt AI
  ai_productivity_multiplier: varies  # How much AI boosts output
  ai_labor_displacement_rate: varies  # How many workers replaced
  ai_sector_exposure: varies_by_sector  # Which sectors hit first/hardest
# See SIMULATION_SPEC.md for full AI scenario parameters
```

---

## 7. Structural Trend Schedules

These are the slow-moving changes that unfold over decades. Each is a parameter trajectory with keyframes.

```rust
struct TrendSchedule {
    id: String,
    parameter_path: String,  // e.g., "firm.buyback_propensity"
    keyframes: Vec<(u16, f64)>,  // (year, value)
    mode: EventMode,
    interpolation: Interpolation,  // Linear between keyframes
}
```

| Trend ID | Parameter | 1986 | 1995 | 2005 | 2015 | 2024 | Counterfactual |
|----------|-----------|------|------|------|------|------|----------------|
| `buyback_rise` | firm.buyback_propensity | 0.05 | 0.15 | 0.40 | 0.50 | 0.60 | "What if buybacks stayed illegal?" |
| `union_decline` | firm.union_density (private) | 0.15 | 0.11 | 0.08 | 0.07 | 0.06 | "What if unions hadn't declined?" |
| `db_to_dc_shift` | retirement.private_db_rate | 0.38 | 0.25 | 0.15 | 0.10 | 0.09 | "What if DB pensions survived?" |
| `passive_investing_rise` | stock_market.passive_share | 0.01 | 0.05 | 0.15 | 0.35 | 0.50 | "What if all investing stayed active?" |
| `gig_platform_rise` | gig_economy.platform_availability | 0.05 | 0.05 | 0.05 | 0.30 | 1.0 | "What if no gig platforms?" |
| `healthcare_cost_rise` | household.healthcare_share | 0.10 | 0.12 | 0.15 | 0.17 | 0.18 | "What if healthcare costs stayed at 10% GDP?" |
| `market_concentration` | sector.concentration_index | 0.25 | 0.28 | 0.32 | 0.36 | 0.40 | "What if antitrust was enforced?" |
| `tuition_inflation` | university.real_tuition_growth | 0.03 | 0.04 | 0.05 | 0.03 | 0.02 | "What if tuition tracked inflation?" |
| `securitization_rate` | mbs_pool.agency_share | 0.46 | 0.50 | 0.55 | 0.65 | 0.68 | "What if mortgages stayed on bank books?" |
| `housing_supply_constraint` | housing_market.construction_elasticity | 0.8 | 0.7 | 0.6 | 0.4 | 0.35 | "What if NIMBY zoning was overridden?" |
| `immigration_rate` | demographics.annual_immigration | 800000 | 900000 | 1100000 | 1000000 | 1200000 | "What if immigration was halved/doubled?" |
| `financialization` | firm.financial_income_share | 0.10 | 0.15 | 0.25 | 0.20 | 0.22 | "What if finance stayed a smaller sector?" |

---

## 8. Snapshot Initialization System

### The Two-Mode Architecture

```rust
enum InitializationMode {
    // Mode A: Start from 1986, run regime events forward
    Historical {
        start_year: u16,       // 1986
        regime: Regime,        // Full event timeline with modes
        end_year: u16,         // Run until this year
    },
    // Mode B: Start from a real-data snapshot of any year
    Snapshot {
        snapshot_year: u16,    // e.g., 2026
        snapshot_data: SnapshotData,  // Real-world calibrated initial conditions
        regime: Regime,        // Only future events (AI scenarios, policy changes)
    },
    // Mode C: Branch from a running simulation at any point
    Counterfactual {
        base_run_id: String,   // Reference to a prior simulation run
        branch_year: u16,      // When to branch
        branch_month: u8,
        modified_events: Vec<(String, EventMode)>,  // Which events to change
    },
}
```

### Snapshot Data Structure

```rust
struct SnapshotData {
    year: u16,
    
    // Macro aggregates (from BEA/BLS/Fed)
    gdp: f64,
    population: u32,
    labor_force: u32,
    unemployment_rate: f32,
    inflation_rate: f32,
    fed_funds_rate: f32,
    
    // Distributions (from Census/BLS/Fed SCF)
    income_distribution: Distribution,  // By quintile
    wealth_distribution: Distribution,  // By quintile
    age_distribution: Distribution,     // By 5-year cohort
    education_distribution: Distribution,  // By level
    homeownership_rate: f32,
    
    // Sector/market state
    stock_market_pe: f32,
    housing_price_to_income: f32,
    total_mortgage_debt: f64,
    total_student_debt: f64,
    total_retirement_assets: f64,
    government_debt_gdp: f32,
    
    // Structural parameters (current values of all trends)
    trend_values: HashMap<String, f64>,  // Current value of each structural trend
}
```

### Pre-Built Snapshots

We'd create calibrated snapshots for key years:

| Snapshot | Primary Use |
|----------|------------|
| **1986** | Historical validation start |
| **2000** | Dot-com counterfactuals |
| **2007** | Pre-crisis counterfactuals ("What if Obama bailed out homeowners?") |
| **2019** | Pre-COVID counterfactuals |
| **2026** | AI scenario starting point |

---

## 9. Emergent vs Forced: Decision Guide

| Event | Can It Emerge? | Should We Force It? | Recommendation |
|-------|---------------|---------------------|----------------|
| **S&L Crisis** | Yes, if lending standards are loose and rates volatile | Probably not — let model dynamics decide | **Seeded** — set conditions, see what happens |
| **Dot-com Bubble** | Harder — requires irrational exuberance modeling | Possibly seed with tech sector productivity boost | **Seeded** — boost tech sector fundamentals, see if bubble forms |
| **Housing Bubble** | Yes — loose lending + low rates + securitization should produce it | The conditions are what matter, not forcing the outcome | **Seeded** — set Glass-Steagall repeal + SEC leverage + low rates, let it emerge |
| **2008 Crisis** | Should emerge from housing bubble popping | The bubble pop should cascade naturally | **Emergent** from seeded bubble |
| **Government bailout response** | No — this is a policy choice | Yes — it's a decision, not a market outcome | **Forced** — this is what we toggle for counterfactuals |
| **COVID shutdown** | No — exogenous pandemic | Yes | **Forced** — exogenous shock |
| **COVID fiscal response** | No — policy choice | Yes — toggle for counterfactuals | **Forced** |
| **Recessions generally** | Yes — should emerge from demand cycles | Never force — if the model can't produce recessions, it's broken | **Emergent** |
| **Stock market bubbles** | Partially — need behavioral rules for speculation | Seed conditions, let dynamics amplify | **Seeded** |

### The Key Insight

The model should be able to produce **recession-like dynamics** without forcing them. If you set the conditions right (loose credit, speculation, leverage) and the model DOESN'T produce a crisis, that tells you something is wrong with the mechanics.

But the **policy responses** (bailouts, stimulus, QE) are always forced — they're human decisions.

And **structural changes** (tax cuts, trade agreements, deregulation) are always forced — they're political choices.

The art is in the **seeding**: setting conditions that historically led to crises, and seeing if your model reproduces something crisis-like. If it does, great — the mechanics are working. If it doesn't, you need to fix the behavioral rules, not force the outcome.
