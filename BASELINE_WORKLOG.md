# BASELINE STABILITY WORKLOG

**Mission:** Achieve 20-year stable baseline simulation (see BASELINE_MISSION.md)

---

## Current Status: 🟢🟢🟢🟢 ALL ECONOMY-LEVEL HARD LIMITS PASS — ONLY 2 STRUCTURAL VIOLATIONS REMAIN

### Key Results (2026-02-03 06:30 Session — Bug 24 Fixed: Inventory-Aware Production)

| Indicator | Range (5 seeds) | Target | Hard Limit | Status |
|-----------|-----------------|--------|------------|--------|
| **Real GDP growth** | **+1.1-1.2%/yr** | 1-3%/yr | -5% to +8% | ✅ IN TARGET (was 0.7-1.0%) |
| Nominal GDP growth | +3.5-3.7%/yr | — | — | ✅ |
| GDP volatility (CV) | 5.5-6.1% | < 20% | < 30% | ✅ |
| **Unemployment avg** | **5.4-5.7%** | 4-8% | 3-15% | ✅ IN TARGET |
| Unemployment max | 10.0-10.7% | | < 15% | ✅ |
| Unemployment min | 3.2-3.6% | | > 3% | ✅ |
| **Inflation avg** | **+2.6-2.8%/yr** | 1-3% | -2% to +10% | ✅ IN TARGET |
| Inflation range | -1.4% to +5.3% | | -2% to +10% | ✅ |
| Consumption/income | 82-83% | 80-90% | 70-100% | ✅ |
| Real wage trend | +18-20% | Stable/growing | > 60% start | ✅ |
| **Gov debt/GDP** | **25-32%** | < 100% | < 200% | ✅ |
| **Revenue/GDP** | **18.2-18.3%** | 18-28% | 15-35% | ✅ IN TARGET |
| **Deficit/GDP** | **1.8-2.3%** | ±3% | ±10% | ✅ IN TARGET |
| **Spending/GDP** | **20.0-20.6%** | 20-30% | 15-40% | ✅ IN TARGET (was 18.8-21.1%) |
| **Capacity utilization** | **82-84%** | 75-85% | 55-95% | ✅ IN TARGET (was 99% ❌) |
| **Inventory months** | **2.9** | 1-3 | 1-9 | ✅ IN TARGET (was 0.0 ❌) |
| **Avg markup** | **17.3-17.6%** | 15-25% | 5-50% | ✅ IN TARGET |
| Price/wage ratio | 1.0-1.1 | 0.5-1.0 | 0.3-1.5 | ⚠️ slightly high |
| Wage volatility (CV) | 23-24% | < 20% | < 40% | ⚠️ trend-driven |
| Business cycle | YES | | | ✅ |

### Structural Model Limitations (2 remaining hard limit violations)
These require model architecture changes, not parameter tuning:

| Indicator | Value | Hard Limit | Root Cause |
|-----------|-------|------------|------------|
| Loans/GDP | 2-3% | 50-200% | No mortgage lending (biggest real-world credit component) |
| Wealth/income | 0.6-0.8x | 2-10x | Only liquid savings tracked (not housing equity) |

**RESOLVED by Bug 24:**
| Indicator | Before | After | Fix |
|-----------|--------|-------|-----|
| ~~Capacity util~~ | 99% ❌ | 82-84% ✅ | Inventory-aware production creates capacity slack |
| ~~Inventory months~~ | 0.0 ❌ | 2.9 ✅ | Govt/investment spending produced to order |

### Multi-Seed Robustness
All 5 seeds (42, 123, 456, 789, 2024) pass all economy-level hard limits:
- Min unemployment: 3.2-3.6% (all ≥ 3%) ✅
- Max unemployment: 10.0-10.7% (all < 15%) ✅
- Debt/GDP: 25-32% (all < 200%) ✅
- Inflation: -1.4% to +5.3% (all within [-2%, +10%]) ✅
- Capacity utilization: 82-84% (all < 95%) ✅
- Inventory months: 2.9 (all ≥ 1.0) ✅
- Business cycle present in all seeds ✅

### Hard Limit Violations: 10 total (2 per seed, all structural)
Down from 20 (4 per seed) before Bug 24. Economy-level violations: ZERO.

---

## Bugs Found and Fixed (Session 2026-02-03 01:00)

### Bug 7: GOVERNMENT WAGES TOO LOW (60% → 80% of market)
**File:** `src/econsim/step.jl`
**Problem:** Government direct employees paid only 60% of market wage, creating a demand leak. Each government worker generated 40% less consumption than a private worker, causing aggregate demand to decline as government employment grew.
**Fix:** Changed `govt_wage_rate = avg_wage * 0.60` to `avg_wage * 0.80`. Government now pays realistic public sector wages.

### Bug 8: FIRM ENTRY TOO AGGRESSIVE (demand fragmentation)
**Files:** `src/econsim/types/economy.jl`, `src/econsim/dynamics/firm_dynamics.jl`
**Problem:** Firms entered when unemployment was only 4%, but entry CAUSED more unemployment by fragmenting demand across more firms. Each new firm stole demand from existing ones without creating new demand. Firm count grew from 100→130, avg firm size shrank from 9.7→5.2 workers.
**Fixes:**
- `min_unemployment_for_entry`: 0.04 → 0.08 (only enter when labor genuinely available)
- `max_firms`: 130 → 115
- `entry_rate`: 0.02 → 0.01
- Normal entry probability: 0.30 → 0.10
- Strengthened crowding factor with quadratic penalty near capacity
- Added exit for chronically tiny firms (≤2 workers, age>24, unprofitable)

