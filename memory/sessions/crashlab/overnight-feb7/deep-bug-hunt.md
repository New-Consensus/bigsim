# Deep Bug Hunt — Feb 7, 2026 (Round 2, High Thinking)

## Executive Summary

This second-pass analysis with extended thinking focused on tracing complete money flows,
phase ordering dependencies, and stock-flow consistency across the 30+ phases of `step!`.
Found 7 novel bugs, including a **high-severity tax evasion bug** that directly contributes
to the Debt/GDP problem. The Debt/GDP root cause analysis identifies a structural deficit
baked into the model's parameter space, amplified by the tax bug and stochastic crisis events.

---

## New Bugs Found

### BUG-19: Firm Dividends and CommercialBank Dividends Escape Investment Income Tax
- **Severity:** HIGH
- **Where:** step.jl Phase 9 (tax collection) vs Phase 13b (firm dividends) vs Phase 16 (cbank dividends)
- **What:** Investment income tax (15%) is collected in Phase 9, but only captures banking sector
  dividends distributed in Phase 2. Firm dividends (Phase 13b) and CommercialBank dividends
  (Phase 16) are distributed AFTER tax collection. Critically, Phase 13b RESETS
  `h.investment_income = 0.0` before adding firm dividends, so these are never visible to
  the tax phase. The result: the majority of investment income (~80-90% of all dividends)
  is completely untaxed.

  **Phase sequence proving the bug:**
  1. Phase 2: `h.investment_income += bank_sector_dividend` ← taxed in Phase 9 ✓
  2. Phase 9: `tax = h.investment_income * 0.15` ← only sees bank dividends
  3. Phase 13b: `h.investment_income = 0.0` (RESET), then `h.investment_income += firm_dividend` ← UNTAXED ✗
  4. Phase 16: `h.investment_income += cbank_dividend` ← UNTAXED ✗

- **Revenue impact:** Firm dividends ≈ 3-5% of GDP. Missing tax ≈ 15% × 4% = 0.6% of annual
  GDP. Over 20 years = ~12% of annual GDP in lost tax revenue → directly inflates Debt/GDP
  by 12-15 percentage points.
- **Why previous hunt missed it:** Requires tracing the investment_income variable across 3
  different phases and noticing the RESET in Phase 13b. Without thinking, this cross-phase
  dependency is easy to overlook. The code in each phase looks correct in isolation.
- **Suggested fix:** Either (a) move investment income tax collection to Phase 16 (after all
  dividends distributed), or (b) collect tax incrementally in each dividend phase. Option (a)
  is simpler:
  ```julia
  # Move investment tax collection AFTER Phase 16
  for h in households
      if h.investment_income > 0
          tax = h.investment_income * 0.15
          h.wealth -= tax; h.income -= tax
          h.wealth = max(0.0, h.wealth)
          investment_tax += tax
      end
  end
  govt.tax_revenue += investment_tax
  ```

### BUG-20: CommercialBank Profit 20% Money Leak (Vanishing Money)
- **Severity:** Medium
- **Where:** step.jl Phase 16 + commercial_bank.jl `calculate_period_profit!`
- **What:** `calculate_period_profit!` retains 80% of profit in capital (`bank.capital += profit * 0.8`).
  Phase 16 then distributes 50% of the SAME profit as dividends (`cbank.capital -= profit * 0.5`).
  Net capital change = +0.3 × profit. The remaining 20% of profit (1.0 - 0.8 = 0.2) is never
  retained AND never distributed — it simply vanishes from the economy.

  **Accounting trace:**
  - `calculate_period_profit!`: capital += profit × 0.8 (only 80% retained)
  - Phase 16: capital -= profit × 0.5 (50% distributed as dividends)
  - Net: capital += 0.3 × profit, dividends = 0.5 × profit, vanished = 0.2 × profit

  The 20% that vanishes represents money that was earned as loan interest from firms
  (firm.cash ↓) but never returns to any agent in the economy.

