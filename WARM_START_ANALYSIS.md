# Warm-Start Analysis for EconSim

**Goal**: Start the simulation at its natural steady state, eliminating the 3-5 year transient period where indicators swing wildly before stabilizing.

**Method**: Run a 20-year baseline simulation (seed=42), identify steady-state levels, trace them back to initialization parameters, and propose concrete changes.

---

## 1. Baseline Simulation Results (20 years, seed=42)

### Time Series at Key Points

| Step | Unemp% | GDP | GovSpend | GovRev | GovDebt | BankLoans | Infl%/mo | AvgWage | Firms | CapUtil | InvMo | Markup |
|------|--------|-----|----------|--------|---------|-----------|----------|---------|-------|---------|-------|--------|
| 1 | 10.3 | 12,654 | 3,052 | 2,106 | 5,546 | 12,808 | 0.00 | 9.86 | 100 | 0.741 | 1.50 | 0.1800 |
| 6 | 9.4 | 12,720 | 3,536 | 2,350 | 10,988 | 9,147 | -0.19 | 9.78 | 100 | 0.873 | 2.18 | 0.1800 |
| 12 | 9.6 | 13,281 | 3,913 | 2,424 | 19,352 | 8,312 | -0.13 | 9.88 | 100 | 0.780 | 2.57 | 0.1773 |
| 24 | 7.5 | 13,864 | 3,724 | 2,594 | 36,679 | 8,611 | -0.03 | 10.06 | 100 | 0.782 | 2.80 | 0.1693 |
| 36 | 6.8 | 14,140 | 3,496 | 2,590 | 48,282 | 8,884 | 0.15 | 10.50 | 94 | 0.733 | 2.78 | 0.1623 |
| 48 | 6.1 | 14,085 | 3,219 | 2,623 | 55,646 | 9,068 | 0.15 | 10.79 | 92 | 0.696 | 2.85 | 0.1639 |
| 60 | 6.2 | 14,849 | 3,275 | 2,717 | 62,386 | 9,273 | 0.14 | 11.07 | 91 | 0.719 | 2.81 | 0.1680 |
| 120 | 4.9 | 16,936 | 3,345 | 3,123 | 85,276 | 14,848 | 0.14 | 12.81 | 83 | 0.715 | 2.94 | 0.1696 |
| 180 | 5.7 | 20,510 | 4,293 | 3,667 | 115,402 | 23,441 | 0.22 | 15.24 | 73 | 0.753 | 2.89 | 0.1760 |
| 240 | 4.9 | 24,167 | 4,717 | 4,374 | 149,713 | 26,587 | 0.21 | 18.40 | 69 | 0.718 | 2.93 | 0.1718 |

### Key Observations About the Transient

1. **Unemployment starts too high (10.3%)** and takes ~30 months to drop to steady-state ~5.5%
2. **Inflation starts negative** (-0.19%/mo) and takes ~24 months to turn positive and stabilize at ~0.18%/mo
3. **Inventory is initially too low** (1.50 months) vs steady-state ~2.87 months
4. **All 100 firms start active** but steady-state is ~78 firms — the early period sees firm exits
5. **Government debt accumulates linearly** throughout because the model runs persistent deficits
6. **Firm cash grows dramatically** from 28K to 182K over 20 years (a slow stock accumulation, not a transient)

---

## 2. Steady-State Analysis (Months 60-240)

### Raw Indicators

| Indicator | Mean | StdDev | Min | Max |
|-----------|------|--------|-----|-----|
| Unemployment Rate % | 5.55 | 0.48 | 4.30 | 6.70 |
| GDP | 18,918 | 2,862 | 14,624 | 24,310 |
| Gov Spending | 3,926 | 609 | 2,864 | 5,423 |
| Gov Revenue | 3,440 | 495 | 2,717 | 4,386 |
| Gov Debt | 101,843 | 25,733 | 62,386 | 149,713 |
| Bank Loans | 18,316 | 6,766 | 8,895 | 28,166 |
| Inflation %/mo | 0.18 | 0.06 | 0.10 | 0.36 |
| Avg Wage | 14.25 | 2.16 | 11.07 | 18.40 |
| Active Firms | 78 | 7 | 69 | 91 |
| Avg Price | 14.02 | 1.40 | 12.04 | 16.76 |
| Avg Productivity | 1.149 | 0.053 | 1.056 | 1.240 |
| Capacity Utilization | 0.724 | 0.019 | 0.683 | 0.771 |
| Inventory Months | 2.87 | 0.05 | 2.77 | 3.00 |
| HH Wealth | 139,125 | 15,527 | 119,587 | 167,965 |
| Firm Cash | 130,850 | 31,267 | 77,042 | 182,458 |
| Avg Markup | 0.1722 | 0.0022 | 0.1680 | 0.1766 |
| Consumption Rate | 0.967 | 0.005 | 0.955 | 0.981 |
| Housing Rent | 4.24 | 0.64 | 3.30 | 5.48 |
| Profit Margin | 0.083 | 0.018 | 0.042 | 0.124 |

