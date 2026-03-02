# BigSim Unified Registry Schema

**Date:** 2026-03-02
**Status:** DRAFT — for Zack's review
**Purpose:** Define the canonical data format for all 9 registries that drive both the dashboard and the simulation engine

---

## The Nine Registries

| # | Registry | File Pattern | What It Defines |
|---|----------|-------------|-----------------|
| 1 | **Entities** | `registry/entities/*.yaml` | What things exist and their fields |
| 2 | **Parameters** | `registry/parameters/*.yaml` | The knobs — values, sources, audit status |
| 3 | **Rules** | `registry/rules/*.yaml` | The logic — each rule reads X, writes Y |
| 4 | **Phases** | `registry/phases.yaml` | Monthly pipeline order + which rules fire |
| 5 | **Flows** | `registry/flows/*.yaml` | Money/resource movement between entities |
| 6 | **Evidence** | `registry/evidence/*.yaml` | Real-world sources validating choices |
| 7 | **Invariants** | `registry/invariants/*.yaml` | Sanity checks that run every step |
| 8 | **Events** | `registry/events/*.yaml` | Shocks, policy changes, structural trends |
| 9 | **Scenarios** | `registry/scenarios/*.yaml` | Presets — parameter overrides + event selections |

### Design Principles

1. **YAML is the single source of truth.** The Rust engine reads these files. The dashboard reads these files. Nothing is defined in code that isn't defined here first.
2. **Everything cross-references by ID.** Rules reference parameter IDs and entity field IDs. Evidence references parameter IDs and rule IDs. You can always trace the full chain.
3. **Validation status is a first-class field.** Every parameter, rule, and flow has an explicit `status` indicating whether it's been validated against real-world data.
4. **The schema is self-documenting.** A human reading any single YAML file should understand what it does without reading code.

---

## Directory Layout

```
registry/
├── entities/
│   ├── individual.yaml
│   ├── household.yaml
│   ├── firm.yaml
│   ├── bank.yaml
│   ├── government.yaml
│   ├── central_bank.yaml
│   ├── stock_market.yaml
│   └── rest_of_world.yaml
│
├── parameters/
│   ├── fed_params.yaml          # ← port from config/param_metadata/
│   ├── transfer_params.yaml
│   ├── economy_params.yaml
│   ├── housing_params.yaml
│   ├── labor_params.yaml
│   └── ... (30 files)
│
├── rules/
│   ├── taxation.yaml            # rules grouped by phase
│   ├── production.yaml
│   ├── labor_market.yaml
│   ├── consumption.yaml
│   └── ...
│
├── phases.yaml                  # single file — the pipeline
│
├── flows/
│   ├── wages.yaml
│   ├── taxes.yaml
│   ├── transfers.yaml
│   ├── consumption.yaml
│   ├── financial.yaml
│   └── housing.yaml
│
├── evidence/
│   ├── fiscal.yaml
│   ├── labor.yaml
│   ├── monetary.yaml
│   └── ...
│
├── invariants/
│   ├── conservation.yaml        # stock-flow consistency
│   ├── bounds.yaml              # non-negativity, caps
│   └── accounting.yaml          # GDP identity, debt recurrence
│
├── events/
│   ├── policy_changes.yaml      # tax law, deregulation
│   ├── crises.yaml              # dot-com, 2008, COVID
│   └── structural_trends.yaml   # union decline, financialization, gig economy
│
└── scenarios/
    ├── baseline_1986_2026.yaml
    ├── no_bailout.yaml
    ├── green_new_deal.yaml
    └── ai_crash_landing.yaml
```

---

## Schema Definitions (with Real Examples)

### 1. Entity

