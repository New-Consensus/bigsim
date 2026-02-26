# Parameter Explorer — Spec & Plan

**Date:** 2026-02-26
**Authors:** Zack + Evan
**Status:** Draft

---

## 1. What It Is

A searchable, filterable, browsable guide to every parameter in the CrashLab economic simulator. Think of it like API docs for the economy — anyone can look up any parameter and understand what it does, why it's set to that value, and what real-world evidence supports it.

**URL:** `/parameters` (new page in the existing CrashLab dashboard)

**Audience:**
- **Zack** — understand and relate to the project at a glance
- **Collaborators** — economists, policy researchers, developers who want to contribute
- **Public** — transparency about how the simulator works ("show your work")

---

## 2. Data Source

All 25 YAML files in `config/param_metadata/`. These contain 376 parameters with:
- Classification (initial_condition, fixed_exogenous, time_varying_exogenous, simulation_knob)
- Real-world evidence and academic sources
- Impact analysis
- Cross-references to rules, flows, invariants
- Audit status

**Build-time pipeline:** A script parses all YAML files into a single JSON blob at build time. The React page consumes the JSON — no server-side YAML parsing at runtime.

---

## 3. Page Layout

### 3.1 Top Bar

```
┌─────────────────────────────────────────────────────────────┐
│  🔬 CrashLab  [Home] [Simulate] [Methodology] [Parameters] │
└─────────────────────────────────────────────────────────────┘
```

New "Parameters" nav link in the existing navigation.

### 3.2 Hero Section

```
┌─────────────────────────────────────────────────────────────┐
│  Parameter Explorer                                          │
│  376 parameters across 25 domains. Every number has a reason.│
│                                                               │
│  [🔍 Search parameters...                                  ] │
│                                                               │
│  Stats: 376 params │ 25 structs │ X audited │ Y with sources │
└─────────────────────────────────────────────────────────────┘
```

### 3.3 Filter Sidebar + Main Content

```
┌──────────────┬──────────────────────────────────────────────┐
│              │                                                │
│  FILTERS     │  PARAMETER LIST                                │
│              │                                                │
│  Domain      │  ┌──────────────────────────────────────────┐  │
│  ☐ Labor     │  │ base_wage                                │  │
│  ☐ Firms     │  │ WageParams · initial_condition           │  │
│  ☐ Fiscal    │  │ $1,961/mo — 1986 median household income │  │
│  ☐ Finance   │  │ 🟡 Roughly right   Last: 2026-02-24     │  │
│  ☐ Housing   │  │ [View details →]                         │  │
│  ☐ Monetary  │  └──────────────────────────────────────────┘  │
│  ☐ Pricing   │                                                │
│              │  ┌──────────────────────────────────────────┐  │
│  Class       │  │ min_wage                                 │  │
│  ☐ initial   │  │ WageParams · time_varying_exogenous      │  │
│  ☐ fixed     │  │ $559/mo — federal minimum wage (1986)    │  │
│  ☐ varying   │  │ ⬜ Unaudited                             │  │
│  ☐ knob      │  │ [View details →]                         │  │
│              │  └──────────────────────────────────────────┘  │
│  Audit       │                                                │
│  ☐ 🟢 Good  │  ... more cards ...                            │
│  ☐ 🟡 Rough │                                                │
│  ☐ 🔴 Wrong │                                                │
│  ☐ Unaudited│                                                │
│              │                                                │
│  Tags        │                                                │
│  wages       │                                                │
│  bubbles     │                                                │
│  fiscal      │                                                │
│  housing     │                                                │
│              │                                                │
└──────────────┴──────────────────────────────────────────────┘
```

### 3.4 Parameter Detail View

Clicking a parameter card expands it (or navigates to `/parameters/[struct]/[param]`). Shows everything from the YAML:

```
┌─────────────────────────────────────────────────────────────┐
│  base_wage                                          🟡 Audit│
│  WageParams · initial_condition · usd_per_month              │
│                                                               │
│  ┌─────────────────────────────────────────────────────────┐ │
│  │ DESCRIPTION                                              │ │
│  │ The baseline "normal" wage level in the economy. Used    │ │
│  │ as a reference point when calculating average wages...   │ │
│  └─────────────────────────────────────────────────────────┘ │
│                                                               │
│  ┌──────────────┐  ┌──────────────┐  ┌──────────────┐       │
│  │ 1986 VALUE   │  │ 2025 TARGET  │  │ RANGE        │       │
│  │ $1,961/mo    │  │ 1.14× real   │  │ 0.85–1.31×   │       │
│  └──────────────┘  └──────────────┘  └──────────────┘       │
│                                                               │
│  IMPACT                                                       │
│  ┌─────────────────────────────────────────────────────────┐ │
│  │ Too high: economy starts overheated, inflation from day 1│ │
│  │ Too low: weak consumer demand, unrealistic living stds   │ │
│  └─────────────────────────────────────────────────────────┘ │
│                                                               │
│  EVIDENCE & SOURCES                                           │
│  • Census P60-159: 1986 median HH income $23,530/yr          │
│  • Census ACS 2024: median HH income ~$80,610                │
│  • FRED MEHOINUSA672N — Real Median Household Income          │
│                                                               │
│  CROSS-REFERENCES                                             │
│  Rules: rule.backbone.wage_labor_phase                        │
│  Flows: flow.firm_to_household.wage                           │
│  Invariants: inv.labor.metrics.unemployment_consistency       │
│                                                               │
│  VALUE NOTE                                                   │
│  Census P60-159: 1986 median household income $23,530/yr      │
│  ÷ 12 = $1,960.83, rounded to $1,961...                      │
│                                                               │
└─────────────────────────────────────────────────────────────┘
```

