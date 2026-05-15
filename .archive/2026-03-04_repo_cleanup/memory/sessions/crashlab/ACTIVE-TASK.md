# ACTIVE-TASK: Phase 2 UBI Scenario Implementation

**Status:** 🟡 In Progress (core working, needs full-scale run + tuning)  
**Started:** 2026-02-17  
**Last Updated:** 2026-02-17 18:43 UTC  
**Session:** crashlab  
**Priority:** HIGH — Zack wants UBI scenario running well today

---

## Context

Building Phase 2 UBI scenario for CrashLab economic simulator (Julia). One of three Phase 2 scenarios (UBI, Public Ownership, No UBI) demonstrating AI disruption outcomes under different policy responses.

**Key design doc:** `docs/phase2-ubi-scenario.md` — full scenario design, 13 dynamic realism criteria, 4 UBI-specific criteria, 5 implementation gap analyses

**Scenario timeline:**
- Steps 1-480 (years 1-40): Phase 1 warm-up, normal "real US economy"
- Steps 481-540 (years 41-45): AI disruption + normal govt response only (bailouts, stimulus, Fed)
- Steps 541-720 (years 46-60): UBI activated (after 5 years, like a new president implementing it)

**UBI design:**
- Payment = 80% of lowest working-class full-time monthly salary
- Recalculated every 12 months to track inflation
- Working-class = firms with >40% blue-collar occupation mix (support_svc + construction + prod_trans)
- Uses 10th percentile wage (robust vs absolute minimum)
- Default funding: deficit spending. Also supports :monetization and :tax_increase modes
- UBI stacks on top of all existing programs (UI, stimulus, etc.)

---

## ✅ COMPLETED TASKS

### Task 0: Design Doc
- `docs/phase2-ubi-scenario.md` — complete with philosophy (dynamics not outcomes), 13+4 criteria

### Task 1: Government Debt Interest Payments
- **Files:** `src/econsim/types/government.jl`, `src/econsim/step_phases.jl`
- Added ~20 new fields to Government struct: `borrowing_rate`, `debt_interest_paid`, risk premium thresholds, confidence crisis fields
- `borrowing_rate = Fed funds rate + risk premium`
- Risk premium nonlinear: +0.5% base, accelerates at 60%/100%/150% debt/GDP thresholds
- Monthly interest = `debt × rate / 12`, added as mandatory spending in fiscal phase
- Confidence crisis: stochastic rate spikes when debt/GDP > 200% (Phase 2 only)
- Max borrowing rate capped at 30% (Greece peaked ~30%)

### Task 2: UBI Payment Mechanism
- **Files:** `src/econsim/types/government.jl`, `src/econsim/step_phases.jl`
- Added UBI fields: `ubi_enabled`, `ubi_start_step`, `ubi_pct_of_lowest_wage`, `ubi_amount`, `ubi_total_cost`, `ubi_cumulative_cost`, etc.
- Inserted UBI payment code in fiscal phase after transfer programs, before consumption
- Calculates UBI from 10th percentile working-class wage × 0.80
- Pays to ALL households (wealth + income)

### Task 3: UBI Funding Modes (all 3 implemented)
- `:deficit` — UBI cost adds to govt spending → deficit → debt (default)
- `:monetization` — central bank creates money, tracks `ubi_monetized_amount` and `ubi_cumulative_monetized`
- `:tax_increase` — auto-raises income_tax_rate to cover gap (gradual 5%/mo, capped 70%)

### Task 4: Borrowing Cost Spiral / Crowding Out
- **File:** `src/econsim/step_phases.jl` (~line 207)
- When govt borrowing rate exceeds Fed rate + 2%, 30% of excess spills over to corporate rates
- Only active in phase2_mode

### Task 5: Monetization → Inflation Channel
- **File:** `src/econsim/step_phases.jl` (~line 560, in wage_and_labor_phase)
- Monetized amount boosts COLA rate: `cola_rate += (monetized*12/GDP) * factor / 12`
- `monetization_inflation_factor = 0.7` (configurable)
- Creates wage → price → UBI recalculation spiral potential

### Task 6: Scenario Runner Script ✅
- **File:** `scripts/scenarios/phase2_ubi.jl` — NEW, complete, working
- Runs full 60-year (720-step) simulation
- Configurable via env vars: UBI_PCT, UBI_FUNDING, SEED, N_HOUSEHOLDS, N_FIRMS, VERBOSE
- Annual output table: GDP, unemployment, inflation, debt/GDP, borrowing rate, UBI amount
- Summary comparison: pre-AI (Y40), pre-UBI (Y45), final (Y60)
- Phase 2 dynamics summary: peak unemployment, min GDP, peak debt, peak inflation

