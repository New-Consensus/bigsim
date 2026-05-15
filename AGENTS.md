# AGENTS.md - BigSim

## Project Overview

BigSim is a realism-first economic simulation project. The ambition is to build the richest, most realistic economic simulator we know how to build, and possibly the richest one anyone has built so far.

The project is **not** currently centered on a live engine implementation. We are in a **model-definition-first** phase:

- define the world,
- define its actors and institutions,
- define their relationships and behaviors,
- define the controls and evidence,
- define the scenarios, regimes, and interventions,
- then build the engine that runs that definition.

We are **not doing Julia**. Old Julia code and Julia-era docs are archival reference only. The planned engine language is **Rust**.

## Current Repo Surfaces

The current active surfaces are:

- `registry/`
  - Unified machine-readable model-definition files.
  - Includes entities, rules, flows, evidence, invariants, events, phases, and scenarios.
- `config/param_metadata/`
  - Detailed control records with ranges, notes, sources, and audit information.
  - Still feeds part of the dashboard build while migration continues.
- `docs/`
  - Architecture, vocabulary, specs, research notes, and historical reference material.
- `dashboard/`
  - Next.js registry browser and public-facing explainer UI.
- `.archive/`
  - Legacy material, including Julia-era code and plans. Not the current implementation path.

## Canonical Terminology

Use these terms unless there is a strong reason not to:

- **Model definition**: the full document-defined specification of the simulation world.
- **Registry**: a structured collection of one class of model-definition records.
- **Entity**: a stateful modeled thing.
- **Actor**: an entity that makes decisions.
- **Relationship**: a persistent typed link between entities.
- **Behavior**: a rule, process, or transition that changes state.
- **Flow**: a transfer of money, goods, services, claims, or information.
- **Control**: any tunable model input. This is the umbrella term when `parameter` is too narrow.
- **Control record**: the full metadata record for a control, including value, units, ranges, evidence, and audit notes.
- **Regime**: a historically or counterfactually coherent configuration of controls and behaviors over time.
- **Intervention**: a deliberate change to controls, behaviors, or institutions in response to conditions or policy choices.

If a doc casually says "parameter" when it really means a wider class of tunable inputs, prefer rewriting it toward `control`.

`docs/ARCHITECTURE.md` is the canonical vocabulary reference.

## Core Development Principles

- **Model first, engine second**: the world definition should be clear before engine internals harden.
- **Documents define the model**: the long-term goal is for the model to be definable in registries and supporting files, not hidden in engine code.
- **Rust is the target runtime**: new engine assumptions should be Rust-oriented, data-oriented, and performance-conscious.
- **Real-world grounding matters**: wages, rents, prices, debt, balance sheets, sector relationships, and institutions should stay close to real-world scales and structures.
- **Audit realism aggressively**: when changing realism-impacting controls, verify them against real-world sources. Prefer primary sources and cite them.
- **Historical realism is approximate**: the model should produce something recognizably like the last 40 years of US history without being forced to replay exact historical values.
- **Intervention is part of the system**: do not assume a permanently self-stabilizing economy. Guardrails, policy responses, and adaptive interventions are expected parts of the model.
- **Imbalances may accumulate**: debt and other structural imbalances do not need to wash out every year if they are represented coherently and plausibly.

## Repo-Specific Guidance

- Do not reintroduce Julia assumptions into active docs or code.
- Do not treat archived Julia paths as current architecture.
- When editing the model definition, check whether the same concept exists in both `registry/` and `config/param_metadata/`. Keep them aligned or explicitly note the migration gap.
- Favor updates in machine-readable artifacts and canonical docs over one-off prose descriptions.
- Keep terminology consistent across `README.md`, `docs/ARCHITECTURE.md`, `docs/README.md`, `dashboard/README.md`, and registry-facing UI copy.

## Scale Strategy

The intended runtime strategy is:

1. **Working scale** for daily iteration:
   - large enough for meaningful emergent behavior,
   - small enough to run in seconds on normal hardware.
2. **Showcase scale** for realism and performance demonstration:
   - large enough to show the model can simulate a realistically scaled economy.

When discussing scale, prefer this framing over hard-coded legacy household/firm counts unless a specific benchmark has been agreed.

## Research and Source Expectations

There is not much clear public literature on how to build exactly the kind of large-scale, high-richness economic simulation we want. That is normal here.

Use outside material in this order of trust:

1. Primary empirical sources for realism values:
   - BLS
   - BEA
   - Census
   - FRED / Federal Reserve
   - FDIC
   - CBO
   - IRS
   - USDA / HUD / other domain agencies as relevant
2. Strong secondary literature for modeling choices.
3. Adjacent simulation-engineering patterns from agent-based modeling, physics simulation, or data-oriented systems work.

When a realism-affecting claim is uncertain, search the web and record the source rather than guessing.

## Validation Commands

For the current repo shape, these are the main useful checks:

1. `node scripts/registry/build-unified-index.js`
2. `node scripts/registry/build-audit-manifest.js`
3. `npm --prefix dashboard run build`
4. `npm --prefix dashboard run lint`

Notes:

- The dashboard build regenerates `dashboard/public/data/parameters.json`.
- The registry index build regenerates `dashboard/public/data/unified-registry-index.json`.
- Those generated files may change timestamps even when content is otherwise stable.
- Lint currently has known registry UI debt; do not introduce new issues, and do not assume a pre-existing lint failure came from your doc change.

For docs-only edits, also run:

5. `git diff --check`

## Documentation Priorities

The key orientation docs are:

- `README.md` - repo-wide overview
- `docs/ARCHITECTURE.md` - canonical vocabulary and architecture direction
- `docs/README.md` - map of active vs legacy docs
- `dashboard/README.md` - dashboard-specific guidance

If you find old docs that still describe Julia as current, treat that as drift and fix it when relevant.

## Git Discipline

- Commit after each logical chunk of work.
- Push regularly; do not let important work sit locally for long.
- Use descriptive commit messages such as `docs: unify repo direction around rust and model-definition-first`.
- If the task spans multiple distinct doc rewrites or code changes, split them into logically separate commits where possible.

## Production Deployment (Linode)

This project runs on a shared Linode server with many other projects.

### Legacy Simulation API

- **PM2 process:** `econsim-api`
- **Tech:** existing deployed process may still be Julia-era; do not treat it as current architecture
- **Repo on server:** `/home/zack/repos/bigsim`

### Dashboard
- **Domain:** sim.newconsensus.ai
- **PM2 process:** `econsim-dashboard`
- **Port:** 3876 — do NOT change this
- **Tech:** Next.js
- **Repo on server:** `/home/zack/repos/bigsim/dashboard`

**CRITICAL: This server hosts many other websites and services. Do NOT:**
- Modify nginx configs for other sites
- Change ports used by other PM2 processes
- Install system-level packages without asking
- Touch anything outside this repo's directory

**Other sites on the same server (do not interfere):**
newconsensus.com (:3111), crashlab.org (:3471), news.newconsensus.com (:3050), newconsensus.ai/zmd (:3001), us.newconsensus.ai (:3000), and others.

**To deploy dashboard:** `pm2 restart econsim-dashboard` (after building)
**To deploy API:** `pm2 restart econsim-api` only when explicitly asked