```yaml
# registry/entities/individual.yaml

id: entity.individual
name: Individual
description: >
  A single person in the economy. Split from the Julia "Household" entity to enable
  individual-level granularity for labor markets, demographics, and policy analysis.

# Memory layout for the engine
layout: struct_of_arrays    # SoA for cache efficiency at 130M scale

fields:
  - id: individual.age
    type: u8
    kind: state              # state = changes during simulation; config = set at init
    default: "dist:census_age_1986"
    units: years
    description: "Age in years"
    soa: true                # included in hot SoA arrays

  - id: individual.wage
    type: f64
    kind: state
    default: 1961.0
    units: "1986_dollars_monthly"
    description: "Monthly gross wage"
    soa: true

  - id: individual.employment_status
    type: enum(Employed, Unemployed, NILF, Caregiver)
    kind: state
    default: Employed
    description: "Current employment status"
    soa: true

  - id: individual.occupation
    type: enum(SOC_23)
    kind: state
    default: "dist:soc_1986"
    description: "Broad SOC occupation category"
    soa: true

  - id: individual.sector
    type: enum(NAICS_24)
    kind: state
    default: "dist:naics_1986"
    description: "NAICS industry sector of employer"
    soa: true

  - id: individual.federal_tax_owed
    type: f64
    kind: state
    default: 0.0
    units: "dollars_monthly"
    description: "Federal income tax owed this period"
    soa: true

  - id: individual.fica_tax_owed
    type: f64
    kind: state
    default: 0.0
    units: "dollars_monthly"
    description: "FICA (Social Security + Medicare) tax owed this period"
    soa: true

  - id: individual.transfer_income
    type: f64
    kind: state
    default: 0.0
    units: "dollars_monthly"
    description: "Government transfer income (EITC, SNAP, UI, etc.)"
    soa: true

  - id: individual.net_income
    type: f64
    kind: state
    default: 0.0
    units: "dollars_monthly"
    description: "Post-tax, post-transfer income"
    soa: true

  # ... (full list from entity-specification.md)
```

### 2. Parameter (ported from existing param_metadata)

```yaml
# registry/parameters/transfer_params.yaml

group: transfer_params
description: >
  Government transfer programs: EITC, SNAP, Medicaid. ~$870B/year in real-world
  transfers acting as automatic stabilizers.

parameters:

  - id: param.transfer.eitc_enabled
    name: "EITC Enabled"
    type: bool
    default: true
    class: simulation_knob
    units: dimensionless
    description: "Enable/disable EITC program"

    # --- Validation ---
    status: audited            # audited | unaudited | assumption | disputed
    verdict: "🟢"
    last_audited: "2026-02-27"
    web_verified: "2026-02-28"
    audit_note: "Correctly set to enabled. EITC is a major automatic stabilizer ~$60-70B/year."

    # --- Evidence ---
    historical_range: [true, true]
    historical_range_note: "EITC continuously enabled since 1975, expanded in 1986, 1990, 1993, 2009."
    sources:
      - "IRS EITC eligibility rules (2024)"
      - "Tax Policy Center EITC brief"
      - "CBO Earned Income Tax Credit analysis"
    evidence_ids:
      - ev.fiscal.eitc_program_history

    # --- Impact ---
    impact: "If disabled: removes significant automatic stabilizer for low-income households."
    tolerance: 0.0

    # --- Cross-references ---
    consumed_by_rules:
      - rule.taxation.eitc_credit
    linked_flows:
      - flow.government_to_individual.eitc
    linked_invariants: []

  - id: param.transfer.eitc_income_threshold
    name: "EITC Income Threshold"
    type: f64
    default: 0.80
    class: fixed_exogenous
    units: fraction_of_median_wage
    description: "Eligible if income < this fraction of median wage"

    status: audited
    verdict: "🟢"
    last_audited: "2026-02-27"
    web_verified: "2026-02-28"
    audit_note: "80% of median = ~$20k in 1986, ~$44k in 2024. Reasonable proxy for phase-out."

    historical_range: [0.60, 0.90]
    historical_range_note: >
      EITC phase-out thresholds as % of median wage vary by children.
      2024 with 2+ children: phase-out at ~$55-63k on ~$80k median = 69-79%.
      1986: median HH ~$24,900, max phase-out ~$23k = ~92%.
    sources:
      - "IRS EITC eligibility rules (2024)"
      - "Tax Policy Center EITC brief"

    impact: "If too high: over-inclusive, costly. If too low: excludes needed recipients."
    tolerance: 0.10

    consumed_by_rules:
      - rule.taxation.eitc_credit
    linked_flows: []
    linked_invariants: []

  - id: param.transfer.eitc_max_credit_rate
    name: "EITC Maximum Credit Rate"
    type: f64
    default: 0.20
    class: fixed_exogenous
    units: fraction
    description: "Maximum EITC credit as fraction of income for eligible individuals"

    status: audited
    verdict: "🟢"
    last_audited: "2026-02-27"
    sources:
      - "IRS EITC credit tables"
      - "Tax Policy Center"

    historical_range: [0.10, 0.45]
    historical_range_note: >
      Real EITC max credit rates range from 7.65% (no children) to 45% (3+ children).
      The 20% is a population-weighted average proxy.
    tolerance: 0.05

    consumed_by_rules:
      - rule.taxation.eitc_credit
    linked_flows:
      - flow.government_to_individual.eitc

  # ... (remaining transfer params ported similarly)
```

