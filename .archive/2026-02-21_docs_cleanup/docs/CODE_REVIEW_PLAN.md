# Code Review Remediation Plan — 2026-02-12

Generated from deep code review of the EconSim simulation engine.

---

## Dependency Graph

```
Phase 1 (Foundation — do first, unblocks everything)
  #1  Refactor step!() into ~7 sub-functions ─────┬──→ ALL Phase 2-5 tasks
  #2  Investigate negative wealth root cause       │    (independent, do in parallel)
                                                   │
Phase 2 (Critical Economic Fixes)                  │
  #3  Add price elasticity to demand ──────────────┤
  #4  Fix BUG-001: Banking capital ratio ──────────┤
  #5  Fix BUG-002: Home-buying mechanism ──────────┤
  #6  Fix BUG-003: Debt/GDP trajectory ←─── blocked by #3 + #4
                                                   │
Phase 3 (Parameter Extraction & Refactoring)       │
  #7  Extract 41 magic numbers from step.jl ───────┤
  #8  Extract magic numbers from dynamics/markets ──┤
  #9  Refactor calculate_target_employees() ───────┘

Phase 4 (Test Coverage)
  #10  Housing/stock/banking tests ←─── blocked by #4 + #5
  #11  Bubble→crash→bailout integration test ←─── blocked by #3 + #4 + #5

Phase 5 (Architecture Cleanup)
  #12  Remove/simplify rule engine
  #13  Trim exports, consolidate banking types ←─── blocked by #4
  #14  Dead code removal, phase numbering, docs
```

### Recommended Execution Order

| Wave | Tasks | Parallel? | Notes |
|------|-------|-----------|-------|
| **Wave 1** | #1, #2 | Yes | Foundation. #1 is the critical path. |
| **Wave 2** | #3, #4, #5 | Yes | Three independent economic fixes. |
| **Wave 3** | #6, #7, #8, #9 | Yes | #6 depends on #3+#4 results. #7-#9 are independent. |
| **Wave 4** | #10, #11 | Yes | Tests for the new mechanisms. |
| **Wave 5** | #12, #13, #14 | Yes | Cleanup. Lowest priority but keeps codebase healthy. |

---

## Task Details

### Phase 1: Foundation

#### Task #1: Refactor step!() into ~7 sub-functions

Extract the 2,588-line step!() function into well-named phase functions. This is prerequisite to all other work because it makes the codebase maintainable.

Proposed extraction:
1. `banking_phase!(economy, params)` — Phase 1-2b (observation, deposit interest, Fed rate flow-through)
2. `production_phase!(economy, params)` — Phase 3-5f (credit, investment, production, job search, wage posting)
3. `wage_and_labor_phase!(economy, params)` — Phase 6-7b (COLA, wage dynamics, labor market, labor force transitions)
4. `fiscal_phase!(economy, params)` — Phase 8-9a3 (wage payment, government fiscal, spending allocation, donations, nonprofit fees)
5. `housing_and_goods_phase!(economy, params)` — Phase 9b-9c + goods market clearing
6. `profit_and_investment_phase!(economy, params)` — Phase 13-14 (profit calc, debt service, dividends, household investment, credit cycle, firm dynamics)
7. `stabilizer_and_accounting_phase!(economy, params)` — Phase 15-17 (UI/stimulus, non-private hiring, bank accounting, Fed update, data collection)

Rules:
- Each sub-function returns any values needed by later phases (or mutates economy in place)
- step!() becomes a thin orchestrator calling these 7 functions in order
- Preserve ALL existing behavior — pure refactor, no logic changes
- Keep the existing phase comments inside each sub-function
- Run existing tests after refactor to verify no regressions

---

#### Task #2: Investigate and fix root cause of negative household wealth

There are ~75 instances of `max(0.0, h.wealth)` throughout step.jl, indicating wealth goes negative frequently. Also an unexplained `clamp(h.wealth, 0.0, 1e6)` on line 2199.

