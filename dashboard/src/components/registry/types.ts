export interface RegistryParameter {
  id: string;
  name?: string;
  type?: string;
  value_shape?: string;
  default?: unknown;
  units?: string;
  class?: string;
  time_behavior?: string;
  audit_method?: string;
  status?: string;
  description?: string;
  audit?: {
    verdict?: string | null;
    last_audited?: string | null;
    web_verified?: string | null;
    note?: string | null;
  };
  verdict?: string;
  last_audited?: string;
  web_verified?: string;
  audit_note?: string;
  value?: unknown;
  value_note?: string;
  impact?: string;
  sources?: string[];
  historical_range?: number[];
  historical_range_note?: string;
  tolerance?: number;
  tolerance_note?: string;
  data_kind?: string;
  source_ids?: string[];
  source_ref?: string;
  consumed_by_rules?: string[];
  linked_rules?: string[];
  linked_flows?: string[];
  evidence_ids?: string[];
  assumption_note?: string;
  _source_file?: string;
}

export interface RegistryRule {
  id: string;
  name?: string;
  phase_id?: string;
  status?: string;
  intent?: string;
  function_path?: string;
  reads_params?: string[];
  reads_entities?: string[];
  writes_entities?: string[];
  emits_flows?: string[];
  touched_flows?: string[];
  evidence_ids?: string[];
  invariant_ids?: string[];
  _source_file?: string;
}

export interface RegistryFlow {
  id: string;
  source_entity_id?: string;
  sink_entity_id?: string;
  instrument?: string;
  phase_id?: string;
  status?: string;
  formula_summary?: string;
  linked_param_ids?: string[];
  linked_rule_ids?: string[];
  _source_file?: string;
}

export interface EntityField {
  id: string;
  type?: string;
  units?: string;
  role?: string;
  description?: string;
  default?: unknown;
  soa?: boolean;
}

export interface RegistryEntity {
  id: string;
  name?: string;
  class?: string;
  description?: string;
  status?: string;
  fields?: EntityField[];
  linked_rules?: string[];
  linked_flows?: string[];
  _source_file?: string;
  _artifact_id?: string;
}

export interface RegistryRelationship {
  id: string;
  name?: string;
  description?: string;
  status?: string;
  source_entity_classes?: string[];
  target_entity_classes?: string[];
  cardinality?: string;
  fields?: EntityField[];
  linked_rules?: string[];
  linked_flows?: string[];
  evidence_ids?: string[];
  _source_file?: string;
}

export interface RegistryPhase {
  id: string;
  order?: number;
  cadence?: string;
  legacy_step?: string;
  status?: string;
  rules?: string[];
}

export interface RegistryEvidence {
  id: string;
  title?: string;
  source_type?: string;
  confidence?: string;
  status?: string;
  citation?: string;
  mapped_param_ids?: string[];
  mapped_rule_ids?: string[];
  mapped_flow_ids?: string[];
}

export interface RegistryInvariant {
  id: string;
  scope?: string;
  severity?: string;
  status?: string;
  expression_description?: string;
  linked_rule_ids?: string[];
}

export interface RegistryEvent {
  id: string;
  name?: string;
  category?: string;
  enacted_date?: string;
  effective_date?: string;
  status?: string;
  effects?: Array<{
    id?: string;
    parameter_id?: string;
    field?: string;
    before?: unknown;
    after?: unknown;
    status?: string;
  }>;
}

export interface RegistryScenario {
  id: string;
  name?: string;
  description?: string;
  status?: string;
  timeline?: { start_date: string; end_date: string; cadence?: string };
  included_events?: string[];
  event_selections?: Array<{ id: string; mode?: string }>;
  enabled_rules?: string[];
  tracked_invariants?: string[];
  parameter_overrides?: Record<string, unknown>;
  success_criteria?: Record<string, unknown>;
  _source_file?: string;
}

export interface RegistryRegime {
  id: string;
  name?: string;
  description?: string;
  status?: string;
  timeline?: { start_date: string; end_date?: string; cadence?: string };
  parameter_overrides?: Array<{
    parameter_id?: string;
    field?: string;
    note?: string;
    after?: unknown;
  }>;
  enabled_events?: string[];
  evidence_ids?: string[];
  _source_file?: string;
}

export interface RegistryIntervention {
  id: string;
  name?: string;
  description?: string;
  status?: string;
  trigger?: Record<string, unknown>;
  actions?: Array<{
    parameter_id?: string;
    field?: string;
    after?: unknown;
    note?: string;
  }>;
  evidence_ids?: string[];
  _source_file?: string;
}

export interface EventEffect {
  event_id: string;
  effect_id: string | null;
  parameter_id: string | null;
  field: string | null;
  before: unknown;
  after: unknown;
  status: string | null;
}

export interface TraceRecord {
  parameter: { id: string; name?: string; status?: string; missing?: boolean };
  rules: Array<{ id: string; name?: string; status?: string }>;
  flows: Array<{ id: string; name?: string; status?: string }>;
  evidence: Array<{ id: string; title?: string; status?: string }>;
  events: Array<{ id: string; name?: string; status?: string }>;
  event_effects: EventEffect[];
}

export interface UnifiedRegistryIndex {
  generated_at: string;
  source_root?: string;
  default_trace_parameter_id?: string;
  counts: Record<string, number>;
  artifacts: Array<{
    file: string;
    registry_type: string;
    declared_registry_type?: string | null;
    id: string | null;
    status: string | null;
    version: string | null;
  }>;
  entities: RegistryEntity[];
  relationships: RegistryRelationship[];
  parameters: RegistryParameter[];
  rules: RegistryRule[];
  phases: RegistryPhase[];
  flows: RegistryFlow[];
  evidence: RegistryEvidence[];
  invariants: RegistryInvariant[];
  events: RegistryEvent[];
  regimes: RegistryRegime[];
  interventions: RegistryIntervention[];
  scenarios: RegistryScenario[];
  links: {
    parameters_to_rules: Array<{ parameter_id: string; rule_id: string; source: string }>;
    rules_to_flows: Array<{ rule_id: string; flow_id: string; source: string }>;
    evidence_to_targets: Array<{ evidence_id: string; target_type: string; target_id: string }>;
    events_to_effects: EventEffect[];
  };
  traces: Record<string, TraceRecord>;
}
