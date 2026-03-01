# BeforeIT-Sim Docs Index

Audited on 2026-02-28.

This index covers all top-level files in `docs/` and the archived historical plans in `docs/archive/`.

Legend:
- **Active**: Still relevant to current architecture/processes.
- **Reference**: Useful background or generated documentation.
- **Historical**: Completed/superseded execution docs, moved to `docs/archive/`.
- **Review needed**: Kept in place conservatively because relevance is uncertain during the BigSim Rust transition.

## Active

| File | Status | Description |
|---|---|---|
| `README.md` | Active | This index and categorization guide for the docs directory. |
| `ARCHITECTURE.md` | Active | Core vocabulary and current operating mode for model calibration workflow. |
| `LONG_TERM_PLAN.md` | Active | Current multi-phase improvement plan and status tracker for realism work. |
| `LOGIC_CATALOG.md` | Active | Mapping of key model rules to code paths, control params, and macro effects. |
| `PARAMETERS.md` | Active | Parameter workflow index linking generated reference + tuning docs. |
| `PARAMETER_CATALOG.md` | Active | Human tuning guide for parameter sweeps and YAML workflow discipline. |
| `PARAMETER_PROFILE_RUNNER.md` | Active | How to run profile-driven tuning with YAML files and merge order. |
| `PARAMETER_METADATA_SYSTEM_SPEC.md` | Active | Draft system spec for unified parameter metadata and evidence linkage. |
| `REGIME_SCENARIOS.md` | Active | YAML regime scenario workflow for scheduled interventions. |
| `BUGS.md` | Active — **Review needed** | Known-bugs audit log (dated 2026-02-06); may need pruning/update for BigSim. |

## Reference

| File | Status | Description |
|---|---|---|
| `1986-calibration-values.md` | Reference | 1986 macro/household/firm calibration benchmark values. |
| `FLOWS.md` | Reference | Stock-flow style map of entities and economic flow paths. |
| `MODEL_DIAGRAM.md` | Reference | Detailed model documentation with mermaid flow diagrams and thresholds. |
| `model-diagram.html` | Reference | Visual HTML rendering of model relationships/flow structure. |
| `parameter-reference.md` | Reference | Generated source-of-truth parameter defaults from Julia structs. |
| `PERFORMANCE.md` | Reference | Benchmark findings and performance optimization notes. |
| `ABM_RESEARCH.md` | Reference — **Review needed** | Research/refactor plan for fuller agent-based modeling; Julia-era context. |
| `DECLARATIVE_MODEL_DESIGN.md` | Reference — **Review needed** | Declarative architecture design proposal; not confirmed as active implementation path. |
| `design-occupation-wage-dynamics.md` | Reference — **Review needed** | Unimplemented design for occupation-differentiated wage dynamics. |
| `EXPERIMENTS.md` | Reference — **Review needed** | Historical experiment log from earlier tuning passes. |
| `HISTORICAL_REALISM_LONG_TERM_PLAN.md` | Reference — **Review needed** | Earlier realism program plan; partly superseded by `LONG_TERM_PLAN.md`. |
| `MODEL_AUDIT.md` | Reference — **Review needed** | Point-in-time model behavior/code audit from prior Julia cycle. |

## Historical (Archived)

These completed/superseded docs were moved to `docs/archive/` with content unchanged.

| File | Status | Description |
|---|---|---|
| `archive/ANCHOR_CALIBRATION_PASS_PLAN.md` | Historical | Phase 2 execution plan for 1986 anchor calibration loop. |
| `archive/PHASE_2_EVALUATION_REPORT.md` | Historical | Outcome report for Phase 2 anchor calibration pass. |
| `archive/STRUCTURE_GAP_DIAGNOSIS_PLAN.md` | Historical | Completed Phase 5 diagnosis and handoff plan. |
| `archive/HISTORICAL_SCORECARD_CONTRACT_PLAN.md` | Historical | Completed Phase 1 contract-plan execution checklist. |
| `archive/REALISM_REGISTRY_IMPLEMENTATION_PLAN.md` | Historical | Registry implementation rollout plan from earlier realism infrastructure build. |
| `archive/META_LOOP_STATE.md` | Historical | Iteration state log for prior meta-loop runs. |

## Subdirectory relevance notes

- `docs/architecture/` — **Active**. Keep structure as-is; contains architecture material currently in use.
- `docs/registry/` — **Active**. Core machine-readable realism/registry assets.
- `docs/meta_loop/` — **Relevant as historical process record**. Useful for prior loop design/logs/prompts; likely less central for BigSim implementation unless process is reused.
- `docs/realism_scorecard/` — **Active**. Contract/data/artifacts remain useful for historical realism targets and could be reused in BigSim validation.