### 3. Rule

```yaml
# registry/rules/taxation.yaml

phase: taxation
description: "Tax collection from individuals and firms"

rules:

  - id: rule.taxation.federal_income_tax
    name: "Federal Income Tax"
    description: "Progressive bracket taxation on individual income"
    intent: "Collect federal income tax using historical bracket schedules"
    owner: core-model

    # --- What this rule touches ---
    reads:
      parameters:
        - param.economy.income_tax_rate        # effective average rate
        - param.economy.standard_deduction     # (if we add it)
      entity_fields:
        - individual.wage
        - individual.employment_status
    writes:
      entity_fields:
        - individual.federal_tax_owed
      flows:
        - flow.individual_to_government.income_tax

    # --- When does it fire? ---
    applies_to: entity.individual
    condition: "employment_status != NILF"

    # --- Formula ---
    formula: progressive_bracket    # references a Rust function by name
    formula_description: >
      Applies marginal tax brackets to annual income (wage * 12).
      Brackets are time-varying via events (Tax Reform Act 1986, etc.).

    # --- Validation ---
    status: audited
    evidence_ids:
      - ev.fiscal.federal_tax_brackets_history
    expected_direction: "Higher rates → more revenue, lower disposable income"
    failure_modes:
      - "Bracket creep if not indexed to inflation"
      - "Effective rate too flat if brackets too wide"

    # --- Audit trail ---
    last_audited: "2026-03-02"
    audit_note: >
      Uses single effective rate in v1. Future: full bracket schedule
      with time-varying rates via events.

  - id: rule.taxation.fica
    name: "FICA Tax"
    description: "Social Security + Medicare payroll tax"
    intent: "Collect FICA from employed individuals, split employee/employer"

    reads:
      parameters:
        - param.transfer.fica_rate
        - param.transfer.fica_cap
        - param.transfer.medicare_rate
      entity_fields:
        - individual.wage
        - individual.employment_status
    writes:
      entity_fields:
        - individual.fica_tax_owed
      flows:
        - flow.individual_to_government.fica
        - flow.firm_to_government.employer_fica

    applies_to: entity.individual
    condition: "employment_status == Employed"

    formula: flat_rate_with_cap
    formula_description: >
      Employee pays fica_rate on wages up to fica_cap, plus medicare_rate
      on all wages (no cap). Employer matches. Total = 15.3% on wages up to cap.

    status: audited
    evidence_ids:
      - ev.fiscal.fica_rate_history
    expected_direction: "Higher cap → more revenue from high earners"

  - id: rule.taxation.eitc_credit
    name: "EITC Credit"
    description: "Earned Income Tax Credit — refundable credit for low-income workers"
    intent: "Provide income support to low-wage employed individuals"

    reads:
      parameters:
        - param.transfer.eitc_enabled
        - param.transfer.eitc_income_threshold
        - param.transfer.eitc_max_credit_rate
      entity_fields:
        - individual.wage
        - individual.employment_status
    writes:
      entity_fields:
        - individual.transfer_income
      flows:
        - flow.government_to_individual.eitc

    applies_to: entity.individual
    condition: "eitc_enabled && employment_status == Employed && wage < median_wage * eitc_income_threshold"

    formula: eitc_schedule
    formula_description: >
      Credit = min(wage * eitc_max_credit_rate, max_credit).
      Phase-out above threshold. Refundable (paid even if no tax owed).

    status: audited
    evidence_ids:
      - ev.fiscal.eitc_program_history
    expected_direction: "Higher threshold → more recipients. Higher rate → larger credits."

  - id: rule.taxation.corporate_tax
    name: "Corporate Income Tax"
    description: "Tax on firm profits"
    intent: "Collect corporate income tax from profitable firms"

    reads:
      parameters:
        - param.economy.corporate_tax_rate
      entity_fields:
        - firm.profit
        - firm.sector
    writes:
      entity_fields:
        - firm.tax_owed
      flows:
        - flow.firm_to_government.corporate_tax

    applies_to: entity.firm
    condition: "profit > 0"

    formula: flat_rate
    formula_description: "Tax = profit * corporate_tax_rate"

    status: audited
    evidence_ids:
      - ev.fiscal.corporate_tax_rate_history
    expected_direction: "Higher rate → more revenue, less retained earnings for investment/buybacks"
```

