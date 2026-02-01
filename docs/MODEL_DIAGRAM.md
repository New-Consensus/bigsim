# EconSim Model Documentation

*Complete reference with accurate values and decision thresholds.*

---

## Circular Flow of Money

```mermaid
flowchart TB
    subgraph Households["👥 HOUSEHOLDS (1000)"]
        HH_wealth["Wealth/Savings"]
        HH_income["Income"]
        HH_consumption["Consumption<br/>─────────<br/>MPC: 0.5-0.95<br/>(poor spend more)"]
    end
    
    subgraph Firms["🏭 FIRMS (100)"]
        F_revenue["Revenue"]
        F_cash["Cash"]
        F_wages["Wage Bill"]
        F_profits["Profits"]
        F_investment["Investment<br/>─────────<br/>IF profit >2%<br/>AND capacity >75%"]
        F_capital["Capital Stock<br/>─────────<br/>-1%/month decay"]
        F_productivity["Productivity<br/>─────────<br/>+0.05%/month TFP<br/>+boost from investment"]
    end
    
    subgraph Government["🏛️ GOVERNMENT"]
        G_taxes["Tax Revenue"]
        G_spending["Spending<br/>─────────<br/>Base: 16% of GDP<br/>+50% per 1% unemp<br/>above 5% target"]
        G_debt["Debt"]
    end
    
    subgraph Banks["🏦 COMMERCIAL BANK"]
        B_deposits["Deposits"]
        B_loans["Loans<br/>─────────<br/>7% interest<br/>80% max LTV<br/>~30% firms start with loans"]
        B_reserves["Reserves (10%)"]
    end
    
    subgraph CentralBank["🏛️ CENTRAL BANK"]
        CB_rate["Base Rate: 5%"]
    end
    
    %% Core circular flow
    HH_consumption -->|"Buy goods"| F_revenue
    F_revenue --> F_cash
    F_cash -->|"Pay workers"| F_wages
    F_wages --> HH_income
    HH_income --> HH_wealth
    HH_wealth --> HH_consumption
    
    %% Profit distribution (DYNAMIC)
    F_cash --> F_profits
    F_profits -->|"30-50% Dividends<br/>(dynamic based on health)"| HH_income
    F_profits -->|"50-70% Retained"| F_cash
    
    %% Investment & Productivity
    F_cash -->|"Internal funds (20%)"| F_investment
    B_loans -->|"External funds"| F_investment
    F_investment -->|"+8%/period"| F_capital
    F_investment -.->|"Learning by doing"| F_productivity
    
    %% Government (STABLE CONFIG)
    HH_income -->|"16% income tax"| G_taxes
    F_profits -->|"10% corp tax"| G_taxes
    G_spending -->|"Buy from contractors<br/>(1/3 of firms)"| F_revenue
    G_taxes --> G_spending
    G_spending -.->|"Deficit if spending > taxes"| G_debt
    
    %% Banking
    HH_wealth -->|"Deposits (3% interest)"| B_deposits
    B_deposits --> B_reserves
    B_reserves --> B_loans
    B_loans -->|"Working capital"| F_cash
    CB_rate -->|"Sets rates"| B_loans
```

---

## Production & Pricing Flow

```mermaid
flowchart TD
    subgraph Productivity["📈 PRODUCTIVITY GROWTH"]
        TFP["Baseline TFP<br/>+0.05%/month<br/>(~0.6%/year)"]
        InvBoost["Investment Boost<br/>─────────<br/>(investment/capital) × 0.1%"]
        ProdCap["Cap: 10x base"]
    end
    
    subgraph Production["🏭 PRODUCTION (Demand-Responsive)"]
        Capacity["Potential Output<br/>= min(labor × productivity,<br/>capital × cap_productivity)"]
        DemandCap["Demand Cap<br/>= expected_demand × 1.1"]
        MinOutput["Floor: 50% of expected_demand<br/>(relative to demand, not capacity!)"]
        ActualOutput["Actual Output<br/>= clamp(demand_cap, floor, potential)"]
    end
    
    subgraph Pricing["💰 DYNAMIC PRICING"]
        InvCoverage{"Inventory<br/>Coverage?"}
        HighInv["> 3 months<br/>→ markup -1%"]
        LowInv["< 1 month<br/>→ markup +1%"]
        NormalInv["1-3 months<br/>→ no change"]
        MarkupBounds["Bounds: 5% to 40%"]
        Price["Price = (wage/productivity) × (1 + markup)"]
    end
    
    TFP --> ActualOutput
    InvBoost --> ActualOutput
    Capacity --> ActualOutput
    DemandCap --> ActualOutput
    MinOutput --> ActualOutput
    
    ActualOutput -->|"Add to inventory"| InvCoverage
    InvCoverage -->|"> 3mo"| HighInv
    InvCoverage -->|"< 1mo"| LowInv
    InvCoverage -->|"1-3mo"| NormalInv
    HighInv --> MarkupBounds
    LowInv --> MarkupBounds
    NormalInv --> MarkupBounds
    MarkupBounds --> Price
```

