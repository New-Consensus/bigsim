"use client";

import { useEffect, useMemo, useState } from "react";
import { AlertTriangle, X } from "lucide-react";
import { StatusBadge } from "./StatusBadge";
import { CrossLink } from "./CrossLink";
import type { UnifiedRegistryIndex, RegistryInvariant } from "./types";

const SEVERITY_ORDER: Record<string, number> = {
  critical: 0,
  high: 1,
  medium: 2,
  low: 3,
};

function severityColor(severity: string | undefined): string {
  switch (severity) {
    case "critical": return "bg-red-50 text-red-700 border-red-200";
    case "high": return "bg-orange-50 text-orange-700 border-orange-200";
    case "medium": return "bg-yellow-50 text-yellow-700 border-yellow-200";
    case "low": return "bg-gray-100 text-gray-600 border-gray-200";
    default: return "bg-gray-100 text-gray-500 border-gray-200";
  }
}

function severityIconColor(severity: string | undefined): string {
  switch (severity) {
    case "critical": return "text-red-500";
    case "high": return "text-orange-500";
    case "medium": return "text-yellow-500";
    default: return "text-gray-400";
  }
}

function InvariantDetail({ invariant }: { invariant: RegistryInvariant }) {
  return (
    <div className="space-y-4">
      {/* Header */}
      <div>
        <div className="flex flex-wrap items-center gap-2 mb-1">
          <h3 className="font-mono font-bold text-lg text-[var(--nc-dark)] break-all">{invariant.id}</h3>
          <StatusBadge status={invariant.status} />
          {invariant.severity && (
            <span
              className={`inline-flex items-center px-1.5 py-0.5 rounded text-xs font-medium border ${severityColor(invariant.severity)}`}
            >
              {invariant.severity}
            </span>
          )}
        </div>
        {invariant.scope && (
          <div className="text-xs text-gray-500 mb-2">
            Scope: <span className="font-mono">{invariant.scope}</span>
          </div>
        )}
      </div>

      {/* Expression */}
      {invariant.expression_description && (
        <div className="p-3 bg-gray-50 rounded-lg border border-gray-200">
          <div className="text-xs text-gray-500 uppercase tracking-wide font-semibold mb-1">Expression</div>
          <p className="text-sm text-gray-700">{invariant.expression_description}</p>
        </div>
      )}

      {/* Linked rules */}
      {invariant.linked_rule_ids && invariant.linked_rule_ids.length > 0 && (
        <div>
          <h4 className="text-sm font-semibold text-[var(--nc-dark)] mb-1">
            Linked Rules ({invariant.linked_rule_ids.length})
          </h4>
          <ul className="space-y-0.5">
            {invariant.linked_rule_ids.map((id) => (
              <li key={id} className="text-xs truncate"><CrossLink id={id} type="rule" /></li>
            ))}
          </ul>
        </div>
      )}
    </div>
  );
}

interface InvariantBrowseProps {
  data: UnifiedRegistryIndex;
  initialSelectedId?: string;
  onSelectId?: (id: string | null) => void;
}