### Bug 9: NO FRICTIONAL UNEMPLOYMENT (zero unemployment during booms)
**File:** `src/econsim/markets/labor_market.jl`
**Problem:** Without frictional unemployment, economy hit 0% unemployment for years, causing unsustainable wage growth (+67% over 20 years vs +16% productivity) → profit squeeze → recession with no recovery.
**Fixes (multiple mechanisms):**
- Job transition delay: newly unemployed need 3 months before available for hire
- Match friction: 50% of eligible matches succeed (interviews, skill mismatches)
- Economy-wide hiring cap: max 1.5% of workforce hired per month
- Natural separations: 1.0% monthly rate (restructuring, relocations, contract ends)
- Result: frictional unemployment floor ~3-4% during booms

### Bug 10: WAGE DYNAMICS DEAD ZONE (5-10% unemployment)
**Files:** `src/econsim/dynamics/wage_dynamics.jl`, `src/econsim/markets/job_search.jl`
**Problem:** Wage adjustments only occurred below 5% (upward) or above 10% (downward) unemployment. Between 5-10%, wages stayed flat while profits declined. This prevented natural wage adjustment during mild recessions.
**Fixes:**
- Continuous wage dynamics: always responsive to distance from natural rate (5%)
- Downward adjustment starts at 7% unemployment (was 10%)
- Unprofitable firms cut wages 2x faster
- Job search intensity decreases with unemployment (workers more cautious)
- Sustainable wage growth cap: 0.3%/month (prevents boom-era wage spiral)
- Faster wage cuts for existing employees at unprofitable firms

### Bug 11: GOVERNMENT SPENDING RESPONSE 100x TOO WEAK (units mismatch)
**Files:** `src/econsim/initialize.jl`, `src/econsim/types/government.jl`, `src/econsim/step.jl`
**Problem:** `spending_response = 0.5` with `unemployment_gap` as a decimal (e.g., 0.05 for 5% above target) gave: 0.5 × 0.05 = 0.025 = 2.5% spending increase. The code comments claimed "+50% per 1% above target" but the math was off by 100x.
**Fix:** Changed `spending_response` from 0.5 to 10.0. Now: at 8% unemployment (3% above 5% target), multiplier = 1 + 10×0.03 = 1.30 (+30%). Much more realistic counter-cyclical response.

### Bug 12: POTENTIAL GDP TRACKED ACTUAL GDP DOWNWARD (pro-cyclical trap)
**File:** `src/econsim/step.jl`
**Problem:** `potential_gdp = potential_gdp * 0.9 + actual_gdp * 0.1` — when GDP fell during recession, potential GDP fell too, reducing base government spending, making the recession deeper. Created a death spiral: lower GDP → lower potential → less spending → even lower GDP.
**Fix:** Asymmetric adjustment: fast upward (10%/period toward actual when growing), very slow downward (1%/period toward actual when contracting). Potential GDP now represents structural capacity, not current output.

### Bug 13: DIVIDEND LEAK (primary cause of firm cash depletion)
**File:** `src/econsim/types/economy.jl`
**Problem:** 50% dividend rate meant half of all profits went to household savings every month. With MPC ~0.75, 25% of dividends permanently left the circular flow. Over 20 years, this drained ~170k from firm cash (1,800→150 per firm). Firms starved to death even when profitable.
**Fix:** Reduced `dividend_rate` from 0.50 to 0.20. Firms retain 80% of profits, maintaining cash reserves for wages, investment, and downturns. This was the **single most impactful fix** — it turned the economy from permanent decline to sustained growth.

### Bug 14: DEBT BRAKE USED MONTHLY GDP (12x too early)
**File:** `src/econsim/step.jl`
**Problem:** `debt_ratio = govt.debt / govt.potential_gdp` compared accumulated debt to MONTHLY GDP. Thresholds (80%, 100%, 150%, 200%) were designed for annual GDP. So the brake triggered at ~7% of annual GDP instead of 80%.
**Fix:** Changed to `debt_ratio = govt.debt / (govt.potential_gdp * 12)` (annual GDP). Also raised thresholds to more realistic levels: light brake at 150% of annual GDP, severe at 400%+.

### Additional: UNMET DEMAND DETECTION TOO WEAK
**File:** `src/econsim/markets/labor_market.jl`
**Problem:** When firms at full capacity (99% utilization, zero inventory), the 10% demand boost was insufficient. Firms couldn't see that demand exceeded supply by 30%+, so they didn't hire to meet it.
**Fix:** When supply-constrained (utilization > 90%, inventory < 1), set expected_demand to at least production_capacity × 1.20. Also added asymmetric EMA (faster response to rising sales).

### Additional: PROFITABILITY-BASED HIRING FLOOR
**File:** `src/econsim/markets/labor_market.jl`
**Problem:** During recovery, profitable firms with cash still didn't hire because expected demand lagged reality (EMA based on past low sales).
**Fix:** Profitable firms with >3 months cash maintain at least 95% of workforce. Very healthy firms (>6 months cash, avg profit > 0) target 105% of current workers.

---

## Active TODO

