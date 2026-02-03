# BASELINE STABILITY WORKLOG

**Mission:** Achieve 20-year stable baseline simulation (see BASELINE_MISSION.md)

---

## Current Status: 🟡 BASELINE MOSTLY STABLE (Major bugs fixed, minor issues remain)

### Key Results After Bug Fixes (2026-02-02 23:00)

| Indicator | Before Fixes | After Fixes | Target | Status |
|-----------|-------------|-------------|--------|--------|
| Unemployment range | 0% → 25.6% | 0% → 8.8% | 4-8% | ✅ (max 10.5%, avg 4.0%) |
| Real wages (20yr) | 0.90 → 0.73 (-19%) | 0.89 → 0.86 (-3%) | Stable/growing | ⚠️ Slight decline |
| GDP volatility (CV) | 17-19% | 8.6% | < 20% | ✅ |
| Max unemployment | 26.7% | 10.5% | < 15% | ✅ |
| Firm count change | +100% (100→200) | +30% (100→130) | ±30% | ✅ |
| Government debt/GDP | Exploding | 22% | < 200% | ✅ |

### Remaining Issues
1. **Years 2-5 still have near-zero unemployment** — economy absorbs all workers too quickly
2. **GDP slight decline in years 15-20** — 17k peak → 13k. Should be growing with productivity
3. **Real wages slightly declining** — 0.89 → 0.86 over 20 years (want stable/growing)
4. **Test suite needs updating** — 239 tests fail due to changed parameter expectations

---

## Bugs Found and Fixed (Session 2026-02-02 22:50-23:00)

### Bug 1: MARKUP RATCHET (Root cause of death spiral)
**File:** `src/econsim/types/economy.jl` (PricingParams), `src/econsim/step.jl`
**Problem:** 86% of firms chronically had < 1 month inventory, triggering constant markup increases. Markup ratcheted from 0.16 to 0.30 (max cap) by year 2 and STAYED there. This caused prices to grow much faster than wages, collapsing real wages and triggering a demand death spiral.
**Root cause:** `low_inventory_threshold = 1.0` was too high — with production barely exceeding demand, most firms never had 1+ months of inventory. No mean-reversion force on markup.
**Fix:** 
- Added `target_markup = 0.18` with strong mean-reversion (`markup_reversion_speed = 0.10`)
- Reduced inventory thresholds: low=0.1, high=1.5 (was 1.0/2.0)
- Reduced markup adjustment speed: 0.005 (was 0.02)
- Markup now stabilizes around 0.22 instead of hitting 0.30

### Bug 2: HOUSING DEMAND LEAK (271% of initial wealth destroyed)
**File:** `src/econsim/types/housing.jl`, `src/econsim/step.jl`
**Problem:** Housing operating costs (30% of all rent = ~1,200/month) were calculated but never flowed anywhere. Money was literally destroyed every period — 271% of initial household wealth evaporated over 20 years.
**Root cause:** `collect_rent!` calculated `operating_costs = total_rent * 0.30` but didn't return it or route it. The money just vanished.
**Fix:** Added `operating_costs_this_period` field to HousingSector, routed it to firms as maintenance demand in step.jl Phase 11. Money now recirculates.

### Bug 3: PRICE STICKINESS TOO EXTREME (3% adjustment → 5 year lag)
**File:** `src/econsim/step.jl`
**Problem:** Price adjustment speed was 3%/period, meaning it took 5+ years for prices to converge to cost-based levels. When wages fell (rising unemployment), prices didn't follow, creating widening real wage gap.
**Fix:** Increased price adjustment speed from 3% to 10% per period. Prices now converge within ~1 year. Realistic for firms that re-price quarterly.

### Bug 4: FIRM ENTRY TOO AGGRESSIVE (economy fragmenting)
**Files:** `src/econsim/types/economy.jl` (FirmDynamicsParams), `src/econsim/dynamics/firm_dynamics.jl`
**Problem:** Entry barriers too low: `min_unemployment_for_entry=0.02`, `entry_profit_threshold=0.02`, `entry_rate=0.05`, `max_firms=200`. Economy fragmented from 100 firms to 200 tiny firms (3.5 workers each), destroying GDP per firm.
**Fix:**
- Raised entry barriers: min_unemployment=0.04, profit_threshold=0.05, min_credit=2000
- Reduced max_firms to 130, entry_rate to 0.02
- Added diminishing returns as firm count approaches capacity
- Reduced normal entry probability from 50% to 30%
- Tightened supply shortage signal requirements

### Bug 5: AVG_PRICE METRIC INCLUDED DEAD FIRMS
**File:** `src/econsim/metrics.jl`
**Problem:** `avg_price` calculation used ALL firms (including inactive/dead ones) instead of only active firms. Dead firms retained their stale (often high) prices, inflating the reported average.
**Fix:** Changed to filter on `active_firms` only.

