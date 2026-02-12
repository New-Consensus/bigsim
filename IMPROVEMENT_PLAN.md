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

## Phase B: Mission Architecture [COMPLETED]

**Goal:** Add the structural features needed to model AI displacement and compare three policy scenarios (UBI, public ownership, do-nothing baseline).
**Estimated effort:** 4-6 weeks
**Depends on:** Phase A completion (clean foundation)
**Status:** All 6 tasks complete (B1-B6). Zero regressions confirmed at each step.

### Design Principles

1. **Backwards compatible:** With all new params at defaults, the simulation MUST produce identical results to current code. All existing tests pass without modification.
2. **One unified goods market:** Sectors affect the SUPPLY side (who produces, AI susceptibility, labor dynamics), NOT the demand side. Consumers buy a homogeneous good. This keeps the goods market simple while capturing the employment displacement narrative.
3. **Incremental activation:** Each feature (sectors, AI adoption, public ownership) is toggled by a boolean `enabled` field. Disabled by default. Scenarios turn features on.
4. **The demand spiral happens through the unified market:** Knowledge workers lose jobs → lose income → reduce consumption (in the one goods market) → ALL firms see less demand → secondary layoffs even in non-AI sectors → spiral.

### Decision D5 Resolution: Markup Mean-Reversion vs Profit Erosion

