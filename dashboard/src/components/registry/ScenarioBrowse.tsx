"use client";

import { useEffect, useMemo, useState } from "react";
import { X } from "lucide-react";
import { StatusBadge } from "./StatusBadge";
import { CrossLink } from "./CrossLink";
import type { UnifiedRegistryIndex, RegistryScenario } from "./types";

function ScenarioDetail({ scenario }: { scenario: RegistryScenario }) {
  return (
    <div className="space-y-4">
      {/* Header */}
      <div>
        <div className="flex flex-wrap items-center gap-2 mb-1">
          <h3 className="font-semibold text-lg text-[var(--nc-dark)]">{scenario.name ?? scenario.id}</h3>
          <StatusBadge status={scenario.status} />
        </div>
        <div className="font-mono text-xs text-gray-400 mb-2">{scenario.id}</div>
        {scenario.timeline && (
          <div className="text-sm text-gray-600">
            <span className="text-xs text-gray-500 uppercase tracking-wide font-semibold mr-1">Timeline:</span>
            {scenario.timeline.start_date} → {scenario.timeline.end_date} ({scenario.timeline.cadence})
          </div>
        )}
      </div>

      {/* Stats */}
      <div className="grid grid-cols-3 gap-3">
        <div className="p-3 bg-gray-50 rounded-lg border border-gray-200 text-center">
          <div className="text-lg font-bold text-[var(--nc-dark)]">{scenario.included_events?.length ?? 0}</div>
          <div className="text-xs text-gray-500">Events</div>
        </div>
        <div className="p-3 bg-gray-50 rounded-lg border border-gray-200 text-center">
          <div className="text-lg font-bold text-[var(--nc-dark)]">{scenario.enabled_rules?.length ?? 0}</div>
          <div className="text-xs text-gray-500">Rules</div>
        </div>
        <div className="p-3 bg-gray-50 rounded-lg border border-gray-200 text-center">
          <div className="text-lg font-bold text-[var(--nc-dark)]">{scenario.tracked_invariants?.length ?? 0}</div>
          <div className="text-xs text-gray-500">Invariants</div>
        </div>
      </div>

      {/* Lists */}
      <div className="space-y-3">
        {scenario.included_events && scenario.included_events.length > 0 && (
          <div>
            <div className="text-xs text-gray-500 uppercase tracking-wide font-semibold mb-1">
              Included Events ({scenario.included_events.length})
            </div>
            <ul className="space-y-0.5 max-h-40 overflow-y-auto">
              {scenario.included_events.map((id) => (
                <li key={id} className="text-xs truncate"><CrossLink id={id} type="event" /></li>
              ))}
            </ul>
          </div>
        )}
        {scenario.enabled_rules && scenario.enabled_rules.length > 0 && (
          <div>
            <div className="text-xs text-gray-500 uppercase tracking-wide font-semibold mb-1">
              Enabled Rules ({scenario.enabled_rules.length})
            </div>
            <ul className="space-y-0.5 max-h-40 overflow-y-auto">
              {scenario.enabled_rules.map((id) => (
                <li key={id} className="text-xs truncate"><CrossLink id={id} type="rule" /></li>
              ))}
            </ul>
          </div>
        )}
        {scenario.tracked_invariants && scenario.tracked_invariants.length > 0 && (
          <div>
            <div className="text-xs text-gray-500 uppercase tracking-wide font-semibold mb-1">
              Tracked Invariants ({scenario.tracked_invariants.length})
            </div>
            <ul className="space-y-0.5">
              {scenario.tracked_invariants.map((id) => (
                <li key={id} className="text-xs truncate"><CrossLink id={id} type="invariant" /></li>
              ))}
            </ul>
          </div>
        )}
      </div>
    </div>
  );
}

interface ScenarioBrowseProps {
  data: UnifiedRegistryIndex;
  initialSelectedId?: string;
  onSelectId?: (id: string | null) => void;
}

export function ScenarioBrowse({ data, initialSelectedId, onSelectId }: ScenarioBrowseProps) {
  const [statusFilter, setStatusFilter] = useState("all");
  const [selectedId, setSelectedIdInternal] = useState<string | null>(initialSelectedId ?? null);

  useEffect(() => {
    setSelectedIdInternal(initialSelectedId ?? null);
  }, [initialSelectedId]);

  function setSelectedId(id: string | null) {
    setSelectedIdInternal(id);
    onSelectId?.(id);
  }

  const scenarios = data.scenarios;

  const statuses = useMemo(() => {
    const set = new Set(scenarios.map((s) => s.status).filter(Boolean) as string[]);
    return ["all", ...Array.from(set).sort()];
  }, [scenarios]);

  const filtered = useMemo(() => {
    if (statusFilter === "all") return scenarios;
    return scenarios.filter((s) => s.status === statusFilter);
  }, [scenarios, statusFilter]);

  const selectedScenario = selectedId ? scenarios.find((s) => s.id === selectedId) ?? null : null;

  return (
    <div className="space-y-4">
      {/* Filters */}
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
        <span className="text-xs text-gray-400 ml-2">
          {filtered.length} of {scenarios.length} scenarios
        </span>
      </div>

      {/* Layout: card grid + detail */}
      <div className="grid grid-cols-1 lg:grid-cols-2 gap-4 items-start">
        {/* Card grid */}
        <div className="grid grid-cols-1 sm:grid-cols-2 gap-3">
          {filtered.map((scenario) => {
            const isSelected = selectedId === scenario.id;
            const eventCount = scenario.included_events?.length ?? 0;
            const ruleCount = scenario.enabled_rules?.length ?? 0;
            return (
              <button
                key={scenario.id}
                onClick={() => setSelectedId(isSelected ? null : scenario.id)}
                className={`text-left p-4 rounded-lg border transition ${
                  isSelected
                    ? "border-[var(--nc-blue)] bg-blue-50/40 shadow-sm"
                    : "border-gray-200 bg-white hover:border-gray-400"
                }`}
              >
                <div className="flex items-start justify-between gap-1 mb-2">
                  <span className="font-semibold text-sm text-[var(--nc-dark)] leading-snug">
                    {scenario.name ?? scenario.id}
                  </span>
                  <StatusBadge status={scenario.status} />
                </div>
                {scenario.timeline && (
                  <div className="text-xs text-gray-500 mb-2">{scenario.timeline.start_date} → {scenario.timeline.end_date} ({scenario.timeline.cadence})</div>
                )}
                <div className="flex gap-3 text-xs text-gray-500">
                  <span>{eventCount} events</span>
                  <span>{ruleCount} rules</span>
                </div>
              </button>
            );
          })}
          {filtered.length === 0 && (
            <div className="col-span-2 text-sm text-gray-500 p-4 text-center">
              No scenarios match the current filter.
            </div>
          )}
        </div>

        {/* Detail panel */}
        {selectedScenario ? (
          <div className="card bg-white border border-gray-200 sticky top-4">
            <div className="flex items-center justify-between mb-3">
              <span className="text-xs text-gray-500 uppercase tracking-wide font-semibold">Scenario Detail</span>
              <button
                onClick={() => setSelectedId(null)}
                className="text-gray-400 hover:text-gray-600 transition"
              >
                <X className="w-4 h-4" />
              </button>
            </div>
            <ScenarioDetail scenario={selectedScenario} />
          </div>
        ) : (
          <div className="hidden lg:flex items-center justify-center p-12 rounded-lg border border-dashed border-gray-300 text-gray-400 text-sm">
            Select a scenario to see details
          </div>
        )}
      </div>
    </div>
  );
}
