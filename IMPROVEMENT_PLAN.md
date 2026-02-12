# CrashLab Codebase Improvement Plan

**Created:** 2026-02-11
**Source:** 5-agent parallel codebase analysis
**Purpose:** Clean up technical debt and prepare architecture for AI displacement scenarios

---

## Agent Report Locations

These are the raw analysis outputs from the 5 sub-agents. They're in `/private/tmp/` so may not persist across reboots — all key findings are captured in this document.

| Agent | Focus | Report Path |
|-------|-------|-------------|
| Agent 1 | Core Simulation Engine | `/private/tmp/claude-501/-Users-zvxy-repos-exzackley-beforeit-sim/tasks/a6815de.output` |
| Agent 2 | Economic Model Completeness | `/private/tmp/claude-501/-Users-zvxy-repos-exzackley-beforeit-sim/tasks/a77ba00.output` |
| Agent 3 | Tests & Developer Experience | `/private/tmp/claude-501/-Users-zvxy-repos-exzackley-beforeit-sim/tasks/a967e0f.output` |
| Agent 4 | Code Quality & Architecture | `/private/tmp/claude-501/-Users-zvxy-repos-exzackley-beforeit-sim/tasks/a721a60.output` |
| Agent 5 | Configuration & Abstraction Layer | `/private/tmp/claude-501/-Users-zvxy-repos-exzackley-beforeit-sim/tasks/a13571e.output` |

---

## Current State Summary

The simulation engine is **fundamentally sound**: 14/15 success criteria pass across 5 random seeds, 40-year stress test passes, phase ordering in step.jl is correct. The intensive calibration work (35 bug fixes) was well-executed and well-documented.

