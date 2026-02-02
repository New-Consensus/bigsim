# EconSim Model Documentation

*Complete reference with accurate values and decision thresholds.*
*Last updated: 2026-02-01*

---

## Circular Flow of Money (with Housing)

```mermaid
flowchart TB
    subgraph Households["👥 HOUSEHOLDS (1000)"]
        HH_wealth["Wealth/Savings"]
        HH_income["Total Income<br/>─────────<br/>Wages + Dividends<br/>+ Landlord Profits<br/>+ UI Benefits"]
        HH_consumption["Consumption<br/>─────────<br/>MPC × INCOME<br/>(not just wage!)"]
    end
    
    subgraph Housing["🏠 HOUSING SECTOR (NEW)"]
        H_rent["Rent Collection<br/>─────────<br/>~30% of avg wage<br/>Rises with wages"]
        H_landlords["Landlord Profits<br/>─────────<br/>70% of rent<br/>(30% = operating costs)"]
        H_construction["Construction<br/>─────────<br/>0.2%/month new units<br/>When vacancy < 5%"]
    end
    
    subgraph Firms["🏭 FIRMS (100)"]
        F_revenue["Revenue"]
        F_cash["Cash"]
        F_wages["Wage Bill"]
        F_profits["Profits"]
        F_investment["Investment"]
        F_capital["Capital Stock"]
        F_productivity["Productivity<br/>─────────<br/>+0.05%/month TFP"]
    end
    
    subgraph Government["🏛️ GOVERNMENT"]
        G_taxes["Tax Revenue<br/>─────────<br/>16% income<br/>10% corporate"]
        G_spending["Counter-cyclical<br/>Spending"]
        G_debt["Debt"]
    end
    
    subgraph Banks["🏦 BANKS"]
        B_deposits["Deposits"]
        B_loans["Loans (7%)"]
    end
    
    %% Core circular flow
    HH_income --> HH_wealth
    HH_wealth -->|"After rent & tax"| HH_consumption
    HH_consumption -->|"Buy goods"| F_revenue
    F_revenue --> F_cash
    F_cash -->|"Pay workers"| F_wages
    F_wages --> HH_income
    
    %% Housing flow (NEW)
    HH_wealth -->|"~30% of income"| H_rent
    H_rent --> H_landlords
    H_landlords -->|"To wealthy HH<br/>(top 30%)"| HH_income
    H_construction -->|"Demand for<br/>capital goods"| F_revenue
    
    %% Dividends
    F_profits -->|"30-50%"| HH_income
    F_profits -->|"Retained"| F_cash
    
    %% Investment
    F_cash --> F_investment
    B_loans --> F_investment
    F_investment --> F_capital
    
    %% Government
    HH_income -->|"16%"| G_taxes
    F_profits -->|"10%"| G_taxes
    G_spending --> F_revenue
    
    %% Banking
    HH_wealth --> B_deposits
    B_deposits --> B_loans
    B_loans --> F_cash
    
    style Housing fill:#e8f5e9
    style H_rent fill:#c8e6c9
    style H_landlords fill:#c8e6c9
```

---

## Housing Sector Details (NEW)