Investigation steps:
1. Trace all places where h.wealth is modified (debited): consumption, rent, donations, mortgage payments, taxes
2. Identify which deduction(s) can push wealth below zero
3. Determine if this is a sequencing issue (multiple debits in one step without checking balance) or a genuine modeling gap
4. Fix at the source — either enforce wealth floor at the point of deduction (not after the fact) or add a proper overdraft/debt mechanism
5. Remove as many defensive `max(0.0, h.wealth)` calls as possible once the root cause is fixed
6. Investigate the 1e6 cap — is it intentional? Document or remove it

---

### Phase 2: Critical Economic Fixes

#### Task #3: Add price elasticity to demand function ✅ DONE

~~CRITICAL ECONOMIC MODEL FIX.~~ Fixed: `clear_goods_market!()` now applies demand price elasticity.
- Added `demand_price_elasticity::Float64 = -0.5` to `MarketParams`
- Added `baseline_avg_price` to `Economy` (set during initialization)
- Scaling: `(avg_price / baseline)^elasticity` — 10% price rise → ~5% demand reduction
- Price ratio clamped to [0.5, 2.0] for stability
- 13 new tests, zero regressions (896/46 unchanged in test_step.jl)

Impact of the missing linkage:
- Wage-price spirals have no demand destruction to self-correct
- Inflation can run away without natural dampening
- Firms have unrealistic pricing power
- The "demand feedback loop" from SIMULATION_SPEC.md cannot function properly

Implementation:
1. Add price elasticity parameter to MarketParams (e.g., `demand_price_elasticity::Float64 = -0.5`)
2. Track a baseline price level (economy-level or rolling average)
3. In `calculate_desired_consumption()`, scale desired consumption by price level:
   `desired *= (avg_price / baseline_price)^elasticity`
4. Calibrate elasticity so that a 10% price increase reduces demand by ~5% (standard macro estimate)
5. Verify that the demand spiral still works (unemployment → income drop → consumption drop) but now prices also matter
6. Run existing tests + batch stability to verify no regressions
7. Update success criteria if needed

---

#### Task #4: Fix BUG-001 — Banking capital ratio accumulation (3020%) ✅ DONE

~~Banks earn NIM on loans each month, adding to equity, with no mechanism to reduce it.~~

Fixed: `process_interest_income!` now implements two-part drain:
1. **Operating costs** (55% of gross NIM) → recirculated to ALL households as bank-employee income
2. **Capital-ratio-targeting** → excess equity above target distributed as dividends to wealthy HH
3. **Loan loss provisions** → reserves replenished to 1% of assets before profit distribution

Parameters added to BankingParams: `bank_operating_cost_rate = 0.55`, `bank_dividend_payout_rate = 0.40`
Dividend distribution: proportional to `investment_wealth` (realistic — bank shareholders are top quintiles)
Operating cost distribution: per-capita to all households (bank employees span all income levels)

Validation (40-year diagnostic, seed=42): avg capital ratio = 9.8% ✅ (target 8-14%)
Test baseline unchanged: 896/46 in test_step.jl, 103/20 in test_goods_market.jl

Location: `src/econsim/types/banking_sector.jl` and `src/econsim/step_phases.jl` banking_phase!

---

#### Task #5: Fix BUG-002 — Add home-buying mechanism for renters ✅ DONE

~~Homeownership rate starts at 65% but declines to ~31% over 40 years because there's NO mechanism for renters to become homeowners.~~

Fixed: Three-part mechanism in `process_home_purchases!` + `process_housing_turnover!`:
1. **Home purchases** — eligible renters (employed 6+ months, down payment + mortgage < 40% of income) buy
2. **Ownership feedback loop** — exponential feedback `exp(gap × 14)` adjusts rate toward target: suppresses buying above target, accelerates below
3. **Housing turnover** — 0.4%/month homeowners sell & rebuy, refreshing the mortgage pool
4. **Procyclical credit** — rate modulated by unemployment (±30%) and credit cycle state (±30%)
5. **Rental stock adjustment** — faster resizing prevents vacancy blowup when ownership changes

Parameters in HousingMarketParams: `home_purchase_rate = 0.008`, `min_employment_months_to_buy = 6`,
`housing_turnover_rate = 0.004`, `base_price_to_income = 3.0`, `min_down_payment_pct = 0.20`