**Two categories of debt block the next phase of development:**
1. **Technical debt** from rapid calibration (stale tests, magic numbers, duplicated code)
2. **Architecture gaps** for the mission scenarios (no sectors, no real public ownership, UBI can't demonstrate failure)

### Key Numbers
- ~110 total simulation parameters, 76 in structs (69%), 14 exposed via API (13%), 0 overridable via YAML
- ~34 hardcoded magic numbers in step.jl that should be in parameter structs
- ~300 lines of duplicated scenario logic between two files
- step.jl: 1,364 lines, 27 actual phases (documented as 14)
- 8 defensive clamps that may hide bugs
- Test suite predates 35 bug fixes — passes but tests obsolete behavior

---

## Phase A: Clean Foundation

**Goal:** Make the codebase config-driven, test-accurate, and free of duplication before adding new features.
**Estimated effort:** 1-2 weeks

### Task A1: Extract magic numbers into parameter structs
**Priority:** Critical
**Effort:** 2-3 days
**Files:** `src/econsim/step.jl`, `src/econsim/types/economy.jl`, `src/econsim/markets/labor_market.jl`, `src/econsim/initialize.jl`

Create 3-4 new `@kwdef` parameter structs for the ~34 hardcoded values in step.jl:

**New struct: `FiscalPolicyParams`** (or `COLAParams` + `FiscalRuleParams`)
- COLA target annual rate (currently `0.00145` monthly at step.jl:389)
- COLA unemployment thresholds (0.04, 0.07, 0.10 at step.jl:393-403)
- COLA scaling multipliers (0.30, 1.5 at step.jl:397,403)
- Government wage rate multiplier (0.80 at step.jl:479)
- Spending multiplier cap/floor (2.5, 0.70 at step.jl:571,582)
- Max spending cap as fraction of monthly GDP (0.50 at step.jl:587)
- Debt consolidation thresholds (0.60, 1.0, 2.5, 3.0 at step.jl:605-622)
- Consolidation rates (0.05, 0.10 at step.jl:608,613)
- Potential GDP adjustment speeds (0.10 up, 0.01 down at step.jl:549,553)
- Boom surplus multiplier (5.0)

**New struct: `ProductionParams`**
- Inventory replenishment speed (0.30 at step.jl:270)
- Production buffer (0.05 at step.jl:274)
- Minimum production rate (0.50 at step.jl:277)
- Price adjustment speed (0.10 at step.jl:309)

**New struct: `LaborMarketParams`** (consolidate module constants)
- EMA alpha (0.3, currently `const` in labor_market.jl:17)
- Max workforce change rate (0.10 at labor_market.jl:23)
- Max layoff rate (0.05 at labor_market.jl:29)
- Counter-cyclical hiring caps (0.020, 0.015 at labor_market.jl:429-432)

**Also:** Move hardcoded init values in initialize.jl (base MPC formula coefficients, deposit fraction, capital buffer, warm-start utilization) into EconomyParams or a new InitParams.

**Validation:** Run simulation with default param values, confirm identical output to current hardcoded behavior. All existing tests must still pass.

### Task A2: Consolidate scenario system duplication
**Priority:** Critical
**Effort:** 1 day
**Files:** `src/econsim/scenario_simulation.jl` (521 lines), `src/econsim/config/scenarios.jl` (623 lines)

These two files implement nearly identical shock/policy application logic (~300 lines overlap). The functions:
- `apply_productivity_shock_to_economy!()` vs `apply_productivity_shock!()`
- `apply_ubi_to_economy!()` vs `apply_ubi!()`
- `apply_job_guarantee_to_economy!()` vs `apply_job_guarantee!()`

**Action:** Make `scenario_simulation.jl` a thin wrapper (~50-100 lines) that delegates to `config/scenarios.jl` for all shock/policy logic. Keep `run_scenario_simulation()` and `run_scenario_experiment()` as the public API but remove all duplicated implementation.

**Validation:** Run scenario tests, confirm identical behavior.

### Task A3: Wire all parameter structs through API
**Priority:** High
**Effort:** 1 day
**Files:** `src/econsim_server.jl`, `src/econsim/step.jl` (signature), `src/econsim/EconSim.jl` (run_simulation signature)

Currently 14 of ~110 params are API-exposed. After A1, all params will be in structs. Wire them through:
1. Accept all param structs as optional JSON objects in `/api/simulate`
2. Parse JSON dicts into Julia structs with defaults
3. Pass through `run_simulation()` → `step!()`

**Also fix:** Dashboard API client (`dashboard/src/lib/econsim-api.ts`) currently sends 3 of 14 init params. Wire up all params including the new structs.

### Task A4: Update stale test expectations
**Priority:** Critical
**Effort:** 4-8 hours
**Files:** `test/test_simulation.jl`, `test/test_goods_market.jl`, `test/test_credit.jl`, `test/validation/test_batch_stability.jl`

Key staleness:
- `test_simulation.jl:305-307` asserts GDP = Consumption (obsolete — GDP now includes investment, govt spending, housing maintenance)
- `test_simulation.jl:86-87` uses `initial_firm_cash = 2000.0` (current calibrated value is 500.0)
- `test_credit.jl:59-65` hardcoded loan calculations don't reflect investment/working-capital split
- `test_batch_stability.jl` comments reference "56% unemployment equilibrium" (actual: 2-6%)
- Mock data in `test_success.jl` has 6 fields; real `StepMetrics` has 57+

**Action:** Re-run all tests with current defaults, update hardcoded expectations, update comments to reflect current calibrated behavior.

### Task A5: Add regression tests for bug fixes 15-35
**Priority:** Critical
**Effort:** 8-12 hours
**Files:** Create `test/test_recent_fixes.jl`, `test/test_accounting.jl`

No tests exist for the 35 bug fixes that transformed the model. Key tests needed:
- **Circular flow accounting:** money in = money out each period
- **Government worker consumption timing** (Bug 31/33)
- **Deposit synchronization** (Bug 30)
- **Investment loan lifecycle** (separate from working capital)
- **Bank balance sheet consistency** (assets = liabilities + equity)
- **Household budget constraint** (consumption <= income + wealth draw)
- **Rent burden dynamics** (rent/wage ratio)

**Also:** Extract key accounting checks from `diagnose_session10.jl` (615 lines) and `diagnose_session11.jl` (724 lines) into proper test assertions.

### Task A6: Update step.jl phase documentation
**Priority:** Moderate
**Effort:** 1-2 hours
**File:** `src/econsim/step.jl:26-41`

Header lists 14 phases. Actual implementation has 27 phases (grew organically through bug fixes adding sub-phases: 1b, 5e, 5f, 6b, 8b, 9b, 13b, 15b, 16b, 16c). Update the header to list all 27 phases with one-line descriptions.

### Task A7: Create test runner and setup script
**Priority:** Moderate
**Effort:** 1 hour
**Files:** Create `test/runtests.jl`, `scripts/setup.sh`, `scripts/dev.sh`

Currently each test file must be run individually. Create:
- `test/runtests.jl` — runs all test files via `@testset`
- `scripts/setup.sh` — installs Julia deps + dashboard deps
- `scripts/dev.sh` — starts both API server + dashboard

---

## Phase B: Mission Architecture

**Goal:** Add the structural features needed to model AI displacement and compare three policy scenarios.
**Estimated effort:** 3-5 weeks
**Depends on:** Phase A completion (clean foundation)

### Task B1: Add sectoral heterogeneity
**Priority:** Critical (biggest gap for mission)
**Effort:** 2-3 weeks
**Files:** `src/econsim/types/firm.jl`, `src/econsim/types/household.jl`, `src/econsim/types/economy.jl`, `src/econsim/markets/labor_market.jl`, `src/econsim/initialize.jl`, `src/econsim/step.jl`

Currently all 100 firms are identical and all 1000 workers are interchangeable. Cannot model "AI replaces knowledge workers while service jobs survive."

**New types:**
```julia
@kwdef struct FirmType
    name::Symbol                    # :knowledge, :physical, :hybrid, :ai_native
    ai_susceptibility::Float64      # 0.0-1.0, fraction of jobs automatable
    capital_intensity::Float64      # Output per unit capital
    productivity_growth::Float64    # Sector-specific TFP growth
    labor_share::Float64            # Sector labor share of revenue
end
```

**Modifications:**
- Add `sector::Symbol` and `firm_type::FirmType` to Firm struct
- Add `sector_skills::Vector{Symbol}` to Household (already exists as placeholder, always `[:general]`)
- Modify labor market to match workers to sector-appropriate firms
- Initialize firms with sector distribution (e.g., 30% knowledge, 40% physical, 20% hybrid, 10% ai_native)
- Modify productivity shock to apply by sector (knowledge workers hit first/hardest)

**From SIMULATION_SPEC.md:**
| Sector | AI Impact | Labor Need Post-AI |
|--------|-----------|-------------------|
| Knowledge work | Full replacement | ~0% |
| Physical services | Low replacement | ~80-100% |
| Hybrid | Partial replacement | ~20-50% |
| New AI-native | Born automated | ~0-5% |

**Validation:** Baseline should still be stable with sectors (sectors are just labels until AI shock applied). Run 20-year baseline with sectors, confirm all success criteria still pass.

### Task B2: Implement endogenous AI adoption
**Priority:** Critical
**Effort:** 1-2 weeks
**Files:** `src/econsim/dynamics/investment.jl`, `src/econsim/config/scenarios.jl`, `src/econsim/step.jl`

Currently AI is an exogenous shock — firms are randomly assigned to be "affected." Need endogenous adoption where firms choose when to adopt based on:
- Profitability threshold (is AI investment NPV-positive?)
- Competitor pressure (if competitors adopt, margins shrink, forcing adoption)
- AI capital cost (investment required, not free productivity)
- Learning curve (gradual productivity gain, not instant)
- Worker displacement timing (gradual layoffs as AI scales up within firm)

**Key parameters (new struct):**
```julia
@kwdef struct AIAdoptionParams
    base_cost_per_worker::Float64 = 5000.0    # Capital cost to automate one worker-equivalent
    profitability_threshold::Float64 = 0.15    # Min ROI to trigger adoption
    competitor_pressure_weight::Float64 = 0.3  # How much competitor adoption influences decision
    learning_curve_months::Int = 12            # Months to reach full productivity after adoption
    displacement_rate::Float64 = 0.10          # Monthly rate of worker reduction post-adoption
end
```

### Task B3: Implement real public ownership scenario
**Priority:** Critical
**Effort:** 2-3 weeks
**Files:** `src/econsim/types/firm.jl`, `src/econsim/config/scenarios.jl`, `src/econsim/step.jl`

Current "public ownership" is just a 50% profit tax — not actual public ownership. Need:
- **Ownership tracking:** `owner::Symbol` field on Firm (`:private` or `:public`)
- **Different objective function** for public firms:
  - Run at cost (zero markup) instead of maximizing profit
  - No dividends to shareholders
  - Wages match or exceed private sector
- **Work hour reduction:** Public firms reduce hours per worker instead of firing workers
  - Need new field: `hours_per_worker::Float64` (default 1.0 = full time)
  - Output = employees * productivity * hours_per_worker
  - When AI increases productivity, reduce hours instead of headcount
- **Nationalization trigger:** Government takes ownership when firm reaches profit threshold AND AI adoption
- **Quality of life metrics:** Track leisure time, work-life balance indicators

**This is the most architecturally complex scenario** — it changes the firm objective function, which currently assumes all firms maximize profit.

### Task B4: UBI failure demonstration metrics
**Priority:** High
**Effort:** 1-2 weeks
**Files:** `src/econsim/metrics.jl`, `src/econsim/config/scenarios.jl`, `src/econsim/step.jl`

Current UBI implementation can transfer money but can't demonstrate WHY it fails. Need:
- **Tax revenue decomposition:** Track payroll tax, corporate tax, income tax separately
- **Tax base erosion tracking:** Show payroll tax falling as workers are displaced
- **Profit margin tracking:** Show corporate profits falling as competition intensifies (or NOT falling if markup is mean-reverting — which is a bug for this scenario)
- **UBI funding gap:** Required UBI cost vs available tax revenue
- **Required tax rate indicator:** What corporate tax rate would be needed to fund UBI (may exceed 100%)
- **Debt trajectory:** Show unsustainable debt growth under deficit-funded UBI

**Key question to resolve:** The current mean-reverting markup mechanism stabilizes profits. For the "UBI fails" thesis, need to model profit erosion under perfect competition. May need a configurable markup floor that approaches zero as AI saturates a sector.

### Task B5: Wage polarization
**Priority:** High (after B1)
**Effort:** 1 week
**Files:** `src/econsim/types/household.jl`, `src/econsim/dynamics/wage_dynamics.jl`, `src/econsim/initialize.jl`

Currently all workers have same wage within a firm. Need:
- Sector-based wage premiums (knowledge workers earn more)
- Show high-wage workers being displaced first (counterintuitive to "robots take low-wage jobs" narrative)
- Track wage distribution over time (Gini, quintile shares)
- Show hollowing-out of middle class

**Depends on:** Task B1 (sectoral heterogeneity)

---

## Phase C: Polish & Integration

**Goal:** Clean up remaining technical debt, update dashboard and documentation.
**Estimated effort:** 1-2 weeks
**Can overlap with Phase B**

### Task C1: Extract step.jl sub-functions
**Priority:** Moderate
**Effort:** 4 hours
**File:** `src/econsim/step.jl`

Extract 3 repeated/complex blocks as private functions to reduce step.jl from ~1,364 to ~1,150 lines:
1. `distribute_produced_to_order_demand!(firms, spending)` — repeated 3 times for investment, government, housing (lines 681-754)
2. `apply_cola_adjustment!(firms, unemployment, params)` — COLA logic (lines 382-410)
3. `manage_bank_health!(cbank, govt, annual_gdp)` — bank health + debt ceiling (lines 1122-1200)

**Validation:** Output must be bit-identical before and after extraction.

### Task C2: Build scenario comparison dashboard
**Priority:** Moderate
**Effort:** 12-16 hours
**Files:** `dashboard/src/app/scenarios/page.tsx` (currently placeholder), `dashboard/src/lib/econsim-api.ts`

Build the scenario comparison UI:
- Scenario selector (baseline, AI displacement, AI+UBI, AI+public ownership)
- Run parallel simulations
- Overlaid charts with color-coded lines per scenario
- Summary table showing final metrics for each scenario
- Key narrative metrics (unemployment peak, debt trajectory, GDP recovery time)

### Task C3: Add missing dashboard metrics
**Priority:** Moderate
**Effort:** 4-6 hours
**Files:** Dashboard chart components

27 of 57 metrics aren't charted. Add charts for:
- Wealth/income ratio
- Loans/GDP ratio
- Price/wage ratio
- Debt service ratio
- Firm age distribution
- Housing vacancy rate, landlord profit
- Tax revenue decomposition (after B4)

### Task C4: Investigate and document defensive clamps
**Priority:** Moderate
**Effort:** 2-4 hours
**File:** `src/econsim/step.jl` (lines 761-763, 999)

8 defensive clamps exist:
```julia
firm.cash = clamp(firm.cash, -1e9, 1e9)
firm.inventory = clamp(firm.inventory, 0.0, 1e6)
firm.revenue = clamp(firm.revenue, 0.0, 1e6)
h.wealth = clamp(h.wealth, 0.0, 1e6)
```

BASELINE_MISSION.md warns against this pattern. Add logging to detect when clamps fire, investigate root causes, remove clamps if they never fire.

### Task C5: Clean up repo structure
**Priority:** Low
**Effort:** 1-2 hours
**Files:** 17 ad-hoc scripts at repo root

Move to organized structure:
```
scripts/
  diagnostics/    <- diagnose_session10.jl, diagnose_session11.jl, etc.
  experiments/    <- trace_*.jl, check_*.jl, stress_test_*.jl
  param_sweep.py  <- already in scripts/
```

Also: delete `.archive/src/` (old BeforeIT code, fully superseded). Move `.archive/planning/` to `docs/archive/` if any docs have historical value.

### Task C6: Update documentation
**Priority:** Low
**Effort:** 3-4 hours
**Files:** `docs/PARAMETERS.md`, `docs/SUCCESS_CRITERIA.md`, `CLAUDE.md`

- **PARAMETERS.md:** Add the 5 missing param struct docs (ProductivityParams, PricingParams, JobSearchParams, HousingParams, FirmDynamicsParams) + all new structs from A1 + Government/Fund params + document all formerly-hardcoded values
- **SUCCESS_CRITERIA.md:** Add "Model Status" section showing which criteria are met. Remove "REVISED" language. Add actual values next to targets.
- **CLAUDE.md:** Update phase count (14 -> 27), update param count, document new structs

---

## Decision Points

These are questions that should be resolved before or during execution:

### D1: Historical modeling scope
Agent 2 flagged that the current model is a "stable Keynesian economy" unsuitable for Greenspan-era dynamics (no asset bubbles, no financial risk-taking, no housing boom/bust). Options:
- **Option A (recommended):** Accept baseline as counterfactual "well-managed economy," focus on forward-looking AI scenarios. ~3 months.
- **Option B:** Add historical dynamics (asset markets, bank risk-taking, mortgage lending). ~6-9 months additional.

### D2: International trade
The "public ownership" scenario has a gap: if US nationalizes AI firms and runs at cost, what stops customers from using foreign AI? No international trade exists in the model.
- **Option A:** Add simple "rest of world" aggregate with import/export flows. 2-3 weeks.
- **Option B:** Defer. Acknowledge as limitation in documentation.

### D3: Rule engine integration
A complete rule engine (~400 lines) exists but is dormant. The scenario system already handles shocks/policies.
- **Option A (recommended):** Leave dormant. Document as "Phase 3 prep for LLM-driven policy experimentation."
- **Option B:** Integrate into step!() for declarative agent behavior. 3-5 days, high risk of introducing bugs.

### D4: Repo split timing
REPO_SPLIT_PLAN.md documents splitting into public `econsim` + private `crashlab-site`.
- **Option A (recommended):** Execute after Phase A cleanup (clean code is easier to split).
- **Option B:** Defer until after Phase B (all features in before split).

### D5: Markup mean-reversion vs profit erosion
Current markup mean-reverts to 17.2%, which stabilizes profits. For the "UBI fails" thesis, profits should erode toward zero under perfect competition as AI saturates sectors. Need to decide:
- Add a configurable `markup_floor` per sector that can approach zero?
- Make markup reversion conditional on competition level?
- This directly affects whether the model can show UBI failure.

---

## Success Criteria

### Phase A Done When:
- [ ] All ~34 magic numbers extracted to named params in structs
- [ ] Scenario duplication eliminated (scenario_simulation.jl < 100 lines)
- [ ] All param structs exposed via API
- [ ] All existing tests updated to reflect current behavior
- [ ] Regression tests exist for bug fixes 15-35
- [ ] step.jl header documents all 27 phases

### Phase B Done When:
- [ ] Baseline runs stable with sectoral heterogeneity (all success criteria pass)
- [ ] AI displacement scenario shows differential impact by sector
- [ ] Public ownership scenario shows firms running at cost with reduced hours
- [ ] UBI scenario shows funding gap and debt trajectory
- [ ] Three scenarios produce visually distinct, narratively compelling results

### Phase C Done When:
- [ ] Dashboard shows scenario comparison side-by-side
- [ ] All metrics charted (including new ones from B4)
- [ ] Defensive clamps investigated and removed or documented
- [ ] Repo structure clean (no scripts at root)
- [ ] Documentation current and comprehensive

---

## Parallel Execution Notes

Many Phase A tasks can run in parallel:
- **A1** (magic numbers) and **A4** (stale tests) are independent
- **A2** (scenario consolidation) is independent of A1
- **A5** (new regression tests) depends on A1 completion (test against new param defaults)
- **A6** and **A7** are quick and independent of everything

Phase B tasks have dependencies:
- **B1** (sectors) must come first — B2, B3, B5 all depend on it
- **B2** (AI adoption) and **B3** (public ownership) can run in parallel after B1
- **B4** (UBI metrics) can start during B1 (metrics work is independent of sectors)
- **B5** (wage polarization) depends on B1

Phase C can overlap with Phase B:
- **C1** (step.jl refactor) can happen anytime after A1
- **C2** (dashboard) can start during B, incrementally adding scenario support
- **C5** (repo cleanup) and **C6** (docs) can happen anytime
