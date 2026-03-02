"use client";

import { useEffect, useMemo, useState } from "react";
import { Calendar, X } from "lucide-react";
import { StatusBadge } from "./StatusBadge";
import { CrossLink } from "./CrossLink";
import type { UnifiedRegistryIndex, RegistryEvent } from "./types";

function EventDetail({ event }: { event: RegistryEvent }) {
  return (
    <div className="space-y-4">
      {/* Header */}
      <div>
        <div className="flex flex-wrap items-center gap-2 mb-1">
          <h3 className="font-semibold text-lg text-[var(--nc-dark)]">{event.name ?? event.id}</h3>
          <StatusBadge status={event.status} />
          {event.category && (
            <span className="inline-flex items-center px-1.5 py-0.5 rounded text-xs font-medium bg-orange-50 text-orange-700 border border-orange-200">
              {event.category}
            </span>
          )}
        </div>
        <div className="font-mono text-xs text-gray-400 mb-2">{event.id}</div>
        <div className="grid grid-cols-2 gap-3 text-sm">
          {event.enacted_date && (
            <div>
              <div className="text-xs text-gray-500 uppercase tracking-wide mb-0.5">Enacted</div>
              <div className="font-mono text-[var(--nc-dark)]">{event.enacted_date}</div>
            </div>
          )}
          {event.effective_date && (
            <div>
              <div className="text-xs text-gray-500 uppercase tracking-wide mb-0.5">Effective</div>
              <div className="font-mono text-[var(--nc-dark)]">{event.effective_date}</div>
            </div>
          )}
        </div>
      </div>

      {/* Effects table */}
      {event.effects && event.effects.length > 0 && (
        <div>
          <h4 className="text-sm font-semibold text-[var(--nc-dark)] mb-2">
            Effects ({event.effects.length})
          </h4>
          <div className="overflow-x-auto">
            <table className="w-full text-xs">
              <thead>
                <tr className="text-left text-gray-500 border-b border-gray-200">
                  <th className="pb-1.5 pr-3">Parameter</th>
                  <th className="pb-1.5 pr-3">Field</th>
                  <th className="pb-1.5 pr-3">Before</th>
                  <th className="pb-1.5 pr-3">After</th>
                  <th className="pb-1.5">Status</th>
                </tr>
              </thead>
              <tbody>
                {event.effects.map((effect, idx) => (
                  <tr key={effect.id ?? idx} className="border-b border-gray-100">
                    <td
                      className="py-1.5 pr-3 max-w-[120px] truncate"
                      title={effect.parameter_id}
                    >
                      {effect.parameter_id ? <CrossLink id={effect.parameter_id} type="parameter" /> : "-"}
                    </td>
                    <td className="py-1.5 pr-3 text-gray-600">{effect.field ?? "-"}</td>
                    <td className="py-1.5 pr-3 font-mono text-gray-600">{JSON.stringify(effect.before)}</td>
                    <td className="py-1.5 pr-3 font-mono text-gray-600">{JSON.stringify(effect.after)}</td>
                    <td className="py-1.5">
                      {effect.status && <StatusBadge status={effect.status} />}
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        </div>
      )}
    </div>
  );
}

interface EventBrowseProps {
  data: UnifiedRegistryIndex;
  initialSelectedId?: string;
  onSelectId?: (id: string | null) => void;
}

export function EventBrowse({ data, initialSelectedId, onSelectId }: EventBrowseProps) {
  const [categoryFilter, setCategoryFilter] = useState("all");
  const [statusFilter, setStatusFilter] = useState("all");
  const [selectedId, setSelectedIdInternal] = useState<string | null>(initialSelectedId ?? null);

  useEffect(() => {
    setSelectedIdInternal(initialSelectedId ?? null);
  }, [initialSelectedId]);

  function setSelectedId(id: string | null) {
    setSelectedIdInternal(id);
    onSelectId?.(id);
  }

  const events = useMemo(() => {
    return [...data.events].sort((a, b) => {
      const da = a.enacted_date ?? "";
      const db = b.enacted_date ?? "";
      return da.localeCompare(db);
    });
  }, [data.events]);

  const categories = useMemo(() => {
    const set = new Set(events.map((e) => e.category).filter(Boolean) as string[]);
    return ["all", ...Array.from(set).sort()];
  }, [events]);

  const statuses = useMemo(() => {
    const set = new Set(events.map((e) => e.status).filter(Boolean) as string[]);
    return ["all", ...Array.from(set).sort()];
  }, [events]);

  const filtered = useMemo(() => {
    return events.filter((e) => {
      if (categoryFilter !== "all" && e.category !== categoryFilter) return false;
      if (statusFilter !== "all" && e.status !== statusFilter) return false;
      return true;
    });
  }, [events, categoryFilter, statusFilter]);

  const selectedEvent = selectedId ? events.find((e) => e.id === selectedId) ?? null : null;

  return (
    <div className="space-y-4">
      {/* Filters */}
      <div className="space-y-3">
        <div className="flex items-center gap-2 flex-wrap">
          <span className="text-xs text-gray-500 font-medium">Category:</span>
          {categories.map((cat) => (
            <button
              key={cat}
              onClick={() => setCategoryFilter(cat)}
              className={`px-2 py-0.5 rounded-full text-xs border transition ${
                categoryFilter === cat
                  ? "bg-[var(--nc-dark)] text-white border-[var(--nc-dark)]"
                  : "bg-white text-gray-600 border-gray-300 hover:border-gray-500"
              }`}
            >
              {cat}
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
          {filtered.length} of {events.length} events
        </div>
      </div>

      {/* Layout: timeline list + detail */}
      <div className="grid grid-cols-1 lg:grid-cols-2 gap-4 items-start">
        {/* Timeline list */}
        <div className="space-y-1.5 max-h-[70vh] overflow-y-auto pr-1">
          {filtered.map((event) => {
            const isSelected = selectedId === event.id;
            const effectCount = event.effects?.length ?? 0;
            return (
              <button
                key={event.id}
                onClick={() => setSelectedId(isSelected ? null : event.id)}
                className={`w-full text-left p-3 rounded-lg border transition ${
                  isSelected
                    ? "bg-blue-50 border-[var(--nc-blue)] shadow-sm"
                    : "bg-white border-gray-200 hover:border-gray-400"
                }`}
              >
                <div className="flex items-start justify-between gap-2">
                  <div className="flex-1 min-w-0">
                    <div className="font-semibold text-sm text-[var(--nc-dark)] truncate">
                      {event.name ?? event.id}
                    </div>
                    <div className="flex items-center gap-2 mt-1 flex-wrap">
                      {event.enacted_date && (
                        <span className="flex items-center gap-1 text-xs text-gray-500">
                          <Calendar className="w-3 h-3" />
                          {event.enacted_date}
                        </span>
                      )}
                      {event.category && (
                        <span className="inline-flex items-center px-1.5 py-0.5 rounded text-[10px] font-medium bg-orange-50 text-orange-700 border border-orange-200">
                          {event.category}
                        </span>
                      )}
                    </div>
                  </div>
                  <div className="flex flex-col items-end gap-1 shrink-0">
                    <StatusBadge status={event.status} />
                    {effectCount > 0 && (
                      <span className="text-xs text-gray-400">{effectCount} effects</span>
                    )}
                  </div>
                </div>
              </button>
            );
          })}
          {filtered.length === 0 && (
            <div className="text-sm text-gray-500 p-4 text-center">
              No events match the current filters.
            </div>
          )}
        </div>

        {/* Detail panel */}
        {selectedEvent ? (
          <div className="card bg-white border border-gray-200 sticky top-4">
            <div className="flex items-center justify-between mb-3">
              <span className="text-xs text-gray-500 uppercase tracking-wide font-semibold">Event Detail</span>
              <button
                onClick={() => setSelectedId(null)}
                className="text-gray-400 hover:text-gray-600 transition"
              >
                <X className="w-4 h-4" />
              </button>
            </div>
            <EventDetail event={selectedEvent} />
          </div>
        ) : (
          <div className="hidden lg:flex items-center justify-center p-12 rounded-lg border border-dashed border-gray-300 text-gray-400 text-sm">
            Select an event to see details
          </div>
        )}
      </div>
    </div>
  );
}
