"use client";

import { useEffect, useMemo, useState } from "react";
import { ChevronDown, ChevronUp } from "lucide-react";
import { StatusBadge } from "./StatusBadge";
import { CrossLink } from "./CrossLink";
import type { UnifiedRegistryIndex, RegistryRule } from "./types";

function RuleDetail({ rule }: { rule: RegistryRule }) {
  return (
    <div className="mt-3 pt-3 border-t border-gray-200 space-y-3">
      {rule.intent && (
        <p className="text-sm text-gray-700">{rule.intent}</p>
      )}

      {rule.function_path && (
        <div className="text-xs text-gray-400">
          Function: <span className="font-mono">{rule.function_path}</span>
        </div>
      )}

      <div className="grid grid-cols-1 sm:grid-cols-2 gap-3">
        {rule.reads_params && rule.reads_params.length > 0 && (
          <div>
            <div className="text-xs text-gray-500 uppercase tracking-wide font-semibold mb-1">
              Reads Params ({rule.reads_params.length})
            </div>
            <ul className="space-y-0.5">
              {rule.reads_params.map((id) => (
                <li key={id} className="text-xs truncate"><CrossLink id={id} type="parameter" /></li>
              ))}
            </ul>
          </div>
        )}

        {rule.emits_flows && rule.emits_flows.length > 0 && (
          <div>
            <div className="text-xs text-gray-500 uppercase tracking-wide font-semibold mb-1">
              Emits Flows ({rule.emits_flows.length})
            </div>
            <ul className="space-y-0.5">
              {rule.emits_flows.map((id) => (
                <li key={id} className="text-xs truncate"><CrossLink id={id} type="flow" /></li>
              ))}
            </ul>
          </div>
        )}

        {rule.reads_entities && rule.reads_entities.length > 0 && (
          <div>
            <div className="text-xs text-gray-500 uppercase tracking-wide font-semibold mb-1">
              Reads Entities
            </div>
            <ul className="space-y-0.5">
              {rule.reads_entities.map((id) => (
                <li key={id} className="text-xs truncate"><CrossLink id={id} type="entity" /></li>
              ))}
            </ul>
          </div>
        )}

        {rule.writes_entities && rule.writes_entities.length > 0 && (
          <div>
            <div className="text-xs text-gray-500 uppercase tracking-wide font-semibold mb-1">
              Writes Entities
            </div>
            <ul className="space-y-0.5">
              {rule.writes_entities.map((id) => (
                <li key={id} className="text-xs truncate"><CrossLink id={id} type="entity" /></li>
              ))}
            </ul>
          </div>
        )}

        {rule.evidence_ids && rule.evidence_ids.length > 0 && (
          <div>
            <div className="text-xs text-gray-500 uppercase tracking-wide font-semibold mb-1">
              Evidence
            </div>
            <ul className="space-y-0.5">
              {rule.evidence_ids.map((id) => (
                <li key={id} className="text-xs truncate"><CrossLink id={id} type="evidence" /></li>
              ))}
            </ul>
          </div>
        )}

        {rule.invariant_ids && rule.invariant_ids.length > 0 && (
          <div>
            <div className="text-xs text-gray-500 uppercase tracking-wide font-semibold mb-1">
              Invariants
            </div>
            <ul className="space-y-0.5">
              {rule.invariant_ids.map((id) => (
                <li key={id} className="text-xs truncate"><CrossLink id={id} type="invariant" /></li>
              ))}
            </ul>
          </div>
        )}
      </div>
    </div>
  );
}

function RuleCard({ rule, expanded, onToggle }: { rule: RegistryRule; expanded: boolean; onToggle: () => void }) {
  const paramCount = rule.reads_params?.length ?? 0;
  const flowCount = (rule.emits_flows?.length ?? 0) + (rule.touched_flows?.length ?? 0);

  return (
    <div className={`rounded-lg border transition ${expanded ? "border-[var(--nc-blue)] bg-blue-50/30" : "border-gray-200 bg-white"}`}>
      <button
        className="w-full text-left p-3"
        onClick={onToggle}
      >
        <div className="flex items-start justify-between gap-2">
          <div className="flex-1 min-w-0">
            <div className="flex items-center gap-2 mb-0.5 flex-wrap">
              <span className="font-mono text-sm font-semibold text-[var(--nc-dark)]">
                {rule.name ?? rule.id}
              </span>
              <StatusBadge status={rule.status} />
            </div>
            <div className="font-mono text-xs text-gray-400 mb-1 truncate">{rule.id}</div>
            {rule.intent && (
              <p className="text-xs text-gray-600 line-clamp-2">{rule.intent}</p>
            )}
          </div>
          <div className="flex items-center gap-2 shrink-0">
            <div className="text-center">
              <div className="text-xs font-semibold text-[var(--nc-dark)]">{paramCount}</div>
              <div className="text-[10px] text-gray-400">params</div>
            </div>
            <div className="text-center">
              <div className="text-xs font-semibold text-[var(--nc-dark)]">{flowCount}</div>
              <div className="text-[10px] text-gray-400">flows</div>
            </div>
            {expanded ? (
              <ChevronUp className="w-4 h-4 text-gray-400" />
            ) : (
              <ChevronDown className="w-4 h-4 text-gray-400" />
            )}
          </div>
        </div>
      </button>
      {expanded && (
        <div className="px-3 pb-3">
          <RuleDetail rule={rule} />
        </div>
      )}
    </div>
  );
}