> **Key Fix (2026-02-01):** Production floor is now 50% of *expected_demand*, not 20% of *capacity*. This prevents overproduction when capacity >> demand.

---

## Labor Market Flow

```mermaid
flowchart LR
    subgraph Demand["📊 DEMAND FORECASTING"]
        Sales["This Period's Sales"]
        History["Sales History<br/>(6 periods)"]
        EMA["EMA Forecast<br/>─────────<br/>α = 0.3<br/>(30% weight on newest)"]
    end
    
    subgraph Target["🎯 TARGET CALCULATION"]
        Raw["Raw Target<br/>= Demand × 1.1 / Productivity"]
        Smooth["Smoothed Target<br/>─────────<br/>⚠️ 92% old + 8% new<br/>AND max 8% change/period"]
    end
    
    subgraph Adjust["⚙️ WORKFORCE ADJUSTMENT"]
        Compare{"Target vs<br/>Current?"}
        Layoff["LAYOFFS<br/>─────────<br/>Max 5%/period<br/>LIFO (last hired first)"]
        Hire["HIRING<br/>─────────<br/>Match unemployed<br/>if wage ≥ reservation"]
        NoChange["No Change"]
    end
    
    Sales --> History
    History --> EMA
    EMA --> Raw
    Raw --> Smooth
    Smooth --> Compare
    Compare -->|"Target < Current"| Layoff
    Compare -->|"Target > Current"| Hire
    Compare -->|"Equal"| NoChange
    
    style Smooth fill:#ffcccc
```

**⚠️ Known Issue:** The 92%/8% smoothing + 8% cap makes employment extremely sticky. Takes ~10 years to respond to demand changes.

---

## Investment Decision Flow

```mermaid
flowchart TD
    subgraph Triggers["📈 INVESTMENT TRIGGERS"]
        Profit{"Profit Rate<br/>> 2%?"}
        Capacity{"Capacity Util<br/>> 75%?"}
    end
    
    subgraph Funding["💰 FUNDING"]
        Internal["Internal Funds<br/>─────────<br/>20% from retained earnings<br/>+ available cash"]
        External["Bank Loan<br/>─────────<br/>IF leverage < 80%<br/>Rate: 5%"]
        Enough{"Enough<br/>funds?"}
    end
    
    subgraph Execute["🔧 EXECUTION"]
        Invest["Execute Investment<br/>─────────<br/>Fill 8% of capacity gap"]
        AddCapital["Add to Capital Stock"]
        ProdBoost["Productivity Boost<br/>─────────<br/>(investment/capital) × 0.1%"]
    end
    
    subgraph Decay["📉 DEPRECIATION"]
        Depreciate["Capital decays<br/>1%/month (~11%/year)"]
    end
    
    Profit -->|No| NoInvest["No Investment"]
    Profit -->|Yes| Capacity
    Capacity -->|No| NoInvest
    Capacity -->|Yes| Internal
    Internal --> Enough
    Enough -->|No| External
    External -->|Denied| NoInvest
    External -->|Approved| Invest
    Enough -->|Yes| Invest
    Invest --> AddCapital
    Invest --> ProdBoost
    AddCapital --> Depreciate
```

---

## Dividend Distribution (Dynamic)