- **Impact:** If bank profit ≈ 0.3-0.5% of monthly GDP, this destroys 0.06-0.1% of monthly
  GDP, or ~0.7-1.2% of annual GDP. Over 20 years, ~15-24% of annual GDP destroyed.
- **Why previous hunt missed it:** The 80% retention in `calculate_period_profit!` looks like a
  "retain most, dividend the rest" pattern. You need to compare it with the Phase 16
  dividend distribution to see that 80% + 50% > 100%, implying the 20% gap is unaccounted for.
- **Suggested fix:** Change `calculate_period_profit!` to retain 100% of profit in capital, and
  let Phase 16 handle ALL dividend distribution:
  ```julia
  # In calculate_period_profit!:
  if bank.profit > 0
      bank.capital += bank.profit  # Full retention; Phase 16 distributes dividends
  end
  ```

### BUG-21: Deposit Interest Incorrectly Reduces Bank Reserves
- **Severity:** Medium
- **Where:** step.jl Phase 2 (Banking Phase)
- **What:** When deposit interest is credited to households, the code decreases bank reserves:
  ```julia
  h.deposits += interest_earned      # Household deposit grows
  cbank.reserves -= total_deposit_interest  # Bank reserves shrink
  cbank.deposits += total_deposit_interest  # Bank deposit tracking grows
  ```
  In standard accounting, when interest is COMPOUNDED (added to deposit balance, not withdrawn
  as cash), reserves should NOT decrease. The bank recognizes a higher liability (deposits ↑)
  and an expense (interest_expense ↑), but cash/reserves are unaffected because no money
  leaves the bank. The P&L handles it: interest_expense reduces profit, which reduces equity.

  **Balance sheet impact per period:**
  - Assets: reserves ↓ by interest (INCORRECT — should be unchanged)
  - Liabilities: deposits ↑ by interest (correct)
  - Equity: decreases by 2× interest instead of 1× interest

  The Phase 16b safety mechanism masks this by periodically injecting reserves when they
  fall below 15% of deposits, creating unnecessary central bank money.

- **Why previous hunt missed it:** The code looks plausible ("bank pays interest from reserves").
  You need to know accounting to recognize that compounded interest doesn't reduce cash.
- **Suggested fix:** Remove the `cbank.reserves -= total_deposit_interest` line. Interest
  expense is already tracked and reduces profit/equity through `calculate_period_profit!`.

### BUG-22: CommercialBank Dividends Can Exceed Capital (Edge Case)
- **Severity:** Medium-Low
- **Where:** step.jl Phase 16
- **What:** Phase 16 distributes `cbank.profit * 0.50` as dividends by subtracting from
  `cbank.capital`. If capital is low (e.g., after bad debt write-offs earlier in the same
  step), `cbank_dividends` could exceed remaining capital, pushing capital negative. This
  triggers the Phase 16b emergency recapitalization, meaning the bank borrows from the
  central bank to pay its own dividends.

  **Scenario:**
  - Start of step: cbank.capital = 5000
  - Bad debt write-offs in Phase 13a: cbank.capital -= 4500 → capital = 500
  - calculate_period_profit!: profit = 200, capital += 160 → capital = 660
  - Phase 16 dividends: 200 × 0.50 = 100, capital -= 100 → capital = 560 (OK in this case)

  But if profit were 800 and capital 300 after write-offs:
  - capital += 640 → 940
  - dividends = 400, capital -= 400 → 540 (still OK)

  The edge case is when `calculate_period_profit!` calculates profit = X, but between that
  call and Phase 16, capital is reduced by other operations (like the banking sector's
  process_interest_income! which can reduce equity). In practice, this is unlikely but
  possible during severe crises.

- **Why previous hunt missed it:** Requires tracing capital through multiple operations within
  a single step to find the edge case.
- **Suggested fix:** Cap dividends at available capital minus a minimum buffer:
  ```julia
  cbank_dividends = min(cbank.profit * 0.50, max(0.0, cbank.capital - 3000.0))
  ```