interface RuleBrowseProps {
  data: UnifiedRegistryIndex;
  initialSelectedId?: string;
  onSelectId?: (id: string | null) => void;
}

export function RuleBrowse({ data, initialSelectedId, onSelectId }: RuleBrowseProps) {
  const [statusFilter, setStatusFilter] = useState("all");
  const [expandedIds, setExpandedIds] = useState<Set<string>>(
    () => new Set(initialSelectedId ? [initialSelectedId] : [])
  );

  useEffect(() => {
    if (initialSelectedId) {
      setExpandedIds((prev) => new Set(prev).add(initialSelectedId));
    }
  }, [initialSelectedId]);

  function toggleRule(id: string) {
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

  const rulesByPhaseId = useMemo(() => {
    const map = new Map<string, RegistryRule[]>();
    for (const rule of data.rules) {
      const phaseId = rule.phase_id ?? "unassigned";
      if (!map.has(phaseId)) map.set(phaseId, []);
      map.get(phaseId)!.push(rule);
    }
    return map;
  }, [data.rules]);

  // Build phase order: use data.phases in order, then add any unassigned
  const orderedPhases = useMemo(() => {
    const phaseIds = data.phases.map((p) => p.id);
    const allIds = new Set([...phaseIds, ...rulesByPhaseId.keys()]);
    const extra = [...allIds].filter((id) => !phaseIds.includes(id));
    return [...phaseIds, ...extra];
  }, [data.phases, rulesByPhaseId]);

  const phaseById = useMemo(
    () => new Map(data.phases.map((p) => [p.id, p])),
    [data.phases]
  );

  const statuses = useMemo(() => {
    const set = new Set(data.rules.map((r) => r.status).filter(Boolean) as string[]);
    return ["all", ...Array.from(set).sort()];
  }, [data.rules]);

  const totalRules = data.rules.length;
  const filteredRules = statusFilter === "all"
    ? data.rules
    : data.rules.filter((r) => r.status === statusFilter);

  const filteredByPhaseId = useMemo(() => {
    const map = new Map<string, RegistryRule[]>();
    for (const rule of filteredRules) {
      const phaseId = rule.phase_id ?? "unassigned";
      if (!map.has(phaseId)) map.set(phaseId, []);
      map.get(phaseId)!.push(rule);
    }
    return map;
  }, [filteredRules]);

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
          {filteredRules.length} of {totalRules} rules
        </span>
      </div>

      {/* Rules grouped by phase */}
      <div className="space-y-6">
        {orderedPhases.map((phaseId) => {
          const rules = filteredByPhaseId.get(phaseId);
          if (!rules || rules.length === 0) return null;
          const phase = phaseById.get(phaseId);
          const phaseLabel = phase
            ? `Phase ${phase.order ?? "?"}: ${phaseId.split(".").slice(2).join(".") || phaseId}`
            : phaseId;
          const phaseDesc = phase?.legacy_step;

          return (
            <div key={phaseId}>
              <div className="flex items-center gap-3 mb-3">
                <h3 className="font-semibold text-[var(--nc-dark)] text-base">{phaseLabel}</h3>
                {phase && <StatusBadge status={phase.status} />}
                {phaseDesc && (
                  <span className="text-xs text-gray-400 hidden sm:inline">{phaseDesc}</span>
                )}
                <span className="text-xs text-gray-400 ml-auto">{rules.length} rules</span>
              </div>
              <div className="space-y-2 pl-0 sm:pl-4 border-l-0 sm:border-l-2 border-gray-200">
                {rules.map((rule) => (
                  <RuleCard key={rule.id} rule={rule} expanded={expandedIds.has(rule.id)} onToggle={() => toggleRule(rule.id)} />
                ))}
              </div>
            </div>
          );
        })}
      </div>
    </div>
  );
}
