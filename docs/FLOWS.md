# Economic Flows Map

Complete map of money, goods, and labor flows between entities in EconSim.

---

## Entities

| Entity | Role | Key State Variables |
|--------|------|---------------------|
| **Household** | Worker/Consumer | wealth, deposits, income, wage, employed, mpc |
| **Firm** | Producer/Employer | cash, inventory, employees, capital_stock, wage_offer, price |
| **Government** | Fiscal Policy | tax_revenue, spending, debt, potential_gdp |
| **Central Bank** | Lender of Last Resort | reserves, loans_outstanding, base_interest_rate |
| **Commercial Bank** | Credit Intermediary | deposits, reserves, loans_outstanding, capital |
| **Unemployment Fund** | Auto-Stabilizer | balance, benefit_rate, contribution_rate |

---

## Money Flows (→ = money direction)

### 1. WAGE PAYMENTS (Firm → Household)
```
Firm.cash -= wage_bill
Household.wealth += wage
Household.income = wage
```
- **Phase**: 8 (Wage Payment)
- **Trigger**: Every period for employed workers
- **Amount**: `firm.wage_offer × n_employees`

### 2. CONSUMPTION (Household → Firm)
```
Household.wealth -= consumption
Firm.revenue += sales × price
Firm.cash += revenue
```
- **Phase**: 11 (Market Clearing)
- **Trigger**: Households spend based on MPC
- **Amount**: `mpc × income + wealth_draw`

### 3. INCOME TAX (Household → Government)
```
Household.wealth -= wage × income_tax_rate
Government.tax_revenue += income_tax
```
- **Phase**: 9 (Government Fiscal)
- **Trigger**: Employed workers pay taxes
- **Amount**: `total_wages × 0.12` (12% flat rate)

### 4. CORPORATE TAX (Firm → Government)
```
Firm.cash -= profit × corporate_tax_rate
Government.tax_revenue += corporate_tax
```
- **Phase**: 9 (Government Fiscal)
- **Trigger**: Profitable firms only
- **Amount**: `positive_profits × 0.10` (10% rate)

### 5. GOVERNMENT SPENDING (Government → Firm)
```
Government.spending = base_spending × (1 + counter_cyclical_adjustment)
Firm.revenue += govt_spending_share
Firm.inventory -= units_bought
```
- **Phase**: 11 (Market Clearing)
- **Trigger**: Every period
- **Amount**: `18% of potential_gdp × adjustment` (counter-cyclical)

### 6. GOVERNMENT WAGES (Government → Household)
```
Household.income += govt_wage_rate
Household.wealth += govt_wage_rate
Government.spending += govt_wage_bill
```
- **Phase**: 15b (Direct Employment)
- **Trigger**: Government employees (employer_id = -1)
- **Amount**: `avg_wage × 0.60 per worker`

### 7. UNEMPLOYMENT BENEFITS (Fund → Household)
```
Fund.balance -= benefit_per_person × n_unemployed
Household.income += benefit
Household.wealth += benefit
```
- **Phase**: 15 (Stabilizer)
- **Trigger**: Unemployed households
- **Amount**: `avg_wage × 0.70 per person` (70% replacement)

### 8. UI CONTRIBUTIONS (Household → Fund)
```
Fund.balance += total_wages × contribution_rate
```
- **Phase**: 15 (Stabilizer)
- **Trigger**: Payroll tax on all employed
- **Amount**: `total_wages × 0.03` (3% payroll tax)

### 9. DIVIDENDS (Firm → Household)
```
Firm.cash -= profit × dividend_rate
Household.wealth += dividend_share (proportional to wealth)
```
- **Phase**: 13b (Dividend Distribution)
- **Trigger**: Firms with positive profits
- **Amount**: `positive_profits × 0.70` (70% payout)

### 10. DEPOSIT INTEREST (Commercial Bank → Household)
```
Household.income += deposits × (deposit_rate / 12)
Household.wealth += interest
Household.deposits += interest
```
- **Phase**: 2 (Banking)
- **Trigger**: Every period for all depositors
- **Amount**: `deposits × 0.03 / 12` (3% annual)

### 11. INVESTMENT SPENDING (Firm → Firm)
```
Investing_Firm.cash -= investment
Supplier_Firm.revenue += investment_share
Supplier_Firm.inventory -= units_bought
```
- **Phase**: 11 (Market Clearing, investment-as-demand)
- **Trigger**: Firms investing in capital
- **Amount**: Allocated proportionally by firm size

### 12. WORKING CAPITAL LOANS (Central Bank → Firm)
```
Bank.loans_outstanding += loan_amount
Firm.loan_balance += loan_amount
Firm.cash += loan_amount
```
- **Phase**: 3 (Credit)
- **Trigger**: Firms with cash < wage_bill
- **Amount**: Up to `wage_bill shortfall`

### 13. LOAN REPAYMENT (Firm → Central Bank)
```
Firm.cash -= principal + interest
Firm.loan_balance -= principal
Bank.loans_outstanding -= principal
```
- **Phase**: 3 (Credit)
- **Trigger**: Every period for indebted firms
- **Amount**: `10% of balance + monthly interest`

### 14. INVESTMENT LOANS (Commercial Bank → Firm)
```
CommercialBank.loans_outstanding += loan
Firm.investment_loan += loan
Firm.cash += loan
```
- **Phase**: 4 (Investment)
- **Trigger**: Firms investing beyond internal funds
- **Amount**: Limited by leverage constraint

