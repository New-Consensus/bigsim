# BigSim Session Handoff — March 1, 2026

## What Happened Today

Zack and Kit had a long design session expanding the BigSim economic simulation model. Four major new entity systems were specified, a regime/event system was designed, and a critical architectural decision was made: **archive the Julia codebase and start fresh**.

---

## Key Decision: Archive Julia, Start Fresh

**The Julia codebase (58K lines, 25K core) is being archived.** Reasons:
- 3,600-line monolithic step_phases.jl with tangled phase logic
- 25 parameter structs, ~376 parameters passed as keyword args — no systematic organization
- 0/12 anchor gates ever passed despite 24 meta-loop iterations
- No separation between economic logic and implementation details
- No way to audit whether parameters are working correctly
- Model design has evolved far beyond what the Julia code supports

**What we KEEP from the Julia era:**
- The **parameter metadata YAML files** (`config/param_metadata/*.yaml`) — 25 files, ALL 376 parameters audited with real-world values, sources, historical ranges, verdicts. This is the primary work product.
- The **dashboard** (`dashboard/`) — Next.js app showing entities, parameters, flows, occupations, industries
- The **entity specification** (`docs/architecture/entity-specification.md`) — comprehensive data model
- The **calibration data** (`data/calibration/processed/`) — occupations, industries, industry-occupation mix CSVs
- The **design documents** (`docs/architecture/`) — specs created this session

**What gets archived:**
- All Julia source code (`src/econsim/`) — move to `.archive/julia-v1/`
- Scripts that run Julia code (`scripts/`)
- Meta-loop artifacts (`docs/meta_loop/`)

---

## Documents Created Today

### 1. Entity Spec Expansion v2
**File:** `docs/architecture/entity-spec-expansion-v2.md` (777 lines)

Four entity systems expanded for modeling the AI transition cascade:

#### Landlord/REIT (P2 → P1)
- Separate entity (not just a Household flag) with LandlordType enum: SmallIndividual, MidSize, Institutional, REIT
- Rent downward stickiness, vacancy tolerance, distress cascade mechanics
- Eviction → credit lockout pipeline
- Post-crisis institutional buying (owner-occupied → rental conversion)
- Calibration: 44M rental units; small landlords 51%, mid-size 26%, institutional 23%

#### MBS Pool (NEW, P1)
- Aggregate mortgage-backed securities entity
- Banks originate mortgages → sell to MBS pool → cash flows to holders (pension funds, Fed during QE)
- Agency share: 46% (1986) → 68% (2023)
- Default cascades from landlord/homeowner → MBS → pension fund losses

#### RetirementFund (replaces PensionFund, P1 expanded)
- RetirementFundType enum: PublicDB, PrivateDB, DC401k_Equity, DC401k_Balanced, DC401k_Bond, etc.
- DB→DC transition modeled: private DB 38% (1986) → 9% (2024)
- $44T in total US retirement assets
- 401(k) wealth effect amplifies bubbles and crashes
- Retirement delay after crashes clogs labor market
- 6 aggregate fund pools for v1

#### University/Education (P3 → P1)
- Universities as firm type with InstitutionType enum: CommunityCollege, Public4Year, Private4Year, ForProfit, GraduateSchool
- Student debt: $150B (1986) → $1.78T (2024)
- Degree friction: displaced knowledge workers resist physical labor jobs
- Counter-cyclical enrollment (recession → more enrollment, especially for-profit)
- Occupation-education mapping for job requirements

#### Gig Economy (P3 → P2)
- Flags on Individual (EmploymentType enum), not separate entity
- Platform availability ramps: 0.05 (pre-2010) → 1.0 (post-2020)
- Shock absorber: displaced workers earn 50-70% of prior wage immediately
- Gig saturation: more workers → lower per-worker earnings

#### New Flows (26-38)
13 new money flows connecting the expanded entities.

### 2. Regime & Event System
**File:** `docs/architecture/regime-event-system.md` (1004 lines)

#### Three-Category Event Model
1. Policy/Institutional Changes (always exogenous) — tax law, trade agreements, deregulation
2. Crises & Bubbles (hybrid — seedable + emergent) — set conditions, let model dynamics amplify
3. Structural Trends (gradual parameter shifts) — buyback rise, union decline, etc.

#### Toggle System
Every event has a mode: Enabled / Disabled / Seeded / Modified / Emergent
- Enables counterfactual analysis by toggling individual events

