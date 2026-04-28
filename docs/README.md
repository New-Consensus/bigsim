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
| `PARAMETER_METADATA_SYSTEM_SPEC.md` | Active | Metadata-system reference for controls and linked evidence. |
| `../README.md` | Active | Repo-wide mission and current operating mode. |

## Active Supporting Specs and References

These are still useful and broadly aligned, but they are not the main orientation docs.

| File | Status | Description |
|---|---|---|
| `1986-calibration-values.md` | Reference | Historical benchmark values that may still help realism auditing. |
| `FLOWS.md` | Reference | Flow map and conceptual relationships between parts of the economy. |
| `MODEL_DIAGRAM.md` | Reference | Broad model structure and diagrams. |
| `model-diagram.html` | Reference | HTML rendering of model structure. |
| `DECLARATIVE_MODEL_DESIGN.md` | Reference | Early design notes that generally point in the same document-defined direction. |
| `HISTORICAL_REALISM_LONG_TERM_PLAN.md` | Reference | Historical realism program framing; reuse carefully and update language if revived. |

## Legacy or Julia-Era Reference

These docs may still contain useful economic ideas, metrics, or research notes, but they should not be treated as instructions for the current engine architecture without review.

| File | Status | Description |
|---|---|---|
| `LONG_TERM_PLAN.md` | Legacy reference | Improvement plan from the old simulator phase. |
| `LOGIC_CATALOG.md` | Legacy reference | Maps logic to old implementation paths; useful conceptually, not as current code truth. |
| `PARAMETERS.md` | Legacy reference | Earlier parameter workflow index. |
| `PARAMETER_CATALOG.md` | Legacy reference | Human tuning guide from the prior simulator phase. |
| `PARAMETER_PROFILE_RUNNER.md` | Legacy reference | Old profile-runner workflow. |
| `REGIME_SCENARIOS.md` | Legacy reference | Older scenario workflow notes. |
| `parameter-reference.md` | Legacy reference | Generated parameter reference from the Julia-era code path. |
| `PERFORMANCE.md` | Legacy reference | Performance notes from the prior implementation phase. |
| `ABM_RESEARCH.md` | Legacy reference | Research notes and open thinking from the earlier simulator effort. |
| `design-occupation-wage-dynamics.md` | Legacy reference | Unimplemented design note from the prior phase. |
| `EXPERIMENTS.md` | Legacy reference | Historical experiment log. |
| `MODEL_AUDIT.md` | Legacy reference | Point-in-time audit of the old simulator. |
| `BUGS.md` | Legacy reference | Bug notes from the old engine phase. |

## Historical Archived Docs

These have already been moved under `docs/archive/` and should generally stay there unless there is a deliberate reason to revive them.

| File | Status | Description |
|---|---|---|
| `archive/ANCHOR_CALIBRATION_PASS_PLAN.md` | Historical | Old anchor-calibration execution plan. |
| `archive/PHASE_2_EVALUATION_REPORT.md` | Historical | Historical report from a prior calibration pass. |
| `archive/STRUCTURE_GAP_DIAGNOSIS_PLAN.md` | Historical | Historical structure-gap diagnosis plan. |
| `archive/HISTORICAL_SCORECARD_CONTRACT_PLAN.md` | Historical | Historical Phase 1 scorecard contract plan. |
| `archive/REALISM_REGISTRY_IMPLEMENTATION_PLAN.md` | Historical | Historical registry rollout plan. |
| `archive/META_LOOP_STATE.md` | Historical | Iteration state log from a prior workflow. |

## Subdirectory Notes

- `docs/architecture/`: Active. Core design/spec material for the model definition.
- `docs/realism_scorecard/`: Active reference. Useful for historical-target thinking and future validation design.
- `docs/archive/`: Historical. Keep for context, not as current instructions.

## Outside `docs/`

Some of the most important project assets are not in this directory:

- `registry/`: the main machine-readable model-definition registry
- `config/param_metadata/`: detailed control records still used in part of the build
- `dashboard/`: the current interface for browsing and presenting the model definition

If you are unsure which terminology to use, start with `docs/ARCHITECTURE.md`.
