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
    end
    
    subgraph Government["🏛️ GOVERNMENT"]
        G_taxes["Tax Revenue"]
        G_spending["Spending<br/>─────────<br/>Base: 16% of GDP<br/>+50% per 1% unemp<br/>above 5% target"]
        G_debt["Debt"]
    end
    
    subgraph Banks["🏦 COMMERCIAL BANK"]
        B_deposits["Deposits"]
        B_loans["Loans<br/>─────────<br/>7% interest<br/>80% max LTV"]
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
    
    %% Profit distribution (STABLE CONFIG)
    F_cash --> F_profits
    F_profits -->|"50% Dividends"| HH_income
    F_profits -->|"50% Retained"| F_cash
    
    %% Investment
    F_cash -->|"Internal funds (20%)"| F_investment
    B_loans -->|"External funds"| F_investment
    F_investment -->|"+8%/period"| F_capital
    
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
    AddCapital --> Depreciate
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
    end
    
    subgraph Adjustment["⚖️ WAGE ADJUSTMENT"]
        Direction{"Tightness?"}
        Up["RAISE WAGES<br/>─────────<br/>Max +0.5%/month<br/>(~6%/year cap)"]
        Down["CUT WAGES<br/>─────────<br/>Max -0.5%/month<br/>× 0.5 stickiness<br/>= -0.25% effective"]
    end
    
    subgraph Bounds["📏 BOUNDS"]
        Floor["Wage Floor: $5<br/>(min_wage)"]
        Reservation["Worker Reservation<br/>─────────<br/>Starts: 1.05× current<br/>Decays: 2%/month<br/>when unemployed"]
    end
    
    Tightness --> Direction
    Direction -->|"> 1 (tight)"| Up
    Direction -->|"< 1 (slack)"| Down
    Up --> Floor
    Down --> Floor
```

**Note:** Downward wage stickiness (0.5×) means wages fall half as fast as they rise — realistic labor market feature.

---

## Simulation Step Sequence (17 Phases)

| # | Phase | Key Actions | Thresholds/Notes |
|---|-------|-------------|------------------|
| 1 | **Observation** | Collect metrics from last period | |
| 2 | **Banking** | Reset accounting, pay deposit interest | 3% deposit rate |
| 3 | **Credit** | Process loan requests/payments | 7% lending rate, 80% LTV |
| 4 | **Investment** | Firms invest in capital | Triggers: >2% profit, >75% capacity |
| 5 | **Production** | Output = min(labor capacity, capital capacity) | |
| 6 | **Wage Dynamics** | Adjust wages based on tightness | ±0.5%/month max |
| 7 | **Labor Market** | Forecast → target → hire/fire | 92%/8% smoothing, 5% layoff cap |
| 8 | **Wage Payment** | Firms pay employees | |
| 9 | **Fiscal** | Collect taxes, calc govt spending | 16% income, 10% corp tax |
| 10 | **Consumption** | Calculate household demand | MPC × income + wealth draw |
| 11 | **Market Clearing** | Match supply/demand, execute sales | Price sensitivity β=2.0 |
| 12 | **Inventory** | Adjust expected demand | Target: 2 months coverage |
| 13 | **Profit Calc** | Revenue - costs = profit | |
| 13b | **Dividends** | Distribute to households | 50% of profits |
| 14 | **Firm Dynamics** | Bankruptcies, new entry | 6mo losses → exit, 10% profit → entry |
| 15 | **Stabilizers** | UI fund contributions/payments | 2% contribution, 40% replacement |
| 15b | **Govt Employment** | Emergency hiring | Only if unemployment >15% |
| 16 | **Bank Accounting** | Calculate bank profit | |
| 17 | **Data Collection** | Record metrics | |

---

## Key Parameters (Stable Config)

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
| `dividend_rate` | **50%** | Rest retained for investment |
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
Income:      Revenue from sales (households + govt)
Outflow:     Wages + Loan Interest + Dividends (50%) + Corp Tax (10%) + Investment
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

2. **Initial state problem** — Economy starts at artificial 98% employment, takes years to find natural equilibrium. Consider burn-in period.

3. **Policy overcorrection** — LLM policy decisions cause inflation/deflation oscillations. Consider graduated policy changes with ramp-up.

4. **Bad loans accumulating** — May indicate credit standards too loose or firm exit too slow.
