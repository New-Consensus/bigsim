# AI Economic Transition Simulator — Implementation Plan

*A phased approach to building a stable, agent-based economic simulation in Julia*

**Goal:** Build a simulation that can:
1. Run stably for 50+ simulated years without collapsing or exploding
2. Demonstrate the demand spiral (unemployment → less spending → more unemployment)
3. Show competition dynamics (prices → marginal cost, profits → 0)
4. Test policy interventions (taxes, UBI, nationalization)

**Philosophy:** Start minimal. Get stability FIRST. Add complexity incrementally.

---

## 1. Architecture Specification

### 1.1 Core Entities

```
┌─────────────────────────────────────────────────────────────────────────────┐
│                         PHASE 1-3 ENTITY MODEL                              │
└─────────────────────────────────────────────────────────────────────────────┘

┌──────────────────────────────────────┐
│             HOUSEHOLD                │
├──────────────────────────────────────┤
│ id::Int                              │
│ wealth::Float64          # Savings   │
│ income::Float64          # This step │
│ consumption::Float64     # This step │
│ employed::Bool                       │
│ employer_id::Union{Int, Nothing}     │
│ wage::Float64            # If employed│
│ mpc::Float64             # Marginal propensity to consume (0.6-0.9)│
│ reservation_wage::Float64            │
└──────────────────────────────────────┘

┌──────────────────────────────────────┐
│               FIRM                   │
├──────────────────────────────────────┤
│ id::Int                              │
│ cash::Float64            # Liquid assets│
│ revenue::Float64         # This step │
│ costs::Float64           # This step │
│ profit::Float64          # This step │
│ employees::Vector{Int}   # Household IDs│
│ target_employees::Int    # Desired headcount│
│ wage_offer::Float64      # What firm pays│
│ price::Float64           # Per unit output│
│ productivity::Float64    # Output per worker│
│ markup::Float64          # Price = MC * (1 + markup)│
│ inventory::Float64       # Unsold goods│
│ sales::Float64           # Units sold │
│ age::Int                 # Steps since founding│
└──────────────────────────────────────┘

┌──────────────────────────────────────┐
│               BANK                   │  (Phase 2+)
├──────────────────────────────────────┤
│ reserves::Float64                    │
│ loans::Dict{Int, Float64}  # Firm loans│
│ deposits::Float64          # HH savings│
│ interest_rate::Float64               │
│ bad_debt::Float64                    │
└──────────────────────────────────────┘

┌──────────────────────────────────────┐
│            GOVERNMENT                │  (Phase 3+)
├──────────────────────────────────────┤
│ tax_revenue::Float64                 │
│ spending::Float64                    │
│ deficit::Float64                     │
│ debt::Float64                        │
│ income_tax_rate::Float64             │
│ corporate_tax_rate::Float64          │
│ consumption_tax_rate::Float64        │
│ ubi_per_person::Float64              │
│ unemployment_benefit::Float64        │
└──────────────────────────────────────┘
```

### 1.2 Time Step Sequence (Phase 1)

Each simulation step represents **1 month**. Order matters for stability.

```
STEP t:

1. PRODUCTION PHASE
   └─ Each firm calculates output = Σ(employee productivity)
   └─ Firms set prices based on costs + markup

2. LABOR MARKET PHASE
   └─ Firms adjust target_employees based on last period's sales/inventory
   └─ Firms fire excess workers (if employees > target)
   └─ Unemployed workers seek jobs at firms hiring
   └─ Matching: workers accept if wage ≥ reservation_wage

3. WAGE PAYMENT PHASE
   └─ Firms pay wages to employees
   └─ Household income = wages (or 0 if unemployed)
   └─ Firm cash decreases by wage bill

4. CONSUMPTION PHASE
   └─ Each household calculates consumption = mpc * income + (1-mpc) * (small_wealth_draw)
   └─ Consumption bounded by wealth + income (can't go negative)
   └─ Households "shop" — demand allocated across firms (proportional to price attractiveness)

5. SALES & REVENUE PHASE
   └─ Aggregate demand allocated to firms
   └─ Firm revenue = min(demand for firm, firm output) * price
   └─ Unsold goods → inventory (with depreciation)

6. PROFIT CALCULATION
   └─ Firm profit = revenue - wage_bill - other_costs
   └─ Firm cash += profit
   └─ Negative cash triggers insolvency check

7. FIRM DYNAMICS (end of step)
   └─ Insolvent firms (cash < 0 for N periods) → bankruptcy
   └─ Bankruptcies: workers laid off, assets liquidated
   └─ New firm entry if conditions favorable (spare labor, profitable incumbents)

8. DATA COLLECTION
   └─ Log all metrics for this step
```