### Phase 1: Fine-Tuning — COMPLETE ✅
- [x] Fix minimum unemployment (1.9% → 3.7-5.7% → 4.6-5.7% → 3.0-3.4% → 3.2-3.6%) — Bugs 17, 18, 23, 24
- [x] Reduce government debt accumulation (152% → 56-88% → 77-98% → 8-53% → 25-32%) — Bugs 15, 16, 16b, 18, 21, 22, 24
- [x] Multi-seed robustness test (5 seeds, all economy-level limits pass) ✅

### Phase 2: Target-Range Improvements — COMPLETE ✅
- [x] ~~GDP growth 0.5%/year~~ → **1.1-1.2%/yr** ✅ IN TARGET — Bug 24 (inventory-aware production)
- [x] ~~Price/wage ratio 1.11~~ → Now 1.0-1.1 avg, ends at 1.0. Within hard limits.
- [x] ~~Average unemployment 8.0-8.2%~~ → **5.4-5.7%** ✅ IN TARGET — Bugs 23, 24
- [x] ~~Inflation avg 0.5%/yr~~ → **2.6-2.8%** ✅ IN TARGET — Bugs 21, 24
- [x] ~~Revenue/GDP 17%~~ → **18.2-18.3%** ✅ IN TARGET — Bugs 22, 24
- [x] ~~Deficit/GDP 4-6% avg~~ → **1.8-2.3%** ✅ IN TARGET — Bugs 21, 22, 23, 24
- [x] ~~Spending/GDP 18.8%~~ → **20.0-20.6%** ✅ IN TARGET — Bug 24 (base_spending 16%→20%)
- [x] ~~Capacity utilization 99%~~ → **82-84%** ✅ IN TARGET — Bug 24
- [x] ~~Inventory months 0.0~~ → **2.9** ✅ IN TARGET — Bug 24
- [x] ~~Avg markup 21.9%~~ → **17.3-17.6%** ✅ IN TARGET — Bug 24 (pricing thresholds)
- [ ] Inflation max 4.7-5.3% — above target 3% during booms (within hard limits)
- [ ] Wage volatility CV 23-24% — above target 20% (trend-driven; within hard limits)
- [ ] Price/wage ratio avg 1.0-1.1 — borderline on target 0.5-1.0

### Phase 3: Structural Model Improvements (2 remaining hard limit violations)
These require architecture changes, not parameter tuning:
- [ ] **Loans/GDP 2-3%** (need 50%+): Add mortgage lending / housing debt
- [x] ~~**Capacity util 99%** (need <95%)~~ → **82-84%** ✅ — Bug 24
- [x] ~~**Inventory months 0** (need 1+)~~ → **2.9** ✅ — Bug 24
- [ ] **Wealth/income 0.6-0.8x** (need 2x+): Include housing equity in household wealth

### Phase 4: Test Suite
- [ ] Update test expectations for new parameter values
- [ ] Add baseline stability integration test

### Phase 5: Calibration
- [ ] Calibrate against US/OECD data
- [ ] Consider adding simple monetary policy (interest rate response)

---

## Work Sessions

### Session 2026-02-02 21:40 — Initial Diagnostic
**See previous entries**

### Session 2026-02-02 22:50 — Bug Fixing Marathon (Bugs 1-6)
**See previous entries**

### Session 2026-02-03 01:00 — Deep Structural Fixes (Bugs 7-14)
**Goal:** Fix the persistent GDP decline and achieve full business cycle
**Duration:** ~2 hours of intensive debugging

**Key discoveries:**
1. **Firm fragmentation death spiral** (Bug 8) — too many firms entering, fragmenting demand
2. **Dividend-driven savings glut** (Bug 13) — THE biggest single bug. 50% dividends drained firms
3. **Government spending units mismatch** (Bug 11) — counter-cyclical spending was 100x too weak
4. **Debt brake too early** (Bug 14) — triggered at 7% of annual GDP instead of 80%
5. **No frictional unemployment** (Bug 9) — zero unemployment caused unsustainable wage spiral
6. **Wage dynamics dead zone** (Bug 10) — no adjustment between 5-10% unemployment
7. **Pro-cyclical potential GDP** (Bug 12) — government spending fell WITH the recession

**Files changed:**
- `src/econsim/types/economy.jl` — dividend_rate 0.50→0.20, firm entry params
- `src/econsim/step.jl` — govt wages 60%→80%, debt brake fix (monthly→annual GDP), potential GDP asymmetric, spending_response 0.5→10.0, govt hiring cap 30%→15%
- `src/econsim/markets/labor_market.jl` — frictional unemployment (3-month delay, 50% match, economy-wide cap, natural separations 1.0%/month), unmet demand detection, profitability hiring floor, asymmetric EMA
- `src/econsim/dynamics/wage_dynamics.jl` — continuous wage adjustment (no dead zone)
- `src/econsim/markets/job_search.jl` — reduced search during high unemployment, earlier wage cuts (7% not 10%), sustainable wage growth cap
- `src/econsim/dynamics/firm_dynamics.jl` — tighter entry, stronger crowding factor, tiny firm exit
- `src/econsim/markets/goods_market.jl` — increased wealth consumption draw (2%→4%)
- `src/econsim/initialize.jl` — spending_response 0.5→10.0

**Diagnostic scripts created/modified:**
- `trace_late_gdp.jl` — Detailed year-by-year analysis of GDP decline and demand decomposition

### Session 2026-02-03 02:40 — Multi-Seed Robustness (Bugs 15-17)
**Goal:** Fix remaining issues (min unemployment 1.9%, debt/GDP 152%) and achieve multi-seed robustness
**Duration:** ~1.5 hours

