# Audit Report: `param.wage.max_wage_increase`

**Parameter:** `max_wage_increase` (WageParams)  
**Current Value:** 0.003 (0.3% per month, ~3.6% annual cap)  
**Location:** `/home/zack/repos/beforeit-sim/src/econsim/types/economy.jl`  
**Date:** 2026-02-24  
**Status:** ❌ TOO RESTRICTIVE — REQUIRES FIX

---

## 1. Summary

The current cap of **3.6%/year** is unrealistically low and prevents the model from capturing wage dynamics during high-inflation periods (2021-2023). Real-world US wage growth peaked at **5-7.5%** depending on the measure and worker segment.

---

## 2. Evidence

### BLS Average Hourly Earnings (AHE)
| Year | YoY Wage Growth |
|------|-----------------|
| 2021 | ~4.8% |
| 2022 | **5.1%** (peak) |
| 2023 | ~4.0% |

*Source: BLS Employment Situation reports, Trading Economics*

### BLS Employment Cost Index (ECI)
- **Peak (2021-2022):** 6.1% YoY

*Source: BLS ECI releases*

### Atlanta Fed Wage Tracker
- **Peak (July 2022):** 6.7% YoY
- Lower-wage workers (bottom half): 7.0%+ in late 2022/early 2023
- Lowest quartile: **7.5%** peak in 2022

*Source: Federal Reserve Bank of Atlanta*

### Indeed Wage Tracker
- **Peak (January 2022):** 9.4% YoY (job postings, not existing employees)

---

## 3. Analysis

### Why 3.6% Fails

1. **Misses mainstream peaks:** BLS AHE hit 5.1%, ECI hit 6.1% — both above the current cap
2. **Misses distribution tails:** Lower-wage workers saw 7-7.5% — the model can't capture this at all
3. **Breaks inflation-era modeling:** The 2021-2023 period is critical for understanding post-pandemic dynamics; without realistic wage caps, the model will artificially compress wage growth

### Model Implications

With `max_wage_increase = 0.003`:
- The model cannot replicate actual US wage dynamics during high-inflation periods
- Wage-driven inflation feedback loops are artificially dampened
- Lower-wage worker dynamics (who saw the highest gains) are misrepresented

---

## 4. Recommended Fix

**New Value:** `0.007` (0.7% per month = ~8.4% annual)

**Rationale:**
- Captures all observed peaks (5.1% AHE, 6.1% ECI, 6.7% Atlanta Fed, 7.5% low-wage)
- Provides ~1.5pp buffer above max observed for tail scenarios
- Remains plausible (not unbounded)

---

## 5. What This Means (Plain English)

The current wage cap of 3.6% per year is like a speed limit of 30 mph on a highway where cars regularly drive 70 mph. During the 2021-2023 inflation surge, actual US wage growth hit 5-7% — almost double what the model allows. This means:

1. **The model can't replicate real history** — if you try to simulate the 2021-2022 economy, wages will be artificially stuck at 3.6% even though real wages grew much faster
2. **Inflation feedback is broken** — when inflation spikes, wages should rise to keep up (that's what happened in reality). The model prevents this, so the wage-price spiral dynamics are wrong
3. **Low-wage workers are misrepresented** — the workers who saw the biggest gains (7%+) are locked out entirely

The fix raises the cap to ~8.4% annually, which is a speed limit of 80 mph — high enough that it rarely binds, but low enough to prevent runaway wages in extreme scenarios.

---

## 6. Verdict

| Aspect | Assessment |
|--------|------------|
| **Current realism** | ❌ Far too restrictive |
| **Historical fidelity** | ❌ Cannot capture 2021-2023 peaks |
| **Fix needed?** | **YES** |

**Change:** `0.003` → `0.007` (0.3% → 0.7% monthly)
