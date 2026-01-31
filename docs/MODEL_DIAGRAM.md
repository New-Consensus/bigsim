# EconSim Model Documentation

## Circular Flow of Money

```mermaid
flowchart TB
    subgraph Households["👥 HOUSEHOLDS (1000)"]
        HH_wealth["Wealth/Savings"]
        HH_income["Income"]
        HH_consumption["Consumption"]
    end
    
    subgraph Firms["🏭 FIRMS (100)"]
        F_revenue["Revenue"]
        F_cash["Cash"]
        F_wages["Wage Bill"]
        F_profits["Profits"]
        F_investment["Investment"]
        F_capital["Capital Stock"]
    end
    
    subgraph Government["🏛️ GOVERNMENT"]
        G_taxes["Tax Revenue"]
        G_spending["Spending"]
        G_debt["Debt"]
    end
    
    subgraph Banks["🏦 BANKS"]
        B_deposits["Deposits"]
        B_loans["Loans"]
        B_reserves["Reserves"]
    end
    
    %% Core circular flow
    HH_consumption -->|"Buy goods"| F_revenue
    F_revenue --> F_cash
    F_cash -->|"Pay workers"| F_wages
    F_wages --> HH_income
    HH_income --> HH_wealth
    HH_wealth --> HH_consumption
    
    %% Profit distribution
    F_cash --> F_profits
    F_profits -->|"70% Dividends"| HH_income
    F_profits -->|"30% Retained"| F_cash
    
    %% Investment
    F_cash -->|"Internal funds"| F_investment
    B_loans -->|"External funds"| F_investment
    F_investment --> F_capital
    F_capital -->|"1%/month depreciation"| F_capital
    
    %% Government
    HH_income -->|"12% income tax"| G_taxes
    F_profits -->|"10% corp tax"| G_taxes
    G_spending -->|"Buy from firms"| F_revenue
    G_spending -->|"Pay govt workers"| HH_income
    G_taxes --> G_spending
    G_spending -->|"Deficit"| G_debt
    
    %% Banking
    HH_wealth -->|"Deposits"| B_deposits
    B_deposits --> B_reserves
    B_reserves -->|"Lending capacity"| B_loans
```

## Money Flow Issues (Current Bugs)

### The Leak: Firm Cash Accumulation
```
Revenue → Firms → 70% dividends → Households → Consumption → Revenue ✓
                → 30% retained → Firm Cash (ACCUMULATES) ✗
```

**Problem**: Retained earnings should fund investment, but investment triggers are too slow.
Investment isn't keeping up with profit accumulation.

### The Stickiness: Labor Market
```
Expected Demand → Target Employees → Actual Hiring/Firing
       ↑                                      │
       └──────── 92%/8% smoothing ────────────┘
```

**Problem**: Target employees barely changes (smoothing too strong).
Employment locked at 980 regardless of economic conditions.

---

## Simulation Step Sequence (17 Phases)

| Phase | Name | What Happens |
|-------|------|--------------|
| 1 | Observation | Collect metrics from last period |
| 2 | Banking | Reset bank accounting, pay deposit interest |
| 3 | Credit | Process working capital loan requests/payments |
| 4 | **Investment** | Firms decide to invest, get loans, buy capital |
| 5 | Production | Calculate output = min(labor, capital) |
| 6 | Wage Dynamics | Adjust wages based on labor market tightness |
| 7 | **Labor Market** | Update expected demand → target employees → hire/fire |
| 8 | Wage Payment | Firms pay employees |
| 9 | **Fiscal** | Collect taxes, calculate govt spending |
| 10 | Consumption | Calculate household demand |
| 11 | **Market Clearing** | Households buy goods, govt buys goods, investment demand |
| 12 | Inventory | Adjust expected demand based on inventory levels |
| 13 | Profit Calc | Revenue - costs = profit, update retained earnings |
| 13b | **Dividends** | 70% of profits → households |
| 14 | Firm Dynamics | Bankruptcies, new firm entry |
| 15 | Stabilizer | UI fund contributions/payments |
| 15b | Govt Employment | Direct hiring if unemployment >15% |
| 16 | Bank Accounting | Calculate bank profit |
| 17 | Data Collection | Collect metrics for this step |

---

## Current Parameters

### Government
| Parameter | Value | Notes |
|-----------|-------|-------|
| income_tax_rate | 12% | Flat tax on wages |
| corporate_tax_rate | 10% | Tax on profits |
| base_spending | 18% of GDP | Baseline purchases |
| target_unemployment | 5% | NAIRU assumption |
| spending_response | 0.5 | Counter-cyclical multiplier |

### Investment
| Parameter | Value | Notes |
|-----------|-------|-------|
| profit_threshold | 2% | Min profit rate to invest |
| capacity_gap_threshold | 75% | Min utilization to invest |
| investment_rate | 8% | Fill this much of gap/period |
| depreciation_rate | 1%/month | ~11% annual |
| dividend_rate | 70% | Rest retained |
| max_leverage | 0.8 | Debt/equity limit |

### Labor Market
| Parameter | Value | Notes |
|-----------|-------|-------|
| wage_adjustment_speed | 0.03 | How fast wages adjust |
| max_wage_increase | 3%/month | Cap on raises |
| max_wage_decrease | 1.5%/month | Downward rigidity |
| target_smoothing | 92%/8% | Old/new target blend |
| max_workforce_change | 10%/period | Hiring/firing cap |
| max_layoff_rate | 5%/period | Firing cap |

### Wages
| Parameter | Value | Notes |
|-----------|-------|-------|
| base_wage | 10.0 | Starting wage |
| min_wage | 5.0 | Floor |

---

## Agent Balance Sheets

### Household
```
Assets:  Wealth (cash + deposits)
Income:  Wages + Dividends + UI Benefits + Interest
Outflow: Consumption + Taxes
```

### Firm  
```
Assets:  Cash + Inventory + Capital Stock
Liabilities: Working Capital Loans + Investment Loans
Equity:  Net Worth = Assets - Liabilities
Income:  Revenue (sales to HH + Govt + other firms)
Outflow: Wages + Interest + Dividends + Taxes + Investment
```

### Government
```
Income:  Income Tax + Corporate Tax
Outflow: Goods Purchases + Govt Worker Wages + UI Backstop
Deficit: Spending - Revenue
Debt:    Accumulated Deficits
```

### Commercial Bank
```
Assets:  Reserves + Loans Outstanding
Liabilities: Deposits
Equity:  Capital
Income:  Interest on Loans
Outflow: Interest on Deposits
```

---

## Known Issues

1. **GDP Shrinking (-1%/year)**: Wages fall to floor, consumption falls, no growth
2. **Debt Exploding (4400% GDP)**: Govt deficit-spends to maintain employment
3. **Firm Cash Accumulating**: Investment not draining profits fast enough
4. **Employment Stuck at 98%**: Labor market too smoothed, no dynamics
5. **Bank Loans = 0**: Firms fund investment internally, don't need loans
