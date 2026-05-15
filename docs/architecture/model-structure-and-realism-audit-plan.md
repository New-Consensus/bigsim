# BigSim Model Structure and Realism Audit Plan

Status: active draft  
Last updated: 2026-04-27

## Purpose

Define the next structure pass on the model definition so that:

1. every modeled thing has a clear home,
2. every auditable record declares what kind of data it holds,
3. every realism check knows what sort of evidence it needs,
4. the later audit program can run systematically instead of ad hoc.

This document is the execution plan for the structural work that should happen before a repo-wide realism audit.

## Decision Summary

These decisions are now the recommended direction:

1. Add **relationships**, **regimes**, and **interventions** as first-class registries now, not later.
2. Treat **scenarios** as run definitions that compose entities, controls, events, regimes, interventions, and measurement targets, rather than as a place to hide those concepts.
3. Normalize registry ingestion around explicit artifact shapes instead of assuming every registry file is an array container.
4. Classify auditable records by both **what kind of thing they are** and **what kind of data they hold**.
5. Build the realism audit around a generated manifest with declared audit methods, source tiers, and evidence links.

## Current Structural Findings

The active model surface is already rich enough to justify a stronger structure contract.

### What already exists

- `registry/` contains implemented registries for entities, parameters, rules, phases, flows, evidence, invariants, events, and scenarios.
- `config/param_metadata/` still carries much of the richer control-record metadata and still feeds part of the dashboard build.
- `docs/HISTORICAL_REALISM_LONG_TERM_PLAN.md` already defines the realism program at a high level.
- `registry/AUDIT_REPORT.md` already identifies implementation drift and unimplemented modeled subsystems.

### What is structurally weak today

1. **Registry shapes are inconsistent.**
   - Some files are top-level singleton records.
   - Some are thematic files containing arrays of records.
   - Current loaders and schema assumptions are not aligned with that mixed reality.
   - In practice this already causes indexing mistakes: singleton entity/scenario records can be skipped, and scenario event selections can be mistaken for event-registry rows.

2. **Relationships are conceptually first-class but not structurally first-class.**
   - Employment, ownership, tenancy, debt, oversight, and eligibility are currently spread across entity fields, rules, and flows.

3. **Scenarios are overloaded.**
   - Some scenario files are array-style registry records.
   - Others are top-level single scenario definitions.
   - Scenario files also currently carry data that is better understood as regime or intervention structure.

4. **Control records do not yet declare their full data shape contract.**
   - The repo already contains scalars, schedules, vectors, distributions, and nested structs.
   - The schema does not yet make those differences first-class enough for a reliable audit pipeline.

5. **Evidence linkage is uneven.**
   - Many control records carry inline `sources`.
   - Fewer records carry fully populated `evidence_ids`.
   - Evidence exists, but the graph is not yet consistently machine-walkable.

## Target Registry Architecture

### Implemented now

The repo currently implements these registries:

1. entities
2. parameters
3. rules
4. phases
5. flows
6. evidence
7. invariants
8. events
9. scenarios

### Target structure

The recommended target is a **12-registry** model-definition architecture:

1. **entities**
2. **relationships**
3. **parameters**
4. **rules**
5. **phases**
6. **flows**
7. **evidence**
8. **invariants**
9. **events**
10. **regimes**
11. **interventions**
12. **scenarios**

### Registry responsibilities

| Registry | What belongs here |
|---|---|
| `entities` | Stateful modeled things and their fields |
| `relationships` | Persistent typed links between entities, with their own state schema where needed |
| `parameters` | Tunable control records, including scalars, schedules, vectors, lookup tables, curves, and text prompts |
| `rules` | Behaviors and update logic |
| `phases` | Execution ordering and pipeline grouping |
| `flows` | Transfers of money, goods, services, claims, or information |
| `evidence` | Source-backed plausibility records and citations |
| `invariants` | Consistency and accounting checks |
| `events` | Dated exogenous shocks, legal changes, crises, and trend shocks |
| `regimes` | Durable historically or counterfactually coherent configurations over spans of time |
| `interventions` | Deliberate response packages, whether scheduled or condition-triggered |
| `scenarios` | Run definitions that compose timelines, regimes, interventions, events, overrides, and evaluation targets |

## Events, Regimes, Interventions, and Scenarios

These four need cleaner boundaries.

### Event

A dated exogenous occurrence.

Examples:

- TRA 1986
- Glass-Steagall repeal
- COVID shock
- China WTO shock