### 4. Phases (the pipeline)

```yaml
# registry/phases.yaml

description: >
  The monthly simulation pipeline. Every month, these phases execute in order.
  Each phase fires its rules against the relevant entities.

pipeline:
  - id: phase.production
    name: "Production"
    order: 1
    description: "Firms calculate output based on labor, capital, and productivity"
    rule_files:
      - rules/production.yaml

  - id: phase.labor_market
    name: "Labor Market"
    order: 2
    description: "Hiring, firing, wage setting, job search"
    rule_files:
      - rules/labor_market.yaml

  - id: phase.income_distribution
    name: "Income Distribution"
    order: 3
    description: "Wages paid, dividends distributed, rental income"
    rule_files:
      - rules/income_distribution.yaml

  - id: phase.taxation
    name: "Taxation & Transfers"
    order: 4
    description: "Government collects taxes, pays transfers (EITC, SNAP, UI, SS)"
    rule_files:
      - rules/taxation.yaml

  - id: phase.consumption
    name: "Consumption"
    order: 5
    description: "Households decide spending vs saving based on disposable income"
    rule_files:
      - rules/consumption.yaml

  - id: phase.goods_market
    name: "Goods Market Clearing"
    order: 6
    description: "Aggregate demand meets supply, prices adjust, inventories update"
    rule_files:
      - rules/goods_market.yaml

  - id: phase.housing
    name: "Housing"
    order: 7
    description: "Rent, mortgage payments, home prices, evictions, new construction"
    rule_files:
      - rules/housing.yaml

  - id: phase.financial
    name: "Financial"
    order: 8
    description: "Interest rates, bank lending, debt service, stock market"
    rule_files:
      - rules/financial.yaml

  - id: phase.monetary_policy
    name: "Monetary Policy"
    order: 9
    description: "Fed sets rates based on inflation/unemployment (Taylor rule)"
    rule_files:
      - rules/monetary_policy.yaml

  - id: phase.demographics
    name: "Demographics"
    order: 10
    description: "Aging, retirement, education completion, household formation"
    rule_files:
      - rules/demographics.yaml

  - id: phase.events
    name: "Event Processing"
    order: 11
    description: "Check if any events trigger this month, apply parameter changes"
    rule_files: []    # special: driven by events registry, not static rules

  - id: phase.invariant_check
    name: "Invariant Check"
    order: 12
    description: "Run all invariants, log violations, halt if P0 violated"
    rule_files: []    # special: driven by invariants registry
```

### 5. Flow