```mermaid
flowchart TD
    subgraph Init["🏗️ INITIALIZATION"]
        Units["Total Units = Households × 1.05<br/>(5% vacancy buffer)"]
        BaseRent["Base Rent = Avg Wage × 30%"]
    end
    
    subgraph RentDynamics["📈 RENT DYNAMICS"]
        WageTrack["Rent tracks wages<br/>─────────<br/>Slow adjustment (3%/period)<br/>toward 30% of avg wage"]
        VacancyPressure["Vacancy Pressure<br/>─────────<br/>Low vacancy → faster rent growth<br/>High vacancy → slower growth"]
        RentBounds["Bounds: Max +5%/mo, -2%/mo"]
    end
    
    subgraph Collection["💰 RENT COLLECTION"]
        AllPay["All households pay rent"]
        Deduct["Deducted from wealth<br/>─────────<br/>Max 50% of wealth/month"]
        LandlordIncome["Total Rent → Landlord Income"]
    end
    
    subgraph Distribution["📤 PROFIT DISTRIBUTION"]
        OpCosts["Operating Costs: 30%"]
        NetProfit["Net Profit: 70%"]
        ToWealthy["Distributed to top 30%<br/>of households by wealth"]
    end
    
    Init --> RentDynamics
    RentDynamics --> Collection
    Collection --> Distribution
    
    WageTrack --> Collection
    VacancyPressure --> Collection
    RentBounds --> Collection
    
    AllPay --> Deduct
    Deduct --> LandlordIncome
    LandlordIncome --> OpCosts
    LandlordIncome --> NetProfit
    NetProfit --> ToWealthy
```

**Why Housing Matters:**
1. **Absorbs demand** — 30% of income goes to rent, not savings
2. **Inflation anchor** — Rents RISE with wages (unlike goods)
3. **Prevents deflation spiral** — Housing is non-tradable sector
4. **Realistic** — Housing is 30-40% of real household budgets

---

## Production & Pricing Flow (Updated)

```mermaid
flowchart TD
    subgraph Productivity["📈 PRODUCTIVITY"]
        TFP["Baseline: +0.05%/month"]
        Cap["Cap: 10x base"]
    end
    
    subgraph Production["🏭 PRODUCTION"]
        Capacity["Capacity = min(labor, capital)"]
        DemandCap["Cap: 1.1× expected demand"]
        Floor["Floor: 50% of expected demand"]
        Output["Output"]
    end
    
    subgraph Pricing["💰 STICKY PRICING (Mac Effect)"]
        CostPrice["Cost-Based Price<br/>= (wage/productivity) × (1 + markup)"]
        StickyAdj["STICKY ADJUSTMENT<br/>─────────<br/>Price moves only 3%/period<br/>toward cost-based price"]
        ActualPrice["Actual Price<br/>─────────<br/>Quality improves,<br/>not price falls!"]
    end
    
    subgraph Markup["📊 MARKUP DYNAMICS"]
        InvCheck{"Inventory<br/>Coverage?"}
        HighInv["> 2 months → -2%"]
        LowInv["< 1 month → +2%"]
        MarkupBounds["Bounds: 10% to 30%"]
    end
    
    Capacity --> Output
    DemandCap --> Output
    Floor --> Output
    
    Output -->|"Add to inventory"| InvCheck
    InvCheck --> HighInv
    InvCheck --> LowInv
    HighInv --> MarkupBounds
    LowInv --> MarkupBounds
    MarkupBounds --> CostPrice
    CostPrice --> StickyAdj
    StickyAdj --> ActualPrice
    
    style StickyAdj fill:#fff3e0
    style ActualPrice fill:#fff3e0
```

**Key Insight (Mac Effect):**
- As productivity rises, cost-based price falls
- But actual price adjusts SLOWLY (3%/period)
- Result: Quality improves while prices stay relatively stable
- This prevents the deflation death spiral!

---

## Consumption Flow (Fixed)

```mermaid
flowchart LR
    subgraph Income["💵 TOTAL INCOME"]
        Wage["Employer Wage"]
        Dividends["Dividends"]
        Landlord["Landlord Profits"]
        Benefits["UI Benefits"]
        Interest["Deposit Interest"]
    end
    
    subgraph Deductions["➖ DEDUCTIONS"]
        Tax["Income Tax (16%)"]
        Rent["Rent (~30% of wage)"]
    end
    
    subgraph Consumption["🛒 CONSUMPTION"]
        Formula["Consumption =<br/>MPC × TOTAL INCOME<br/>+ 2% wealth draw"]
        MPC["MPC: 0.5-0.95<br/>─────────<br/>Poor: 0.95 (spend most)<br/>Rich: 0.5 (save half)"]
    end
    
    Wage --> Income
    Dividends --> Income
    Landlord --> Income
    Benefits --> Income
    Interest --> Income
    
    Income --> Tax
    Income --> Rent
    Income --> Formula
    
    MPC --> Formula
    
    style Formula fill:#e3f2fd
```