### 1.3 Key Behavioral Rules

#### Household Consumption
```julia
function calculate_consumption(h::Household, params::EconomyParams)
    # Base consumption from income
    income_consumption = h.mpc * h.income
    
    # Small wealth drawdown if unemployed
    if !h.employed && h.wealth > 0
        wealth_draw = min(params.wealth_drawdown_rate * h.wealth, h.wealth)
    else
        wealth_draw = 0.0
    end
    
    # Total consumption (can't exceed available resources)
    available = h.income + h.wealth
    consumption = min(income_consumption + wealth_draw, available)
    
    return max(consumption, 0.0)  # Floor at zero
end
```

#### Firm Labor Demand
```julia
function update_target_employees(f::Firm, params::EconomyParams)
    # Desired output based on sales vs inventory
    if f.inventory > f.sales * params.inventory_target_months
        # Too much inventory, reduce production
        desired_output = f.sales * 0.9
    elseif f.inventory < f.sales * params.inventory_min_months
        # Need more inventory, increase production
        desired_output = f.sales * 1.1
    else
        # Stable
        desired_output = f.sales
    end
    
    # Convert to employees needed
    f.target_employees = ceil(Int, desired_output / f.productivity)
    
    # Floor: can't go below 1 employee
    f.target_employees = max(f.target_employees, 1)
end
```

#### Firm Pricing (Phase 4 adds competition)
```julia
function set_price(f::Firm, params::EconomyParams)
    # Marginal cost = wage / productivity
    mc = f.wage_offer / f.productivity
    
    # Price = MC * (1 + markup)
    f.price = mc * (1 + f.markup)
end
```

#### Market Clearing (Demand Allocation)
```julia
function allocate_demand(firms::Vector{Firm}, total_demand::Float64)
    # Logit model: probability inversely related to price
    prices = [f.price for f in firms]
    min_price = minimum(prices)
    
    # Attractiveness = exp(-β * (price - min_price))
    β = 1.0  # Price sensitivity
    attractiveness = [exp(-β * (p - min_price)) for p in prices]
    total_attract = sum(attractiveness)
    
    # Allocate demand proportionally
    for (i, f) in enumerate(firms)
        share = attractiveness[i] / total_attract
        f.demand = total_demand * share
    end
end
```

---

## 2. Implementation Phases

### Phase 1: Minimal Viable Economy (2-3 days)

**Goal:** Households work, earn wages, spend. Firms produce, sell, pay wages. Circular flow works.

**What to build:**
```
src/
├── EconSim.jl          # Module definition
├── types.jl            # Household, Firm structs
├── params.jl           # EconomyParams struct with defaults
├── initialize.jl       # Create initial households and firms
├── step.jl             # Main simulation step function
├── households.jl       # Household behaviors
├── firms.jl            # Firm behaviors
├── markets.jl          # Labor and goods market clearing
└── metrics.jl          # Data collection functions
```

**Entities:**
- Households (100-500 to start)
- Firms (10-50 to start)
- NO bank, NO government

**Simplifications:**
- All firms identical (same productivity, same markup)
- No firm entry/exit yet
- No savings interest
- No inventory (sell everything produced)
- Fixed wages (no negotiation)

**Success criteria:**
- GDP roughly constant over 100 steps
- Employment ~95% (near full)
- No explosions (GDP → ∞) or collapses (GDP → 0)

**Implementation details:**

