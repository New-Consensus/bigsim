# CrashLab Simulation Lore
*Field notes on simulation behavior. Consult before changing parameters.*
*Newest entries first within each section.*

---

## Recent Discoveries

### First-Month Unemployment Spike
**Discovered:** 2026-02-03 | **Variables:** init_employment_rate, months_unemployed, separation_rate, hiring freeze

**Observation:** Despite `init_employment_rate=0.965` (3.5% initial unemployment), unemployment jumps to ~10% in months 1-3 before slowly recovering.

**Causal Chain:**
1. 35 initially unemployed households start at `months_unemployed=1` — they need 2 more months to be hireable (3-month hiring freeze in `process_hiring!`)
2. Natural separations at `separation_rate=0.016` create ~15 newly separated workers per month, each starting at `months_unemployed=0` — also frozen for 3 months
3. Pipeline builds: ~35 frozen (initial) + ~15/month × 3 months ≈ 80 unhireable workers = ~8% structural floor
4. Meanwhile, firms see reduced sales (fewer consumers) → EMA of `expected_demand` drops → `target_employees` drops → layoffs compound the problem
5. Inventory builds because production targets are still based on old expected demand while actual demand has already fallen
6. Inventory-accelerator feedback: high inventory → production cut → more layoffs → less demand → higher inventory

**Key Insight:** The 3-month hiring freeze creates a structural "pipeline" of unhireable workers. Combined with natural separations feeding into the same pipeline, unemployment overshoots massively before anyone becomes hireable.

**Tried:** Analyzed the math; identified multiple options
**Resolution:** Pending — options include: (a) set init `months_unemployed=3` so initial unemployed are immediately hireable, (b) reduce freeze period for initial workers, (c) better calibrate init demand to match reduced consumption from unemployed, (d) warm-start init `months_unemployed` to varied values

---

## Initialization & Warm Start

### Warm-Start Steady-State Calibration
**Discovered:** 2026-02-03 | **Variables:** n_firms, init_employment_rate, init_inventory_months, base_markup, init_debt_multiplier

**Observation:** Initial transient (the gap between starting conditions and steady state) caused 60 months of unrealistic behavior. Calibrating init values to match observed steady-state cut it to ~24 months.

**Causal Chain:**
1. Analyzed 20-year baseline run (seed=42) for steady-state values
2. Found 5 root causes of transient: too many firms (100→78 steady), too much unemployment (10%→5.5% steady), low inventory (2.0→2.9mo steady), early deflation (markup 0.18→0.172 steady), low govt debt
3. Implemented 10 parameter changes across 3 files (types/economy.jl, initialize.jl, econsim_server.jl)

**Key Insight:** Start the simulation as close to steady state as possible. Every mismatch between init values and steady state creates a transient that cascades through feedback loops.

**Tried:** Changed `n_firms=80`, `init_employment_rate=0.965`, `init_inventory_months=2.9`, `base_markup=0.172`, `init_debt_multiplier=7.0`, `capital_utilization=0.72`
**Resolution:** Partial — transient reduced from ~60 to ~24 months. Unemployment still starts ~9.2% (target was 5.5%). See "First-Month Unemployment Spike" for the remaining issue.

### Initial Conditions Cause Instant Zero Unemployment
**Discovered:** 2026-02-02 | **Variables:** init_employment_rate, init_inventory_months

**Observation:** With 5% initial unemployment + 4 months of inventory, unemployment instantly dropped to 0% and stayed there for years, causing unsustainable wage growth.

**Causal Chain:**
1. 4 months of inventory = firms have huge buffers → high sales relative to production
2. High sales → high `expected_demand` → high `target_employees`
3. Only 5% unemployed = 50 workers → all hired immediately
4. 0% unemployment → max wage pressure → wage-price spiral
5. No natural separation flow large enough to offset instant hiring

**Key Insight:** Inventory is a demand signal amplifier. Too much initial inventory makes firms think demand is higher than reality, triggering over-hiring.

**Tried:** Changed init_employment_rate from 0.92 to 0.965, init_inventory_months from 4.0 to 2.9
**Resolution:** Fixed by warm-start calibration (see above)

### Init Demand Mismatch Creates False Price Signals
**Discovered:** 2026-02-03 | **Variables:** expected_demand, sales_history, household_consumption

**Observation:** Initial `expected_demand` was calculated from theoretical equilibrium (wages × MPC) but actual first-month demand was lower because (a) unemployed consume less and (b) taxes/rent hadn't been calibrated.

**Causal Chain:**
1. `initialize_economy` calculates demand as: `after_tax_wages × avg_mpc + govt_spending + investment + wealth_consumption + housing_maintenance`
2. But actual consumption in month 1 differs because the consumption function uses `h.income` (which is 0 until wages are paid) and `h.wealth` (which takes the full wealth draw)
3. Demand shortfall → excess inventory → firms cut production → layoffs → worse demand

**Key Insight:** Init demand estimation must match the ACTUAL consumption function behavior in month 1, not theoretical equilibrium. Include all demand sources: household, government, investment, housing maintenance.

**Tried:** Added housing maintenance recirculation (`total_wages * 0.30 * 0.30`) and wealth consumption (`total_wealth * 0.02`) to init demand calculation
**Resolution:** Improved but still not perfect — the first month always has some mismatch

---

## Labor Market

### Counter-Cyclical Hiring Caps Enable Recovery
**Discovered:** 2026-02-02 | **Variables:** max_hires_economy, cap_rate, unemp_rate_now

**Observation:** With fixed hiring cap (1.5% of workforce), recovery from recession was impossibly slow: 15 hires/month − 13 separations/month = only 2 net hires/month. Recovery from 10% to 5% unemployment would take 2+ years.

**Causal Chain:**
1. Fixed cap_rate=0.015 → max_hires=15/month
2. Natural separations at 1.6% = ~15/month
3. Net hiring ≈ 0 during recovery — economy trapped in high unemployment
4. BUG 23 FIX: In slack labor markets, many applicants per vacancy means matching is FASTER
5. Solution: cap_rate scales from 0.5% (at 3.2% unemp) to 2.0% (at 9%+ unemp)