### BUG-23: Household Deposits Never Grow From New Savings
- **Severity:** Low-Medium
- **Where:** step.jl Phase 2 + missing deposit accumulation mechanism
- **What:** Household deposits are initialized at creation and can only grow through deposit
  interest compounding. There is no mechanism for households to deposit new savings into the
  bank. When households earn wages, dividends, or transfers, these increase `h.wealth` but
  NOT `h.deposits`. The only deposit flow is the Phase 2 check that caps deposits at wealth:
  ```julia
  if h.deposits > h.wealth
      h.deposits = h.wealth  # Deposits can shrink but never grow
  ```

  Over time, as the economy grows and wages rise, the deposit base stagnates while household
  wealth grows. This means:
  - Bank deposit interest income becomes relatively trivial
  - Bank reserve requirements (deposits × reserve_ratio) don't scale with the economy
  - The deposit channel of monetary policy (rate changes → deposit income) weakens over time

- **Why previous hunt missed it:** The absence of a mechanism is harder to spot than a broken
  mechanism. The simulation still runs fine because capital constraints (not reserve constraints)
  are the binding limit on lending.
- **Suggested fix:** Add a deposit flow each step where households deposit a fraction of
  excess wealth:
  ```julia
  target_deposits = h.wealth * 0.30  # Keep 30% of wealth in bank
  if h.deposits < target_deposits
      new_deposit = min(target_deposits - h.deposits, h.wealth * 0.05)
      h.deposits += new_deposit
      cbank.deposits += new_deposit
      cbank.reserves += new_deposit
  end
  ```

### BUG-24: Non-Private Firm Revenue Set Twice (Phase 6c → Phase 11 Reset)
- **Severity:** Low (no functional impact, just wasted computation)
- **Where:** step.jl Phase 6c and Phase 11 (market clearing setup)
- **What:** Phase 6c sets synthetic demand signals for non-private firms:
  ```julia
  f.sales = synthetic_output
  f.revenue = length(f.employees) * f.wage_offer
  ```
  Phase 11 then RESETS all firm revenue/sales to 0, then immediately re-sets the same values
  for non-private firms with identical code. Phase 6c's assignments are completely overwritten.

  This is functionally harmless but wastes computation and could mask future bugs if someone
  modifies Phase 6c assuming the values persist.

- **Why previous hunt missed it:** No functional impact makes it invisible in testing.
- **Suggested fix:** Remove the redundant setting in Phase 6c, or add a comment explaining
  why both are needed (if they are for any reason I missed).

### BUG-25: Housing Crash S-Curve Dead Code Produces Undefined Behavior Before Override
- **Severity:** Low (dead code, but confusing)
- **Where:** housing_market.jl `update_housing_market!` lines ~230-250
- **What:** The S-curve crash calculation computes `crash_this_month` using a complex formula,
  but then IMMEDIATELY overwrites it with a simple linear formula:
  ```julia
  # S-curve (complex, wrong)
  crash_this_month = (cumulative_target - ...)  # This value computed but...
  
  # Simpler approach: (overwrites the S-curve result)
  months_left = max(crash_duration_months - crash_months_elapsed + 1, 1)
  crash_this_month = crash_remaining / months_left  # Simple linear
  ```
  
  Beyond being dead code (BUG-03 from previous hunt), the S-curve calculation has a potential
  division-by-near-zero: `market.crash_remaining / min(market.crash_remaining, -0.01)`.
  If `crash_remaining` is between -0.01 and 0, this divides by `crash_remaining` (a tiny
  negative number), producing a very large or infinite intermediate value. The override
  prevents this from having any effect, but if someone removes the "simpler approach" line
  thinking the S-curve is the intended code, it would produce NaN/Inf.

- **Why previous hunt missed it:** BUG-03 noted the dead code. The potential NaN in the dead
  code path is a subtler observation.
- **Suggested fix:** Delete the dead S-curve code entirely. Keep only the working linear formula.

---