```julia
# types.jl
@kwdef mutable struct Household
    id::Int
    wealth::Float64 = 100.0
    income::Float64 = 0.0
    consumption::Float64 = 0.0
    employed::Bool = true
    employer_id::Union{Int, Nothing} = nothing
    wage::Float64 = 0.0
    mpc::Float64 = 0.8  # Marginal propensity to consume
end

@kwdef mutable struct Firm
    id::Int
    cash::Float64 = 1000.0
    revenue::Float64 = 0.0
    costs::Float64 = 0.0
    profit::Float64 = 0.0
    employees::Vector{Int} = Int[]
    wage_offer::Float64 = 10.0
    price::Float64 = 1.0
    productivity::Float64 = 1.0
    markup::Float64 = 0.2
    sales::Float64 = 0.0
end

@kwdef struct EconomyParams
    n_households::Int = 200
    n_firms::Int = 20
    initial_wealth::Float64 = 100.0
    initial_firm_cash::Float64 = 1000.0
    base_wage::Float64 = 10.0
    base_productivity::Float64 = 1.0
    base_markup::Float64 = 0.2
    mpc_mean::Float64 = 0.8
    mpc_std::Float64 = 0.1
end
```

```julia
# initialize.jl
using Random

function initialize_economy(params::EconomyParams, rng::AbstractRNG)
    # Create households
    households = [
        Household(
            id = i,
            wealth = params.initial_wealth,
            mpc = clamp(params.mpc_mean + randn(rng) * params.mpc_std, 0.5, 0.95)
        )
        for i in 1:params.n_households
    ]
    
    # Create firms
    firms = [
        Firm(
            id = i,
            cash = params.initial_firm_cash,
            wage_offer = params.base_wage,
            productivity = params.base_productivity,
            markup = params.base_markup
        )
        for i in 1:params.n_firms
    ]
    
    # Initial assignment: distribute workers evenly
    workers_per_firm = params.n_households ÷ params.n_firms
    for (i, h) in enumerate(households)
        firm_idx = ((i - 1) ÷ workers_per_firm) + 1
        firm_idx = min(firm_idx, params.n_firms)  # Handle remainder
        
        h.employed = true
        h.employer_id = firm_idx
        h.wage = firms[firm_idx].wage_offer
        push!(firms[firm_idx].employees, h.id)
    end
    
    return households, firms
end
```

### Phase 2: Add Firm Dynamics (2 days)

**Goal:** Firms can go bankrupt. New firms can enter. Economy adjusts.

**What to add:**
- Firm bankruptcy (cash < 0 for 3+ consecutive periods)
- Firm entry (when avg profit margin > threshold AND unemployed workers available)
- Inventory tracking
- Firing/hiring based on inventory levels

**New parameters:**
```julia
@kwdef struct EconomyParams
    # ... existing ...
    
    # Firm dynamics
    bankruptcy_threshold::Int = 3        # Months of insolvency before exit
    entry_profit_threshold::Float64 = 0.1  # Avg margin needed for new entry
    entry_labor_threshold::Float64 = 0.05  # Min unemployment for entry
    inventory_target_months::Float64 = 1.0
    inventory_depreciation::Float64 = 0.1  # 10% of inventory spoils per month
end
```

**Success criteria:**
- Economy survives firm failures (workers find new jobs)
- New firms enter when profitable
- Long-run employment still ~90-95%

### Phase 3: Add Government (3 days)

**Goal:** Taxes and transfers. Unemployment benefits. Prepare for UBI.

**What to add:**
- Government entity
- Income tax on wages
- Corporate tax on profits
- Unemployment benefit (% of avg wage)
- Government spending (exogenous for now)

**Government behavior:**
```julia
@kwdef mutable struct Government
    tax_revenue::Float64 = 0.0
    spending::Float64 = 0.0
    deficit::Float64 = 0.0
    debt::Float64 = 0.0
    
    income_tax_rate::Float64 = 0.2
    corporate_tax_rate::Float64 = 0.2
    unemployment_benefit_rate::Float64 = 0.4  # 40% of avg wage
end

function government_step!(gov::Government, households, firms, params)
    # Collect income tax
    wages = sum(h.wage for h in households if h.employed)
    income_tax = wages * gov.income_tax_rate
    
    # Collect corporate tax
    profits = sum(max(f.profit, 0) for f in firms)
    corporate_tax = profits * gov.corporate_tax_rate
    
    gov.tax_revenue = income_tax + corporate_tax
    
    # Pay unemployment benefits
    avg_wage = wages / max(count(h.employed for h in households), 1)
    n_unemployed = count(!h.employed for h in households)
    unemployment_spending = n_unemployed * avg_wage * gov.unemployment_benefit_rate
    
    gov.spending = unemployment_spending
    gov.deficit = gov.spending - gov.tax_revenue
    gov.debt += gov.deficit
    
    # Transfer benefits to unemployed
    for h in households
        if !h.employed
            h.income += avg_wage * gov.unemployment_benefit_rate
        end
    end
end
```