### 3.5 Struct Overview Cards

On the main `/parameters` page, before the individual parameter list, show a grid of struct overview cards:

```
┌──────────────────┐  ┌──────────────────┐  ┌──────────────────┐
│ WageParams       │  │ SectorParams     │  │ FedParams        │
│ 15 params        │  │ 42 params        │  │ 15 params        │
│ Labor            │  │ Labor/Firms      │  │ Monetary         │
│ ████████░░ 80%   │  │ ███░░░░░░░ 30%   │  │ ░░░░░░░░░░ 0%   │
│ audited          │  │ audited          │  │ audited          │
│ [Browse →]       │  │ [Browse →]       │  │ [Browse →]       │
└──────────────────┘  └──────────────────┘  └──────────────────┘
```

---

## 4. Features

### 4.1 Search
- **Full-text search** across parameter names, descriptions, value notes, sources
- Fuzzy matching (e.g., "wage" matches base_wage, min_wage, wage_adjustment_speed)
- Search results highlight matching text
- Client-side search (no server needed) — all data loaded as JSON at build time

### 4.2 Filter
- **By domain:** Labor, Firms, Fiscal, Finance, Housing, Monetary, Pricing (derived from struct)
- **By class:** initial_condition, fixed_exogenous, time_varying_exogenous, simulation_knob
- **By audit status:** 🟢 Correct, 🟡 Roughly right, 🔴 Wrong, Unaudited
- **By struct:** Dropdown or clickable to narrow to one struct
- Filters are combinable (AND logic) and reflected in URL params for shareability

### 4.3 Sort
- Alphabetical (default)
- By struct
- By class
- By audit status (unaudited first — highlights work needed)

### 4.4 Tags / Domain Mapping
Derive domain tags from struct names:

| Struct | Domain | Color |
|--------|--------|-------|
| WageParams, JobSearchParams, LaborForceParams | Labor | Blue |
| EconomyParams, SectorParams | Core | Gray |
| FirmDynamicsParams, FirmDebtParams, InvestmentParams, InventoryParams, ProductivityParams | Firms | Green |
| PricingParams, MarketParams | Pricing | Orange |
| CreditParams, BankingParams, StockMarketParams | Finance | Purple |
| FedParams, QEParams | Monetary | Teal |
| HousingParams, HousingMarketParams, ForeclosureParams | Housing | Amber |
| TransferParams, NonprofitParams, FiscalLaborStabilizerParams, StimulusParams, BailoutParams | Fiscal | Red |

### 4.5 Statistics Dashboard
At the top of the page, show aggregate stats:
- Total parameters by class (pie chart or bar)
- Audit coverage (% audited, % with sources)
- Parameters by domain (bar chart)

### 4.6 Time-Varying Parameter Visualization
For `time_varying_exogenous` params with a `schedule`, render a small step-function chart showing the value over time. E.g., minimum wage schedule as a stepped line from 1986-2025.

### 4.7 Cross-Reference Links
When a parameter references a rule, flow, or invariant, those should be clickable links (even if they just scroll to an info tooltip for now — full rule/flow explorer is a future feature).

---

## 5. Technical Architecture

### 5.1 Build Pipeline

```
config/param_metadata/*.yaml
        │
        ▼
scripts/build-param-json.ts    ← Node script, runs at build time
        │
        ▼
public/data/parameters.json    ← Single JSON blob, ~300KB
        │
        ▼
src/app/parameters/page.tsx    ← React page, imports JSON
```

The build script:
1. Reads all 25 YAML files from `config/param_metadata/`
2. Parses each into structured objects
3. Adds derived fields (domain, tags, search index)
4. Writes a single `parameters.json` to `public/data/`
5. Runs as part of `next build` (or as a pre-build script)

### 5.2 File Structure