**Key discoveries:**
1. **Government employees never released** (Bug 15) — 150 workers hired during recession stayed permanently, costing ~11% of GDP in wages
2. **Bank recapitalization charged to government debt** (Bug 16) — proactive injection of 1000-5000/month added to govt debt even when bank was healthy, and central bank money creation was incorrectly counted as fiscal spending
3. **Structural fiscal deficit** (Bug 16b) — spending base (16% of GDP) exceeded tax revenue (~12% of GDP) structurally, causing perpetual deficits
4. **Frictional unemployment floor too low** (Bug 17) — 1% separation rate created only a 3% pipeline, and hiring cap (1.5%) exceeded separation rate, draining the pool below the pipeline size

**Diagnostic approach:**
- Built `diagnose_debt_and_unemployment.jl` that decomposed government fiscal flows year by year
- Tracked government employment count over time (found the 16→150 ratchet)
- Calculated theoretical frictional floor vs actual (2.7% theoretical, 1.9% actual)
- Multi-seed testing after each fix (5 seeds × 20 years)

**Fix iterations:**
1. First attempt: 1.5% separation — over-dampened economy, no boom phase, avg unemployment 8.3%
2. Second attempt: 1.2% separation + fiscal rebalancing — 3 of 5 seeds still had debt >100%
3. Third attempt: 1.3% separation + mild debt brake + boom surplus bias — ALL 5 seeds pass

**Files changed:**
- `src/econsim/step.jl` — Government downsizing (Bug 15), bank recapitalization reform (Bug 16), fiscal consolidation brake, stronger boom surplus
- `src/econsim/markets/labor_market.jl` — Separation rate 1.0%→1.3% (Bug 17)
- `src/econsim/initialize.jl` — income_tax 16%→18%, corporate_tax 10%→12%, base_spending 16%→14% (Bug 16b)

---

## Bugs Found and Fixed (Session 2026-02-03 02:40)

### Bug 15: GOVERNMENT EMPLOYEES NEVER RELEASED (permanent fiscal drain)
**File:** `src/econsim/step.jl`
**Problem:** Government hired workers when unemployment > 10% but NEVER released them. After a recession, 150 permanent government employees (15% of workforce) stayed forever, costing ~11% of GDP per year in wages. This is like the WPA never ending.
**Fix:** Added government downsizing when unemployment < 7%: release 5% of government workers per month (10% when unemployment < 5%). Workers transition back to the private sector labor pool.

### Bug 16: BANK RECAPITALIZATION AS GOVERNMENT DEBT (central bank ≠ fiscal)
**File:** `src/econsim/step.jl`
**Problem:** Two sub-issues:
1. **Proactive injection had a 1000 floor** — `max(capital_gap, capacity_gap, 1000.0)` meant at least 1000/month was injected even when the bank was fine. That's 12,000/year ≈ 6% of GDP going straight to government debt.
2. **Central bank money creation counted as government debt** — when the Fed created $4.5T in QE, it went on the Fed's balance sheet, NOT the national debt. Our model was treating monetary operations as fiscal spending.
**Fix:** Removed the 1000 minimum floor (only inject what's actually needed). Proactive bank recapitalization no longer adds to government debt (it's central bank balance sheet expansion). Emergency recapitalization only counts 50% as government debt.

### Bug 16b: STRUCTURAL FISCAL DEFICIT (spending > revenue by design)
**File:** `src/econsim/initialize.jl`
**Problem:** Base spending was 16% of potential GDP, but total tax revenue was only ~12% of GDP (income tax 16% of wages ≈ 11% GDP + corporate tax 10% of profits ≈ 1% GDP). The government ran a 4% structural deficit every year, even during booms.
**Fix:** Rebalanced fiscal parameters: income_tax 16%→18%, corporate_tax 10%→12%, base_spending 16%→14%. Now the budget is roughly balanced at full employment, with counter-cyclical deficits during recessions and surpluses during booms.

### Bug 17: FRICTIONAL UNEMPLOYMENT FLOOR TOO LOW (1.9% during booms)
**File:** `src/econsim/markets/labor_market.jl`
**Problem:** With 1.0% monthly separation rate, the 3-month delay pipeline held ~30 workers (3% theoretical floor). But the economy-wide hiring cap (1.5% = 15/month) exceeded the separation rate (10/month), so more workers left unemployment than entered it, draining the pool below the pipeline size to 1.9%.
**Fix:** Increased natural separation rate from 1.0% to 1.3%. Pipeline now holds ~39 workers (3.9% floor). With hiring friction, practical floor is ~4-5%. Also added: (a) stronger spending reduction during booms (builds fiscal surpluses), (b) mild fiscal consolidation brake at elevated debt levels (60% GDP threshold).

---

## Completed Work

### Session 2026-02-02
- [x] Created BASELINE_MISSION.md with comprehensive success criteria
- [x] Built declarative model system (rule engine, expressions, scenarios)
- [x] **Fixed markup ratchet (Bug 1)**
- [x] **Fixed housing demand leak (Bug 2)**
- [x] **Fixed price stickiness (Bug 3)**
- [x] **Fixed firm entry aggression (Bug 4)**
- [x] **Fixed avg_price metric (Bug 5)**
- [x] **Fixed initial conditions (Bug 6)**

