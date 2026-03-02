"use client";

import { useEffect, useMemo, useState } from "react";
import { X } from "lucide-react";
import { StatusBadge } from "./StatusBadge";
import { CrossLink } from "./CrossLink";
import type { UnifiedRegistryIndex, RegistryEvidence } from "./types";

function EvidenceDetail({ evidence }: { evidence: RegistryEvidence }) {
  return (
    <div className="space-y-4">
      {/* Header */}
      <div>
        <div className="flex flex-wrap items-center gap-2 mb-1">
          <h3 className="font-semibold text-lg text-[var(--nc-dark)]">{evidence.title ?? evidence.id}</h3>
          <StatusBadge status={evidence.status} />
          {evidence.source_type && (
            <span className="inline-flex items-center px-1.5 py-0.5 rounded text-xs font-medium bg-indigo-50 text-indigo-700 border border-indigo-200">
              {evidence.source_type}
            </span>
          )}
          {evidence.confidence && (
            <span className="inline-flex items-center px-1.5 py-0.5 rounded text-xs font-medium bg-teal-50 text-teal-700 border border-teal-200">
              {evidence.confidence}
            </span>
          )}
        </div>
        <div className="font-mono text-xs text-gray-400 mb-2">{evidence.id}</div>
      </div>

      {/* Citation */}
      {evidence.citation && (
        <div className="p-3 bg-gray-50 rounded-lg border border-gray-200">
          <div className="text-xs text-gray-500 uppercase tracking-wide font-semibold mb-1">Citation</div>
          <p className="text-sm text-gray-700">{evidence.citation}</p>
        </div>
      )}

      {/* Mapped IDs */}
      <div className="grid grid-cols-1 sm:grid-cols-3 gap-3">
        {evidence.mapped_param_ids && evidence.mapped_param_ids.length > 0 && (
          <div>
            <div className="text-xs text-gray-500 uppercase tracking-wide font-semibold mb-1">
              Params ({evidence.mapped_param_ids.length})
            </div>
            <ul className="space-y-0.5 max-h-40 overflow-y-auto">
              {evidence.mapped_param_ids.map((id) => (
                <li key={id} className="text-xs truncate"><CrossLink id={id} type="parameter" /></li>
              ))}
            </ul>
          </div>
        )}
        {evidence.mapped_rule_ids && evidence.mapped_rule_ids.length > 0 && (
          <div>
            <div className="text-xs text-gray-500 uppercase tracking-wide font-semibold mb-1">
              Rules ({evidence.mapped_rule_ids.length})
            </div>
            <ul className="space-y-0.5">
              {evidence.mapped_rule_ids.map((id) => (
                <li key={id} className="text-xs truncate"><CrossLink id={id} type="rule" /></li>
              ))}
            </ul>
          </div>
        )}
        {evidence.mapped_flow_ids && evidence.mapped_flow_ids.length > 0 && (
          <div>
            <div className="text-xs text-gray-500 uppercase tracking-wide font-semibold mb-1">
              Flows ({evidence.mapped_flow_ids.length})
            </div>
            <ul className="space-y-0.5">
              {evidence.mapped_flow_ids.map((id) => (
                <li key={id} className="text-xs truncate"><CrossLink id={id} type="flow" /></li>
              ))}
            </ul>
          </div>
        )}
      </div>
    </div>
  );
}

interface EvidenceBrowseProps {
  data: UnifiedRegistryIndex;
  initialSelectedId?: string;
  onSelectId?: (id: string | null) => void;
}