**Success criteria:**
- Tax revenue realistic (15-25% of GDP)
- Unemployment benefits provide income floor
- Government debt grows moderately during recessions

### Phase 4: Add Competition Dynamics (3-4 days)

**Goal:** Firms compete on price. Margins compress. The profit squeeze emerges.

**What to add:**
- Dynamic markup adjustment (based on market share changes)
- Marginal cost calculation
- Price → MC as competition intensifies
- Profit margin tracking

**Competition mechanism:**
```julia
function update_markup!(f::Firm, market_share_change::Float64, params::EconomyParams)
    # If gaining share, probe higher markup
    # If losing share, cut markup to regain
    
    adjustment = params.markup_adjustment_speed * market_share_change
    f.markup = clamp(f.markup + adjustment, params.min_markup, params.max_markup)
end

# In demand allocation, track market share
function step_goods_market!(firms, total_demand, params)
    # Calculate current shares
    old_shares = Dict(f.id => f.sales / max(sum(g.sales for g in firms), 1) for f in firms)
    
    # Allocate new demand based on prices
    allocate_demand!(firms, total_demand, params)
    
    # Execute sales
    for f in firms
        f.sales = min(f.demand, f.output)
        f.revenue = f.sales * f.price
    end
    
    # Calculate new shares and update markups
    total_sales = max(sum(f.sales for f in firms), 1)
    for f in firms
        new_share = f.sales / total_sales
        old_share = get(old_shares, f.id, 0.0)
        update_markup!(f, new_share - old_share, params)
    end
end
```

**Success criteria:**
- When firms are similar, markups converge toward minimum
- Price dispersion decreases over time
- Profit margins visibly compress in logs

### Phase 5: Add Sectors (4-5 days)

**Goal:** Differentiate knowledge work, physical services, hybrid.

**What to add:**
- Sector attribute for firms and households
- Sector-specific AI replaceability
- Cross-sector labor mobility (with friction)
- Sector-specific demand

**Sector model:**
```julia
@enum Sector KNOWLEDGE PHYSICAL HYBRID

@kwdef struct SectorParams
    ai_replaceability::Float64  # 0.0 - 1.0
    labor_share::Float64        # Initial share of workforce
    demand_share::Float64       # Share of consumption
    mobility_in::Float64        # How easy to enter this sector
end

const SECTOR_DEFAULTS = Dict(
    KNOWLEDGE => SectorParams(1.0, 0.3, 0.3, 0.2),   # High AI impact, hard to enter
    PHYSICAL  => SectorParams(0.2, 0.4, 0.4, 0.8),   # Low AI impact, easy to enter
    HYBRID    => SectorParams(0.6, 0.3, 0.3, 0.5),   # Medium
)
```

**Success criteria:**
- Sectors have different employment dynamics
- Workers can move between sectors (with delays)
- Physical sector absorbs some knowledge layoffs

### Phase 6: Add AI Disruption (4-5 days)

**Goal:** Model AI adoption and its effects.

**What to add:**
- AI adoption decision for firms
- Productivity boost from AI (configurable, e.g., 4x)
- Labor reduction from AI (based on sector replaceability)
- AI-native firm entry (spawns with minimal workers)
- The demand spiral in full effect

**AI adoption:**
```julia
function consider_ai_adoption!(f::Firm, params::AIParams)
    if f.has_ai
        return  # Already adopted
    end
    
    # Cost-benefit: AI costs upfront, saves on wages
    annual_wage_bill = length(f.employees) * f.wage_offer * 12
    potential_savings = annual_wage_bill * f.sector.ai_replaceability
    
    if potential_savings > params.ai_adoption_cost * params.adoption_threshold
        adopt_ai!(f, params)
    end
end

function adopt_ai!(f::Firm, params::AIParams)
    f.has_ai = true
    f.productivity *= params.productivity_multiplier  # e.g., 4x
    
    # Reduce labor need
    reduction = f.sector.ai_replaceability
    new_target = ceil(Int, length(f.employees) * (1 - reduction))
    f.target_employees = max(new_target, 1)  # Keep at least 1
end
```