## Debt/GDP Root Cause Analysis

### The Structural Deficit

The Debt/GDP range of 124-214% across seeds is driven by a **structural deficit** baked into
the model's parameter space, amplified by stochastic events and the tax bug.

#### Revenue vs. Spending Mismatch

**Revenue side** (monthly, as fraction of private-sector GDP):
- Income tax: wage_share (≈65%) × income_tax_rate (22%) = **14.3%** of private GDP
- Corporate tax: profit_share (≈5-8%) × corporate_tax_rate (12%) = **0.6-1.0%** of private GDP
- Investment income tax: **~0%** effectively (BUG-19: most dividends untaxed)
- **Total effective revenue: ≈15.0-15.3% of private-sector GDP**

**Spending side** (monthly, as fraction of potential GDP):
- Base spending: potential_gdp × base_spending (17%) = **17.0%** of potential GDP
- Counter-cyclical: additional 0-17% when unemployment > 5%
- Transfer programs (EITC/SNAP/Medicaid): reduce tax_revenue by ~1-3% of GDP
- UI fund shortfalls: additional spending when fund depleted

**Structural gap: spending (17%+) > revenue (15.3%) = deficit of ~1.7% of monthly GDP minimum**

At equilibrium unemployment (5%): ~1.7% monthly deficit × 12 = **~20% of annual GDP deficit**.
This is FAR higher than the ~3-5% typical of the US economy.

#### Why the Gap is Larger Than Expected

1. **Untaxed dividends (BUG-19):** The investment income tax was supposed to capture 15% of
   all dividends. With most dividends untaxed, the government loses ~0.5-0.8% of annual GDP
   in revenue.

2. **Transfer programs reduce revenue, not increase spending:** EITC/SNAP/Medicaid costs are
   subtracted from `govt.tax_revenue` (negative revenue) rather than added to `govt.spending`.
   While the deficit calculation is the same, this means the effective tax rate is even lower.

3. **Non-private sector wages partially escape the multiplier:** 40% of government spending
   goes to government firm payrolls. These workers pay income tax (22%), returning 8.8% of
   spending as revenue. But the remaining 91.2% doesn't create private-sector demand directly.
   Nonprofits and religious orgs similarly don't generate taxable corporate profits.

4. **Government spending tracks potential GDP, but revenue tracks ACTUAL GDP:**
   Potential GDP adjusts slowly downward (1%/month) but quickly upward (10%/month).
   In a recession, actual GDP (= actual tax base) drops faster than potential GDP (= spending
   base), widening the deficit asymmetrically.

#### What Drives the Variance (124% vs 214%)

The 90-percentage-point variance comes from **stochastic crisis events**:

| Factor | Mechanism | Debt Impact |
|--------|-----------|-------------|
| Stock market crashes | → corporate profits drop → corporate tax ↓, → firm failures → bank bailouts → govt.debt ↑ | +10-30% of GDP per crash |
| Housing crashes | → foreclosures → bank losses → bailouts → govt.debt ↑ | +5-15% of GDP per crash |
| Unemployment spikes | → counter-cyclical spending × spending_response(8.0) → massive spending increase | +5-20% of GDP per recession |
| Fiscal consolidation oscillation | → spending cuts → less demand → higher unemployment → more counter-cyclical → cuts again | +5-10% of GDP (hysteresis) |

**Seeds with 0-1 crashes:** Debt/GDP ≈ 124-150% (structural deficit only)
**Seeds with 2-3 crashes:** Debt/GDP ≈ 150-214% (structural + crisis accumulation)

The counter-cyclical spending multiplier of 8.0 is particularly aggressive: each 1 percentage
point of unemployment above 5% adds 8% to government spending. At 10% unemployment (5pp
above target), spending increases by 40%. This provides strong stabilization but at enormous
fiscal cost.

#### Fiscal Consolidation Feedback Loop

