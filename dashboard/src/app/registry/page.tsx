"use client";

import { useEffect, useMemo, useState } from "react";
import { ArrowRight, Database, FileSearch, Link2, ScrollText } from "lucide-react";

const TRACE_PARAM_ID = "param.transfer.eitc_max_benefit_rate";

interface RegistryRecord {
  id: string;
  name?: string;
  title?: string;
  status?: string;
}

interface EventEffect {
  event_id: string;
  effect_id: string | null;
  parameter_id: string | null;
  field: string | null;
  before: unknown;
  after: unknown;
  status: string | null;
}

interface TraceRecord {
  parameter: RegistryRecord;
  rules: RegistryRecord[];
  flows: RegistryRecord[];
  evidence: RegistryRecord[];
  events: RegistryRecord[];
  event_effects: EventEffect[];
}

interface UnifiedRegistryIndex {
  generated_at: string;
  counts: Record<string, number>;
  traces: Record<string, TraceRecord>;
  default_trace_parameter_id?: string;
}

function prettyKey(key: string): string {
  return key
    .replace(/_/g, " ")
    .replace(/\b\w/g, (c) => c.toUpperCase());
}

export default function RegistryPage() {
  const [data, setData] = useState<UnifiedRegistryIndex | null>(null);
  const [selectedParam, setSelectedParam] = useState<string>(TRACE_PARAM_ID);

  useEffect(() => {
    fetch("/data/unified-registry-index.json")
      .then((r) => r.json())
      .then((payload: UnifiedRegistryIndex) => {
        setData(payload);
        const defaultId = payload.default_trace_parameter_id || TRACE_PARAM_ID;
        if (payload.traces && payload.traces[defaultId]) {
          setSelectedParam(defaultId);
        }
      })
      .catch((err) => {
        console.error("Failed to load unified registry index", err);
      });
  }, []);

  const traceIds = useMemo(() => {
    if (!data) return [TRACE_PARAM_ID];
    const ids = Object.keys(data.traces || {});
    return ids.length > 0 ? ids.sort() : [TRACE_PARAM_ID];
  }, [data]);

  const trace = data?.traces?.[selectedParam] || null;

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
            First vertical slice for taxation in the unified 9-registry architecture.
            <span className="block text-sm mt-2">Index generated at {new Date(data.generated_at).toLocaleString()}</span>
          </p>
        </div>
      </section>

      <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 py-12 space-y-10">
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

        <section className="space-y-4">
          <h2 className="text-2xl font-semibold text-[var(--nc-dark)] mb-2 flex items-center gap-2">
            <FileSearch className="w-6 h-6" />
            Parameter Trace
          </h2>
          <p className="text-[var(--nc-dark-60)] text-sm">
            Click a parameter ID to trace to linked rule, flow, evidence, and policy events.
          </p>
          <div className="flex flex-wrap gap-2">
            {traceIds.map((paramId) => (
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
          </div>

          {!trace ? (
            <div className="card bg-white border border-amber-300 text-amber-800">
              Trace data missing for selected parameter.
            </div>
          ) : (
            <div className="grid grid-cols-1 lg:grid-cols-2 gap-4">
              <div className="card bg-white border border-gray-200">
                <h3 className="font-semibold text-[var(--nc-dark)] mb-3 flex items-center gap-2">
                  <Link2 className="w-4 h-4" />
                  Parameter
                </h3>
                <div className="text-sm text-gray-700">{trace.parameter.id}</div>
                <div className="text-base text-[var(--nc-dark)] mt-1">{trace.parameter.name || "(no display name)"}</div>
                <div className="text-xs text-gray-500 mt-1">status: {trace.parameter.status || "unknown"}</div>
              </div>

              <div className="card bg-white border border-gray-200">
                <h3 className="font-semibold text-[var(--nc-dark)] mb-3 flex items-center gap-2">
                  <ArrowRight className="w-4 h-4" />
                  Rules
                </h3>
                <ul className="space-y-2 text-sm text-gray-700">
                  {trace.rules.map((rule) => (
                    <li key={rule.id}>{rule.id}</li>
                  ))}
                  {trace.rules.length === 0 && <li>No linked rules</li>}
                </ul>
              </div>

              <div className="card bg-white border border-gray-200">
                <h3 className="font-semibold text-[var(--nc-dark)] mb-3 flex items-center gap-2">
                  <ArrowRight className="w-4 h-4" />
                  Flows
                </h3>
                <ul className="space-y-2 text-sm text-gray-700">
                  {trace.flows.map((flow) => (
                    <li key={flow.id}>{flow.id}</li>
                  ))}
                  {trace.flows.length === 0 && <li>No linked flows</li>}
                </ul>
              </div>

              <div className="card bg-white border border-gray-200">
                <h3 className="font-semibold text-[var(--nc-dark)] mb-3 flex items-center gap-2">
                  <ScrollText className="w-4 h-4" />
                  Evidence
                </h3>
                <ul className="space-y-2 text-sm text-gray-700">
                  {trace.evidence.map((item) => (
                    <li key={item.id}>{item.id}</li>
                  ))}
                  {trace.evidence.length === 0 && <li>No linked evidence</li>}
                </ul>
              </div>

              <div className="card bg-white border border-gray-200 lg:col-span-2">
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
                      </tr>
                    </thead>
                    <tbody>
                      {trace.event_effects.map((effect, idx) => (
                        <tr key={`${effect.event_id}-${idx}`} className="border-b border-gray-100">
                          <td className="py-2 pr-4">{effect.event_id}</td>
                          <td className="py-2 pr-4">{effect.field || "-"}</td>
                          <td className="py-2 pr-4 whitespace-pre-wrap">{JSON.stringify(effect.before)}</td>
                          <td className="py-2 pr-4 whitespace-pre-wrap">{JSON.stringify(effect.after)}</td>
                          <td className="py-2 pr-4">{effect.status || "unknown"}</td>
                        </tr>
                      ))}
                      {trace.event_effects.length === 0 && (
                        <tr>
                          <td className="py-2 pr-4" colSpan={5}>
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
