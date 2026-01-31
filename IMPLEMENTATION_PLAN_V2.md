# AI Economic Transition Simulator — Implementation Plan V2

*Revised plan incorporating Gemini's critical feedback and new features*

**Goal:** Build a simulation that can:
1. Run stably for 50+ simulated years without collapsing or exploding
2. Demonstrate the demand spiral (unemployment → less spending → more unemployment)
3. Show competition dynamics (prices → marginal cost, profits → 0)
4. Test policy interventions (taxes, UBI, LLM-controlled monetary/fiscal policy)
5. Model banks as special firms with credit dynamics

**Philosophy:** Start with a robust foundation. Phase 1 must be stable before adding complexity.

---

## Critical Changes from V1 (Addressing Gemini's Critique)

| Issue | V1 Problem | V2 Solution |
|-------|-----------|-------------|
| Hiring volatility | Based on last period only | 6-month exponential moving average |
| No buffers | No inventory | Firms hold 1-3 months inventory |
| Liquidity starvation | No bank until Phase 2 | Simple central bank in Phase 1 |
| Market clearing undefined | Vague "allocation" | Explicit rationing mechanism |
| Initial state undefined | Just "distribute evenly" | Formal initialization with equilibrium check |
| Static wages | Fixed wages forever | Wage dynamics based on labor market tightness |
| Pro-cyclical spirals | No dampeners | Multiple automatic stabilizers |

---

## 1. Architecture Specification

### 1.1 Core Entities (Phase 1)

```
┌─────────────────────────────────────────────────────────────────────────────┐
│                         PHASE 1 ENTITY MODEL (ROBUST)                       │
└─────────────────────────────────────────────────────────────────────────────┘

┌──────────────────────────────────────┐
│             HOUSEHOLD                │
├──────────────────────────────────────┤
│ id::Int                              │
│ wealth::Float64          # Savings   │
│ deposits::Float64        # Bank deposits (earns interest) │
│ income::Float64          # This step │
│ consumption::Float64     # This step │
│ employed::Bool                       │
│ employer_id::Union{Int, Nothing}     │
│ wage::Float64            # Current wage if employed │
│ reservation_wage::Float64 # Minimum acceptable wage │
│ mpc::Float64             # Marginal propensity to consume (0.6-0.9) │
│ sector_skills::Vector{Sector} # Which sectors can work in │
│ months_unemployed::Int   # For reservation wage decay │
└──────────────────────────────────────┘

┌──────────────────────────────────────┐
│               FIRM                   │
├──────────────────────────────────────┤
│ id::Int                              │
│ cash::Float64            # Liquid assets │
│ revenue::Float64         # This step │
│ costs::Float64           # This step │
│ profit::Float64          # This step │
│ employees::Vector{Int}   # Household IDs │
│ target_employees::Int    # Desired headcount │
│ wage_offer::Float64      # What firm pays │
│ price::Float64           # Per unit output │
│ productivity::Float64    # Output per worker │
│ markup::Float64          # Price = MC * (1 + markup) │
│ inventory::Float64       # Unsold goods (BUFFER) │
│ sales::Float64           # Units sold this step │
│ sales_history::Vector{Float64} # Last N periods (SMOOTHING) │
│ expected_demand::Float64 # Moving average of sales │
│ age::Int                 # Steps since founding │
│ months_insolvent::Int    # Consecutive negative cash periods │
│ loan_balance::Float64    # Debt to bank │
│ interest_due::Float64    # This period's interest payment │
└──────────────────────────────────────┘

┌──────────────────────────────────────┐
│          CENTRAL BANK                │  (Phase 1 - Simple)
├──────────────────────────────────────┤
│ reserves::Float64        # Monetary base │
│ loans_outstanding::Float64 # Total firm loans │
│ base_interest_rate::Float64 # Policy rate │
│ deposit_rate::Float64    # Rate paid on deposits │
│ lending_rate::Float64    # Rate charged on loans │
│ bad_debt::Float64        # Write-offs from bankruptcies │
│ money_supply::Float64    # M1 approximation │
└──────────────────────────────────────┘

┌──────────────────────────────────────┐
│        UNEMPLOYMENT FUND             │  (Phase 1 - Automatic Stabilizer)
├──────────────────────────────────────┤
│ balance::Float64         # Fund reserves │
│ benefit_rate::Float64    # % of average wage │
│ contribution_rate::Float64 # Payroll tax rate │
└──────────────────────────────────────┘
```

### 1.2 Extended Entities (Later Phases)

```
┌──────────────────────────────────────┐
│               BANK                   │  (Phase 2 - Banks as Firms)
├──────────────────────────────────────┤
│ id::Int                              │
│ capital::Float64         # Equity capital │
│ deposits::Float64        # Liabilities to households │
│ loans::Dict{Int, Loan}   # Firm loans outstanding │
│ reserves::Float64        # Central bank reserves │
│ deposit_rate::Float64    # Rate paid to depositors │
│ lending_rate::Float64    # Rate charged on loans │
│ reserve_ratio::Float64   # Required reserves │
│ capital_ratio::Float64   # Capital adequacy │
│ bad_debt::Float64        # Non-performing loans │
│ insolvent::Bool          # If capital < 0 │
└──────────────────────────────────────┘

┌──────────────────────────────────────┐
│               LOAN                   │  (Phase 2)
├──────────────────────────────────────┤
│ principal::Float64                   │
│ interest_rate::Float64               │
│ remaining_term::Int      # Months left │
│ monthly_payment::Float64             │
│ borrower_id::Int                     │
│ collateral::Float64                  │
│ is_delinquent::Bool                  │
└──────────────────────────────────────┘

┌──────────────────────────────────────┐
│            GOVERNMENT                │  (Phase 3)
├──────────────────────────────────────┤
│ tax_revenue::Float64                 │
│ spending::Float64                    │
│ deficit::Float64                     │
│ debt::Float64                        │
│ income_tax_rate::Float64             │
│ corporate_tax_rate::Float64          │
│ consumption_tax_rate::Float64        │
│ ubi_per_person::Float64              │
│ stimulus_contracts::Vector{Contract} │
└──────────────────────────────────────┘

┌──────────────────────────────────────┐
│          LLM_POLICYMAKER             │  (Phase 3)
├──────────────────────────────────────┤
│ role::PolicyRole         # CENTRAL_BANK | FISCAL │
│ model::String            # LLM model to use │
│ observation_window::Int  # How many periods to observe │
│ action_cooldown::Int     # Min periods between actions │
│ last_action_step::Int                │
│ action_history::Vector{PolicyAction} │
│ target_inflation::Float64            │
│ target_unemployment::Float64         │
│ max_rate_change::Float64 # Per-period limit │
│ max_tax_change::Float64  # Per-period limit │
└──────────────────────────────────────┘
```

### 1.3 Time Step Sequence (Phase 1 — Robust)

Each simulation step represents **1 month**. Order matters critically.