The model's fiscal consolidation creates a **damped oscillation**:
1. High debt → spending cuts (consolidation)
2. Spending cuts → less demand → higher unemployment
3. Higher unemployment → counter-cyclical spending increase (partially offsetting cuts)
4. Net effect: smaller deficit, but also slower growth → lower tax revenue
5. Debt ratio stabilizes but doesn't decrease (numerator and denominator both shrink)

The 200% hard brake (`spending = min(spending, revenue × 1.02)`) effectively caps debt
accumulation by forcing near-balanced budgets. Seeds that trigger this brake converge to
~200-214%.

### Recommendations for Debt/GDP Calibration

1. **Fix BUG-19** (untaxed dividends): This alone could reduce the structural deficit by
   ~0.5-0.8% of annual GDP, or ~10-16 percentage points of Debt/GDP over 20 years.
2. **Reduce base_spending from 0.17 to 0.15:** Match effective tax rate more closely.
3. **Add payroll tax revenue:** Real US government collects 7.65% FICA separately from income
   tax. The 22% income_tax_rate is described as including FICA, but FICA goes to trust funds
   (SS/Medicare), not general revenue. Splitting this would allow more targeted calibration.
4. **Reduce spending_response from 8.0 to 4.0-5.0:** Still strongly counter-cyclical but
   less fiscal cost per unemployment point.

---

## Stock-Flow Consistency Check

### Money Conservation Audit

Traced every money creation and destruction channel:

| Channel | Type | Phase | Verified |
|---------|------|-------|----------|
| Government deficit spending | Creation | 9, 9a | ✓ Tracked as debt |
| Bank loans (make_loan!) | Creation | 3, 4 | ✓ Balanced by firm.cash ↑ |
| Loan principal repayment | Destruction | 3, 13a | ✓ firm.cash ↓, loans ↓ |
| Loan interest payment | Destruction | 3 | ⚠ firm.cash ↓ but only enters P&L, not reserves (BUG 34 fix intentional) |
| Deposit interest | Creation | 2 | ⚠ Creates money by draining reserves (BUG-21) |
| Bank recapitalization | Creation | 16b | ✓ Central bank money, tracked |
| Banking sector dividends | Creation | 2 | ⚠ Money from bank equity accounting → household wealth |
| Firm dividends | Transfer | 13b | ✓ firm.cash ↓, h.wealth ↑ (balanced) |
| CommercialBank dividends | Creation | 16 | ⚠ cbank.capital ↓ → h.wealth ↑ (capital is accounting, not real money) |
| CommercialBank 20% profit leak | Destruction | 16 | ✗ **BUG-20**: 20% vanishes |
| Tax collection | Destruction | 9 | ✓ h.wealth ↓ / f.cash ↓ |
| Household consumption | Transfer | 11 | ✓ h.wealth ↓, f.cash ↑ (via revenue) |
| Rent collection | Transfer | 9b | ✓ h.wealth ↓, housing sector → firms + landlords |
| Bankruptcy liquidation | Transfer/Destruction | 14 | ✓ Remaining cash → shareholders (BUG-14 fix) |
| Bad debt write-off | Destruction (equity) | 13a, 14 | ✓ Bank equity ↓ |

### Key Finding: The Banking System Has Confused Money Accounting

The CommercialBank operates in a hybrid mode where:
- **Loans create money** (firm.cash ↑, bank.loans ↑) — correct
- **Principal repayment destroys money** (firm.cash ↓, bank.loans ↓) — correct (BUG 34 fix)
- **Interest payments destroy money** (firm.cash ↓, nothing ↑) — intentional but creates imbalance
- **Dividends create money** (h.wealth ↑, bank.capital ↓) — capital is just a number

The net effect is that the banking system is a **net money destroyer** when loan interest
exceeds dividends, and a **net money creator** when dividends exceed loan interest. The
reserve injection mechanism (Phase 16b) provides a backstop but adds untracked money creation.

This is a conceptual tension in the model: the bank's `capital` is treated as both an
accounting constraint (for lending capacity) and a real money pool (for dividend distribution).
It can't be both.

