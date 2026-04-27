# BigSim Architecture

This document is the canonical vocabulary and direction-setting doc for the project.

The terms below are not meant to freeze the project too early, but they should be the default language we use unless we have a good reason to change them.

## Mission

BigSim aims to become the richest, most realistic economic simulator we know how to build, and as far as we know it may become the richest one anyone has built.

That means:

- richer institutions,
- richer relationships,
- richer balance-sheet structure,
- richer behavioral rules,
- richer intervention logic,
- stricter real-world grounding,
- faster iteration than people usually expect from something this structurally ambitious.

## Current Operating Mode

We are building the **model definition first** and the **engine second**.

The active theory of work is:

1. define the world clearly in documents and registries,
2. standardize terminology,
3. audit realism against real-world evidence,
4. make the definition coherent enough that it can drive an engine,
5. build the engine in Rust to execute that definition at useful scale and speed.

Archived Julia material may still contain ideas, but it is not the active implementation path.

## Vocabulary

### Recommended umbrella terms

| Term | Meaning | Why we use it |
|---|---|---|
| **Model definition** | The full document-defined specification of the simulation world. | Better than `data model` when we mean the whole system, not just schemas. |
| **Registry** | A structured catalog of one class of model-definition records. | Good for machine-readable collections such as entities, rules, flows, evidence, or scenarios. |
| **Control** | Any tunable model input: scalar parameter, threshold, schedule, table, response curve, policy lever, or other adjustable setting. | Better than `parameter` when the thing is not just a single numeric scalar. |
| **Control record** | The full documented record for a control, including value, units, range, evidence, rationale, audit notes, and links. | Useful when we mean both the value and the metadata around it. |

### World-structure terms

| Term | Meaning |
|---|---|
| **Entity** | A stateful modeled thing in the world. An entity can own state and participate in relationships, behaviors, or flows. |
| **Actor** | An entity that makes decisions. Examples: individual, household, firm, bank, agency. |
| **Institution** | An entity or structured subsystem that persists by rules rather than by a single agent's preferences. Examples: government body, nonprofit, market, policy program, retirement system. |
| **Relationship** | A persistent typed connection between entities. Examples: employment, debt, ownership, tenancy, supplier relationship, eligibility, regulatory oversight. |
| **Behavior** | A rule or process that updates state, creates or ends relationships, or changes flows. |
| **Flow** | A transfer of money, goods, services, claims, or information between entities or subsystems. |
| **State** | The current values held by entities, relationships, markets, and other modeled structures at a moment in simulated time. |

### Time and scenario terms

| Term | Meaning |
|---|---|
| **Regime** | A historically or counterfactually coherent configuration of controls, institutions, and behaviors over time. |
| **Intervention** | A deliberate change to controls, behaviors, relationships, or institutions in response to policy or system conditions. |
| **Scenario** | A named setup for a run or family of runs. A scenario may include initial conditions, regimes, interventions, and measurement targets. |
| **Evidence** | The source-backed record explaining why a control, structure choice, or expected behavior is plausible. |

## Practical Terminology Rules

These rules are meant to reduce drift in everyday writing:

1. Use **model definition** when you mean the whole document-defined world.
2. Use **registry** when you mean a structured collection of records.
3. Use **control** when `parameter` would be too narrow.
4. Use **control record** when you mean the control plus its units, sources, range, audit status, and notes.
5. Use **entity** for stateful world things, not as a synonym for every project artifact.
6. Use **relationship** for persistent links, not `flow`.
7. Use **flow** for transfers, not for all interactions.
8. Use **behavior** for update logic, not for static structure.

One especially important distinction:

- `parameter` is still fine for a numeric scalar.
- `control` is the better umbrella term for the whole family of tunable inputs.

## Modeling Philosophy

### 1. The world should be definable in documents

The long-term target is a simulation whose structure is defined primarily in registries and supporting files:

- entities,
- controls,
- relationships,
- behaviors,
- flows,
- invariants,
- evidence,
- regimes,
- interventions,
- scenarios.

The engine should execute the model definition, not quietly invent a second hidden model in code.

### 2. Real-world grounding is mandatory

We want the model to be based as directly as possible on the real world:

- real-scale wages,
- real-scale rents and prices,
- real-scale debt and balance sheets,
- real institutional relationships,
- real policy channels where feasible,
- explicit evidence for important controls.

