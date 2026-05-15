# BigSim Docs Index

Audited on 2026-04-28.

This file explains how to read the documentation set in its current state.

## Which README Is Which?

There are multiple README files, and each has a different job:

| File | Purpose |
|---|---|
| `../README.md` | Repo-wide overview, mission, current direction, and high-level architecture stance. |
| `docs/README.md` | This file. A map of the documentation set and which docs are current vs legacy. |
| `dashboard/README.md` | Notes specific to the Next.js dashboard and registry browser. |

## Current Rule of Thumb

If a document assumes **Julia is the active engine**, treat it as legacy reference unless it has been explicitly updated to the Rust/model-definition-first direction.

The current implementation stance is:

- model definition first,
- registry-driven structure,
- realism auditing against real-world sources,
- Rust engine later,
- archived Julia material as reference only.

## Canonical Active Docs

These are the best entry points for understanding the project right now.

| File | Status | Description |
|---|---|---|
| `ARCHITECTURE.md` | Active | Canonical vocabulary, model-definition terminology, and current architecture direction. |
| `architecture/model-structure-and-realism-audit-plan.md` | Active | Detailed plan for normalizing registry structure, adding relationships/regimes/interventions, and preparing the full realism audit. |
| `architecture/SESSION-HANDOFF-2026-04-28.md` | Active handoff | Restart note for the registry-normalization and realism-audit preparation work completed on 2026-04-28. |
| `architecture/registry-master-plan.md` | Active | Registry system master plan. |
| `architecture/unified-registry-schema.md` | Active | Unified registry YAML schema spec. |
| `architecture/unified-registry-migration-plan.md` | Active | Migration plan from older config metadata into registry-backed model definition. |
| `architecture/entity-specification.md` | Active reference | Full entity specification for households, firms, banks, government, and related actors. |
| `../README.md` | Active | Repo-wide mission and current operating mode. |

## Active Supporting Specs and References

These are still useful and broadly aligned, but they are not the main orientation docs.

| File | Status | Description |
|---|---|---|
| `FLOWS.md` | Reference | Flow map and conceptual relationships between parts of the economy. |
| `BUGS.md` | Reference | Known-bugs audit log. |
| `architecture/entity-spec-expansion-v2.md` | Reference | Entity spec expansion for landlords, foreign sector, and related institutions. |
| `architecture/regime-event-system.md` | Reference | Regime and event system design. |

## Legacy or Julia-Era Reference

These docs may still contain useful economic ideas, metrics, or research notes, but they should not be treated as instructions for the current engine architecture without review.

| File | Status | Description |
|---|---|---|
| `LONG_TERM_PLAN.md` | Legacy reference | Improvement plan from the old simulator phase. |
| `PARAMETER_CATALOG.md` | Legacy reference | Human tuning guide from the prior simulator phase. |
| `.archive/2026-03-04_repo_cleanup/docs/` | Historical archive | Superseded architecture notes, parameter docs, realism scorecard artifacts, and Julia-era planning material. |

## Subdirectory Notes

- `docs/architecture/`: Active. Core design/spec material for the model definition.
- `.archive/2026-03-04_repo_cleanup/docs/`: Historical. Keep for context, not as current instructions.

## Outside `docs/`

Some of the most important project assets are not in this directory:

- `registry/`: the main machine-readable model-definition registry
- `config/param_metadata/`: detailed control records still used in part of the build
- `dashboard/`: the current interface for browsing and presenting the model definition

If you are unsure which terminology to use, start with `docs/ARCHITECTURE.md`.
