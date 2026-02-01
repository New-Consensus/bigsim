# EconSim Model Audit

*Systematic verification that code matches intended behavior.*

---

## 1. Money Flow Audit

### Inflows to Households
| Source | Intended | Code Location | Status |
|--------|----------|---------------|--------|
| Wages | Firms pay employees | step.jl Phase 8 | ✅ Correct |
| Dividends | Proportional to wealth | step.jl Phase 13b | ✅ Correct |
| UI Benefits | 40% of avg wage | step.jl Phase 15 | ✅ Correct |
| Deposit Interest | 3%/year | step.jl Phase 2 | ✅ Correct |
| Govt Employment | Crisis hiring | step.jl Phase 15b | ✅ Correct |

### Outflows from Households
| Destination | Intended | Code Location | Status |
|-------------|----------|---------------|--------|
| Consumption | MPC × income + wealth draw | goods_market.jl | ✅ |
| Income Tax | 16% of wages | step.jl Phase 9 | ✅ |
| Savings | To bank deposits | step.jl Phase 2 | ✅ |

### Inflows to Firms
| Source | Intended | Code Location | Status |
|--------|----------|---------------|--------|
| Consumer Sales | Households buy goods | step.jl Phase 11 | ✅ |
| Govt Purchases | Proportional to capacity | step.jl Phase 11 | ✅ |
| Investment Sales | Inter-firm capital goods | step.jl Phase 11 | ✅ |
| Bank Loans | Working capital | step.jl Phase 3 | ✅ |

### Outflows from Firms
| Destination | Intended | Code Location | Status |
|-------------|----------|---------------|--------|
| Wages | Pay employees | step.jl Phase 8 | ✅ |
| Dividends | 0-50% of profits | step.jl Phase 13b | ✅ |
| Corp Tax | 10% of profits | step.jl Phase 9 | ✅ |
| Loan Interest | 7%/year | step.jl Phase 3 | ✅ |
| Investment | Add to capital | step.jl Phase 4 | ✅ |

---

## 2. Production Logic Audit

### Intended Behavior (from diagram)
```
potential_output = min(labor × productivity, capital × capital_productivity)
demand_cap = expected_demand × 1.1
output = min(potential_output, demand_cap)
floor = potential_output × 0.2  # Keep factories partially running
actual_output = max(output, floor)
```

### ISSUE FOUND: Floor Overrides Demand Cap

**Problem:** When capacity >> demand, the 20% floor defeats the demand cap.

Example:
- Firm has 10 workers × productivity 1.0 = potential 10 units
- expected_demand = 1 unit (weak demand)
- demand_cap = 1.1 units
- output = min(10, 1.1) = 1.1
- min_output = 10 × 0.2 = 2 units
- final output = max(1.1, 2) = **2 units** ← Produces 2× demand!

**Fix Options:**
1. Remove the 20% floor entirely (firms can idle)
2. Make floor relative to demand, not capacity: `floor = demand_cap × 0.5`
3. Only apply floor when demand is "reasonable": `if demand_cap > potential × 0.1`

**Recommended:** Option 2 - floor relative to demand cap, not capacity.

---

## 3. Demand Calculation Audit

### Initialization (initialize.jl)
```julia
# Current code:
total_wages = sum(length(f.employees) * f.wage_offer for f in firms)
after_tax_wages = total_wages * (1.0 - 0.16)
household_consumption = after_tax_wages * avg_mpc
govt_spending = total_wages * 0.18
investment_demand = total_wages * 0.05
wealth_consumption = total_wealth * 0.02
total_demand = household_consumption + govt_spending + investment_demand + wealth_consumption
```

**With default params (1000 HH, 100 firms, base_wage=$10):**
- 980 employed × $10 = $9,800 total wages
- After tax: $9,800 × 0.84 = $8,232
- Consumption: $8,232 × 0.725 ≈ $5,968
- Govt: $9,800 × 0.18 = $1,764
- Investment: $9,800 × 0.05 = $490
- Wealth: varies, ~$100-200
- **Total demand ≈ $8,300-8,500**

### Expected Demand per Firm
- 100 firms, even split
- Per firm: ~$83-85 revenue → ~8.3 units at price ≈ $10