```
STEP t:

1. OBSERVATION PHASE (new)
   └─ Collect last period's metrics
   └─ Calculate inflation, unemployment, GDP growth
   └─ Feed to LLM policymakers (Phase 3+)

2. POLICY DECISION PHASE (Phase 3+)
   └─ LLM Central Bank decides interest rate adjustment
   └─ LLM Fiscal Authority decides stimulus/tax changes
   └─ Policy changes take effect

3. CREDIT PHASE (new)
   └─ Firms with cash < wage_bill can request loans
   └─ Bank evaluates creditworthiness (cash flow, collateral)
   └─ Approved loans increase firm cash
   └─ Interest payments calculated

4. PRODUCTION PHASE
   └─ Each firm calculates output = Σ(employee productivity)
   └─ Output goes to inventory (not sold yet)
   └─ Firms set prices based on costs + markup

5. WAGE DYNAMICS PHASE (new)
   └─ Calculate labor market tightness = vacancies / unemployed
   └─ Firms adjust wage_offer based on tightness and competition
   └─ Workers adjust reservation_wage based on unemployment duration

6. LABOR MARKET PHASE
   └─ Firms calculate expected_demand = EMA(sales_history, α=0.3)
   └─ Target employees = expected_demand / productivity
   └─ Apply smoothing: target = 0.7*old_target + 0.3*new_target
   └─ Firms fire if employees > target (gradual: max 10% per month)
   └─ Unemployed workers seek jobs at firms hiring
   └─ Matching: workers accept if wage ≥ reservation_wage

7. WAGE PAYMENT PHASE
   └─ Firms pay wages to employees
   └─ Firms pay interest on loans
   └─ Household income = wages + deposit interest + unemployment benefit
   └─ Firm cash decreases by wage bill + interest

8. CONSUMPTION PHASE
   └─ Households calculate desired consumption
   └─ Consumption smoothing: C = mpc * permanent_income + buffer
   └─ Unemployed draw from savings (wealth buffer)
   └─ Total demand = Σ(household consumption)

9. MARKET CLEARING PHASE (new - explicit mechanism)
   └─ Allocate demand to firms using price-weighted logit model
   └─ If demand > supply: RATIONING (proportional to supply)
   └─ If supply > demand: Unsold goods → inventory
   └─ Execute transactions: money flows HH → Firm

10. INVENTORY MANAGEMENT PHASE (new)
    └─ Inventory accumulates unsold goods
    └─ Depreciation: inventory *= (1 - depreciation_rate)
    └─ If inventory > 3 months sales: cut production
    └─ If inventory < 1 month sales: increase production

11. PROFIT & FINANCIAL PHASE
    └─ Firm profit = revenue - wage_bill - interest - depreciation
    └─ Firm cash += profit (can go negative)
    └─ Pay down loans if cash sufficient
    └─ Track months_insolvent

12. FIRM DYNAMICS PHASE
    └─ Insolvent firms (cash < 0 for 3+ periods) → bankruptcy
    └─ Bankruptcy: workers laid off, loans written off, assets liquidated
    └─ New firm entry if: avg_profit > threshold AND unemployment > 5%
    └─ New firms get startup loans from bank

13. STABILIZER PHASE
    └─ Unemployment fund collects payroll contributions
    └─ Unemployment fund pays benefits to unemployed
    └─ If fund depleted, central bank provides backstop

14. DATA COLLECTION PHASE
    └─ Log all metrics for this step
    └─ Check stability criteria
    └─ Record for LLM policymaker observation
```

---

## 2. Critical Mechanisms (Addressing Gemini's Critique)

### 2.1 Inventory System (Buffer Against Shocks)

```julia
@kwdef mutable struct InventoryParams
    target_months::Float64 = 2.0      # Desired inventory = 2 months of sales
    min_months::Float64 = 0.5         # Below this, urgently increase production
    max_months::Float64 = 4.0         # Above this, urgently cut production
    depreciation_rate::Float64 = 0.02 # 2% spoilage/obsolescence per month
    production_adjustment_speed::Float64 = 0.2  # Max 20% change per period
end

function update_production_target!(f::Firm, params::InventoryParams)
    # Calculate inventory coverage
    avg_sales = mean(f.sales_history)
    months_coverage = avg_sales > 0 ? f.inventory / avg_sales : params.target_months
    
    # Determine adjustment
    if months_coverage < params.min_months
        # Urgent: increase production significantly
        adjustment = params.production_adjustment_speed * 1.5
    elseif months_coverage < params.target_months
        # Gradual increase
        gap = (params.target_months - months_coverage) / params.target_months
        adjustment = params.production_adjustment_speed * gap
    elseif months_coverage > params.max_months
        # Urgent: cut production
        adjustment = -params.production_adjustment_speed * 1.5
    elseif months_coverage > params.target_months
        # Gradual decrease
        gap = (months_coverage - params.target_months) / params.target_months
        adjustment = -params.production_adjustment_speed * gap
    else
        adjustment = 0.0
    end
    
    # Apply adjustment to target employees (bounded)
    new_target = f.target_employees * (1 + adjustment)
    f.target_employees = clamp(round(Int, new_target), 1, f.target_employees * 2)
end
```

### 2.2 Demand Forecasting (Moving Average)

```julia
const SALES_HISTORY_LENGTH = 6  # 6 months of history

function update_expected_demand!(f::Firm)
    # Add current sales to history
    push!(f.sales_history, f.sales)
    if length(f.sales_history) > SALES_HISTORY_LENGTH
        popfirst!(f.sales_history)
    end
    
    # Exponential moving average (recent periods weighted more)
    α = 0.3  # Smoothing factor
    if length(f.sales_history) == 1
        f.expected_demand = f.sales_history[1]
    else
        # EMA: newer observations weighted more heavily
        weights = [α * (1-α)^(length(f.sales_history)-i) for i in 1:length(f.sales_history)]
        weights ./= sum(weights)  # Normalize
        f.expected_demand = sum(f.sales_history .* weights)
    end
end

function calculate_target_employees(f::Firm, params::EconomyParams)
    # Based on expected demand, not last period
    desired_output = f.expected_demand * (1 + params.output_buffer)
    raw_target = ceil(Int, desired_output / f.productivity)
    
    # Smooth adjustment: can only change by 20% per period max
    max_change = max(1, round(Int, f.target_employees * 0.2))
    if raw_target > f.target_employees
        return min(raw_target, f.target_employees + max_change)
    else
        return max(raw_target, f.target_employees - max_change, 1)
    end
end
```

### 2.3 Market Clearing Mechanism (Explicit)

```julia
"""
Market clearing with explicit rationing when supply ≠ demand.

Algorithm:
1. Calculate total supply (all firms' available inventory + production)
2. Calculate total demand (all households' desired consumption)
3. If demand > supply: ration proportionally (everyone gets less)
4. If supply > demand: allocate by price attractiveness
5. Execute transactions
"""
function clear_goods_market!(
    firms::Vector{Firm}, 
    households::Vector{Household},
    params::MarketParams
)
    # Step 1: Calculate total supply
    total_supply = sum(f.inventory + f.output for f in firms)
    
    # Step 2: Calculate total demand (in money terms)
    total_demand_money = sum(h.desired_consumption for h in households)
    
    # Step 3: Calculate average price for conversion
    avg_price = sum(f.price * (f.inventory + f.output) for f in firms) / total_supply
    total_demand_units = total_demand_money / avg_price
    
    # Step 4: Determine market clearing regime
    if total_demand_units > total_supply * 1.01  # Excess demand (>1% gap)
        # RATIONING: Everyone gets proportionally less
        rationing_factor = total_supply / total_demand_units
        
        for h in households
            h.actual_consumption = h.desired_consumption * rationing_factor
        end
        
        # Allocate supply to firms proportionally to their share
        for f in firms
            supply_share = (f.inventory + f.output) / total_supply
            f.sales = total_demand_units * supply_share
            f.revenue = f.sales * f.price
        end
        
    else  # Excess supply or equilibrium
        # PRICE COMPETITION: Allocate by attractiveness
        allocate_demand_by_price!(firms, total_demand_money, params)
        
        for h in households
            h.actual_consumption = h.desired_consumption  # Everyone gets what they want
        end
    end
    
    # Step 5: Update inventories
    for f in firms
        units_sold = f.sales
        # Sell from current output first, then inventory
        from_output = min(units_sold, f.output)
        from_inventory = units_sold - from_output
        f.inventory = max(0, f.inventory - from_inventory)
        # Add unsold output to inventory
        f.inventory += (f.output - from_output)
    end
    
    # Step 6: Money flows
    for h in households
        h.wealth -= h.actual_consumption
    end
end

function allocate_demand_by_price!(
    firms::Vector{Firm}, 
    total_demand::Float64,
    params::MarketParams
)
    # Logit model for demand allocation
    prices = [f.price for f in firms]
    min_price = minimum(prices)
    
    # Attractiveness inversely related to price
    # A = exp(-β * (p - p_min) / p_min)
    β = params.price_sensitivity  # Default 2.0
    attractiveness = [exp(-β * (p - min_price) / max(min_price, 0.01)) for p in prices]
    
    # Also weight by available supply (can't buy what doesn't exist)
    available = [f.inventory + f.output for f in firms]
    weighted_attract = attractiveness .* min.(available, total_demand ./ prices)
    
    total_attract = sum(weighted_attract)
    
    for (i, f) in enumerate(firms)
        if total_attract > 0
            share = weighted_attract[i] / total_attract
            demand_for_firm = total_demand * share / f.price  # Convert to units
            f.sales = min(demand_for_firm, f.inventory + f.output)  # Can't sell more than available
            f.revenue = f.sales * f.price
        else
            f.sales = 0.0
            f.revenue = 0.0
        end
    end
end
```

