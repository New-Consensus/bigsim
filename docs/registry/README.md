# BeforeIT Realism Registry Governance

This directory is the canonical governance and metadata layer for realism work in BeforeIT.

## Purpose

The realism registry exists to make model assumptions explicit, testable, and auditable across sessions.

The registry system must:

1. Keep simulation code as the source of runtime behavior and default values.
2. Keep registry data as the source of semantic/accounting/evidence metadata.
3. Prevent code-registry drift with automation and CI checks.
4. Support reliable handoff across contributors and sessions.

## Truth Model (Locked)

The project uses a hybrid truth model:

1. Code truth (Julia source):
   - Parameter defaults and runtime wiring.
   - Executable rule behavior.
   - Simulation state transitions.
2. Registry truth (docs/registry/data):
   - Units, bounds, scaling class, ownership.
   - Entity/flow accounting semantics.
   - Invariant intent and evidence mappings.

Rule: do not manually duplicate runtime defaults inside registry rows. Defaults are synchronized from code-generated outputs.

## Registry Sets (v1)

1. `parameter_registry` (`parameters.yaml`)
2. `rule_registry` (`rules.yaml`)
3. `entity_registry` (`entities.yaml`)
4. `flow_registry` (`flows.yaml`)
5. `invariant_registry` (`invariants.yaml`)
6. `evidence_registry` (`evidence.yaml`)

Schemas live in `docs/registry/schemas/` and are enforced by `scripts/registry/validate_registries.jl`.

## ID and Naming Rules

IDs are immutable once published.

1. Prefixes are mandatory and global:
   - Parameters: `param.<group>.<path>`
   - Rules: `rule.<domain>.<name>`
   - Entities: `entity.<sector>.<type>`
   - Flows: `flow.<source>_to_<sink>.<instrument>`
   - Invariants: `inv.<domain>.<name>`
   - Evidence: `ev.<topic>.<year_or_na>.<slug>`
2. IDs must be unique across all registry files.
3. Renames require a deprecation alias for one release cycle.
4. Runtime references (`runtime_path`, `function_path`, `test_path`) must resolve to active code/tests.

## Ownership Model

Each row must include an `owner` field.

Ownership responsibilities:

1. Maintain semantic correctness for the row.
2. Keep evidence links and review dates current.
3. Confirm rule/entity/flow/invariant links remain valid after refactors.
4. Participate in CI failure triage for owned rows.

If ownership is unknown, set a temporary owner and open a follow-up issue in the same session.

## Update Protocol

Use this protocol for every registry update:

1. Change code first when behavior/defaults are affected.
2. Sync or edit registry rows for semantic/evidence/accounting metadata.
3. Run validation:
   - `julia --project=. scripts/registry/validate_registries.jl`
   - `julia --project=. test/test_registry_schema.jl`
4. Update generated docs when generation tooling exists.
5. Include row IDs in commit messages when practical.

## Session Handoff Protocol

At the end of each realism-registry session:

1. Update checkboxes in `docs/REALISM_REGISTRY_IMPLEMENTATION_PLAN.md`.
2. Append a session-log entry with:
   - Date
   - Scope
   - Commands run
   - Pass/fail outcomes
   - Blockers
   - Next unchecked task
3. Keep unfinished decisions explicit (do not leave implicit assumptions).
4. Do not end the session with uncommitted registry-plan-related simulator changes.

## CI and Enforcement Policy

Phase policy is controlled by `docs/REALISM_REGISTRY_IMPLEMENTATION_PLAN.md`.

Near-term expectation:

1. Schema validation is hard-fail.
2. Missing required row fields are hard-fail.
3. Registry cross-link and coverage checks promote from warn to hard-fail by phase.
4. Promotion readiness is evaluated by `scripts/registry/run_promotion_gate.jl`.
   Thresholds and release policy are defined in `docs/registry/PROMOTION_GATE_POLICY.md`.

## Versioning and Deprecation

1. Schema-compatible additions are minor updates.
2. Breaking schema changes require coordinated migration notes.
3. Deprecated rows remain with `status: deprecated` until migration is complete.

This README is governance documentation. Registry data remains machine-readable first, with human-facing docs generated from data plus code truth.
