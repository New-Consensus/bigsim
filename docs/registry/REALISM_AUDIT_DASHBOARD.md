# Realism Audit Dashboard

> **Generated**: 2026-02-20 15:22:46
> **Source of truth**: `docs/registry/data/*.yaml` + registry validators
> **Generator**: `scripts/registry/generate_registry_docs.jl`

This file is generated. It tracks integrity and metadata-coverage signals for registry rollout gating.

## Gate Snapshot

| Gate | Status | Detail |
|---|---|---|
| Schema + cross-registry integrity | PASS | errors=0, warnings=0 |
| Runtime parameter coverage | PASS | runtime_paths=309, registry_rows=309, issues=0 |
| Generated docs freshness | PASS | Checked via CHECK=1 mode for parameter reference and registry docs. |

## Registry Totals

| Registry | Count |
|---|---|
| Parameters | 309 |
| Rules | 41 |
| Entities | 9 |
| Flows | 24 |
| Invariants | 5 |
| Evidence rows | 11 |

## Parameter Metadata Coverage

| Metric | Rows | Total | Coverage |
|---|---|---|---|
| Rows with linked_rule_ids | 47 | 309 | 15.2% |
| Rows with linked_invariant_ids | 0 | 309 | 0.0% |
| Rows with evidence_ids | 47 | 309 | 15.2% |
| Rows with non-empty assumption_note | 309 | 309 | 100.0% |
| Rows with owner assigned | 0 | 309 | 0.0% |

## Rule Registry Linkage Coverage

| Metric | Rows | Total | Coverage |
|---|---|---|---|
| Rows with touched_entities | 0 | 41 | 0.0% |
| Rows with touched_flows | 0 | 41 | 0.0% |
| Rows with expected_directions | 41 | 41 | 100.0% |
| Rows with failure_modes | 41 | 41 | 100.0% |
| Rows with evidence_ids | 13 | 41 | 31.7% |
| Rows with owner assigned | 41 | 41 | 100.0% |

## Entity, Flow, and Invariant Linkage Coverage

| Metric | Rows | Total | Coverage |
|---|---|---|---|
| Entity rows with allowed_inflows | 7 | 9 | 77.8% |
| Entity rows with allowed_outflows | 7 | 9 | 77.8% |
| Flow rows with linked_param_ids | 16 | 24 | 66.7% |
| Flow rows with linked_rule_ids | 24 | 24 | 100.0% |
| Invariant rows with linked_entity_ids | 3 | 5 | 60.0% |
| Invariant rows with linked_flow_ids | 3 | 5 | 60.0% |
| Invariant rows with linked_rule_ids | 5 | 5 | 100.0% |

## Evidence Mapping Coverage

| Metric | Rows | Total | Coverage |
|---|---|---|---|
| Evidence rows with mapped_param_ids | 11 | 11 | 100.0% |
| Evidence rows with mapped_rule_ids | 11 | 11 | 100.0% |

## Distribution Snapshots

### Parameter status

| Status | Rows |
|---|---|
| active | 309 |

### Invariant severity

| Severity | Rows |
|---|---|
| P0 | 1 |
| P1 | 3 |
| P2 | 1 |

### Evidence confidence

| Confidence | Rows |
|---|---|
| low | 3 |
| medium | 8 |

## Open Hygiene Signals

| Signal | Rows | Total | Rate |
|---|---|---|---|
| Parameter rows with AUTO-GENERATED assumption_note | 262 | 309 | 84.8% |
| Rule rows missing touched_entities | 41 | 41 | 100.0% |
| Rule rows missing touched_flows | 41 | 41 | 100.0% |

## Registry Validation Breakdown

| Registry | Status | Errors | Warnings | Data file | Schema file |
|---|---|---|---|---|---|
| parameter_registry | PASS | 0 | 0 | parameters.yaml | parameter_registry.schema.json |
| rule_registry | PASS | 0 | 0 | rules.yaml | rule_registry.schema.json |
| entity_registry | PASS | 0 | 0 | entities.yaml | entity_registry.schema.json |
| flow_registry | PASS | 0 | 0 | flows.yaml | flow_registry.schema.json |
| invariant_registry | PASS | 0 | 0 | invariants.yaml | invariant_registry.schema.json |
| evidence_registry | PASS | 0 | 0 | evidence.yaml | evidence_registry.schema.json |