### 2.4 Wage Dynamics

```julia
"""
Wages adjust based on labor market conditions.
- Tight labor market (low unemployment) → wages rise
- Slack labor market (high unemployment) → wages fall (sticky downward)
- Workers' reservation wages decay with unemployment duration
"""
function update_wages!(
    firms::Vector{Firm}, 
    households::Vector{Household},
    params::WageParams
)
    # Calculate labor market tightness
    total_vacancies = sum(max(0, f.target_employees - length(f.employees)) for f in firms)
    total_unemployed = count(!h.employed for h in households)
    
    tightness = total_vacancies / max(total_unemployed, 1)
    
    # Average wage in economy
    total_wages = sum(h.wage for h in households if h.employed)
    n_employed = count(h.employed for h in households)
    avg_wage = n_employed > 0 ? total_wages / n_employed : params.base_wage
    
    # Firms adjust wage offers
    for f in firms
        if tightness > 1.0  # More vacancies than unemployed: tight market
            # Wage pressure upward
            adjustment = params.wage_adjustment_speed * (tightness - 1.0)
            adjustment = min(adjustment, params.max_wage_increase)
            f.wage_offer *= (1 + adjustment)
        elseif tightness < 0.5  # Very slack market
            # Downward pressure (but sticky)
            adjustment = params.wage_adjustment_speed * (0.5 - tightness) * params.downward_stickiness
            adjustment = min(adjustment, params.max_wage_decrease)
            f.wage_offer *= (1 - adjustment)
        end
        
        # Wage bounded by productivity (can't pay more than value produced)
        max_wage = f.price * f.productivity * 0.9  # 90% of revenue per worker
        f.wage_offer = clamp(f.wage_offer, params.min_wage, max_wage)
    end
    
    # Workers adjust reservation wages
    for h in households
        if h.employed
            h.months_unemployed = 0
            h.reservation_wage = h.wage * params.reservation_premium  # Want at least what they have
        else
            h.months_unemployed += 1
            # Reservation wage decays with unemployment duration
            decay = params.reservation_decay_rate * h.months_unemployed
            h.reservation_wage *= (1 - min(decay, 0.5))  # Don't go below 50% of original
            h.reservation_wage = max(h.reservation_wage, params.min_wage * 0.8)  # Floor
        end
    end
end

@kwdef struct WageParams
    base_wage::Float64 = 10.0
    min_wage::Float64 = 5.0
    wage_adjustment_speed::Float64 = 0.05   # 5% max adjustment per period
    max_wage_increase::Float64 = 0.10       # 10% cap on increases
    max_wage_decrease::Float64 = 0.03       # 3% cap on decreases (sticky downward)
    downward_stickiness::Float64 = 0.3      # Wages fall 70% slower than they rise
    reservation_premium::Float64 = 1.05     # Want 5% more than current wage
    reservation_decay_rate::Float64 = 0.02  # 2% decay per month unemployed
end
```

### 2.5 Simple Credit System (Phase 1)

```julia
"""
Central Bank provides working capital loans to firms.
- Firms can borrow if cash insufficient for wage bill
- Interest rate set by policy
- Bad loans written off on bankruptcy
"""
@kwdef mutable struct CentralBank
    reserves::Float64 = 100_000.0       # Initial monetary base
    loans_outstanding::Float64 = 0.0
    base_interest_rate::Float64 = 0.05  # 5% annual = 0.05/12 monthly
    spread::Float64 = 0.02              # Lending rate = base + spread
    deposit_rate_spread::Float64 = 0.01 # Deposit rate = base - spread
    bad_debt_accumulated::Float64 = 0.0
    max_loan_to_value::Float64 = 0.8    # Can borrow up to 80% of assets
end

function process_loan_requests!(
    bank::CentralBank, 
    firms::Vector{Firm},
    params::CreditParams
)
    monthly_lending_rate = (bank.base_interest_rate + bank.spread) / 12
    
    for f in firms
        # Calculate cash shortfall
        wage_bill = length(f.employees) * f.wage_offer
        interest_due = f.loan_balance * monthly_lending_rate
        cash_needed = wage_bill + interest_due
        shortfall = cash_needed - f.cash
        
        if shortfall > 0
            # Calculate maximum loan based on collateral
            assets = f.cash + f.inventory * mean_price(firms)  # Simplified valuation
            max_loan = assets * bank.max_loan_to_value - f.loan_balance
            
            # Additional check: firm must have positive expected revenue
            if f.expected_demand > 0 && max_loan > 0
                loan_amount = min(shortfall, max_loan, params.max_single_loan)
                f.loan_balance += loan_amount
                f.cash += loan_amount
                bank.loans_outstanding += loan_amount
            end
        end
    end
end

function process_loan_payments!(bank::CentralBank, firms::Vector{Firm})
    monthly_rate = (bank.base_interest_rate + bank.spread) / 12
    
    for f in firms
        interest_due = f.loan_balance * monthly_rate
        f.interest_due = interest_due
        
        # Pay interest from cash
        if f.cash >= interest_due
            f.cash -= interest_due
            # Optional: pay down principal if excess cash
            if f.cash > f.loan_balance * 0.1 && f.loan_balance > 0
                payment = min(f.cash * 0.1, f.loan_balance)
                f.loan_balance -= payment
                f.cash -= payment
                bank.loans_outstanding -= payment
            end
        else
            # Can't pay interest - mark as delinquent
            f.months_insolvent += 1
        end
    end
end

function write_off_bad_debt!(bank::CentralBank, bankrupt_firms::Vector{Firm})
    for f in bankrupt_firms
        bank.bad_debt_accumulated += f.loan_balance
        bank.loans_outstanding -= f.loan_balance
    end
end
```

### 2.6 Initial State Distribution