**Key Insight:** Hiring speed should be counter-cyclical. In recessions (many applicants), firms fill positions faster. In booms (few candidates), hiring is slow. Without this asymmetry, the economy can't recover from shocks.

**Tried:** Counter-cyclical cap schedule: `unemp > 0.09 → 2.0%`, `unemp > 0.07 → 1.5-2.0%`, `unemp < 0.045 → 1.0%`, `unemp < 0.04 → 0.8%`, `unemp < 0.032 → 0.5%`
**Resolution:** Implemented. Recovery from recessions now takes ~12-18 months, realistic.

### Separation Rate Tuning History
**Discovered:** 2026-02-02 | **Variables:** separation_rate, months_unemployed, frictional_floor

**Observation:** Separation rate needed multiple iterations to find the value that creates a realistic ~4-5% frictional unemployment floor.

**Causal Chain:**
1. Workers separated each month enter with `months_unemployed=0`
2. 3-month hiring freeze means they stay unemployed for 3 months minimum
3. Pipeline of unhireable workers = `separation_rate × workforce × 3 months`
4. At 1.6%: ~15 separations/month × 3 months = ~45 pipeline = ~4.5% floor
5. US JOLTS shows ~3.5% monthly total separation — our 1.6% is still conservative

**Key Insight:** Frictional floor = `separation_rate × hiring_freeze_months × workforce`. This is a mechanical relationship — tune the product, not individual terms.

**Tried:** BUG 17 history: 1.0% → 1.3% → 1.4% → 1.6% (BUG 24 FIX, final)
**Resolution:** 1.6%/month settled. Creates ~4.5% frictional floor with 3-month freeze.

### Frictional Unemployment Floor (3-Month Hiring Freeze)
**Discovered:** 2026-02-02 | **Variables:** months_unemployed, reservation_wage, match_prob

**Observation:** Without friction, unemployment hits 0% during booms, causing unsustainable wage growth. The 3-month freeze + 50% match probability creates a realistic floor.

**Causal Chain:**
1. `if h.months_unemployed < 3: continue` — workers can't be hired for 3 months after becoming unemployed
2. Even eligible workers only match with 50% probability (`match_prob = 0.50`)
3. Combined effect: natural separation pipeline + matching friction = 4-5% floor
4. Firms compete for scarce labor when unemployment is low → wage growth anchored

**Key Insight:** The hiring freeze represents real job transition time (search, interviews, onboarding, relocation). It's the primary mechanism creating the frictional floor — without it, the model has no NAIRU.

**Tried:** Various freeze durations; 3 months balances realism with recovery speed
**Resolution:** Settled at 3-month freeze + 50% match probability

### Profitability-Based Hiring Floor Prevents Permanent Recessions
**Discovered:** 2026-02-02 | **Variables:** profit, cash, target_employees, expected_demand

**Observation:** During recovery, `expected_demand` (EMA of sales) lags actual demand by months. Firms with profit and cash were laying off because the EMA hadn't caught up.

**Causal Chain:**
1. Recession: sales drop → expected_demand drops → target_employees drops → layoffs
2. Recovery begins: demand rises → sales rise → but EMA responds slowly (α=0.3)
3. Firms are now profitable with healthy cash → but EMA still says "low demand"
4. Without profitability floor: firms continue cutting, recession self-perpetuates
5. With floor: profitable firms with >3 months cash maintain 95% of workforce; with >6 months and positive avg profit, target 105%

**Key Insight:** Demand-based hiring targets create a ratchet problem during recovery. Profitability is a LEADING indicator of demand; expected_demand is LAGGING. Use both.

**Tried:** Profitability-based hiring floor in `calculate_target_employees`
**Resolution:** Implemented. Prevents recessions from becoming permanent.

### Sustainable Wage Growth Cap
**Discovered:** 2026-02-02 | **Variables:** posted_wage, wage_offer, max_sustainable_wage

**Observation:** During booms, job search dynamics pushed wages up faster than productivity, creating profit squeezes that triggered recessions with no recovery (wages ratcheted up permanently).

**Causal Chain:**
1. Tight labor market → turnover pressure → firms raise posted_wage
2. COLA adds ~0.145%/month on top
3. Without cap, wages grow 1-2%/month during booms = 12-27%/year
4. Productivity grows ~0.6%/year → massive wage-productivity gap
5. Profit margins collapse → firms fire → recession → but wages don't fall back (sticky downward)

**Key Insight:** Wage growth must be capped at approximately productivity growth + target inflation. Cap is 0.4%/month ≈ 4.8%/year (matches ~1% productivity + 2% inflation + margin).

**Tried:** `max_sustainable_wage = current_posted * 1.004` per month
**Resolution:** Implemented in `update_posted_wages!`. Prevents wage-price spirals while allowing realistic growth.

---

## Inventory & Production

### Inventory-Aware Production Fixed 99% Utilization Bug
**Discovered:** 2026-02-02 | **Variables:** capacity_utilization, inventory, expected_demand, production_target

**Observation:** BUG 24: Firms ALWAYS produced at full capacity → 99% utilization, zero inventory. Production was `min(capacity, 1.2 × expected_demand)`, but since `expected_demand` tracked `sales ≈ production ≈ capacity`, the cap never bound.

**Causal Chain:**
1. Old formula: `output = min(capacity, 1.2 * expected_demand)`
2. In steady state: expected_demand ≈ sales ≈ production ≈ capacity (circular)
3. 1.2× buffer meant firms always produced at capacity
4. Inventory = 0 at all times → any demand shock caused immediate stockout
5. No natural business cycle (inventory cycle is a key driver)

**Key Insight:** Firms produce to meet expected demand AND maintain a target inventory buffer. Production target = `expected_demand + replenishment + 5% buffer`, where `replenishment = (target_inventory - current_inventory) × 0.30`. This creates 75-85% utilization in normal times.