### Derived Ratios (Steady State)

| Ratio | Mean | StdDev |
|-------|------|--------|
| Gov Spend % of monthly GDP | 20.76% | 0.91% |
| Gov Revenue % of monthly GDP | 18.21% | 0.26% |
| Gov Debt % of Annual GDP | 44.18% | 4.69% |
| Deficit % of monthly GDP | 2.55% | 1.06% |
| Bank Loans % of Annual GDP | 7.81% | 1.96% |
| Annual Inflation | 2.23% | 0.76% |

### Transient vs Steady State

| Indicator | Early (Mo 1-12) | Late (Mo 120-240) | Change |
|-----------|-----------------|--------------------|---------:|
| Unemployment % | 9.71 | 5.54 | -42.9% |
| GDP | 12,880 | 20,448 | +58.8% |
| Inflation %/mo | -0.15 | 0.21 | +237% |
| Avg Wage | 9.81 | 15.43 | +57.2% |
| Active Firms | 100 | 74 | -26.0% |
| Capacity Utilization | 0.81 | 0.73 | -10.2% |
| Inventory Months | 2.12 | 2.88 | +36.1% |
| Avg Markup | 0.18 | 0.17 | -3.6% |
| Gov Debt | 11,925 | 115,939 | +872% |
| Bank Loans | 9,677 | 22,352 | +131% |
| Firm Cash | 31,380 | 149,249 | +376% |
| HH Wealth | 100,811 | 147,161 | +46.0% |

---

## 3. Root Causes of the Transient

The transient has **5 distinct problems**, ordered by impact:

### Problem 1: Too Many Firms (100 → ~78)
The sim starts with 100 firms (from `EconomyParams.n_firms = 100`) but the steady-state is ~78. This means ~22 firms go bankrupt during years 1-5. During this process:
- Workers get displaced → unemployment spikes
- Remaining firms must absorb workers → hiring lags cause unemployment overshoot
- Market concentration changes → pricing dynamics shift

### Problem 2: Too Much Initial Unemployment (10.3% → ~5.5%)
The init targets 8% unemployment (`n_to_employ = round(Int, params.n_households * 0.92)`), but with 1000 households and integer rounding, actual initial unemployment is ~10%. The steady-state is ~5.5%.

### Problem 3: Inventory Starts Too Low (1.50 → ~2.87 months)
Init sets inventory to `f.expected_demand * 2.0` (2 months), but steady-state is ~2.87 months. This is because the init demand estimate doesn't account for government spending, investment, and housing recirculation properly. Firms spend the first year building inventory.

### Problem 4: Prices/Wages Start Deflating
Early inflation is **negative** (-0.15%/mo for first year). This happens because:
- Initial `base_markup = 0.18` is slightly above steady-state (0.172)
- Initial prices are set from `marginal_cost * (1 + markup)` but don't account for all demand sources
- Markup mean-reverts down in the first months, pulling prices with it
- COLA hasn't had time to push wages up yet

### Problem 5: Government Debt Starts Too Low
Init sets `initial_debt = potential_gdp * 0.5` ≈ 4,600, but the model runs persistent deficits (~2.5% of GDP/month), so debt grows linearly for the entire 20 years. At month 60, debt is ~62,000 (debt/annual_GDP ≈ 35%). This isn't really a "transient" — it's a structural feature — but starting with a more realistic debt level avoids artificial fiscal dynamics in the early period.

---

## 4. Initialization Code Mapping

### Current Init Values → Required Steady-State Values

| What | Init Code Location | Current Value | Steady-State Value | File |
|------|-------------------|---------------|--------------------|----|
| **Firm count** | `EconomyParams.n_firms` | 100 | ~78 | `types/economy.jl` |
| **Employment rate** | `n_to_employ = n_households * 0.92` | 92% (actual ~90%) | 94.5% | `initialize.jl` |
| **Inventory months** | `f.inventory = f.expected_demand * 2.0` | 2.0 months | 2.87 months | `initialize.jl` |
| **Initial firm cash** | `EconomyParams.initial_firm_cash` | 200.0 | ~1,308/firm (avg) | `types/economy.jl` |
| **Base markup** | `EconomyParams.base_markup` | 0.18 | 0.172 | `types/economy.jl` |
| **Initial gov debt** | `initial_debt = potential_gdp * 0.5` | ~4,600 | ~62,000 at mo 60 | `initialize.jl` |
| **Capacity utilization** | `capital_utilization = 0.8` | 0.8 | 0.724 | `initialize.jl` |
| **FirmDynamics.max_firms** | `FirmDynamicsParams.max_firms` | 115 | N/A (cap ok) | `types/economy.jl` |
| **Housing rent** | `avg_wage * 0.30` | ~2.96 | ~4.24 at mo 60 | `types/housing.jl` |
| **Sales history** | 3 periods, ~equilibrium | based on HH demand | needs to include all demand sources | `initialize.jl` |

