# Declarative Model Architecture

*Design document for abstracting CrashLab's business logic into a configurable, experimentable system.*

---

## Goals

1. **Experiment faster** - Change rules without modifying Julia code
2. **Version control variants** - Save different model configurations as files
3. **Define success criteria** - Explicitly state what "good" looks like
4. **Enable automated exploration** - Let AI agents test rule variations
5. **Improve transparency** - Make model logic readable by non-programmers

## Current Architecture

```
┌─────────────────────────────────────────────────────────────────┐
│                     Julia Code (Hardcoded)                       │
├─────────────────────────────────────────────────────────────────┤
│  Parameters (EconomyParams, WageParams, etc.)    ← Configurable │
│  Entity Types (Household, Firm, etc.)            ← Fixed        │
│  Business Logic (hire, fire, wage adjust, etc.)  ← Hardcoded    │
│  Market Mechanisms (clearing, matching)          ← Hardcoded    │
│  Success Criteria                                ← Implicit     │
└─────────────────────────────────────────────────────────────────┘
```

**Problem:** To test "what if wages were stickier downward?" requires editing Julia code, understanding the implementation, and risking breaking things.

## Proposed Architecture

```
┌─────────────────────────────────────────────────────────────────┐
│                    Configuration Layer (YAML)                    │
├─────────────────────────────────────────────────────────────────┤
│  model.yaml          - Entity definitions, initial values       │
│  rules.yaml          - Business logic as declarative rules      │
│  scenarios.yaml      - Shocks, interventions, experiments       │
│  success.yaml        - Criteria for evaluating outcomes         │
└─────────────────────────────────────────────────────────────────┘
                              │
                              ▼
┌─────────────────────────────────────────────────────────────────┐
│                    Rule Interpreter (Julia)                      │
├─────────────────────────────────────────────────────────────────┤
│  - Parses YAML configs                                          │
│  - Evaluates rule conditions                                    │
│  - Applies rule actions                                         │
│  - Tracks metrics for success criteria                          │
└─────────────────────────────────────────────────────────────────┘
                              │
                              ▼
┌─────────────────────────────────────────────────────────────────┐
│                    Simulation Engine (Julia)                     │
├─────────────────────────────────────────────────────────────────┤
│  - High-performance agent simulation                            │
│  - Market clearing                                              │
│  - State management                                             │
└─────────────────────────────────────────────────────────────────┘
```

---

## Schema Definitions

### 1. Entities (`model.yaml`)

```yaml
# model.yaml - Entity definitions and initialization

entities:
  household:
    count: 1_000_000
    properties:
      wealth:
        type: float
        init: lognormal(mean=100, std=0.5)
        min: 0
      wage:
        type: float
        init: 0
        min: 0
      mpc:
        type: float
        init: uniform(0.5, 0.95)
        constraints: [0.5, 0.95]
        description: "Marginal propensity to consume"
      employed:
        type: bool
        init: false
      employer_id:
        type: reference(firm)
        init: null
      months_unemployed:
        type: int
        init: 0
        min: 0

  firm:
    count: 50_000
    properties:
      capital:
        type: float
        init: 1000
        min: 0
      employees:
        type: list(reference(household))
        init: []
      inventory:
        type: float
        init: "2 * expected_monthly_demand"
        min: 0
      price:
        type: float
        init: "unit_cost * (1 + markup)"
        min: 0.01
      posted_wage:
        type: float
        init: "base_wage * uniform(0.85, 1.15)"
        min: min_wage
      markup:
        type: float
        init: uniform(0.15, 0.25)
        constraints: [0.05, 0.50]
      productivity:
        type: float
        init: 1.0
        min: 0.1
      cash:
        type: float
        init: 1000
      debt:
        type: float
        init: 0
        min: 0

  bank:
    count: 3
    properties:
      deposits:
        type: float
        init: "sum(household.wealth) / 3"
      loans:
        type: float
        init: 0
      reserves:
        type: float
        init: "deposits * reserve_ratio"
      equity:
        type: float
        init: 10000

  government:
    count: 1
    properties:
      tax_revenue:
        type: float
        init: 0
      spending:
        type: float
        init: "0.16 * potential_gdp"
      debt:
        type: float
        init: 0

# Global parameters
parameters:
  time_step: month
  base_wage: 10.0
  min_wage: 5.0
  income_tax_rate: 0.16
  corporate_tax_rate: 0.10
  deposit_rate: 0.03
  lending_rate: 0.07
  reserve_ratio: 0.10
  capital_requirement: 0.08
  ui_replacement_rate: 0.50
  ui_duration_months: 6
```