```julia
"""
Careful initialization to start in approximate equilibrium.
"""
function initialize_economy(params::EconomyParams, rng::AbstractRNG)
    # STEP 1: Create households with heterogeneous characteristics
    households = Vector{Household}(undef, params.n_households)
    
    # Wealth follows log-normal distribution (realistic inequality)
    wealth_dist = LogNormal(log(params.initial_wealth), params.wealth_inequality)
    
    # MPC inversely correlated with wealth (poor spend more of income)
    for i in 1:params.n_households
        wealth = rand(rng, wealth_dist)
        # Higher wealth → lower MPC (0.5-0.95 range)
        mpc = 0.95 - 0.4 * (log(wealth) / log(maximum(wealth_dist)))
        mpc = clamp(mpc + randn(rng) * 0.05, 0.5, 0.95)
        
        households[i] = Household(
            id = i,
            wealth = wealth,
            deposits = wealth * 0.5,  # Half in bank deposits
            mpc = mpc,
            reservation_wage = params.base_wage * (0.8 + 0.4 * rand(rng)),
        )
    end
    
    # STEP 2: Create firms with some heterogeneity
    firms = Vector{Firm}(undef, params.n_firms)
    
    for i in 1:params.n_firms
        # Productivity has small random variation
        productivity = params.base_productivity * (0.9 + 0.2 * rand(rng))
        
        # Starting markup varies
        markup = params.base_markup * (0.8 + 0.4 * rand(rng))
        
        firms[i] = Firm(
            id = i,
            cash = params.initial_firm_cash,
            wage_offer = params.base_wage,
            productivity = productivity,
            markup = markup,
            sales_history = Float64[],
        )
    end
    
    # STEP 3: Assign workers to firms (near full employment)
    workers_per_firm = params.n_households ÷ params.n_firms
    remainder = params.n_households % params.n_firms
    
    worker_idx = 1
    for (i, f) in enumerate(firms)
        n_workers = workers_per_firm + (i <= remainder ? 1 : 0)
        
        for _ in 1:n_workers
            h = households[worker_idx]
            h.employed = true
            h.employer_id = f.id
            h.wage = f.wage_offer
            push!(f.employees, h.id)
            worker_idx += 1
        end
        
        f.target_employees = length(f.employees)
    end
    
    # STEP 4: Initialize sales history with equilibrium values
    # In equilibrium: total wages ≈ total consumption ≈ total revenue
    total_wages = sum(length(f.employees) * f.wage_offer for f in firms)
    avg_consumption_per_firm = total_wages / params.n_firms
    
    for f in firms
        equilibrium_sales = avg_consumption_per_firm / f.price
        f.sales_history = fill(equilibrium_sales, 3)  # Start with 3 months history
        f.expected_demand = equilibrium_sales
        f.inventory = equilibrium_sales * 2  # Start with 2 months inventory
        f.sales = equilibrium_sales
    end
    
    # STEP 5: Initialize central bank
    bank = CentralBank(
        reserves = params.n_households * params.initial_wealth * 0.5,  # Match deposits
    )
    
    # STEP 6: Initialize unemployment fund
    unemployment_fund = UnemploymentFund(
        balance = total_wages * 0.1,  # 10% of wages as starting buffer
        benefit_rate = 0.4,           # 40% of avg wage
        contribution_rate = 0.02,     # 2% payroll tax
    )
    
    # STEP 7: Verify equilibrium conditions
    @assert verify_initial_equilibrium(households, firms, params) "Initial state not in equilibrium!"
    
    return Economy(households, firms, bank, unemployment_fund)
end

function verify_initial_equilibrium(households, firms, params)
    # Check 1: Total wages ≈ Total consumption capacity
    total_wages = sum(length(f.employees) * f.wage_offer for f in firms)
    total_consumption_capacity = sum(h.mpc * h.wage + (1-h.mpc) * h.wealth * 0.01 
                                     for h in households if h.employed)
    
    wage_consumption_ratio = total_consumption_capacity / total_wages
    if !(0.7 < wage_consumption_ratio < 1.3)
        @warn "Wages and consumption not balanced: ratio = $wage_consumption_ratio"
        return false
    end
    
    # Check 2: Inventory coverage reasonable
    for f in firms
        coverage = f.inventory / max(f.expected_demand, 1)
        if !(0.5 < coverage < 5.0)
            @warn "Firm $(f.id) has unreasonable inventory coverage: $coverage months"
            return false
        end
    end
    
    # Check 3: Employment is high (>90%)
    employment_rate = count(h.employed for h in households) / length(households)
    if employment_rate < 0.9
        @warn "Initial employment too low: $employment_rate"
        return false
    end
    
    return true
end
```

---

## 3. Implementation Phases (Revised)

### Phase 1: Robust Foundation (4-5 days)

**Goal:** A stable circular flow economy with built-in buffers and stabilizers.

**What to build:**
```
src/
├── EconSim.jl              # Module definition
├── types.jl                # All entity structs
├── params.jl               # EconomyParams, WageParams, etc.
├── initialize.jl           # Equilibrium initialization
├── step.jl                 # Main simulation step orchestration
├── households.jl           # Household behaviors (consumption, job search)
├── firms.jl                # Firm behaviors (production, pricing, hiring)
├── labor_market.jl         # Matching, wage dynamics
├── goods_market.jl         # Market clearing, rationing
├── inventory.jl            # Inventory management
├── credit.jl               # Central bank lending
├── stabilizers.jl          # Unemployment fund
├── metrics.jl              # Data collection
└── utils.jl                # Gini, helpers
```

**Key features:**
- ✅ Inventories (2-month buffer target)
- ✅ Moving average demand forecasting (6-month EMA)
- ✅ Simple central bank credit
- ✅ Explicit market clearing mechanism
- ✅ Careful initial state
- ✅ Wage dynamics (labor market tightness)
- ✅ Automatic stabilizer (unemployment fund)

**Simplifications (still):**
- Single sector
- No government taxes/spending (beyond unemployment fund)
- No firm entry/exit yet
- Fixed interest rate (no policy changes)

**Success criteria:**
- 100 runs complete without crash (600 steps = 50 years)
- Unemployment stays in 2-12% range for 95%+ of runs
- GDP fluctuates but no trend drift (stationary around mean)
- No firm accumulates infinite cash
- Inflation stays in -2% to +8% range
- Inventory levels stay in 0.5-6 months range

**Validation tests:**
1. **Shock test:** Remove 10% of firms randomly at step 100. Economy should recover within 36 months.
2. **Demand shock:** Reduce all household MPC by 20% at step 100. Economy should adjust (lower employment equilibrium) but not collapse.
3. **Supply shock:** Reduce all firm productivity by 10% at step 100. Prices should rise, output fall, then stabilize.

### Phase 2: Banks as Firms (4-5 days)

**Goal:** Replace central bank with competitive banking sector.

**What to add:**
- Multiple banks (3-5 to start)
- Banks accept deposits from households
- Banks make loans to firms
- Interest rate spread (deposit rate < lending rate)
- Bank capital requirements
- Bank insolvency (capital < 0 → failure)
- Deposit insurance / central bank lender of last resort
- Credit cycles (banks tighten/loosen lending based on conditions)