```mermaid
flowchart TD
    subgraph Check["📊 FIRM HEALTH CHECK"]
        Profitable{"Profit > 0?"}
        Margin{"Profit<br/>Margin?"}
        Cash{"Cash<br/>Position?"}
    end
    
    subgraph Rates["💵 DIVIDEND RATE"]
        Rate50["50% (full rate)"]
        Rate30["30% (margin < 5%)"]
        Rate15["15% (margin < 2%)"]
        Rate0["0% (preserve cash)"]
    end
    
    subgraph Distribute["📤 DISTRIBUTION"]
        PayDiv["Pay to Households<br/>proportional to wealth"]
    end
    
    Profitable -->|No| Rate0
    Profitable -->|Yes| Margin
    Margin -->|"> 5%"| Cash
    Margin -->|"2-5%"| Rate30
    Margin -->|"< 2%"| Rate15
    Cash -->|"> 2mo wages"| Rate50
    Cash -->|"1-2mo wages"| Rate30
    Cash -->|"< 1mo wages"| Rate0
    
    Rate50 --> PayDiv
    Rate30 --> PayDiv
    Rate15 --> PayDiv
```

---

## Firm Entry/Exit Flow

```mermaid
flowchart TD
    subgraph Exit["🚪 FIRM EXIT"]
        Losses{"Losses for<br/>6+ months?"}
        Bankrupt["BANKRUPTCY<br/>─────────<br/>• Workers laid off<br/>• Loans written off<br/>• Firm removed"]
    end
    
    subgraph Entry["🆕 FIRM ENTRY"]
        AvgProfit{"Industry avg<br/>profit > 10%?"}
        Unemployed{"Unemployment<br/>> 4%?"}
        Credit{"Credit available<br/>> $8,000?"}
        NewFirm["NEW FIRM<br/>─────────<br/>• Capital: $500<br/>• Cash: $1,000<br/>• Min 5 employees"]
    end
    
    subgraph Caps["📊 CAPS"]
        MaxFirms["Max 150 firms"]
        EntryRate["Max 1% entry/period"]
    end
    
    Losses -->|Yes| Bankrupt
    Losses -->|No| Continue["Continue Operating"]
    
    AvgProfit -->|No| NoEntry["No Entry"]
    AvgProfit -->|Yes| Unemployed
    Unemployed -->|No| NoEntry
    Unemployed -->|Yes| Credit
    Credit -->|No| NoEntry
    Credit -->|Yes| MaxFirms
    MaxFirms -->|At cap| NoEntry
    MaxFirms -->|Below cap| EntryRate
    EntryRate --> NewFirm
```

---

## Wage Dynamics Flow

```mermaid
flowchart LR
    subgraph Market["📊 LABOR MARKET STATE"]
        Tightness["Labor Tightness<br/>= Vacancies / Unemployed"]
        UnempRate["Unemployment Rate<br/>= Unemployed / Total"]
    end
    
    subgraph Assessment["🔍 MARKET ASSESSMENT"]
        Combine{"Both metrics"}
        Tight["TIGHT MARKET<br/>─────────<br/>Unemp < 5% with demand<br/>OR tightness > 1.0"]
        Slack["SLACK MARKET<br/>─────────<br/>Unemp > 10%<br/>AND tightness < 0.5"]
        Equilibrium["EQUILIBRIUM<br/>─────────<br/>Low unemp + low vacancies<br/>= balanced, no change"]
    end
    
    subgraph Adjustment["⚖️ WAGE ADJUSTMENT"]
        Up["RAISE WAGES<br/>─────────<br/>Max +0.5%/month<br/>(~6%/year cap)"]
        Down["CUT WAGES<br/>─────────<br/>Max -0.5%/month<br/>× 0.5 stickiness<br/>= -0.25% effective"]
        NoChange["NO CHANGE"]
    end
    
    subgraph Bounds["📏 BOUNDS"]
        Floor["Wage Floor: $5<br/>(min_wage)"]
        Reservation["Worker Reservation<br/>─────────<br/>Starts: 1.05× current<br/>Decays: 2%/month<br/>when unemployed"]
    end
    
    Tightness --> Combine
    UnempRate --> Combine
    Combine --> Tight
    Combine --> Slack
    Combine --> Equilibrium
    Tight --> Up
    Slack --> Down
    Equilibrium --> NoChange
    Up --> Floor
    Down --> Floor
```