### 2. Rules (`rules.yaml`)

```yaml
# rules.yaml - Business logic as declarative rules

rules:

  #============================================================================
  # LABOR MARKET
  #============================================================================
  
  job_search_employed:
    phase: midday
    description: "Employed workers occasionally search for better jobs"
    applies_to: household
    condition: |
      employed == true
      AND months_at_job > 3
      AND random() < 0.10
    action: |
      sample_firms = random_sample(firm, 3)
      best_offer = max(sample_firms.posted_wage)
      IF best_offer > wage * 1.10:
        quit_job()
        accept_job(best_offer_firm)

  firm_wage_posting:
    phase: midday
    description: "Firms adjust posted wages based on labor market conditions"
    applies_to: firm
    variables:
      turnover_rate: "quits_last_month / employee_count"
      applicant_ratio: "applicants_last_month / vacancies"
    rules:
      - condition: "turnover_rate > 0.10 OR applicant_ratio < 1.0"
        action: "posted_wage = posted_wage * (1 + min(0.005, turnover_rate * 0.05))"
      - condition: "applicant_ratio > 3.0 AND turnover_rate < 0.02"
        action: "posted_wage = posted_wage * (1 - 0.0015)"  # Sticky downward

  firm_hiring:
    phase: midday
    description: "Firms hire toward target employment"
    applies_to: firm
    variables:
      target_labor: "(expected_demand * (1 + buffer)) / productivity"
      gap: "target_labor - employee_count"
    condition: "gap > 0"
    action: |
      hire_count = min(gap * 0.15, available_workers)  # 85% smoothing
      hire_count = min(hire_count, employee_count * 0.15)  # Max 15% growth
      FOR i IN 1..hire_count:
        hire(best_available_worker)

  firm_firing:
    phase: midday
    description: "Firms fire when overstaffed"
    applies_to: firm
    variables:
      target_labor: "expected_demand / productivity"
      excess: "employee_count - target_labor"
    condition: "excess > 0 AND cash < wage_bill * 2"
    action: |
      fire_count = min(excess * 0.40, employee_count * 0.25)  # Faster than hiring
      FOR i IN 1..fire_count:
        fire(lowest_tenure_worker)

  #============================================================================
  # GOODS MARKET
  #============================================================================

  household_consumption:
    phase: evening
    description: "Households decide how much to spend"
    applies_to: household
    action: |
      income = wage + dividends + ui_benefits
      consumption = mpc * income + 0.02 * wealth
      consumption = min(consumption, wealth + income)  # Can't spend more than have

  goods_market_clearing:
    phase: evening
    description: "Allocate household spending across firms"
    type: market_mechanism
    demand_side: household.consumption
    supply_side: firm.inventory
    allocation: |
      # Logit demand model
      firm_share[f] = exp(-beta * firm[f].price) / sum(exp(-beta * firm.price))
      firm_sales[f] = total_demand * firm_share[f]
      firm_sales[f] = min(firm_sales[f], firm[f].inventory)  # Can't sell more than have

  firm_pricing:
    phase: morning
    description: "Firms adjust prices based on inventory"
    applies_to: firm
    variables:
      unit_cost: "wage_bill / (productivity * employee_count)"
      target_price: "unit_cost * (1 + markup)"
      inventory_months: "inventory / expected_monthly_demand"
    rules:
      - condition: "inventory_months < 1"
        action: "markup = markup * 1.02"  # Raise markup if running low
      - condition: "inventory_months > 2"
        action: "markup = markup * 0.98"  # Lower markup if overstocked
    action: |
      price = price + 0.03 * (target_price - price)  # 3% adjustment speed

  #============================================================================
  # CREDIT MARKET
  #============================================================================

  working_capital_loan:
    phase: evening
    description: "Firms borrow if they can't make payroll"
    applies_to: firm
    condition: "cash < wage_bill"
    action: |
      loan_needed = wage_bill - cash
      max_loan = capital * max_ltv - debt
      loan = min(loan_needed, max_loan)
      IF bank_can_lend(loan):
        borrow(loan)
      ELSE:
        bankruptcy()

  #============================================================================
  # GOVERNMENT & STABILIZERS
  #============================================================================

  tax_collection:
    phase: afternoon
    description: "Government collects taxes"
    actions:
      - target: household
        action: "pay_tax(income * income_tax_rate)"
      - target: firm
        condition: "profit > 0"
        action: "pay_tax(profit * corporate_tax_rate)"

  unemployment_benefits:
    phase: afternoon
    description: "Unemployed receive benefits"
    applies_to: household
    condition: "employed == false AND months_unemployed <= ui_duration_months"
    action: |
      benefit = previous_wage * ui_replacement_rate
      receive_benefit(benefit)

  counter_cyclical_spending:
    phase: afternoon
    description: "Government spending adjusts to output gap"
    applies_to: government
    variables:
      output_gap: "(potential_gdp - actual_gdp) / potential_gdp"
    action: |
      base_spending = 0.16 * potential_gdp
      adjustment = base_spending * output_gap * 0.5  # 50% response
      spending = base_spending + adjustment

  bank_recapitalization:
    phase: evening
    description: "Government rescues insolvent banks"
    applies_to: bank
    condition: "equity < 0"
    action: |
      injection = -equity + capital_requirement * assets
      government.inject_capital(bank, injection)
```