```yaml
# registry/flows/taxes.yaml

description: "Tax flows from individuals and firms to government"

flows:
  - id: flow.individual_to_government.income_tax
    name: "Federal Income Tax"
    source: entity.individual
    sink: entity.government
    instrument: tax
    description: "Individual income tax payments to federal government"

    triggered_by_rules:
      - rule.taxation.federal_income_tax
    linked_params:
      - param.economy.income_tax_rate

    conservation: redistribution   # money moves, doesn't appear/disappear
    gdp_treatment: excluded        # taxes are redistribution, not production

    status: audited
    evidence_ids:
      - ev.fiscal.federal_tax_revenue_history

  - id: flow.individual_to_government.fica
    name: "FICA Tax (Employee Share)"
    source: entity.individual
    sink: entity.government
    instrument: tax
    description: "Employee-side FICA (Social Security + Medicare) payroll tax"

    triggered_by_rules:
      - rule.taxation.fica
    linked_params:
      - param.transfer.fica_rate
      - param.transfer.fica_cap

    conservation: redistribution
    gdp_treatment: excluded

    status: audited

  - id: flow.government_to_individual.eitc
    name: "EITC Credit Payment"
    source: entity.government
    sink: entity.individual
    instrument: transfer
    description: "Earned Income Tax Credit refundable payment"

    triggered_by_rules:
      - rule.taxation.eitc_credit
    linked_params:
      - param.transfer.eitc_enabled
      - param.transfer.eitc_income_threshold
      - param.transfer.eitc_max_credit_rate

    conservation: redistribution
    gdp_treatment: excluded    # transfer, not production

    status: audited
    evidence_ids:
      - ev.fiscal.eitc_program_history
```

### 6. Evidence

```yaml
# registry/evidence/fiscal.yaml

evidence:
  - id: ev.fiscal.eitc_program_history
    title: "EITC Program History and Effectiveness"
    source_type: government_report
    confidence: high
    geography: US
    era: 1975-2024

    citations:
      - "IRS Statistics of Income — EITC claims and amounts, 1975-2024"
      - "CBO (2024) 'Federal Means-Tested Transfer Programs'"
      - "Tax Policy Center EITC Briefing Book"

    validates:
      parameters:
        - param.transfer.eitc_enabled
        - param.transfer.eitc_income_threshold
        - param.transfer.eitc_max_credit_rate
      rules:
        - rule.taxation.eitc_credit

    key_facts:
      - "EITC cost ~$57B in 2019, ~$64B in 2024"
      - "~25M families receive EITC annually"
      - "Max credit with 3+ children: ~$7,430 (2024)"
      - "Phase-out begins at ~$20k (single) to ~$26k (married) with children"

    notes: >
      The simulation uses a simplified single-rate proxy rather than the
      full bracket/phase-out schedule. This is reasonable for aggregate
      fiscal flows but won't capture distributional effects precisely.

  - id: ev.fiscal.federal_tax_brackets_history
    title: "Federal Income Tax Bracket History 1986-2024"
    source_type: dataset
    confidence: high
    geography: US
    era: 1986-2024

    citations:
      - "IRS Revenue Procedures (annual bracket adjustments)"
      - "Tax Foundation Historical Tax Brackets dataset"
      - "CBO Historical Effective Federal Tax Rates"

    validates:
      parameters:
        - param.economy.income_tax_rate
      rules:
        - rule.taxation.federal_income_tax

    key_facts:
      - "1986 TRA: collapsed 15 brackets to 2 (15%, 28%), top rate from 50% to 28%"
      - "1993: added 36% and 39.6% brackets"
      - "2001 EGTRRA: added 10% bracket, cut rates"
      - "2017 TCJA: cut top rate to 37%, widened brackets"
      - "Effective average federal rate for median HH: ~12-18% over period"

    notes: >
      Time-varying brackets should be implemented via the events system
      (Tax Reform Act 1986, OBRA 1993, EGTRRA 2001, TCJA 2017).
```