---

## 5. Proposed Changes

### Change 1: Reduce Initial Firm Count
**File**: `src/econsim/types/economy.jl` — `EconomyParams`
```
n_firms::Int = 100  →  n_firms::Int = 80
```
**Also update** `FirmDynamicsParams.max_firms`:
```
max_firms::Int = 115  →  max_firms::Int = 95
```
**Reasoning**: Steady-state is ~78 firms. Starting at 80 means only 2 firms need to exit (natural turnover) vs 22 (mass bankruptcy wave). This is the single biggest fix.

**Cascading effects**: With 80 firms and 1000 households, workers_per_firm rises from 9.2 to 11.5, which is more realistic for firm size and makes each firm more viable.

### Change 2: Increase Employment Rate
**File**: `src/econsim/initialize.jl` — line with employment fraction
```
n_to_employ = round(Int, params.n_households * 0.92)
→
n_to_employ = round(Int, params.n_households * 0.945)
```
**Reasoning**: Steady-state unemployment is 5.5%, so initial employment should be 94.5%. Starting at 92% means the model spends months hiring people who should already be employed, with counter-cyclical spending kicking in unnecessarily.

### Change 3: Increase Initial Inventory
**File**: `src/econsim/initialize.jl` — inventory initialization
```
f.inventory = f.expected_demand * 2.0
→
f.inventory = f.expected_demand * 2.9
```
**Reasoning**: Steady-state inventory coverage is 2.87 months. Starting at 2.0 means firms spend months over-producing to build buffer stock, which distorts early GDP signals and capacity utilization.

### Change 4: Fix Initial Firm Cash
**File**: `src/econsim/types/economy.jl` — `EconomyParams`
```
initial_firm_cash::Float64 = 200.0
→
initial_firm_cash::Float64 = 1000.0
```
**Reasoning**: At steady state, total firm cash is ~130K across ~78 firms ≈ ~1,670/firm. Starting at 200 per firm means firms are cash-starved initially, forcing excessive borrowing in early periods. 1000 is still conservative but much closer to steady-state. Note: this interacts with firm count (fewer firms = more cash per firm matters more).

The `FirmDynamicsParams.startup_cash` should also be updated:
```
startup_cash::Float64 = 200.0  →  startup_cash::Float64 = 800.0
```

### Change 5: Lower Base Markup Toward Steady State
**File**: `src/econsim/types/economy.jl` — `EconomyParams`
```
base_markup::Float64 = 0.18
→
base_markup::Float64 = 0.172
```
**Reasoning**: Steady-state markup is 0.172 (mean). Starting at 0.18 causes early deflation as markup mean-reverts down. The `PricingParams.target_markup` should also be aligned:
```
target_markup::Float64 = 0.18  →  target_markup::Float64 = 0.172
```

### Change 6: Increase Initial Government Debt
**File**: `src/econsim/initialize.jl` — government initialization
```
initial_debt = potential_gdp * 0.5
→
initial_debt = potential_gdp * 7.0
```
**Reasoning**: At month 60, gov debt ≈ 62,000 while monthly GDP ≈ 14,800, so debt/monthly_GDP ≈ 4.2, or debt/annual_GDP ≈ 35%. With potential_gdp ≈ total_wages ≈ ~9,200 (with 80 firms), `potential_gdp * 7.0 ≈ 64,400`, which lands close to the month-60 debt level. This prevents the early-period fiscal dynamics from being dominated by debt accumulation from a too-low starting point.

### Change 7: Increase Government Base Spending Init
**File**: `src/econsim/initialize.jl` — initial spending calculation
```
initial_spending = potential_gdp * 0.20
→
initial_spending = potential_gdp * 0.21
```
**Reasoning**: Steady-state gov spending is ~20.76% of GDP. Starting at 20% is close but the slight undershooting triggers unnecessary counter-cyclical response early on. 21% accounts for the unemployment fund transfers that get rolled into spending.