### 3. Scenarios (`scenarios.yaml`)

```yaml
# scenarios.yaml - Shocks and policy interventions

scenarios:
  
  baseline:
    description: "No AI disruption, normal economy"
    shocks: []
    policies: []
    duration_years: 10

  ai_displacement:
    description: "AI replaces 25% of workers over 5 years"
    shocks:
      - type: productivity_shock
        start_year: 1
        duration_years: 5
        affected_firms: 0.50  # Half of firms adopt AI
        productivity_multiplier: 3.0
        labor_requirement_multiplier: 0.25  # Need 75% fewer workers
    policies: []
    duration_years: 10

  ai_with_ubi:
    description: "AI displacement + UBI policy response"
    extends: ai_displacement
    policies:
      - type: ubi
        start_year: 2
        amount_per_household: 1000
        funding: "corporate_tax_increase"
        tax_rate_increase: 0.30

  ai_with_public_ownership:
    description: "AI displacement + public takeover of key sectors"
    extends: ai_displacement
    policies:
      - type: public_ownership
        start_year: 2
        trigger: "firm.profit_margin > 0.40 OR firm.market_share > 0.20"
        action: "nationalize"
        dividend_distribution: "equal_per_capita"
```

### 4. Success Criteria (`success.yaml`)

```yaml
# success.yaml - What does a "good" outcome look like?

criteria:

  stable_economy:
    description: "Economy maintains healthy equilibrium"
    metrics:
      unemployment:
        target: 0.04
        acceptable_range: [0.02, 0.08]
        weight: 0.3
      gdp_growth_annual:
        target: 0.02
        acceptable_range: [0.00, 0.05]
        weight: 0.2
      inflation_annual:
        target: 0.02
        acceptable_range: [-0.01, 0.04]
        weight: 0.2
      gini_coefficient:
        target: 0.35
        acceptable_range: [0.25, 0.45]
        weight: 0.15
      debt_to_gdp:
        target: 0.60
        acceptable_range: [0.00, 1.50]
        weight: 0.15
    aggregation: weighted_average
    
  no_collapse:
    description: "Economy doesn't spiral into depression"
    hard_constraints:
      - "unemployment < 0.30"
      - "gdp > 0.50 * peak_gdp"
      - "no_bank_failures OR all_banks_recapitalized"
    
  shared_prosperity:
    description: "AI benefits are broadly shared"
    metrics:
      median_income_growth:
        target: 0.03
        weight: 0.4
      bottom_quintile_income_growth:
        target: 0.03
        weight: 0.4
      work_hours_reduction:
        target: -0.20  # 20% reduction is good
        weight: 0.2

scoring:
  method: "weighted_sum"
  normalize: true
  output_range: [0, 100]
```

---

## Implementation Plan

### Phase 1: Config Parser (1-2 days)
- [ ] Create YAML parser in Julia
- [ ] Load `model.yaml` → create entity structs
- [ ] Load parameters into existing `EconomyParams`
- [ ] Validate config against schema