**Key Fix:** Consumption now uses TOTAL INCOME (including landlord profits and dividends), not just employer wage. This ensures landlord income flows into demand.

---

## Wage Dynamics Flow (Agent-Based)

```mermaid
flowchart TD
    subgraph JobSearch["🔍 JOB SEARCH (Agent-Based)"]
        Employed["Employed Workers<br/>─────────<br/>10% search each month<br/>(if tenure > 3 months)"]
        Sample["Sample 3 random firms"]
        Compare{"Best offer ><br/>current × 1.1?"}
        Quit["QUIT & SWITCH<br/>─────────<br/>Creates vacancy at old firm<br/>Updates turnover rate"]
        Stay["Stay at current job"]
    end
    
    subgraph FirmPosting["🏭 FIRM WAGE POSTING"]
        Turnover{"High<br/>turnover?"}
        Applicants{"Few<br/>applicants?"}
        TightMarket{"Unemployment<br/>< 5%?"}
        Profitable{"Profitable?"}
        Raise["Raise posted wage<br/>─────────<br/>Max +0.5%/month"]
        Cut["Cut posted wage<br/>─────────<br/>Max -0.15%/month<br/>(sticky downward)"]
        NoChange["No change"]
    end
    
    subgraph Spread["📊 WAGE SPREAD"]
        Initial["Initial dispersion: ±15%"]
        Posted["Posted wage (new hires)"]
        Existing["Existing wages<br/>─────────<br/>Catch up 30%/period<br/>toward posted"]
    end
    
    Employed --> Sample
    Sample --> Compare
    Compare -->|Yes| Quit
    Compare -->|No| Stay
    
    Quit --> Turnover
    Turnover -->|High| Raise
    Turnover -->|Low| Applicants
    Applicants -->|Few| Raise
    Applicants -->|Many| TightMarket
    TightMarket -->|Yes| Profitable
    TightMarket -->|No| Cut
    Profitable -->|Yes| Raise
    Profitable -->|No| NoChange
    
    Raise --> Posted
    Cut --> Posted
    Posted --> Existing
    Initial --> Posted
```

---

## Simulation Step Sequence (18 Phases)

| # | Phase | Key Actions | Notes |
|---|-------|-------------|-------|
| 1 | Observation | Collect last period metrics | |
| 2 | Banking | Pay deposit interest (3%) | |
| 3 | Credit | Process loan requests/payments | 7% rate, 80% LTV |
| 4 | Investment | Firms invest in capital | >2% profit, >75% util |
| 5 | Production | Output with sticky prices | 3%/period price adjustment |
| 5e | **Job Search** | Workers search, quit if better offer | 10% search, 10% threshold |
| 5f | **Wage Posting** | Firms adjust posted wages | ±0.5%/month max |
| 6 | Wage Dynamics | Secondary wage adjustment | Uses both unemp + tightness |
| 7 | Labor Market | Hire/fire based on demand forecast | 5% layoff cap |
| 8 | Wage Payment | Firms pay employees | |
| 9 | Fiscal | Collect taxes (16% + 10%) | |
| **9b** | **Housing** | **Collect rent, distribute profits** | **30% of income** |
| 10 | Consumption | Calculate demand | MPC × total income |
| 11 | Market Clearing | Execute transactions | |
| 12 | Inventory | Update production targets | |
| 13 | Profit Calc | Revenue - costs | |
| 13b | Dividends | Dynamic distribution (0-50%) | |
| 14 | Firm Dynamics | Bankruptcies, entry | 12mo losses → exit |
| 15 | Stabilizers | UI fund (2% in, 40% out) | |
| 15b | Govt Jobs | Emergency hiring if unemp >15% | |
| 16 | Bank Accounting | Calculate bank profit | |
| 17 | Data Collection | Record metrics | |

