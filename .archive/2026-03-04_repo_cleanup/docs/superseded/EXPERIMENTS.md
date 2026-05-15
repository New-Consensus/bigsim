# EconSim Experiments Log

Tracking parameter changes and their effects on key metrics.

---

## Target Metrics

| Metric | Target | Acceptable Range |
|--------|--------|------------------|
| Unemployment | 3-6% | 2-10% |
| GDP Growth | 1-3% annual | 0-5% |
| Debt/GDP | Stable near 0 | -50% to +100% |
| Inflation | 1-3% annual | -2% to 5% |

---

## Baseline (Pre-Experiments)

**Date**: 2026-02-01
**Commit**: 2fb23b7 (cleanup commit)

| Metric | Value | Status |
|--------|-------|--------|
| Unemployment (avg) | 2.0% | ✅ Low but OK |
| GDP Growth (annual) | -1.0% | ❌ Negative |
| Debt/GDP (50yr) | 4450% | ❌ Exploding |
| Inflation | ~0% | ⚠️ Too stable |

**Diagnosis**:
- Economy too static after inventory dynamics fix
- Massive government deficits accumulating
- Investment not replacing depreciation

---

## Experiment Log

### EXP-001: Tax/Spending Rebalance

**Date**: 2026-02-01
**Hypothesis**: Higher taxes + spending = more circulation, stable debt

**Changes**:
```julia
govt.income_tax_rate = 0.16  # from 0.12
govt.base_spending = 0.16  # from 0.18
```

**Results**: Improved short-term (50yr) stability but long-term blowup

---

### EXP-002: Maintenance Investment

**Date**: 2026-02-01
**Hypothesis**: Firms should automatically replace depreciation

**Changes**: Added to `investment.jl`:
- Firms calculate target capital = labor_capacity / capital_productivity
- Invest to close 5% of gap + 100% of depreciation each period

**Results**: Helped but didn't prevent long-term instability

---

### EXP-003: Lower Wage Growth Cap ✅ SUCCESS

**Date**: 2026-02-01
**Hypothesis**: 3%/month wage growth cap (43%/yr) is too high for stability

**Changes**:
```julia
wage_params.max_wage_increase = 0.005  # from 0.03 (0.5%/mo = 6%/yr)
```

**Results (100-year runs):**
| Metric | Value | Status |
|--------|-------|--------|
| Unemployment | 0-2% | ✅ Stable |
| Real GDP Growth | 0.3-1.1%/yr | ✅ Realistic |
| Inflation | 0.6-1.7%/yr (later decades) | ✅ Stable |
| Debt/GDP | 6-15% | ✅ Healthy |

**Analysis**: The wage growth cap was the key destabilizer. When unemployment hit 0%, wages grew exponentially at 3%/mo, triggering hyperinflation. Capping at 0.5%/mo (more realistic) prevents this spiral.

---

### EXP-002: (Template)

**Date**: 
**Hypothesis**: 

**Changes**:
```julia
# parameter changes here
```

**Results**:
| Metric | Before | After | Delta |
|--------|--------|-------|-------|
| Unemployment | | | |
| GDP Growth | | | |
| Debt/GDP | | | |

**Analysis**:

---

## Parameter Sweep Results

Format: `param_name: [value1, value2, ...] → [unemp%, gdp%, debt%]`

(To be populated by optimization runs)

---

## Best Configuration Found

**Date**: (pending)

```julia
# Best params so far
```

| Metric | Value |
|--------|-------|
| Unemployment | |
| GDP Growth | |
| Debt/GDP (50yr) | |

---

*Updated automatically by optimize.jl*