#### New Structural Mechanisms (6 new)
- Stock buybacks: 0% (1982) → 60% of excess cash (2024), ~$1T/year
- Market concentration: Top-4 revenue share 25% (1986) → 40% (2024)
- Union decline: Private sector 15% (1986) → 6% (2024)
- Healthcare cost growth: 10% (1986) → 18% (2024) of GDP
- Passive investing rise: 1% (1986) → 50%+ (2024) of equity fund assets
- Housing supply constraints: Declining construction elasticity

#### 17 Historical Events (with behavioral transmissions)
Each event specifies exactly HOW it affects actor decisions.

#### 12 Structural Trend Schedules
Parameter trajectories with keyframes 1986→2024, each toggleable for counterfactuals.

---

## The Parameter System (KEEP — this is the real asset)

### Parameter Metadata YAML Files
**Location:** `config/param_metadata/*.yaml` (25 files)

376 parameters, ALL audited. Each parameter has:
- type, default, class (initial_condition / fixed_exogenous / time_varying_exogenous / simulation_knob)
- units, historical_range, tolerance
- description, impact (what happens if too high/low)
- sources (real-world data citations)
- linkedRules (which simulation rules use this parameter)
- verdict (correct / roughly_right / wrong)
- auditNote (detailed audit findings)

Audit results: 298 correct, 72 roughly right, 6 wrong

These YAML files reference Julia source files but the metadata is independent. The YAML files ARE the parameter definitions. When we rebuild, the new code should be generated FROM these YAMLs, not the other way around.

### Parameter Domains
Labor (42), Core (59), Firms (54), Pricing (20), Finance (40), Monetary (23), Housing (39), Fiscal (99)

### NEW Domains Needed (from today's expansion)
- Buybacks: buyback_propensity, reinvestment_rate, dividend_payout_ratio
- Concentration: concentration_index, barriers_to_entry, pricing_power
- Unions: union_density, union_wage_premium
- Healthcare: healthcare_cost_share, employer_health_cost
- Passive Investing: passive_share, passive_inflow
- Education: tuition_growth_rate, graduation_rate, enrollment_rate, student_debt params
- Gig Economy: platform_availability, gig_wage_ratio, saturation_factor
- Retirement: db_enrollment_rate, dc_enrollment_rate, contribution_rate, funded_ratio
- Regime Events: event toggles, structural trend schedules

---

## Dashboard State

**Location:** `dashboard/` (Next.js app)

### Current Pages
- Home, Run Simulator, Methodology, Parameters (full explorer), Data Model (entities/occupations/industries/flows/decisions)

### Dashboard TODO (from today)
- Add regime events timeline tab
- Add structural trends tab with sparkline charts
- Add counterfactual scenarios tab
- Update entity priorities (Landlord P1, Education P1, Gig P2)
- Add new entities (MBSPool, RetirementFund, GigEconomy)
- Add new flows (26-38)
- Add new parameter domains
- Update build scripts

---

## Architecture Direction

### Proposed New Architecture (when we build)
1. Declarative entity definitions (TOML/YAML, not code)
2. Rules as separate, auditable units
3. Execution engine reads definitions, builds dependency graph, runs rules in order
4. Regime events as first-class data — toggleable, with behavioral transmissions
5. Invariant checking after each rule

### Key Insight
The model (entities, rules, parameters, events) should live in data files that are easy to edit, audit, and discuss. The engine is just the thing that runs the model. Right now we're getting the model right. The engine comes later.

---

## Immediate Next Steps

1. Archive Julia code — move src/econsim/ to .archive/julia-v1/
2. Decouple parameter YAMLs — remove sourceFile references to Julia, make YAMLs self-sufficient
3. Update dashboard — add new entities, regime events, structural trends, counterfactuals
4. Add new parameter YAML files — for all new domains
5. Socialize the dashboard — share with partners for feedback on model structure
6. Settle the model design — iterate until confident
7. Then build — Julia prototype or straight to Rust engine

---

## File Locations (Quick Reference)

| What | Where |
|------|-------|
| Entity spec (main) | docs/architecture/entity-specification.md |
| Entity expansion v2 | docs/architecture/entity-spec-expansion-v2.md |
| Regime event system | docs/architecture/regime-event-system.md |
| Parameter metadata YAMLs | config/param_metadata/*.yaml (25 files) |
| Parameters JSON (built) | dashboard/public/data/parameters.json |
| Data model JSON (built) | dashboard/public/data/datamodel.json |
| Dashboard app | dashboard/ |
| Calibration data (CSVs) | data/calibration/processed/ |
| This handoff doc | docs/architecture/SESSION-HANDOFF-2026-03-01.md |
