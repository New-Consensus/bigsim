# BigSim

BigSim is an attempt to build the richest, most realistic economic simulator we know how to build, and as far as we know it may end up being the richest one anyone has built.

The goal is not a toy macro model, a representative-agent model, or a lightly dressed-up policy calculator. The goal is a large, document-defined simulation of a real economy: people, households, firms, banks, nonprofits, government bodies, markets, policies, financial claims, institutional relationships, and the feedback loops between them.

## Current Phase

We are building the **model definition first**.

That means the center of gravity of the project is not a simulation engine yet. It is the growing body of machine-readable definitions and supporting docs that describe:

- what kinds of things exist in the model,
- how they behave,
- how they relate to one another,
- what flows between them,
- what controls govern them,
- what historical evidence supports those controls,
- what scenarios, regimes, and interventions we want to test.

Our current theory is that if we define the world clearly enough first, we can then build the right engine to run it. The planned engine language is **Rust**, because we want the runtime to be fast enough for large-scale experimentation.

## What We're Building

The long-term target is a simulation that can:

1. represent the economy in real-world units and relationships,
2. reproduce the broad shape of the last 40 years of US economic history without being forced to match it exactly,
3. support endogenous instability, debt buildup, policy response, and regime change,
4. test future shocks such as AI displacement and different intervention strategies,
5. run quickly enough for fast iteration at working scale, while also supporting much larger showcase runs.

## Working Terminology

We are still standardizing terminology, but the current recommended terms are:

- **Model definition**: the full document-defined specification of the simulation world.
- **Registry**: a structured catalog of one kind of model-definition record.
- **Entity**: a stateful thing in the world that can participate in relationships, behaviors, or flows.
- **Actor**: an entity that makes decisions.
- **Relationship**: a persistent typed link between entities.
- **Behavior**: a rule or transition process that changes state.
- **Flow**: a transfer of money, goods, services, claims, or information.
- **Control**: any tunable model input, including scalar parameters, thresholds, schedules, lookup tables, policy levers, and response curves.
- **Control record**: the full documented record for a control, including value, units, range, evidence, audit notes, and links.

The canonical vocabulary lives in [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md).

## Realism Stance

BigSim is intended to be grounded in the real world as directly as possible.

- Dollar amounts should use real-world scales for wages, prices, rents, debt, output, and balance sheets.
- Institutional relationships should reflect real institutions, not just abstract textbook categories.
- When we set or change important controls, we should audit them against real-world sources.
- We expect a significant period of source-auditing and realism review, using web research and primary sources where possible.

The target is **historical plausibility**, not replay determinism. A good model should be able to produce something recognizably like the last 40 years of US economic development without being hard-coded to follow the exact historical path month by month.

## Stability, Intervention, and Imbalance

One of the main lessons so far is that we should not assume a "set it and forget it" economy that naturally stays well-behaved forever.

The model should allow:

- macroeconomic interventions,
- policy interventions,
- institutional guardrails,
- endogenous responses when the system starts drifting off the rails,
- historically plausible imbalance accumulation over time.

Not everything needs to zero out every year. Debt, concentration, fragility, and other imbalances can build over time if they are represented coherently and resemble the kinds of imbalances we see in the real world.

What matters is not static equilibrium. What matters is explicit structure, causal plausibility, and accounting that makes sense.

## Scale Strategy

We want two practical operating scales:

1. **Working scale**: large enough for meaningful emergent behavior, but small enough to run in seconds so iteration stays fast.
2. **Showcase scale**: much larger runs that demonstrate the model really can simulate a realistically scaled economy.

The engine should be designed around the first use case, while still making the second use case possible.

## Research Posture

We have not found much public literature that directly explains how to build a simulation with the richness and scale we want. That means part of this project is methodological invention.

We expect to borrow from several traditions:

- agent-based modeling,
- macroeconomic stock-flow reasoning,
- simulation engineering,
- data-oriented systems design,
- large-scale physics and game-style simulation techniques where useful.

Where the literature is thin, we should document our own conventions clearly as we discover them.

## Current Repo Structure

```text
registry/                 # Unified model-definition registry (entities, rules, flows, evidence, events, scenarios, etc.)
config/param_metadata/    # Detailed control records; still used by part of the dashboard build during migration
docs/                     # Architecture, specs, research notes, historical plans, reference material
docs/architecture/        # Entity specs, regime/event design, registry architecture notes
dashboard/                # Next.js dashboard for exploring the model definition
.archive/                 # Legacy material, including old Julia-era code and plans
```

## Which README Is Which?

There are multiple README-style entry points on purpose:

- [README.md](README.md): repo-wide overview and current direction
- [docs/README.md](docs/README.md): map of the documentation set
- [dashboard/README.md](dashboard/README.md): dashboard-specific notes

## Current Emphasis

Right now, the most important work is:

1. defining the model clearly,
2. tightening terminology,
3. improving the registry structure,
4. auditing realism against real-world evidence,
5. preparing for a Rust engine that runs the document-defined model.

## See Also

- [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md)
- [docs/README.md](docs/README.md)
- [docs/architecture/entity-specification.md](docs/architecture/entity-specification.md)
- [docs/architecture/entity-spec-expansion-v2.md](docs/architecture/entity-spec-expansion-v2.md)
- [docs/architecture/regime-event-system.md](docs/architecture/regime-event-system.md)