**Decision:** Keep mean-reversion (it's critical for baseline stability), but make the mean-reversion TARGET responsive to sector-level AI adoption intensity.

**Mechanism:** As AI saturates a sector, more firms produce at near-zero marginal cost, competition intensifies, and the EQUILIBRIUM markup falls toward zero. We shift the target, not remove the stabilizer.

**Implementation:** Two new fields in `PricingParams`:
```julia
competition_markup_floor::Float64 = 0.02          # Absolute minimum markup even in perfect competition
markup_target_competition_sensitivity::Float64 = 0.5  # How much sector AI adoption lowers target
```

In Phase 5b (dynamic markup), before mean-reversion:
```julia
# Calculate effective target markup based on sector AI adoption
sector_avg_adoption = mean(f.ai_adoption_level for f in sector_firms)
effective_target = pricing_params.target_markup * (1.0 - sector_avg_adoption * pricing_params.markup_target_competition_sensitivity)
effective_target = max(effective_target, pricing_params.competition_markup_floor)
# Use effective_target instead of pricing_params.target_markup for mean-reversion
```

**Why this works:**
- **Baseline (no AI):** `sector_avg_adoption = 0.0`, so `effective_target = 0.172` (unchanged). Mean-reversion works normally. Profits are stable. All existing tests pass.
- **AI scenario:** As adoption rises toward 1.0, `effective_target` drops from 0.172 toward 0.02. Profits erode. Corporate tax base disappears. UBI funding gap opens.
- **No abrupt transition:** The sensitivity parameter (0.5) means even at full adoption, the target drops to `0.172 * 0.5 = 0.086`, not zero. The floor (0.02) prevents pathological behavior.

---

### Task B1: Sectoral Heterogeneity

**Priority:** Critical — all other B tasks depend on this
**Effort:** 5-7 days
**Files:** `src/econsim/types/economy.jl`, `src/econsim/types/firm.jl`, `src/econsim/types/household.jl`, `src/econsim/markets/labor_market.jl`, `src/econsim/markets/job_search.jl`, `src/econsim/markets/goods_market.jl`, `src/econsim/dynamics/firm_dynamics.jl`, `src/econsim/initialize.jl`, `src/econsim/step.jl`, `src/econsim/metrics.jl`

#### B1.1: New Types

**File: `src/econsim/types/economy.jl`** — Add before EconomyParams:

```julia
"""
    SectorConfig

Defines properties of an economic sector.
"""
@kwdef struct SectorConfig
    name::Symbol = :general                 # :knowledge, :physical, :hybrid, :ai_native
    ai_susceptibility::Float64 = 0.0        # 0.0-1.0, fraction of jobs automatable by AI
    base_productivity_mult::Float64 = 1.0   # Productivity relative to base_productivity
    wage_premium::Float64 = 1.0             # Wage relative to base_wage (knowledge = 1.5, physical = 0.85)
    initial_firm_fraction::Float64 = 1.0    # What fraction of firms start in this sector
    initial_worker_fraction::Float64 = 1.0  # What fraction of workers have skills here
end

"""
    SectorParams

Parameters for sectoral heterogeneity. When enabled=false (default), all firms
are in sector :general and behavior is identical to the pre-sector model.
"""
@kwdef struct SectorParams
    enabled::Bool = false

    sectors::Vector{SectorConfig} = [SectorConfig()]  # Default: single :general sector

    # Cross-sector labor mobility
    cross_sector_search_prob::Float64 = 0.03   # Monthly prob unemployed worker searches outside own sector
    retraining_months::Int = 6                  # Months of unemployment before eligible for cross-sector hiring
    retraining_success_prob::Float64 = 0.10     # Monthly prob of successful cross-sector match

    # New firm entry by sector
    entry_sector_profit_weight::Float64 = 0.7   # How much sector profitability affects entry sector choice
end
```

**Default sector configurations for AI scenarios** (used when `enabled=true`):
```julia
function default_ai_sectors()
    return [
        SectorConfig(name=:knowledge,  ai_susceptibility=0.95, base_productivity_mult=1.3,
                     wage_premium=1.5,  initial_firm_fraction=0.30, initial_worker_fraction=0.30),
        SectorConfig(name=:physical,   ai_susceptibility=0.10, base_productivity_mult=0.85,
                     wage_premium=0.85, initial_firm_fraction=0.35, initial_worker_fraction=0.40),
        SectorConfig(name=:hybrid,     ai_susceptibility=0.50, base_productivity_mult=1.0,
                     wage_premium=1.0,  initial_firm_fraction=0.25, initial_worker_fraction=0.25),
        SectorConfig(name=:ai_native,  ai_susceptibility=0.0,  base_productivity_mult=2.0,
                     wage_premium=1.8,  initial_firm_fraction=0.10, initial_worker_fraction=0.05),
    ]
end
```

Note: `ai_native` has `ai_susceptibility=0.0` because these firms are BORN automated — they don't undergo adoption, they start with near-zero labor. Their `initial_worker_fraction=0.05` reflects the tiny workforce needed to manage AI systems.

#### B1.2: Firm Struct Changes

**File: `src/econsim/types/firm.jl`** — Add to the Firm struct (after the `is_active` field):

```julia
    # Sector
    sector::Symbol = :general               # Which economic sector this firm operates in
```

No `FirmType` struct reference in Firm — the sector config is looked up from `SectorParams.sectors` by matching `sector` name. This keeps Firm simple and serializable.

#### B1.3: Household Struct Changes

**File: `src/econsim/types/household.jl`** — The `sector_skills::Vector{Symbol}` field already exists (line 68, defaults to `[:general]`). No struct change needed. Initialization will populate it properly.

Add one field after `sector_skills`:

```julia
    retraining_months_completed::Int = 0    # Months of cross-sector job search (retraining counter)
```

#### B1.4: Initialize Changes

**File: `src/econsim/initialize.jl`** — Modify `initialize_economy()`:

When `sector_params.enabled == true`:

1. **Assign firms to sectors** (Step 2, after creating firms):
   ```julia
   if sector_params.enabled
       sector_idx = 1
       firm_idx = 1
       for sc in sector_params.sectors
           n_sector_firms = round(Int, params.n_firms * sc.initial_firm_fraction)
           for _ in 1:n_sector_firms
               if firm_idx <= params.n_firms
                   firms[firm_idx].sector = sc.name
                   firms[firm_idx].productivity *= sc.base_productivity_mult
                   firms[firm_idx].wage_offer *= sc.wage_premium
                   firms[firm_idx].posted_wage *= sc.wage_premium
                   firm_idx += 1
               end
           end
       end
       # Assign remaining firms to the largest sector
       while firm_idx <= params.n_firms
           firms[firm_idx].sector = sector_params.sectors[1].name
           firm_idx += 1
       end
   end
   ```

2. **Assign worker sector skills** (Step 1, after creating households):
   ```julia
   if sector_params.enabled
       worker_idx = 1
       for sc in sector_params.sectors
           n_sector_workers = round(Int, params.n_households * sc.initial_worker_fraction)
           for _ in 1:n_sector_workers
               if worker_idx <= params.n_households
                   households[shuffled_indices[worker_idx]].sector_skills = [sc.name]
                   worker_idx += 1
               end
           end
       end
       # Remaining workers get skills matching the largest sector
       while worker_idx <= params.n_households
           households[shuffled_indices[worker_idx]].sector_skills = [sector_params.sectors[1].name]
           worker_idx += 1
       end
   end
   ```

3. **Sector-aware worker assignment** (Step 3): When assigning workers to firms, match workers to firms in compatible sectors. Workers with `[:general]` skills can work anywhere (backwards compatibility).

When `sector_params.enabled == false`: All code paths are unchanged — firms stay `:general`, workers stay `[:general]`, exact same behavior as today.

#### B1.5: Labor Market Changes

**File: `src/econsim/markets/labor_market.jl`**

Modify `process_hiring!()` (line 373):
- Add `sector_params::SectorParams = SectorParams()` keyword argument
- In the matching loop (line 437-476), add sector filter:
  ```julia
  # Sector compatibility check
  if sector_params.enabled
      worker_sectors = h.sector_skills
      if :general in worker_sectors
          # General workers can work anywhere (backwards compat)
      elseif !(f.sector in worker_sectors)
          continue  # Skip — worker doesn't have skills for this sector
      end
  end
  ```
- Pass `sector_params` through from `run_labor_market!()` and `step!()`

**File: `src/econsim/markets/job_search.jl`**

Modify `run_job_search!()` (line 39):
- Add `sector_params::SectorParams = SectorParams()` keyword argument
- In the firm sampling (line 101-102), filter to sector-compatible firms:
  ```julia
  if sector_params.enabled
      eligible_firms = filter(f -> f.sector in h.sector_skills || :general in h.sector_skills, active_firms)
  else
      eligible_firms = active_firms
  end
  sampled_firms = sample(rng, eligible_firms, min(n_sample, length(eligible_firms)); replace=false)
  ```

#### B1.6: Cross-Sector Retraining

**File: `src/econsim/step.jl`** — Add new sub-phase **Phase 5g: CROSS-SECTOR RETRAINING** after Phase 5f (wage posting), before Phase 6.

```julia
#==========================================================================
# Phase 5g: CROSS-SECTOR RETRAINING (when sectors enabled)
# Unemployed workers in high-unemployment sectors can slowly gain
# skills in lower-unemployment sectors. This is the "structural
# unemployment" mechanism — displaced knowledge workers can't instantly
# become physical service workers.
==========================================================================#
if sector_params.enabled
    for h in households
        if !h.employed && h.months_unemployed >= sector_params.retraining_months
            if rand(rng) < sector_params.cross_sector_search_prob
                # Pick a random sector the worker doesn't have skills in
                all_sector_names = [sc.name for sc in sector_params.sectors]
                new_sectors = filter(s -> !(s in h.sector_skills), all_sector_names)
                if !isempty(new_sectors)
                    new_sector = new_sectors[rand(rng, 1:length(new_sectors))]
                    if rand(rng) < sector_params.retraining_success_prob
                        push!(h.sector_skills, new_sector)
                        h.retraining_months_completed = 0
                    end
                end
            end
        end
    end
end
```

#### B1.7: Firm Dynamics (Sector-Aware Entry)

**File: `src/econsim/dynamics/firm_dynamics.jl`**

Modify `create_new_firm()` (line 307):
- Add `sector_params::SectorParams = SectorParams()` keyword argument
- When creating a new firm, assign it a sector:
  ```julia
  if sector_params.enabled
      # Choose sector weighted by profitability
      sector_profits = Dict{Symbol, Float64}()
      for sc in sector_params.sectors
          sector_firms = filter(f -> f.is_active && f.sector == sc.name, firms)
          sector_profits[sc.name] = isempty(sector_firms) ? 0.0 :
              sum(avg_profit(f) for f in sector_firms) / length(sector_firms)
      end
      # Weighted random selection (more profitable sectors attract more entry)
      # ... (weighted sample based on sector_profits)
      new_firm.sector = chosen_sector
  end
  ```

Thread `sector_params` through `process_firm_entry!()` and `run_firm_dynamics!()`.

#### B1.8: Government Procurement Interaction

No change needed. Government spending in Phase 11 (step.jl:715-729) distributes across ALL active firms proportionally to capacity. This means government buys from all sectors proportionally — appropriate because government buys everything from office supplies (knowledge) to road repair (physical) to IT services (hybrid).

#### B1.9: New Metrics

**File: `src/econsim/metrics.jl`** — Add to `StepMetrics`:

```julia
    # Per-sector metrics (arrays indexed by sector order in SectorParams)
    sector_unemployment::Vector{Float64} = Float64[]   # Unemployment rate per sector
    sector_avg_wage::Vector{Float64} = Float64[]       # Average wage per sector
    sector_avg_productivity::Vector{Float64} = Float64[]  # Avg productivity per sector
    sector_firm_count::Vector{Int} = Int[]             # Active firms per sector
    sector_employment::Vector{Int} = Int[]             # Total employed per sector
```

In `collect_metrics()`, when sectors are active (detected by checking if any firm has `sector != :general`):
```julia
# Collect per-sector metrics
sector_names = unique(f.sector for f in active_firms)
if length(sector_names) > 1 || (length(sector_names) == 1 && sector_names[1] != :general)
    for sname in sector_names
        sector_firms = filter(f -> f.sector == sname, active_firms)
        sector_workers = filter(h -> sname in h.sector_skills, households)
        sector_employed = count(h -> h.employed, sector_workers)
        push!(sector_unemployment, 1.0 - sector_employed / max(length(sector_workers), 1))
        push!(sector_avg_wage, ...)
        # etc.
    end
end
```

#### B1.10: step!() Signature Change

Add `sector_params::SectorParams = SectorParams()` to the `step!()` keyword arguments (after `labor_market_params`). Pass it through to `run_labor_market!()`, `run_job_search!()`, and `run_firm_dynamics!()`.

Add to `run_simulation()` and `run_simulation_with_economy()` signatures as well.

#### B1.11: Test Strategy

**New file: `test/test_sectors.jl`**

1. **Default behavior test:** Run simulation with `SectorParams()` (disabled). Compare output to existing baseline. Must be identical (same seed, same results).
2. **Sector assignment test:** Enable sectors, verify correct firm/worker distribution after initialization.
3. **Sector-aware hiring test:** Create firms in different sectors, create workers with specific sector skills. Verify workers can only be hired into compatible sectors.
4. **Cross-sector retraining test:** Create unemployed worker with only `:knowledge` skills. Run for `retraining_months` steps. Verify they eventually gain new sector skills.
5. **Baseline stability with sectors:** Run 240-step (20-year) simulation with sectors enabled, all `ai_susceptibility=0`. Verify all success criteria from `config/success.yaml` still pass (unemployment 2-8%, GDP growth 0-5%, inflation -1% to 4%, debt/GDP 0-150%).
6. **Per-sector metrics test:** Verify sector-level metrics are populated and sum correctly to aggregate values.

**Validation criteria:** The sector model passes when:
- Baseline with sectors enabled produces the same aggregate behavior (within 5% of current metrics across 5 seeds)
- Per-sector metrics are consistent with aggregate metrics
- Labor market matching respects sector boundaries
- Workers can retrain over time (but slowly)

---

### Task B2: Endogenous AI Adoption

**Priority:** Critical
**Effort:** 5-7 days
**Depends on:** B1 (needs sectors for `ai_susceptibility`)
**Files:** `src/econsim/types/economy.jl`, `src/econsim/types/firm.jl`, `src/econsim/dynamics/ai_adoption.jl` (new), `src/econsim/step.jl`, `src/econsim/config/scenarios.jl`, `src/econsim/EconSim.jl`

#### B2.1: New Parameter Struct

**File: `src/econsim/types/economy.jl`** — Add after `SectorParams`:

```julia
"""
    AIAdoptionParams

Parameters for endogenous AI adoption. When enabled=false (default), no AI
adoption occurs and the economy behaves identically to the pre-AI model.
Scenarios activate this by setting enabled=true.
"""
@kwdef struct AIAdoptionParams
    enabled::Bool = false                          # Toggle — false = no AI adoption at all
    start_period::Int = 60                         # Month when AI becomes available (default: year 5)
    base_cost_per_worker::Float64 = 50.0           # Capital cost to automate one worker-equivalent
    profitability_threshold::Float64 = 0.05        # Min profit rate to consider adoption
    competitor_pressure_weight::Float64 = 0.3      # How much sector adoption rate pushes others
    adoption_decision_prob::Float64 = 0.10         # Monthly prob of a non-adopting firm considering it
    learning_curve_months::Int = 12                # Months to reach full AI productivity after starting
    ai_productivity_multiplier::Float64 = 4.0      # Max productivity multiplier at full adoption
    displacement_speed::Float64 = 0.05             # Max fraction of workforce displaced per month
    ai_maintenance_cost_rate::Float64 = 0.02       # Monthly maintenance cost as fraction of AI capital
end
```

#### B2.2: Firm Struct Changes

**File: `src/econsim/types/firm.jl`** — Add after `sector` field:

```julia
    # AI Adoption
    ai_adoption_level::Float64 = 0.0        # 0.0 = none, 1.0 = fully adopted
    ai_adoption_start::Int = 0              # Step when adoption began (0 = not started)
    ai_capital::Float64 = 0.0               # AI-specific capital (servers, licenses, etc.)
```

#### B2.3: New Dynamics File

**Create: `src/econsim/dynamics/ai_adoption.jl`**

```julia
# AI Adoption Dynamics
# Implements endogenous firm-level AI adoption decisions

"""
    run_ai_adoption_phase!(
        firms, households, cbank, sector_params, ai_params, step;
        rng
    )

Phase 4b: Each firm decides whether to adopt/continue adopting AI.
Called between Phase 4 (Investment) and Phase 5 (Production) in step.jl.

# Decision Logic per firm:
1. Is AI available? (step >= start_period)
2. Has firm already fully adopted? (ai_adoption_level >= 1.0 → skip)
3. Is firm considering adoption? (random draw against adoption_decision_prob)
4. Is it profitable? (profit_rate > profitability_threshold)
5. Competitor pressure: what fraction of firms in my sector have adopted?
6. If decision=adopt: invest in AI capital, begin/continue adoption ramp

# Adoption Ramp:
- ai_adoption_level increases by 1/learning_curve_months per period
- Productivity boost = base_productivity * (1 + (ai_productivity_multiplier - 1) * adoption_level * susceptibility)
- Labor displacement: target_employees reduced proportionally to adoption_level * susceptibility

# Returns
NamedTuple with (firms_adopting, total_ai_investment, total_displaced)
"""
function run_ai_adoption_phase!(
    firms::Vector{Firm},
    households::Vector{Household},
    cbank,  # CommercialBank
    sector_params::SectorParams,
    ai_params::AIAdoptionParams,
    current_step::Int;
    rng::AbstractRNG = Random.default_rng()
)
    !ai_params.enabled && return (firms_adopting=0, total_ai_investment=0.0, total_displaced=0)
    current_step < ai_params.start_period && return (firms_adopting=0, total_ai_investment=0.0, total_displaced=0)

    # Build sector config lookup
    sector_lookup = Dict(sc.name => sc for sc in sector_params.sectors)

    # Calculate per-sector adoption rates (for competitor pressure)
    sector_adoption = Dict{Symbol, Float64}()
    for sc in sector_params.sectors
        sector_firms = filter(f -> f.is_active && f.sector == sc.name, firms)
        if !isempty(sector_firms)
            sector_adoption[sc.name] = sum(f.ai_adoption_level for f in sector_firms) / length(sector_firms)
        else
            sector_adoption[sc.name] = 0.0
        end
    end

    firms_adopting = 0
    total_ai_investment = 0.0
    total_displaced = 0

    active_firms = filter(f -> f.is_active, firms)

    for f in active_firms
        sc = get(sector_lookup, f.sector, SectorConfig())

        # Already fully adopted
        if f.ai_adoption_level >= 1.0
            # Still pay maintenance
            maintenance = f.ai_capital * ai_params.ai_maintenance_cost_rate
            f.cash -= maintenance
            continue
        end

        # Zero susceptibility = can't adopt (physical services)
        sc.ai_susceptibility <= 0.0 && continue

        # --- ADOPTION DECISION ---
        if f.ai_adoption_level == 0.0
            # Not yet adopted — consider it
            rand(rng) > ai_params.adoption_decision_prob && continue

            # Check profitability
            capital = max(f.capital_stock + f.cash, 1.0)
            profit_rate = avg_profit(f) / capital
            profit_ok = profit_rate >= ai_params.profitability_threshold

            # Competitor pressure
            peer_adoption = get(sector_adoption, f.sector, 0.0)
            pressure_ok = peer_adoption > 0.3  # If >30% of sector adopted, pressure mounts

            # Combined decision: profitable OR pressured
            if !profit_ok && !pressure_ok
                continue
            end

            # Weighted decision combining profit signal and competitive pressure
            adoption_score = (profit_ok ? 0.6 : 0.0) + peer_adoption * ai_params.competitor_pressure_weight
            if rand(rng) > adoption_score
                continue
            end

            # Begin adoption
            f.ai_adoption_start = current_step
        end

        # --- ADOPTION RAMP ---
        months_since_start = current_step - f.ai_adoption_start
        target_level = min(1.0, months_since_start / ai_params.learning_curve_months)
        prev_level = f.ai_adoption_level
        f.ai_adoption_level = target_level

        # AI capital investment (proportional to adoption increment)
        level_increment = f.ai_adoption_level - prev_level
        n_workers = length(f.employees)
        workers_to_automate = n_workers * sc.ai_susceptibility * level_increment
        ai_investment = workers_to_automate * ai_params.base_cost_per_worker
        f.ai_capital += ai_investment
        f.cash -= ai_investment  # Pay from cash (could also finance via bank)
        total_ai_investment += ai_investment

        # Productivity boost (gradual)
        effective_boost = 1.0 + (ai_params.ai_productivity_multiplier - 1.0) * f.ai_adoption_level * sc.ai_susceptibility
        f.productivity = f.productivity * (effective_boost / max(1.0 + (ai_params.ai_productivity_multiplier - 1.0) * prev_level * sc.ai_susceptibility, 1.0))

        # Maintenance cost
        maintenance = f.ai_capital * ai_params.ai_maintenance_cost_rate
        f.cash -= maintenance

        firms_adopting += 1
    end

    # NOTE: Actual worker displacement happens in Phase 7 (labor market) through
    # the normal target_employees mechanism. The AI adoption phase only changes
    # productivity — the labor market responds to the productivity change by
    # reducing target_employees (since fewer workers needed for same output).
    # This is cleaner than direct firing here because it uses existing layoff
    # logic (gradual, with caps, proper state updates).

    return (firms_adopting=firms_adopting, total_ai_investment=total_ai_investment, total_displaced=total_displaced)
end
```

#### B2.4: step.jl Changes

**New Phase 4b** — Insert between Phase 4 (Investment) and Phase 5 (Production):

```julia
#==========================================================================
# Phase 4b: AI ADOPTION (when enabled)
# - Firms decide whether to adopt AI based on profitability and peer pressure
# - Adoption is gradual (learning curve over 12 months)
# - Productivity increases with adoption level * sector susceptibility
# - Worker displacement happens naturally via Phase 7 (labor market)
#   as reduced labor needs lower target_employees
==========================================================================#
ai_results = run_ai_adoption_phase!(
    active_firms, households, cbank, sector_params, ai_params, economy.step; rng=rng
)
```

Add `ai_params::AIAdoptionParams = AIAdoptionParams()` to `step!()`, `run_simulation()`, and `run_simulation_with_economy()` signatures.

#### B2.5: Interaction with Existing Scenario Shocks

**File: `src/econsim/config/scenarios.jl`**

The existing `apply_productivity_shock!()` (line 265) directly manipulates firm productivity and fires workers. With endogenous adoption, this exogenous shock becomes an ACCELERATOR:

- When a productivity shock scenario is active AND `ai_params.enabled == true`, the shock increases `ai_params.adoption_decision_prob` for affected firms (making them more likely to adopt) rather than directly changing productivity.
- When `ai_params.enabled == false`, the existing exogenous shock behavior is preserved for backwards compatibility.

Modify `apply_productivity_shock!()`:
```julia
function apply_productivity_shock!(ss::ShockState, economy; ai_params=nothing)
    if ai_params !== nothing && ai_params.enabled
        # Endogenous mode: shock accelerates adoption decisions
        # Affected firms get higher adoption probability
        for firm in economy.firms
            if firm.id in ss.affected_ids && firm.is_active
                # Mark for accelerated adoption (handled in Phase 4b)
                # Temporarily boost adoption probability via firm state
            end
        end
    else
        # Legacy exogenous mode (unchanged)
        # ... existing code ...
    end
end
```

#### B2.6: Displaced Worker Mechanics

Workers are NOT fired directly by the AI adoption phase. Instead:
1. AI increases firm productivity (Phase 4b)
2. `calculate_target_employees()` in labor_market.jl computes lower targets (same output with fewer workers)
3. `process_layoffs!()` fires workers gradually (respecting MAX_LAYOFF_RATE)
4. Fired workers become unemployed with their sector skills intact
5. They can be rehired by non-AI firms in the same sector (if any exist and are hiring)
6. After `retraining_months` of unemployment, they start gaining skills in other sectors (Phase 5g from B1)
7. Eventually they can be hired in physical service or hybrid sectors

This uses ALL existing labor market machinery — no new firing code needed.

#### B2.7: New Metrics

Add to `StepMetrics`:
```julia
    # AI adoption metrics
    avg_ai_adoption::Float64 = 0.0          # Economy-wide average AI adoption level
    sector_ai_adoption::Vector{Float64} = Float64[]  # Per-sector average adoption
    total_ai_capital::Float64 = 0.0         # Total AI-specific capital stock
    ai_displaced_workers::Int = 0           # Workers displaced by AI this period (approx)
```

#### B2.8: Test Strategy

**New file: `test/test_ai_adoption.jl`**

1. **Disabled by default:** Run with `AIAdoptionParams()`. Verify zero AI adoption, zero AI capital, productivity unchanged.
2. **No adoption before start_period:** Enable AI, set `start_period=100`. Run 50 steps. Verify no adoption.
3. **Adoption ramp test:** Create single firm, enable AI, set `start_period=1`, `learning_curve_months=12`. Run 12 steps. Verify `ai_adoption_level` reaches ~1.0.
4. **Sector susceptibility test:** Create one knowledge firm (susceptibility=0.95) and one physical firm (susceptibility=0.10). Enable AI. After 24 months, knowledge firm should have much higher adoption than physical firm.
5. **Productivity boost test:** Verify productivity increases proportionally to `adoption_level * susceptibility * (multiplier - 1)`.
6. **Competitor pressure test:** In a sector where 50% of firms adopted, verify remaining firms have higher adoption probability.
7. **Worker displacement test:** Enable AI with high adoption rate. Verify unemployment rises in high-susceptibility sectors, stays low in low-susceptibility sectors. Verify displaced workers retain sector skills.
8. **Baseline stability test:** Enable sectors + AI adoption but set `start_period=999` (AI never starts). Run 240 steps. Verify all success criteria pass.

**Validation criteria:**
- With AI enabled and `start_period=60`, knowledge-sector unemployment should reach 30%+ by month 120 while physical-sector stays under 10%
- Total unemployment should exceed 15% (showing the demand spiral)
- GDP should decline at least 20% from peak (showing aggregate demand destruction)

---

### Task B3: Public Ownership Scenario

**Priority:** Critical
**Effort:** 5-7 days
**Depends on:** B1 (sectors) + B2 (AI adoption — nationalization triggers use adoption level)
**Files:** `src/econsim/types/economy.jl`, `src/econsim/types/firm.jl`, `src/econsim/dynamics/public_ownership.jl` (new), `src/econsim/step.jl`, `src/econsim/config/scenarios.jl`, `src/econsim/EconSim.jl`

#### B3.1: New Parameter Struct

**File: `src/econsim/types/economy.jl`**:

```julia
"""
    PublicOwnershipParams

Parameters for public ownership scenario. When enabled=false (default),
all firms are private and behavior is identical to the pre-public-ownership model.
"""
@kwdef struct PublicOwnershipParams
    enabled::Bool = false
    nationalization_adoption_threshold::Float64 = 0.5   # AI adoption level to trigger nationalization
    nationalization_profit_threshold::Float64 = 0.20    # Profit margin to trigger nationalization
    public_markup::Float64 = 0.02                       # Public firms' markup (near cost)
    public_wage_floor::Float64 = 1.0                    # Public firm wage as multiple of sector avg (>= 1.0)
    min_hours::Float64 = 0.50                           # Minimum hours per worker (half time)
    hours_reduction_speed::Float64 = 0.05               # Monthly fraction of hours gap closed
    nationalization_rate::Int = 2                        # Max firms nationalized per period
end
```

#### B3.2: Firm Struct Changes

**File: `src/econsim/types/firm.jl`** — Add after `ai_capital` field:

```julia
    # Ownership
    owner::Symbol = :private                # :private or :public
    hours_per_worker::Float64 = 1.0         # Fraction of full-time hours (0.5 = half time)
    target_hours::Float64 = 1.0             # Target hours (adjusted by AI productivity gains)
```

#### B3.3: New Dynamics File

**Create: `src/econsim/dynamics/public_ownership.jl`**

```julia
# Public Ownership Dynamics
# Implements nationalization triggers, hours reduction, and public firm behavior

"""
    run_nationalization_phase!(firms, govt, po_params, ai_params, sector_params, step)

Check for firms meeting nationalization criteria and convert them to public ownership.
Called as part of Phase 14 (firm dynamics) or as a new sub-phase.
"""
function run_nationalization_phase!(
    firms::Vector{Firm},
    govt,  # Government struct
    cbank, # CommercialBank — to handle loan conversion
    po_params::PublicOwnershipParams,
    sector_params::SectorParams,
    current_step::Int
)
    !po_params.enabled && return 0

    nationalized_count = 0
    active_firms = filter(f -> f.is_active && f.owner == :private, firms)

    for f in active_firms
        nationalized_count >= po_params.nationalization_rate && break

        # Check triggers: high AI adoption AND high profit margin
        adoption_ok = f.ai_adoption_level >= po_params.nationalization_adoption_threshold
        revenue = max(f.revenue, 1.0)
        profit_margin = f.profit / revenue
        profit_ok = profit_margin >= po_params.nationalization_profit_threshold

        if adoption_ok && profit_ok
            # Nationalize this firm
            f.owner = :public

            # Set markup to near-cost
            f.markup = po_params.public_markup

            # Convert existing commercial bank loans to government debt
            total_firm_debt = f.loan_balance + f.investment_loan
            if total_firm_debt > 0
                # Remove from commercial bank balance sheet
                write_off_loan!(cbank, total_firm_debt)
                f.loan_balance = 0.0
                f.investment_loan = 0.0
                # Government assumes the debt
                govt.debt += total_firm_debt
            end

            nationalized_count += 1
        end
    end

    return nationalized_count
end

"""
    update_public_firm_hours!(firms, po_params)

Public firms reduce hours_per_worker instead of firing workers when
productivity increases from AI adoption. Called during Phase 7 override.
"""
function update_public_firm_hours!(firms::Vector{Firm}, po_params::PublicOwnershipParams)
    !po_params.enabled && return

    for f in firms
        f.owner != :public && continue
        !f.is_active && continue

        # Target hours: inversely proportional to AI-driven productivity
        # If AI doubled productivity, workers only need to work half as much
        # to produce the same output
        if f.ai_adoption_level > 0
            # Pre-AI baseline: 1.0 hours
            # With AI: hours = 1.0 / effective_productivity_boost
            # But capped at min_hours
            effective_boost = 1.0 + (f.ai_adoption_level * 3.0)  # Simplified multiplier
            f.target_hours = max(po_params.min_hours, 1.0 / effective_boost)
        end

        # Gradually move toward target hours
        hours_gap = f.target_hours - f.hours_per_worker
        f.hours_per_worker += hours_gap * po_params.hours_reduction_speed
        f.hours_per_worker = clamp(f.hours_per_worker, po_params.min_hours, 1.0)
    end
end
```

#### B3.4: step.jl Phase Changes

Public ownership affects multiple phases. Here's the complete list:

**Phase 5b (dynamic markup, step.jl ~line 233-257):** Public firms skip normal markup dynamics:
```julia
if f.owner == :public && po_params.enabled
    f.markup = po_params.public_markup  # Fixed near-cost markup
else
    # ... existing markup dynamics ...
end
```

**Phase 5c (production, step.jl ~line 259-309):** Output for public firms includes hours_per_worker:
```julia
labor_output = length(firm.employees) * firm.productivity
if firm.owner == :public && firm.hours_per_worker < 1.0
    labor_output *= firm.hours_per_worker  # Part-time reduces output
end
```

**Phase 7 (labor market):** Public firms do NOT reduce target_employees when productivity rises. Instead, `update_public_firm_hours!()` is called:
```julia
# Before normal labor market:
update_public_firm_hours!(active_firms, po_params)

# In calculate_target_employees: if firm.owner == :public, maintain current headcount
# (or even increase it), don't reduce based on productivity
```

**Phase 8 (wage payment, step.jl ~line 451-473):** Wages for public firm workers are prorated by hours:
```julia
for emp_id in firm.employees
    h = household_by_id[emp_id]
    effective_wage = firm.wage_offer * firm.hours_per_worker
    # Floor: public workers get at least sector average * public_wage_floor
    effective_wage = max(effective_wage, firm.wage_offer * po_params.min_hours)
    h.income += effective_wage
    h.wealth += effective_wage
    h.wage = effective_wage
    wage_bill += effective_wage
end
```

**Phase 13 (profit calculation):** Public firm surplus goes to government revenue:
```julia
if firm.owner == :public
    # Any profit is government revenue, not retained
    if firm.profit > 0
        govt.tax_revenue += firm.profit
        firm.cash -= firm.profit  # Transfer to government
    end
    # Government covers losses
    if firm.profit < 0
        govt.spending += abs(firm.profit)
        firm.cash += abs(firm.profit)
    end
end
```

**Phase 13b (dividends):** Public firms pay NO dividends (already handled by profit going to government):
```julia
if f.owner == :public
    continue  # No dividends for public firms
end
```

**Phase 14 (firm dynamics):** Public firms are exempt from bankruptcy:
```julia
# In identify_bankrupt_firms():
f.owner == :public && continue  # Government backstop prevents bankruptcy
```

**New sub-phase 14b: NATIONALIZATION** — After Phase 14:
```julia
if po_params.enabled
    nationalized = run_nationalization_phase!(
        firms, govt, cbank, po_params, sector_params, economy.step
    )
    # Refresh active_firms after nationalization
    active_firms = filter(f -> f.is_active, firms)
end
```

#### B3.5: Reduced-Hours Workers: Employment Status

**Critical design decision:** Workers at public firms with reduced hours COUNT AS EMPLOYED.
- `h.employed = true`
- `h.employer_id = firm.id`
- `h.wage = firm.wage_offer * firm.hours_per_worker`

They appear in employment statistics as employed. Their wage is lower (prorated), but they have income and spend it. They also have leisure time — tracked via a new metric.

This is the core of the public ownership argument: instead of 75% unemployment with full-time work for 25%, you get 0% unemployment with everyone working reduced hours.

#### B3.6: Banking Interaction

When a firm is nationalized:
1. All existing commercial bank loans (working capital + investment) are absorbed by the government
2. The commercial bank's `loans_outstanding` decreases by the loan amount
3. The government's `debt` increases by the same amount
4. Public firms can access government credit directly — if they need working capital, it comes from government spending (added to govt.spending), not from commercial bank loans
5. Public firms do NOT request loans in Phase 3 (credit phase). Add guard: `f.owner == :public && continue`

#### B3.7: New Metrics

Add to `StepMetrics`:
```julia
    # Public ownership metrics
    public_firm_count::Int = 0               # Number of publicly owned firms
    public_firm_employment::Int = 0          # Workers at public firms
    avg_hours_per_worker::Float64 = 1.0      # Economy-wide average hours
    public_firm_hours::Float64 = 1.0         # Average hours at public firms
    leisure_index::Float64 = 0.0             # (1 - avg_hours) for employed workers
```

#### B3.8: Test Strategy

**New file: `test/test_public_ownership.jl`**

1. **Disabled by default:** Run with `PublicOwnershipParams()`. Verify zero public firms, all firms private, identical behavior.
2. **Nationalization trigger test:** Create firm with `ai_adoption_level=0.8` and high profit margin. Enable public ownership. Verify firm gets nationalized (owner changes to :public).
3. **Run-at-cost test:** Nationalize a firm. Verify markup is set to `public_markup`. Verify price drops toward marginal cost.
4. **Hours reduction test:** Nationalize firm with AI adoption. Verify `hours_per_worker` decreases over time. Verify workers remain employed. Verify wages are prorated.
5. **No bankruptcy test:** Make a public firm have negative cash for 20+ months. Verify it is NOT marked bankrupt.
6. **Government backstop test:** Verify public firm losses are covered by government spending. Verify public firm profits go to government revenue.
7. **Banking test:** Verify nationalized firm's loans transfer from commercial bank to government debt. Verify commercial bank's loans_outstanding decreases.
8. **Dividend test:** Verify public firms pay zero dividends.
9. **Employment counting test:** Verify reduced-hours workers at public firms appear as "employed" in unemployment statistics.
10. **Scenario comparison test:** Run 3 scenarios (baseline, AI-only, AI+public-ownership). Verify public ownership scenario has lower unemployment and lower GDP loss than AI-only.

**Validation criteria:**
- In the AI + public ownership scenario, unemployment should peak lower than AI-only (target: <10% vs >20%)
- Public firm workers have reduced hours but remain employed and spending
- Government debt is higher (paying for public firms) but GDP is higher (more demand)
- Leisure index increases over time as AI automates more work

---

### Task B4: UBI Failure Demonstration + Tax Decomposition

**Priority:** High
**Effort:** 3-5 days
**Depends on:** B1 (sectors for per-sector profit tracking) + B2 (AI adoption for competition-driven markup erosion)
**Files:** `src/econsim/types/economy.jl`, `src/econsim/metrics.jl`, `src/econsim/step.jl`, `src/econsim/config/scenarios.jl`

#### B4.1: D5 Implementation (Markup Competition Sensitivity)

**File: `src/econsim/types/economy.jl`** — Add to `PricingParams`:

```julia
    # Competition-driven markup erosion (D5 resolution)
    competition_markup_floor::Float64 = 0.02           # Absolute minimum markup
    markup_target_competition_sensitivity::Float64 = 0.5  # How much sector AI adoption lowers target
```

**File: `src/econsim/step.jl`** — Modify Phase 5b (dynamic markup, ~line 251-254):

Replace:
```julia
markup_gap = pricing_params.target_markup - firm.markup
firm.markup += markup_gap * pricing_params.markup_reversion_speed
```

With:
```julia
# Calculate effective target markup based on sector AI competition
effective_target = pricing_params.target_markup
if sector_params.enabled && firm.ai_adoption_level > 0
    # Look up sector average adoption
    sector_firms = filter(f -> f.is_active && f.sector == firm.sector, active_firms)
    sector_avg_adoption = isempty(sector_firms) ? 0.0 :
        sum(f.ai_adoption_level for f in sector_firms) / length(sector_firms)
    effective_target *= (1.0 - sector_avg_adoption * pricing_params.markup_target_competition_sensitivity)
    effective_target = max(effective_target, pricing_params.competition_markup_floor)
end
markup_gap = effective_target - firm.markup
firm.markup += markup_gap * pricing_params.markup_reversion_speed
```

When sectors/AI are disabled: `sector_params.enabled` is false, so `effective_target` stays at `pricing_params.target_markup`. Identical to current behavior.

#### B4.2: Tax Revenue Decomposition

The model already computes income tax and corporate tax separately in Phase 9 (step.jl:526-557). These values are already stored in local variables (`income_tax`, `corporate_tax`). We just need to propagate them to StepMetrics.

**File: `src/econsim/metrics.jl`** — Add to `StepMetrics`:

```julia
    # Tax decomposition (B4)
    income_tax_revenue::Float64 = 0.0       # Income/payroll tax on wages
    corporate_tax_revenue::Float64 = 0.0    # Corporate tax on profits
    total_tax_base::Float64 = 0.0           # Total taxable income + profits
    labor_share_of_gdp::Float64 = 0.0       # Total wages / GDP

    # UBI failure indicators
    ubi_monthly_cost::Float64 = 0.0         # What UBI would cost (if active)
    ubi_funding_gap::Float64 = 0.0          # UBI cost - available tax revenue
    required_corp_tax_rate::Float64 = 0.0   # Corp tax rate needed to fund UBI from profits alone
    debt_to_gdp::Float64 = 0.0             # Government debt / annual GDP
```

**Note:** `debt_to_gdp` should replace the ad-hoc calculation scattered across step.jl and provide a single canonical metric.

#### B4.3: step.jl Changes for Tax Tracking

In Phase 9 (government fiscal, step.jl:518-620), the variables `income_tax` and `corporate_tax` are already computed. Store them on the Government struct temporarily:

Add to Government struct (or pass through differently):
```julia
    last_income_tax::Float64 = 0.0
    last_corporate_tax::Float64 = 0.0
```

In Phase 9:
```julia
govt.last_income_tax = income_tax
govt.last_corporate_tax = corporate_tax
```

In `collect_metrics()`:
```julia
income_tax_revenue = govt.last_income_tax
corporate_tax_revenue = govt.last_corporate_tax
total_tax_base = total_wages_paid + total_profits

# Labor share
total_wages = sum(h.wage for h in households if h.employed; init=0.0)
labor_share_of_gdp = gdp > 0 ? total_wages / gdp : 0.0

# UBI indicators (compute what UBI *would* cost even if not active)
ubi_monthly_cost = length(households) * 5.0  # Assume UBI = 50% of base_wage per person
ubi_funding_gap = ubi_monthly_cost - (income_tax_revenue + corporate_tax_revenue)
total_profits_economy = sum(max(0.0, f.profit) for f in active_firms; init=0.001)
required_corp_tax_rate = ubi_monthly_cost / max(total_profits_economy, 0.001)

# Debt/GDP
annual_gdp = gdp * 12
debt_to_gdp = annual_gdp > 0 ? govt.debt / annual_gdp : 0.0
```

#### B4.4: Existing UBI Scenario Enhancement

**File: `src/econsim/config/scenarios.jl`** — The existing `apply_ubi!()` (line 427) already transfers money and tracks cost. Enhance it:

```julia
function apply_ubi!(ps::PolicyState, economy)
    # ... existing code ...

    # NEW: Track UBI cost on government for metrics
    if hasproperty(economy, :government)
        economy.government.ubi_cost_this_period = total_paid
    end
end
```

Add `ubi_cost_this_period::Float64 = 0.0` to Government struct, reset each period.

#### B4.5: Test Strategy

**New file: `test/test_ubi_failure.jl`**

1. **Tax decomposition test:** Run 12 steps, verify `income_tax_revenue + corporate_tax_revenue ≈ government_revenue`.
2. **Labor share test:** Verify `labor_share_of_gdp` is between 0.5-0.8 in baseline.
3. **D5 baseline test:** With no AI, verify `effective_target == pricing_params.target_markup`. Mean-reversion works normally.
4. **D5 competition test:** Enable sectors + AI. After knowledge sector reaches 80% adoption, verify effective markup target has dropped below 0.10.
5. **Profit erosion test:** Run AI scenario for 120 months. Verify corporate profits decline as AI adoption increases. Verify corporate_tax_revenue declines.
6. **UBI funding gap test:** Run AI + UBI scenario. After significant AI adoption, verify `ubi_funding_gap > 0` (tax revenue insufficient to fund UBI). Verify `required_corp_tax_rate > 1.0` (impossible to fund from profits alone).
7. **Debt trajectory test:** Run AI + UBI scenario with deficit funding. Verify `debt_to_gdp` grows unsustainably (exceeds 2.0 within 15 years).
8. **Tax base erosion test:** Verify that payroll/income tax revenue (correlated with employment) declines as AI displaces workers, even as GDP may temporarily hold up (firms are more productive).

**Validation criteria:**
- In the AI + UBI scenario: UBI funding gap opens by month 84 (year 7), required corp tax rate exceeds 100% by month 120 (year 10), debt/GDP exceeds 200% by month 180 (year 15)
- In baseline (no AI): all UBI metrics show stable/balanced state (gap ≈ 0, debt/GDP stable)
- Tax base erosion is visible: income_tax_revenue falls 50%+ while GDP only falls 20%, showing the structural problem

---

### Task B5: Wage Polarization

**Priority:** High
**Effort:** 3-4 days
**Depends on:** B1 (sectors provide wage premiums)
**Files:** `src/econsim/types/household.jl`, `src/econsim/dynamics/wage_dynamics.jl`, `src/econsim/initialize.jl`, `src/econsim/metrics.jl`, `src/econsim/step.jl`

#### B5.1: Household Struct Changes

**File: `src/econsim/types/household.jl`** — Add after `retraining_months_completed`:

```julia
    skill_level::Float64 = 1.0              # Worker quality within sector (0.5 - 2.0)
```

#### B5.2: Initialize Changes

**File: `src/econsim/initialize.jl`**

When sectors enabled, workers get sector-specific initial wages:
```julia
if sector_params.enabled
    for h in households
        if h.employed
            # Find sector config for this worker's sector
            worker_sector = h.sector_skills[1]
            sc = first(filter(s -> s.name == worker_sector, sector_params.sectors))

            # Wage premium from sector
            h.wage *= sc.wage_premium

            # Skill level: log-normal within sector (creates within-sector inequality)
            h.skill_level = clamp(exp(randn(rng) * 0.3), 0.5, 2.0)
            h.wage *= h.skill_level
        end
    end

    # Update firm wage_offers to match their sector
    for f in firms
        sc_match = filter(s -> s.name == f.sector, sector_params.sectors)
        if !isempty(sc_match)
            f.wage_offer *= sc_match[1].wage_premium
            f.posted_wage *= sc_match[1].wage_premium
        end
    end
end
```

#### B5.3: Wage Dynamics Changes

**File: `src/econsim/dynamics/wage_dynamics.jl`**

No structural changes needed. The existing wage dynamics operate on firm-level `wage_offer`, which already varies across firms. Sector wage premiums from initialization create inter-sector dispersion; `skill_level` creates within-sector dispersion.

The key narrative (high-wage knowledge workers displaced first) emerges naturally:
1. Knowledge-sector firms have `wage_premium = 1.5` → highest wages
2. AI adoption hits knowledge sector first (highest `ai_susceptibility`)
3. These high-wage workers get displaced
4. They join the unemployed pool → income drops sharply
5. Even after retraining, they join physical service sector at `wage_premium = 0.85` → massive wage decline

#### B5.4: New Metrics

**File: `src/econsim/metrics.jl`** — Add to `StepMetrics`:

```julia
    # Wage distribution metrics (B5)
    gini_coefficient::Float64 = 0.0         # Income Gini (0 = perfect equality, 1 = perfect inequality)
    wage_p90_p10::Float64 = 1.0             # 90th/10th percentile wage ratio
    median_income::Float64 = 0.0            # Median household income
    bottom_quintile_income::Float64 = 0.0   # Average income of bottom 20%
    top_quintile_income::Float64 = 0.0      # Average income of top 20%
```

In `collect_metrics()`:
```julia
# Gini coefficient calculation
all_incomes = sort([h.income for h in households])
n = length(all_incomes)
if n > 0 && sum(all_incomes) > 0
    cumulative_income = cumsum(all_incomes)
    total_income = cumulative_income[end]
    lorenz_sum = sum(cumulative_income) / total_income
    gini_coefficient = 1.0 - 2.0 * lorenz_sum / n + 1.0 / n
else
    gini_coefficient = 0.0
end

# Percentile wages (among employed only)
employed_wages = sort([h.wage for h in households if h.employed && h.wage > 0])
if length(employed_wages) >= 10
    p10_idx = max(1, round(Int, 0.10 * length(employed_wages)))
    p90_idx = min(length(employed_wages), round(Int, 0.90 * length(employed_wages)))
    wage_p90_p10 = employed_wages[p90_idx] / max(employed_wages[p10_idx], 0.01)
else
    wage_p90_p10 = 1.0
end

# Quintile incomes
if n > 0
    q_size = n ÷ 5
    bottom_quintile_income = sum(all_incomes[1:q_size]) / max(q_size, 1)
    top_quintile_income = sum(all_incomes[end-q_size+1:end]) / max(q_size, 1)
    median_income = all_incomes[n ÷ 2]
end
```

#### B5.5: Test Strategy

**New file: `test/test_wage_polarization.jl`**

1. **Baseline Gini test:** Run baseline. Verify Gini is between 0.25-0.45 (config/success.yaml target).
2. **Sector wage premium test:** Enable sectors. Verify knowledge-sector workers have ~1.5x higher wages than physical-sector workers.
3. **Skill level distribution test:** Verify skill_level is log-normally distributed with range [0.5, 2.0].
4. **AI displacement ordering test:** Enable AI. Verify knowledge-sector workers (highest wages) are displaced first.
5. **Wage decline after displacement test:** Track a displaced knowledge worker through retraining and re-employment in physical sector. Verify wage drops from ~1.5x to ~0.85x base.
6. **Gini under AI test:** Run AI scenario. Verify Gini increases (inequality grows as high-wage workers lose jobs while remaining workers keep theirs).
7. **Hollowing-out test:** Verify wage_p90_p10 ratio increases under AI displacement (more spread).

**Validation criteria:**
- Baseline Gini: 0.30-0.40
- After 10 years of AI: Gini > 0.45, wage_p90_p10 > 5.0
- Bottom quintile income drops >40% under AI without policy intervention

---

### Task B6: Dashboard Updates

**Priority:** Moderate (can start during B2-B3, incrementally)
**Effort:** 3-4 days
**Files:** `dashboard/src/lib/econsim-api.ts`, `dashboard/src/components/EconSimCharts.tsx`, `dashboard/src/components/ExpandedCharts.tsx`, `src/econsim_server.jl`

#### B6.1: API Server Changes

**File: `src/econsim_server.jl`**

1. Add new param structs to `/api/params` endpoint: `SectorParams`, `AIAdoptionParams`, `PublicOwnershipParams`
2. Parse new structs from JSON in `/api/simulate` handler
3. Pass through to `run_simulation()`

#### B6.2: New Chart Groups

- **Sector dashboard tab:** Per-sector unemployment, wages, firm count, AI adoption
- **AI adoption charts:** Economy-wide adoption curve, per-sector adoption, AI capital stock
- **Public ownership charts:** Public vs private firm count, hours per worker, leisure index
- **UBI failure charts:** Tax revenue decomposition (stacked area), UBI funding gap, required tax rate, debt trajectory
- **Inequality charts:** Gini coefficient, wage P90/P10, quintile income shares

#### B6.3: Scenario Presets

Add scenario preset buttons to the dashboard:
- "Baseline" — all features disabled
- "AI Displacement" — sectors + AI adoption enabled
- "AI + UBI" — sectors + AI + UBI policy
- "AI + Public Ownership" — sectors + AI + public ownership policy
- "AI + No Intervention" — sectors + AI, no policy (to show the crash)

---

### Dependency Graph and Parallelization

```
B1 (Sectors) ─────────────┬──────────── B2 (AI Adoption) ──── B3 (Public Ownership)
                           │                    │
                           │                    │
B4a (Tax Decomposition) ───┘                    │
     (can start now)                            │
                                                │
B4b (D5 Markup Competition) ────────────────────┘
     (needs B1 + B2)

B5 (Wage Polarization) ───── depends on B1 only

B6 (Dashboard) ───── can start anytime, incrementally
```

**Critical path:** B1 → B2 → B3 (serial, each depends on previous)
**Parallel work:**
- B4a (tax metrics) can start immediately (no dependencies on sectors/AI)
- B5 (wage polarization) can start as soon as B1 is done (parallel with B2)
- B6 (dashboard) can start anytime, add features as they become available
- B4b (D5 markup competition) needs B1 + B2 done

**Recommended execution order:**
1. **Week 1:** B1 (sectors) + B4a (tax decomposition metrics) in parallel
2. **Week 2:** B2 (AI adoption) + B5 (wage polarization) in parallel
3. **Week 3:** B3 (public ownership) + B4b (D5 markup competition)
4. **Week 4:** B6 (dashboard) + integration testing + scenario tuning

---

### Integration Test Strategy

After all B tasks are complete, run these integration tests:

**New file: `test/test_scenario_comparison.jl`**

1. **Three-scenario comparison:** Run baseline, AI-only, AI+UBI, AI+public-ownership for 240 months (20 years) with seed=42. Verify:
   - Baseline: all success criteria pass (stable economy)
   - AI-only: unemployment >25%, GDP decline >30%, demand spiral visible
   - AI+UBI: initially helps, then debt explodes, eventually worse than AI-only
   - AI+public-ownership: unemployment stays <10%, GDP decline <15%, sustainable

2. **Narrative coherence test:** Verify the STORY makes sense:
   - Knowledge workers displaced first (highest wages, most susceptible)
   - Demand spiral spreads to other sectors (physical-service unemployment also rises)
   - UBI temporarily stabilizes demand but tax base erodes → unsustainable debt
   - Public ownership prevents unemployment while reducing hours → sustainable

3. **Accounting invariant test:** Across all scenarios, verify:
   - Money conservation: total money in = total money out each period
   - Employment identity: employed + unemployed = total households
   - Bank balance sheet: assets = liabilities + equity (within tolerance)

---

## Phase C: Polish & Integration

**Goal:** Make the scenarios page tell the story with live simulations, clean up remaining technical debt.
**Estimated effort:** 1-2 weeks
**Depends on:** Phase B completion (all scenario features implemented)
**Status:** COMPLETED

### Current State (Post-Phase B)

- **step.jl:** 1,499 lines (grew from Phase B additions). Header documents all phases correctly.
- **scenario_simulation.jl:** 198 lines (consolidated in Phase A, no longer duplicated).
- **Scenarios page:** 1,042-line static explainer (`dashboard/src/app/scenarios/page.tsx`) with three tabs (Baseline, UBI, Public Ownership), Mermaid diagrams, timelines, stat boxes. Has chart placeholder divs saying "Interactive simulation chart coming soon."
- **PhaseB_Charts.tsx:** 205 lines. Charts exist for: AI adoption, public ownership, tax decomposition, UBI funding gap, labor share/Gini, wage distribution.
- **EconSimCharts + ExpandedCharts + FullCharts:** ~1,700 lines total. Cover most core metrics including GDP, unemployment, inflation, wages, profits, banking, housing, wealth, government fiscal.
- **Uncharted metrics:** Per-sector breakdowns (sector_unemployment, sector_avg_wage, sector_firm_count, sector_employment, sector_ai_adoption) — the most narratively critical metrics for showing differential AI impact.
- **Root scripts:** 3 remaining (diagnose_session10.jl, diagnose_session11.jl, test_scratch.jl), down from 17.
- **Defensive clamps:** 4 remain in step.jl (lines 843-845 for firms, line 1114 for households).

---

### Task C1: Wire live simulations into scenarios page
**Priority:** Critical — highest user-facing impact
**Effort:** 12-16 hours
**Files:** `dashboard/src/app/scenarios/page.tsx`, `dashboard/src/lib/econsim-api.ts`, `dashboard/src/components/PhaseB_Charts.tsx`

The scenarios page already has the narrative structure and chart placeholders. Wire it to actually run simulations and display results.

#### C1.1: API Client — Scenario Presets

**File: `dashboard/src/lib/econsim-api.ts`**

Add preset parameter bundles that match the three scenario tabs:

```typescript
export const SCENARIO_PRESETS = {
  baseline: {
    // Sectors + AI enabled, NO policy intervention
    sector_params: { enabled: true, sectors: DEFAULT_AI_SECTORS },
    ai_params: { enabled: true, start_period: 60 },
    // No public ownership, no UBI
  },
  ubi: {
    // Same AI displacement + UBI policy
    sector_params: { enabled: true, sectors: DEFAULT_AI_SECTORS },
    ai_params: { enabled: true, start_period: 60 },
    // UBI activated (via scenario config or direct params)
  },
  public: {
    // Same AI displacement + public ownership policy
    sector_params: { enabled: true, sectors: DEFAULT_AI_SECTORS },
    ai_params: { enabled: true, start_period: 60 },
    po_params: { enabled: true },
  },
};
```

Add a `runScenarioComparison()` function that fires 3 parallel `/api/simulate` requests.

#### C1.2: Scenarios Page — Replace Placeholders with Live Charts

**File: `dashboard/src/app/scenarios/page.tsx`**

Each tab's chart placeholder (`"Interactive simulation chart coming soon"`) gets replaced with actual charts. Per tab:

**Baseline tab:**
- Unemployment trajectory (shows the death spiral)
- GDP trajectory (shows aggregate demand destruction)
- Sector unemployment comparison (knowledge vs physical — THE key chart)

**UBI tab:**
- Same unemployment/GDP charts overlaid with UBI scenario line
- Tax revenue decomposition (stacked area showing income tax collapse)
- UBI funding gap chart (shows when gap opens and required corp tax rate exceeds 100%)
- Debt/GDP trajectory (shows unsustainable growth)

**Public Ownership tab:**
- Same unemployment/GDP overlaid with public ownership line
- Hours per worker chart (shows gradual reduction)
- Public vs private firm count
- Leisure index

**All tabs share a comparison overlay:**
- 3-line unemployment comparison (baseline red, UBI amber, public green)
- 3-line GDP comparison
- Summary stat boxes populated with actual simulation results (replacing placeholder values)

#### C1.3: Loading State & Caching

- Show loading spinners while simulations run (3 parallel API calls)
- Cache results in React state so tab switching doesn't re-trigger simulations
- "Re-run" button to re-simulate with different seed
- Optional: let user adjust simulation length (default 240 months = 20 years)

#### C1.4: Replace Placeholder Stats

The current stat boxes show hardcoded values ("40-50%*", "-50%", etc.). Replace with actual simulation results:
```typescript
// BaselineTab
<StatBox label="Peak Unemployment" value={`${peakUnemployment.toFixed(0)}%`} />
<StatBox label="GDP Change" value={`${gdpChange.toFixed(0)}%`} />
```

**Validation:** Run the page, verify all three tabs show distinct chart trajectories that match the narrative. Baseline should show crash, UBI should show temporary stabilization then debt explosion, public ownership should show stability with reduced hours.

**Test:** Visual inspection + verify the API returns distinct time series for each preset.

---

### Task C2: Add per-sector charts
**Priority:** High — these tell the core AI displacement story
**Effort:** 4-6 hours
**Files:** `dashboard/src/components/PhaseB_Charts.tsx` (or new `SectorCharts.tsx`)

The per-sector metrics are the most narratively important uncharted data. They show WHY unemployment spikes — knowledge workers displaced first while physical sector initially holds steady, then the demand spiral spreads.

#### C2.1: Sector Unemployment Comparison Chart

Multi-line chart showing unemployment rate per sector over time:
- Knowledge sector (red) — spikes first and highest
- Physical sector (blue) — stays low initially, then rises from demand spiral
- Hybrid sector (amber) — middle ground
- AI-native sector (purple) — stays very low (these firms are born automated)
- Economy-wide average (white dashed)

Data comes from `sector_names[]` and `sector_unemployment[]` arrays in StepMetrics.

#### C2.2: Sector Employment Chart

Stacked area chart showing how total employment is distributed across sectors over time. Shows knowledge sector employment shrinking while physical service grows (as retrained workers move).

#### C2.3: Sector Wage Chart

Multi-line chart showing average wage per sector. Shows knowledge-sector wage premium disappearing as those workers get displaced and retrain into lower-wage sectors.

#### C2.4: Sector AI Adoption Chart

Multi-line chart showing AI adoption rate per sector. Knowledge sector races to 100%, physical barely moves, hybrid somewhere between.

**Where these appear:**
- Embed key sector charts (C2.1, C2.4) in the scenarios page tabs (C1)
- Also make them available on the main `/simulate` page for detailed exploration

**Validation:** Run with sectors + AI enabled. Knowledge sector unemployment should visibly spike before physical sector. Sector adoption rates should match susceptibility ordering.

---

### Task C3: Extract step.jl sub-functions
**Priority:** Moderate
**Effort:** 2-3 hours
**File:** `src/econsim/step.jl` (currently 1,499 lines)

Extract 2 clearly repeated/complex blocks:

1. **`distribute_produced_to_order_demand!(active_firms, spending_amount)`** — The "produced to order" pattern is copy-pasted 3 times (investment at line ~774, government procurement at line ~799, housing maintenance at line ~822). Each is an identical loop: compute `total_capacity`, iterate firms, compute `firm_share`, add to `sales` and `revenue`. Extract into one function called 3 times. Saves ~40 lines.

2. **`manage_bank_health!(cbank, govt, fiscal_params)`** — Bank health management (lines 1218-1274) is a self-contained block: emergency recapitalization, proactive maintenance, bad debt forgiveness, reserve injection. 55 lines with clear inputs/outputs. Good extraction candidate.

Skip COLA extraction — it's already compact (~20 lines) and the context-dependent comments are more valuable inline.

**Validation:** Run `julia --project=. test/runtests.jl`. Output must be bit-identical with same seed before and after extraction. Run 5-seed stability check.

---

### Task C4: Investigate defensive clamps
**Priority:** Moderate
**Effort:** 1-2 hours
**File:** `src/econsim/step.jl`

4 defensive clamps remain (down from 8 originally — some were removed or parameterized in Phase A):

```julia
# Line 843-845 (after adding revenue to firm cash):
firm.cash = clamp(firm.cash, -1e9, 1e9)
firm.inventory = clamp(firm.inventory, 0.0, 1e6)
firm.revenue = clamp(firm.revenue, 0.0, 1e6)

# Line 1114 (after distributing UI benefits):
h.wealth = clamp(h.wealth, 0.0, 1e6)
```

**Action:**
1. Add temporary logging: `if value != clamped_value; @warn "Clamp fired" ...; end`
2. Run 5-seed baseline (240 months each) + 5-seed AI scenario (240 months each)
3. If clamps never fire: remove them entirely
4. If clamps fire: investigate root cause, fix it, then remove clamp
5. The `firm.markup` clamp at line 288 is fine — that's a legitimate bounds enforcement via `PricingParams.min_markup/max_markup`, not a defensive hack

**Validation:** Run full test suite after changes. Run 5-seed stability.

---

### Task C5: Clean up repo structure
**Priority:** Low
**Effort:** 30 minutes

3 ad-hoc scripts remain at repo root (down from 17 — most were cleaned up in commit f34167b):
- `diagnose_session10.jl` (615 lines) — diagnostic from calibration sessions
- `diagnose_session11.jl` (724 lines) — diagnostic from calibration sessions
- `test_scratch.jl` — scratch test file (untracked)

**Action:**
1. Move `diagnose_session*.jl` to `scripts/diagnostics/`
2. Delete `test_scratch.jl` (untracked, scratch work)
3. Check `.archive/` directory — contains `planning/`, `runs/`, `src/` subdirs. If `src/` is the old BeforeIT code (fully superseded), delete it. Move `planning/` to `docs/archive/` if any docs have historical value, otherwise delete.

---

### Task C6: Update documentation
**Priority:** Low
**Effort:** 2-3 hours
**Files:** `docs/PARAMETERS.md`, `docs/SUCCESS_CRITERIA.md`

**Partially done already:**
- `CLAUDE.md` header was already updated in Phase B to document all 27+ phases
- `step.jl` header (lines 29-56) already lists all phases accurately

**Still needed:**
- **PARAMETERS.md:** Add docs for Phase B parameter structs: `SectorParams`, `SectorConfig`, `AIAdoptionParams`, `PublicOwnershipParams`. Add docs for Phase A structs: `FiscalPolicyParams`, `ProductionParams`, `LaborMarketParams`. Current doc only covers original structs.
- **SUCCESS_CRITERIA.md:** Add "Model Status" section showing which criteria are met vs not. Add actual values next to targets. Document new Phase B success criteria (scenario comparison targets).

---

### Dependency Graph

```
C1 (Live Scenarios) ──── C2 (Sector Charts) feeds into C1
       │
       └── These two are the main deliverables

C3 (step.jl extraction) ── independent, can parallel with C1
C4 (defensive clamps)   ── independent, can parallel with C1
C5 (repo cleanup)        ── independent, 30 min task
C6 (documentation)       ── should happen last (documents final state)
```

**Recommended execution order:**
1. **C2** (sector charts) first — C1 needs these components
2. **C1** (live scenarios page) — the main deliverable, uses C2 charts
3. **C3 + C4** in parallel — code quality tasks
4. **C5** — quick cleanup
5. **C6** — last, documents the final state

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

### D5: Markup mean-reversion vs profit erosion — RESOLVED
**Resolution (in Phase B):** Keep mean-reversion for baseline stability, but make the reversion TARGET responsive to sector-level AI adoption intensity. Two new `PricingParams` fields: `competition_markup_floor` (default 0.02) and `markup_target_competition_sensitivity` (default 0.5). When AI adoption is high in a sector, the markup target drops toward the floor, allowing profit erosion without breaking baseline stability. See Phase B Design Principles and B4 for full details.

---

## Success Criteria

### Phase A Done When:
- [x] All ~34 magic numbers extracted to named params in structs
- [x] Scenario duplication eliminated (scenario_simulation.jl 198 lines, delegates to config/scenarios.jl)
- [x] All param structs exposed via API
- [x] All existing tests updated to reflect current behavior
- [x] Regression tests exist for bug fixes 15-35
- [x] step.jl header documents all 27 phases

### Phase B Done When:
- [x] Baseline runs stable with sectoral heterogeneity (all success criteria pass)
- [x] AI displacement scenario shows differential impact by sector
- [x] Public ownership scenario shows firms running at cost with reduced hours
- [x] UBI scenario shows funding gap and debt trajectory
- [x] Three scenarios produce visually distinct, narratively compelling results

### Phase C Done When:
- [x] Scenarios page runs live simulations and displays results in charts (C1)
- [x] Per-sector charts show differential AI impact (knowledge vs physical) (C2)
- [x] step.jl sub-functions extracted (distribute_produced_to_order_demand!, manage_bank_health!) (C3)
- [x] Defensive clamps investigated — all 4 never fire across 10 seeds; removed (C4)
- [x] No scripts at repo root, diagnostics moved to scripts/diagnostics/ (C5)
- [x] Parameter docs cover all Phase A + Phase B + Phase C structs (C6)

---

## Parallel Execution Notes

Many Phase A tasks can run in parallel:
- **A1** (magic numbers) and **A4** (stale tests) are independent
- **A2** (scenario consolidation) is independent of A1
- **A5** (new regression tests) depends on A1 completion (test against new param defaults)
- **A6** and **A7** are quick and independent of everything

Phase B tasks have dependencies:
- **B1** (sectors) must come first — B2, B3, B5 all depend on it
- **B2** (AI adoption) depends on B1 (needs sector infrastructure for differential adoption)
- **B3** (public ownership) depends on B2 (nationalization targets AI-adopted firms)
- **B4a** (tax decomposition metrics) can parallel with B1 (independent metrics work)
- **B4b** (UBI failure scenarios) depends on B2 + B3 (needs AI adoption + public ownership as comparison)
- **B5** (wage polarization) depends on B2 (needs AI adoption for skill premium tracking)
- **B6** (dashboard) depends on all B1-B5 (charts for new features)

Phase C can overlap with Phase B:
- **C1** (step.jl refactor) can happen anytime after A1
- **C2** (dashboard) can start during B, incrementally adding scenario support
- **C5** (repo cleanup) and **C6** (docs) can happen anytime