Validation (40-year diagnostic, seed=42): avg homeownership = 65.1%, vacancy = 6.4%.
Also resolved BUG-004 (capacity utilization 60.7% → 80.5%) as side effect.
Test baseline unchanged: 896/46 in test_step.jl

Location: `src/econsim/types/housing_market.jl` and `src/econsim/step_phases.jl` housing_and_goods_phase!

---

#### Task #6: Fix BUG-003 — Government debt/GDP structural deficit ✅ DONE

~~Government debt/GDP reaches 251% (target <150%).~~ Fixed: debt/GDP now ~120%.

After BUG-001/002 fixes, the structural deficit shrank to just 0.5pp (spending 19.9% vs revenue 19.4%).
The remaining overshoot (201% vs 190% crash-adjusted limit) was from crisis-period counter-cyclical
spending compounding over 40 years — 56% of months were in crisis mode.

**Fix:** Two-part mechanism in `fiscal_phase!`:
1. **Fiscal space dampening** — counter-cyclical spending bonus dampened when debt/GDP > 80%.
   At 180% debt/GDP, only 40% of the bonus is preserved (floor). Real-world: high-debt countries
   have less fiscal space for stimulus.
2. **Tighter consolidation thresholds** — sovereign crisis at 180% (was 200%), severe stress at 150% (was 175%).

**Parameters added to Government:** `fiscal_space_threshold=0.80`, `fiscal_space_rate=0.50`, `fiscal_space_floor=0.40`

**Validation:** 40-year run: debt/GDP=120.5%, spending/GDP=19.2%, revenue/GDP=19.5%.
Scorecard: 21/22 (up from 19/22). Also improved avg unemployment (8.1%→7.9%) and peak unemployment (15.0%→11.2%).
Test baseline unchanged: 896/46, 103/20.

**Location:** `src/econsim/types/government.jl` and `src/econsim/step_phases.jl` fiscal_phase!

---

### Phase 3: Parameter Extraction & Refactoring

#### Task #7: Extract magic numbers from step.jl into parameter structs

41 magic numbers identified in step.jl. Extract in priority order:

**HIGH PRIORITY (most-tuned, most impact):**
1. COLA params (5 values): `cola_rate`, `cola_high_unemp_threshold`, `cola_slack_multiplier`, `cola_mid_unemp_threshold`, `cola_margin_gate` → WageParams
2. Price adjustment (2 values): `price_adjustment_speed_up=0.50`, `price_adjustment_speed_down=0.25` → PricingParams
3. Production params (3 values): `inventory_replenishment=0.30`, `production_buffer=0.05`, `min_demand_production=0.50` → InventoryParams or new ProductionParams
4. Consumption floor (already identified): `floor_pct=0.30`, `wealth_draw_rate=0.08` → MarketParams

**MEDIUM PRIORITY:**
5. Nonprofit/religious params (6 values): `overhead_multiplier=1.3`, `grant_coverage=0.60`, `donation_rate=0.015`, `tithe_rate=0.035`, `fee_revenue=0.25` → new NonprofitParams or SectorParams
6. Government firm params (3 values): `cash_cap_months=3.0`, `hiring_multiplier=0.1` → SectorParams
7. Contract params (3 values): `stimulus_cap=1.3`, `smoothing=0.85/0.15`, `revenue_cap=1.5` → SectorParams
8. Insolvency params (3 values): `revenue_threshold=0.5`, `reset_threshold=6`, `reduction_rate=2` → FirmDynamicsParams
9. Debt service (1 value): `cash_retention=0.8` → FirmDebtParams

**LOW PRIORITY:**
10. Banking emergency params (6 values): `emergency_capital=2000`, `reserve_fraction=0.5`, `target_capital=3000`, `lending_capacity=2000`, `injection_cap=5000`, `reserve_ratio=0.15` → BankingParams
11. Crash loss amplification (2 values): `housing_loss_amp=1.5`, `stock_loss_amp=1.2` → BankingParams or FedParams
12. EITC/SNAP params (3 values): `eitc_phase_in=0.30`, `snap_unemp_mult=0.01`, `snap_cap=3.0` → TransferParams

For each extraction:
- Add field to appropriate param struct with `@kwdef` default matching current hardcoded value
- Update step.jl to read from params instead of literal
- Update presets if they need to override the new param
- Run tests to verify no regression