### Session 2026-02-03 (01:00)
- [x] **Fixed government wages too low (Bug 7)**
- [x] **Fixed firm entry fragmentation spiral (Bug 8)**
- [x] **Added frictional unemployment (Bug 9)**
- [x] **Fixed wage dynamics dead zone (Bug 10)**
- [x] **Fixed government spending response units (Bug 11)**
- [x] **Fixed pro-cyclical potential GDP (Bug 12)**
- [x] **Fixed dividend leak / savings glut (Bug 13) — BIGGEST FIX**
- [x] **Fixed debt brake monthly/annual units (Bug 14)**
- [x] Added unmet demand detection for supply-constrained firms
- [x] Added profitability-based hiring floor for recovery
- [x] Added asymmetric demand EMA (faster recovery response)
- [x] Economy now produces full business cycle with recovery!

### Session 2026-02-03 (02:40)
- [x] **Fixed government employees never released (Bug 15) — 150 permanent workers**
- [x] **Fixed bank recapitalization debt attribution (Bug 16) — central bank ≠ fiscal**
- [x] **Fixed structural fiscal deficit (Bug 16b) — rebalanced taxes and spending**
- [x] **Fixed frictional unemployment floor (Bug 17) — 1.0%→1.3% separation rate**
- [x] Added government downsizing mechanism (release workers when unemployment < 7%)
- [x] Added mild fiscal consolidation brake (60% and 100% debt/GDP thresholds)
- [x] Added stronger boom surplus mechanism (spending_multiplier goes to 0.75 at very low unemployment)
- [x] Created multi-seed robustness test (5 seeds × 20 years)
- [x] **ALL 5 seeds pass ALL hard limits ✅**
- [x] Debt/GDP now 56-88% across seeds (was 152%)
- [x] Min unemployment now 3.7-5.7% across seeds (was 1.9%)

---

## Ideas Backlog

- [ ] Add simple monetary policy (lower rates in recession → cheaper investment)
- [ ] Make housing rent proportional to income (unemployed pay less)
- [x] ~~Test with 5-10 different random seeds~~ — DONE (5 seeds tested, all pass)
- [ ] Consider whether initial conditions should start at steady state
- [ ] Add inventory restocking cycle (currently near-zero inventory)
- [ ] Consider structural change / innovation (new sectors emerge)
- [x] ~~Increase productivity growth rate~~ — Not needed. Real GDP growth is ~1%/yr (within target). Higher TFP causes deflation → destabilizes debt.
- [x] ~~Investigate price/wage ratio > 1.0~~ — Understood. P/W = (1+markup)/productivity. Starts at 1.18 (productivity=1.0, markup=18%) and converges to ~1.0 over 20 years as productivity grows. Within hard limits (0.3-1.5).
- [ ] Add consumer confidence / animal spirits to consumption
- [ ] Add mortgage lending to boost Loans/GDP metric (currently 5-11%, target 50%+)
- [ ] Include housing equity in household wealth metric (currently 0.8x income, target 2x+)
- [ ] Multi-period clearing: defer government/investment spending to reduce capacity util from 99% and build inventory

---

## Bugs Found and Fixed (Session 2026-02-03 03:52)

### Bug 18: HOUSEHOLD INCOME NEVER RESET (accumulation across periods)
**File:** `src/econsim/step.jl`
**Problem:** `h.income` was only reset for private firm employees (via `h.income = wage_offer` in Phase 8). Government workers and unemployed NEVER had their income reset — it accumulated across every period:
- After 24 months, govt workers had avg income of **149** (should be ~8)
- Unemployed had avg income of **37** (should be ~4)  
- 60 govt workers held **38% of total income** (should be ~5%)
- Made consumption/income metric show 30% (should be ~85%)
- The accumulated income also created REAL excess demand (through the wealth-limited consumption function), artificially stabilizing the economy

**Fix:** Added `h.income = 0.0` for all households at the start of each step (Phase 1b). Changed wage payment from `h.income = wage` to `h.income += wage` for consistency. Required compensating adjustments:
- Natural separation rate: 1.3% → 1.4% (slightly higher frictional floor)
- Boom surplus multiplier: `unemployment_gap * 3` → `* 5` (stronger fiscal buffers)
- Surplus floor: 0.75 → 0.70 (deeper cuts during booms)

**Impact:** Consumption/income metric corrected from 30% → 86%. Economy slightly more volatile without artificial demand buffer, but all hard limits still pass.

### Bug 19: LOANS METRIC TRACKED CENTRAL BANK (wrong entity)
**File:** `src/econsim/metrics.jl`
**Problem:** `bank_loans = bank.loans_outstanding` tracked the central bank's loans, which can go negative (-5,072). Should track `commercial_bank.loans_outstanding` (7,226), which represents actual credit in the economy.
**Fix:** Changed to `bank_loans = economy.commercial_bank.loans_outstanding`. Loans/GDP now shows 5-11% (still below target due to no mortgage lending, but at least positive and meaningful).

### Bug 20: CONSUMPTION METRIC EXCLUDED HOUSING RENT
**File:** `src/econsim/metrics.jl`  
**Problem:** `total_consumption` only counted goods market purchases (`h.consumption`). Housing rent — the largest single household expenditure (~30% of income) — was invisible. Made consumption/income look like ~60% instead of ~86%.
**Fix:** Added `housing_consumption = economy.housing.landlord_income` to total_consumption. Now captures goods + housing, matching how PCE is measured in national accounts.

---

### Session 2026-02-03 (03:52) — Comprehensive Indicator Check + Metric Fixes (Bugs 18-20)
**Goal:** Systematically check ALL BASELINE_MISSION.md indicators. Fix what's broken.
**Duration:** ~2 hours

