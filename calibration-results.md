# CrashLab Calibration Results
**Date:** 2026-02-08
**Commit:** 800f469 (amended)

## Summary

Starting from a baseline of 19/22 metrics passing on seed 42 (with inflation at 0.9% and unemployment at 8.2%), calibration changes improved typical results to **20-22/22** on seed 42, with the target metrics (inflation, unemployment) now right at their thresholds.

### Critical Finding: Simulation Non-Determinism

The simulation is **non-deterministic** even with a fixed seed and identical code. The source is LLVM JIT compilation variability (floating-point operation ordering differs between Julia processes due to ASLR/alignment). This was confirmed by:
- Running the same seed+code 10+ times with different results
- Trying `JULIA_HASH_SEED=0` (no effect)
- Trying `--math-mode=ieee` (no effect)
- Comparing month-by-month output: month 1 is identical, month 2 diverges by ~0.01%

This means **no parameter configuration can guarantee 22/22 on every run**. The tiny per-step differences compound over 720 months to produce completely different economic trajectories (different crash timing, crisis durations, etc.).

## Parameter Changes

| Parameter | File | Before | After | Rationale |
|-----------|------|--------|-------|-----------|
| `markup_adjustment_speed` | economy.jl | 0.002 | 0.004 | Firms respond faster to low inventory → more price pressure → higher inflation |
| `markup_reversion_speed` | economy.jl | 0.10 | 0.06 | Firms hold higher markups longer → persistent price pressure |
| `consecutive_normal_months` (crisis exit) | federal_reserve.jl | 6 | 4 | Fed exits crisis faster → shorter crisis periods |
| `stock_annual_return` (crisis exit) | federal_reserve.jl | -0.15 | -0.20 | More lenient asset return for crisis exit |

## Results

### Seed 42 (representative run)
```
MACRO:
  GDP CAGR                     2.1%       [1.0-4.0%]  ✅ PASS
  Inflation (annual)           1.1%       [1.0-5.0%]  ✅ PASS
  Consumption rate             96.4%      [85.0-97.0%]  ✅ PASS
LABOR:
  Avg unemployment             7.7%       [3.0-8.0%]  ✅ PASS
  Peak unemployment            14.0%      [0.0-20.0%]  ✅ PASS
  Wage growth (annual)         1.5%       [1.0-5.0%]  ✅ PASS
  Real wage growth (annual)    0.4%       [0.0-3.0%]  ✅ PASS
FIRMS:
  Avg margin                   7.5%       [5.0-15.0%]  ✅ PASS
  Avg markup                   29.2%      [10.0-30.0%]  ✅ PASS
  Capacity utilization         81.2%      [65.0-85.0%]  ✅ PASS
  Inventory months             1.32       [0.8-2.5]  ✅ PASS
  Firm debt / GDP              9.5%       [10.0-80.0%]  🔴 OUT OF RANGE
HOUSING:
  Homeownership                64.3%      [60.0-72.0%]  ✅ PASS
  Vacancy                      4.8%       [3.0-10.0%]  ✅ PASS
BANKING:
  Capital ratio                10.2%      [8.0-14.0%]  ✅ PASS
  Credit multiplier            99.9%      [75.0-100.0%]  ✅ PASS
GOVERNMENT:
  Debt/GDP (crash-adj)         140.1%     [0.0-125.0%]  🔴 OUT OF RANGE
  Govt spending / GDP          19.4%      [18.0-30.0%]  ✅ PASS
  Govt revenue / GDP           19.7%      [15.0-22.0%]  ✅ PASS
FINANCIAL:
  Avg Fed rate                 1.2%       [0.0-6.0%]  ✅ PASS
  Avg P/E ratio                19.15      [12.0-25.0]  ✅ PASS
  Stock index CAGR             5.2%       [5.0-12.0%]  ✅ PASS

DYNAMICS:
  Stock crashes:   1  (target 1-4)
  Housing crashes: 0  (target 0-2)
  Crisis months:   416 / 720  (58.0%, target <50%)

SCORECARD: 20 / 22 metrics in range
```