> **Key Fix (2026-02-01):** Wage adjustment now uses BOTH tightness AND unemployment rate. Low unemployment + low vacancies = equilibrium (no wage change), not slack market. This prevents the deflation spiral where wages would fall despite full employment.

---

## Simulation Step Sequence (17 Phases)

| # | Phase | Key Actions | Thresholds/Notes |
|---|-------|-------------|------------------|
| 1 | **Observation** | Collect metrics from last period | |
| 2 | **Banking** | Reset accounting, pay deposit interest | 3% deposit rate |
| 3 | **Credit** | Process loan requests/payments | 7% lending rate, 80% LTV |
| 4 | **Investment** | Firms invest in capital | Triggers: >2% profit, >75% capacity |
| 5 | **Production** | Productivity growth → demand-capped output → dynamic markup | TFP +0.05%/mo, output ≤ 1.1× demand |
| 6 | **Wage Dynamics** | Adjust wages based on tightness | ±0.5%/month max |
| 7 | **Labor Market** | Forecast → target → hire/fire | 92%/8% smoothing, 5% layoff cap |
| 8 | **Wage Payment** | Firms pay employees | |
| 9 | **Fiscal** | Collect taxes, calc govt spending | 16% income, 10% corp tax |
| 10 | **Consumption** | Calculate household demand | MPC × income + wealth draw |
| 11 | **Market Clearing** | Match supply/demand, execute sales | Price sensitivity β=2.0 |
| 12 | **Inventory** | Adjust expected demand | Target: 2 months coverage |
| 13 | **Profit Calc** | Revenue - costs = profit | |
| 13b | **Dividends** | Dynamic distribution to households | 0-50% based on health |
| 14 | **Firm Dynamics** | Bankruptcies, new entry | 6mo losses → exit, 10% profit → entry |
| 15 | **Stabilizers** | UI fund contributions/payments | 2% contribution, 40% replacement |
| 15b | **Govt Employment** | Emergency hiring | Only if unemployment >15% |
| 16 | **Bank Accounting** | Calculate bank profit | |
| 17 | **Data Collection** | Record metrics | |

---

## Key Parameters (Current Config)

### Productivity (NEW)
| Parameter | Value | Effect |
|-----------|-------|--------|
| `base_growth_rate` | **0.05%/month** | ~0.6%/year baseline TFP |
| `investment_boost` | 0.1% | Extra productivity per investment/capital ratio |
| `max_productivity` | 10.0 | Cap to prevent runaway |

### Pricing (NEW)
| Parameter | Value | Effect |
|-----------|-------|--------|
| `min_markup` | 5% | Floor for price markup |
| `max_markup` | 40% | Ceiling for price markup |
| `markup_adjustment_speed` | 1%/period | How fast prices respond to inventory |
| `high_inventory_threshold` | 3 months | Cut prices above this |
| `low_inventory_threshold` | 1 month | Raise prices below this |

### Government
| Parameter | Value | Effect |
|-----------|-------|--------|
| `income_tax_rate` | **16%** | Flat tax on wages |
| `corporate_tax_rate` | 10% | Tax on profits |
| `base_spending` | **16%** of potential GDP | Counter-cyclical baseline |
| `target_unemployment` | 5% | NAIRU for spending calc |
| `spending_response` | 0.5 | +50% spending per 1% above target |

### Investment & Dividends
| Parameter | Value | Effect |
|-----------|-------|--------|
| `profit_threshold` | 2% | Min profit rate to invest |
| `capacity_gap_threshold` | 75% | Min utilization to invest |
| `investment_rate` | 8%/period | Speed of capacity expansion |
| `depreciation_rate` | 1%/month | ~11% annual capital decay |
| `dividend_rate` | **50% (dynamic)** | Reduced when struggling |
| `internal_finance_rate` | 20% | From retained earnings |
| `max_leverage` | 80% | Debt/equity limit |