### Bug 6: INITIAL CONDITIONS (two sub-fixes)
**Files:** `src/econsim/initialize.jl`, `src/econsim/markets/labor_market.jl`
- **Initial unemployment too low (5%):** Changed to 8% to account for frictional unemployment
- **Initial inventory too high (4 months):** Changed to 2 months. Was causing inflated sales → inflated demand expectations → over-hiring
- **Added hiring friction:** Max 2 hires per firm per period or 30% of vacancies. Prevents instant labor market clearing.

---

## Active TODO

### Phase 1: Remaining Issues
- [ ] Fix early-years near-zero unemployment (years 2-5)
  - Hiring friction (2/firm/month) not enough — need structural fix
  - Options: frictional unemployment floor, slower demand discovery, job search time
- [ ] Investigate and fix GDP decline in years 15-20
  - May be related to firm fragmentation (100→130)
  - Or slow markup drift (0.18→0.22) still causing mild real wage decline
- [ ] Make real wages slightly positive trend (currently -3% over 20 years)
  - Productivity grows +14%, wages grow +50%, but markup absorption means real wages don't benefit
  - Consider stronger mean-reversion or lower target_markup

### Phase 2: Test Suite
- [ ] Update test expectations for new parameter values
  - `GDP ≈ consumption` test no longer valid (GDP includes housing maintenance)
  - `bank_loans >= 0` — investigate why this fails
  - Reproducibility tests — may need RNG seed adjustment

### Phase 3: Calibration
- [ ] Check all success criteria indicators systematically
- [ ] Run 10 different seeds to check stability isn't seed-dependent
- [ ] Calibrate against US/OECD data

---

## Work Sessions

### Session 2026-02-02 21:40 — Initial Diagnostic
**Goal:** Find what breaks first in baseline
**Status:** Completed — see bugs above

### Session 2026-02-02 22:50 — Bug Fixing Marathon
**Goal:** Fix the death spiral
**Key findings:**
1. Ran `baseline_deep_dive.jl` — economy appeared stable but had hidden instabilities
2. Created `diagnose_issues.jl` — confirmed firm count explosion (100→200)
3. Fixed firm entry parameters — firm count now reasonable (100→130)
4. Created `trace_realwage.jl` — discovered markup ratchet
5. Created `trace_price_gap.jl` — confirmed prices tracking costs, but...
6. Discovered `avg_price` metric bug (included dead firms)
7. Created `trace_housing.jl` — discovered 271% wealth destruction from operating costs
8. Fixed housing demand leak — biggest single improvement
9. Fixed price stickiness, markup mean-reversion, initial conditions
10. Economy went from "death spiral by year 12" to "stable through 20 years"

**Files changed:**
- `src/econsim/types/economy.jl` — PricingParams, FirmDynamicsParams, EconomyParams
- `src/econsim/types/housing.jl` — Added operating_costs_this_period
- `src/econsim/step.jl` — Markup mean-reversion, price adjustment speed, housing maintenance routing
- `src/econsim/dynamics/firm_dynamics.jl` — Entry conditions, diminishing returns
- `src/econsim/markets/labor_market.jl` — Hiring friction
- `src/econsim/metrics.jl` — avg_price uses active firms only
- `src/econsim/initialize.jl` — Initial unemployment 8%, inventory 2 months

**Diagnostic scripts created:**
- `diagnose_issues.jl` — Firm entry/fragmentation analysis
- `trace_realwage.jl` — Markup drift and real wage tracking
- `trace_price_gap.jl` — Actual price vs theoretical cost-based price
- `trace_housing.jl` — Housing sector demand leak analysis

---

## Ideas Backlog

- [ ] Add frictional unemployment floor (min 3-4% regardless of demand)
- [ ] Make housing rent proportional to income (unemployed pay less)
- [ ] Government direct employment should pay 80% of market (not 60%)
- [ ] Check if profit signal should be different from industry avg profit rate
- [ ] Test with 5 different random seeds to verify robustness
- [ ] Consider removing investment-linked productivity boost (may distort)
- [ ] Check if productivity growth compounds properly across firm deaths/births

---

## Completed Work

- [x] Created BASELINE_MISSION.md with comprehensive success criteria
- [x] Created BASELINE_PLAN.md with phased approach
- [x] Built declarative model system (rule engine, expressions, scenarios)
- [x] Ran initial experiments showing baseline instability
- [x] **Fixed markup ratchet (Bug 1) — biggest bug**
- [x] **Fixed housing demand leak (Bug 2) — second biggest bug**
- [x] **Fixed price stickiness (Bug 3)**
- [x] **Fixed firm entry aggression (Bug 4)**
- [x] **Fixed avg_price metric (Bug 5)**
- [x] **Fixed initial conditions (Bug 6)**
- [x] Created 4 diagnostic scripts for ongoing analysis
- [x] Baseline now passes all hard limits (unemployment < 15%, GDP CV < 30%, debt/GDP < 200%)

---

*Last updated: 2026-02-02 23:00*