### 7. Invariant

```yaml
# registry/invariants/conservation.yaml

invariants:
  - id: inv.conservation.government_budget
    name: "Government Budget Identity"
    severity: P0          # P0 = halt simulation; P1 = warn; P2 = log
    scope: step           # checked every step
    description: "Government debt follows: debt_t = debt_{t-1} + spending - revenue"

    expression: "abs(government.debt - (government.prev_debt + government.spending - government.revenue)) < tolerance"
    tolerance: 0.01

    linked_entities:
      - entity.government
    linked_rules:
      - rule.taxation.federal_income_tax
      - rule.taxation.corporate_tax
      - rule.taxation.eitc_credit
    linked_flows:
      - flow.individual_to_government.income_tax
      - flow.firm_to_government.corporate_tax
      - flow.government_to_individual.eitc

    failure_message: "Government debt recurrence violated — fiscal accounting is inconsistent"

    status: audited
    evidence_ids:
      - ev.fiscal.federal_budget_history

  - id: inv.conservation.household_wealth_non_negative
    name: "Household Wealth Non-Negative"
    severity: P0
    scope: step
    description: "No household should have negative net wealth (debt is tracked separately)"

    expression: "all(household.net_wealth >= -tolerance)"
    tolerance: 1.0e-8

    linked_entities:
      - entity.household
    linked_rules:
      - rule.taxation.federal_income_tax
      - rule.taxation.fica

    failure_message: "Household wealth went negative — stock-flow leakage"
    status: audited
```

### 8. Event

```yaml
# registry/events/policy_changes.yaml

events:
  - id: event.policy.tra_1986
    name: "Tax Reform Act of 1986"
    category: policy        # policy | crisis | structural_trend
    description: >
      Collapsed 15 tax brackets to 2 (15%, 28%), lowered top rate from 50% to 28%,
      eliminated many deductions. The most significant tax simplification in modern history.

    timing:
      trigger: date
      month: 1986-10        # TRA86 signed October 1986

    effects:
      parameter_overrides:
        - param: param.economy.income_tax_rate
          value: 0.19        # effective average rate dropped
          note: "Effective rate fell from ~23% to ~19% for median household"
      # Future: full bracket schedule override

    mode_default: enabled   # in baseline scenario
    counterfactual_question: "What if the top rate stayed at 50%?"

    status: audited
    evidence_ids:
      - ev.fiscal.federal_tax_brackets_history

  - id: event.policy.tcja_2017
    name: "Tax Cuts and Jobs Act 2017"
    category: policy
    description: >
      Cut top individual rate from 39.6% to 37%, cut corporate rate from 35% to 21%,
      doubled standard deduction, limited SALT deductions.

    timing:
      trigger: date
      month: 2018-01        # effective Jan 2018

    effects:
      parameter_overrides:
        - param: param.economy.corporate_tax_rate
          value: 0.21
          note: "From 35% to 21% — largest corporate tax cut in history"
        - param: param.economy.income_tax_rate
          value: 0.17
          note: "Effective individual rate fell ~2pp"

    mode_default: enabled
    counterfactual_question: "What if corporate rate stayed at 35%?"

    status: audited
    evidence_ids:
      - ev.fiscal.federal_tax_brackets_history
```

### 9. Scenario

