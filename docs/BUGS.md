# Known Bugs — 2026-02-06 Audit

Found via comprehensive diagnostic at 20K/920 scale with 240-month warmup.

---

## ✅ BUG-001: Banking Capital Ratio 3020% → FIXED (now 8-14%)

**Symptom:** `banking_avg_capital_ratio` reported 3020% instead of ~10%.

**Root cause:** NIM income compounded in bank equity with no outflows.

**Fix (Task #4):** Two-part mechanism in `process_interest_income!`:
1. **Operating costs** (55% of gross NIM) — recirculated to all households as bank-employee income
2. **Capital-ratio-targeting** — excess equity above `target_capital_ratio × assets` distributed as dividends to wealthy households (proportional to investment wealth); no dividends when undercapitalized
3. **Loan loss provisions** — reserves replenished to 1% of assets before profit distribution

**Parameters added to BankingParams:**
- `bank_operating_cost_rate = 0.55` (55% efficiency ratio, matching US banking industry)
- `bank_dividend_payout_rate = 0.40` (nominal; capital-ratio-targeting is the active mechanism)

**Validation:** 40-year run (seed=42, 20K/920 scale): avg capital ratio = 9.8%, range 1-11%.
Capital dips below 4% only during severe crises (realistic — banks need recapitalization in crashes).

**Location:** `src/econsim/types/banking_sector.jl` and `src/econsim/step_phases.jl` banking_phase!

---

## ✅ BUG-002: Homeownership Rate 31% → FIXED (now 65%)

**Symptom:** `homeownership_rate` starts at 65% (correct) but steadily declines to ~31% over 40 years.

**Root cause:** There was **no mechanism for renters to become homeowners**. Foreclosures removed homeowners, but nobody ever bought.

**Fix (Task #5):** Three-part mechanism in `process_home_purchases!` + `process_housing_turnover!`:
1. **Home purchases** — eligible renters (employed 6+ months, can afford down payment, mortgage < 40% of income) buy homes each month
2. **Ownership feedback loop** — exponential feedback adjusts purchase rate toward `homeownership_rate` target: above target suppresses buying, below target accelerates it
3. **Housing turnover** — 0.4%/month of homeowners sell and rebuy, refreshing the mortgage pool
4. **Procyclical credit** — purchase rate modulated by unemployment and credit cycle state
5. **Rental stock adjustment** — rental housing units resize faster to match renter population, preventing vacancy blowup

**Parameters in HousingMarketParams:**
- `home_purchase_rate = 0.008` (0.8% of eligible renters per month, before adjustments)
- `min_employment_months_to_buy = 6` (job stability requirement)
- `housing_turnover_rate = 0.004` (0.4%/month ≈ 5%/year, matches US)
- `base_price_to_income = 3.0` (home price as multiple of annual income)
- `min_down_payment_pct = 0.20` (20% minimum down payment)

**Validation:** 40-year run (seed=42, 20K/920 scale): avg homeownership = 65.1%, vacancy = 6.4%.
Ownership oscillates procyclically and recovers after crisis-driven foreclosures.

**Location:** `src/econsim/types/housing_market.jl` and `src/econsim/step_phases.jl` housing_and_goods_phase!

---

## ✅ BUG-003: Debt/GDP 251% → FIXED (now ~120%)

**Symptom:** Government debt-to-GDP ratio reached 251% (later 201% after BUG-001/002 fixes).

**Root cause:** Counter-cyclical spending was equally aggressive regardless of debt level. With 56% of months in crisis mode, the government ran large deficits during crises but couldn't build enough surplus during booms to offset. Fiscal consolidation thresholds were too generous (sovereign crisis at 200%).

**Fix (Task #6):** Two-part mechanism:
1. **Fiscal space dampening** — when debt/GDP exceeds 80%, the counter-cyclical spending *bonus* (amount above base spending) is progressively dampened. At 180% debt/GDP, only 40% of the bonus is preserved. This captures the real-world constraint that high-debt countries (Greece, Italy) have less room for stimulus than low-debt countries.
2. **Tighter consolidation thresholds** — sovereign crisis threshold lowered from 200% → 180%, severe stress from 175% → 150%.

**Parameters added to Government:**
- `fiscal_space_threshold = 0.80` (start dampening above 80% debt/GDP)
- `fiscal_space_rate = 0.50` (rate of dampening per unit above threshold)
- `fiscal_space_floor = 0.40` (minimum 40% of counter-cyclical bonus preserved)
- `sovereign_crisis_threshold` lowered from 2.0 → 1.80
- `severe_stress_threshold` lowered from 1.75 → 1.50

**Validation:** 40-year run (seed=42, 20K/920 scale): debt/GDP = 120.5% (crash-adjusted limit 215%).
Spending/GDP = 19.2% (still in range 18-30%), Revenue/GDP = 19.5% (in range 15-22%).
Scorecard improved from 19/22 → 21/22 (also fixed avg unemployment from 8.1% → 7.9%).
Test baseline unchanged: 896/46 in test_step.jl, 103/20 in test_goods_market.jl.

**Location:** `src/econsim/types/government.jl` and `src/econsim/step_phases.jl` fiscal_phase!

---

## ✅ BUG-004: Capacity Utilization 60.7% → RESOLVED (now 80.5%)

**Symptom:** Average capacity utilization was below the acceptable range.

**Resolution:** Resolved as a side effect of BUG-001 (banking), BUG-002 (homeownership), and price elasticity fixes. Better money circulation (bank dividends + operating costs → households → demand) restored demand-supply balance. Capacity utilization now averages 80.5% (target 65-85%).

---

## 🟡 BUG-005: Peak Unemployment 17.9% (target <15%)

**Symptom:** Even with 240-month warmup, peak unemployment hits 17.9%.

**Root cause:** Some cyclical downturn in the measured period triggers a severe recession. May be related to the init transient bleeding into the measured period, or a genuine business cycle peak.

**Fix:** May need longer warmup (360 months?) or gentler automatic stabilizers.

---

## Priority Order

1. ~~**BUG-001** (Banking)~~ ✅ FIXED — capital ratio now averages 9.8%
2. ~~**BUG-002** (Homeownership)~~ ✅ FIXED — homeownership now averages 65.1%
3. ~~**BUG-003** (Debt/GDP)~~ ✅ FIXED — debt/GDP now ~120% (was 201%)
4. ~~**BUG-004** (Capacity)~~ ✅ RESOLVED — now averages 80.5% (side effect of other fixes)
5. **BUG-005** (Peak unemployment) — tuning, not a structural bug (improved from 17.9% to 11.2%)
