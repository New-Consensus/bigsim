# Parameter Metadata System — Full Specification

**Status:** Draft  
**Author:** Evan + Zack  
**Date:** 2026-02-25  
**Replaces:** `docs/registry/data/parameters.yaml` (old auto-generated registry)

---

## 1. Problem Statement

The BeforeIT-Sim economic simulator has 376 parameters across 25 structs, plus 49 rules, 37 flows, 21 invariants, 26 evidence records, and 12 entities. Right now, information about these is scattered:

- **Parameter defaults** live in Julia `@kwdef` structs across 6+ files
- **Metadata** lives in `docs/registry/data/parameters.yaml` (mostly auto-generated, low quality)
- **Evidence** lives in `docs/registry/data/evidence.yaml` (26 records, incomplete)
- **Audit reports** live in `docs/meta_loop/audits/params/` (37 done, 339 remaining)
- **Success criteria** live in `docs/realism_scorecard/data/anchor_metrics.yaml` and `path_metrics.yaml`
- **Docstrings** live in the Julia source (some rich, most skeletal)

There is no single place where you can look up a parameter and find: what it is, why it's set to this value, what the 1986 and 2025 real-world values are, what the acceptable range is, and how it connects to rules and invariants.

**This spec defines a unified system where all of that lives in one place per struct.**

---

## 2. Design Principles

1. **One file per struct, one directory for everything.** All parameter metadata lives in `config/param_metadata/`. You never have to search the codebase.

2. **Human-readable AND machine-readable.** YAML with rich commentary. Humans read the descriptions; scripts parse the values and ranges.

3. **No duplication.** The YAML is the single source of truth for parameter documentation. Julia structs keep their defaults (code needs them) but docstrings just point to the YAML.

4. **Every parameter is classified.** Each parameter has a `class` that determines what metadata it needs and how it's validated.

5. **Real-world grounded.** Every non-knob parameter cites specific data sources with years and values. No "approximately X%" without a citation.

6. **Testable.** A validation script can load all YAML files and check simulation output against the declared ranges, schedules, and tolerances.

---

## 3. Parameter Classes

Every parameter belongs to exactly one class. The class determines what fields are required.

### 3.1 `initial_condition`

**What it is:** Set to the real-world 1986 value at simulation start, then evolves endogenously. We don't control it after initialization — the simulation's internal dynamics take over.

**Examples:** `base_wage`, `initial_wealth`, `init_employment_rate`, `init_debt_multiplier`

**What we need to know:**
- The exact 1986 real-world value (one number, no range)
- The 2025 real-world value as a real-terms index relative to 1986
- The historical range (min/max that actually occurred 1986–2025, as ratios of 1986 value, in real terms)
- The tolerance (how far outside the historical range the sim can go)

