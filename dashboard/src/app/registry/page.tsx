"use client";

import { useEffect, useMemo, useState } from "react";
import {
  ArrowRight,
  Calendar,
  CheckCircle,
  Database,
  FileSearch,
  GitBranch,
  Link2,
  ScrollText,
  XCircle,
} from "lucide-react";

const TRACE_TYPE_ALL = "all";
const TRACE_PARAM_IDS = [
  "param.transfer.eitc_max_benefit_rate",
  "param.job_search.unemployed_search_prob",
];

/* ─── Typed interfaces matching actual JSON data ─── */

interface AuditInfo {
  verdict?: string | null;
  last_audited?: string | null;
  web_verified?: string | null;
  note?: string | null;
}

interface ParameterRecord {
  id: string;
  name?: string;
  type?: string;
  default?: unknown;
  units?: string;
  class?: string;
  status?: string;
  audit?: AuditInfo;
  source_ref?: string;
  consumed_by_rules?: string[];
  linked_flows?: string[];
  evidence_ids?: string[];
}

interface RuleRecord {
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
  evidence_ids?: string[];
  invariant_ids?: string[];
}

interface FlowRecord {
  id: string;
  source_entity_id?: string;
  sink_entity_id?: string;
  instrument?: string;
  phase_id?: string;
  status?: string;
  formula_summary?: string;
  linked_param_ids?: string[];
  linked_rule_ids?: string[];
}

interface EvidenceRecord {
  id: string;
  title?: string;
  source_type?: string;
  confidence?: string;
  status?: string;
  citation?: string;
  geography?: string;
  era_start?: number;
  era_end?: number;
  measurement_definition?: string;
}

interface EventEffect {
  id?: string;
  parameter_id?: string | null;
  field?: string | null;
  before?: unknown;
  after?: unknown;
  status?: string | null;
  note?: string | null;
}

interface EventRecord {
  id: string;
  name?: string;
  category?: string;
  enacted_date?: string;
  effective_date?: string;
  status?: string;
  description?: string;
  evidence_ids?: string[];
  effects?: EventEffect[];
}

interface FlatEventEffect {
  event_id: string;
  effect_id: string | null;
  parameter_id: string | null;
  field: string | null;
  before: unknown;
  after: unknown;
  status: string | null;
}

interface TraceRecord {
  parameter: ParameterRecord;
  rules: RuleRecord[];
  flows: FlowRecord[];
  evidence: EvidenceRecord[];
  events: EventRecord[];
  event_effects: FlatEventEffect[];
}

interface UnifiedRegistryIndex {
  generated_at: string;
  counts: Record<string, number>;
  traces: Record<string, TraceRecord>;
  default_trace_parameter_id?: string;
}

/* ─── Helpers ─── */

function prettyKey(key: string): string {
  return key
    .replace(/_/g, " ")
    .replace(/\b\w/g, (c) => c.toUpperCase());
}

function traceTypeFromParamId(paramId: string): string {
  const parts = paramId.split(".");
  return parts[1] || "other";
}

function prettifyEntityId(entityId: string): string {
  // "entity.firm.taxable_corporation" -> "Firm: Taxable Corporation"
  const parts = entityId.replace(/^entity\./, "").split(".");
  return parts.map((p) => prettyKey(p)).join(": ");
}

function formatDefault(val: unknown, units?: string): string {
  if (val === null || val === undefined) return "-";
  const formatted = typeof val === "number" ? String(val) : JSON.stringify(val);
  return units ? `${formatted} ${units}` : formatted;
}

/* ─── Badge component ─── */

function Badge({ children, variant = "default" }: { children: React.ReactNode; variant?: "default" | "blue" | "green" | "amber" | "red" | "purple" }) {
  const colors = {
    default: "bg-gray-100 text-gray-700 border-gray-200",
    blue: "bg-blue-50 text-blue-700 border-blue-200",
    green: "bg-emerald-50 text-emerald-700 border-emerald-200",
    amber: "bg-amber-50 text-amber-700 border-amber-200",
    red: "bg-red-50 text-red-700 border-red-200",
    purple: "bg-purple-50 text-purple-700 border-purple-200",
  };
  return (
    <span className={`inline-block px-2 py-0.5 rounded text-xs border font-medium ${colors[variant]}`}>
      {children}
    </span>
  );
}