---

## Phase Ordering Analysis

### Critical Phase Dependencies

| Dependency | Phases | Issue |
|-----------|--------|-------|
| **Investment income tax timing** | 9 → 13b → 16 | **BUG-19**: Tax collected before most dividends distributed |
| Potential GDP update | 9 (uses last_metrics) | OK: uses private revenue from PREVIOUS step |
| Unemployment for spending | 7 → 9 | OK: recomputed after labor market |
| Wage payment → Tax | 8 → 9 | OK: wages paid before taxes |
| Tax → Transfers | 9 → 9(transfers) | OK: uses pre-transfer income snapshot (BUG 01/02 fix) |
| Revenue → Profit | 11 → 13 | OK: revenue from market clearing before profit calc |
| Profit → Dividends | 13 → 13b | OK: profit calculated before dividends |
| Dividends → Stock market | 13b → 13c | OK: dividends before market update |
| Firm dynamics → Stabilizer | 14 → 15 | OK: bankruptcies before UI payments |
| All spending → Deficit | all → end of step | ⚠ Multiple phases add to govt.spending AFTER initial calculation |

### Government Spending Mutation Across Phases

`govt.spending` is set in Phase 9 but modified in multiple later phases:
- Phase 11: `govt.spending += stimulus_extra` (contract stimulus boost)
- Phase 15: `govt.spending += govt_ui_transfer` (UI fund shortfall)
- Phase 12: `govt.spending += stimulus_disbursement.spending` (infrastructure)
- Phase 12: `govt.spending += stimulus_disbursement.tax_cuts + transfers` (rebates/transfers)
- Phase 12: `govt.spending += total_stimulus_checks_paid` (checks)
- Phase 12c: `govt.spending += grant_amount` (PPP grants)

The final `govt.deficit = govt.spending - govt.tax_revenue` captures all of these.
This is correct but makes the spending figure hard to interpret — it's not the PLANNED
spending but the ACTUAL total fiscal outflow including all emergency measures.

### Phase Ordering Recommendation

The investment income tax (BUG-19) is the only phase ordering bug with material impact.
Other phase dependencies are correctly handled through the sequential phase structure.
A potential improvement would be to reorganize into:
1. Income generation (wages, dividends, interest, transfers)
2. Tax collection (after ALL income sources)
3. Consumption and market clearing
4. Financial sector operations

---

## Appendix: Additional Observations

### Consumption Floor vs Wealth Cap Interaction
The consumption floor (`avg_wage * 0.30`) is applied in `calculate_desired_consumption` but
then capped by wealth in `clear_goods_market!`: `desired = min(desired, h.wealth)`. This
means the floor is effectively `min(avg_wage * 0.30, h.wealth)`. For destitute households
with zero wealth, consumption is zero regardless of the floor. The floor only helps
households with SOME wealth but low income. This is economically reasonable but means the
"minimum subsistence" narrative in the comments is slightly misleading.

### Depreciation Charge Scaling
The depreciation charge uses `firm.wage_offer * 0.12` as the capital cost per unit.
As wages grow (from COLA and wage dynamics), depreciation costs grow proportionally.
This is intentionally wage-anchored, but it means firms in wage-inflated sectors (e.g.,
after a tight labor market) face higher depreciation costs even if their physical capital
hasn't changed. This creates a pro-cyclical profit squeeze that might be too aggressive.

### Housing Sector Rent ≠ Housing Market Home Prices
Two separate housing systems coexist:
1. `HousingSector` (rental market): rent tracks wages, 80% recirculates as maintenance
2. `HousingMarket` (ownership market): home prices follow appreciation + bubble dynamics

These are independent: rent doesn't affect home prices, and home prices don't affect rent.
In reality, they're strongly correlated (rent-vs-buy arbitrage). This separation means
housing crashes affect homeowners but NOT renters, and rental inflation can diverge from
home price appreciation. This is a simplification, not a bug, but worth noting for
scenario accuracy.