```
dashboard/
  scripts/
    build-param-json.ts          ← YAML → JSON build script
  public/
    data/
      parameters.json            ← Generated at build time
  src/
    app/
      parameters/
        page.tsx                 ← Main parameter explorer page
        [struct]/
          page.tsx               ← Struct-level view (optional)
          [param]/
            page.tsx             ← Individual parameter detail (optional)
    components/
      parameters/
        ParamCard.tsx            ← Parameter summary card
        ParamDetail.tsx          ← Expanded parameter view
        ParamFilters.tsx         ← Sidebar filters
        ParamSearch.tsx          ← Search bar with fuzzy matching
        StructCard.tsx           ← Struct overview card
        DomainBadge.tsx          ← Colored domain tag
        ClassBadge.tsx           ← Parameter class badge
        AuditBadge.tsx           ← Audit status indicator
        ScheduleChart.tsx        ← Mini chart for time-varying params
        StatsBar.tsx             ← Aggregate statistics
    lib/
      parameterData.ts           ← Type definitions + data loading
      parameterSearch.ts         ← Client-side search logic
```

### 5.3 Dependencies (new)

- `js-yaml` — parse YAML in build script
- `fuse.js` — client-side fuzzy search (lightweight, no server needed)
- `recharts` — already installed, reuse for schedule charts

### 5.4 Responsive Design

- **Desktop:** Sidebar filters + main content (as shown above)
- **Tablet:** Collapsible filter panel, slightly narrower cards
- **Mobile:** Filters behind a drawer/modal, full-width cards, search prominent at top

---

## 6. Data Schema (parameters.json)

```typescript
interface ParameterEntry {
  // Identity
  name: string;              // "base_wage"
  struct: string;            // "WageParams"
  structDescription: string; // "Parameters controlling wage dynamics..."
  sourceFile: string;        // "src/econsim/types/economy.jl"
  
  // Classification
  type: string;              // "Float64"
  default: number | string;  // 1961.0
  class: "initial_condition" | "fixed_exogenous" | "time_varying_exogenous" | "simulation_knob";
  units: string;             // "usd_per_month"
  
  // Derived
  domain: string;            // "Labor"
  domainColor: string;       // "#3B82F6"
  tags: string[];            // ["wages", "labor", "initial-condition"]
  
  // Documentation
  description: string;
  impact: string;
  
  // Class-specific
  value?: number;
  valueNote?: string;
  value1986?: number;
  realIndex2025?: number;
  historicalRange?: [number, number];
  tolerance?: number;
  calibrationNote?: string;
  schedule?: Array<{ date: string; value: number }>;
  interpolation?: "step" | "linear";
  scheduleNote?: string;
  sensitivity?: string;
  
  // Evidence
  sources: string[];
  
  // Cross-references
  linkedRules: string[];
  linkedInvariants: string[];
  linkedFlows: string[];
  
  // Audit
  lastAudited: string | null;
  verdict: "🟢" | "🟡" | "🔴" | null;
  auditNote: string | null;
}

interface ParameterData {
  generatedAt: string;
  totalParams: number;
  structs: Array<{
    name: string;
    description: string;
    domain: string;
    paramCount: number;
    auditedCount: number;
    sourceFile: string;
  }>;
  parameters: ParameterEntry[];
}
```

---

## 7. Implementation Plan

### Phase 1: Build Pipeline + Basic Page (Day 1)
- [ ] Write `scripts/build-param-json.ts` — YAML → JSON
- [ ] Create `parameters.json` from all 25 YAML files
- [ ] Build basic `/parameters` page with all params listed
- [ ] Add "Parameters" to navigation
- [ ] Basic search (name + description)

### Phase 2: Filters + Cards (Day 1-2)
- [ ] Implement filter sidebar (domain, class, audit status)
- [ ] Build `ParamCard` component with summary info
- [ ] Build `DomainBadge`, `ClassBadge`, `AuditBadge` components
- [ ] URL-based filter state (shareable links)
- [ ] Struct overview cards at top

### Phase 3: Detail View (Day 2)
- [ ] Build `ParamDetail` expanded view
- [ ] Show all metadata fields organized in sections
- [ ] Cross-reference links
- [ ] Source citations formatted nicely

### Phase 4: Polish (Day 2-3)
- [ ] Fuzzy search with `fuse.js`
- [ ] `ScheduleChart` for time-varying params
- [ ] `StatsBar` with aggregate statistics
- [ ] Responsive design (mobile drawer for filters)
- [ ] Match CrashLab design system (Altero headings, Graphik body, NC colors)

### Phase 5: Future Enhancements
- [ ] Rule Explorer page (browsing rules.yaml the same way)
- [ ] Flow Explorer page (browsing flows.yaml)
- [ ] Interactive dependency graph (param → rule → flow → entity)
- [ ] "Contribute" workflow (suggest parameter corrections via GitHub issues)
- [ ] Diff view (compare parameter values across presets/scenarios)

---

## 8. Design Notes

- Follow the existing CrashLab design system in `globals.css`
- Use `var(--nc-dark)`, `var(--nc-cream)`, `var(--nc-yellow)` etc.
- Altero for headings, Graphik for body text
- Cards should feel like the existing simulate page
- Dense but readable — this is a reference tool, not a marketing page
- Audit badges should be visually prominent — it's important to see at a glance what's been verified vs. what's unaudited

---

*This spec was written by Evan on 2026-02-26 based on Zack's request for a public-facing, searchable parameter guide.*