**Bank behavior:**
```julia
function bank_decide_lending!(bank::Bank, firm::Firm, economy::Economy)
    # Calculate risk metrics
    debt_to_equity = firm.loan_balance / max(firm.cash + firm.inventory_value, 1)
    coverage_ratio = firm.expected_revenue / max(firm.interest_due, 1)
    
    # Bank's risk appetite varies with its own health
    risk_tolerance = bank.capital / bank.deposits  # Higher capital → more lending
    
    # Decision
    max_loan = firm_collateral * bank.max_loan_to_value * risk_tolerance
    
    if debt_to_equity < 2.0 && coverage_ratio > 1.5
        # Good credit: approve
        return min(requested_amount, max_loan)
    elseif debt_to_equity < 4.0 && coverage_ratio > 1.0
        # Marginal: approve but smaller amount
        return min(requested_amount * 0.5, max_loan * 0.5)
    else
        # Too risky: deny
        return 0.0
    end
end

function check_bank_solvency!(bank::Bank, economy::Economy)
    # Update bad debt
    for loan in bank.loans
        if loan.is_delinquent
            # Write down value
            bank.capital -= loan.principal * 0.5  # 50% loss given default
        end
    end
    
    # Check capital ratio
    capital_ratio = bank.capital / bank.risk_weighted_assets
    
    if capital_ratio < 0.08  # Below 8% regulatory minimum
        # Central bank intervention
        if capital_ratio < 0
            # Insolvent: resolve bank
            resolve_bank!(bank, economy)
        else
            # Undercapitalized: restrict lending
            bank.lending_restricted = true
        end
    end
end
```

**Success criteria:**
- Banks can fail without crashing economy (deposits insured)
- Credit cycles visible (lending expands in booms, contracts in busts)
- Interest rates affect firm investment decisions
- Money supply endogenously determined by lending

### Phase 3: Government & LLM Policymakers (5-6 days)

**Goal:** Full fiscal system with AI-controlled policy.

**What to add:**

#### 3.1 Tax System
```julia
@kwdef mutable struct TaxSystem
    income_tax_rate::Float64 = 0.20       # 20% on wages
    corporate_tax_rate::Float64 = 0.20    # 20% on profits
    consumption_tax_rate::Float64 = 0.08  # 8% sales tax
    payroll_tax_rate::Float64 = 0.0765    # Social security/medicare equivalent
    
    # Revenue tracking
    income_tax_revenue::Float64 = 0.0
    corporate_tax_revenue::Float64 = 0.0
    consumption_tax_revenue::Float64 = 0.0
    payroll_tax_revenue::Float64 = 0.0
end

function collect_taxes!(gov::Government, economy::Economy)
    # Income tax (on wages)
    wages = sum(h.wage for h in economy.households if h.employed)
    gov.taxes.income_tax_revenue = wages * gov.taxes.income_tax_rate
    
    # Corporate tax (on profits, only if positive)
    profits = sum(max(f.profit, 0) for f in economy.firms)
    gov.taxes.corporate_tax_revenue = profits * gov.taxes.corporate_tax_rate
    
    # Consumption tax (on sales)
    sales = sum(f.revenue for f in economy.firms)
    gov.taxes.consumption_tax_revenue = sales * gov.taxes.consumption_tax_rate
    
    # Payroll tax (split employer/employee)
    gov.taxes.payroll_tax_revenue = wages * gov.taxes.payroll_tax_rate
    
    gov.tax_revenue = sum([
        gov.taxes.income_tax_revenue,
        gov.taxes.corporate_tax_revenue,
        gov.taxes.consumption_tax_revenue,
        gov.taxes.payroll_tax_revenue
    ])
end
```

#### 3.2 Government Spending
```julia
@kwdef mutable struct GovernmentSpending
    # Automatic stabilizers
    unemployment_benefits::Float64 = 0.0
    
    # Discretionary
    stimulus_contracts::Float64 = 0.0    # Contracts to firms
    ubi_payments::Float64 = 0.0          # Universal basic income
    public_services::Float64 = 0.0       # Generic spending
    
    # Policy parameters
    ubi_per_person::Float64 = 0.0        # 0 = no UBI
    stimulus_firms_count::Int = 0        # How many firms get contracts
    stimulus_per_firm::Float64 = 0.0     # Contract size
end

function execute_government_spending!(gov::Government, economy::Economy)
    # Unemployment benefits (automatic)
    avg_wage = mean(h.wage for h in economy.households if h.employed)
    unemployed = filter(h -> !h.employed, economy.households)
    for h in unemployed
        benefit = avg_wage * gov.unemployment_benefit_rate
        h.income += benefit
        gov.spending.unemployment_benefits += benefit
    end
    
    # UBI (if active)
    if gov.spending.ubi_per_person > 0
        for h in economy.households
            h.income += gov.spending.ubi_per_person
            gov.spending.ubi_payments += gov.spending.ubi_per_person
        end
    end
    
    # Stimulus contracts (distributed to firms)
    if gov.spending.stimulus_firms_count > 0 && gov.spending.stimulus_per_firm > 0
        # Select firms (could be random, or targeted at struggling firms)
        eligible = filter(f -> length(f.employees) > 0, economy.firms)
        selected = sample(eligible, min(gov.spending.stimulus_firms_count, length(eligible)))
        
        for f in selected
            f.revenue += gov.spending.stimulus_per_firm
            f.cash += gov.spending.stimulus_per_firm
            gov.spending.stimulus_contracts += gov.spending.stimulus_per_firm
        end
    end
    
    gov.total_spending = sum([
        gov.spending.unemployment_benefits,
        gov.spending.ubi_payments,
        gov.spending.stimulus_contracts,
        gov.spending.public_services
    ])
    
    gov.deficit = gov.total_spending - gov.tax_revenue
    gov.debt += gov.deficit
end
```

#### 3.3 LLM Policy Interveners