### Task 7: Suspend Phase 1 Hard Constraints
- `phase2_mode` flag on Government struct
- When true: debt hard cap (300% restructuring) disabled, sovereign crisis spending cap disabled
- Fiscal consolidation austerity still applies (realistic)

### Bug Fixes
- `ai_disruption.jl` line 413: `count(f -> !f.is_active for f in ...)` → `count(f -> !f.is_active, ...)`
- `step_phases.jl` line 1420: `housing_market` → `economy.housing_market` (used before defined)

### Metrics Added
- **File:** `src/econsim/metrics.jl`
- New StepMetrics fields: `govt_borrowing_rate`, `govt_debt_interest`, `ubi_amount_per_household`, `ubi_total_cost`, `ubi_cumulative_cost`, `ubi_monetized_amount`

---

## 🟡 REMAINING WORK (in priority order)

### 1. Run at Full Scale (1000 HH / 100 firms)
- Small scale (200 HH) produces noisy Phase 1 and early debt spiral
- Command: `export PATH="/home/zack/.juliaup/bin:$PATH" && cd /home/zack/repos/beforeit-sim && N_HOUSEHOLDS=1000 N_FIRMS=100 julia --project scripts/scenarios/phase2_ubi.jl`
- Will take longer but produce meaningful dynamics

### 2. Tune Debt Interest for Phase 1 Compatibility
- Debt interest is new and wasn't in Phase 1 calibration
- At 200 HH, debt/GDP reaches 270% by year 40 (should be ~120%)
- Options: (a) only apply debt interest in Phase 2 mode, (b) tune risk premium thresholds, (c) adjust Phase 1 govt spending to account for interest costs
- **Ask Zack** if needed

### 3. Test Monetization Funding Mode
- `UBI_FUNDING=monetization julia --project scripts/scenarios/phase2_ubi.jl`
- Should see inflation spike from money printing → wage spiral

### 4. Test Tax Increase Funding Mode
- `UBI_FUNDING=tax_increase julia --project scripts/scenarios/phase2_ubi.jl`

### 5. Tomorrow: Public Ownership scenario, No UBI scenario

---

## First Run Results (200 HH, seed=42, deficit funding)
```
Year 40 [P1 ] | GDP: 44306 | Unemp:  9.2% | Debt/GDP: 269.5% | Rate: 19.00%
Year 41 [P2a] | GDP: 58720 | Unemp: 14.7% | Debt/GDP: 250.5% | Rate: 25.78%  ← AI starts
Year 45 [P2a] | GDP: 70701 | Unemp:  8.6% | Debt/GDP: 379.9% | Rate: 30.00%
Year 46 [P2b] | GDP: 69693 | Unemp: 10.2% | Debt/GDP: 427.6% | UBI: $18      ← UBI starts
Year 60 [P2b] | GDP: 88357 | Unemp:  7.4% | Debt/GDP: 738.1% | UBI: $27

Peak Phase 2 unemployment: 24.0%
Interest ($16k/mo) >> Revenue ($1.7k/mo) — debt spiral clearly working
```

---

## Resume Instructions

1. Read this file for full context
2. `export PATH="/home/zack/.juliaup/bin:$PATH"` before any Julia commands
3. Quick compile check: `cd /home/zack/repos/beforeit-sim && julia --project -e 'include("src/econsim/EconSim.jl"); using .EconSim; println("OK")'`
4. **First priority:** Run full-scale test (1000 HH) — see command in "Remaining Work" section
5. **If Phase 1 debt is too high at full scale:** Consider making debt interest Phase-2-only by gating on `phase2_mode` in the debt interest section of `step_phases.jl` (~search for "DEBT INTEREST PAYMENTS")
6. **Then:** Test monetization and tax_increase funding modes
7. All key code locations:
   - Government struct: `src/econsim/types/government.jl`
   - Debt interest calc: `src/econsim/step_phases.jl` search "DEBT INTEREST PAYMENTS"
   - UBI payment: `src/econsim/step_phases.jl` search "Phase 9 (UBI)"
   - Monetization→COLA: `src/econsim/step_phases.jl` search "Monetization inflation boost"
   - Crowding out: `src/econsim/step_phases.jl` search "CROWDING OUT"
   - Phase 2 guards: search `phase2_mode` in step_phases.jl (3 locations)
   - Scenario runner: `scripts/scenarios/phase2_ubi.jl`
   - Design doc: `docs/phase2-ubi-scenario.md`