### Phase 2: Rule Engine (3-5 days)
- [ ] Define rule expression language (simple, not Turing-complete)
- [ ] Implement condition evaluator
- [ ] Implement action executor
- [ ] Map rules to simulation phases
- [ ] Add rule debugging/tracing

### Phase 3: Success Criteria (1-2 days)
- [ ] Implement metric collectors
- [ ] Scoring function
- [ ] Report generation
- [ ] Comparison across runs

### Phase 4: Scenario Runner (2-3 days)
- [ ] Shock application system
- [ ] Policy intervention system
- [ ] Batch run capability
- [ ] Result aggregation

### Phase 5: Integration (1-2 days)
- [ ] CLI: `julia run_scenario.jl scenarios/ai_with_ubi.yaml`
- [ ] API endpoint for scenario runs
- [ ] Dashboard integration

---

## Example: Running an Experiment

```bash
# Run baseline vs AI displacement vs AI + UBI
julia --project=. run_experiment.jl \
  --scenarios baseline,ai_displacement,ai_with_ubi \
  --runs 10 \
  --criteria stable_economy,shared_prosperity \
  --output results/experiment_001/

# Output:
# ┌─────────────────────┬─────────┬─────────┬─────────┐
# │ Scenario            │ Stable  │ Shared  │ Overall │
# ├─────────────────────┼─────────┼─────────┼─────────┤
# │ baseline            │ 85/100  │ 72/100  │ 78/100  │
# │ ai_displacement     │ 12/100  │ 8/100   │ 10/100  │
# │ ai_with_ubi         │ 45/100  │ 38/100  │ 42/100  │
# │ ai_public_ownership │ 78/100  │ 85/100  │ 81/100  │
# └─────────────────────┴─────────┴─────────┴─────────┘
```

---

## Research Insights

### From Martin Fowler on Rule Engines
> "I often hear that it was easy to set up a rules system, but very hard to maintain it because nobody can understand this implicit program flow."

**Key warnings:**
- ⚠️ Chaining (rules triggering other rules) creates implicit, hard-to-debug behavior
- ⚠️ Easy to set up, hard to maintain
- ⚠️ "Any system with enough rules to need sophisticated algorithms probably has too many rules to be understood"

**Recommendations we'll follow:**
- ✅ Limit number of rules per domain
- ✅ Eliminate or minimize chaining
- ✅ Extensive testing with production-like data
- ✅ Start simple, add complexity only when needed

### From json-rules-engine (best practices)
- Clean pattern: `conditions` (any/all boolean logic) + `facts` + `events`
- No eval(), secure execution
- Facts loaded at runtime, cached and recycled
- Good fit for our "evaluate conditions, fire actions" model

### From Agents.jl (Julia ABM framework)
- Mature Julia framework for agent-based modeling
- Very performant (faster than Mesa, NetLogo)
- Has: agent types, spaces, schedulers, data collection
- **Consideration:** Could we build on Agents.jl instead of from scratch?
- **Decision:** Start with our own lightweight approach, but keep Agents.jl as potential migration path

### Recommended Approach
Based on research, our implementation should:
1. **Keep rules simple** - No complex chaining, explicit phase ordering
2. **Compile rules to Julia** - Parse YAML at load time, generate Julia functions
3. **Maintain escape hatch** - Keep ability to write custom Julia for complex logic
4. **Test extensively** - Rule changes require regression tests

---

## Open Questions

1. **Expression language complexity** - How powerful should rule conditions be? 
   - *Recommendation:* Start with simple comparisons only. Add aggregations if needed.

2. **Performance** - Will interpreting rules slow down simulation significantly? 
   - *Recommendation:* Parse YAML once, compile to Julia functions at load time.

3. **Backwards compatibility** - Keep existing hardcoded path as fallback, or fully migrate?
   - *Recommendation:* Keep both paths. Rules override hardcoded defaults.

4. **Validation** - How to ensure config produces valid/stable simulations?
   - *Recommendation:* Schema validation + dry-run mode + success criteria checks

5. **Agents.jl integration** - Should we build on Agents.jl?
   - *Recommendation:* Not initially, but design for potential future integration.

---

## Next Steps

1. Review this design
2. Start with Phase 1 (config parser) as proof of concept
3. Migrate one simple rule (e.g., `household_consumption`) to test the pattern
4. Iterate based on learnings

---

*Draft: 2026-02-02 | Author: Evan*
*Research: Martin Fowler, json-rules-engine, Agents.jl, Mesa*
