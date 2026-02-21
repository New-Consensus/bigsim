# Realism Audit Dashboard

> **Generated**: 2026-02-21 00:14:13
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
| Rules | 43 |
| Entities | 9 |
| Flows | 29 |
| Invariants | 11 |
| Evidence rows | 17 |

## Parameter Metadata Coverage

| Metric | Rows | Total | Coverage |
|---|---|---|---|
| Rows with linked_rule_ids | 70 | 309 | 22.7% |
| Rows with linked_invariant_ids | 31 | 309 | 10.0% |
| Rows with evidence_ids | 70 | 309 | 22.7% |
| Rows with non-empty assumption_note | 309 | 309 | 100.0% |
| Rows with owner assigned | 13 | 309 | 4.2% |

## Rule Registry Linkage Coverage

| Metric | Rows | Total | Coverage |
|---|---|---|---|
| Rows with touched_entities | 14 | 43 | 32.6% |
| Rows with touched_flows | 13 | 43 | 30.2% |
| Rows with expected_directions | 43 | 43 | 100.0% |
| Rows with failure_modes | 43 | 43 | 100.0% |
| Rows with evidence_ids | 21 | 43 | 48.8% |
| Rows with owner assigned | 43 | 43 | 100.0% |

## Entity, Flow, and Invariant Linkage Coverage

| Metric | Rows | Total | Coverage |
|---|---|---|---|
| Entity rows with allowed_inflows | 8 | 9 | 88.9% |
| Entity rows with allowed_outflows | 8 | 9 | 88.9% |
| Flow rows with linked_param_ids | 21 | 29 | 72.4% |
| Flow rows with linked_rule_ids | 29 | 29 | 100.0% |
| Invariant rows with linked_entity_ids | 9 | 11 | 81.8% |
| Invariant rows with linked_flow_ids | 9 | 11 | 81.8% |
| Invariant rows with linked_rule_ids | 11 | 11 | 100.0% |

## Evidence Mapping Coverage

| Metric | Rows | Total | Coverage |
|---|---|---|---|
| Evidence rows with mapped_param_ids | 17 | 17 | 100.0% |
| Evidence rows with mapped_rule_ids | 17 | 17 | 100.0% |

## Distribution Snapshots

### Parameter status

| Status | Rows |
|---|---|
| active | 309 |

### Invariant severity

| Severity | Rows |
|---|---|
| P0 | 1 |
| P1 | 8 |
| P2 | 2 |

### Evidence confidence

| Confidence | Rows |
|---|---|
| low | 3 |
| medium | 14 |

## Open Hygiene Signals

| Signal | Rows | Total | Rate |
|---|---|---|---|
| Parameter rows with AUTO-GENERATED assumption_note | 239 | 309 | 77.3% |
| Rule rows missing touched_entities | 29 | 43 | 67.4% |
| Rule rows missing touched_flows | 30 | 43 | 69.8% |

## Registry Validation Breakdown

| Registry | Status | Errors | Warnings | Data file | Schema file |
|---|---|---|---|---|---|
| parameter_registry | PASS | 0 | 0 | parameters.yaml | parameter_registry.schema.json |
| rule_registry | PASS | 0 | 0 | rules.yaml | rule_registry.schema.json |
| entity_registry | PASS | 0 | 0 | entities.yaml | entity_registry.schema.json |
| flow_registry | PASS | 0 | 0 | flows.yaml | flow_registry.schema.json |
| invariant_registry | PASS | 0 | 0 | invariants.yaml | invariant_registry.schema.json |
| evidence_registry | PASS | 0 | 0 | evidence.yaml | evidence_registry.schema.json |