export function InvariantBrowse({ data, initialSelectedId, onSelectId }: InvariantBrowseProps) {
  const [severityFilter, setSeverityFilter] = useState("all");
  const [statusFilter, setStatusFilter] = useState("all");
  const [selectedId, setSelectedIdInternal] = useState<string | null>(initialSelectedId ?? null);

  useEffect(() => {
    setSelectedIdInternal(initialSelectedId ?? null);
  }, [initialSelectedId]);

  function setSelectedId(id: string | null) {
    setSelectedIdInternal(id);
    onSelectId?.(id);
  }

  const invariants = useMemo(() => {
    return [...data.invariants].sort((a, b) => {
      const sa = SEVERITY_ORDER[a.severity ?? ""] ?? 99;
      const sb = SEVERITY_ORDER[b.severity ?? ""] ?? 99;
      return sa - sb;
    });
  }, [data.invariants]);

  const severities = useMemo(() => {
    const set = new Set(invariants.map((i) => i.severity).filter(Boolean) as string[]);
    return [
      "all",
      ...Array.from(set).sort((a, b) => (SEVERITY_ORDER[a] ?? 99) - (SEVERITY_ORDER[b] ?? 99)),
    ];
  }, [invariants]);

  const statuses = useMemo(() => {
    const set = new Set(invariants.map((i) => i.status).filter(Boolean) as string[]);
    return ["all", ...Array.from(set).sort()];
  }, [invariants]);

  const filtered = useMemo(() => {
    return invariants.filter((i) => {
      if (severityFilter !== "all" && i.severity !== severityFilter) return false;
      if (statusFilter !== "all" && i.status !== statusFilter) return false;
      return true;
    });
  }, [invariants, severityFilter, statusFilter]);

  const selectedInvariant = selectedId ? invariants.find((i) => i.id === selectedId) ?? null : null;

  return (
    <div className="space-y-4">
      {/* Filters */}
      <div className="space-y-3">
        <div className="flex items-center gap-2 flex-wrap">
          <span className="text-xs text-gray-500 font-medium">Severity:</span>
          {severities.map((s) => (
            <button
              key={s}
              onClick={() => setSeverityFilter(s)}
              className={`px-2 py-0.5 rounded-full text-xs border transition ${
                severityFilter === s
                  ? "bg-[var(--nc-dark)] text-white border-[var(--nc-dark)]"
                  : "bg-white text-gray-600 border-gray-300 hover:border-gray-500"
              }`}
            >
              {s}
            </button>
          ))}
        </div>
        <div className="flex items-center gap-2 flex-wrap">
          <span className="text-xs text-gray-500 font-medium">Status:</span>
          {statuses.map((s) => (
            <button
              key={s}
              onClick={() => setStatusFilter(s)}
              className={`px-2 py-0.5 rounded-full text-xs border transition ${
                statusFilter === s
                  ? "bg-[var(--nc-dark)] text-white border-[var(--nc-dark)]"
                  : "bg-white text-gray-600 border-gray-300 hover:border-gray-500"
              }`}
            >
              {s}
            </button>
          ))}
        </div>
        <div className="text-xs text-gray-500">
          {filtered.length} of {invariants.length} invariants
        </div>
      </div>

      {/* Layout: list + detail */}
      <div className="grid grid-cols-1 lg:grid-cols-2 gap-4 items-start">
        {/* List */}
        <div className="space-y-1.5 max-h-[70vh] overflow-y-auto pr-1">
          {filtered.map((inv) => {
            const isSelected = selectedId === inv.id;
            const ruleCount = inv.linked_rule_ids?.length ?? 0;
            return (
              <button
                key={inv.id}
                onClick={() => setSelectedId(isSelected ? null : inv.id)}
                className={`w-full text-left p-3 rounded-lg border transition ${
                  isSelected
                    ? "bg-blue-50 border-[var(--nc-blue)] shadow-sm"
                    : "bg-white border-gray-200 hover:border-gray-400"
                }`}
              >
                <div className="flex items-start justify-between gap-2">
                  <div className="flex-1 min-w-0">
                    <div className="flex items-center gap-1.5 mb-1 flex-wrap">
                      <AlertTriangle
                        className={`w-3.5 h-3.5 shrink-0 ${severityIconColor(inv.severity)}`}
                      />
                      <span className="font-mono text-sm font-semibold text-[var(--nc-dark)] truncate">
                        {inv.id}
                      </span>
                    </div>
                    {inv.expression_description && (
                      <p className="text-xs text-gray-600 line-clamp-2">{inv.expression_description}</p>
                    )}
                    {inv.scope && (
                      <div className="mt-1 text-xs text-gray-400">Scope: {inv.scope}</div>
                    )}
                  </div>
                  <div className="flex flex-col items-end gap-1 shrink-0">
                    {inv.severity && (
                      <span
                        className={`inline-flex items-center px-1.5 py-0.5 rounded text-[10px] font-medium border ${severityColor(inv.severity)}`}
                      >
                        {inv.severity}
                      </span>
                    )}
                    <StatusBadge status={inv.status} />
                    {ruleCount > 0 && (
                      <span className="text-xs text-gray-400">{ruleCount} rules</span>
                    )}
                  </div>
                </div>
              </button>
            );
          })}
          {filtered.length === 0 && (
            <div className="text-sm text-gray-500 p-4 text-center">
              No invariants match the current filters.
            </div>
          )}
        </div>

        {/* Detail panel */}
        {selectedInvariant ? (
          <div className="card bg-white border border-gray-200 sticky top-4">
            <div className="flex items-center justify-between mb-3">
              <span className="text-xs text-gray-500 uppercase tracking-wide font-semibold">
                Invariant Detail
              </span>
              <button
                onClick={() => setSelectedId(null)}
                className="text-gray-400 hover:text-gray-600 transition"
              >
                <X className="w-4 h-4" />
              </button>
            </div>
            <InvariantDetail invariant={selectedInvariant} />
          </div>
        ) : (
          <div className="hidden lg:flex items-center justify-center p-12 rounded-lg border border-dashed border-gray-300 text-gray-400 text-sm">
            Select an invariant to see details
          </div>
        )}
      </div>
    </div>
  );
}
