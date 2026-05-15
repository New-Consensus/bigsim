"use client";

import { useEffect, useMemo, useState } from "react";
import { ArrowRight, Link2, ScrollText, X } from "lucide-react";
import { StatusBadge } from "./StatusBadge";
import { CrossLink } from "./CrossLink";
import type { UnifiedRegistryIndex, RegistryParameter, TraceRecord, EventEffect } from "./types";

function inferDomain(paramId: string): string {
  const parts = paramId.split(".");
  return parts[1] ?? "other";
}

function formatDefault(param: RegistryParameter): string {
  const val = param.default;
  if (val === "" || val === null || val === undefined) return "";
  if (typeof val === "boolean") return String(val);
  const num = Number(val);
  if (isNaN(num)) return String(val);
  if (param.units === "usd_per_month") return `$${num.toLocaleString()}/mo`;
  if (param.units === "usd") return `$${num.toLocaleString()}`;
  if (param.units === "fraction" || param.units === "rate") return `${(num * 100).toFixed(1)}%`;
  if (param.units === "percent") return `${num}%`;
  if (param.units === "months" || param.units === "month") return `${num} mo`;
  if (param.units === "years" || param.units === "year") return `${num} yr`;
  if (param.units === "count") return num.toLocaleString();
  return String(num);
}