```julia
@enum PolicyRole CENTRAL_BANK FISCAL_AUTHORITY

@kwdef mutable struct LLMPolicymaker
    role::PolicyRole
    model::String = "gpt-4"           # Or local model
    
    # Observation
    observation_window::Int = 12       # Look at last 12 months
    
    # Action constraints
    action_cooldown::Int = 3           # Minimum months between actions
    last_action_step::Int = -100
    
    # Central Bank specific
    target_inflation::Float64 = 0.02   # 2% annual
    target_unemployment::Float64 = 0.05 # 5%
    max_rate_change::Float64 = 0.0025  # 25 basis points per action
    
    # Fiscal specific
    max_tax_change::Float64 = 0.02     # 2 percentage points
    max_stimulus_change::Float64 = 0.1 # 10% of GDP
    
    # History
    action_history::Vector{PolicyAction} = PolicyAction[]
end

struct PolicyAction
    step::Int
    action_type::Symbol
    old_value::Float64
    new_value::Float64
    reasoning::String
end

function prepare_observation(policymaker::LLMPolicymaker, economy::Economy, history::SimulationHistory)
    recent = last(history.metrics, policymaker.observation_window)
    
    observation = """
    ## Current Economic State (Last $(policymaker.observation_window) Months)
    
    ### Key Indicators
    - Unemployment Rate: $(recent[end].unemployment_rate * 100)% (target: $(policymaker.target_unemployment * 100)%)
    - Inflation (YoY): $(recent[end].inflation_yoy * 100)% (target: $(policymaker.target_inflation * 100)%)
    - GDP Growth (YoY): $(recent[end].gdp_growth_yoy * 100)%
    - Average Firm Profit Margin: $(recent[end].avg_profit_margin * 100)%
    
    ### Trends (last 12 months)
    - Unemployment trend: $(trend_description(recent, :unemployment_rate))
    - Inflation trend: $(trend_description(recent, :inflation_yoy))
    - GDP trend: $(trend_description(recent, :gdp_growth_yoy))
    
    ### Current Policy Settings
    $(if policymaker.role == CENTRAL_BANK
        "- Base Interest Rate: $(economy.bank.base_interest_rate * 100)%"
    else
        """
        - Income Tax Rate: $(economy.gov.taxes.income_tax_rate * 100)%
        - Corporate Tax Rate: $(economy.gov.taxes.corporate_tax_rate * 100)%
        - Stimulus Spending: \$(economy.gov.spending.stimulus_contracts)
        - Government Debt: \$(economy.gov.debt) ($(economy.gov.debt / recent[end].gdp * 100)% of GDP)
        """
    end)
    
    ### Recent Shocks
    $(describe_recent_shocks(history, policymaker.observation_window))
    """
    
    return observation
end

function prompt_central_bank_decision(observation::String)
    """
    You are the Central Bank AI for this simulated economy.
    
    Your mandate is to maintain price stability (target inflation: 2%) and support maximum employment (target unemployment: 5%).
    
    You can adjust the base interest rate. Effects:
    - Higher rates → Less borrowing → Lower investment → Lower inflation, higher unemployment
    - Lower rates → More borrowing → Higher investment → Higher inflation, lower unemployment
    
    $observation
    
    Based on the current state, should you:
    1. RAISE the interest rate (by how much, 0.25% to 1.0%)
    2. LOWER the interest rate (by how much, 0.25% to 1.0%)
    3. HOLD the current rate
    
    Respond with a JSON object:
    {
        "decision": "RAISE" | "LOWER" | "HOLD",
        "amount": 0.0025,  // Only if RAISE or LOWER, in decimal (0.25% = 0.0025)
        "reasoning": "Brief explanation"
    }
    
    Consider: The economy takes 6-12 months to respond to rate changes. Don't overreact to short-term fluctuations.
    """
end

function prompt_fiscal_decision(observation::String)
    """
    You are the Fiscal Policy AI for this simulated economy.
    
    Your goals are:
    1. Support economic stability (prevent recessions, control inflation)
    2. Maintain sustainable government finances
    3. Provide automatic stabilizers
    
    You can adjust:
    - Stimulus spending: Government contracts distributed to firms (increases demand)
    - Tax rates: Income, corporate, consumption (limited range: ±2% per action)
    
    Constraints:
    - You cannot cut taxes indefinitely (budget constraints matter)
    - You cannot increase spending indefinitely (debt sustainability)
    - Large sudden changes can be destabilizing
    
    $observation
    
    What action should you take? Respond with JSON:
    {
        "actions": [
            {
                "type": "STIMULUS_SPENDING",
                "change": 1000,  // Positive = increase, negative = decrease
                "reasoning": "..."
            },
            {
                "type": "TAX_RATE",
                "tax": "income" | "corporate" | "consumption",
                "change": 0.01,  // +1 percentage point
                "reasoning": "..."
            }
        ],
        "overall_reasoning": "Brief explanation of strategy"
    }
    
    You may take 0, 1, or 2 actions. Only act if intervention is clearly warranted.
    """
end

function execute_policy_decision!(
    policymaker::LLMPolicymaker, 
    economy::Economy, 
    history::SimulationHistory,
    current_step::Int
)
    # Check cooldown
    if current_step - policymaker.last_action_step < policymaker.action_cooldown
        return nothing
    end
    
    # Prepare observation
    observation = prepare_observation(policymaker, economy, history)
    
    # Get LLM decision
    prompt = if policymaker.role == CENTRAL_BANK
        prompt_central_bank_decision(observation)
    else
        prompt_fiscal_decision(observation)
    end
    
    response = call_llm(policymaker.model, prompt)
    decision = parse_policy_decision(response, policymaker.role)
    
    # Execute decision
    if policymaker.role == CENTRAL_BANK
        execute_monetary_policy!(decision, economy, policymaker, current_step)
    else
        execute_fiscal_policy!(decision, economy, policymaker, current_step)
    end
end

function execute_monetary_policy!(decision, economy::Economy, pm::LLMPolicymaker, step::Int)
    if decision.action == "HOLD"
        return
    end
    
    old_rate = economy.bank.base_interest_rate
    change = clamp(decision.amount, -pm.max_rate_change, pm.max_rate_change)
    
    if decision.action == "RAISE"
        economy.bank.base_interest_rate += change
    else
        economy.bank.base_interest_rate -= change
    end
    
    # Bounds
    economy.bank.base_interest_rate = clamp(economy.bank.base_interest_rate, 0.0, 0.20)
    
    push!(pm.action_history, PolicyAction(
        step, :interest_rate, old_rate, economy.bank.base_interest_rate, decision.reasoning
    ))
    pm.last_action_step = step
end

function execute_fiscal_policy!(decision, economy::Economy, pm::LLMPolicymaker, step::Int)
    for action in decision.actions
        if action.type == "STIMULUS_SPENDING"
            old_val = economy.gov.spending.stimulus_contracts
            change = clamp(action.change, -pm.max_stimulus_change * economy.gdp, 
                          pm.max_stimulus_change * economy.gdp)
            economy.gov.spending.stimulus_contracts = max(0, old_val + change)
            
            push!(pm.action_history, PolicyAction(
                step, :stimulus, old_val, economy.gov.spending.stimulus_contracts, action.reasoning
            ))
            
        elseif action.type == "TAX_RATE"
            tax_field = Symbol(action.tax * "_tax_rate")
            old_rate = getfield(economy.gov.taxes, tax_field)
            change = clamp(action.change, -pm.max_tax_change, pm.max_tax_change)
            new_rate = clamp(old_rate + change, 0.0, 0.5)  # 0-50% range
            setfield!(economy.gov.taxes, tax_field, new_rate)
            
            push!(pm.action_history, PolicyAction(
                step, tax_field, old_rate, new_rate, action.reasoning
            ))
        end
    end
    
    if !isempty(decision.actions)
        pm.last_action_step = step
    end
end
```

**Success criteria:**
- LLM policymakers stabilize the economy better than fixed rules
- Policy actions are logged and explainable
- Economy responds realistically to policy changes (with lags)
- Debt sustainability maintained over long run

### Phase 4: Competition Dynamics (3-4 days)

**Goal:** Firms compete on price. Margins compress toward zero.

**What to add:**
- Dynamic markup adjustment based on market share
- Marginal cost transparency
- Price wars when demand falls
- Profit margin tracking

```julia
function update_markup!(f::Firm, market_share_change::Float64, params::CompetitionParams)
    # Key insight: Firms probe prices in the direction of their success
    
    if market_share_change > 0.01  # Gained share
        # Test if we can raise prices
        f.markup *= (1 + params.markup_probe_rate)
    elseif market_share_change < -0.01  # Lost share
        # Cut prices to regain
        f.markup *= (1 - params.markup_cut_rate)
    end
    
    # Bounds: markup can't be negative (would be selling at loss)
    # And shouldn't exceed monopoly level
    f.markup = clamp(f.markup, params.min_markup, params.max_markup)
end

@kwdef struct CompetitionParams
    markup_probe_rate::Float64 = 0.02   # 2% increase when gaining share
    markup_cut_rate::Float64 = 0.05     # 5% decrease when losing share (faster)
    min_markup::Float64 = 0.01          # 1% minimum (avoid negative margins)
    max_markup::Float64 = 0.50          # 50% maximum
    price_sensitivity::Float64 = 2.0    # β in logit model
end
```

**Success criteria:**
- When firms have similar costs, markups converge to minimum
- Price dispersion decreases as competition intensifies
- Profit margins visibly compress in metrics

### Phase 5: Sectors & Labor Mobility (4-5 days)

**Goal:** Different sectors with different AI susceptibility.