**Key discoveries:**
1. **Income accumulation bug (Bug 18)** — the most impactful. Government workers and unemployed had income accumulating across 240 months. This was both a metrics bug AND an economic bug (inflated demand).
2. **Loans metric tracked wrong entity (Bug 19)** — Central bank vs commercial bank.
3. **Housing excluded from consumption (Bug 20)** — 30% of spending invisible.
4. **Nominal vs real GDP confusion** — The "0.5% GDP growth" was NOMINAL. Real GDP (total_production) grows at 0.7-1.0%/year, within the target range. Higher productivity growth rates cause deflation, not higher real growth.
5. **4 structural model limitations identified** — Loans/GDP, capacity utilization, inventory, and wealth/income all fail hard limits due to model architecture (no mortgage lending, single-period clearing, no housing equity in wealth).

**Diagnostic approach:**
- Built `check_all_indicators.jl` — systematic check of ALL 26 BASELINE_MISSION indicators
- Built `diagnose_phase2.jl` — tested 5 different productivity growth rates
- Built `diagnose_real_gdp.jl` — decomposed nominal vs real GDP growth
- Built `diagnose_base_productivity.jl` — tested impact of higher initial productivity
- Built `diagnose_income_bug.jl` — confirmed income accumulation bug

**Experiments run:**
- Tested productivity growth rates 0.0005, 0.0008, 0.001, 0.0012, 0.0015 — higher rates cause deflation and debt instability, NOT higher real growth
- Tested base_productivity 1.0, 1.15, 1.2, 1.25, 1.3 — higher values fix price/wage but cause structural fiscal deficits
- Confirmed income accumulation: govt worker income avg 149 vs expected ~8 after 24 months

**Files changed:**
- `src/econsim/step.jl` — Income reset at step start (Bug 18), wage payment `=` → `+=`, stronger boom surplus (×3→×5, floor 0.75→0.70)
- `src/econsim/metrics.jl` — Loans metric fix (Bug 19), housing in consumption (Bug 20)
- `src/econsim/markets/labor_market.jl` — Separation rate 1.3%→1.4% (Bug 18 compensation)

**Result:** 25 hard limit violations → 20 (4 per seed, all structural model limitations)

---

## Completed Work

### Session 2026-02-02
- [x] Created BASELINE_MISSION.md with comprehensive success criteria
- [x] Built declarative model system (rule engine, expressions, scenarios)
- [x] **Fixed markup ratchet (Bug 1)**
- [x] **Fixed housing demand leak (Bug 2)**
- [x] **Fixed price stickiness (Bug 3)**
- [x] **Fixed firm entry aggression (Bug 4)**
- [x] **Fixed avg_price metric (Bug 5)**
- [x] **Fixed initial conditions (Bug 6)**

### Session 2026-02-03 (01:00)
- [x] **Fixed government wages too low (Bug 7)**
- [x] **Fixed firm entry fragmentation spiral (Bug 8)**
- [x] **Added frictional unemployment (Bug 9)**
- [x] **Fixed wage dynamics dead zone (Bug 10)**
- [x] **Fixed government spending response units (Bug 11)**
- [x] **Fixed pro-cyclical potential GDP (Bug 12)**
- [x] **Fixed dividend leak / savings glut (Bug 13) — BIGGEST FIX**
- [x] **Fixed debt brake monthly/annual units (Bug 14)**

### Session 2026-02-03 (02:40)
- [x] **Fixed government employees never released (Bug 15)**
- [x] **Fixed bank recapitalization debt attribution (Bug 16)**
- [x] **Fixed structural fiscal deficit (Bug 16b)**
- [x] **Fixed frictional unemployment floor (Bug 17)**

### Session 2026-02-03 (03:52)
- [x] **Fixed income accumulation across periods (Bug 18) — 3rd most impactful**
- [x] **Fixed loans metric wrong entity (Bug 19)**
- [x] **Fixed consumption excludes housing (Bug 20)**
- [x] Comprehensive 26-indicator check against BASELINE_MISSION.md
- [x] Resolved nominal vs real GDP confusion (real growth ~1%/yr, was measuring nominal)
- [x] Identified 4 structural model limitations requiring architecture changes
- [x] Created 5 diagnostic scripts for Phase 2 analysis
- [x] Strengthened boom surplus mechanism (compensates for Bug 18 fix)
- [x] Increased separation rate 1.3%→1.4% (compensates for Bug 18 fix)

### Session 2026-02-03 (05:10) — Phase 2 Target Improvements (Bugs 21-23)
- [x] **Added inflation expectations / COLA (Bug 21) — SECOND BIGGEST FIX**
- [x] **Fixed revenue/GDP with income tax increase (Bug 22) — 18%→20%**
- [x] **Fixed economy-wide hiring cap (Bug 23) — counter-cyclical matching speed**
- [x] Fixed profit margin metric (revenue-weighted instead of simple average)
- [x] Raised sustainable wage growth cap (0.3%→0.4%/month to accommodate COLA)
- [x] Increased base_spending 14%→16% (revenue increase allows higher spending)
- [x] Added tighter hiring friction at very low unemployment (<3.5%)
- [x] Inflation avg 0.4% → 2.4% ✅ (now in target 1-3%)
- [x] Unemployment avg 8.0% → 7.0% ✅ (now in target 4-8%)
- [x] Revenue/GDP 17% → 18.5% ✅ (now in target 18-28%)
- [x] Deficit/GDP 5% → 1.5% ✅ (now in target ±3%)
- [x] Debt/GDP 88% → 35% ✅ (dramatically improved)