### Regime

A durable background configuration over a span of time.

Examples:

- pre-2008 monetary regime
- post-1982 buyback permissiveness
- strong-union counterfactual regime
- low-rate / QE-heavy financial regime

### Intervention

A deliberate change package introduced in response to conditions or policy choice.

Examples:

- emergency rate cuts
- homeowner bailout
- UBI rollout
- automatic debt-brake surtax relief

### Scenario

A run definition that answers a question by choosing:

- timeline,
- initial conditions,
- which regimes apply when,
- which interventions are allowed or enabled,
- which events are historical, disabled, seeded, or modified,
- what metrics determine success or failure.

### Recommendation

Do **not** keep hiding regimes and interventions inside scenarios. Add registries for them now and make scenarios reference them.

## Canonical Artifact Shapes

We should stop pretending every registry artifact has the same file shape.

### Singleton-style artifacts

These are best as one top-level record per file:

- `entities/*.yaml`
- `regimes/*.yaml`
- `interventions/*.yaml`
- `scenarios/*.yaml`

### Collection-style artifacts

These can remain grouped by domain or theme:

- `parameters/*.yaml`
- `relationships/*.yaml`
- `rules/*.yaml`
- `flows/*.yaml`
- `evidence/*.yaml`
- `invariants/*.yaml`
- `events/*.yaml`

### Special-case artifact

- `phases.yaml` remains a single pipeline artifact

### Loader and schema rule

The indexer and schema must support both explicit shapes:

1. a top-level singleton record, and
2. a grouped artifact containing a typed array of records.

They must not infer record semantics from directory names alone.

## Data Shape Contract

Every auditable control record should declare three orthogonal things:

1. **value shape**
2. **time behavior**
3. **audit method**

### Value shape

Recommended enum:

- `scalar`
- `boolean`
- `enum`
- `vector`
- `distribution`
- `lookup_table`
- `response_curve`
- `text_prompt`
- `nested_ref`

### Time behavior

Recommended enum:

- `initial_only`
- `static`
- `scheduled`
- `event_mutable`
- `regime_scoped`
- `endogenous_reference`

### Audit method

Recommended enum:

- `anchor_1986`
- `historical_band`
- `scheduled_series`
- `distribution_match`
- `cross_sectional_share`
- `structural_assumption`
- `behavioral_literature`
- `behavioral_eval`
- `simulation_knob`

### Why this matters

This separates questions that are currently blurred together.

- A single number is not the same thing as a time series.
- A time series of scalars is not the same thing as a time series of tax-bracket vectors.
- A distributional initializer is not the same thing as a response curve.
- A worker-orientation prompt is not the same thing as a scalar parameter.

## What Data Belongs Where

| Example | Recommended home | Value shape | Time behavior | Audit method |
|---|---|---|---|---|
| baseline wage level | `parameters` | `scalar` | `initial_only` | `anchor_1986` |
| federal minimum wage path | `parameters` | `scalar` | `scheduled` | `scheduled_series` |
| tax brackets over time | `parameters` | `vector` | `scheduled` | `scheduled_series` |
| age distribution at model start | `entities` field default or linked calibration artifact | `distribution` | `initial_only` | `distribution_match` |
| employment link schema | `relationships` | `nested_ref` | `static` | `structural_assumption` |
| homeowner bailout policy package | `interventions` | `nested_ref` | `event_mutable` or `regime_scoped` | `structural_assumption` plus source-backed program facts |
| post-2008 low-rate regime | `regimes` | `nested_ref` | `scheduled` | `historical_band` plus source-backed institutional path |
| worker orientation prompt | `parameters` or `rules` metadata until a dedicated profile registry is justified | `text_prompt` | `static` or `regime_scoped` | `behavioral_eval` |

## Relationship Categories To Add First

The first relationship slices should cover the places where realism and accounting depend on persistent links.

Priority categories:

1. employment
2. household membership
3. ownership and equity claims
4. tenancy
5. deposit account and credit account links
6. mortgage and debt obligations
7. supplier and contractor links
8. regulatory oversight and eligibility links

Not every relationship needs instance-level runtime storage on day one, but every relationship type should have an explicit structural home in the model definition.

## Required Audit Metadata

Every auditable record should eventually be machine-readable enough to answer:

- what is this thing,
- what sort of data does it hold,
- what kind of evidence does it require,
- what time horizon does that evidence cover,
- what realism gate applies to it,
- what generated metrics should validate it.

Recommended required audit fields for control records:

- `value_shape`
- `time_behavior`
- `audit_method`
- `units`
- `source_ids`
- `evidence_ids`
- `last_audited`
- `audit_status`
- `audit_notes`

Recommended required audit fields for non-control records where applicable:

- `evidence_ids`
- `audit_status`
- `expected_direction` or equivalent behavior note
- `accounting_scope`

## Audit Manifest Design

Before the repo-wide audit, generate a manifest that flattens all auditable targets into a work queue.

Suggested manifest fields:

- `target_id`
- `target_type`
- `registry_file`
- `domain`
- `value_shape`
- `time_behavior`
- `audit_method`
- `source_tier_required`
- `evidence_ids`
- `status`
- `owner_notes`

### Why generate a manifest first

Because the audit should not begin as thousands of one-off searches. It should begin as a declared inventory with explicit work types.

### Implementation checkpoint: 2026-05-15

The first manifest builder now lives at `scripts/registry/build-audit-manifest.js` and writes `registry/audit-manifest.json`.

The first explicit control-record metadata pilot covers:

- labor and wages: `wage`, `labor_force`, `job_search`
- fiscal transfers: `transfer`
- housing: `housing`, `housing_market`, `foreclosure`
- banking and credit: `banking`, `credit`

For those pilot domains, parameter records declare `value_shape`, `time_behavior`, and `audit_method` directly. The manifest builder still infers these fields for the rest of the registry so the first audit queue can cover all current records while making explicit coverage visible.

## Source Tiers For The Audit

Recommended source order:

1. US government and quasi-government primary data
   - BLS
   - BEA
   - Census
   - FRED / Federal Reserve
   - CBO
   - IRS
   - HUD
   - FDIC
   - USDA
2. Primary legal and institutional documents
   - statutes
   - agency rule histories
   - official program guidance
3. Strong secondary literature for behavioral mechanisms
4. Explicitly marked structural assumptions and calibration notes where direct data do not exist

## Recommended Execution Sequence

### Phase 0: Structure contract

1. Adopt this document as the plan of record.
2. Add first-class registry paths for relationships, regimes, and interventions.
3. Update schema and loaders to support singleton and collection artifacts correctly.
4. Add validation that catches mixed-shape drift and broken cross-links.

### Phase 1: Registry normalization

1. Normalize entity and scenario shapes.
2. Fix ingestion so top-level singleton records are indexed correctly.
3. Stop treating scenario event selections as event-registry records.
4. Decide per-registry canonical file shape and document it in schema and builders.

### Phase 2: Control metadata hardening

1. Add `value_shape`, `time_behavior`, and `audit_method` to control records.
2. Port missing rich metadata from `config/param_metadata/` into the registry model.
3. Replace loose inline source-only documentation with consistent evidence links where feasible.

### Phase 3: Add the new registries

1. Seed core relationship types.
2. Define a first pass of regimes covering major historical spans.
3. Define first-pass intervention packages for the main policy mechanisms already present in the model.
4. Narrow scenarios so they become composition objects rather than overloaded containers.

### Phase 4: Build the audit manifest

1. Generate a machine-readable audit queue from all registries.
2. Partition the queue by domain and audit method.
3. Mark records that need scalar anchors, time-series verification, distributional checks, or structural review.

### Phase 5: Execute the realism audit

1. Create source packets by domain.
2. Audit the highest-impact domains first.
3. Consolidate evidence back into the registry and scorecard artifacts.

## Subagent Strategy

Use subagents, but not in the most granular way at the start.

### Recommended pattern

1. **Domain/source-packet agents first**
   - labor and wages
   - fiscal and transfers
   - banking and credit
   - housing and wealth
   - firm dynamics and concentration

2. **Record-level cleanup agents second**
   - after a source packet already exists
   - for filling gaps, reconciling ranges, and attaching links

### Why

If every single record gets its own researcher immediately, many agents will redundantly rediscover the same BLS, BEA, Census, or FRED series. Domain packets make the later per-record audits cheaper and more consistent.

## Immediate Next Actions

1. Update the registry schema and loaders for mixed artifact shapes.
2. Add empty-but-documented `relationships/`, `regimes/`, and `interventions/` registry paths plus starter records.
3. Extend parameter/control records with explicit data-shape metadata.
4. Generate the first audit manifest and use it to size the work domain by domain.

## Non-Goal For This Pass

This pass is not about making every realism choice correct immediately. It is about making the structure explicit enough that correctness can be audited systematically.