**Validation:** After a 40-year run, check that the simulated value (deflated by the sim's own inflation) falls within `[historical_min - tolerance, historical_max + tolerance]` × `value_1986`.

### 3.2 `fixed_exogenous`

**What it is:** A behavioral constant or institutional parameter that we impose on the simulation. It does not change during the run. It represents something about how the economy works that is roughly constant over the 40-year period.

**Examples:** `wage_adjustment_speed`, `downward_stickiness`, `reservation_premium`, `max_layoff_rate`

**What we need to know:**
- The value (one number)
- Why this value (evidence or calibration rationale)
- Whether it could reasonably be different (sensitivity notes)

**Validation:** The simulation uses exactly this value throughout. Validation is indirect — we check that macro outcomes are realistic, which validates the parameter choices collectively.

### 3.3 `time_varying_exogenous`

**What it is:** Something we impose on the simulation that changed over the 40-year period due to policy, legislation, or secular trends. We provide a schedule of values at key dates; the simulation interpolates between them.

**Examples:** `min_wage` (changed by legislation 7 times), tax rates (changed by major tax bills), regulatory parameters (stock buyback rules, banking regulations), technology adoption curves

**What we need to know:**
- A schedule of `{date: value}` keyframes
- The interpolation method (`step` for policy changes, `linear` for gradual trends)
- Sources for each keyframe value

**Validation:** At any point during the simulation, the parameter should equal the interpolated schedule value. This is a code-correctness check, not a calibration check.

**Current sim support:** The simulation does not yet support time-varying parameters natively. The regime system (`config/regimes/*.yaml`) handles discrete shocks but not smooth parameter evolution. Building this capability is a future engineering task. The YAML spec captures what we WANT so that the engineering work has a clear target.

### 3.4 `simulation_knob`

**What it is:** A pure modeling parameter with no direct real-world analog. It controls simulation mechanics — smoothing, interpolation, damping, caps, thresholds for numerical stability.

**Examples:** `demand_pressure_cap`, `cola_scaling_coefficient`, `feasibility_feedback_gain`, `expected_demand_adjustment_cap`

**What we need to know:**
- The value
- What it does mechanically
- How it was calibrated (what behavior it produces, what breaks if it's too high/low)

**Validation:** No direct real-world validation. Validated indirectly through macro outcome realism and stability testing.

---

## 4. YAML Schema

### 4.1 File Organization

```
config/param_metadata/
  README.md                          # This spec (or a pointer to it)
  economy_params.yaml                # EconomyParams (17 fields)
  wage_params.yaml                   # WageParams (15 fields)
  sector_params.yaml                 # SectorParams (42 fields)
  labor_force_params.yaml            # LaborForceParams (17 fields)
  job_search_params.yaml             # JobSearchParams (10 fields)
  inventory_params.yaml              # InventoryParams (12 fields)
  market_params.yaml                 # MarketParams (7 fields)
  credit_params.yaml                 # CreditParams (7 fields)
  investment_params.yaml             # InvestmentParams (12 fields)
  productivity_params.yaml           # ProductivityParams (3 fields)
  pricing_params.yaml                # PricingParams (13 fields)
  firm_dynamics_params.yaml          # FirmDynamicsParams (20 fields)
  firm_debt_params.yaml              # FirmDebtParams (7 fields)
  housing_params.yaml                # HousingParams (7 fields)
  housing_market_params.yaml         # HousingMarketParams (28 fields)
  fiscal_labor_stabilizer_params.yaml  # FiscalLaborStabilizerParams (35 fields)
  transfer_params.yaml               # TransferParams (15 fields)
  nonprofit_params.yaml              # NonprofitParams (7 fields)
  fed_params.yaml                    # FedParams (15 fields)
  qe_params.yaml                     # QEParams (8 fields)
  banking_params.yaml                # BankingParams (13 fields)
  bailout_params.yaml                # BailoutParams (12 fields)
  foreclosure_params.yaml            # ForeclosureParams (4 fields)
  stimulus_params.yaml               # StimulusParams (30 fields)
  stock_market_params.yaml           # StockMarketParams (20 fields)
```

**25 files, 376 parameters total.**

### 4.2 File-Level Fields

Each YAML file starts with struct-level metadata:

```yaml
# Top-level: about the struct itself
struct: WageParams
source_file: src/econsim/types/economy.jl
runtime_key: wage_params          # how it's accessed at runtime
description: >
  Parameters controlling wage dynamics and labor market adjustment.
  Wages are the primary transmission channel between labor markets
  and consumer demand — getting these right is critical for realistic
  inflation, inequality, and business cycle behavior.

# List of all parameters in this struct
parameters:
  base_wage:
    ...
  min_wage:
    ...
```

### 4.3 Parameter-Level Fields — By Class

#### `initial_condition`

```yaml
  base_wage:
    # === Identity ===
    type: Float64
    default: 1961.0
    class: initial_condition
    units: usd_per_month

    # === 1986 Anchor ===
    value_1986: 1961.0
    value_1986_note: >
      Census P60-159: 1986 median household income $23,530/yr ÷ 12 = $1,960.83,
      rounded to $1,961. Alternative estimates: CPS ASEC gives $24,897 for 1986
      which would be $2,075/mo — we use the lower, more conservative figure from
      the dedicated income report.

    # === 2025 Target (real-terms index) ===
    real_index_2025: 1.14
    real_index_2025_note: >
      2024 nominal median HH income ~$80,610 (Census ACS preliminary).
      CPI-U adjustment factor 1986→2024: ~2.84.
      Real 2024 value in 1986 dollars: $80,610 / 2.84 ≈ $28,385/yr = $2,365/mo.
      Index: $2,365 / $1,961 = 1.206.
      NOTE: To compare against simulation output, divide the sim's year-40
      nominal value by the sim's own cumulative price index, then divide by
      value_1986. The result should be near real_index_2025.

    # === Historical Range (ratios of value_1986, real terms) ===
    historical_range: [0.95, 1.21]
    historical_range_note: >
      Real median HH income (in 1986 dollars) ranged from a low of ~$22,300
      in the early 1990s recession (0.95× of 1986) to a peak of ~$28,400
      in 2019 (1.21× of 1986). The overall trajectory was: flat 1986-1995,
      rising 1995-2000, flat 2000-2012, rising 2012-2019, dip 2020, recovery.
      Source: FRED MEHOINUSA672N deflated by CPI-U-RS.

    # === Tolerance ===
    tolerance: 0.10
    tolerance_note: >
      Accept simulation values up to 10% of the 1986 value beyond historical
      extremes. This means the full acceptable band (in real 1986 terms) is:
      [0.95 - 0.10, 1.21 + 0.10] = [0.85, 1.31] × value_1986.
      The tolerance accounts for stochastic variation across seeds and the
      fact that our sim is not calibrated to match every business cycle.

    # === Human Explanation ===
    description: >
      The baseline "normal" wage level in the economy. Used as a reference
      point when calculating average wages and as a fallback when no one is
      employed. This is an initial condition — set to 1986 levels at sim
      start, then wages grow endogenously through COLA, job switching, and
      labor market dynamics. After 40 years, real wages should have grown
      modestly (~14-21%), matching the sluggish real wage growth that
      characterized the post-1986 US economy.

    impact: >
      If too high: economy starts overheated — inflation overshoots from
      day 1 and firms struggle with labor costs.
      If too low: economy starts depressed with weak consumer demand and
      unrealistically low living standards.

    # === Sources ===
    sources:
      - "U.S. Census Bureau (1988). Money Income of Households, Families, and Persons in the U.S.: 1986 (P60-159)"
      - "U.S. Census Bureau ACS (2024). Median Household Income, preliminary"
      - "FRED series MEHOINUSA672N — Real Median Household Income"
      - "BLS CPI-U-RS for historical deflation"

    # === Cross-References ===
    linked_rules:
      - rule.backbone.wage_labor_phase
    linked_invariants:
      - inv.labor.metrics.unemployment_consistency
    linked_flows:
      - flow.firm_to_household.wage

    # === Audit Status ===
    last_audited: "2026-02-24"
    verdict: "🟡"   # 🟢 correct | 🟡 roughly right | 🔴 wrong
    audit_note: >
      Value was recently corrected from 2075.0 to 1961.0 based on
      Census P60-159 data. The 2075 value used a less reliable source.
```

#### `fixed_exogenous`

```yaml
  downward_stickiness:
    # === Identity ===
    type: Float64
    default: 0.70
    class: fixed_exogenous
    units: dimensionless

    # === Value ===
    value: 0.70
    value_note: >
      Wages fall at 30% the speed they rise. Based on Bewley (1999) finding
      that employers strongly prefer layoffs to pay cuts, and Schmitt-Grohé
      & Uribe (2012) showing only ~2.5% of workers experience nominal wage
      reductions in any given year. The 0.70 stickiness factor means that
      if market conditions call for a 10% wage cut, only 3% actually happens.

    # === Human Explanation ===
    description: >
      Controls asymmetry between upward and downward wage adjustment.
      In real economies, wages are famously "sticky downward" — firms
      would rather fire people than cut everyone's pay. This parameter
      captures that asymmetry.

    impact: >
      If too high (close to 1.0): wages almost never fall, creating
      persistent unemployment during downturns as firms lay off instead.
      If too low (close to 0.0): wages adjust symmetrically, which is
      unrealistic but prevents layoff cascades.

    sensitivity: >
      This is a high-leverage parameter. Small changes (0.6 vs 0.8)
      significantly affect recession depth and recovery speed. Has been
      tested at 0.5, 0.7, and 0.9 — 0.7 produces the most realistic
      business cycle dynamics.

    # === Sources ===
    sources:
      - "Bewley, T. (1999). Why Wages Don't Fall During a Recession. Harvard University Press."
      - "Schmitt-Grohé, S. & Uribe, M. (2012). 'Managing Currency Pegs.' American Economic Review."

    # === Cross-References ===
    linked_rules:
      - rule.backbone.wage_labor_phase
      - rule.labor.cola_floor
    linked_invariants: []
    linked_flows: []

    # === Audit Status ===
    last_audited: null
    verdict: null
```

#### `time_varying_exogenous`

```yaml
  min_wage:
    # === Identity ===
    type: Float64
    default: 559.45       # 1986 starting value (used if schedule not loaded)
    class: time_varying_exogenous
    units: usd_per_month

    # === Schedule ===
    interpolation: step   # step | linear
    schedule:
      # date: value — each entry is a policy change
      "1986-01": 559.45    # $3.35/hr × 167 hrs/mo (since 1981)
      "1990-04": 634.60    # Fair Labor Standards Amendments: $3.80/hr
      "1991-04": 709.75    # Second stage increase: $4.25/hr
      "1996-10": 793.25    # Small Business Job Protection Act: $4.75/hr
      "1997-09": 860.05    # Second stage: $5.15/hr
      "2007-07": 977.45    # Fair Minimum Wage Act: $5.85/hr
      "2008-07": 1094.85   # Second stage: $6.55/hr
      "2009-07": 1211.75   # Third stage: $7.25/hr (STILL CURRENT as of 2025!)

    schedule_note: >
      The federal minimum wage has been frozen at $7.25/hr since July 2009 —
      the longest period without an increase since the minimum wage was created
      in 1938. In real terms, the minimum wage has lost ~30% of its purchasing
      power since 2009. Many states have higher minimums (e.g., California
      $16.00/hr in 2024) but we model the federal floor as the universal
      parameter. State-level variation could be a future enhancement.

      Step interpolation is correct because minimum wage changes are discrete
      legislative events — the rate jumps on the effective date.

    # === Human Explanation ===
    description: >
      Legal wage floor. No firm in the simulation can pay less than this.
      The 16-year freeze from 2009 to present is one of the most significant
      features of the modern US labor market — it means the real floor on
      wages has been steadily eroding while nominal wages at the top grew.

    impact: >
      Primarily affects low-wage workers and the bottom of the wage
      distribution. Too high creates unemployment among marginal workers.
      Too low allows poverty wages and compresses the wage floor toward
      zero in real terms. The freeze since 2009 is a key driver of
      increased wage inequality in the simulation.

    # === Sources ===
    sources:
      - "U.S. Department of Labor, Wage and Hour Division. History of Federal Minimum Wage Rates Under the FLSA, 1938-2009"
      - "Congressional Research Service. 'The Federal Minimum Wage: In Brief' (2024)"
      - "BLS CPI-U for purchasing power calculations"

    # === Cross-References ===
    linked_rules:
      - rule.backbone.wage_labor_phase
      - rule.labor.cola_floor
    linked_invariants: []
    linked_flows:
      - flow.firm_to_household.wage

    # === Audit Status ===
    last_audited: null
    verdict: null
```

#### `simulation_knob`

```yaml
  cola_scaling_coefficient:
    # === Identity ===
    type: Float64
    default: 0.70
    class: simulation_knob
    units: dimensionless

    # === Value ===
    value: 0.70
    calibration_note: >
      Controls the shape of the COLA interpolation curve between the
      scaling threshold (4.5% unemployment) and the severe slack threshold
      (10% unemployment). At 0.70, the curve is slightly concave — COLA
      drops faster as unemployment first rises above NAIRU, then levels
      off. Tested at 0.5, 0.7, and 0.9. Lower values make COLA too
      responsive to unemployment; higher values make it too rigid.

    # === Human Explanation ===
    description: >
      A tuning knob for how quickly the institutional wage floor (COLA)
      fades as unemployment rises. No direct real-world measurement —
      this is calibrated to produce realistic wage-inflation dynamics
      across the business cycle.

    impact: >
      If too high: COLA stays strong even during recessions, creating
      unrealistic wage-price spirals when the economy is weak.
      If too low: COLA disappears at the first sign of slack, making
      wages too flexible downward (unrealistic).

    # === Sources ===
    sources: []    # No real-world sources for simulation knobs

    # === Cross-References ===
    linked_rules:
      - rule.labor.cola_floor
    linked_invariants: []
    linked_flows: []

    # === Audit Status ===
    last_audited: null
    verdict: null
```

---

## 5. Beyond Parameters: Rules, Flows, Invariants, Evidence, Entities

The parameter metadata system is the most urgent need, but the same "one place for everything" principle should eventually apply to the other registry objects. Here's how they fit:

### 5.1 Rules (49 in current registry)

**What they are:** The simulation logic — each rule is a function that runs every time step. Rules read parameters, read entity state, compute updates, and write new state.

**Current location:** `docs/registry/data/rules.yaml`

**What each rule needs:**
```yaml
rules:
  - id: rule.backbone.wage_labor_phase
    function_path: src/econsim/step_phases.jl::wage_and_labor_phase!
    phase: "Step 3-7 Wage & Labor"
    intent: >
      Set wages, process job search, execute hiring/firing, transition
      labor force states, and apply COLA floors.

    # Which parameters does this rule READ?
    reads_params:
      - wage_params.*
      - job_search_params.*
      - labor_force_params.*
      - economy_params.init_employment_rate

    # Which entity states does it MODIFY?
    modifies:
      - household.employment_status
      - household.employer_id
      - household.wage
      - firm.employees
      - firm.wage_offer

    # What are the expected causal directions?
    expected_directions:
      - "Higher unemployment → lower wage growth"
      - "Higher COLA threshold → more inflation persistence"
      - "Lower search probability → lower turnover → more wage stickiness"

    # What can go wrong?
    failure_modes:
      - "Wage-price spiral if COLA + adjustment speed too aggressive"
      - "Mass unemployment if hiring speed too low relative to firing"
      - "Labor force collapse if discouraged worker transitions too fast"

    # What invariants must hold after this rule runs?
    postconditions:
      - inv.labor.metrics.unemployment_consistency
      - inv.labor.state.employment_plus_unemployment_equals_labor_force

    description: >
      The wage and labor phase is the heart of the labor market. Each month:
      1. Firms set wage offers based on vacancy rates and market conditions
      2. Unemployed workers search for jobs (sampling firms, comparing offers)
      3. Employed workers occasionally search (on-the-job search)
      4. Firms hire from applicant pools, fire unprofitable workers
      5. Workers transition between employed/unemployed/discouraged/caregiver
      6. COLA floor applies institutional wage growth
      This is where most of the "is our labor market realistic?" question
      gets answered.
```

**Future location:** `config/rule_metadata/` or included in the param_metadata files where relevant.

### 5.2 Flows (37 in current registry)

**What they are:** Money movements between entities. Every dollar in the simulation flows through named channels — wages, taxes, transfers, purchases, debt service, dividends, etc.

**Current location:** `docs/registry/data/flows.yaml`

**What each flow needs:**
```yaml
flows:
  - id: flow.firm_to_household.wage
    source: entity.firm.*
    sink: entity.household.worker_household
    instrument: wage
    phase: "Step 3-7 Wage & Labor"

    # Conservation treatment
    conservation: redistribution   # redistribution | creation | destruction
    gdp_treatment: included        # included | excluded

    # Real-world scale
    annual_volume_1986: >
      Total US wage and salary disbursements 1986: ~$2.1 trillion
      (BEA NIPA Table 2.1, line 3)
    annual_volume_2025: >
      Total US wage and salary disbursements 2024: ~$12.1 trillion
      (BEA NIPA Table 2.1, line 3)

    description: >
      The largest single flow in the economy. Firms pay wages to their
      employees every month. This flow is the primary channel through
      which production creates household income, which then drives
      consumer demand. Conservation: every dollar paid as wages comes
      from firm revenue (redistribution, not money creation).

    linked_params:
      - wage_params.base_wage
      - wage_params.min_wage
      - sector_params.*_wage_mult
    linked_rules:
      - rule.backbone.wage_labor_phase
    linked_invariants:
      - inv.fiscal.stock_flow.government_channel_reconciliation
```

### 5.3 Invariants (21 in current registry)

**What they are:** Accounting identities and consistency constraints that must hold at all times. If an invariant is violated, something is fundamentally wrong with the simulation logic.

**Current location:** `docs/registry/data/invariants.yaml`

**These are already well-structured** and don't need the same overhaul as parameters. They should stay in their current format but gain cross-references to the new param_metadata files.

### 5.4 Evidence (26 in current registry)

**What they are:** Citations to real-world data that justify parameter values.

**Current location:** `docs/registry/data/evidence.yaml`

**Migration plan:** Evidence records are being absorbed into the parameter YAML files as `sources` and `*_note` fields. The separate evidence.yaml becomes redundant. Each parameter's YAML entry IS its evidence record.

### 5.5 Entities (12 in current registry)

**What they are:** The agents in the agent-based model — households, firms, banks, government, etc.

**Current location:** `docs/registry/data/entities.yaml`

**These are already well-structured** and don't need the same overhaul. They should gain cross-references to relevant param_metadata files.

---

## 6. Validation System

The YAML metadata enables automated validation at multiple levels:

### 6.1 Static Validation (no simulation needed)

A script reads all YAML files and checks:
- Every parameter in every Julia struct has a corresponding YAML entry
- Every YAML entry has all required fields for its class
- All `linked_rules`, `linked_invariants`, `linked_flows` reference existing IDs
- All `sources` are non-empty for non-knob parameters
- `value_1986` matches the Julia default for `initial_condition` params
- `value` matches the Julia default for `fixed_exogenous` and `simulation_knob` params
- Schedule entries are in chronological order for `time_varying_exogenous` params

### 6.2 Runtime Validation (after simulation)

A script runs the simulation and checks:
- **Initial conditions:** At year 40, compute `real_simulated = nominal_value / sim_cumulative_inflation`. Then compute `real_index = real_simulated / value_1986`. Check that `real_index` falls within `[historical_range[0] - tolerance, historical_range[1] + tolerance]`.
- **Time-varying exogenous:** At each time step, check that the parameter value matches the interpolated schedule (code correctness check).
- **Macro outcomes:** The existing anchor_metrics.yaml and path_metrics.yaml checks still run, but now the param_metadata provides the evidence chain for WHY those outcomes should hold.

### 6.3 Audit Validation (quality check)

A script checks audit completeness:
- How many parameters have `verdict: null` (unaudited)?
- How many are 🔴 (known wrong, needs fix)?
- When was each parameter last audited?
- Coverage report by struct.

---

## 7. Migration Plan

### Phase 1: Generate Skeleton YAML Files
- Script extracts all 376 parameters from Julia structs
- Creates 25 YAML files with `type`, `default`, `units` auto-populated
- `class`, `value_1986`, `description`, etc. set to `null` (to be filled by audit)

### Phase 2: Migrate Existing Audit Reports
- The 37 completed audit reports in `docs/meta_loop/audits/params/` contain real research
- A sub-agent migrates their content into the corresponding YAML entries
- The audit report files can then be archived

### Phase 3: Ralph Loop — Fill Remaining Parameters
- A Codex-powered ralph loop iterates through every `null` parameter
- For each parameter: research, classify, fill all fields, verify via web search
- Claude Opus 4.6 quality gate checks each one
- Target: all 376 parameters documented with evidence

### Phase 4: Wire Validation Scripts
- Build the static validation script (YAML ↔ Julia sync check)
- Build the runtime validation script (sim output ↔ YAML ranges)
- Add to CI

### Phase 5: Deprecate Old Registry
- `docs/registry/data/parameters.yaml` → archived
- `docs/registry/data/evidence.yaml` → absorbed into param_metadata
- Rules, flows, invariants, entities → kept but cross-referenced to param_metadata
- `docs/meta_loop/audits/params/` → archived (content migrated to YAML)

### Phase 6: Time-Varying Parameter Support
- Engineer the runtime interpolation system for `time_varying_exogenous` params
- Sim reads schedules from YAML at startup, interpolates per-step
- Validate that schedule-driven parameters track correctly

---

## 8. Struct Inventory

For reference, here are all 25 parameter structs and their field counts:

| Struct | Fields | Source File | Domain |
|--------|--------|-------------|--------|
| SectorParams | 42 | types/economy.jl | Labor/Firms |
| FiscalLaborStabilizerParams | 35 | types/economy.jl | Fiscal |
| StimulusParams | 30 | fiscal_stimulus.jl | Fiscal |
| HousingMarketParams | 28 | types/housing.jl | Housing |
| StockMarketParams | 20 | types/stock_market.jl | Finance |
| FirmDynamicsParams | 20 | types/economy.jl | Firms |
| EconomyParams | 17 | types/economy.jl | Core |
| LaborForceParams | 17 | types/economy.jl | Labor |
| WageParams | 15 | types/economy.jl | Labor |
| FedParams | 15 | types/federal_reserve.jl | Monetary |
| TransferParams | 15 | types/economy.jl | Fiscal |
| PricingParams | 13 | types/economy.jl | Pricing |
| BankingParams | 13 | types/banking_sector.jl | Finance |
| InvestmentParams | 12 | types/economy.jl | Firms |
| InventoryParams | 12 | types/economy.jl | Firms |
| BailoutParams | 12 | types/banking_sector.jl | Finance |
| JobSearchParams | 10 | types/economy.jl | Labor |
| QEParams | 8 | types/federal_reserve.jl | Monetary |
| CreditParams | 7 | types/economy.jl | Finance |
| FirmDebtParams | 7 | types/economy.jl | Finance |
| HousingParams | 7 | types/economy.jl | Housing |
| MarketParams | 7 | types/economy.jl | Pricing |
| NonprofitParams | 7 | types/economy.jl | Fiscal |
| ForeclosureParams | 4 | types/housing.jl | Housing |
| ProductivityParams | 3 | types/economy.jl | Firms |

**Total: 376 parameters across 25 structs.**

---

## 9. Open Questions

1. **Registry deprecation timing.** Some existing tests and scripts read `docs/registry/data/parameters.yaml`. Do we update them to read from `config/param_metadata/` immediately, or maintain backward compatibility during the transition?

2. **Cross-reference granularity.** Should every parameter list its `linked_rules`, or is struct-level linking sufficient? (Struct-level is simpler; param-level is more precise but requires more research.)

3. **Time-varying parameter runtime.** The sim currently has a regime system for discrete interventions. Should we extend it for smooth parameter schedules, or build a separate interpolation system?

4. **Parameter interaction documentation.** Some parameters interact strongly (e.g., `wage_adjustment_speed` × `downward_stickiness` together determine recession wage dynamics). Should we document key interactions, and where?

5. **Versioning.** When parameter values change due to new research, should we track the history? (`previous_values: [{value: 2075.0, changed: "2026-02-24", reason: "Census correction"}]`)

---

*This spec was developed collaboratively by Zack and Evan on 2026-02-25.  
It defines the target architecture for parameter governance in BeforeIT-Sim.  
Implementation begins with Phase 1 (skeleton generation) immediately.*