export function EvidenceBrowse({ data, initialSelectedId, onSelectId }: EvidenceBrowseProps) {
  const [search, setSearch] = useState("");
  const [sourceTypeFilter, setSourceTypeFilter] = useState("all");
  const [confidenceFilter, setConfidenceFilter] = useState("all");
  const [statusFilter, setStatusFilter] = useState("all");
  const [selectedId, setSelectedIdInternal] = useState<string | null>(initialSelectedId ?? null);

  useEffect(() => {
    setSelectedIdInternal(initialSelectedId ?? null);
  }, [initialSelectedId]);

  function setSelectedId(id: string | null) {
    setSelectedIdInternal(id);
    onSelectId?.(id);
  }

  const evidenceList = data.evidence;

  const sourceTypes = useMemo(() => {
    const set = new Set(evidenceList.map((e) => e.source_type).filter(Boolean) as string[]);
    return ["all", ...Array.from(set).sort()];
  }, [evidenceList]);

  const confidences = useMemo(() => {
    const set = new Set(evidenceList.map((e) => e.confidence).filter(Boolean) as string[]);
    return ["all", ...Array.from(set).sort()];
  }, [evidenceList]);

  const statuses = useMemo(() => {
    const set = new Set(evidenceList.map((e) => e.status).filter(Boolean) as string[]);
    return ["all", ...Array.from(set).sort()];
  }, [evidenceList]);

  const filtered = useMemo(() => {
    const q = search.toLowerCase();
    return evidenceList.filter((e) => {
      if (sourceTypeFilter !== "all" && e.source_type !== sourceTypeFilter) return false;
      if (confidenceFilter !== "all" && e.confidence !== confidenceFilter) return false;
      if (statusFilter !== "all" && e.status !== statusFilter) return false;
      if (
        q &&
        !e.id.toLowerCase().includes(q) &&
        !(e.title ?? "").toLowerCase().includes(q) &&
        !(e.citation ?? "").toLowerCase().includes(q)
      )
        return false;
      return true;
    });
  }, [evidenceList, search, sourceTypeFilter, confidenceFilter, statusFilter]);

  const selectedEvidence = selectedId ? evidenceList.find((e) => e.id === selectedId) ?? null : null;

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
          placeholder="Search evidence by title, ID, or citation…"
          value={search}
          onChange={(e) => setSearch(e.target.value)}
          className="w-full px-3 py-2 rounded-lg border border-gray-300 text-sm bg-white focus:outline-none focus:ring-2 focus:ring-[var(--nc-blue)] focus:border-transparent"
        />
        <FacetBar options={sourceTypes} value={sourceTypeFilter} onChange={setSourceTypeFilter} label="Source Type" />
        <FacetBar options={confidences} value={confidenceFilter} onChange={setConfidenceFilter} label="Confidence" />
        <FacetBar options={statuses} value={statusFilter} onChange={setStatusFilter} label="Status" />
        <div className="text-xs text-gray-500">
          {filtered.length} of {evidenceList.length} evidence records
        </div>
      </div>

      {/* Layout: list + detail */}
      <div className="grid grid-cols-1 lg:grid-cols-2 gap-4 items-start">
        {/* List */}
        <div className="space-y-1.5 max-h-[70vh] overflow-y-auto pr-1">
          {filtered.map((ev) => {
            const isSelected = selectedId === ev.id;
            const citationPreview =
              ev.citation ? ev.citation.slice(0, 80) + (ev.citation.length > 80 ? "…" : "") : null;
            return (
              <button
                key={ev.id}
                onClick={() => setSelectedId(isSelected ? null : ev.id)}
                className={`w-full text-left p-3 rounded-lg border transition ${
                  isSelected
                    ? "bg-blue-50 border-[var(--nc-blue)] shadow-sm"
                    : "bg-white border-gray-200 hover:border-gray-400"
                }`}
              >
                <div className="flex items-start justify-between gap-2">
                  <div className="flex-1 min-w-0">
                    <div className="font-semibold text-sm text-[var(--nc-dark)] truncate">
                      {ev.title ?? ev.id}
                    </div>
                    <div className="font-mono text-xs text-gray-400 truncate">{ev.id}</div>
                  </div>
                  <StatusBadge status={ev.status} />
                </div>
                <div className="flex items-center gap-1.5 mt-1.5 flex-wrap">
                  {ev.source_type && (
                    <span className="inline-flex items-center px-1.5 py-0.5 rounded text-[10px] font-medium bg-indigo-50 text-indigo-700 border border-indigo-200">
                      {ev.source_type}
                    </span>
                  )}
                  {ev.confidence && (
                    <span className="inline-flex items-center px-1.5 py-0.5 rounded text-[10px] font-medium bg-teal-50 text-teal-700 border border-teal-200">
                      {ev.confidence}
                    </span>
                  )}
                </div>
                {citationPreview && (
                  <div className="mt-1 text-xs text-gray-400 line-clamp-2">{citationPreview}</div>
                )}
              </button>
            );
          })}
          {filtered.length === 0 && (
            <div className="text-sm text-gray-500 p-4 text-center">
              No evidence records match the current filters.
            </div>
          )}
        </div>

        {/* Detail panel */}
        {selectedEvidence ? (
          <div className="card bg-white border border-gray-200 sticky top-4">
            <div className="flex items-center justify-between mb-3">
              <span className="text-xs text-gray-500 uppercase tracking-wide font-semibold">Evidence Detail</span>
              <button
                onClick={() => setSelectedId(null)}
                className="text-gray-400 hover:text-gray-600 transition"
              >
                <X className="w-4 h-4" />
              </button>
            </div>
            <EvidenceDetail evidence={selectedEvidence} />
          </div>
        ) : (
          <div className="hidden lg:flex items-center justify-center p-12 rounded-lg border border-dashed border-gray-300 text-gray-400 text-sm">
            Select a record to see details
          </div>
        )}
      </div>
    </div>
  );
}