This implies an extended realism-audit phase. Web searches and primary-source checks are not cleanup work here; they are part of the core modeling method.

### 3. Historical realism is approximate, not forced

We want the model to produce something recognizably like the last 40 years of US economic development.

That does **not** mean:

- exact replay,
- exact timing of every crisis,
- forcing outputs to hug historical values month by month,
- papering over structure gaps with arbitrary overrides.

It means the system should produce the right kinds of patterns, distributions, and imbalances for believable reasons.

### 4. Interventions are part of realism

One of the key lessons so far is that a realistic economy should not be assumed to remain well-behaved forever without active response.

The model should include:

- policy interventions,
- macro stabilizers,
- institutional guardrails,
- crisis responses,
- endogenous adjustments when the system drifts.

This is not a concession. It is part of what makes the model realistic.

### 5. Imbalances do not need to disappear each year

We are comfortable with debt and other imbalances building over time if:

- they are explicitly represented,
- the accounting is coherent,
- the causal mechanisms are clear,
- the resulting patterns resemble the real world.

The goal is not to make everything wash out to equilibrium at short intervals. The goal is to make imbalance accumulation intelligible and believable.

## Build Sequence

The intended build order is:

1. **Define the world**
   - settle terminology
   - specify entities, relationships, behaviors, flows, and controls
2. **Harden the registries**
   - improve schemas
   - improve cross-linking
   - improve evidence and audit coverage
3. **Design the runtime contract**
   - determine how Rust should load, validate, and execute the model definition
4. **Build the Rust engine**
   - fast enough for short iteration loops at working scale
   - scalable enough for larger demonstration runs
5. **Calibrate and validate**
   - against broad historical realism bands, not exact historical replay

## Scale Strategy

We want two operating scales:

### Working scale

Large enough for meaningful emergent behavior, but small enough to run in seconds so we can iterate rapidly.

### Showcase scale

Large enough to demonstrate that the model really can run at a realistically scaled system size.

The engine architecture should optimize first for rapid iteration at working scale while keeping the path to showcase scale open.

## Rust Direction

Rust is the planned engine language because we want:

- predictable performance,
- strong control over memory layout,
- safe concurrency where useful,
- a runtime that can handle large populations and many interacting subsystems quickly.

The current repo does not yet contain the Rust engine. That is expected.

## Research Posture

There does not appear to be a large, obvious public literature that directly explains how to build a simulation with the exact richness and scale we want.

So our research stance is:

1. use primary empirical sources for realism,
2. use economic and ABM literature where it helps,
3. borrow simulation-engineering ideas from adjacent domains such as physics or game-style large-scale systems when useful,
4. write down our own conventions when we discover what works.

## Current Repo Shape

```text
registry/                 # Unified machine-readable model-definition registry
config/param_metadata/    # Detailed control records still used by part of the build during migration
docs/architecture/        # Deep design specs for entities, regimes, and registry structure
dashboard/                # Next.js browser for exploring and presenting the model definition
.archive/                 # Legacy material, including Julia-era code and plans
```

## Immediate Registry Direction

The currently implemented registry surface under `registry/` is still the older 9-registry layout:

- entities
- parameters
- rules
- phases
- flows
- evidence
- invariants
- events
- scenarios

The recommended near-term target is now a 12-registry structure that adds:

- relationships
- regimes
- interventions

That means scenarios should increasingly become **composition objects** rather than catch-all containers. They should reference regimes, interventions, and events instead of quietly embedding those concepts.

It also means control records should increasingly declare not just `type` and `class`, but the shape of their data and how they should be audited:

- value shape
- time behavior
- audit method

The active execution plan for this structure pass lives in [docs/architecture/model-structure-and-realism-audit-plan.md](architecture/model-structure-and-realism-audit-plan.md).

## Active Open Question

One terminology boundary is still intentionally flexible:

- some things may be represented as entities,
- some as institutions,
- some as policy objects,
- some as relationships or regime/intervention records.

The practical rule for now is:

- if it carries state and participates directly in the world, it can be modeled as an entity;
- if it mainly modifies other parts of the world, it may be better represented as behavior, regime, or intervention structure.

That boundary can evolve, but relationships, regimes, and interventions are no longer recommended as deferred concepts. The open question is how broad or narrow each boundary should be, not whether those categories deserve explicit structural homes.