### Labor Market
| Parameter | Value | Effect |
|-----------|-------|--------|
| `target_smoothing` | 92%/8% | Very sticky employment |
| `max_workforce_change` | 8%/period | Cap on target change |
| `max_layoff_rate` | 5%/period | Firing speed limit |
| `EMA_alpha` | 0.3 | Demand forecast smoothing |
| `sales_history_length` | 6 periods | Lookback window |

### Wages
| Parameter | Value | Effect |
|-----------|-------|--------|
| `max_wage_increase` | **0.5%/month** | ~6% annual cap |
| `max_wage_decrease` | 0.5%/month | Before stickiness |
| `downward_stickiness` | 0.5 | Effective: -0.25%/month |
| `min_wage` | $5 | Floor |
| `reservation_decay` | 2%/month | Unemployed accept less over time |

### Firm Dynamics
| Parameter | Value | Effect |
|-----------|-------|--------|
| `exit_loss_months` | 6 | Bankruptcy threshold |
| `entry_profit_threshold` | 10% | Industry profit to attract entry |
| `min_unemployment_for_entry` | 4% | Need labor slack |
| `min_entry_credit` | $8,000 | Credit requirement |
| `max_firms` | 150 | Population cap |
| `entry_rate` | 1%/period | Max entry speed |

### Initial State (NEW)
| Parameter | Value | Effect |
|-----------|-------|--------|
| `initial_loans_percent` | ~30% of firms | Start with working capital loans |
| `initial_loan_size` | 1-3mo wages | Simulates mid-cycle economy |

---

## Agent Balance Sheets

### Household
```
Assets:   Wealth (cash) + Bank Deposits
Income:   Wages + Dividends + UI Benefits + Deposit Interest
Outflow:  Consumption (MPC-based) + Income Tax (16%)
```

### Firm  
```
Assets:      Cash + Inventory (valued at price) + Capital Stock
Liabilities: Working Capital Loans + Investment Loans
Equity:      Net Worth = Assets - Liabilities
State:       Productivity (grows over time)
Income:      Revenue from sales (households + govt)
Outflow:     Wages + Loan Interest + Dividends (0-50%) + Corp Tax (10%) + Investment
```

### Government
```
Income:   Income Tax (16% of wages) + Corporate Tax (10% of profits)
Outflow:  Purchases from contractor firms (16% GDP baseline + counter-cyclical)
Deficit:  Spending - Revenue (adds to debt)
Debt:     Accumulated deficits
```

### Commercial Bank
```
Assets:      Reserves (10% of deposits) + Loans Outstanding
Liabilities: Household Deposits
Equity:      Capital (8% requirement)
Income:      Interest on loans (7%)
Outflow:     Interest on deposits (3%)
Spread:      4% net interest margin
```

### Unemployment Fund
```
Income:   2% payroll contribution from employed
Outflow:  40% wage replacement to unemployed
Balance:  Buffer for economic shocks
```

---

## Known Issues & Areas for Improvement

1. **Employment too sticky** — 92%/8% smoothing means ~10 years to respond to demand changes. Consider loosening to 80%/20%.

2. **Initial state transition** — Economy starts at 98% employment, may take time to find natural equilibrium. Consider burn-in period.

3. ~~**Policy overcorrection**~~ — Now using dynamic pricing to self-stabilize.

4. ~~**Production ignores demand**~~ — FIXED: Output now capped at 1.1× expected demand.

5. ~~**Static markup/prices**~~ — FIXED: Markup adjusts ±1%/period based on inventory.

6. ~~**Static dividends**~~ — FIXED: Dividend rate now dynamic (0-50% based on firm health).

7. ~~**No productivity growth**~~ — FIXED: 0.6%/year baseline + investment boost.

8. ~~**Production floor overrides demand cap**~~ — FIXED (2026-02-01): Floor was 20% of *capacity*, now 50% of *expected_demand*. This was causing overproduction when capacity >> demand.

9. ~~**Wages fall despite full employment**~~ — FIXED (2026-02-01): Wage adjustment used only vacancy/unemployed ratio. Low unemployment + low vacancies was treated as "slack" when it's actually equilibrium. Now uses both unemployment rate AND tightness.