**Success criteria:**
- AI adoption triggers visible unemployment spike
- Demand spiral is observable (consumption drops → revenue drops → more layoffs)
- Economy finds new (lower) equilibrium OR collapses (depending on parameters)

---

## 3. Stability Criteria

### 3.1 Metrics and Acceptable Ranges

| Metric | Healthy Range | Warning Range | Critical |
|--------|---------------|---------------|----------|
| Unemployment Rate | 3% - 8% | 8% - 15% | > 15% or < 2% |
| Inflation (YoY) | 0% - 5% | 5% - 10% or negative | > 10% or < -5% |
| GDP Growth (YoY) | -2% to +5% | -5% to +8% | < -10% or > 15% |
| Avg Firm Profit Margin | 5% - 25% | 2% - 5% or > 30% | < 0% (system-wide losses) |
| Household Savings Rate | 5% - 20% | 0% - 5% or > 30% | Negative (dissaving) |
| Firm Bankruptcy Rate | < 5%/year | 5% - 15%/year | > 20%/year |
| Wage Share of GDP | 50% - 70% | 40% - 50% | < 30% |

### 3.2 Stability Test Protocol

```julia
function check_stability(metrics::SimulationMetrics)
    issues = String[]
    
    # Check each metric
    if metrics.unemployment_rate > 0.15
        push!(issues, "CRITICAL: Unemployment > 15%")
    elseif metrics.unemployment_rate < 0.02
        push!(issues, "WARNING: Unemployment < 2% (overheating?)")
    end
    
    if metrics.gdp_growth < -0.10
        push!(issues, "CRITICAL: GDP collapsed > 10%")
    elseif metrics.gdp_growth > 0.15
        push!(issues, "WARNING: GDP growing > 15% (explosion?)")
    end
    
    if metrics.avg_profit_margin < 0
        push!(issues, "CRITICAL: System-wide losses")
    end
    
    if metrics.total_firm_cash < 0
        push!(issues, "CRITICAL: Aggregate firm cash negative")
    end
    
    return issues
end
```

### 3.3 Failure Modes to Watch

1. **Explosion (GDP → ∞)**
   - Cause: Positive feedback not bounded
   - Symptom: Exponential growth in money supply
   - Fix: Ensure consumption ≤ income + wealth

2. **Collapse (GDP → 0)**
   - Cause: Demand spiral with no floor
   - Symptom: All firms fail, all workers unemployed
   - Fix: Ensure unemployment benefits, firm entry conditions

3. **Wage-Price Spiral**
   - Cause: Wages and prices chase each other up
   - Symptom: Hyperinflation
   - Fix: Markup adjustment bounded, wage stickiness

4. **Deflation Death Spiral**
   - Cause: Falling prices → delayed consumption → more falling prices
   - Symptom: Persistent negative inflation, rising unemployment
   - Fix: Government spending as automatic stabilizer

5. **Oscillations**
   - Cause: Overreaction in hiring/firing, markup adjustment too fast
   - Symptom: Wild swings in employment, prices
   - Fix: Damping parameters, slower adjustment

---

## 4. Testing Protocol

### 4.1 Batch Simulation Script

```julia
# scripts/batch_test.jl

using EconSim
using Random
using DataFrames
using CSV

function run_batch(n_runs::Int, n_steps::Int, params::EconomyParams)
    results = DataFrame[]
    
    for run in 1:n_runs
        println("Run $run/$n_runs...")
        rng = MersenneTwister(run)  # Reproducible
        
        try
            metrics = simulate(params, n_steps, rng)
            metrics[!, :run_id] .= run
            push!(results, metrics)
        catch e
            println("  Run $run FAILED: $e")
        end
    end
    
    all_results = vcat(results...)
    return all_results
end

# Default test
params = EconomyParams()
results = run_batch(100, 600, params)  # 100 runs, 50 years (600 months)
CSV.write("results/batch_$(now()).csv", results)
```

### 4.2 What to Measure and Log