**Tried:** Inventory-aware production: `production_target = expected_demand + (target_inv - inv) × 0.30 + expected_demand × 0.05`, floored at `expected_demand × 0.50`
**Resolution:** Implemented. Capacity utilization now 72-85% (realistic), positive inventory (1-3 months buffer), natural inventory cycles.

### Capital Goods Are Produced-to-Order
**Discovered:** 2026-02-02 | **Variables:** investment, inventory, sales, revenue

**Observation:** BUG 24: Investment and government spending were depleting consumer goods inventory. A factory ordering a new machine shouldn't reduce grocery store shelves.

**Causal Chain:**
1. Investment spending, government procurement, and housing maintenance all depleted firm inventory
2. This meant consumer goods supply was competing with ALL other demand
3. Consumer shortages appeared even when total production was adequate
4. Fix: these demand types generate revenue and sales signals but do NOT deplete inventory
5. They are "produced to order" — defense contracts, infrastructure, capital equipment

**Key Insight:** Not all demand draws from the same inventory pool. Capital goods, government contracts, and maintenance services are produced to order. Only consumer goods come from retail inventory.

**Tried:** Revenue and sales tracked for demand signals, but `inventory NOT depleted` for investment, government, and housing maintenance spending
**Resolution:** Implemented across all three demand types in step.jl Phase 11

### Unmet Demand Adjustment Prevents Supply-Constrained Traps
**Discovered:** 2026-02-02 | **Variables:** capacity_utilization, inventory, expected_demand, sales_history

**Observation:** When firms are supply-constrained (capacity_utilization > 90%, inventory < 1.0), sales don't reflect true demand. Using past sales as demand forecast creates a trap.

**Causal Chain:**
1. Low production → low sales (can't sell what you don't have)
2. Low sales → low expected_demand (EMA of sales)
3. Low expected_demand → low target_employees → low production
4. Self-reinforcing trap: firm can never grow because it can't see unmet demand
5. Fix: when supply-constrained, set `expected_demand = max(base_demand, production_capacity × 1.20)`

**Key Insight:** When a firm sells everything it produces with zero inventory, it knows demand ≥ supply. True demand is likely higher. Override the backward-looking EMA with a forward-looking capacity signal.

**Tried:** Unmet demand adjustment in `update_expected_demand!`
**Resolution:** Implemented. Firms at capacity now expand hiring instead of staying trapped.

---

## Pricing & Inflation

### Markup Ratchet: The Biggest Single Bug
**Discovered:** 2026-02-02 | **Variables:** markup, inventory_coverage, target_markup, markup_reversion_speed

**Observation:** 86% of firms had less than 1 month of inventory, pushing markup to the maximum (0.30). Markups never came back down, crushing real wages over time.

**Causal Chain:**
1. Old production model → zero inventory → `inventory_coverage < low_threshold` always
2. Low coverage → markup increased every period
3. Markup hit max (0.30) and stayed there
4. High markup → high prices → low real wages → low demand → more inventory problems
5. Vicious cycle: no mean-reversion mechanism existed

**Key Insight:** Markup MUST mean-revert to a target level. Without mean-reversion, any persistent inventory signal (even from a modeling flaw) ratchets markup to its boundary permanently.

**Tried:** Added mean-reversion: `markup += (target_markup - markup) × markup_reversion_speed`
**Resolution:** Implemented. `target_markup=0.172`, `markup_reversion_speed=0.10` (in PricingParams). Markup now oscillates around target instead of ratcheting.

### Price Stickiness Was a Death Sentence
**Discovered:** 2026-02-02 | **Variables:** price_adjustment_speed, marginal_cost, cost_based_price

**Observation:** At 3%/period price convergence, it took ~5 years for prices to reach their cost-based target. When wages fell during recession, prices stayed high, crushing real demand.

**Causal Chain:**
1. `price = price × 0.97 + cost_based_price × 0.03` — only 3% per period toward target
2. Half-life ≈ 23 months → 5 years to converge
3. Wages fall during recession but prices don't follow for years
4. Real wages collapse → demand collapse → deeper recession → deflation spiral
5. In reality, firms re-price quarterly — stickiness should be months, not years

**Key Insight:** Price stickiness must be moderate (10%/month ≈ quarterly re-pricing) to prevent death spirals. Too sticky (3%) = delayed adjustment kills demand. Too fast (50%) = unrealistic volatility.

**Tried:** Increased `price_adjustment_speed` from 0.03 to 0.10
**Resolution:** Implemented. Price reaches ~72% of target within a year — realistic stickiness.

### COLA Creates Baseline Inflation (Expectations-Augmented Phillips Curve)
**Discovered:** 2026-02-02 | **Variables:** cola_rate, target_cola_monthly, current_unemp, inflation

**Observation:** BUG 21: Without COLA, model converged to ~0.4% inflation. Productivity growth (~0.9%/yr) almost exactly offset wage growth (~1.1%/yr), yielding near-zero unit labor cost increases.

**Causal Chain:**
1. No COLA → wages only grow from labor market tightness and job search
2. Productivity growth offsets wage growth → near-zero cost growth
3. Inflation at 0.4% instead of target 1-3%
4. Low inflation → low nominal GDP growth → low tax revenue growth
5. Persistent structural deficit (revenue/GDP stuck at 17%)
6. Fix: COLA at ~1.75%/year (0.00145/month), scaled by labor market conditions

**Key Insight:** In real economies, workers expect and receive COLA based on inflation expectations. This is the self-fulfilling component of the Phillips curve. Without it, the model lacks the mechanism that anchors inflation expectations.

**Tried:** `target_cola_monthly = 0.00145` (1.75%/year). Originally 2.0% but reduced (BUG 24 FIX) because inventory-aware production stabilized markup pass-through.
**Resolution:** COLA scales with unemployment: full at equilibrium, 30% retained above 10% unemp, 150% below 4% unemp. Creates realistic 2-3% inflation.