**What to add:**
```julia
@enum Sector KNOWLEDGE PHYSICAL HYBRID AI_NATIVE

@kwdef struct SectorParams
    ai_replaceability::Float64    # 0.0 - 1.0, how much labor AI replaces
    base_productivity::Float64    # Output per worker
    wage_premium::Float64         # Multiplier on base wage
    demand_share::Float64         # Share of total consumption
    mobility_in::Float64          # How easy to enter (0-1)
    mobility_out::Float64         # How easy to leave (0-1)
end

const SECTOR_CONFIG = Dict(
    KNOWLEDGE => SectorParams(
        ai_replaceability = 0.95,   # Almost fully replaceable
        base_productivity = 2.0,    # High productivity
        wage_premium = 1.5,         # High wages
        demand_share = 0.30,
        mobility_in = 0.1,          # Hard to enter (skills)
        mobility_out = 0.3          # Easier to leave
    ),
    PHYSICAL => SectorParams(
        ai_replaceability = 0.15,   # Mostly safe
        base_productivity = 0.8,    # Lower productivity
        wage_premium = 0.9,         # Lower wages
        demand_share = 0.40,
        mobility_in = 0.7,          # Easy to enter
        mobility_out = 0.4
    ),
    HYBRID => SectorParams(
        ai_replaceability = 0.50,   # Partial replacement
        base_productivity = 1.2,
        wage_premium = 1.1,
        demand_share = 0.25,
        mobility_in = 0.4,
        mobility_out = 0.4
    ),
    AI_NATIVE => SectorParams(
        ai_replaceability = 1.0,    # Born automated
        base_productivity = 10.0,   # Very high (AI-powered)
        wage_premium = 2.0,         # Few but high-paid workers
        demand_share = 0.05,        # Small initially
        mobility_in = 0.05,         # Very hard to enter
        mobility_out = 0.1
    )
)
```

**Labor mobility:**
```julia
function attempt_sector_change!(h::Household, from::Sector, to::Sector, params)
    # Probability of successful transition
    exit_prob = SECTOR_CONFIG[from].mobility_out
    entry_prob = SECTOR_CONFIG[to].mobility_in
    
    transition_prob = exit_prob * entry_prob
    
    # Modified by unemployment duration (more desperate = more likely to try)
    desperation_bonus = min(h.months_unemployed * 0.02, 0.3)
    
    if rand() < (transition_prob + desperation_bonus)
        # Successful transition
        h.sector_skills = [to]
        h.reservation_wage *= SECTOR_CONFIG[to].wage_premium / SECTOR_CONFIG[from].wage_premium
        return true
    end
    return false
end
```

**Success criteria:**
- Sectors have observably different dynamics
- Workers displaced from KNOWLEDGE sector flood PHYSICAL sector
- Wage pressure in PHYSICAL sector from excess labor supply

### Phase 6: AI Disruption (4-5 days)

**Goal:** Model the AI revolution and its economic effects.

**What to add:**
- AI adoption decision for firms
- Productivity multiplier from AI
- Labor reduction from AI (based on sector)
- AI-native firm entry (starts with no workers)
- The demand spiral in full effect

```julia
@kwdef struct AIParams
    adoption_cost::Float64 = 10000.0      # Fixed cost to adopt
    productivity_multiplier::Float64 = 4.0 # 4x productivity boost
    adoption_threshold::Float64 = 2.0      # ROI needed to adopt
    diffusion_rate::Float64 = 0.05         # Monthly probability of considering adoption
end

function consider_ai_adoption!(f::Firm, params::AIParams, economy::Economy)
    if f.has_ai
        return false  # Already adopted
    end
    
    # Random chance of considering adoption (models diffusion)
    if rand() > params.diffusion_rate
        return false
    end
    
    # Calculate expected ROI
    current_labor_cost = length(f.employees) * f.wage_offer * 12  # Annual
    
    # With AI: fewer workers needed
    sector_params = SECTOR_CONFIG[f.sector]
    post_ai_workers = ceil(Int, length(f.employees) * (1 - sector_params.ai_replaceability))
    post_ai_labor_cost = post_ai_workers * f.wage_offer * 12
    
    annual_savings = current_labor_cost - post_ai_labor_cost
    roi = annual_savings / params.adoption_cost
    
    if roi > params.adoption_threshold
        # Adopt AI
        adopt_ai!(f, params)
        return true
    end
    
    return false
end

function adopt_ai!(f::Firm, params::AIParams)
    f.has_ai = true
    f.ai_adoption_step = current_step
    
    # Pay adoption cost
    f.cash -= params.adoption_cost
    
    # Productivity boost
    f.productivity *= params.productivity_multiplier
    
    # Reduce labor need (gradual, not instant)
    sector_params = SECTOR_CONFIG[f.sector]
    reduction = sector_params.ai_replaceability
    new_target = ceil(Int, length(f.employees) * (1 - reduction))
    f.target_employees = max(new_target, 1)  # Keep at least 1
    
    # Layoffs will happen naturally in labor market phase
end
```

**Success criteria:**
- AI adoption triggers unemployment spike
- Demand spiral is observable
- Profit squeeze visible (prices drop as costs drop)
- Tax base erodes as wages and profits fall
- Different equilibria depending on policy response

---

## 4. Stability Validation

### 4.1 Stability Metrics

| Metric | Phase 1 Target | Notes |
|--------|----------------|-------|
| Run completion rate | >95% | 600 steps without crash |
| Unemployment range | 2-15% | For 90% of time |
| Inflation range | -3% to +10% | Annual, for 90% of time |
| GDP stability | No drift | Stationary distribution |
| Firm bankruptcy rate | <10%/year | Normal operations |
| Inventory coverage | 0.5-6 months | For 90% of firms |
| Wage share | 45-75% | Of GDP |
| Gini coefficient | 0.25-0.50 | Wealth inequality |

### 4.2 Shock Tests

```julia
function shock_test_battery(params::EconomyParams)
    results = Dict{String, Bool}()
    
    # Test 1: Demand shock (MPC drop)
    results["demand_shock"] = test_demand_shock(params)
    
    # Test 2: Supply shock (productivity drop)
    results["supply_shock"] = test_supply_shock(params)
    
    # Test 3: Firm failure shock (remove 20% of firms)
    results["firm_failure"] = test_firm_failure_shock(params)
    
    # Test 4: Credit crunch (banks stop lending)
    results["credit_crunch"] = test_credit_crunch(params)
    
    # Test 5: Wage shock (20% wage increase)
    results["wage_shock"] = test_wage_shock(params)
    
    return results
end

function test_demand_shock(params::EconomyParams)
    # Run to step 100, then cut all MPC by 20%
    economy = initialize_economy(params)
    
    for step in 1:100
        step!(economy, params)
    end
    
    # Apply shock
    for h in economy.households
        h.mpc *= 0.8
    end
    
    # Run 36 more months
    pre_shock_gdp = calculate_gdp(economy)
    
    for step in 101:136
        step!(economy, params)
    end
    
    post_shock_gdp = calculate_gdp(economy)
    
    # Success: GDP recovered to within 30% of pre-shock
    return post_shock_gdp > pre_shock_gdp * 0.7
end
```

### 4.3 Parameter Sensitivity

```julia
function parameter_sweep(base_params::EconomyParams, param_name::Symbol, values::Vector)
    results = DataFrame()
    
    for val in values
        params = deepcopy(base_params)
        setfield!(params, param_name, val)
        
        # Run 10 simulations
        metrics = [simulate(params, 600, MersenneTwister(i)) for i in 1:10]
        
        # Aggregate
        push!(results, (
            param_value = val,
            avg_unemployment = mean(m.final_unemployment for m in metrics),
            std_unemployment = std(m.final_unemployment for m in metrics),
            crash_rate = mean(m.crashed for m in metrics),
            avg_gdp_growth = mean(m.avg_gdp_growth for m in metrics),
        ))
    end
    
    return results
end

# Example sweeps
sweep_mpc = parameter_sweep(params, :mpc_mean, 0.5:0.1:0.95)
sweep_markup = parameter_sweep(params, :base_markup, 0.05:0.05:0.40)
sweep_inventory = parameter_sweep(params, :inventory_target_months, 0.5:0.5:4.0)
```