**Per-step metrics (always log):**
```julia
@kwdef struct StepMetrics
    step::Int
    
    # Aggregates
    gdp::Float64                    # Total output value
    aggregate_consumption::Float64
    aggregate_investment::Float64   # (Phase 2+)
    
    # Labor market
    n_employed::Int
    n_unemployed::Int
    unemployment_rate::Float64
    avg_wage::Float64
    total_wage_bill::Float64
    
    # Firm sector
    n_firms::Int
    n_bankruptcies::Int
    n_new_firms::Int
    avg_profit_margin::Float64
    total_profits::Float64
    total_firm_cash::Float64
    avg_price::Float64
    avg_markup::Float64
    
    # Households
    avg_household_wealth::Float64
    total_consumption::Float64
    savings_rate::Float64
    gini_wealth::Float64
    
    # Government (Phase 3+)
    tax_revenue::Float64
    gov_spending::Float64
    gov_deficit::Float64
    gov_debt::Float64
    
    # Derived
    inflation_monthly::Float64
    gdp_growth_monthly::Float64
end
```

**Summary metrics (per run):**
```julia
@kwdef struct RunSummary
    run_id::Int
    completed_steps::Int
    final_gdp::Float64
    final_unemployment::Float64
    avg_unemployment::Float64
    max_unemployment::Float64
    avg_inflation::Float64
    total_bankruptcies::Int
    crashed::Bool
    crash_reason::String
end
```

### 4.3 Diagnosing Problems

**Problem: Economy explodes (GDP → ∞)**
```
Checklist:
□ Is consumption bounded by income + wealth?
□ Are wages bounded?
□ Is markup bounded?
□ Is firm entry rate bounded?
□ Check: log(GDP) over time - should be linear if healthy
```

**Problem: Economy collapses (GDP → 0)**
```
Checklist:
□ Are unemployment benefits flowing?
□ Can new firms enter during downturn?
□ Do households have savings buffer?
□ Check: consumption/income ratio - should be < 1
□ Check: firm exit rate - should be < entry rate long-run
```

**Problem: Wild oscillations**
```
Checklist:
□ Is markup adjustment speed < 0.1?
□ Is hiring/firing gradual (not all-at-once)?
□ Are households smoothing consumption?
□ Check: autocorrelation of employment - should be high
```

### 4.4 Iterative Refinement Loop

```
┌─────────────────────────────────────────────────────────────────┐
│                    REFINEMENT LOOP                              │
└─────────────────────────────────────────────────────────────────┘

1. RUN BATCH
   └─ 100 simulations, 600 steps each
   └─ Different random seeds

2. ANALYZE RESULTS
   └─ What % of runs completed?
   └─ What % stayed in healthy ranges?
   └─ What were the failure modes?

3. DIAGNOSE FAILURES
   └─ Plot failing runs step-by-step
   └─ Identify the divergence point
   └─ Check behavioral rules at that point

4. ADJUST PARAMETERS
   └─ ONE parameter at a time
   └─ Small adjustments (10-20%)
   └─ Re-run batch

5. VALIDATE FIX
   └─ Did failure rate decrease?
   └─ Did it create new problems?
   └─ Check that healthy runs still healthy

6. DOCUMENT
   └─ What parameter changed
   └─ Why it was changed
   └─ Before/after metrics

REPEAT until:
   - 95%+ runs complete without crash
   - 80%+ runs stay in healthy ranges
   - No systematic drift (GDP, employment stable over 50 years)
```

---

## 5. File Structure

