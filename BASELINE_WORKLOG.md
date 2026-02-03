# BASELINE STABILITY WORKLOG

**Mission:** Achieve 20-year stable baseline simulation (see BASELINE_MISSION.md)

---

## Current Status: 🟢🟢 ALL HARD LIMITS PASS — MULTI-SEED VERIFIED

### Key Results (2026-02-03 02:40 Session — Bugs 15-17 Fixed)

| Indicator | Seed 42 | Range (5 seeds) | Target | Hard Limit | Status |
|-----------|---------|-----------------|--------|------------|--------|
| GDP growth (annual) | +0.5% | +0.5% | 1-3%/yr | | ⚠️ low |
| GDP volatility (CV) | 6.3% | 5.5-7.0% | < 20% | < 30% | ✅ |
| Unemployment avg | 7.8% | 7.6-8.0% | 4-8% | 3-15% | ✅ |
| Unemployment max | 10.2% | 10.0-10.7% | | < 15% | ✅ |
| Unemployment min | 4.4% | 3.7-5.7% | | > 3% | ✅ |
| Firm count change | +3% | +1-10% | ±10% | ±30% | ✅ |
| Real wage trend | +15% | +12-16% | Stable/growing | > 60% start | ✅ |
| Gov debt/GDP | 60% | 56-88% | < 100% | < 200% | ✅ |
| Business cycle | YES | 4/5 clear | | | ✅ |

### Multi-Seed Robustness (MAJOR MILESTONE!)
All 5 seeds (42, 123, 456, 789, 2024) pass ALL hard limits:
- Min unemployment: 3.7-5.7% (all > 3%) ✅
- Max unemployment: 10.0-10.7% (all < 15%) ✅
- Debt/GDP: 56-88% (all < 100%) ✅
- Debt decreases during booms, increases during recessions ✅

### The Business Cycle
- **Years 1-3:** Initial adjustment (unemployment ~8-9%)
- **Years 4-8:** Boom phase, unemployment drops to ~4%
- **Years 9-12:** Recession, unemployment peaks at ~10%
- **Years 13-20:** Gradual recovery, unemployment settles ~7%
- Government debt oscillates with the cycle — exactly how it should work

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
- [x] Fix minimum unemployment (1.9% → 3.7-5.7% across seeds) — Bug 17
- [x] Reduce government debt accumulation (152% → 56-88% across seeds) — Bugs 15, 16, 16b
- [x] Multi-seed robustness test (5 seeds, all pass) ✅

### Phase 2: Remaining Minor Issues
- [ ] GDP growth 0.5%/year — below 1% target (productivity_params.base_growth_rate may need increase)
- [ ] Price/wage ratio 1.11 — slightly above 1.0 target (markup effect)
- [ ] Average unemployment 7.6-8.0% — at high end of 4-8% target
- [ ] Early instability (years 1-3 at ~8-9% unemployment) — initial conditions not at steady state

### Phase 3: Test Suite
- [ ] Update test expectations for new parameter values
- [ ] Add baseline stability integration test

### Phase 4: Calibration
- [ ] Check all BASELINE_MISSION.md indicators systematically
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
- [ ] Increase productivity growth rate (currently 0.05%/month → 0.6%/year, target 1-2%/year)
- [ ] Investigate price/wage ratio > 1.0 (currently 1.11, should be < 1.0)
- [ ] Add consumer confidence / animal spirits to consumption

---

*Last updated: 2026-02-03 02:45*