---

## Key Parameters (Current Config)

### Housing (NEW)
| Parameter | Value | Effect |
|-----------|-------|--------|
| `rent_to_income_target` | 30% | Target rent as fraction of wage |
| `vacancy_target` | 5% | Natural vacancy rate |
| `construction_rate` | 0.2%/month | New housing supply |
| `operating_cost_rate` | 30% | Landlord costs |
| `landlord_share` | 30% | Top 30% of HH are landlords |

### Pricing (Updated)
| Parameter | Value | Effect |
|-----------|-------|--------|
| `min_markup` | **10%** | Floor (was 5%) |
| `max_markup` | **30%** | Ceiling (was 40%) |
| `markup_adjustment_speed` | **2%/period** | (was 1%) |
| `high_inventory_threshold` | **2 months** | (was 3) |
| `low_inventory_threshold` | 1 month | |
| `price_adjustment_speed` | **3%/period** | Sticky prices (Mac effect) |

### Job Search (Agent-Based)
| Parameter | Value | Effect |
|-----------|-------|--------|
| `employed_search_prob` | 10%/month | Search frequency |
| `search_sample_size` | 3 firms | Firms sampled per search |
| `quit_threshold` | 10% | Quit if offer 10% better |
| `min_tenure_to_quit` | 3 months | Must stay 3mo before quitting |
| `wage_posting_adjustment` | 0.5%/month | Max posted wage change |
| `existing_wage_catch_up` | 30%/period | Speed of raises for existing workers |

### Firm Dynamics (Updated)
| Parameter | Value | Effect |
|-----------|-------|--------|
| `exit_loss_months` | **12** | (was 6) - Firms survive longer |
| `entry_profit_threshold` | 5% | Industry profit to attract entry |
| `max_firms` | 150 | Population cap |
| `entry_rate` | 3%/period | Max entry speed |

---

## Labor Adjustment (Updated 2026-02-01)

```mermaid
flowchart TD
    subgraph TargetCalc["📊 TARGET EMPLOYEES"]
        Demand["Expected Demand × (1 + buffer)"]
        Raw["Raw Target = Demand ÷ Productivity"]
    end
    
    subgraph Smoothing["🔄 ASYMMETRIC SMOOTHING"]
        Direction{"Cutting or<br/>Growing?"}
        Cutting["CUTTING (faster)<br/>─────────<br/>60%/40% blend<br/>Max 25% cut/period"]
        Growing["GROWING (slower)<br/>─────────<br/>85%/15% blend<br/>Max 15% growth/period"]
    end
    
    subgraph UnmetDemand["📈 UNMET DEMAND BOOST"]
        Check{"Capacity > 95%<br/>AND<br/>Inventory < 1?"}
        Boost["Boost expected_demand +10%<br/>(signal to expand)"]
        NoBoost["Use raw demand"]
    end
    
    Demand --> Raw
    Raw --> Direction
    Direction -->|"target < current"| Cutting
    Direction -->|"target > current"| Growing
    
    Check -->|Yes| Boost
    Check -->|No| NoBoost
```

**Key Fix:** Faster downward adjustment prevents firms from bleeding out during demand shocks.

---

## Firm Entry Conditions (Updated 2026-02-01)

```mermaid
flowchart TD
    subgraph Requirements["✅ MUST ALL BE TRUE"]
        Firms["< 150 active firms"]
        Credit["Credit available > $1,000"]
        Labor["Unemployment > 3%"]
    end
    
    subgraph Signals["📡 NEED AT LEAST ONE"]
        Profit["Profit Signal<br/>─────────<br/>Industry profit rate > 5%<br/>(lagged indicator)"]
        Supply["Supply Shortage Signal<br/>─────────<br/>Capacity util > 90%<br/>AND inventory < 1 month"]
        Unemp["High Unemployment Signal<br/>─────────<br/>Unemployment > 10%<br/>AND firms < 80"]
    end
    
    subgraph Entry["🏭 NEW FIRM ENTERS"]
        Create["Create firm with:<br/>- Initial capital<br/>- Bank loan<br/>- 5 employees"]
    end
    
    Requirements --> Signals
    Profit --> Entry
    Supply --> Entry
    Unemp --> Entry
```