### Deflation Spiral from Productivity Gains
**Discovered:** 2026-02-02 | **Variables:** price, productivity, marginal_cost, markup

**Observation:** Old pricing formula `price = marginal_cost × (1 + markup)` caused falling prices as productivity rose. A Mac costs the same every year — it just gets better.

**Causal Chain:**
1. `marginal_cost = wage / productivity`
2. Productivity grows at 0.6%/year → marginal_cost falls
3. `price = falling_marginal_cost × (1 + markup)` → falling prices
4. Falling prices → falling revenue → falling wages → falling demand
5. Deflation spiral accelerates as productivity keeps growing

**Key Insight:** In reality, productivity gains become quality improvements, not price cuts. Prices are sticky and wage-anchored. The pricing model must reflect this — slow adjustment toward cost-based targets, not instant cost pass-through.

**Tried:** Changed from instant cost-based pricing to slow adjustment (`price_adjustment_speed = 0.10`)
**Resolution:** Implemented. Productivity gains now primarily become quality, not deflation.

---

## Government & Fiscal

### Asymmetric Potential GDP Tracking Prevents Pro-Cyclical Spirals
**Discovered:** 2026-02-02 | **Variables:** potential_gdp, actual_gdp, base_spending, spending_multiplier

**Observation:** If potential GDP tracks actual GDP downward quickly during recessions, government spending becomes pro-cyclical: recession → lower potential → lower base spending → deeper recession → death spiral.

**Causal Chain:**
1. Potential GDP used as base for `base_spending = potential_gdp × 0.20`
2. If potential tracks actual down: recession reduces base spending
3. Reduced spending → less demand → deeper recession → lower actual GDP
4. Lower actual → lower potential → even less spending
5. Fix: fast up (10%/period), very slow down (1%/period)

**Key Insight:** Potential GDP represents structural capacity at full employment — it doesn't shrink just because of a demand shortfall. Make it asymmetric: quick to recognize growth, slow to accept decline.

**Tried:** `actual > potential → adjust up 10%/period`, `actual < potential → adjust down 1%/period`
**Resolution:** Implemented. Government spending is genuinely counter-cyclical.

### Government Employment Ratchet (BUG 15)
**Discovered:** 2026-02-02 | **Variables:** current_govt_employees, current_unemp_rate, n_to_release

**Observation:** Government hired during crises (>10% unemployment) but never released workers when unemployment fell. 150 workers hired during a crisis stayed forever, costing ~11% of GDP.

**Causal Chain:**
1. High unemployment → government hires as employer of last resort
2. Economy recovers → unemployment falls → but government workers remain
3. Government wage bill: 150 workers × avg_wage × 0.80 = huge permanent cost
4. Crowds out private sector (workers unavailable) AND inflates debt
5. In reality: WPA ended, CARES expired, government programs are temporary

**Key Insight:** Government employment must be temporary. Release workers gradually (5-10% per month) when unemployment drops below 7%. More aggressive release below 5%.

**Tried:** Government downsizing: 5% of govt workers/month when unemp < 7%, 10%/month when < 5%
**Resolution:** Implemented. Government employment now acts as genuine counter-cyclical buffer.

### Fiscal Consolidation Prevents Debt Spiral
**Discovered:** 2026-02-02 | **Variables:** debt_ratio, spending, tax_revenue, consolidation

**Observation:** Without any debt constraint, government debt spiraled to thousands of percent of GDP — a "release valve" that masked other problems.