```
beforeit-sim/
├── Project.toml                 # Julia project definition
├── Manifest.toml                # Locked dependencies
├── README.md                    # Project overview
├── IMPLEMENTATION_PLAN.md       # This document
├── SIMULATION_SPEC.md           # Original specification
├── GEMINI_BRAINSTORM.md         # Design insights
├── MODEL_MAP.md                 # Entity diagrams
│
├── src/
│   ├── EconSim.jl               # Main module
│   ├── types.jl                 # Household, Firm, Government, Bank structs
│   ├── params.jl                # EconomyParams, AIParams, etc.
│   ├── initialize.jl            # Economy initialization
│   ├── step.jl                  # Main simulation step orchestration
│   ├── households.jl            # Household behaviors
│   ├── firms.jl                 # Firm behaviors (production, pricing, hiring)
│   ├── markets.jl               # Labor and goods market clearing
│   ├── government.jl            # Taxes, transfers, fiscal policy (Phase 3+)
│   ├── bank.jl                  # Credit, interest, loans (Phase 2+)
│   ├── ai.jl                    # AI adoption, productivity (Phase 6)
│   ├── sectors.jl               # Sector definitions (Phase 5)
│   ├── metrics.jl               # Data collection, StepMetrics struct
│   └── utils.jl                 # Gini calculation, helpers
│
├── scripts/
│   ├── run_single.jl            # Run one simulation, plot results
│   ├── run_batch.jl             # Run batch for stability testing
│   ├── analyze_batch.jl         # Post-process batch results
│   ├── parameter_sweep.jl       # Vary one parameter, measure outcomes
│   └── compare_scenarios.jl     # No-AI vs AI vs AI+UBI scenarios
│
├── test/
│   ├── runtests.jl              # Test runner
│   ├── test_types.jl            # Unit tests for structs
│   ├── test_households.jl       # Household behavior tests
│   ├── test_firms.jl            # Firm behavior tests
│   ├── test_markets.jl          # Market clearing tests
│   └── test_stability.jl        # Integration tests for stability
│
├── notebooks/                   # Jupyter/Pluto notebooks
│   ├── 01_explore_basics.jl     # Interactive exploration
│   ├── 02_stability_analysis.jl
│   └── 03_visualizations.jl
│
├── results/                     # Output data (gitignored)
│   ├── batch_runs/
│   └── plots/
│
└── docs/                        # Additional documentation
    ├── parameter_guide.md       # What each parameter does
    └── troubleshooting.md       # Common issues and fixes
```

---

## 6. Quick Start Commands

### Setup
```bash
cd ~/repos/exzackley/beforeit-sim
julia --project=.

# In Julia REPL:
] instantiate  # Install dependencies
```

### Run Single Simulation
```julia
using EconSim
params = EconomyParams()
results = simulate(params, 600)  # 50 years
plot_results(results)
```

### Run Batch Test
```bash
julia --project=. scripts/run_batch.jl --runs=100 --steps=600
```

### Run Tests
```bash
julia --project=. -e 'using Pkg; Pkg.test()'
```

---

## 7. Dependencies

```toml
# Project.toml
[deps]
Agents = "..."           # Agent-based modeling (if using ABM framework)
DataFrames = "..."       # Data storage
CSV = "..."              # Data export
Plots = "..."            # Visualization
StatsBase = "..."        # Statistics (Gini, etc.)
Random = "..."           # RNG
Distributions = "..."    # Statistical distributions
ProgressMeter = "..."    # Progress bars for batch runs
```

Note: We may use **Agents.jl** or build our own simple loop. Agents.jl provides scheduling and data collection but adds complexity. For Phase 1, a simple loop is fine.

---

## 8. Phase 1 Validation Checklist

Before moving to Phase 2, confirm:

- [ ] 100 runs complete without crash (600 steps each)
- [ ] Final unemployment between 3-10% for 80%+ of runs
- [ ] GDP roughly stable (no systematic drift up or down)
- [ ] Wage share of GDP between 50-70%
- [ ] No firm accumulates infinite cash
- [ ] No household goes deeply negative wealth
- [ ] Total consumption ≈ total wages (circular flow balanced)

---

## 9. Notes on Agents.jl vs Custom Loop

### Option A: Use Agents.jl
**Pros:**
- Built-in schedulers (random activation, by-type, etc.)
- Data collection utilities
- Visualization helpers
- Community support

**Cons:**
- Learning curve
- May over-engineer for our needs
- Some overhead

### Option B: Custom Loop
**Pros:**
- Full control
- Simpler to debug
- Faster development initially

**Cons:**
- Need to build data collection ourselves
- No scheduling abstractions

**Recommendation:** Start with custom loop for Phase 1. Consider Agents.jl for Phase 5+ when agent heterogeneity increases.

---

## 10. Success Metrics for the Project

The simulation succeeds when it can:

1. **Run stably for 50+ simulated years** without intervention
2. **Show the demand spiral** when AI adoption spikes unemployment
3. **Demonstrate profit squeeze** as competition drives margins to zero
4. **Compare policy scenarios:**
   - Baseline (no intervention) → collapse or high unemployment equilibrium
   - UBI funded by corporate tax → insufficient as tax base erodes
   - UBI funded by money creation → works but inflation visible
   - Public AI services → works cleanly
5. **Produce compelling visualizations** that tell the story

---

*This plan is designed to be executed incrementally. Each phase should be stable before moving on. Total estimated time: 3-4 weeks of focused work.*
