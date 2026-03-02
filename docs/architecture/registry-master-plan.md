# Registry Master Plan

**Status:** ACTIVE  
**Created:** 2026-03-02  
**Goal:** Make `/registry` the single source of truth UI for all simulation structure and evidence, then deprecate `/parameters` and `/data-model`.

---

## 1. Current State

### What Exists

| Component | Status |
|-----------|--------|
| **Registry YAML architecture** | 9 registries defined under `registry/` — entities, parameters, rules, phases, flows, evidence, invariants, events, scenarios |
| **Vertical slices** | Tax + labor slices populated with real data (49 params, 12 rules, 8 flows, 10 evidence, 6 invariants, 4 events, 2 scenarios, 6 entities) |
| **Index builder** | `scripts/registry/build-unified-index.js` → `unified-registry-index.json` |
| **Registry page** | `/registry` renders rich trace cards with parameter → rule → flow → evidence → event lineage |
| **Parameters page** | `/parameters` — mature search/filter UI (domain, class, verdict), 376 params from `config/param_metadata/` |
| **Data Model page** | `/data-model` — entity explorer, flows, occupations, industries, regime events, structural trends |
| **Unported param metadata** | 34 files in `config/param_metadata/`, only 5 ported to `registry/parameters/` so far |
| **Schema** | `registry/schema/unified-registry.schema.json` (draft) |

### What's Missing for Registry to Replace the Other Pages

1. **Parameter coverage** — only 49 of ~376 params in registry; the rest are in legacy `config/param_metadata/`
2. **Browse/search UX** — registry page is trace-centric (pick a parameter, see its trace); no way to browse by entity, rule, flow, event, etc.
3. **Global search** — no text search across all record types
4. **Filters/facets** — no filtering by status, domain, type
5. **Entity view** — no entity-centric browsing (data-model page has this)
6. **Regime events + structural trends** — data-model page renders these; registry page shows events but not the full timeline
7. **Occupation/industry data** — data-model page has this; registry doesn't (and shouldn't — this is calibration data, not simulation structure)

---

## 2. Target End-State Information Architecture

```
/registry (home)
├── Global search bar (searches all record types)
├── Summary stats (counts, audit coverage, completeness)
│
├── Browse by Parameter    → filterable table/grid of all params
│   └── Parameter detail   → full card + trace (rules, flows, evidence, events)
│
├── Browse by Rule         → all rules grouped by phase
│   └── Rule detail        → reads/writes, params consumed, flows emitted
│
├── Browse by Flow         → all flows (source → sink, instrument)
│   └── Flow detail        → linked params, rules, evidence
│
├── Browse by Entity       → all entities with field inventory
│   └── Entity detail      → fields, linked rules, linked flows
│
├── Browse by Phase        → pipeline view (ordered phases with their rules)
│
├── Browse by Event        → timeline of policy changes + shocks
│   └── Event detail       → effects (before/after on params), evidence
│
├── Browse by Evidence     → all evidence records (citations, mapped targets)
│   └── Evidence detail    → linked params, rules, flows
│
├── Browse by Invariant    → all invariants with linked rules/flows
│
├── Browse by Scenario     → scenario presets with event selections + rule sets
│
└── Graph Explorer         → (P2) interactive cross-link navigation
```

### Not Moving to Registry

- **Occupation/industry calibration data** — stays in `/data-model` or a dedicated `/calibration` page
- **Design questions** — editorial content, not registry structure

### URL Scheme

```
/registry                          → home with global search
/registry?type=parameter           → browse parameters
/registry?type=rule                → browse rules
/registry?type=flow                → browse flows
/registry?type=entity              → browse entities
/registry?type=phase               → browse phases (pipeline)
/registry?type=event               → browse events (timeline)
/registry?type=evidence            → browse evidence
/registry?type=invariant           → browse invariants
/registry?type=scenario            → browse scenarios
/registry?id=param.wage.base_wage  → deep link to any record by ID
```

---

## 3. Phased Rollout