function ParamDetail({
  param,
  trace,
}: {
  param: RegistryParameter;
  trace: TraceRecord | null;
}) {
  const defaultVal = formatDefault(param);

  const verdict = param.audit?.verdict ?? param.verdict;
  const lastAudited = param.audit?.last_audited ?? param.last_audited;
  const auditNote = param.audit?.note ?? param.audit_note;

  return (
    <div className="space-y-4">
      {/* Header */}
      <div>
        <div className="flex flex-wrap items-center gap-2 mb-1">
          <h3 className="font-mono font-bold text-lg text-[var(--nc-dark)] break-all">{param.name ?? param.id}</h3>
          <StatusBadge status={param.status} />
          {param.class && (
            <span className="inline-flex items-center px-1.5 py-0.5 rounded text-xs font-medium bg-blue-50 text-blue-700 border border-blue-200">
              {param.class}
            </span>
          )}
        </div>
        <div className="font-mono text-xs text-[var(--nc-dark-50)] mb-2">{param.id}</div>

        {/* Description */}
        {param.description && (
          <p className="text-sm text-[var(--nc-dark-70)] mb-3">{param.description}</p>
        )}

        <div className="grid grid-cols-2 sm:grid-cols-3 gap-3 text-sm">
          {defaultVal && (
            <div>
              <div className="text-xs text-gray-500 uppercase tracking-wide mb-0.5">Default</div>
              <div className="font-mono text-[var(--nc-dark)]">{defaultVal}</div>
            </div>
          )}
          {param.units && (
            <div>
              <div className="text-xs text-gray-500 uppercase tracking-wide mb-0.5">Units</div>
              <div className="font-mono text-[var(--nc-dark)]">{param.units}</div>
            </div>
          )}
          {param.type && (
            <div>
              <div className="text-xs text-gray-500 uppercase tracking-wide mb-0.5">Type</div>
              <div className="font-mono text-[var(--nc-dark)]">{param.type}</div>
            </div>
          )}
          {param.value_shape && (
            <div>
              <div className="text-xs text-gray-500 uppercase tracking-wide mb-0.5">Value Shape</div>
              <div className="font-mono text-[var(--nc-dark)]">{param.value_shape.replace(/_/g, " ")}</div>
            </div>
          )}
          {param.time_behavior && (
            <div>
              <div className="text-xs text-gray-500 uppercase tracking-wide mb-0.5">Time Behavior</div>
              <div className="font-mono text-[var(--nc-dark)]">{param.time_behavior.replace(/_/g, " ")}</div>
            </div>
          )}
          {param.audit_method && (
            <div>
              <div className="text-xs text-gray-500 uppercase tracking-wide mb-0.5">Audit Method</div>
              <div className="font-mono text-[var(--nc-dark)]">{param.audit_method.replace(/_/g, " ")}</div>
            </div>
          )}
          {param.historical_range && param.historical_range.length === 2 && (
            <div>
              <div className="text-xs text-gray-500 uppercase tracking-wide mb-0.5">Range</div>
              <div className="font-mono text-[var(--nc-dark)]">
                {param.units === "fraction" || param.units === "rate"
                  ? `${(param.historical_range[0] * 100).toFixed(1)}% – ${(param.historical_range[1] * 100).toFixed(1)}%`
                  : `${param.historical_range[0]} – ${param.historical_range[1]}`}
              </div>
            </div>
          )}
          {param.data_kind && (
            <div>
              <div className="text-xs text-gray-500 uppercase tracking-wide mb-0.5">Data Kind</div>
              <div className="font-mono text-[var(--nc-dark)]">{param.data_kind.replace(/_/g, " ")}</div>
            </div>
          )}
        </div>
      </div>

      {/* Value note — plain English explanation */}
      {param.value_note && (
        <div className="p-3 bg-blue-50 rounded-lg text-sm text-blue-900 border border-blue-200">
          <div className="text-xs text-blue-600 uppercase tracking-wide font-semibold mb-1">What this means</div>
          <p className="text-xs leading-relaxed">{param.value_note}</p>
        </div>
      )}

      {/* Impact */}
      {param.impact && (
        <div className="p-3 bg-purple-50 rounded-lg text-sm border border-purple-200">
          <div className="text-xs text-purple-600 uppercase tracking-wide font-semibold mb-1">Impact</div>
          <p className="text-xs text-purple-900 leading-relaxed">{param.impact}</p>
        </div>
      )}

      {/* Historical range note */}
      {param.historical_range_note && (
        <div className="p-3 bg-gray-50 rounded-lg text-sm border border-gray-200">
          <div className="text-xs text-gray-500 uppercase tracking-wide font-semibold mb-1">Range Notes</div>
          <p className="text-xs text-gray-700 leading-relaxed">{param.historical_range_note}</p>
        </div>
      )}

      {/* Sources */}
      {param.sources && param.sources.length > 0 && (
        <div>
          <div className="text-xs text-gray-500 uppercase tracking-wide font-semibold mb-1">Sources</div>
          <ul className="space-y-0.5">
            {param.sources.map((src, i) => (
              <li key={i} className="text-xs text-gray-600 flex items-start gap-1.5">
                <span className="text-gray-400 mt-0.5 shrink-0">-</span>
                <span>{src}</span>
              </li>
            ))}
          </ul>
        </div>
      )}

      {/* Audit */}
      {(verdict || auditNote) && (
        <div className="p-3 bg-gray-50 rounded-lg text-sm border border-gray-200">
          <div className="flex items-center gap-2 mb-1">
            <span className="text-xs text-gray-500 uppercase tracking-wide font-semibold">Audit</span>
            {verdict && <span>{verdict}</span>}
            {lastAudited && (
              <span className="text-xs text-gray-400">Last: {lastAudited}</span>
            )}
          </div>
          {auditNote && <p className="text-xs text-gray-600 leading-relaxed">{auditNote}</p>}
        </div>
      )}

      {/* Assumption note */}
      {param.assumption_note && (
        <div className="p-3 bg-amber-50 rounded-lg text-xs text-amber-700 border border-amber-200">
          {param.assumption_note}
        </div>
      )}

      {/* Trace */}
      {trace && (
        <>
          {/* Rules */}
          {trace.rules.length > 0 && (
            <div>
              <h4 className="flex items-center gap-1.5 text-sm font-semibold text-[var(--nc-dark)] mb-2">
                <ArrowRight className="w-3.5 h-3.5" />
                Rules ({trace.rules.length})
              </h4>
              <ul className="space-y-1">
                {trace.rules.map((rule) => (
                  <li key={rule.id} className="flex items-center gap-2 text-xs">
                    <StatusBadge status={rule.status} />
                    <CrossLink id={rule.id} type="rule" />
                    {rule.name && <span className="text-gray-500">— {rule.name}</span>}
                  </li>
                ))}
              </ul>
            </div>
          )}

          {/* Flows */}
          {trace.flows.length > 0 && (
            <div>
              <h4 className="flex items-center gap-1.5 text-sm font-semibold text-[var(--nc-dark)] mb-2">
                <Link2 className="w-3.5 h-3.5" />
                Flows ({trace.flows.length})
              </h4>
              <ul className="space-y-1">
                {trace.flows.map((flow) => (
                  <li key={flow.id} className="text-xs">
                    <CrossLink id={flow.id} type="flow" />
                  </li>
                ))}
              </ul>
            </div>
          )}

          {/* Evidence */}
          {trace.evidence.length > 0 && (
            <div>
              <h4 className="flex items-center gap-1.5 text-sm font-semibold text-[var(--nc-dark)] mb-2">
                <ScrollText className="w-3.5 h-3.5" />
                Evidence ({trace.evidence.length})
              </h4>
              <ul className="space-y-1">
                {trace.evidence.map((ev) => (
                  <li key={ev.id} className="flex items-center gap-1 text-xs">
                    <CrossLink id={ev.id} type="evidence" />
                    {"title" in ev && ev.title ? (
                      <span className="text-gray-500">— {ev.title as string}</span>
                    ) : null}
                  </li>
                ))}
              </ul>
            </div>
          )}

          {/* Event effects */}
          {trace.event_effects.length > 0 && (
            <div>
              <h4 className="text-sm font-semibold text-[var(--nc-dark)] mb-2">
                Event Effects ({trace.event_effects.length})
              </h4>
              <div className="overflow-x-auto">
                <table className="w-full text-xs">
                  <thead>
                    <tr className="text-left text-gray-500 border-b border-gray-200">
                      <th className="pb-1.5 pr-3">Event</th>
                      <th className="pb-1.5 pr-3">Field</th>
                      <th className="pb-1.5 pr-3">Before</th>
                      <th className="pb-1.5 pr-3">After</th>
                    </tr>
                  </thead>
                  <tbody>
                    {trace.event_effects.map((effect: EventEffect, idx: number) => (
                      <tr key={`${effect.event_id}-${idx}`} className="border-b border-gray-100">
                        <td className="py-1.5 pr-3"><CrossLink id={effect.event_id} type="event" /></td>
                        <td className="py-1.5 pr-3">{effect.field ?? "-"}</td>
                        <td className="py-1.5 pr-3 font-mono">{JSON.stringify(effect.before)}</td>
                        <td className="py-1.5 pr-3 font-mono">{JSON.stringify(effect.after)}</td>
                      </tr>
                    ))}
                  </tbody>
                </table>
              </div>
            </div>
          )}
        </>
      )}

      {/* Source ref */}
      {param.source_ref && (
        <div className="text-xs text-gray-400 border-t border-gray-100 pt-3">
          Source: <span className="font-mono">{param.source_ref}</span>
        </div>
      )}
    </div>
  );
}