```yaml
# registry/scenarios/baseline_1986_2026.yaml

id: scenario.baseline
name: "Historical Baseline 1986-2026"
description: >
  Reproduce the actual US economy from 1986 to 2026.
  All historical events enabled, default parameters, validate against real data.

start_year: 1986
start_month: 1
end_year: 2026
end_month: 12

# Parameter overrides (empty = use defaults from parameter registry)
parameter_overrides: {}

# Event selections
events:
  # Policy changes
  - id: event.policy.tra_1986
    mode: enabled
  - id: event.policy.obra_1993
    mode: enabled
  - id: event.policy.egtrra_2001
    mode: enabled
  - id: event.policy.tcja_2017
    mode: enabled

  # Crises
  - id: event.crisis.dot_com_2000
    mode: enabled
  - id: event.crisis.housing_2008
    mode: enabled
  - id: event.crisis.covid_2020
    mode: enabled

  # Structural trends
  - id: event.trend.union_decline
    mode: enabled
  - id: event.trend.financialization
    mode: enabled
  - id: event.trend.gig_economy_rise
    mode: enabled
  - id: event.trend.buyback_explosion
    mode: enabled

# Calibration targets — what should the simulation produce?
calibration_targets:
  - metric: unemployment_rate
    year: 1986
    target: 0.07
    tolerance: 0.01
    source: "BLS CPS"

  - metric: unemployment_rate
    year: 2000
    target: 0.04
    tolerance: 0.01
    source: "BLS CPS"

  - metric: gdp_growth
    year: 1990
    target: 0.03
    tolerance: 0.02
    source: "BEA NIPA"

  - metric: gini_coefficient
    year: 2020
    target: 0.49
    tolerance: 0.03
    source: "Census ACS"

  - metric: homeownership_rate
    year: 2006
    target: 0.69
    tolerance: 0.02
    source: "Census HVS"

  - metric: homeownership_rate
    year: 2016
    target: 0.635
    tolerance: 0.02
    source: "Census HVS"
```

---

## How It All Connects: Tracing an EITC Payment

Starting from the dashboard, a user clicks on **EITC**:

```
PARAMETER: param.transfer.eitc_max_credit_rate = 0.20
  ├── status: 🟢 audited (2026-02-27)
  ├── consumed by RULE: rule.taxation.eitc_credit
  │     ├── reads: param.transfer.eitc_enabled, eitc_income_threshold, eitc_max_credit_rate
  │     ├── reads: individual.wage, individual.employment_status
  │     ├── writes: individual.transfer_income
  │     ├── triggers FLOW: flow.government_to_individual.eitc
  │     │     ├── source: entity.government
  │     │     ├── sink: entity.individual
  │     │     └── conservation: redistribution
  │     ├── checked by INVARIANT: inv.conservation.government_budget
  │     └── fires in PHASE: phase.taxation (order 4)
  ├── validated by EVIDENCE: ev.fiscal.eitc_program_history
  │     ├── confidence: high
  │     ├── source: IRS Statistics of Income
  │     └── era: 1975-2024
  └── affected by EVENT: (none currently — but EITC expansions could be events)
```

Every node in that tree is clickable in the dashboard. Full traceability.

---

## Porting Plan

### What exists and where it goes:

| Source | Lines | Destination | Work Needed |
|--------|-------|-------------|-------------|
| `config/param_metadata/*.yaml` (30 files) | 20,508 | `registry/parameters/` | Restructure fields, add `consumed_by_rules` cross-refs |
| `.archive/julia-v1/registry/data/rules.yaml` | 1,148 | `registry/rules/` | Replace Julia function refs with `reads`/`writes` field refs |
| `.archive/julia-v1/registry/data/entities.yaml` | 289 | `registry/entities/` | Merge with entity-specification.md (768 lines) |
| `.archive/julia-v1/registry/data/flows.yaml` | 587 | `registry/flows/` | Replace Julia refs, add status fields |
| `.archive/julia-v1/registry/data/evidence.yaml` | 529 | `registry/evidence/` | Add to, restructure |
| `.archive/julia-v1/registry/data/invariants.yaml` | 365 | `registry/invariants/` | Replace Julia test paths |
| `docs/architecture/regime-event-system.md` | 1,000+ | `registry/events/` | Convert prose → YAML |
| (new) | — | `registry/scenarios/` | Define baseline + counterfactuals |
| (new) | — | `registry/phases.yaml` | Define pipeline order |

**Total existing content to port: ~24,000+ lines**

Most of this is restructuring, not writing from scratch. The hardest part is adding the cross-references (`consumed_by_rules`, `triggered_by_rules`, `evidence_ids`) — which is where most of the Julia bugs hid.