function StatusBadge({ status }: { status?: string | null }) {
  if (!status) return null;
  const variant = status === "audited" ? "green" : status === "assumption" ? "amber" : status === "mixed" ? "blue" : "default";
  return <Badge variant={variant}>{status}</Badge>;
}

function ConfidenceBadge({ confidence }: { confidence?: string }) {
  if (!confidence) return null;
  const variant = confidence === "high" ? "green" : confidence === "medium" ? "amber" : confidence === "low" ? "red" : "default";
  return <Badge variant={variant}>{confidence}</Badge>;
}

function AuditVerdictIcon({ verdict }: { verdict?: string | null }) {
  if (!verdict) return <XCircle className="w-4 h-4 text-gray-400 inline" />;
  if (verdict.includes("🟢") || verdict.includes("green"))
    return <CheckCircle className="w-4 h-4 text-emerald-500 inline" />;
  if (verdict.includes("🔴") || verdict.includes("red"))
    return <XCircle className="w-4 h-4 text-red-500 inline" />;
  return <span className="text-sm">{verdict}</span>;
}

/* ─── ID list (for reads_params, emits_flows, etc.) ─── */

function IdList({ ids, label }: { ids?: string[]; label: string }) {
  if (!ids || ids.length === 0) return null;
  return (
    <div className="mt-2">
      <span className="text-xs text-gray-500 font-medium">{label}:</span>
      <div className="flex flex-wrap gap-1 mt-0.5">
        {ids.map((id) => (
          <code key={id} className="text-xs bg-gray-100 px-1.5 py-0.5 rounded text-gray-600">
            {id}
          </code>
        ))}
      </div>
    </div>
  );
}

/* ─── Main page ─── */