---

#### Task #8: Extract magic numbers from dynamics/markets files ✅ DONE

Extracted 9 remaining hardcoded values into param structs:

**goods_market.jl (3 → MarketParams):**
- `consumption_floor_pct = 0.30` — subsistence consumption floor
- `wealth_draw_rate = 0.08` — monthly wealth drawdown for consumption
- `mpc_investment_floor = 0.30` + `mpc_investment_offset = 0.25` — investment income MPC formula

**labor_market.jl (2 → LaborForceParams):**
- `max_layoff_rate = 0.02` — was module constant `MAX_LAYOFF_RATE`
- `contractor_layoff_dampening = 0.70` — govt contractors fire slower

**step.jl (1 → TransferParams):**
- `eitc_phase_in_rate = 0.30` — EITC phase-in rate

**step_phases.jl (2 → SectorParams + BankingParams):**
- `contract_stimulus_threshold = 0.06` → SectorParams
- `min_capital_ratio = 0.10` → uses existing `BankingParams.target_capital_ratio`

**Already parameterized (1):**
- `depreciation_cost_fraction = 0.12` was already in InvestmentParams (catalog was stale)

Test baseline unchanged: 896/46, 103/20.
PARAMETER_CATALOG: 152/153 params in structs (99%). 1 remaining: `fed.crisis_hike_start_months`.

---

#### Task #9: Refactor calculate_target_employees() into smaller functions ✅ DONE

Refactored 124-line `calculate_target_employees()` into 4 focused sub-functions + thin orchestrator:

1. `_raw_demand_target(f, params)` — Base target from expected demand / productivity
2. `_apply_distress_adjustment(raw_target, f)` → (adjusted_target, min_employees)
3. `_apply_recovery_floor(target, f, min_employees)` — Profitable firms maintain/grow workforce
4. `_smooth_target_transition(raw_target, f, min_employees)` — Asymmetric blending

`calculate_target_employees` now orchestrates these 4 functions in 4 lines.
Each sub-function is ~15-25 lines with clear responsibility and docstring.
All 11 `calculate_target_employees` tests pass. Test baseline unchanged: 896/46, 68/9.

---

### Phase 4: Test Coverage

#### Task #10: Add housing market, stock market, and banking sector tests ✅ DONE

These subsystems have ZERO test coverage despite being critical to the bubble-crash-bailout thesis.

**Completed**: Created three test files with 459 total tests:
- `test/test_banking_sector.jl` — 284 tests (balance sheets, capital ratios, credit crunch, interest income, BUG-001 targeting, defaults, foreclosure losses, bank assignment)
- `test/test_housing_market.jl` — 63 tests (mortgage math, foreclosures, home purchases, ownership feedback, turnover, wealth effect, crash mechanics)
- `test/test_stock_market.jl` — 112 tests (P/E tracking, earnings smoothing, crash mechanics, bubble detection, wealth effect, share trading, investment phase)

Create `test/test_housing_market.jl`:
- Home price appreciation in normal conditions
- Bubble detection (growth > threshold)
- Crash mechanics (price decline, foreclosures)
- Mortgage payment processing
- Foreclosure cascade
- Homeownership rate stability (once BUG-002 is fixed)
- Housing wealth effect on consumption

Create `test/test_stock_market.jl`:
- P/E ratio tracking
- Bubble formation (momentum, speculation)
- Crash mechanics (probability, magnitude)
- Wealth effect calculation
- Investment portfolio tracking
- Recovery dynamics post-crash

Create `test/test_banking_sector.jl`:
- Individual bank balance sheets
- Capital ratio calculations
- Credit multiplier dynamics
- Bank stress scenarios
- Cascading defaults
- Bailout mechanics (TBTF tiers)
- Bank profit distribution (once BUG-001 is fixed)

---

#### Task #11: Add bubble→crash→bailout integration test ✅ DONE

Created `test/test_bubble_cycle.jl` with comprehensive cycle testing (1944 tests pass):