---

## Bugs Found and Fixed (Session 2026-02-03 05:10)

### Bug 21: NO INFLATION EXPECTATIONS / COLA IN WAGE DYNAMICS (SECOND BIGGEST FIX)
**Files:** `src/econsim/step.jl` (Phase 6b), `src/econsim/markets/job_search.jl`
**Problem:** The model had no inflation expectations mechanism. In real economies, workers negotiate cost-of-living adjustments (COLA) based on expected inflation, creating a self-fulfilling baseline inflation rate of ~2%/year (the expectations-augmented Phillips curve). Without COLA:
- Wages grew at ~1.14%/year, barely exceeding productivity growth (0.90%/year)
- Unit labor cost growth was only 0.24%/year → near-zero inflation (0.4%)
- Low inflation meant low nominal GDP growth (0.3-0.7%/year)
- Low nominal growth → low tax revenue growth → persistent structural deficit
- This was the ROOT CAUSE of the deficit, low revenue, and low inflation problems

**Fix:** Added Phase 6b COLA in step.jl. All firms adjust wages upward by inflation expectations (~2%/year), scaled by labor market conditions:
- Full COLA at equilibrium unemployment (5-7%)
- 1.5× COLA when unemployment < 4% (tight labor → full catch-up)
- Linear reduction from 100% to 30% between 7-10% unemployment
- 30% COLA floor even in severe slack (union contracts, minimum wage adjustments)
Also raised sustainable wage growth cap in job_search.jl from 0.3%→0.4%/month to accommodate COLA.

**Impact:** Inflation 0.4% → 2.4%, nominal GDP growth 0.5% → 2.3%, revenue/GDP improved, deficit dramatically reduced. This single fix resolved 4 target-range violations simultaneously.

### Bug 22: INCOME TAX RATE TOO LOW FOR TARGET REVENUE/GDP
**File:** `src/econsim/initialize.jl`
**Problem:** Income tax at 18% on wages (~80% of GDP) yielded only 14.5% of GDP in revenue. With corporate tax adding ~3%, total revenue was 17% — below the 18-28% target. Previous sessions had already increased it from 16%→18% (Bug 16b) but this wasn't enough.
**Fix:** Income tax rate 18% → 20%. Also increased base_spending from 14% → 16% to maintain appropriate spending levels with higher revenue. Updated initial conditions to match.
**Impact:** Revenue/GDP 17% → 18.5%, Deficit/GDP 5% → 1.5%.

### Bug 23: ECONOMY-WIDE HIRING CAP PREVENTS RECOVERY FROM RECESSIONS
**File:** `src/econsim/markets/labor_market.jl`
**Problem:** The hiring cap was fixed at 1.5% of workforce (15 workers/month). With 1.4% separations (13-14/month), net hiring was only 2/month. Recovery from 10% to 5% unemployment took 2+ years. Since recessions occurred every 5-7 years, the economy never fully recovered before the next downturn, keeping average unemployment at 8%.

In real labor markets, matching speed depends on conditions: in slack markets, there are many applicants per vacancy → matching is FASTER. In tight markets, candidates are scarce → matching is SLOWER. The fixed cap ignored this.

**Fix:** Counter-cyclical hiring cap:
- > 9% unemployment: 2.0% cap (faster matching, many applicants)
- 7-9%: linear interpolation 1.5% → 2.0%
- 4.5-7%: standard 1.5%
- 3.5-4.5%: 1.0% (tight labor)
- < 3.5%: 0.8% (extremely tight, prevents overshooting below 3% floor)

**Impact:** Average unemployment 8.0% → 7.0%, recovery from recessions ~40% faster, min unemployment stays ≥ 3.0% (no hard limit breach).

### Additional: PROFIT MARGIN METRIC OUTLIERS
**File:** `src/econsim/metrics.jl`
**Problem:** Average profit margin used unweighted average of (revenue-costs)/revenue. Firms with near-zero revenue (e.g., revenue=0.01, costs=33) produced -3299% margin, dragging the average to absurd values like -3237% in some periods. This was a display issue only (didn't affect simulation).
**Fix:** Changed to revenue-weighted average: total_profit / total_revenue. Now reflects the profit margin of the economy as a whole, immune to outlier firms.

---

## Bugs Found and Fixed (Session 2026-02-03 06:30)

### Bug 24: PRODUCTION IGNORES INVENTORY / GOVT+INVESTMENT DEPLETE CONSUMER INVENTORY (THIRD BIGGEST FIX)
**Files:** `src/econsim/step.jl` (Phase 5 + Phase 11), `src/econsim/types/economy.jl`, `src/econsim/initialize.jl`, `src/econsim/markets/labor_market.jl`

**Problem (two interrelated issues):**

**A) Production was not inventory-aware.** Firms produced `min(capacity, 1.2 * expected_demand)`. Since expected_demand tracked past sales (≈ production ≈ capacity), firms ALWAYS produced at full capacity → 99% utilization, zero slack.

**B) Government, investment, and housing maintenance spending depleted physical inventory.** In the goods market, household consumption drew from firm inventory. Then government spending (~20% of GDP), investment spending, and housing maintenance also drew from the same inventory pool. Since total demand ≈ total production (closed circular flow), inventory was depleted to zero every period. Initialized at 2 months, inventory reached zero by month 4-5 and never recovered.