### Phase 1: Multi-Entry Browse (Target: Registry parity with /parameters)

Make every record type a first-class browsable citizen.

1. **P1-1: Type-based browse views** — Add a record type selector (tabs or sidebar) so users can browse parameters, rules, flows, entities, phases, events, evidence, invariants, scenarios. Each view shows a filterable list.
2. **P1-2: Parameter browse + search** — Port the `/parameters` search/filter UX (text search, domain/class/verdict filters) into the registry parameter browse view. This requires the index builder to emit all fields needed for filtering.
3. **P1-3: Record detail panels** — Click any record → detail panel showing all metadata + cross-links. Port the rich trace view that currently exists for parameters; add similar views for rules, flows, entities.
4. **P1-4: Deep linking** — URL-based navigation to any record by ID or by type with filter state.

**Exit criteria:** Every record type from the index is browsable, searchable, and deep-linkable. A user can find any parameter, rule, flow, or evidence record faster than on `/parameters` or `/data-model`.

### Phase 2: Data Completeness (Port all param_metadata)

1. **P2-1: Bulk port remaining param_metadata** — Migrate all 34 `config/param_metadata/*.yaml` files into `registry/parameters/`. Preserve audit fields. Mark unported fields explicitly.
2. **P2-2: Entity expansion** — Add entities for all 8 canonical agent types (currently only 4 have YAML files). Port field inventories from data-model build script.
3. **P2-3: Rule + flow expansion** — Add placeholder rules/flows for phases not yet covered (banking, production, housing, profit/investment). Mark as `status: stub`.
4. **P2-4: Evidence expansion** — Add evidence stubs for all major parameter domains.
5. **P2-5: Completeness dashboard** — Add a "Coverage" section on the registry home page showing per-type completion metrics.

**Exit criteria:** Registry has ≥95% of the information currently on `/parameters` and `/data-model` (excluding occupation/industry calibration data).

### Phase 3: Advanced Navigation + Deprecation

1. **P3-1: Graph explorer** — Interactive visualization showing cross-links between record types (parameter → rule → flow → entity). Clickable nodes navigate to detail views.
2. **P3-2: Timeline view** — Events rendered on a historical timeline with effect overlays.
3. **P3-3: Deprecation banner on /parameters** — Add a banner linking to `/registry?type=parameter` once parameter browse is feature-complete.
4. **P3-4: Deprecation banner on /data-model** — Same for data-model.
5. **P3-5: Remove /parameters and /data-model** — Delete pages and their build scripts after 2-week deprecation notice period.

**Exit criteria:** `/parameters` and `/data-model` pages are removed. All links redirect to `/registry`.

---

## 4. Browse Entry Points

| Entry Point | View | Filters/Facets |
|-------------|------|----------------|
| **Parameter** | Grid/table of all params | domain, class, status/verdict, units, text search |
| **Rule** | Grouped by phase | status, phase, text search |
| **Flow** | Source → Sink table | instrument type, phase, status, entity filter |
| **Entity** | Card grid by class | class (individual/firm/government/etc), field count |
| **Phase** | Ordered pipeline view | (none — small set, show all) |
| **Event** | Timeline + list | category, status, date range |
| **Evidence** | List with citation | source_type, confidence, status, geography, era range |
| **Invariant** | Severity-sorted list | severity, scope, status |
| **Scenario** | Card grid | status, included events |

---

## 5. Search & Index Strategy

### Global Search

- **Implementation:** Client-side text search across all record types using the unified index JSON
- **Searchable fields:** id, name, title, description, intent, citation, formula_summary
- **Result format:** Each result shows record type icon + name + snippet + status badge
- **Library:** Lightweight client-side search (Fuse.js or simple regex — index is <1MB)

### Index Builder Enhancements

The current `build-unified-index.js` already emits all 9 record types. Needs:

1. **Searchable text blob per record** — concatenate name + description + notes for text search
2. **Filter facet values** — emit distinct values for each filterable field per type
3. **Record counts per status** — for the completeness dashboard
4. **Cross-link integrity report** — list any broken ID references (param references rule that doesn't exist, etc.)

### Cross-Link Navigation

Every detail view shows related records as clickable links:
- Parameter → rules that consume it, flows it appears in, evidence backing it, events that modify it
- Rule → params it reads, entities it reads/writes, flows it emits, evidence, invariants
- Flow → source/sink entities, linked params, linked rules
- Evidence → all mapped params, rules, flows
- Event → effects (with before/after), evidence

This is already partially implemented in the trace view; needs to be generalized to all record types.

---

## 6. Data Completeness Rubric

### What "Registry Coverage Complete" Means

| Record Type | Required Fields for "Production-Ready" | Current Count | Target Count |
|-------------|----------------------------------------|---------------|--------------|
| **Parameter** | id, name, type, default, units, class, status, consumed_by_rules, evidence_ids | 49 | ~376 |
| **Rule** | id, name, phase_id, status, intent, reads_params, reads_entities, writes_entities, emits_flows, evidence_ids | 12 | ~40 (est.) |
| **Flow** | id, source_entity_id, sink_entity_id, instrument, phase_id, status, linked_param_ids, linked_rule_ids | 8 | ~25 (est.) |
| **Entity** | id, name, class, description, status, fields (≥1), linked_rules (≥1) | 6 | ~15 (est.) |
| **Phase** | id, order, cadence, status, rules (≥1) | 8 | 8 (done) |
| **Evidence** | id, title, source_type, confidence, status, citation, mapped_param_ids (≥1) | 10 | ~30 (est.) |
| **Invariant** | id, scope, severity, status, expression_description, linked_rule_ids (≥1) | 6 | ~15 (est.) |
| **Event** | id, name, category, enacted_date, effective_date, status, effects (≥1) | 4 | ~12 (est.) |
| **Scenario** | id, name, status, timeline, included_events, enabled_rules, tracked_invariants | 2 | ~6 (est.) |

### Per-Record Quality Levels

- **Stub** — has id and name only; `status: stub`
- **Draft** — has all required fields but `status: assumption` (no evidence backing)
- **Audited** — has all required fields, `status: audited`, evidence_ids populated, audit.verdict is 🟢
- **Production-Ready** — audited + all cross-links validated + invariant coverage

### Completeness Metrics (for dashboard)

```
coverage_pct = records_with_all_required_fields / total_records
audit_pct    = records_with_status_audited / total_records  
link_pct     = records_with_all_cross_links_resolved / total_records
```

---

## 7. Implementation Loop

Each slice follows this pattern:

### Per-Slice Checklist

1. **Schema updates** — Add/modify YAML files in `registry/`. Validate against schema.
2. **Index builder updates** — Update `build-unified-index.js` if new fields or record types need extracting.
3. **UI updates** — Update `/registry` page components to render new data.
4. **Validation checks:**
   - `npm run registry:build-index` succeeds (exit 0)
   - TypeScript compiles (`cd dashboard && npx tsc --noEmit`)
   - All cross-link IDs resolve (no dangling references in index)
   - Visual QA: dev server shows correct rendering

### Visual QA Checklist

- [ ] New browse view renders record list correctly
- [ ] Filters narrow results as expected
- [ ] Detail panel shows all metadata fields
- [ ] Cross-links are clickable and navigate correctly
- [ ] Status badges display correct colors (🟢 audited, 🟡 assumption, ⚪ stub)
- [ ] Mobile/responsive layout doesn't break
- [ ] No console errors

---

## 8. Quality Gates

Every PR must pass:

| Gate | Command | What It Checks |
|------|---------|----------------|
| **Index builds** | `npm run registry:build-index` | All YAML parses, no crashes |
| **TypeScript** | `cd dashboard && npx tsc --noEmit` | Type safety of new UI code |
| **Link integrity** | `node scripts/registry/check-links.js` (to create) | Every cross-referenced ID exists in the index |
| **Visual QA** | Manual | Render check per visual QA checklist above |
| **Lint** | `npm run lint` | Code style |

---

## 9. Deprecation Plan

### /parameters

1. **Phase 1 complete** → Add info banner: "This page is being replaced by /registry. [Try it →]"
2. **Phase 2 complete** → Change banner to warning: "This page will be removed. /registry now has full coverage."
3. **2 weeks after Phase 2** → Remove `/parameters` page, redirect to `/registry?type=parameter`
4. Delete `dashboard/src/app/parameters/`, `dashboard/src/components/parameters/`, parameter build script

### /data-model

1. **Phase 2 complete** → Add info banner with link to `/registry`
2. Split off occupation/industry data to `/calibration` if still needed
3. **Phase 3** → Remove `/data-model`, redirect entity/flow views to `/registry`
4. Delete `dashboard/src/app/data-model/`, data-model build script

---

## 10. Risks & Mitigation

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| **Param metadata port introduces errors** | Wrong defaults in registry | Medium | Side-by-side comparison script: diff `config/param_metadata/` against `registry/parameters/` for each ported file |
| **Index JSON grows too large** | Slow page load | Low (currently <1MB) | Lazy loading per record type; split index into per-type JSON files if >2MB |
| **Losing /parameters search UX** | Users can't find params | Medium | Port exact same filter/search logic; don't remove /parameters until registry search is proven |
| **Cross-link rot** | Broken references over time | Medium | Automated `check-links.js` in CI; fail build on broken links |
| **Scope creep into graph explorer** | Delays Phase 1 | Medium | Graph explorer is explicitly Phase 3; Phase 1 is browse + search only |
| **Occupation/industry data has no home** | Data-model deletion orphans it | Low | Decision: either `/calibration` page or archive. Not blocking. |

---

## 11. Prioritized Backlog

### P0 — Must Have for Phase 1

| # | Ticket | Slice | Effort |
|---|--------|-------|--------|
| 1 | **REG-001: Type selector + multi-browse layout** | UI | M |
| 2 | **REG-002: Parameter browse view with search/filters** | Index + UI | L |
| 3 | **REG-003: Rule browse view (grouped by phase)** | Index + UI | M |
| 4 | **REG-004: Entity browse view with field inventory** | Index + UI | M |
| 5 | **REG-005: Flow browse view (source → sink table)** | Index + UI | S |
| 6 | **REG-006: Evidence browse view** | Index + UI | S |
| 7 | **REG-007: Event browse view (timeline)** | Index + UI | M |
| 8 | **REG-008: Invariant + scenario browse views** | Index + UI | S |
| 9 | **REG-009: Universal detail panel with cross-links** | UI | L |
| 10 | **REG-010: Deep linking (URL ↔ state)** | UI | S |
| 11 | **REG-011: Global search across all types** | Index + UI | M |

### P1 — Phase 2 (Data Completeness)

| # | Ticket | Slice | Effort |
|---|--------|-------|--------|
| 12 | **REG-012: Bulk port param_metadata (batch 1: 10 files)** | Schema | L |
| 13 | **REG-013: Bulk port param_metadata (batch 2: 10 files)** | Schema | L |
| 14 | **REG-014: Bulk port param_metadata (batch 3: remaining)** | Schema | L |
| 15 | **REG-015: Entity expansion (all 8 agent types)** | Schema | M |
| 16 | **REG-016: Rule/flow stubs for uncovered phases** | Schema | M |
| 17 | **REG-017: Evidence stubs for all domains** | Schema | S |
| 18 | **REG-018: Completeness dashboard on registry home** | UI | M |
| 19 | **REG-019: Link integrity checker script** | Tooling | M |
| 20 | **REG-020: Side-by-side param diff validator** | Tooling | S |

### P2 — Phase 3 (Polish + Deprecation)

| # | Ticket | Slice | Effort |
|---|--------|-------|--------|
| 21 | **REG-021: Graph explorer (interactive cross-links)** | UI | XL |
| 22 | **REG-022: Event timeline visualization** | UI | L |
| 23 | **REG-023: Deprecation banners on /parameters** | UI | S |
| 24 | **REG-024: Deprecation banners on /data-model** | UI | S |
| 25 | **REG-025: Remove /parameters + redirect** | Cleanup | S |
| 26 | **REG-026: Remove /data-model + redirect** | Cleanup | S |
| 27 | **REG-027: Calibration page for occupation/industry data** | UI | M |

---

## 12. First 5 Execution Tickets

### REG-001: Type Selector + Multi-Browse Layout

**Goal:** Replace the current single-trace view with a layout that supports browsing all 9 record types.

**Changes:**
- `dashboard/src/app/registry/page.tsx` — Refactor into layout with:
  - Left sidebar or top tabs: Parameter | Rule | Flow | Entity | Phase | Event | Evidence | Invariant | Scenario
  - Content area renders the selected type's browse view
  - URL query param `?type=parameter` drives selection
- Keep existing trace view accessible (it becomes the parameter detail panel)

**Acceptance:**
- All 9 type tabs render (even if some show "Coming soon — N records")
- Type selector reads from and writes to URL
- `npm run registry:build-index` passes
- `npx tsc --noEmit` passes

---

### REG-002: Parameter Browse View with Search/Filters

**Goal:** Port the `/parameters` page's search and filter UX into the registry parameter browse.

**Changes:**
- `scripts/registry/build-unified-index.js` — Enhance parameter records to include:
  - `domain` (inferred from ID namespace: `wage`, `labor_force`, `transfer`, `economy`, `job_search`, `stimulus`)
  - `searchable_text` (concat of name + notes + audit.note)
- `dashboard/src/app/registry/` — New component `ParameterBrowse.tsx`:
  - Text search (filters by name/id/notes)
  - Facet filters: domain, class, status (audited/assumption/stub)
  - Result grid showing: name, default, units, class, status badge
  - Click → detail panel (reuse existing trace view, enhanced)

**Acceptance:**
- Can search "eitc" and find all EITC params
- Can filter to "audited only" and see count change
- All 49 current registry params render correctly
- Click-through to detail shows full trace

---

### REG-003: Rule Browse View (Grouped by Phase)

**Goal:** Browse all rules, organized by simulation phase.

**Changes:**
- `dashboard/src/app/registry/` — New component `RuleBrowse.tsx`:
  - Group rules under phase headers (Phase 1: Banking → Phase 8: Accounting)
  - Each rule card shows: name, status badge, intent (truncated), param count, flow count
  - Click → rule detail panel showing: full intent, reads_params list, reads/writes entities, emits_flows, evidence links
- Index builder: no changes needed (rules already have phase_id)

**Acceptance:**
- All 12 rules render grouped under correct phases
- Phases with no detailed rules show "backbone only" indicator
- Rule detail panel shows all cross-links as clickable items

---

### REG-004: Entity Browse View with Field Inventory

**Goal:** Browse entities and see their full field inventories (replacing part of /data-model).

**Changes:**
- `dashboard/src/app/registry/` — New component `EntityBrowse.tsx`:
  - Card grid: one card per entity
  - Card shows: name, class, field count, linked rule count, status
  - Click → entity detail: full field table (id, type, units, role), linked rules, linked flows
- Filter by entity class (individual, firm, government, etc.)

**Acceptance:**
- All 6 entities render as cards
- Entity detail shows complete field table
- Linked rules and flows are clickable

---

### REG-005: Flow Browse View

**Goal:** Browse all money/resource flows between entities.

**Changes:**
- `dashboard/src/app/registry/` — New component `FlowBrowse.tsx`:
  - Table view: Source Entity → Sink Entity | Instrument | Phase | Status
  - Click → flow detail: formula_summary, all linked params, all linked rules
- Filter by instrument type (wage, tax, transfer, labor_state_transition)

**Acceptance:**
- All 8 flows render in table
- Flow detail shows formula and all cross-links
- Instrument filter works

---

*Tickets REG-006 through REG-011 follow the same pattern for remaining record types and global search. See backlog above.*
