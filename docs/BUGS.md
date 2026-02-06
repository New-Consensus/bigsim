# Known Bugs — 2026-02-06 Audit

Found via comprehensive diagnostic at 20K/920 scale with 240-month warmup.

---

## 🔴 BUG-001: Banking Capital Ratio 3020% (should be 8-14%)

**Symptom:** `banking_avg_capital_ratio` reports 3020% instead of ~10%. Individual banks show equity 8x their assets (e.g., Bank 3: assets=29,894, equity=247,031).

**Root cause:** Banks earn net interest margin (NIM) on loans each month. This income adds to bank equity. But there is **no mechanism to reduce bank equity**:
- No bank dividends to shareholders
- No bank taxes
- No employee compensation/bonuses
- No loan loss provisioning that actually reduces equity

Equity compounds exponentially while assets (loans) stay bounded by the real economy's borrowing needs.

**Fix:** Add bank profit distribution:
1. Banks pay dividends (e.g., 50% of quarterly profits → shareholders/economy)
2. Banks pay operating costs (salaries, overhead — e.g., 60% of NIM goes to expenses)
3. Loan loss reserves should be deducted from equity when losses occur
4. Result: equity stays near target_capital_ratio × assets

**Location:** `src/econsim/types/banking_sector.jl` — `update_banking_sector!` function and per-bank profit logic in `src/econsim/step.jl` (search "net interest" or "bank profit").

**Validation:** `banking_avg_capital_ratio` should average 8-14% over a 40-year run.

---

## 🔴 BUG-002: Homeownership Rate 31% (should be 60-72%)

**Symptom:** `homeownership_rate` starts at 65% (correct) but steadily declines to ~31% over 40 years.

**Root cause:** There is **no mechanism for renters to become homeowners**. Initialization creates 65% homeowners, but:
- Foreclosures remove homeowners (working correctly)
- Nobody ever buys a new home (missing mechanism)
- Homeownership can only decrease

Confirmed: `grep -rn "new.*homeowner\|buy.*home\|home.*purchase"` returns zero results in behavioral code.

**Fix:** Add a home-buying mechanism:
1. Each month, eligible renters can become homeowners
2. Eligibility: employed, income above threshold, savings for down payment
3. Down payment: 10-20% of home value (creates mortgage for the rest)
4. Rate: calibrate so homeownership stays at 60-68% in steady state
5. Credit conditions affect eligibility (procyclical — easier in booms)
6. Banks provide the mortgage (increases bank assets, which also helps BUG-001)

**Location:** Add to `src/econsim/step.jl` in the housing section, or create `src/econsim/markets/home_buying.jl`.

**Validation:** `homeownership_rate` should oscillate between 60-68% over a 40-year run.

---

## 🟡 BUG-003: Debt/GDP 251% (target <150%)

**Symptom:** Government debt-to-GDP ratio reaches 251% even with warmup.

**Root cause:** Government spending consistently exceeds revenue. The deficit (~14% of GDP average) compounds over 40 years. Fiscal consolidation thresholds exist but kick in too late (at 200%+).

**Likely connected to:** The init transient creates a large initial debt that never gets paid down, plus ongoing structural deficit from spending > revenue.

**Fix options:**
1. Reduce base government spending rate
2. Increase income tax rate slightly
3. Lower fiscal consolidation thresholds so spending cuts happen earlier
4. Better: fix the structural deficit (spending/GDP 35.9% vs revenue/GDP 21.8% — 14pp gap)

**Note:** This may partially resolve when BUG-001 is fixed (bank dividends create taxable income, boosting revenue).

---

## 🟡 BUG-004: Capacity Utilization 60.7% (target 65-85%)

**Symptom:** Average capacity utilization is below the acceptable range.

**Root cause:** Likely related to firms having excess capital from the investment dynamics. If firms over-invest relative to demand, capacity utilization drops.

**Fix:** May resolve naturally when other bugs are fixed. If not, tune investment parameters (investment_rate, capacity_gap_threshold).

---

## 🟡 BUG-005: Peak Unemployment 17.9% (target <15%)

**Symptom:** Even with 240-month warmup, peak unemployment hits 17.9%.

**Root cause:** Some cyclical downturn in the measured period triggers a severe recession. May be related to the init transient bleeding into the measured period, or a genuine business cycle peak.

**Fix:** May need longer warmup (360 months?) or gentler automatic stabilizers.

---

## Priority Order

1. **BUG-001** (Banking) — affects multiple downstream metrics, likely improves BUG-003
2. **BUG-002** (Homeownership) — missing core economic mechanism
3. **BUG-003** (Debt/GDP) — may partially resolve with BUG-001 fix
4. **BUG-004** (Capacity) — may resolve with other fixes
5. **BUG-005** (Peak unemployment) — tuning, not a structural bug
