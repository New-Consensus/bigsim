# Realism Audit Dashboard

> **Generated**: 2026-02-23 21:33:01
> **Source of truth**: `docs/registry/data/*.yaml` + registry validators
> **Generator**: `scripts/registry/generate_registry_docs.jl`

This file is generated. It tracks integrity and metadata-coverage signals for registry rollout gating.

## Gate Snapshot

| Gate | Status | Detail |
|---|---|---|
| Schema + cross-registry integrity | PASS | errors=0, warnings=0 |
| Runtime parameter coverage | FAIL | runtime_paths=368, registry_rows=316, issues=52 |
| Generated docs freshness | PASS | Checked via CHECK=1 mode for parameter reference and registry docs. |

## Registry Totals

| Registry | Count |
|---|---|
| Parameters | 316 |
| Rules | 49 |
| Entities | 12 |
| Flows | 37 |
| Invariants | 21 |
| Evidence rows | 26 |

## Parameter Metadata Coverage

| Metric | Rows | Total | Coverage |
|---|---|---|---|
| Rows with linked_rule_ids | 124 | 316 | 39.2% |
| Rows with linked_invariant_ids | 85 | 316 | 26.9% |
| Rows with evidence_ids | 124 | 316 | 39.2% |
| Rows with non-empty assumption_note | 316 | 316 | 100.0% |
| Rows with owner assigned | 67 | 316 | 21.2% |

## Rule Registry Linkage Coverage

| Metric | Rows | Total | Coverage |
|---|---|---|---|
| Rows with touched_entities | 28 | 49 | 57.1% |
| Rows with touched_flows | 25 | 49 | 51.0% |
| Rows with expected_directions | 49 | 49 | 100.0% |
| Rows with failure_modes | 49 | 49 | 100.0% |
| Rows with evidence_ids | 35 | 49 | 71.4% |
| Rows with owner assigned | 49 | 49 | 100.0% |

## Entity, Flow, and Invariant Linkage Coverage

| Metric | Rows | Total | Coverage |
|---|---|---|---|
| Entity rows with allowed_inflows | 10 | 12 | 83.3% |
| Entity rows with allowed_outflows | 10 | 12 | 83.3% |
| Flow rows with linked_param_ids | 25 | 37 | 67.6% |
| Flow rows with linked_rule_ids | 37 | 37 | 100.0% |
| Invariant rows with linked_entity_ids | 19 | 21 | 90.5% |
| Invariant rows with linked_flow_ids | 19 | 21 | 90.5% |
| Invariant rows with linked_rule_ids | 21 | 21 | 100.0% |

## Evidence Mapping Coverage

| Metric | Rows | Total | Coverage |
|---|---|---|---|
| Evidence rows with mapped_param_ids | 25 | 26 | 96.2% |
| Evidence rows with mapped_rule_ids | 26 | 26 | 100.0% |

## Distribution Snapshots

### Parameter status

| Status | Rows |
|---|---|
| active | 316 |

### Invariant severity

| Severity | Rows |
|---|---|
| P0 | 4 |
| P1 | 14 |
| P2 | 3 |

### Evidence confidence

| Confidence | Rows |
|---|---|
| low | 6 |
| medium | 20 |

## Open Hygiene Signals

| Signal | Rows | Total | Rate |
|---|---|---|---|
| Parameter rows with AUTO-GENERATED assumption_note | 192 | 316 | 60.8% |
| Rule rows missing touched_entities | 21 | 49 | 42.9% |
| Rule rows missing touched_flows | 24 | 49 | 49.0% |

## Registry Validation Breakdown

| Registry | Status | Errors | Warnings | Data file | Schema file |
|---|---|---|---|---|---|
| parameter_registry | PASS | 0 | 0 | parameters.yaml | parameter_registry.schema.json |
| rule_registry | PASS | 0 | 0 | rules.yaml | rule_registry.schema.json |
| entity_registry | PASS | 0 | 0 | entities.yaml | entity_registry.schema.json |
| flow_registry | PASS | 0 | 0 | flows.yaml | flow_registry.schema.json |
| invariant_registry | PASS | 0 | 0 | invariants.yaml | invariant_registry.schema.json |
| evidence_registry | PASS | 0 | 0 | evidence.yaml | evidence_registry.schema.json |

