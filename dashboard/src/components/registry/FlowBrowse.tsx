"use client";

import { useEffect, useMemo, useState } from "react";
import { ArrowRight, ChevronDown, ChevronUp } from "lucide-react";
import { StatusBadge } from "./StatusBadge";
import { CrossLink } from "./CrossLink";
import type { UnifiedRegistryIndex, RegistryFlow } from "./types";

function shortId(id: string): string {
  return id.split(".").slice(-1)[0] ?? id;
}

function FlowDetail({ flow }: { flow: RegistryFlow }) {
  return (
    <div className="mt-3 pt-3 border-t border-gray-200 space-y-3">
      {flow.formula_summary && (
        <div>
          <div className="text-xs text-gray-500 uppercase tracking-wide font-semibold mb-1">Formula</div>
          <div className="font-mono text-xs bg-gray-50 border border-gray-200 rounded p-2 text-gray-700">
            {flow.formula_summary}
          </div>
        </div>
      )}

      <div className="grid grid-cols-1 sm:grid-cols-2 gap-3">
        {flow.linked_param_ids && flow.linked_param_ids.length > 0 && (
          <div>
            <div className="text-xs text-gray-500 uppercase tracking-wide font-semibold mb-1">
              Linked Params ({flow.linked_param_ids.length})
            </div>
            <ul className="space-y-0.5 max-h-40 overflow-y-auto">
              {flow.linked_param_ids.map((id) => (
                <li key={id} className="text-xs truncate"><CrossLink id={id} type="parameter" /></li>
              ))}
            </ul>
          </div>
        )}

        {flow.linked_rule_ids && flow.linked_rule_ids.length > 0 && (
          <div>
            <div className="text-xs text-gray-500 uppercase tracking-wide font-semibold mb-1">
              Linked Rules ({flow.linked_rule_ids.length})
            </div>
            <ul className="space-y-0.5">
              {flow.linked_rule_ids.map((id) => (
                <li key={id} className="text-xs truncate"><CrossLink id={id} type="rule" /></li>
              ))}
            </ul>
          </div>
        )}
      </div>
    </div>
  );
}

function FlowRow({ flow, expanded, onToggle }: { flow: RegistryFlow; expanded: boolean; onToggle: () => void }) {

  const sourceShort = flow.source_entity_id ? shortId(flow.source_entity_id) : "—";
  const sinkShort = flow.sink_entity_id ? shortId(flow.sink_entity_id) : "—";
  const phaseShort = flow.phase_id ? flow.phase_id.split(".").slice(1, 3).join(".") : "—";

  return (
    <>
      <tr
        className={`border-b border-gray-100 cursor-pointer transition ${
          expanded ? "bg-blue-50/30" : "hover:bg-gray-50"
        }`}
        onClick={onToggle}
      >
        <td className="py-2.5 pr-4">
          <div className="flex items-center gap-1.5 text-sm">
            <span className="font-mono text-gray-700">{sourceShort}</span>
            <ArrowRight className="w-3.5 h-3.5 text-gray-400 shrink-0" />
            <span className="font-mono text-gray-700">{sinkShort}</span>
          </div>
          <div className="text-xs text-gray-400 font-mono truncate max-w-[200px] mt-0.5" title={flow.id}>
            {flow.id}
          </div>
        </td>
        <td className="py-2.5 pr-4">
          {flow.instrument && (
            <span className="inline-flex items-center px-1.5 py-0.5 rounded text-xs font-medium bg-indigo-50 text-indigo-700 border border-indigo-200">
              {flow.instrument}
            </span>
          )}
        </td>
        <td className="py-2.5 pr-4 text-xs text-gray-500 font-mono hidden sm:table-cell">{phaseShort}</td>
        <td className="py-2.5 pr-4">
          <StatusBadge status={flow.status} />
        </td>
        <td className="py-2.5 text-gray-400">
          {expanded ? <ChevronUp className="w-4 h-4" /> : <ChevronDown className="w-4 h-4" />}
        </td>
      </tr>
      {expanded && (
        <tr className="border-b border-gray-200 bg-blue-50/20">
          <td colSpan={5} className="px-4 pb-4">
            <FlowDetail flow={flow} />
          </td>
        </tr>
      )}
    </>
  );
}

interface FlowBrowseProps {
  data: UnifiedRegistryIndex;
  initialSelectedId?: string;
  onSelectId?: (id: string | null) => void;
}

export function FlowBrowse({ data, initialSelectedId, onSelectId }: FlowBrowseProps) {
  const [instrumentFilter, setInstrumentFilter] = useState("all");
  const [expandedIds, setExpandedIds] = useState<Set<string>>(
    () => new Set(initialSelectedId ? [initialSelectedId] : [])
  );

  useEffect(() => {
    if (initialSelectedId) {
      setExpandedIds((prev) => new Set(prev).add(initialSelectedId));
    }
  }, [initialSelectedId]);

  function toggleFlow(id: string) {
    setExpandedIds((prev) => {
      const next = new Set(prev);
      if (next.has(id)) {
        next.delete(id);
        onSelectId?.(null);
      } else {
        next.add(id);
        onSelectId?.(id);
      }
      return next;
    });
  }

  const flows = data.flows;

  const instruments = useMemo(() => {
    const set = new Set(flows.map((f) => f.instrument).filter(Boolean) as string[]);
    return ["all", ...Array.from(set).sort()];
  }, [flows]);

  const filtered = useMemo(() => {
    if (instrumentFilter === "all") return flows;
    return flows.filter((f) => f.instrument === instrumentFilter);
  }, [flows, instrumentFilter]);

  return (
    <div className="space-y-4">
      {/* Instrument filter */}
      <div className="flex items-center gap-2 flex-wrap">
        <span className="text-xs text-gray-500 font-medium">Instrument:</span>
        {instruments.map((inst) => (
          <button
            key={inst}
            onClick={() => setInstrumentFilter(inst)}
            className={`px-2 py-0.5 rounded-full text-xs border transition ${
              instrumentFilter === inst
                ? "bg-[var(--nc-dark)] text-white border-[var(--nc-dark)]"
                : "bg-white text-gray-600 border-gray-300 hover:border-gray-500"
            }`}
          >
            {inst}
          </button>
        ))}
        <span className="text-xs text-gray-400 ml-2">
          {filtered.length} of {flows.length} flows
        </span>
      </div>

      {/* Table */}
      <div className="overflow-x-auto rounded-lg border border-gray-200">
        <table className="w-full bg-white">
          <thead>
            <tr className="text-left text-xs text-gray-500 border-b border-gray-200 bg-gray-50">
              <th className="py-2.5 pr-4 pl-3 font-semibold uppercase tracking-wide">Source → Sink</th>
              <th className="py-2.5 pr-4 font-semibold uppercase tracking-wide">Instrument</th>
              <th className="py-2.5 pr-4 font-semibold uppercase tracking-wide hidden sm:table-cell">Phase</th>
              <th className="py-2.5 pr-4 font-semibold uppercase tracking-wide">Status</th>
              <th className="py-2.5 w-8" />
            </tr>
          </thead>
          <tbody>
            {filtered.map((flow) => (
              <FlowRow key={flow.id} flow={flow} expanded={expandedIds.has(flow.id)} onToggle={() => toggleFlow(flow.id)} />
            ))}
            {filtered.length === 0 && (
              <tr>
                <td colSpan={5} className="py-8 text-center text-sm text-gray-500">
                  No flows match the current filter.
                </td>
              </tr>
            )}
          </tbody>
        </table>
      </div>
    </div>
  );
}
