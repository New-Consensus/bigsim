# EconSim Parameters Reference

Complete inventory of all tunable parameters with current values, realistic ranges, and sources.

---

## Quick Reference

| Category | Key Params | Current | **STABLE CONFIG** | Target Range |
|----------|------------|---------|-------------------|--------------|
| **Employment** | unemployment target | 5% | 5% | 3-8% |
| **Taxes** | income_tax_rate | 12% | **16%** | 10-25% |
| **Spending** | base_spending | 18% GDP | **16%** | 12-25% |
| **Dividends** | dividend_rate | 70% | **50%** | 30-80% |
| **Wages** | max_wage_increase | 3%/mo | **0.5%/mo** ⭐ | 0.3-1%/mo |

⭐ **Key finding**: The wage growth cap was the primary destabilizer. 3%/mo = 43%/yr compounding causes hyperinflation when unemployment hits 0%.

---

## 1. EconomyParams (Core)

| Parameter | Current | Description | Realistic Range | Notes |
|-----------|---------|-------------|-----------------|-------|
| `n_households` | 1000 | Number of households | 100-10000 | Scale factor |
| `n_firms` | 100 | Number of firms | 10-1000 | ~10:1 ratio |
| `base_wage` | 10.0 | Starting wage | 8-15 | Arbitrary units |
| `base_productivity` | 1.0 | Output per worker | 0.5-2.0 | Normalized |
| `base_markup` | 0.20 | Initial price markup | 0.10-0.40 | 20% typical |
| `initial_wealth` | 100.0 | Mean household wealth | 50-500 | ~10× wage |
| `wealth_inequality` | 0.5 | Lognormal std dev | 0.3-1.0 | Gini ~0.3-0.5 |
| `initial_firm_cash` | 1000.0 | Starting cash/firm | 500-5000 | ~2-6mo wages |
| `output_buffer` | 0.1 | Extra production | 0.05-0.20 | 10% buffer |

---

## 2. WageParams

| Parameter | Current | Description | Realistic Range | Notes |
|-----------|---------|-------------|-----------------|-------|
| `base_wage` | 10.0 | Reference wage | 8-15 | Same as above |
| `min_wage` | 5.0 | Wage floor | 3-8 | 50-80% of base |
| `wage_adjustment_speed` | 0.03 | Max adj/period | 0.01-0.05 | 3% moderate |
| `max_wage_increase` | **0.03** | Cap on increases | 0.02-0.05 | **43% annual max** |
| `max_wage_decrease` | 0.015 | Cap on decreases | 0.005-0.02 | Sticky downward |
| `downward_stickiness` | 0.5 | Asymmetry factor | 0.3-0.7 | Falls 50% slower |
| `reservation_premium` | 1.05 | Worker asks premium | 1.02-1.10 | 5% over current |
| `reservation_decay_rate` | 0.02 | Monthly decay if unemployed | 0.01-0.05 | 2%/month |

### 🔍 Research Notes
- US wage inflation historically 2-4%/year in normal times
- Our 3%/month cap = 43%/year, which is too high
- **Consider**: `max_wage_increase = 0.01` (12%/year cap)

---

## 3. InventoryParams

| Parameter | Current | Description | Realistic Range | Notes |
|-----------|---------|-------------|-----------------|-------|
| `target_months` | 2.0 | Desired coverage | 1.0-3.0 | 2mo typical |
| `min_months` | 0.5 | Urgent threshold | 0.25-1.0 | Trigger restock |
| `max_months` | 4.0 | Excess threshold | 3.0-6.0 | Trigger cutback |
| `depreciation_rate` | 0.02 | Monthly spoilage | 0.01-0.05 | 2% reasonable |
| `production_adjustment_speed` | 0.2 | Max change rate | 0.10-0.30 | 20% per period |

---

## 4. MarketParams

| Parameter | Current | Description | Realistic Range | Notes |
|-----------|---------|-------------|-----------------|-------|
| `price_sensitivity` | 2.0 | Logit β | 1.0-5.0 | Higher = more price-sensitive |
| `rationing_threshold` | 1.01 | Demand/supply trigger | 1.0-1.1 | 1% excess triggers |

---

## 5. CreditParams