export default function RegistryPage() {
  const [data, setData] = useState<UnifiedRegistryIndex | null>(null);
  const [selectedParam, setSelectedParam] = useState<string>(TRACE_PARAM_IDS[0]);
  const [selectedType, setSelectedType] = useState<string>(TRACE_TYPE_ALL);

  useEffect(() => {
    fetch("/data/unified-registry-index.json")
      .then((r) => r.json())
      .then((payload: UnifiedRegistryIndex) => {
        setData(payload);
        const traceMap = payload.traces || {};
        const defaultId = payload.default_trace_parameter_id || TRACE_PARAM_IDS[0];
        const fallbackId = TRACE_PARAM_IDS.find((id) => Boolean(traceMap[id]));
        setSelectedParam(traceMap[defaultId] ? defaultId : fallbackId || defaultId);
      })
      .catch((err) => {
        console.error("Failed to load unified registry index", err);
      });
  }, []);

  const traceIds = useMemo(() => {
    if (!data) return TRACE_PARAM_IDS;
    const ids = Object.keys(data.traces || {});
    return ids.length > 0 ? [...new Set([...TRACE_PARAM_IDS, ...ids])].sort() : TRACE_PARAM_IDS;
  }, [data]);

  const traceTypes = useMemo(() => {
    const types = new Set<string>([TRACE_TYPE_ALL]);
    for (const paramId of traceIds) {
      types.add(traceTypeFromParamId(paramId));
    }
    return [...types];
  }, [traceIds]);

  const visibleTraceIds = useMemo(() => {
    if (selectedType === TRACE_TYPE_ALL) return traceIds;
    return traceIds.filter((paramId) => traceTypeFromParamId(paramId) === selectedType);
  }, [traceIds, selectedType]);

  useEffect(() => {
    if (visibleTraceIds.length === 0) return;
    if (!visibleTraceIds.includes(selectedParam)) {
      setSelectedParam(visibleTraceIds[0]);
    }
  }, [visibleTraceIds, selectedParam]);

  const trace = data?.traces?.[selectedParam] || null;

  // Build event lookup for resolving event names in effects table
  const eventMap = useMemo(() => {
    if (!trace) return new Map<string, EventRecord>();
    const m = new Map<string, EventRecord>();
    for (const ev of trace.events) {
      m.set(ev.id, ev);
    }
    return m;
  }, [trace]);

  // Build effect note lookup from events[].effects[]
  const effectNoteMap = useMemo(() => {
    if (!trace) return new Map<string, string>();
    const m = new Map<string, string>();
    for (const ev of trace.events) {
      for (const eff of ev.effects || []) {
        if (eff.id && eff.note) {
          m.set(eff.id, eff.note);
        }
      }
    }
    return m;
  }, [trace]);

  if (!data) {
    return (
      <div className="min-h-screen flex items-center justify-center bg-[var(--nc-cream)]">
        <div className="text-[var(--nc-dark-50)] text-lg">Loading unified registry index...</div>
      </div>
    );
  }

  const countKeys = [
    "artifact_files",
    "entities",
    "parameters",
    "rules",
    "phases",
    "flows",
    "evidence",
    "invariants",
    "events",
    "scenarios",
  ];

  return (
    <div className="min-h-screen bg-[var(--nc-cream)]">
      <section className="section-dark py-16 sm:py-20">
        <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
          <h1 className="heading-display text-4xl sm:text-5xl text-white mb-4">Unified Registry</h1>
          <p className="text-gray-400 text-lg max-w-3xl">
            Vertical slices for taxation and labor in the unified 9-registry architecture.
            <span className="block text-sm mt-2">Index generated at {new Date(data.generated_at).toLocaleString()}</span>
          </p>
        </div>
      </section>

      <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 py-12 space-y-10">
        {/* Registry Counts */}
        <section>
          <h2 className="text-2xl font-semibold text-[var(--nc-dark)] mb-4 flex items-center gap-2">
            <Database className="w-6 h-6" />
            Registry Counts
          </h2>
          <div className="grid grid-cols-2 sm:grid-cols-3 lg:grid-cols-5 gap-4">
            {countKeys.map((key) => (
              <div key={key} className="card bg-white border border-gray-200">
                <div className="text-sm text-gray-500">{prettyKey(key)}</div>
                <div className="text-2xl font-semibold text-[var(--nc-dark)]">{data.counts[key] ?? 0}</div>
              </div>
            ))}
          </div>
        </section>

        {/* Trace selector */}
        <section className="space-y-4">
          <h2 className="text-2xl font-semibold text-[var(--nc-dark)] mb-2 flex items-center gap-2">
            <FileSearch className="w-6 h-6" />
            Parameter Trace
          </h2>
          <p className="text-[var(--nc-dark-60)] text-sm">
            Click a parameter ID to trace to linked rule, flow, evidence, and policy events.
          </p>
          <div className="flex flex-wrap gap-2">
            {traceTypes.map((traceType) => (
              <button
                key={traceType}
                onClick={() => setSelectedType(traceType)}
                className={`px-3 py-1 rounded-full text-xs border transition ${
                  selectedType === traceType
                    ? "bg-[var(--nc-dark)] text-white border-[var(--nc-dark)]"
                    : "bg-white text-[var(--nc-dark)] border-gray-300 hover:border-[var(--nc-dark)]"
                }`}
              >
                {traceType === TRACE_TYPE_ALL ? "all" : traceType}
              </button>
            ))}
          </div>
          <div className="flex flex-wrap gap-2">
            {visibleTraceIds.map((paramId) => (
              <button
                key={paramId}
                onClick={() => setSelectedParam(paramId)}
                className={`px-3 py-2 rounded-lg text-sm border transition ${
                  selectedParam === paramId
                    ? "bg-[var(--nc-blue)] text-white border-[var(--nc-blue)]"
                    : "bg-white text-[var(--nc-dark)] border-gray-300 hover:border-[var(--nc-blue)]"
                }`}
              >
                {paramId}
              </button>
            ))}
            {visibleTraceIds.length === 0 && (
              <div className="text-sm text-[var(--nc-dark-60)]">No parameters for selected filter.</div>
            )}
          </div>

          {!trace ? (
            <div className="card bg-white border border-amber-300 text-amber-800">
              Trace data missing for selected parameter.
            </div>
          ) : (
            <div className="space-y-4">

              {/* ── Parameter card (full width) ── */}
              <div className="card bg-white border border-gray-200">
                <h3 className="font-semibold text-[var(--nc-dark)] mb-3 flex items-center gap-2">
                  <Link2 className="w-4 h-4" />
                  Parameter
                </h3>
                <div className="flex flex-wrap items-center gap-2 mb-2">
                  <span className="text-base font-medium text-[var(--nc-dark)]">
                    {trace.parameter.name || "(no display name)"}
                  </span>
                  {trace.parameter.type && <Badge variant="purple">{trace.parameter.type}</Badge>}
                  {trace.parameter.class && <Badge>{trace.parameter.class}</Badge>}
                  <StatusBadge status={trace.parameter.status} />
                </div>
                <code className="text-sm text-gray-500 block mb-2">{trace.parameter.id}</code>

                <div className="grid grid-cols-1 sm:grid-cols-2 gap-x-8 gap-y-1 text-sm mt-3">
                  <div>
                    <span className="text-gray-500">Default:</span>{" "}
                    <span className="font-mono text-[var(--nc-dark)]">
                      {formatDefault(trace.parameter.default, trace.parameter.units)}
                    </span>
                  </div>
                  {trace.parameter.source_ref && (
                    <div>
                      <span className="text-gray-500">Source ref:</span>{" "}
                      <code className="text-xs text-gray-600">{trace.parameter.source_ref}</code>
                    </div>
                  )}
                </div>

                {/* Audit info */}
                {trace.parameter.audit && (
                  <div className="mt-3 p-2 bg-gray-50 rounded border border-gray-100 text-sm">
                    <div className="flex items-center gap-2 mb-1">
                      <AuditVerdictIcon verdict={trace.parameter.audit.verdict} />
                      <span className="text-gray-500">Audit</span>
                      {trace.parameter.audit.last_audited && (
                        <span className="text-xs text-gray-400">
                          Last: {trace.parameter.audit.last_audited}
                        </span>
                      )}
                    </div>
                    {trace.parameter.audit.note && (
                      <p className="text-xs text-gray-600 mt-1">{trace.parameter.audit.note}</p>
                    )}
                  </div>
                )}

                <IdList ids={trace.parameter.consumed_by_rules} label="Consumed by rules" />
                <IdList ids={trace.parameter.linked_flows} label="Linked flows" />
                <IdList ids={trace.parameter.evidence_ids} label="Evidence" />
              </div>

              {/* ── Rules ── */}
              <div>
                <h3 className="font-semibold text-[var(--nc-dark)] mb-3 flex items-center gap-2">
                  <ArrowRight className="w-4 h-4" />
                  Rules
                  <span className="text-xs text-gray-400 font-normal">({trace.rules.length})</span>
                </h3>
                {trace.rules.length === 0 ? (
                  <div className="card bg-white border border-gray-200 text-sm text-gray-500">No linked rules</div>
                ) : (
                  <div className="space-y-3">
                    {trace.rules.map((rule) => (
                      <div key={rule.id} className="card bg-white border border-gray-200">
                        <div className="flex flex-wrap items-center gap-2 mb-1">
                          <span className="font-medium text-[var(--nc-dark)]">{rule.name || rule.id}</span>
                          {rule.phase_id && <Badge variant="blue">{rule.phase_id}</Badge>}
                          <StatusBadge status={rule.status} />
                        </div>
                        <code className="text-xs text-gray-400 block">{rule.id}</code>
                        {rule.intent && (
                          <p className="text-sm text-gray-600 mt-2">{rule.intent}</p>
                        )}
                        {rule.function_path && (
                          <div className="mt-2">
                            <span className="text-xs text-gray-500">Function:</span>{" "}
                            <code className="text-xs text-gray-600 bg-gray-50 px-1 py-0.5 rounded">{rule.function_path}</code>
                          </div>
                        )}
                        <IdList ids={rule.reads_params} label="Reads params" />
                        <IdList ids={rule.reads_entities} label="Reads entities" />
                        <IdList ids={rule.writes_entities} label="Writes entities" />
                        <IdList ids={rule.emits_flows} label="Emits flows" />
                        <IdList ids={rule.evidence_ids} label="Evidence" />
                        <IdList ids={rule.invariant_ids} label="Invariants" />
                      </div>
                    ))}
                  </div>
                )}
              </div>

              {/* ── Flows ── */}
              <div>
                <h3 className="font-semibold text-[var(--nc-dark)] mb-3 flex items-center gap-2">
                  <GitBranch className="w-4 h-4" />
                  Flows
                  <span className="text-xs text-gray-400 font-normal">({trace.flows.length})</span>
                </h3>
                {trace.flows.length === 0 ? (
                  <div className="card bg-white border border-gray-200 text-sm text-gray-500">No linked flows</div>
                ) : (
                  <div className="space-y-3">
                    {trace.flows.map((flow) => (
                      <div key={flow.id} className="card bg-white border border-gray-200">
                        <div className="flex flex-wrap items-center gap-2 mb-1">
                          {flow.source_entity_id && flow.sink_entity_id ? (
                            <span className="font-medium text-[var(--nc-dark)]">
                              {prettifyEntityId(flow.source_entity_id)}{" "}
                              <ArrowRight className="w-3.5 h-3.5 inline mx-1 text-gray-400" />{" "}
                              {prettifyEntityId(flow.sink_entity_id)}
                            </span>
                          ) : (
                            <span className="font-medium text-[var(--nc-dark)]">{flow.id}</span>
                          )}
                          {flow.instrument && <Badge variant="purple">{flow.instrument}</Badge>}
                          {flow.phase_id && <Badge variant="blue">{flow.phase_id}</Badge>}
                          <StatusBadge status={flow.status} />
                        </div>
                        <code className="text-xs text-gray-400 block">{flow.id}</code>
                        {flow.formula_summary && (
                          <div className="mt-2">
                            <span className="text-xs text-gray-500">Formula:</span>{" "}
                            <code className="text-sm text-gray-700 bg-gray-50 px-1.5 py-0.5 rounded">{flow.formula_summary}</code>
                          </div>
                        )}
                        <IdList ids={flow.linked_param_ids} label="Linked params" />
                        <IdList ids={flow.linked_rule_ids} label="Linked rules" />
                      </div>
                    ))}
                  </div>
                )}
              </div>

              {/* ── Evidence ── */}
              <div>
                <h3 className="font-semibold text-[var(--nc-dark)] mb-3 flex items-center gap-2">
                  <ScrollText className="w-4 h-4" />
                  Evidence
                  <span className="text-xs text-gray-400 font-normal">({trace.evidence.length})</span>
                </h3>
                {trace.evidence.length === 0 ? (
                  <div className="card bg-white border border-gray-200 text-sm text-gray-500">No linked evidence</div>
                ) : (
                  <div className="space-y-3">
                    {trace.evidence.map((item) => (
                      <div key={item.id} className="card bg-white border border-gray-200">
                        <div className="flex flex-wrap items-center gap-2 mb-1">
                          <span className="font-medium text-[var(--nc-dark)]">{item.title || item.id}</span>
                          {item.source_type && <Badge>{item.source_type.replace(/_/g, " ")}</Badge>}
                          <ConfidenceBadge confidence={item.confidence} />
                          <StatusBadge status={item.status} />
                        </div>
                        <code className="text-xs text-gray-400 block">{item.id}</code>
                        {item.citation && (
                          <p className="text-sm text-gray-600 mt-2 italic">{item.citation}</p>
                        )}
                        <div className="flex flex-wrap gap-x-6 gap-y-1 mt-2 text-sm">
                          {item.geography && (
                            <div>
                              <span className="text-gray-500">Geography:</span>{" "}
                              <span className="text-gray-700">{item.geography}</span>
                            </div>
                          )}
                          {(item.era_start || item.era_end) && (
                            <div>
                              <span className="text-gray-500">Era:</span>{" "}
                              <span className="text-gray-700">
                                {item.era_start ?? "?"}&ndash;{item.era_end ?? "present"}
                              </span>
                            </div>
                          )}
                        </div>
                        {item.measurement_definition && (
                          <p className="text-xs text-gray-500 mt-2">{item.measurement_definition}</p>
                        )}
                      </div>
                    ))}
                  </div>
                )}
              </div>

              {/* ── Events ── */}
              <div>
                <h3 className="font-semibold text-[var(--nc-dark)] mb-3 flex items-center gap-2">
                  <Calendar className="w-4 h-4" />
                  Events
                  <span className="text-xs text-gray-400 font-normal">({trace.events.length})</span>
                </h3>
                {trace.events.length === 0 ? (
                  <div className="card bg-white border border-gray-200 text-sm text-gray-500">No linked events</div>
                ) : (
                  <div className="space-y-3">
                    {trace.events.map((event) => (
                      <div key={event.id} className="card bg-white border border-gray-200">
                        <div className="flex flex-wrap items-center gap-2 mb-1">
                          <span className="font-medium text-[var(--nc-dark)]">{event.name || event.id}</span>
                          {event.category && <Badge variant="purple">{event.category.replace(/_/g, " ")}</Badge>}
                          <StatusBadge status={event.status} />
                        </div>
                        <code className="text-xs text-gray-400 block">{event.id}</code>
                        {event.description && (
                          <p className="text-sm text-gray-600 mt-2">{event.description}</p>
                        )}
                        <div className="flex flex-wrap gap-x-6 gap-y-1 mt-2 text-sm">
                          {event.enacted_date && (
                            <div>
                              <span className="text-gray-500">Enacted:</span>{" "}
                              <span className="text-gray-700">{event.enacted_date}</span>
                            </div>
                          )}
                          {event.effective_date && (
                            <div>
                              <span className="text-gray-500">Effective:</span>{" "}
                              <span className="text-gray-700">{event.effective_date}</span>
                            </div>
                          )}
                        </div>
                      </div>
                    ))}
                  </div>
                )}
              </div>

              {/* ── Event Effects table ── */}
              <div className="card bg-white border border-gray-200">
                <h3 className="font-semibold text-[var(--nc-dark)] mb-3">Event Effects</h3>
                <div className="overflow-x-auto">
                  <table className="w-full text-sm">
                    <thead>
                      <tr className="text-left text-gray-500 border-b border-gray-200">
                        <th className="pb-2 pr-4">Event</th>
                        <th className="pb-2 pr-4">Field</th>
                        <th className="pb-2 pr-4">Before</th>
                        <th className="pb-2 pr-4">After</th>
                        <th className="pb-2 pr-4">Status</th>
                        <th className="pb-2 pr-4">Note</th>
                      </tr>
                    </thead>
                    <tbody>
                      {trace.event_effects.map((effect, idx) => {
                        const ev = eventMap.get(effect.event_id);
                        const note = effect.effect_id ? effectNoteMap.get(effect.effect_id) : undefined;
                        return (
                          <tr key={`${effect.event_id}-${idx}`} className="border-b border-gray-100">
                            <td className="py-2 pr-4">
                              <div className="font-medium text-gray-700">{ev?.name || effect.event_id}</div>
                              {ev?.name && <div className="text-xs text-gray-400">{effect.event_id}</div>}
                            </td>
                            <td className="py-2 pr-4 font-mono text-xs">{effect.field || "-"}</td>
                            <td className="py-2 pr-4 whitespace-pre-wrap font-mono text-xs">{JSON.stringify(effect.before)}</td>
                            <td className="py-2 pr-4 whitespace-pre-wrap font-mono text-xs">{JSON.stringify(effect.after)}</td>
                            <td className="py-2 pr-4"><StatusBadge status={effect.status} /></td>
                            <td className="py-2 pr-4 text-xs text-gray-500">{note || "-"}</td>
                          </tr>
                        );
                      })}
                      {trace.event_effects.length === 0 && (
                        <tr>
                          <td className="py-2 pr-4 text-gray-500" colSpan={6}>
                            No event effects for this parameter.
                          </td>
                        </tr>
                      )}
                    </tbody>
                  </table>
                </div>
              </div>

            </div>
          )}
        </section>
      </div>
    </div>
  );
}