interface ParameterBrowseProps {
  data: UnifiedRegistryIndex;
  initialSelectedId?: string;
  onSelectId?: (id: string | null) => void;
}

export function ParameterBrowse({ data, initialSelectedId, onSelectId }: ParameterBrowseProps) {
  const [search, setSearch] = useState("");
  const [domainFilter, setDomainFilter] = useState("all");
  const [classFilter, setClassFilter] = useState("all");
  const [statusFilter, setStatusFilter] = useState("all");
  const [selectedId, setSelectedIdInternal] = useState<string | null>(initialSelectedId ?? null);

  useEffect(() => {
    setSelectedIdInternal(initialSelectedId ?? null);
  }, [initialSelectedId]);

  function setSelectedId(id: string | null) {
    setSelectedIdInternal(id);
    onSelectId?.(id);
  }

  const params = data.parameters;

  const domains = useMemo(() => {
    const set = new Set(params.map((p) => inferDomain(p.id)));
    return ["all", ...Array.from(set).sort()];
  }, [params]);

  const classes = useMemo(() => {
    const set = new Set(params.map((p) => p.class).filter(Boolean) as string[]);
    return ["all", ...Array.from(set).sort()];
  }, [params]);

  const statuses = useMemo(() => {
    const set = new Set(params.map((p) => p.status).filter(Boolean) as string[]);
    return ["all", ...Array.from(set).sort()];
  }, [params]);

  const filtered = useMemo(() => {
    const q = search.toLowerCase();
    return params.filter((p) => {
      if (domainFilter !== "all" && inferDomain(p.id) !== domainFilter) return false;
      if (classFilter !== "all" && p.class !== classFilter) return false;
      if (statusFilter !== "all" && p.status !== statusFilter) return false;
      if (q && !p.id.toLowerCase().includes(q) && !(p.name ?? "").toLowerCase().includes(q)) return false;
      return true;
    });
  }, [params, search, domainFilter, classFilter, statusFilter]);

  const selectedParam = selectedId ? params.find((p) => p.id === selectedId) ?? null : null;
  const selectedTrace = selectedId ? (data.traces[selectedId] ?? null) : null;

  function FacetBar({
    options,
    value,
    onChange,
    label,
  }: {
    options: string[];
    value: string;
    onChange: (v: string) => void;
    label: string;
  }) {
    return (
      <div className="flex items-center gap-2 flex-wrap">
        <span className="text-xs text-gray-500 font-medium">{label}:</span>
        {options.map((opt) => (
          <button
            key={opt}
            onClick={() => onChange(opt)}
            className={`px-2 py-0.5 rounded-full text-xs border transition ${
              value === opt
                ? "bg-[var(--nc-dark)] text-white border-[var(--nc-dark)]"
                : "bg-white text-gray-600 border-gray-300 hover:border-gray-500"
            }`}
          >
            {opt}
          </button>
        ))}
      </div>
    );
  }

  return (
    <div className="space-y-4">
      {/* Search + filters */}
      <div className="space-y-3">
        <input
          type="text"
          placeholder="Search parameters by name or ID…"
          value={search}
          onChange={(e) => setSearch(e.target.value)}
          className="w-full px-3 py-2 rounded-lg border border-gray-300 text-sm bg-white focus:outline-none focus:ring-2 focus:ring-[var(--nc-blue)] focus:border-transparent"
        />
        <FacetBar options={domains} value={domainFilter} onChange={setDomainFilter} label="Domain" />
        <FacetBar options={classes} value={classFilter} onChange={setClassFilter} label="Class" />
        <FacetBar options={statuses} value={statusFilter} onChange={setStatusFilter} label="Status" />
        <div className="text-xs text-gray-500">
          {filtered.length} of {params.length} parameters
        </div>
      </div>

      {/* Layout: list + detail */}
      <div className="grid grid-cols-1 lg:grid-cols-2 gap-4 items-start">
        {/* List */}
        <div className="space-y-1.5 max-h-[70vh] overflow-y-auto pr-1">
          {filtered.map((p) => {
            const defaultVal = formatDefault(p);
            const isSelected = selectedId === p.id;
            return (
              <button
                key={p.id}
                onClick={() => setSelectedId(isSelected ? null : p.id)}
                className={`w-full text-left p-3 rounded-lg border transition ${
                  isSelected
                    ? "bg-blue-50 border-[var(--nc-blue)] shadow-sm"
                    : "bg-white border-gray-200 hover:border-gray-400"
                }`}
              >
                <div className="flex items-start justify-between gap-2">
                  <div className="flex-1 min-w-0">
                    <div className="font-mono text-sm font-semibold text-[var(--nc-dark)] truncate">
                      {p.name ?? p.id}
                    </div>
                    <div className="font-mono text-xs text-gray-400 truncate">{p.id}</div>
                  </div>
                  <div className="flex items-center gap-1.5 shrink-0">
                    {defaultVal && (
                      <span className="font-mono text-xs text-gray-500">{defaultVal}</span>
                    )}
                    <StatusBadge status={p.status} />
                  </div>
                </div>
                {(p.description || p.class) && (
                  <div className="mt-1 text-xs text-gray-400 line-clamp-2">
                    {p.description ?? p.class}
                  </div>
                )}
              </button>
            );
          })}
          {filtered.length === 0 && (
            <div className="text-sm text-gray-500 p-4 text-center">No parameters match the current filters.</div>
          )}
        </div>

        {/* Detail panel */}
        {selectedParam ? (
          <div className="card bg-white border border-gray-200 sticky top-4">
            <div className="flex items-center justify-between mb-3">
              <span className="text-xs text-gray-500 uppercase tracking-wide font-semibold">Parameter Detail</span>
              <button
                onClick={() => setSelectedId(null)}
                className="text-gray-400 hover:text-gray-600 transition"
              >
                <X className="w-4 h-4" />
              </button>
            </div>
            <ParamDetail param={selectedParam} trace={selectedTrace} />
          </div>
        ) : (
          <div className="hidden lg:flex items-center justify-center p-12 rounded-lg border border-dashed border-gray-300 text-gray-400 text-sm">
            Select a parameter to see details
          </div>
        )}
      </div>
    </div>
  );
}