| Parameter | Current | Description | Realistic Range | Notes |
|-----------|---------|-------------|-----------------|-------|
| `max_single_loan` | 10000.0 | Max loan to one firm | 5000-50000 | Scale-dependent |
| `max_loan_to_value` | 0.8 | Max LTV ratio | 0.5-0.9 | 80% typical |
| `spread` | 0.02 | Lending spread | 0.01-0.04 | Over base rate |
| `deposit_spread` | 0.01 | Deposit discount | 0.005-0.02 | Below base rate |
| `reserve_ratio` | 0.10 | Required reserves | 0.03-0.15 | 10% typical |
| `capital_requirement` | 0.08 | Basel capital ratio | 0.06-0.12 | 8% Basel II |
| `initial_bank_capital` | 10000.0 | Starting capital | 5000-50000 | Scale-dependent |

---

## 6. InvestmentParams ⭐ (Most Critical)

| Parameter | Current | Description | Realistic Range | Notes |
|-----------|---------|-------------|-----------------|-------|
| `profit_threshold` | **0.02** | Min profit rate to invest | 0.02-0.08 | 2% easy trigger |
| `capacity_gap_threshold` | **0.75** | Min util to invest | 0.70-0.90 | 75% triggers |
| `investment_rate` | **0.08** | Fraction of gap/period | 0.03-0.10 | 8% per month |
| `depreciation_rate` | **0.010** | Monthly depreciation | 0.005-0.02 | **11% annual** |
| `capital_productivity` | 0.5 | Output per capital unit | 0.3-1.0 | Leontief factor |
| `max_leverage` | 0.8 | Max debt/equity | 0.5-1.5 | 80% D/E |
| `internal_finance_rate` | 0.20 | Self-financing pct | 0.10-0.50 | 20% internal |
| `investment_loan_rate` | 0.05 | Annual interest | 0.03-0.08 | 5% annual |
| `dividend_rate` | **0.70** | Payout ratio | 0.30-0.80 | 70% paid out |

### 🔍 Research Notes
- US depreciation typically 5-10% annual for equipment, 2-3% for structures
- Our 1%/mo = 11% annual, reasonable for mixed capital
- 70% dividend rate high but needed to drain profits → consumption
- **Consider**: Lower `dividend_rate` to 0.50, increase `investment_rate` to 0.10

---

## 7. FirmDynamicsParams

| Parameter | Current | Description | Realistic Range | Notes |
|-----------|---------|-------------|-----------------|-------|
| `entry_profit_threshold` | 0.10 | Industry profit to attract entry | 0.05-0.15 | 10% hurdle |
| `exit_loss_months` | 6 | Months before bankruptcy | 3-12 | 6mo tolerance |
| `min_entry_credit` | 8000.0 | Credit needed for entry | 3000-15000 | Scale-dependent |
| `startup_capital` | 500.0 | New firm capital | 200-1000 | Small start |
| `startup_cash` | 1000.0 | New firm cash | 500-3000 | Runway |
| `min_unemployment_for_entry` | 0.04 | Labor slack needed | 0.02-0.08 | 4% needed |
| `max_firms` | 150 | Population cap | 100-500 | Prevent explosion |
| `entry_rate` | 0.01 | Max entry pct/period | 0.005-0.03 | 1% slow |
| `min_firm_employees` | 5 | Viability threshold | 3-10 | 5 minimum |

---

## 8. Government

| Parameter | Current | Description | Realistic Range | Notes |
|-----------|---------|-------------|-----------------|-------|
| `income_tax_rate` | **0.12** | Flat wage tax | 0.10-0.25 | 12% low |
| `corporate_tax_rate` | **0.10** | Profit tax | 0.10-0.25 | 10% low |
| `base_spending` | **0.18** | Fraction of potential GDP | 0.15-0.25 | 18% conservative |
| `target_unemployment` | 0.05 | NAIRU target | 0.03-0.06 | 5% typical |
| `spending_response` | 0.5 | Counter-cyclical | 0.3-1.0 | 50% response |
| `potential_gdp` | (dynamic) | Updated with smoothing | - | 10% toward actual |

### 🔍 Research Notes
- US federal spending ~24% GDP, state/local adds more
- Our 18% is low; effective tax may also be low
- **Consider**: Raise `base_spending` to 0.22, `income_tax_rate` to 0.15