### Initial Inventory
```julia
f.inventory = f.expected_demand * 2.0  # 2 months coverage
```
- Per firm: ~16 units inventory

### ISSUE: Inventory is double-counted in inventory_coverage calculation

In step.jl Phase 5b:
```julia
avg_sales = sum(firm.sales_history) / length(firm.sales_history)
inventory_coverage = firm.inventory / max(avg_sales, 0.01)
```

At initialization:
- sales_history = [8.3, 8.3, 8.3] (equilibrium sales with noise)
- inventory = 16 (2 months)
- inventory_coverage = 16 / 8.3 = **1.9 months** ✅ Correct

BUT after production adds to inventory without sales:
- inventory = 16 + 8 (produced) = 24
- inventory_coverage = 24 / 8.3 = 2.9 months → still in "normal" range

This causes delayed price response.

---

## 4. Expected Demand Update Audit

### Current Code (labor_market.jl → update_expected_demand)
```julia
# EMA with α = 0.3
new_demand = α × this_period_sales + (1-α) × expected_demand
```

### ISSUE: expected_demand only updates ONCE per step in labor market phase

The expected_demand used for production cap is set at initialization and then updated based on sales. But production happens BEFORE sales, so:

1. Production Phase uses old expected_demand
2. Market Clearing records actual sales
3. Labor Market updates expected_demand based on sales

This is correct ordering, but there's a lag. First month will overproduce.

---

## 5. Investment Phase Audit

### Triggers
```julia
if profit_margin > 0.02 && capacity_utilization > 0.75
    invest()
end
```

**At initialization:**
- profit = 0 (no sales yet)
- capacity_utilization = 0.8 (initial value)

No investment should happen in month 1. ✅ Correct.

---

## 6. Labor Market Audit

### Target Calculation
```julia
raw_target = expected_demand × 1.1 / productivity
smoothed = 0.92 × current + 0.08 × raw_target
cap_change = ±8% per period
```

### ISSUE: Initialization sets target_employees = current employees

In initialize.jl:
```julia
f.target_employees = length(f.employees)
```

So on first step, if expected_demand suggests fewer workers:
- raw_target = 8 units × 1.1 / 1.0 = 8.8 workers
- But firm has 10 workers
- smoothed = 0.92 × 10 + 0.08 × 8.8 = 9.9 → rounds to 10
- No layoffs!

This is intentional stickiness, but means overstaffing persists.

---

## 7. Summary of Issues Found

| # | Issue | Severity | Fix |
|---|-------|----------|-----|
| 1 | **20% floor overrides demand cap** | HIGH | ✅ FIXED: Change floor to be relative to demand_cap, not capacity |
| 2 | Employment too sticky (92%/8%) | MEDIUM | Consider 80%/20% for faster adjustment |
| 3 | Initial overstaffing persists | LOW | Natural correction via #1 fix |
| 4 | **Wages fall despite full employment** | HIGH | ✅ FIXED: Tightness alone fails when both vacancies and unemployed are low. Now uses BOTH unemployment rate AND tightness. Low unemp + low vacancies = equilibrium, not slack. |

---

## 8. Recommended Fix

In `step.jl` Phase 5c, change:

**FROM:**
```julia
# Cap output at expected demand + buffer (don't overproduce)
demand_cap = firm.expected_demand * (1.0 + params.output_buffer)
output = min(potential_output, demand_cap)

# Ensure minimum output (at least 20% of capacity)
min_output = potential_output * 0.2
output = max(output, min_output)
```

**TO:**
```julia
# Cap output at expected demand + buffer (don't overproduce)
demand_cap = firm.expected_demand * (1.0 + params.output_buffer)
output = min(potential_output, demand_cap)

# Ensure minimum output - but relative to DEMAND, not capacity
# Firms won't produce below 50% of their demand expectation
min_output = firm.expected_demand * 0.5
output = max(output, min_output)

# But never exceed capacity
output = min(output, potential_output)
```

This ensures:
- Firms produce at most 110% of expected demand
- Firms produce at least 50% of expected demand (don't shut down completely)
- Firms never exceed their physical capacity