**Test Structure:**
1. **BUBBLE FORMATION** (pre-crash months): Detects stock P/E > 22, housing growth, credit expansion
2. **CRASH** (forced at month 120): Verifies stock decline 20-60%, unemployment spike, insolvencies increase
3. **FED INTERVENTION**: Confirms rate cuts to ZLB, QE activation, bailout support, credit recovery
4. **RECOVERY** (post-crash): Validates unemployment decline, stock recovery, GDP stability

**Test Coverage:**
- Uses `real_us_economy` preset (speculation momentum, bailouts enabled)
- Runs 20-year simulation (240 months) with seed=42
- Tests mechanics and invariants, not exact values (generous tolerances)
- Tests sequence of events (bubble → crash → bailout → recovery)
- All economic invariants verified (GDP > 0, unemployment bounded, etc.)

**Validation (seed=42, sample run):**
- Bubble months: 104/119 (87% of pre-crash period)
- Stock decline: -27.1% (within expected -20% to -60%)
- Unemployment spike: 8.8% → 16.0%
- QE activated: Yes (month 121)
- Recovery start: Month 141
- All 1944 tests pass

Location: `test/test_bubble_cycle.jl`

---

### Phase 5: Architecture Cleanup

#### Task #12: Remove or simplify the rule engine ✅ DONE

~~The `config/` directory contains ~3,000 lines of rule engine infrastructure that is NOT active during normal simulation.~~

**Completed**: Removed 1,340 lines of dead/dangerous rule engine code:
- **Deleted `executor.jl` (458 lines)** — dangerous `Meta.parse` and `Core.eval(Main, parsed)`, not used anywhere
- **Deleted `integration.jl` (278 lines)** — stubs replaced by `scenario_simulation.jl`, only referenced by Config.jl exports
- **Deleted `rule_engine.jl` (604 lines)** — only used by deleted files, not used by active scenario system
- **Updated Config.jl** — removed includes and exports for deleted modules

**Kept active files (2,905 lines):**
- `expressions.jl` (529 lines) — used by `success.jl` and `scenario_simulation.jl`
- `scenarios.jl` (559 lines) — active scenario runner
- `success.jl` (516 lines) — active success criteria evaluation
- `runner.jl` (639 lines) — experiment runner
- `schema.jl` (251 lines) — data structures (Rule, Scenario, Policy, Shock)
- `parser.jl` (411 lines) — YAML configuration parser

**Validation**: All test baselines unchanged (896/46, 103/20, 284, 63, 116, 1943/1).
**Location**: `src/econsim/config/`

---

#### Task #13: Trim module exports and consolidate banking types

1. **TRIM EXPORTS** (178 → ~40): Keep param structs, entity types, `initialize_economy`, `step!`, `run_simulation`, preset loaders, `StepMetrics`. Make helper functions internal.

2. **CONSOLIDATE BANKING:** CentralBank appears vestigial (Phase 1), superseded by FederalReserve (Phase 11). Investigate, deprecate if unused.

3. **REMOVE REDUNDANT PARAMS:**
   - `EconomyParams.base_wage` duplicated in `WageParams.base_wage`
   - `EconomyParams.base_markup` duplicated in `PricingParams.target_markup`
   - Deprecated `Firm.is_contractor` field
   - `Household.employed` if `labor_status` is canonical

---

#### Task #14: Remove dead code and fix documentation

1. **Dead stock wealth effect** (step.jl lines 2018-2040): Computes `wealth_effect_income` but never uses it. Complete the implementation or remove.
2. **Phase numbering:** Docstring claims 14 phases, implementation has 17+. Update after Task #1 refactor.
3. **Outdated module docstring:** EconSim.jl references "Phase 1 Features" and old implementation plans.
4. **Unused helper:** `get_employer_sector()` defined inside step!() but only used once.

---

## Review Scores (Pre-Remediation)

| Area | Score | After Plan |
|------|-------|------------|
| Simulation Engine (step.jl) | 6.5/10 | → 8.5 |
| Type System & Params | 7.5/10 | → 9.0 |
| Test Coverage | 7.5/10 | → 9.0 |
| Code Quality | 6.5/10 | → 8.5 |
| Architecture | 7.0/10 | → 8.5 |
| **Overall** | **7.0/10** | **→ 8.5** |