### 15. INVESTMENT LOAN REPAYMENT (Firm → Commercial Bank)
```
Firm.cash -= principal + interest
Firm.investment_loan -= principal
CommercialBank receives payment
```
- **Phase**: 4 (Investment)
- **Trigger**: Monthly amortization
- **Amount**: `5% of balance + interest @ 5% annual`

---

## Goods Flows

### 1. PRODUCTION (Labor + Capital → Inventory)
```
output = min(employees × productivity, capital_stock × capital_productivity)
Firm.inventory += output
```
- **Phase**: 5 (Production)
- **Leontief**: Output limited by scarcer factor

### 2. SALES TO HOUSEHOLDS (Inventory → Consumption)
```
Firm.inventory -= units_sold
Firm.sales += units_sold
```
- **Phase**: 11 (Market Clearing)
- **Allocation**: By price attractiveness (logit model)

### 3. SALES TO GOVERNMENT (Inventory → Govt Purchases)
```
Firm.inventory -= govt_units_bought
Firm.sales += govt_units_bought
```
- **Phase**: 11 (Market Clearing)
- **Allocation**: Proportional to firm capacity

### 4. INVESTMENT GOODS (Inventory → Capital)
```
Firm.inventory -= investment_units  (from supplier firms)
Firm.capital_stock += capital_added (for investing firm)
```
- **Phase**: 4 + 11
- **Conversion**: `capital_added = investment / (wage × 10)`

### 5. INVENTORY DEPRECIATION
```
Firm.inventory *= (1 - 0.02)
```
- **Phase**: 12 (Inventory Management)
- **Rate**: 2% monthly spoilage

### 6. CAPITAL DEPRECIATION
```
Firm.capital_stock *= (1 - depreciation_rate)
```
- **Phase**: 4 (Investment)
- **Rate**: 1% monthly (~11% annual)

---

## Labor Flows

### 1. HIRING (Unemployed → Employed)
```
Firm.employees.push(household_id)
Household.employed = true
Household.employer_id = firm_id
Household.wage = firm.wage_offer
```
- **Phase**: 7 (Labor Market)
- **Matching**: Random shuffle, wage ≥ reservation_wage

### 2. LAYOFFS (Employed → Unemployed)
```
Firm.employees.pop(household_id)
Household.employed = false
Household.employer_id = nothing
Household.wage = 0
```
- **Phase**: 7 (Labor Market)
- **Rate**: Max 5% of workforce per period (LIFO)

### 3. GOVERNMENT HIRING (Unemployed → Govt Employee)
```
Household.employed = true
Household.employer_id = -1  # Government
Household.wage = avg_wage × 0.60
```
- **Phase**: 15b (Direct Employment)
- **Trigger**: Unemployment > 15%
- **Rate**: 10% of excess, max 25 per period

---

## Potential Issues Identified

### ⚠️ Flow Imbalances to Investigate

1. **Deposit Interest Accumulation**
   - Interest adds to deposits each period
   - But deposits never explicitly drawn down for consumption
   - Wealth and deposits may diverge

2. **Investment-as-Demand Timing**
   - Investment spending goes to firms as revenue
   - But capital goods not explicitly from inventory
   - May create money without corresponding goods flow

3. **Government Wage Bill Double-Counting**
   - `govt.spending` includes goods purchases + wage bill
   - Wage bill added separately in Phase 15b
   - Check deficit calculation: `deficit = spending - tax_revenue`

4. **Unemployment Fund Backstop**
   - If fund depleted, central bank provides backstop
   - But this isn't tracked as debt anywhere
   - Money appears from nowhere

5. **Commercial Bank Loan Creation**
   - `make_loan!` increases `loans_outstanding`
   - But doesn't create corresponding deposit (noted in code)
   - Money injection pathway unclear

6. **Retained Earnings vs Cash**
   - `retained_earnings` accumulated separately from `cash`
   - Investment can draw from both
   - Potential double-counting if not careful

### ⚠️ Missing Flows

1. **No Interest on Working Capital Loans**
   - Firms pay `interest_due` but calculation unclear
   - Should be `loan_balance × (lending_rate / 12)`

2. **No Household Deposit Withdrawals**
   - Consumption comes from `wealth`
   - But deposits are subset of wealth
   - Explicit withdrawal pathway missing

3. **No Bank Dividend to Households**
   - Bank retains 80% of profits
   - 20% dividend goes... nowhere?
   - Should flow to wealthy households

---

## Flow Diagram (ASCII)

```
                           TAXES
                    ┌────────────────────┐
                    │                    ▼
┌─────────┐  wages  │   ┌────────────┐  tax   ┌────────────┐
│  FIRM   │─────────┼──▶│ HOUSEHOLD  │───────▶│ GOVERNMENT │
└────┬────┘         │   └─────┬──────┘        └──────┬─────┘
     │              │         │ consumption          │
     │ dividends    │         ▼                      │ spending
     │◀─────────────┼─────────┤                      │
     │              │         │                      ▼
     │              │   ┌─────┴──────┐         ┌─────────┐
     │              │   │   GOODS    │◀────────│ DEMAND  │
     │              │   │   MARKET   │         └─────────┘
     │              │   └────────────┘
     │              │
     │   loans      │   ┌────────────┐
     │◀─────────────┼───│   BANKS    │
     │              │   └─────┬──────┘
     │  investment  │         │ interest
     │  loans       │         ▼
     ▼              │   ┌────────────┐
┌─────────┐         └──▶│  DEPOSITS  │
│ CAPITAL │             └────────────┘
└─────────┘

┌──────────────────────────────────────┐
│         UNEMPLOYMENT FUND            │
│  contributions ──▶ balance ──▶ benefits
└──────────────────────────────────────┘
```

---

*Last updated: 2026-02-01*