**Key Fix:** Multiple entry signals allow firms to enter during crises (when profit signal is negative but supply/labor signal positive).

---

## Bank Recapitalization (NEW 2026-02-01)

```mermaid
flowchart TD
    subgraph Trigger["⚠️ RECAPITALIZATION TRIGGERS"]
        Neg["Bank capital < 0"]
        LowCap["Lending capacity < $5,000"]
    end
    
    subgraph Recap["💰 GOVERNMENT BAILOUT"]
        Target["Target Capital =<br/>max(Basel minimum, $10,000)"]
        Inject["Inject: target - current<br/>(minimum $5,000)"]
        Reserves["Also add 50% to reserves"]
    end
    
    subgraph Effects["📊 EFFECTS"]
        Lending["Lending capacity restored"]
        Debt["Added to government debt"]
        Entry["New firm entry enabled"]
    end
    
    Neg --> Recap
    LowCap --> Recap
    Recap --> Effects
```

**Key Fix:** Proactive recapitalization prevents credit crunch death spiral.

---

## Government Employment (Updated 2026-02-01)

```mermaid
flowchart TD
    subgraph Trigger["⚠️ TRIGGER CONDITIONS"]
        Check{"Unemployment<br/>> 10%?"}
    end
    
    subgraph Response["🏛️ GOVERNMENT RESPONSE"]
        Calc["Excess = Current - 5% target"]
        Hire["Hire 20% of excess per period<br/>(max 50 per period)"]
        Wage["Government wage = 60% of market"]
    end
    
    subgraph Ongoing["📋 ONGOING"]
        Pay["Pay existing govt workers each period"]
        Budget["Adds to deficit & debt"]
    end
    
    Check -->|Yes| Calc
    Calc --> Hire
    Hire --> Wage
    Wage --> Ongoing
```

**Key Fix:** Lower threshold (10% vs 15%) and faster hiring (20% vs 10%) prevents unemployment spirals.

---

---

## Stability Mechanisms (NEW 2026-02-01)

These are critical guardrails that prevent economic death spirals.

### Bank Recapitalization (Phase 16b)

```mermaid
flowchart TD
    subgraph Triggers["⚠️ RECAPITALIZATION TRIGGERS"]
        Neg["Bank capital < 0<br/>(EMERGENCY)"]
        LowCap["Lending capacity < $2,000<br/>(PROACTIVE)"]
        LowRatio["Capital ratio < 10%<br/>(MAINTENANCE)"]
    end
    
    subgraph Action["💰 GOVERNMENT BACKSTOP"]
        Target["Calculate target capital:<br/>max(Basel minimum, $3,000)"]
        Inject["Inject: target - current<br/>(min $1,000, max $5,000/period)"]
        Reserves["Also add 30% to reserves"]
    end
    
    subgraph Effects["📊 EFFECTS"]
        Lending["✅ Lending capacity restored"]
        Entry["✅ New firm entry enabled"]
        Debt["➕ Added to government debt"]
    end
    
    Neg --> Action
    LowCap --> Action
    LowRatio --> Action
    Action --> Effects
```

**Why this matters:**
- A bank with negative capital cannot lend → firms can't get working capital → firms fail → bank loses more → death spiral
- Real-world equivalent: FDIC, TARP, ECB bank backstop, etc.
- Government MUST maintain bank solvency — this is non-negotiable

---

### Debt Ceiling Enforcement (Phase 16c)

