# Registry Migration — Continuation Prompt

Use this prompt to continue migrating ALL data into the unified registry at `registry/`.

---

## Prompt (copy this into a new session)

```
You are working on the BigSim economic simulation project at /home/zack/repos/beforeit-sim.

## Background

We're building a Rust-based agent-based macroeconomic simulation. ALL model definitions (entities, parameters, rules, flows, events, etc.) live in YAML files under `registry/`. These YAML files are the single source of truth — the Rust engine will be generated from them, the dashboard reads from them, and audit scripts validate against them.

## What's been done

1. **Parameters: DONE.** All 34 param_metadata files (420 parameters) have been migrated to `registry/parameters/` with full field preservation (descriptions, historical ranges, tolerances, audit notes, sources, schedules, impact analysis, etc.)

2. **Entities: IN PROGRESS.** 15 entity files exist in `registry/entities/` but a sub-agent is currently fixing them to incorporate all design decisions from the entity specification docs.

3. **Partial vertical slices exist** for taxation and labor domains (rules, flows, evidence, invariants, events, scenarios) — but only those 2 domains out of ~10.

## What still needs to be done

Your job is to hunt through the entire repo and find ALL model data that hasn't been migrated to the registry yet, then migrate it. Here's where to look:

### Sources to check and migrate FROM:

1. **Entity specification docs** (check entities are complete):
   - `docs/architecture/entity-specification.md` — 865 lines, includes field tables AND design decisions at bottom
   - `docs/architecture/entity-spec-expansion-v2.md` — 777 lines, expansion entities (Landlord, MBS, Retirement, University, GigEconomy)
   - **CRITICAL:** Read the "DECIDED" sections — these contain enum types, structural choices, and constraints that MUST be in the YAML

2. **Rules** (biggest gap — mostly unstructured):
   - `.archive/julia-v1/registry/data/rules.yaml` — old rules from Julia era
   - `docs/LOGIC_CATALOG.md` — catalog of simulation logic
   - `.archive/julia-v1/econsim/step_phases.jl` — the actual Julia step functions (3,600 lines)
   - Target: `registry/rules/*.yaml` (only taxation.yaml and labor_market.yaml exist)
   - Each rule needs: id, name, description, phase_id, reads_params, writes_fields, emits_flows, intent

3. **Flows** (partially done):
   - `.archive/julia-v1/registry/data/flows.yaml` — old flows
   - `docs/FLOWS.md` — flow documentation
   - `docs/architecture/entity-specification.md` — flow tables in sections 2.x
   - `docs/architecture/entity-spec-expansion-v2.md` — new flows (26-38)
   - `dashboard/public/data/datamodel.json` — has 38 flows in JSON
   - Target: `registry/flows/*.yaml` (only taxes.yaml and labor.yaml exist)

4. **Evidence** (partially done):
   - `.archive/julia-v1/registry/data/evidence.yaml` — old evidence records
   - Parameter sources (already in registry/parameters/ files, but could be extracted as standalone evidence records)
   - Target: `registry/evidence/*.yaml` (only fiscal.yaml and labor.yaml exist)

5. **Invariants** (partially done):
   - `.archive/julia-v1/registry/data/invariants.yaml` — old invariants
   - Target: `registry/invariants/*.yaml` (only fiscal.yaml and labor.yaml exist)

6. **Events and Structural Trends**:
   - `docs/architecture/regime-event-system.md` — 1004 lines, 17 historical events + 12 structural trends
   - `config/regimes/` — regime definitions
   - `dashboard/public/data/datamodel.json` — has regimeEvents and structuralTrends in JSON
   - Target: `registry/events/*.yaml` (only 2 files exist)

7. **Scenarios**:
   - `config/scenarios.yaml` — scenario definitions
   - `config/scenario_criteria.yaml` — success criteria
   - Target: `registry/scenarios/*.yaml` (only 2 files exist)

8. **Phases** (pipeline order):
   - `registry/phases.yaml` — exists but incomplete
   - `.archive/julia-v1/econsim/step_phases.jl` — the actual execution order
   - `docs/LOGIC_CATALOG.md` — phase documentation

### The unified registry schema

Read `docs/architecture/unified-registry-schema.md` for the target format of each registry type. This is the canonical schema.

### Quality standards

- **Port ALL fields.** The previous migration attempt dropped 21 of 26 fields per parameter. Don't do that. Every field in the source must appear in the output.
- **Include design decisions.** The entity spec has "DECIDED" sections with enum types, structural choices, and constraints. These MUST be in the entity YAML files as fields, comments, or metadata.
- **Cross-reference correctly.** Rules should reference parameter IDs they consume. Flows should reference entity IDs. Everything should link together.
- **Preserve audit data.** Verdicts, audit notes, sources, historical ranges — all of this is valuable and must be kept.
- **Use the registry ID scheme.** Parameters: `param.{group}.{name}`, Rules: `rule.{domain}.{name}`, Entities: `entity.{name}`, Flows: `flow.{source}_to_{dest}.{name}`, etc.

### How to work

1. Start by reading the migration plan: `docs/architecture/unified-registry-migration-plan.md`
2. Check what exists: `find registry/ -name "*.yaml" | sort`
3. Pick a domain (e.g., Housing, Finance, Monetary, Firms) and do a complete vertical slice — all registry types for that domain
4. After each domain, rebuild the index: `node scripts/registry/build-unified-index.js`
5. Commit after each domain slice
6. Keep a running count: how many of each registry type are complete vs. needed

### Domains to complete (roughly prioritized):

1. **Housing** — housing_params, housing_market_params, foreclosure_params, landlord_mbs_params + related rules, flows, events
2. **Finance/Banking** — banking_params, credit_params, stock_market_params + rules, flows
3. **Monetary/Fed** — fed_params, qe_params + rules, flows, events
4. **Firms/Production** — firm_dynamics_params, firm_debt_params, investment_params, inventory_params, productivity_params, pricing_params, market_params + rules, flows
5. **Fiscal** (expand beyond taxation) — stimulus_params, fiscal_labor_stabilizer_params, bailout_params, nonprofit_params + rules, flows, events
6. **Demographics/Core** — economy_params, sector_params + rules
7. **Expansion domains** — buyback_params, concentration_params, education_params, gig_economy_params, healthcare_params, passive_investing_params, retirement_params, union_params

### When you think you're done

Run this checklist:
- [ ] `find registry/parameters -name "*.yaml" | wc -l` should be 34
- [ ] Total parameter count across all files should be 420
- [ ] `find registry/entities -name "*.yaml" | wc -l` should be 15
- [ ] All 38 flows from datamodel.json should exist in registry/flows/
- [ ] All 17 regime events from the event system doc should exist in registry/events/
- [ ] All 12 structural trends should exist in registry/events/
- [ ] Phases.yaml should have ALL phases from the logic catalog
- [ ] `node scripts/registry/build-unified-index.js` runs without errors
- [ ] Search for anything in docs/ or config/ that references model data not yet in registry/
```

---

## After the migration, the next step is:

Build a Python script that reads `registry/` and generates Rust code:
- Entity structs (SoA layout) from `registry/entities/`
- Parameter structs from `registry/parameters/`
- Validation code from historical_range/tolerance fields
- Phase execution skeleton from `registry/phases.yaml`
