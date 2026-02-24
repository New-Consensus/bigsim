# Audit: `param.wage.max_wage_decrease`

**Parameter:** `param.wage.max_wage_decrease`  
**Current Value:** 0.005 (0.5% per month, ~6% annual)  
**Type:** Float64  
**Location:** `src/econsim/types/economy.jl` → `WageParams`  
**Existing Evidence:** ev.labor.2024.downward_wage_rigidity (medium confidence)

---

## Research Summary

### Academic Literature on Downward Nominal Wage Rigidity (DNWR)

| Source | Key Finding |
|--------|-------------|
| Schmitt-Grohé & Uribe (NBER) | Only **2.5% of job-stayers** receive nominal base wage cuts **annually** |
| Schmitt-Grohé & Uribe | Wage freezes are far more common: rose from 15.7% (2007) to 22.7% (2010) during Great Recession |
| Schmitt-Grohé & Uribe | For 2008-2016: **32% of hourly** and **35% of salaried** workers experienced base wage freezes over 12 months |
| Daly & Hobijn | Nominal wage cuts are "rare" - contributes to wage rigidity that influences unemployment dynamics |
| Federal Reserve research | Countries with severe wage rigidities experience **9 percentage points greater decline** in employment share during recessions |

### Key Insight
The fundamental asymmetry in labor markets is not that wages "cut faster when needed" — it's that **nominal wages simply don't cut much at all**. Firms prefer:
1. **Wage freezes** (keeping nominal constant, letting inflation erode real wages)
2. **Layoffs** (reducing headcount rather than cutting individual wages)
3. **Compressed raises** (giving smaller increases to others to offset)

---

## Analysis

### Current Parameter Assessment

**Current value:** 0.5% monthly / 6% annual max decrease

This implies:
- Wages can decrease every single month by up to 0.5%
- Over a severe 2-year recession, wages could theoretically fall ~14%
- The comment claims "cut faster when needed" — but this is **not supported by empirical evidence**

### Problems with Current Value

1. **Too aggressive:** 6% annual maximum decrease is far above the ~2.5% annual incidence of actual wage cuts
2. **Missing mechanism:** Real firms use wage freezes, not gradual cuts. A cap implies cuts are routine — they're not.
3. **Inconsistent with `max_wage_increase`:** The increase cap is 0.3% monthly (~3.6% annual), but decrease is nearly double that. This creates artificial asymmetry in the wrong direction.
4. **Contradicts DNWR literature:** The entire body of research shows wages are sticky downward, not that they cut quickly.

---

## Recommendation

### Proposed Fix

| Parameter | Old Value | New Value | Rationale |
|-----------|-----------|-----------|-----------|
| `max_wage_decrease` | 0.005 | 0.001 | 0.1% monthly (~1.2% annual) |

### Rationale

1. **Still allows downward adjustment** in severe downturns (rare cases where cuts are necessary)
2. **Matches order of magnitude** of actual wage cut incidence (~2.5% annually)
3. **Reflects reality:** Wages can decrease, but only modestly and infrequently
4. **Corrects asymmetry:** Now less than annual increase cap (3.6%), matching the sticky-downward reality

---

## What This Means (Plain English)

In the real US economy, **almost no one gets their wages cut**. Even during the worst recessions, only about 2-3% of workers experience a nominal wage decrease in a given year. Instead, companies freeze wages (keeping them the same) or lay people off.

The current simulation parameter allowed wages to fall up to 6% per year, which is way too fast. This makes the model behave as if wage cuts are common — they're not. 

The fix reduces the maximum monthly wage cut from 0.5% to 0.1% (about 1.2% per year). This still allows wages to fall in extreme situations, but now the model matches real-world behavior where wage cuts are rare and modest when they do happen.

---

## References

1. Schmitt-Grohé, S. & Uribe, M. (2024). "Downward Nominal Wage Rigidity." NBER Working Paper w30774.
2. Daly, M. & Hobijn, B. (2014). "Downward Nominal Wage Rigidities Bend the Phillips Curve." Journal of Money, Credit and Banking.
3. Federal Reserve Bank of San Francisco Working Paper 2013-08.
4. Kansas City Fed Research Working Paper (2022). "Downward Wage Rigidity and Recession Dynamics."

---

**Verdict:** ⚠️ **Parameter too high** — adjust downward  
**Confidence:** High (based on multiple peer-reviewed studies)  
**Priority:** Medium (affects labor market dynamics in recessions)