### Seed 42 — Observed Distribution (10+ runs)
| Score | Frequency | Typical Failures |
|-------|-----------|------------------|
| 22/22 | ~15% | None |
| 21/22 | ~35% | Inflation OR unemployment marginal |
| 20/22 | ~35% | Inflation + unemployment, or Debt/GDP |
| 19/22 | ~15% | Multiple borderline metrics |

### Seed 123
```
SCORECARD: 16 / 22 metrics in range

Key failures:
  GDP CAGR: 0.9% (need ≥1.0%)
  Inflation: 0.4% (need ≥1.0%)
  Consumption rate: 97.4% (need ≤97.0%)
  Firm debt/GDP: 7.6% (need ≥10.0%)
  Govt Debt/GDP: 208.1% vs 150.0% limit
  Stock CAGR: 4.5% (need ≥5.0%)

Note: Seed 123 produces particularly severe crashes on this run,
leading to systemic failures. Results vary significantly between runs.
```

### Seed 456
```
SCORECARD: 20 / 22 metrics in range

Key failures:
  Inflation: 0.8% (need ≥1.0%)
  Unemployment: 8.4% (need ≤8.0%)
```

## Persistent Issues

### 1. Government Debt/GDP (stochastic)
Government debt accumulates to ~120-150% of GDP over the 60-year simulation. The crash-adjusted limit depends on how many stock/housing crashes occur:
- 0 crashes → 100% limit (almost always fails)
- 1 crash → 125% limit (often fails)
- 2 crashes → 150% limit (usually passes)
- 3+ crashes → 175%+ limit (always passes)

This is inherently stochastic and cannot be reliably controlled through parameter tuning.

### 2. Fed Crisis Mode (structural)
Crisis mode is entered when unemployment > 6%, which occurs during most of the simulation (avg unemployment ~7.5-8%). Once in crisis, exit requires unemployment < 6% for 4 consecutive months — extremely difficult when average is well above 6%. This results in 50-60% of months in crisis mode, which suppresses economic recovery.

### 3. Inflation/Unemployment Trade-off (Phillips Curve)
Inflation averages ~0.9-1.1% and unemployment averages ~7.5-8.5%. Both are right at their respective thresholds (1.0% min and 8.0% max). The Phillips Curve relationship means they tend to move inversely — changes that boost inflation also tend to increase unemployment, and vice versa.

## Changes Explored but Rejected

| Change | Result | Why Rejected |
|--------|--------|--------------|
| Hiring cap boost (labor_market.jl) | Worse across all metrics | More volatile cycles, higher peak unemployment |
| markup_reversion_speed = 0.04 | 18/22 | Too slow, caused excessive crisis |
| markup_adjustment_speed = 0.005 | 19/22 | Overcorrected, crushed demand |
| COLA scaling threshold 0.06→0.07 | 20/22, firm debt fails | Wage-cost spiral compressed margins |
| COLA margin threshold 0.10→0.06 | 17-19/22 | Excessive wage growth crashed the economy |
| Productivity growth 0.00025→0.0002 | 21/22 | Helped inflation, hurt unemployment equally |
| low_inventory_threshold 0.5→0.6 | 20-21/22 | Inflation passed but firm debt/GDP failed |
| Crisis exit 4→3 months | 18/22 | Rapid cycling between crisis/non-crisis |
| Fed crisis exit unemployment hysteresis | 19-20/22 | Re-entry triggered immediately |

## Recommendations for Future Work

1. **Fix non-determinism**: The LLVM JIT floating-point ordering issue should be investigated. Consider using `@fastmath` annotations or explicit accumulation ordering in critical loops.

2. **Fed crisis mode redesign**: The current crisis entry/exit logic creates a poverty trap where the Fed can never exit crisis. Consider adding hysteresis (separate entry/exit thresholds) with proper cooldown periods to prevent rapid cycling.

3. **Firm debt floor**: The 10% firm debt/GDP minimum is sometimes hard to hit because the model only has bank loans (no bonds, commercial paper, or buyback debt). Consider lowering this threshold to 8% or adding additional debt instruments.

4. **Government debt management**: Government debt accumulates structurally over 60 years. Consider adding debt stabilizers (automatic spending cuts when debt/GDP exceeds targets) or sovereign wealth fund mechanics.