### Change 8: Adjust Capacity Utilization Init
**File**: `src/econsim/initialize.jl` — firm initialization
```
capital_utilization = 0.8
→
capital_utilization = 0.72
```
**Reasoning**: Steady-state capacity utilization is 0.724. Starting at 0.80 means the model initially shows firms running "hot" — which sends wrong signals to the investment system. This value is used in the firm initialization and should match the equilibrium.

### Change 9: Improve Initial Sales/Demand Estimates
**File**: `src/econsim/initialize.jl` — sales history calculation

The current code estimates total demand but is missing some components. The fix is to ensure the demand estimate used for `sales_history` and `expected_demand` matches what the simulation actually generates:

```julia
# CURRENT (Step 4):
total_demand = household_consumption + govt_spending + investment_demand + wealth_consumption

# IMPROVED: Include housing maintenance recirculation
housing_maintenance = total_wages * 0.30 * 0.30  # rent (~30% of wages) × operating cost rate (30%)
total_demand += housing_maintenance
```

This ensures initial expected_demand matches actual demand, so firms don't over/under-produce in month 1.

### Change 10: Match Retained Earnings to Steady State
**File**: `src/econsim/initialize.jl` — firm initialization
```
retained_earnings = params.initial_firm_cash * 0.3
→
retained_earnings = params.initial_firm_cash * 1.5
```
**Reasoning**: At steady state, firms have substantial retained earnings (part of the 130K total firm cash). Starting with tiny retained earnings forces firms to borrow excessively for investment in the early period, creating artificial credit dynamics.

---

## 6. Implementation Priority

### Tier 1 — High Impact (do these first)
1. **Reduce n_firms from 100 to 80** — eliminates mass bankruptcy wave
2. **Increase employment rate from 92% to 94.5%** — matches steady-state unemployment
3. **Increase inventory from 2.0 to 2.9 months** — eliminates inventory build-up transient

### Tier 2 — Medium Impact
4. **Increase initial_firm_cash from 200 to 1000** — firms start with working capital
5. **Lower base_markup from 0.18 to 0.172** — eliminates early deflation
6. **Increase initial_debt to potential_gdp * 7.0** — realistic fiscal starting point

### Tier 3 — Fine-tuning
7. **Lower capacity_utilization from 0.8 to 0.72** — matches equilibrium
8. **Fix demand estimate** — include housing maintenance
9. **Increase retained_earnings** — match steady-state balance sheets
10. **Adjust initial spending** — slightly higher to match equilibrium

---

## 7. Expected Outcome

After implementing these changes, the simulation should:

1. **Start with unemployment near 5.5%** instead of 10.3% — no unemployment overshoot
2. **Start with positive inflation** (~0.15-0.20%/mo) instead of deflation
3. **Maintain ~80 firms** without a mass bankruptcy event
4. **Show inventory coverage near 2.9 months** from step 1
5. **Exhibit business cycles from month 1** instead of a 3-year stabilization period

The key insight: most of the transient comes from **too many firms** (which triggers cascading bankruptcies) and **too much unemployment** (which triggers counter-cyclical spending that overshoots). Fixing these two alone should eliminate ~80% of the transient behavior.

---

## 8. Validation Plan

After making changes, run 5 simulations with different seeds and verify:

1. Month-1 indicators are within 1 std dev of steady-state means
2. No mass bankruptcy wave (firm count should stay 78±5 throughout)
3. Unemployment stays in 4-7% band from step 1
4. Inflation is positive from step 1
5. Gov spending/GDP ratio is stable from step 1

Compare coefficient of variation (CV = std/mean) of key indicators across months 1-12 between old and new init. CV should decrease by >50%.

---

## 9. Risks & Caveats

1. **Firm count is seed-dependent**: Steady-state firm count varies (69-91 range). Starting at 80 is the mean, but some seeds may still see significant entry/exit. Consider starting at 75 if the range is skewed.

2. **Gov debt is non-stationary**: The model runs persistent deficits (2.55% of GDP/month), so debt grows continuously. There's no "steady-state" for debt — only a trajectory. Starting at a higher level just shifts the curve.

3. **Firm cash accumulation is a deeper issue**: Firm cash grows from 77K to 182K over months 60-240. This suggests profits are systematically retained faster than they're deployed (via dividends, investment, or wages). This may warrant a structural change to `InvestmentParams.dividend_rate` or adding a mechanism for firm cash to flow back to households/economy.

4. **Housing rent grows with wages**: The init uses `avg_wage * 0.30`, which is correct at init but will diverge as wages grow. This isn't a warm-start issue — it's working as designed.

---

*Analysis performed: $(date). Baseline simulation: 240 months, seed=42, default parameters.*
