# Realism Audit Dashboard

> **Generated**: 2026-02-21 05:47:07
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
| Rules | 48 |
| Entities | 12 |
| Flows | 37 |
| Invariants | 16 |
| Evidence rows | 24 |

## Parameter Metadata Coverage

| Metric | Rows | Total | Coverage |
|---|---|---|---|
| Rows with linked_rule_ids | 117 | 309 | 37.9% |
| Rows with linked_invariant_ids | 78 | 309 | 25.2% |
| Rows with evidence_ids | 117 | 309 | 37.9% |
| Rows with non-empty assumption_note | 309 | 309 | 100.0% |
| Rows with owner assigned | 60 | 309 | 19.4% |

## Rule Registry Linkage Coverage

| Metric | Rows | Total | Coverage |
|---|---|---|---|
| Rows with touched_entities | 27 | 48 | 56.2% |
| Rows with touched_flows | 24 | 48 | 50.0% |
| Rows with expected_directions | 48 | 48 | 100.0% |
| Rows with failure_modes | 48 | 48 | 100.0% |
| Rows with evidence_ids | 34 | 48 | 70.8% |
| Rows with owner assigned | 48 | 48 | 100.0% |

## Entity, Flow, and Invariant Linkage Coverage

| Metric | Rows | Total | Coverage |
|---|---|---|---|
| Entity rows with allowed_inflows | 10 | 12 | 83.3% |
| Entity rows with allowed_outflows | 10 | 12 | 83.3% |
| Flow rows with linked_param_ids | 25 | 37 | 67.6% |
| Flow rows with linked_rule_ids | 37 | 37 | 100.0% |
| Invariant rows with linked_entity_ids | 14 | 16 | 87.5% |
| Invariant rows with linked_flow_ids | 14 | 16 | 87.5% |
| Invariant rows with linked_rule_ids | 16 | 16 | 100.0% |

## Evidence Mapping Coverage

| Metric | Rows | Total | Coverage |
|---|---|---|---|
| Evidence rows with mapped_param_ids | 23 | 24 | 95.8% |
| Evidence rows with mapped_rule_ids | 24 | 24 | 100.0% |

## Distribution Snapshots

### Parameter status

| Status | Rows |
|---|---|
| active | 309 |

### Invariant severity

| Severity | Rows |
|---|---|
| P0 | 1 |
| P1 | 12 |
| P2 | 3 |

### Evidence confidence

| Confidence | Rows |
|---|---|
| low | 4 |
| medium | 20 |

## Open Hygiene Signals

| Signal | Rows | Total | Rate |
|---|---|---|---|
| Parameter rows with AUTO-GENERATED assumption_note | 192 | 309 | 62.1% |
| Rule rows missing touched_entities | 21 | 48 | 43.8% |
| Rule rows missing touched_flows | 24 | 48 | 50.0% |

## Registry Validation Breakdown

| Registry | Status | Errors | Warnings | Data file | Schema file |
|---|---|---|---|---|---|
| parameter_registry | PASS | 0 | 0 | parameters.yaml | parameter_registry.schema.json |
| rule_registry | PASS | 0 | 0 | rules.yaml | rule_registry.schema.json |
| entity_registry | PASS | 0 | 0 | entities.yaml | entity_registry.schema.json |
| flow_registry | PASS | 0 | 0 | flows.yaml | flow_registry.schema.json |
| invariant_registry | PASS | 0 | 0 | invariants.yaml | invariant_registry.schema.json |
| evidence_registry | PASS | 0 | 0 | evidence.yaml | evidence_registry.schema.json |