**Causal Chain:**
1. Counter-cyclical spending during downturns increases debt
2. Without consolidation, debt only goes up (asymmetric: spend in bad times, don't save in good times)
3. Interest on debt (implicit) crowds out productive spending
4. Eventually reaches crisis levels (>300% GDP triggers forced restructuring)
5. Fix: mild consolidation above 60% GDP, moderate above 100%, hard brake above 250-300%

**Key Insight:** Multiple graduated constraints work better than one hard cap. Mild pressure at 60% GDP, moderate at 100%, severe at 250%, hard restructuring at 300%. Plus stronger fiscal surplus during booms (`spending_multiplier = 1.0 + unemployment_gap × 5.0` when gap is negative).

**Tried:** Graduated system: 60-100% → 0-5% spending reduction, 100-200% → 0-10%, >250% → forced 10% cut, >300% → debt restructuring to 250%
**Resolution:** Implemented. Debt/GDP stabilizes at 50-120% across business cycles.

### Government Workers Paid After Market = Zombie Consumers (BUG 33)
**Discovered:** 2026-02-03 | **Variables:** govt_wage_bill, h.income, consumption, Phase 8b vs Phase 15b

**Observation:** Government workers were paid in Phase 15b (after goods market, Phase 10/11). At consumption time, their `h.income` was just `deposit_interest - rent` ≈ 0, making them consume 58% less than private workers.

**Causal Chain:**
1. Government workers: `h.employed = true`, `h.employer_id = -1`
2. Private workers paid in Phase 8 (before consumption)
3. Government workers paid in Phase 15b (after consumption)
4. At consumption time: govt worker `h.income ≈ 0` → consumed almost nothing
5. Government employment was supposed to boost demand but barely did
6. Fix: Move EXISTING govt worker payment to Phase 8b, keep new hiring in Phase 15b

**Key Insight:** Pay timing relative to the consumption phase determines the demand impact of any income source. Pay before consumption = creates demand. Pay after = money trapped until next period.

**Tried:** Split government worker payment: existing workers in Phase 8b (before market), new hiring in Phase 15b (after unemployment computed)
**Resolution:** Implemented. Government workers now consume normally.

---

## Banking & Credit

### Deposit Interest Was Free Money (BUG 30)
**Discovered:** 2026-02-02 | **Variables:** deposit_rate_monthly, cbank.reserves, cbank.interest_expense, h.deposits

**Observation:** Deposit interest was added to household wealth but NOT deducted from the bank. This created ~165/month ≈ 0.9% of GDP in money from nowhere. Over 20 years: 39,658 in phantom money.

**Causal Chain:**
1. `h.wealth += interest_earned` — household gets richer
2. Bank doesn't lose anything — no `cbank.reserves -= interest_earned`
3. Money supply grows by deposit interest every month
4. Over 20 years: massive phantom wealth accumulation
5. Fix: `cbank.reserves -= total_deposit_interest; cbank.interest_expense += total_deposit_interest`

**Key Insight:** Every financial flow must have two sides. If a household gains money, some entity must lose it. This is double-entry bookkeeping — violations create money from nothing.

**Tried:** Deduct deposit interest from bank reserves and track as interest_expense
**Resolution:** Implemented. Money is conserved in the banking system.

### Deposit-Wealth Desynchronization (BUG 32)
**Discovered:** 2026-02-02 | **Variables:** h.deposits, h.wealth, cbank.deposits

**Observation:** When household wealth dropped below deposits (from consumption, tax, rent), only `h.deposits` was capped but `cbank.deposits` was NOT reduced. Growing ~11% desync over 20 years.

**Causal Chain:**
1. Household spends from wealth: `h.wealth -= consumption`
2. If `h.wealth < h.deposits`: household has withdrawn from bank account
3. Old code: `h.deposits = h.wealth` but forgot `cbank.deposits -= withdrawal`
4. Bank thought it had more deposits than it did → inflated lending capacity
5. Over 20 years: bank deposits drifted 11% above actual household deposits

**Key Insight:** Bank aggregate deposits must always equal sum of household deposits. When a household's wealth drops below their deposit level, the bank's liability shrinks too — that's how spending from a bank account works.

**Tried:** `withdrawal = h.deposits - h.wealth; cbank.deposits -= withdrawal`
**Resolution:** Implemented. Bank and household deposit accounting stay synchronized.

### All Lending Through Commercial Bank (BUG 29)
**Discovered:** 2026-02-02 | **Variables:** cbank.loans_outstanding, bank.loans_outstanding, CentralBank, CommercialBank

**Observation:** Working capital loans were being issued by the CentralBank directly. Central banks don't lend to firms — they set monetary policy and act as lender of last resort.

**Causal Chain:**
1. Old code: `CentralBank` made direct loans to firms
2. This bypassed the commercial banking system entirely
3. No credit intermediation, no deposit multiplier, no banking P&L
4. Fix: Route all lending through `CommercialBank`; `CentralBank` is monetary policy only
5. Bank recapitalization is central bank money creation (not government debt — BUG 16 FIX)

**Key Insight:** The central bank and commercial bank have fundamentally different roles. Central bank = monetary policy + lender of last resort. Commercial bank = intermediates deposits to loans. Mixing them hides the credit creation mechanism.

**Tried:** Created CommercialBank entity, rerouted all lending, updated loan write-offs
**Resolution:** Implemented. Clean separation of monetary policy and credit intermediation.

### Emergency Recapitalization Was Government Debt (BUG 16)
**Discovered:** 2026-02-02 | **Variables:** cbank.capital, emergency_injection, govt.debt

**Observation:** Two bugs: (1) emergency bank recapitalization was fully counted as government debt — but Fed-style bailouts are central bank balance sheet operations, not fiscal spending; (2) a 1000/month minimum injection meant at least 12,000/year (6% of GDP) went straight to government debt even when bank was healthy.

**Causal Chain:**
1. `proactive_injection = max(capital_gap, capacity_gap, 1000.0)` — always at least 1000
2. `govt.debt += proactive_injection` — counted as fiscal spending
3. 1000/month × 12 = 12,000/year ≈ 6% of GDP added to debt from "nothing"
4. Fix (a): Emergency injections are central bank money creation, NOT government debt
5. Fix (b): Remove 1000 minimum — only inject actual gap

**Key Insight:** The Fed's 2008-2009 bailouts expanded the Fed's balance sheet — they did NOT add to the national debt. Only the Treasury's TARP was fiscal. This distinction matters enormously for debt dynamics.

**Tried:** Removed 1000 minimum, split emergency injection (50% govt debt, 50% central bank), proactive injection = purely central bank
**Resolution:** Implemented. Government debt no longer inflated by routine bank maintenance.

### UI Fund Backstop Was Hidden Money Printing (BUG 28)
**Discovered:** 2026-02-02 | **Variables:** fund.balance, total_benefits_needed, govt_ui_transfer

**Observation:** When the UI fund was depleted (84% of the time), a "central bank backstop" created money from nothing to pay benefits. ~0.3% of GDP/month in hidden money creation.

**Causal Chain:**
1. UI fund depleted → benefits still paid
2. Old code: "central bank backstop" created reserves to cover shortfall
3. This was functionally money printing — no entity lost anything
4. In reality: US states borrow from federal UI trust fund, which borrows from Treasury
5. Fix: Government covers the shortfall — adds to `govt.spending` and `govt.debt`

**Key Insight:** There's no free lunch in fiscal policy. If the UI fund is depleted, someone must pay — and that someone is the government, through borrowing. Making this explicit reveals the true fiscal cost of automatic stabilizers.

**Tried:** `govt.spending += govt_ui_transfer` when fund depleted
**Resolution:** Implemented. UI shortfall is now explicit fiscal spending.

---

## Firm Dynamics

### Zero-Employee Zombie Firms (BUG 29)
**Discovered:** 2026-02-02 | **Variables:** employees, age, revenue, cash, is_active

**Observation:** Firms with 0 employees persisted as passive inventory sellers. They looked "profitable" (revenue from old inventory, zero costs) and "solvent" (positive cash + net worth), so no exit condition triggered.

**Causal Chain:**
1. Firm loses all employees through attrition
2. No employees → no production → but has remaining inventory
3. Sells inventory → generates revenue → looks profitable
4. Once inventory gone: shell with cash, no productive capacity
5. Never rehires (no revenue from production to fund wages)
6. Fix: Force exit after 6 months with 0 employees (`f.age > 6`)

**Key Insight:** A firm without workers either hires people quickly or liquidates. The model needs an explicit exit condition for zombie firms — profitability metrics alone can't detect them.

**Tried:** `length(f.employees) == 0 && f.age > 6 → push to bankrupt list`
**Resolution:** Implemented. Also added exit for chronically tiny firms (≤2 workers, 24+ months, negative avg profit).

### Firm Entry Caused Market Fragmentation
**Discovered:** 2026-02-02 | **Variables:** entry_rate, entry_prob, max_firms, n_firms

**Observation:** Firm entry was too easy — economy fragmented from 100 to 200+ tiny firms. Each new firm stole demand from existing ones, making all firms smaller and less viable.

**Causal Chain:**
1. Entry conditions too loose: profit_signal OR supply_shortage OR high_unemployment
2. Entry probability too high: 30-80% depending on conditions
3. New firms fragment demand: same total spending split across more firms
4. Smaller firms = less efficient = more failures = more entry (vicious cycle)
5. Economy fills with tiny firms that can't sustain themselves

**Key Insight:** More firms don't create more demand — they fragment it. Entry barriers must be high enough to prevent fragmentation. Crowding penalty (`excess_ratio^2`) throttles entry as firm count approaches ideal (n_households ÷ 10).

**Tried:** Tightened barriers: entry_prob in normal times = 10% (was 30%), added quadratic crowding penalty, max_firms cap, supply_shortage requires STRONG signal (util > 95% AND inv < 0.5 months)
**Resolution:** Implemented. Firm count stabilizes at 75-90 (was fragmenting to 200+).

### Bankruptcy Liquidation Value Must Return to Circular Flow (BUG 29)
**Discovered:** 2026-02-02 | **Variables:** firm.cash, liquidation_value, h.wealth

**Observation:** When firms went bankrupt, their remaining cash was simply zeroed out — destroyed from the circular flow. Money disappeared every time a firm exited.

**Causal Chain:**
1. Bankrupt firm: `firm.cash = 0.0` — money destroyed
2. Every bankruptcy = money permanently removed from economy
3. Over many business cycles: cumulative money destruction = deflationary pressure
4. Fix: distribute `liquidation_value = max(0, cash - debt)` to households (shareholders)

**Key Insight:** In a circular flow model, money destruction is as dangerous as money creation. When firms liquidate, remaining assets after debt go to shareholders. This keeps money in the system.

**Tried:** Distribute liquidation value proportionally to household wealth
**Resolution:** Implemented. Circular flow preserved through firm exit.

---

## Housing

### Housing Demand Leak: 30% of Rent Was Destroyed
**Discovered:** 2026-02-02 | **Variables:** operating_costs_rate, operating_costs_this_period, housing_maintenance

**Observation:** Housing operating costs (30% of rent = maintenance, repairs, property services) were tracked but never flowed back into the economy. With rent absorbing ~30% of wages, this destroyed ~9% of all wage income every period.

**Causal Chain:**
1. `operating_costs = total_rent × 0.30` — correctly calculated
2. But operating costs went... nowhere. Just a number on the HousingSector struct.
3. Over 20 years: 271% of initial wealth evaporated
4. Massive demand leak → chronic deflation → firm failures → unemployment
5. Fix: Route `operating_costs_this_period` to firms as maintenance demand in step.jl

**Key Insight:** Every cost in the model must flow somewhere. If money leaves one entity, it must enter another. Housing maintenance is REAL spending on plumbers, electricians, property managers — it's demand for firms.

**Tried:** Added housing maintenance spending block in Phase 11 of step.jl, produced to order (services, not physical goods)
**Resolution:** Implemented. Housing maintenance now generates ~9% of firm revenue. Also added to init demand estimation.

### Rent Deducted from Income Enables Correct Consumption
**Discovered:** 2026-02-02 | **Variables:** h.income, h.wealth, housing.current_rent, consumption

**Observation:** BUG 25: Income needed to reflect disposable income (after tax AND rent) for the consumption function to work. Previously `h.income = gross_wage`, and tax + rent + MPC × gross totaled 127% of wage — households couldn't save.

**Causal Chain:**
1. Old: `h.income = gross_wage`, tax and rent deducted only from `h.wealth`
2. Consumption = `MPC × h.income + wealth_draw = 0.75 × gross + 0.055 × wealth`
3. Plus tax (24%) + rent (30%) from wealth → total spending > 100% of wage
4. Households burn through wealth → 75% had zero wealth by year 5
5. Fix: deduct tax and rent from `h.income` so consumption uses disposable income

**Key Insight:** The consumption function must use DISPOSABLE income (post-tax, post-rent), not gross income. Otherwise, consumption + mandatory spending exceeds income and savings are impossible.

**Tried:** `h.income -= tax` in Phase 9, `h.income -= rent` in Phase 9b
**Resolution:** Implemented. Wealth draw increased from 4% to 5.5% to partially compensate for lower base consumption.

---

## Investment

### Depreciation Must Be a Cost (BUG 31)
**Discovered:** 2026-02-02 | **Variables:** depreciation_charge, firm.costs, firm.profit, capital_stock, depreciation_rate

**Observation:** Depreciation was applied physically (capital_stock reduced) but NOT counted as a cost in profit calculation. This overstated profits by ~75%, causing excess dividends (~5% of GDP/month) and excess corporate taxes.

**Causal Chain:**
1. `firm.costs = wage_bill + wc_interest + inv_interest` — no depreciation!
2. Profit = revenue - costs (too high because missing depreciation)
3. Excess profit → excess dividends (50% of profit to households)
4. Excess profit → excess corporate tax
5. Insufficient retained cash for maintenance investment
6. Capital stock declining 9% over 20 years despite investment
7. Fix: `depreciation_charge = depreciation_units × capital_cost_per_unit`, added to costs

**Key Insight:** In GAAP/IFRS, depreciation is ALWAYS a cost. It's non-cash (actual outflow is via maintenance investment), but it reduces reported profit, which reduces dividends and taxes — keeping cash in the firm for capital maintenance. Replacement cost depreciation is appropriate for ABM.

**Tried:** Added `depreciation_charge` to `firm.costs`. Income tax raised from 22% to 24% to compensate for lower corporate tax revenue.
**Resolution:** Implemented. Capital stock now stable long-term with maintenance investment.

### Maintenance Investment Is Mandatory
**Discovered:** 2026-02-02 | **Variables:** capital_stock, capital_gap, depreciation_this_period, maintenance_investment

**Observation:** Without mandatory maintenance investment, capital stock eroded through depreciation even when firms had cash. Growth investment only triggered for profitable, capacity-constrained firms.

**Causal Chain:**
1. Depreciation at 1.0%/month = ~11%/year capital erosion
2. Growth investment: `should_invest` requires positive profit AND high capacity utilization
3. During recessions: firms don't invest (not profitable) → capital erodes → capacity falls
4. Recovery: reduced capacity → can't produce enough → slow recovery
5. Fix: mandatory maintenance investment separate from growth investment

**Key Insight:** Firms maintain capital regardless of profitability — it's not optional. Maintenance investment = replace depreciation + close 5% of gap to target capital. Growth investment is a separate, conditional decision.

**Tried:** Step A (mandatory maintenance) before Step B (conditional growth) in `run_investment_phase!`
**Resolution:** Implemented. Capital stock maintained even during recessions.

---

## Interaction Effects

### Income Reset + Government Workers = Invisible Wealth Accumulation (BUG 18)
**Discovered:** 2026-02-02 | **Variables:** h.income, h.employed, h.employer_id

**Observation:** Income was only reset for firm employees (in Phase 8: `h.income = wage`). Government workers (`employer_id = -1`) and unemployed never had income reset, causing it to accumulate across months.

**Causal Chain:**
1. Firm employees: `h.income = 0; h.income += wage` each month (reset + new wage)
2. Government workers: `h.income += govt_wage` each month (no reset → accumulates)
3. After 24 months: govt worker income = 149 instead of ~8
4. Inflated total income by 3× → consumption/income ratio looked like 30% instead of ~70%
5. Masked demand problems — economy looked fine because of phantom income
6. Fix: Reset ALL household income to 0 at start of each step (Phase 1b)

**Key Insight:** Income is a flow variable (per period), not a stock. It MUST be reset every period for every agent, regardless of employer type. Missing resets create phantom wealth that masks real economic problems.

**Tried:** `for h in households: h.income = 0.0 end` at start of every step
**Resolution:** Implemented in Phase 1b. Revealed real demand problems previously masked by phantom income.

### UI Contributions Not Deducted = Free Tax (BUG 27)
**Discovered:** 2026-02-02 | **Variables:** fund.balance, h.wealth, contribution_rate

**Observation:** UI contributions (2% payroll tax) were added to the unemployment fund but NOT deducted from households. The payroll tax was "free money" appearing from nowhere.

**Causal Chain:**
1. `fund.balance += total_wages_for_ui × contribution_rate` — fund gets money
2. But `h.wealth` not reduced — households don't pay
3. Net effect: money created from nothing every month
4. ~2% of total wages per month = ~0.8% of GDP in phantom money
5. Fix: `h.wealth -= h.wage × fund.contribution_rate` for each employed household

**Key Insight:** Every tax must have two sides: the collector gains, the payer loses. Missing one side creates money. Always audit financial flows for conservation.

**Tried:** Deduct UI contributions from each employed household's wealth
**Resolution:** Implemented. Payroll tax now properly conserves money.

### Inventory × Demand × Hiring Feedback Loop
**Discovered:** 2026-02-02 | **Variables:** inventory, expected_demand, target_employees, sales

**Observation:** Inventory levels, demand expectations, and hiring form a tight feedback loop that can amplify small shocks into large cycles.

**Causal Chain:**
1. Demand falls slightly → sales drop → inventory builds
2. High inventory → production cuts (inventory management) → fewer employees needed
3. Layoffs → less household income → less demand → even lower sales
4. Lower sales → lower expected_demand (EMA) → even more layoffs
5. The multiplier: a 5% demand drop can become 15-20% unemployment through this loop
6. Recovery is the reverse but slower (hiring friction, EMA lag, profitability floor needed)

**Key Insight:** This is the classic inventory accelerator. Three independently reasonable mechanisms (inventory management, demand-based hiring, income-based consumption) interact to create amplified cycles. Any change to one mechanism must consider its effect on this loop.

**Tried:** Multiple dampeners: EMA smoothing (α=0.3), gradual layoffs (5% cap), profitability floor, counter-cyclical hiring caps
**Resolution:** Managed but not eliminated — some cyclicality is realistic and desired.

### Housing × Savings × Demand: The 30% Problem
**Discovered:** 2026-02-02 | **Variables:** housing.current_rent, h.wealth, h.income, operating_costs

**Observation:** Housing absorbs ~30% of income. If that 30% doesn't recirculate, it's a massive demand leak. Three sub-flows must all work: (1) rent collection, (2) operating costs → firms, (3) landlord profits → wealthy households → consumption.

**Causal Chain:**
1. `h.income -= rent` (30% gone from disposable income)
2. `operating_costs = rent × 0.30` → must flow to firms (9% of wages)
3. `landlord_profit = rent × 0.70` → flows to top 30% of households by wealth
4. Wealthy households have lower MPC → less consumption per dollar of landlord income
5. Net effect: housing shifts income from high-MPC workers to low-MPC landlords

**Key Insight:** Housing is the single largest demand reallocation mechanism. It moves money from consumption-prone workers to savings-prone landlords. Getting the recirculation right (operating costs → firms, landlord profits → wealthy → eventual consumption) is critical for demand stability.

**Tried:** Three separate recirculation channels implemented
**Resolution:** All three channels working. Net effect is mild demand drag (realistic — housing IS a savings vehicle).

---

## Parameter Sensitivity

### Separation Rate (0.016)
**Safe range:** 0.012 - 0.020
**Effect:** Each 0.001 change ≈ 1 worker/month ≈ 0.3% change in frictional floor
**Danger:** Below 0.012 → 0% unemployment in booms → wage spiral. Above 0.020 → permanent high unemployment even in good times.

### COLA Rate (0.00145/month = 1.75%/year)
**Safe range:** 0.001 - 0.002/month (1.2% - 2.4%/year)
**Effect:** Directly controls baseline inflation. Each 0.0005 change ≈ 0.6% annual inflation
**Danger:** Below 0.001 → deflation risk. Above 0.002 → inflation above 4%, erodes real wages.

### Price Adjustment Speed (0.10)
**Safe range:** 0.05 - 0.20
**Effect:** Controls how fast prices track costs. Higher = less sticky = more responsive
**Danger:** Below 0.05 → prices lag wages by years, demand destruction. Above 0.20 → unrealistic price volatility.

### Markup Reversion Speed (0.10)
**Safe range:** 0.05 - 0.20
**Effect:** How fast markup returns to target (0.172). Higher = more stable markup.
**Danger:** Below 0.05 → markup ratchet returns. Above 0.20 → markup barely moves from target, loses demand signaling function.

### Init Inventory Months (2.9)
**Safe range:** 2.0 - 3.5
**Effect:** Sets initial demand signal for firms. Too high → over-hiring. Too low → supply shortages.
**Danger:** Below 2.0 → immediate supply crisis. Above 4.0 → 0% unemployment in month 1.

### Government Base Spending (0.20 of potential GDP)
**Safe range:** 0.16 - 0.24
**Effect:** Sets the fiscal footprint. Higher = more counter-cyclical capacity but more debt.
**Danger:** Below 0.16 → insufficient stabilization during recessions. Above 0.24 → persistent deficits even in good times.

### Income Tax Rate (0.24)
**Safe range:** 0.20 - 0.28
**Effect:** Must roughly balance with base_spending for fiscal stability.
**Danger:** Below 0.20 → structural deficit → debt spiral. Above 0.28 → suppresses demand, paradox of thrift.

### Dividend Rate (0.20)
**Safe range:** 0.10 - 0.30
**Effect:** Controls profit distribution. Higher = more household income, less retained earnings.
**Danger:** Below 0.10 → savings glut, too much retained in firms. Above 0.30 → firms lack cash for investment/maintenance.

### Wealth Draw Rate (0.055)
**Safe range:** 0.03 - 0.08
**Effect:** How fast households spend accumulated wealth. Higher = more consumption, less savings.
**Danger:** Below 0.03 → paradox of thrift, demand shortfall. Above 0.08 → households burn through wealth, no safety net.

---

## Failed Approaches

### Fixed Hiring Cap (1.5% of Workforce)
**When:** Early development | **Why it failed:** Recovery from recession was impossible. Net hiring = cap − separations ≈ 0. Economy trapped in high unemployment permanently. Solution: counter-cyclical cap.

### Instant Cost-Based Pricing
**When:** Early development | **Why it failed:** `price = marginal_cost × (1 + markup)` caused deflation spiral as productivity rose. Prices should be sticky and wage-anchored.

### Single Bankruptcy Threshold (Negative Net Worth)
**When:** Early development | **Why it failed:** Recovering firms (negative net worth but now profitable) were immediately killed. Needed nuanced tracking: `months_insolvent` counter that holds for recovering firms and decrements when profitable.

### Central Bank Direct Lending
**When:** Pre-BUG 29 | **Why it failed:** Bypassed credit intermediation, made banking sector irrelevant. All lending must go through CommercialBank for proper money creation tracking.

### High Initial Inventory (4 months)
**When:** Pre-warm-start | **Why it failed:** Created false demand signals → instant 0% unemployment → wage spiral → crash. Reduced to 2.9 months (steady-state calibrated).

### Low Firm Entry Barriers
**When:** Pre-firm-dynamics tuning | **Why it failed:** Economy fragmented from 100 to 200+ tiny firms. More firms don't create more demand — they fragment it. Each new firm steals demand from existing ones.

### Constant COLA Rate (No Labor Market Scaling)
**When:** Pre-BUG 21 | **Why it failed:** Flat 2%/year COLA regardless of unemployment meant wages grew even during deep recessions. COLA must scale: full at equilibrium, reduced in slack markets, enhanced in tight markets.

### Symmetric Potential GDP Tracking
**When:** Early government design | **Why it failed:** When potential GDP tracked actual GDP downward at the same speed it tracked upward, recessions became self-reinforcing through fiscal channel. Potential must be asymmetric: fast up, very slow down.

### UI Fund "Central Bank Backstop"
**When:** Pre-BUG 28 | **Why it failed:** When UI fund depleted, benefits were paid from "thin air" via central bank money creation. Depleted 84% of the time, creating ~0.3% GDP/month in hidden money. Must be explicit government fiscal spending.

### Uniform Wage Offers (No Dispersion)
**When:** Pre-job-search | **Why it failed:** Without wage dispersion, all firms offer the same wage → workers have no incentive to search or switch → no turnover → no wage competition → labor market is dead. Init dispersion of ±15% enables dynamics.

### Hard Debt Ceiling (Binary Cap)
**When:** Early fiscal design | **Why it failed:** A single hard cap (e.g., 150% GDP → spending = revenue only) was pro-cyclical. Hit the ceiling during a recession → forced austerity → deeper recession. Graduated consolidation (mild pressure starting at 60%) is much better.

### Government Hiring Without Limit
**When:** Pre-BUG 15 | **Why it failed:** Government hired during crises but never stopped. Employment ratcheted up permanently: 150 workers × forever = 11% of GDP in perpetual government wages. Must have downsizing mechanism when economy recovers.