```mermaid
flowchart TD
    subgraph Tiers["📊 TIERED BRAKE SYSTEM"]
        T80["Debt > 80% GDP<br/>─────────<br/>Spending × 0.97<br/>(light tap)"]
        T100["Debt > 100% GDP<br/>─────────<br/>Spending × 0.90<br/>(moderate brake)"]
        T150["Debt > 150% GDP<br/>─────────<br/>Spending × 0.75<br/>(strong brake)"]
        T200["Debt > 200% GDP<br/>─────────<br/>Spending ≤ Revenue × 1.05<br/>(near-balanced budget)"]
    end
    
    subgraph HardCap["🚨 HARD CAP @ 300% GDP"]
        Check{"Debt > 300%?"}
        Restructure["Debt restructuring:<br/>Write down to 250% GDP"]
        Absorb["Central bank absorbs<br/>50% as bad debt"]
    end
    
    T80 --> T100 --> T150 --> T200 --> Check
    Check -->|Yes| Restructure
    Restructure --> Absorb
```

**Real-world parallels:**
- Greece 2012, Argentina 2020: Debt restructuring when unsustainable
- 300% is above Japan/Italy levels but provides hard backstop
- Debt CAN decrease if spending < revenue (counter-cyclical policy works both ways)

---

### Government Employment Cap

```mermaid
flowchart TD
    subgraph Policy["🏛️ EMPLOYMENT POLICY"]
        Trigger["Unemployment > 8%"]
        Hire["Hire 15% of excess workers<br/>above 5% target"]
        Cap["MAX 30% of workforce<br/>in government jobs"]
        Wage["Pay 60% of market wage<br/>(lower to encourage private sector)"]
    end
    
    subgraph Rationale["📝 WHY CAP?"]
        Crowd["Prevent crowding out:<br/>If govt hires everyone,<br/>no workers for private firms"]
        Private["Private sector must survive<br/>for productive economy"]
        Balance["Balance: stabilizer + market"]
    end
    
    Trigger --> Hire --> Cap
    Cap --> Rationale
```

---

## Current Status (2026-02-01)

### ✅ STABLE — Economy survives 1200+ steps (100 years)

**Performance:**
- Average unemployment: **7%**
- Max unemployment: **11%**
- GDP fluctuates but stays positive
- Business cycles exist but no collapse

### ✅ Fixed Issues (Cumulative)
1. **Production floor overriding demand** — floor = 50% of demand
2. **Wages falling at full employment** — uses both unemployment + tightness
3. **Deflation death spiral** — sticky prices + housing sector
4. **Landlord income leak** — consumption uses total income
5. **Vacancy count bug** — only counts active firms
6. **Bank credit crunch** — proactive recapitalization
7. **Entry credit too high** — lowered to $1,000
8. **Missing entry signals** — added supply shortage + high unemployment
9. **Labor adjustment too sticky** — asymmetric now: faster cuts
10. **Unmet demand invisible** — boost expected_demand when supply-constrained
11. **Government response too weak** — lower threshold, faster hiring
12. **Bank capital going negative** — hard floor + emergency recapitalization
13. **Debt spiral with no ceiling** — tiered debt brake (80/100/150/200%) + hard cap at 300%
14. **Government employment crowding out** — 30% workforce cap

### 📊 Current Behavior
- Economy grows initially (GDP 12k → 15k by year 25)
- Business cycles: firms fluctuate between 12-121
- Occasional recessions but always recovers
- Government stabilizers kick in during downturns
- New firms enter to replace bankrupted ones

---

## Metrics Tracked

### Core Metrics
- GDP (total firm revenue)
- Unemployment rate
- Inflation (price change)
- Average wage
- Active firm count

### Housing Metrics (NEW)
- Housing rent (current monthly)
- Vacancy rate
- Rent growth rate
- Landlord profit

### Diagnostic Metrics
- Average productivity
- Capacity utilization
- Inventory months
- Average markup
- Profit margin
- Total firm cash
- Total household wealth
- Consumption rate