---

## 5. File Structure (Updated)

```
beforeit-sim/
├── Project.toml
├── Manifest.toml
├── README.md
├── IMPLEMENTATION_PLAN.md        # Original plan
├── IMPLEMENTATION_PLAN_V2.md     # This document
├── SIMULATION_SPEC.md
├── GEMINI_PLAN_REVIEW.md
├── MODEL_MAP.md
│
├── src/
│   ├── EconSim.jl                # Main module
│   ├── types/
│   │   ├── household.jl
│   │   ├── firm.jl
│   │   ├── bank.jl               # Both CentralBank and Bank
│   │   ├── government.jl
│   │   ├── llm_policymaker.jl
│   │   └── economy.jl            # Aggregate container
│   ├── params/
│   │   ├── economy_params.jl
│   │   ├── wage_params.jl
│   │   ├── credit_params.jl
│   │   ├── competition_params.jl
│   │   ├── sector_params.jl
│   │   └── ai_params.jl
│   ├── initialize.jl             # Equilibrium initialization
│   ├── step.jl                   # Main orchestration
│   ├── behaviors/
│   │   ├── household_behavior.jl
│   │   ├── firm_behavior.jl
│   │   ├── bank_behavior.jl
│   │   └── policy_behavior.jl    # LLM integration
│   ├── markets/
│   │   ├── labor_market.jl
│   │   ├── goods_market.jl
│   │   └── credit_market.jl
│   ├── dynamics/
│   │   ├── wage_dynamics.jl
│   │   ├── inventory_dynamics.jl
│   │   ├── price_dynamics.jl
│   │   ├── firm_entry_exit.jl
│   │   └── ai_adoption.jl
│   ├── government/
│   │   ├── taxes.jl
│   │   ├── spending.jl
│   │   └── stabilizers.jl
│   ├── llm/
│   │   ├── observation.jl        # Prepare state for LLM
│   │   ├── prompts.jl            # Policy prompts
│   │   ├── decisions.jl          # Parse and execute
│   │   └── client.jl             # LLM API client
│   ├── metrics/
│   │   ├── step_metrics.jl
│   │   ├── run_summary.jl
│   │   └── stability_checks.jl
│   └── utils/
│       ├── gini.jl
│       ├── trends.jl
│       └── logging.jl
│
├── scripts/
│   ├── run_single.jl
│   ├── run_batch.jl
│   ├── run_with_llm_policy.jl
│   ├── parameter_sweep.jl
│   ├── shock_tests.jl
│   └── scenario_comparison.jl    # No-AI vs AI vs AI+UBI vs AI+Public
│
├── test/
│   ├── runtests.jl
│   ├── unit/
│   │   ├── test_household.jl
│   │   ├── test_firm.jl
│   │   ├── test_market_clearing.jl
│   │   └── test_wage_dynamics.jl
│   ├── integration/
│   │   ├── test_circular_flow.jl
│   │   ├── test_stability.jl
│   │   └── test_shocks.jl
│   └── validation/
│       └── test_equilibrium.jl
│
├── notebooks/
│   ├── 01_basic_exploration.jl
│   ├── 02_stability_analysis.jl
│   ├── 03_policy_experiments.jl
│   └── 04_llm_policy_eval.jl
│
├── config/
│   ├── default_params.toml
│   ├── ai_disruption_params.toml
│   └── llm_config.toml           # Model, API keys, etc.
│
├── results/                      # Gitignored
│   ├── batch_runs/
│   ├── parameter_sweeps/
│   └── plots/
│
└── docs/
    ├── parameter_guide.md
    ├── troubleshooting.md
    ├── llm_policy_guide.md
    └── validation_report.md
```

---

## 6. Dependencies

```toml
[deps]
# Core
DataFrames = "a93c6f00-e57d-5684-b7b6-d8193f3e46c0"
CSV = "336ed68f-0bac-5ca0-87d4-7b16caf5d00b"
Random = "9a3f8284-a2c9-5f02-9a11-845980a1fd5c"
Distributions = "31c24e10-a181-5473-b8eb-7969acd0382f"

# Statistics
StatsBase = "2913bbd2-ae8a-5f71-8c99-4fb6c76f3a91"

# Visualization
Plots = "91a5bcdd-55d7-5caf-9e0b-520d859cae80"
PlotlyJS = "f0f68f2c-4968-5e81-91da-67840de0976a"

# Progress
ProgressMeter = "92933f4c-e287-5a05-a399-4b506db050ca"

# LLM Integration
HTTP = "cd3eb016-35fb-5094-929b-558a96fad6f3"
JSON3 = "0f8b85d8-7281-11e9-16c2-39a750bddbf1"

# Optional: Agent-based framework
# Agents = "46ada45e-f475-11e8-01d0-f70cc89e6671"
```

---

## 7. Timeline

| Phase | Duration | Deliverable |
|-------|----------|-------------|
| Phase 1: Robust Foundation | 4-5 days | Stable circular flow with buffers |
| Phase 2: Banks as Firms | 4-5 days | Credit cycles, bank failures |
| Phase 3: Gov't & LLM Policy | 5-6 days | Full fiscal system, AI policymakers |
| Phase 4: Competition | 3-4 days | Profit squeeze mechanics |
| Phase 5: Sectors | 4-5 days | Labor mobility, differential AI impact |
| Phase 6: AI Disruption | 4-5 days | The demand spiral |
| **Total** | **~25-30 days** | Full simulation |

---

## 8. Success Criteria Summary

### Phase 1 Validation (MUST PASS before continuing)
- [ ] 100 batch runs, 95%+ complete 600 steps
- [ ] Unemployment stays 2-15% for 90% of time
- [ ] GDP stationary (no drift)
- [ ] All 5 shock tests pass
- [ ] Circular flow balanced (wages ≈ consumption ≈ revenue)
- [ ] Parameter sweeps show sensible monotonic responses

### Final System Validation
- [ ] Demand spiral observable when AI causes layoffs
- [ ] Profit squeeze visible (margins → 0)
- [ ] Tax base erodes as wages/profits fall
- [ ] LLM policymakers outperform fixed rules
- [ ] Scenario comparison shows:
  - No intervention → collapse or high unemployment
  - UBI via corporate tax → insufficient (tax base erosion)
  - UBI via money creation → works but inflation visible
  - Public AI services → works cleanly

---

## 9. Open Questions (To Resolve During Implementation)

1. **Interest rate transmission:** How fast do rate changes affect firm borrowing? (Probably 3-6 month lag)

2. **LLM frequency:** How often should LLM policymaker observe/act? (Every 3 months?)

3. **Bank failure resolution:** When a bank fails, do deposits transfer to another bank or central bank?

4. **AI adoption coordination:** Do firms adopt AI simultaneously (herd behavior) or independently?

5. **UBI vs targeted transfers:** Should fiscal AI have option for targeted stimulus (to unemployed) vs universal?

6. **Firm entry criteria:** Should new firms be clones of existing firms or have random parameters?

---

*This plan is designed to build on the original while addressing all identified weaknesses. Each phase builds on the previous one, and Phase 1 must be rock-solid stable before proceeding.*