---

## 9. UnemploymentFund

| Parameter | Current | Description | Realistic Range | Notes |
|-----------|---------|-------------|-----------------|-------|
| `balance` | 10000.0 | Initial fund | 5000-50000 | Buffer stock |
| `benefit_rate` | **0.70** | Replacement rate | 0.40-0.80 | 70% high |
| `contribution_rate` | **0.03** | Payroll tax | 0.02-0.06 | 3% typical |

### 🔍 Research Notes
- US unemployment replacement ~40-50% of prior wage
- Our 70% is generous (European levels)
- 3% contribution may not fund 70% benefit sustainably

---

## 10. Central Bank

| Parameter | Current | Description | Realistic Range | Notes |
|-----------|---------|-------------|-----------------|-------|
| `reserves` | 100000.0 | Initial reserves | 50000-500000 | Scale-dependent |
| `base_interest_rate` | 0.05 | Policy rate | 0.01-0.08 | 5% annual |
| `deposit_rate` | 0.04 | Deposit interest | 0.02-0.05 | 4% annual |
| `lending_rate` | 0.07 | Loan interest | 0.04-0.10 | 7% annual |

---

## 11. Commercial Bank

| Parameter | Current | Description | Realistic Range | Notes |
|-----------|---------|-------------|-----------------|-------|
| `deposit_rate` | 0.03 | Interest to depositors | 0.01-0.04 | 3% annual |
| `lending_rate` | 0.07 | Interest on loans | 0.05-0.10 | 7% annual |
| (others from CreditParams) | | | | |

---

## 12. Labor Market Constants (Hardcoded)

| Constant | Value | Location | Notes |
|----------|-------|----------|-------|
| `SALES_HISTORY_LENGTH` | 6 | labor_market.jl | EMA window |
| `EMA_ALPHA` | 0.3 | labor_market.jl | Smoothing factor |
| `MAX_WORKFORCE_CHANGE_RATE` | 0.10 | labor_market.jl | 10% hiring cap |
| `MAX_LAYOFF_RATE` | 0.05 | labor_market.jl | 5% layoff cap |
| Blending: old/new | 0.92/0.08 | labor_market.jl | Employment inertia |
| Max change cap | 8% | labor_market.jl | Additional smoothing |

---

## Parameter Interaction Matrix

| If you increase... | Effect on Unemployment | Effect on Growth | Effect on Debt |
|--------------------|------------------------|------------------|----------------|
| `wage_adjustment_speed` | ↓ (faster matching) | ↑ (more income) | ↓ (more tax) |
| `depreciation_rate` | ↑ (less production) | ↓ (capital erodes) | ↑ (less GDP) |
| `dividend_rate` | ↓ (more consumption) | ↓ (less investment) | ↓ (more tax) |
| `investment_rate` | ↓ (more jobs) | ↑ (more capital) | ↓ (more GDP) |
| `base_spending` | ↓ (direct jobs) | ↑ (demand) | ↑ (more deficit) |
| `income_tax_rate` | ↑ (less consumption) | ↓ (less demand) | ↓ (more revenue) |
| `benefit_rate` | ↓ (consumption floor) | slight ↑ | ↑ (fund drain) |

---

## Recommended Experiments

### Experiment 1: Tax/Spend Rebalance
```julia
govt.income_tax_rate = 0.15  # from 0.12
govt.corporate_tax_rate = 0.15  # from 0.10
govt.base_spending = 0.22  # from 0.18
```
**Hypothesis**: Higher taxes + spending = more circulation, stable debt

### Experiment 2: Investment Boost
```julia
investment_params.investment_rate = 0.10  # from 0.08
investment_params.depreciation_rate = 0.008  # from 0.010
investment_params.dividend_rate = 0.50  # from 0.70
```
**Hypothesis**: More investment, slower depreciation = capital growth

### Experiment 3: Labor Flexibility
```julia
# In labor_market.jl constants:
MAX_LAYOFF_RATE = 0.08  # from 0.05
# In calculate_target_employees:
blending = 0.85 old + 0.15 new  # from 0.92/0.08
```
**Hypothesis**: More labor flexibility = faster adjustment to shocks

---

*Last updated: 2026-02-01*