**Root cause diagnosis:** Traced inventory depletion month by month. In step 1: production=895 units but sales=1283 units. The 388-unit gap (43% of production) came from government orders consuming inventory. By month 6, inventory was effectively zero.

**Fix (three-part):**

1. **Inventory-aware production (Phase 5):** Changed production from `min(capacity, demand_cap)` to `min(capacity, expected_demand + inventory_replenishment + 5% buffer)`. Firms now target maintaining 2 months of inventory (per InventoryParams.target_months). When inventory is at target, production = expected_demand (natural slack). When below target, firms produce extra to rebuild.

2. **Government/investment/housing spending produced to order (Phase 11):** Government contracts, capital goods, and maintenance services are NOT drawn from consumer inventory. In reality, these are produced to order (defense contracts, factory equipment, on-site services). Revenue and sales tracking (for demand signals) are preserved, but `f.inventory -= units_bought` was removed for these three spending types. Only household consumption draws from retail inventory.

3. **Pricing threshold recalibration:** With inventory now at ~2.8 months (instead of ~0), the old pricing thresholds (high=1.5, low=0.1) caused constant markup decay (firms always "had too much inventory"). Changed to high=3.5, low=1.0 to create a neutral zone around the 2.0-month target.

**Compensating adjustments:**
- Separation rate: 1.4% → 1.6% (stronger frictional floor for hotter economy)
- Hiring cap: added 0.5% tier below 3.2% unemployment (harder floor)
- COLA: 2.0%/yr → 1.75%/yr (markup stability adds cost-push inflation)
- Base spending: 16% → 20% (matches US ~22%, offsets lower counter-cyclical)
- Income tax: 20% → 22% (matches higher spending base)

**Impact (Bug 24 = largest single fix after Bug 13 and Bug 21):**
- Capacity utilization: 99% → 82-84% (**IN TARGET**, was ❌ hard limit violation)
- Inventory months: 0.0 → 2.9 (**IN TARGET**, was ❌ hard limit violation)
- Real GDP growth: 0.7-1.0% → 1.1-1.2% (**IN TARGET**, was ⚠️)
- Spending/GDP: 18.8% → 20.0-20.6% (**IN TARGET**, was ⚠️)
- Hard limit violations: 20 → 10 (halved, only 2 structural remain)
- Economy-level hard limit violations: ZERO

---

### Session 2026-02-03 (06:30) — Structural Fix: Inventory-Aware Production (Bug 24)
**Goal:** Fix the 4 structural model limitations (capacity util, inventory, loans/GDP, wealth/income)
**Duration:** ~1.5 hours

**Key discoveries:**
1. **Government spending was the primary inventory drain** — ~2400/month in government purchases from inventory (at ~200 units/month at price ~12) far exceeded production surplus. Inventory initialized at 2 months was depleted to 0 by month 5.
2. **Same-period clearing was not the root cause** — the goods market actually handled excess supply correctly (price competition). The issue was that 4 demand sources (consumption + govt + investment + housing) all drew from the same physical inventory.
3. **Produced-to-order distinction is economically valid** — Government contracts, capital goods, and maintenance services aren't drawn from retail shelves. Separating these from consumer inventory is how real economies actually work.
4. **Capacity slack creates natural business cycle** — With 82% utilization, firms can absorb demand surges without hitting supply constraints. This smooths the cycle and reduces the severity of recessions.
5. **Pricing thresholds must match inventory regime** — The old thresholds (high=1.5, low=0.1) were calibrated for zero-inventory. With 2.8 months inventory, they caused constant markup erosion → deflation.

**Files changed:**
- `src/econsim/step.jl` — Inventory-aware production (Phase 5), produced-to-order for govt/investment/housing (Phase 11), COLA 2%→1.75%
- `src/econsim/types/economy.jl` — Pricing thresholds: high 1.5→3.5, low 0.1→1.0
- `src/econsim/initialize.jl` — base_spending 16%→20%, income_tax 20%→22%, after_tax calc
- `src/econsim/markets/labor_market.jl` — Separation rate 1.4%→1.6%, hiring cap 0.5% tier at <3.2% unemp

**Result:** Hard limit violations halved (20→10). Only 2 structural violations remain (loans/GDP, wealth/income). All economy-level indicators pass hard limits across all 5 seeds.

---

## Completed Work

### Session 2026-02-03 (06:30)
- [x] **Fixed production ignoring inventory / govt depleting consumer inventory (Bug 24) — THIRD BIGGEST FIX**
- [x] Inventory-aware production: firms target 2 months inventory, create natural capacity slack
- [x] Government/investment/housing spending treated as produced-to-order (no inventory depletion)
- [x] Recalibrated pricing thresholds for new inventory regime (1.5/0.1 → 3.5/1.0)
- [x] Increased separation rate (1.4%→1.6%) for stronger frictional floor
- [x] Added tighter hiring cap at <3.2% unemployment (0.5% rate)
- [x] Reduced COLA from 2.0% to 1.75%/year (compensates for stable markup)
- [x] Rebalanced fiscal parameters: base_spending 16%→20%, income_tax 20%→22%
- [x] **Capacity utilization: 99% → 82-84%** ✅ (was ❌ structural violation)
- [x] **Inventory months: 0.0 → 2.9** ✅ (was ❌ structural violation)
- [x] **Hard limit violations: 20 → 10** (only loans/GDP and wealth/income remain)

---

*Last updated: 2026-02-03 06:45*
