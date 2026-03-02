"use client";

import { useEffect, useMemo, useState } from "react";
import { X } from "lucide-react";
import { StatusBadge } from "./StatusBadge";
import { CrossLink } from "./CrossLink";
import type { UnifiedRegistryIndex, RegistryEntity, EntityField } from "./types";

function EntityDetail({ entity }: { entity: RegistryEntity }) {
  return (
    <div className="space-y-4">
      <div>
        <div className="flex items-center gap-2 mb-1">
          <h3 className="font-semibold text-lg text-[var(--nc-dark)]">{entity.name ?? entity.id}</h3>
          <StatusBadge status={entity.status} />
          {entity.class && (
            <span className="inline-flex items-center px-1.5 py-0.5 rounded text-xs font-medium bg-purple-50 text-purple-700 border border-purple-200">
              {entity.class}
            </span>
          )}
        </div>
        <div className="font-mono text-xs text-gray-400 mb-2">{entity.id}</div>
        {entity.description && (
          <p className="text-sm text-gray-600">{entity.description}</p>
        )}
      </div>

      {/* Fields table */}
      {entity.fields && entity.fields.length > 0 && (
        <div>
          <h4 className="text-sm font-semibold text-[var(--nc-dark)] mb-2">
            Fields ({entity.fields.length})
          </h4>
          <div className="overflow-x-auto">
            <table className="w-full text-xs">
              <thead>
                <tr className="text-left text-gray-500 border-b border-gray-200">
                  <th className="pb-1.5 pr-3">ID</th>
                  <th className="pb-1.5 pr-3">Type</th>
                  <th className="pb-1.5 pr-3">Units</th>
                  <th className="pb-1.5 pr-3">Role</th>
                </tr>
              </thead>
              <tbody>
                {entity.fields.map((field: EntityField) => (
                  <tr key={field.id} className="border-b border-gray-100">
                    <td className="py-1.5 pr-3 font-mono text-gray-700 max-w-[180px] truncate" title={field.id}>
                      {field.id.split(".").slice(-1)[0] ?? field.id}
                    </td>
                    <td className="py-1.5 pr-3 font-mono text-gray-600">{field.type ?? "-"}</td>
                    <td className="py-1.5 pr-3 text-gray-600">{field.units ?? "-"}</td>
                    <td className="py-1.5 pr-3">
                      {field.role && (
                        <span className="inline-flex items-center px-1.5 py-0.5 rounded text-[10px] font-medium bg-gray-100 text-gray-600 border border-gray-200">
                          {field.role}
                        </span>
                      )}
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        </div>
      )}

      {/* Linked rules */}
      {entity.linked_rules && entity.linked_rules.length > 0 && (
        <div>
          <h4 className="text-sm font-semibold text-[var(--nc-dark)] mb-1">
            Linked Rules ({entity.linked_rules.length})
          </h4>
          <ul className="space-y-0.5">
            {entity.linked_rules.map((id) => (
              <li key={id} className="text-xs truncate"><CrossLink id={id} type="rule" /></li>
            ))}
          </ul>
        </div>
      )}

      {/* Linked flows */}
      {entity.linked_flows && entity.linked_flows.length > 0 && (
        <div>
          <h4 className="text-sm font-semibold text-[var(--nc-dark)] mb-1">
            Linked Flows ({entity.linked_flows.length})
          </h4>
          <ul className="space-y-0.5">
            {entity.linked_flows.map((id) => (
              <li key={id} className="text-xs truncate"><CrossLink id={id} type="flow" /></li>
            ))}
          </ul>
        </div>
      )}
    </div>
  );
}

interface EntityBrowseProps {
  data: UnifiedRegistryIndex;
  initialSelectedId?: string;
  onSelectId?: (id: string | null) => void;
}

export function EntityBrowse({ data, initialSelectedId, onSelectId }: EntityBrowseProps) {
  const [classFilter, setClassFilter] = useState("all");
  const [selectedId, setSelectedIdInternal] = useState<string | null>(initialSelectedId ?? null);

  useEffect(() => {
    setSelectedIdInternal(initialSelectedId ?? null);
  }, [initialSelectedId]);

  function setSelectedId(id: string | null) {
    setSelectedIdInternal(id);
    onSelectId?.(id);
  }

  const entities = data.entities;

  const classes = useMemo(() => {
    const set = new Set(entities.map((e) => e.class).filter(Boolean) as string[]);
    return ["all", ...Array.from(set).sort()];
  }, [entities]);

  const filtered = useMemo(() => {
    if (classFilter === "all") return entities;
    return entities.filter((e) => e.class === classFilter);
  }, [entities, classFilter]);

  const selectedEntity = selectedId ? entities.find((e) => e.id === selectedId) ?? null : null;

  return (
    <div className="space-y-4">
      {/* Class filter */}
      <div className="flex items-center gap-2 flex-wrap">
        <span className="text-xs text-gray-500 font-medium">Class:</span>
        {classes.map((c) => (
          <button
            key={c}
            onClick={() => setClassFilter(c)}
            className={`px-2 py-0.5 rounded-full text-xs border transition ${
              classFilter === c
                ? "bg-[var(--nc-dark)] text-white border-[var(--nc-dark)]"
                : "bg-white text-gray-600 border-gray-300 hover:border-gray-500"
            }`}
          >
            {c}
          </button>
        ))}
        <span className="text-xs text-gray-400 ml-2">
          {filtered.length} of {entities.length} entities
        </span>
      </div>

      {/* Layout: cards + detail */}
      <div className="grid grid-cols-1 lg:grid-cols-2 gap-4 items-start">
        {/* Card grid */}
        <div className="grid grid-cols-1 sm:grid-cols-2 gap-3">
          {filtered.map((entity) => {
            const fieldCount = entity.fields?.length ?? 0;
            const ruleCount = entity.linked_rules?.length ?? 0;
            const isSelected = selectedId === entity.id;

            return (
              <button
                key={entity.id}
                onClick={() => setSelectedId(isSelected ? null : entity.id)}
                className={`text-left p-4 rounded-lg border transition ${
                  isSelected
                    ? "border-[var(--nc-blue)] bg-blue-50/40 shadow-sm"
                    : "border-gray-200 bg-white hover:border-gray-400"
                }`}
              >
                <div className="flex items-start justify-between gap-1 mb-1">
                  <span className="font-semibold text-sm text-[var(--nc-dark)] leading-snug">
                    {entity.name ?? entity.id}
                  </span>
                  <StatusBadge status={entity.status} />
                </div>
                {entity.class && (
                  <span className="inline-flex items-center px-1.5 py-0.5 rounded text-[10px] font-medium bg-purple-50 text-purple-700 border border-purple-200 mb-2">
                    {entity.class}
                  </span>
                )}
                <div className="flex gap-3 text-xs text-gray-500">
                  <span>{fieldCount} fields</span>
                  <span>{ruleCount} rules</span>
                </div>
              </button>
            );
          })}
          {filtered.length === 0 && (
            <div className="col-span-2 text-sm text-gray-500 p-4 text-center">No entities match the current filter.</div>
          )}
        </div>

        {/* Detail panel */}
        {selectedEntity ? (
          <div className="card bg-white border border-gray-200 sticky top-4">
            <div className="flex items-center justify-between mb-3">
              <span className="text-xs text-gray-500 uppercase tracking-wide font-semibold">Entity Detail</span>
              <button
                onClick={() => setSelectedId(null)}
                className="text-gray-400 hover:text-gray-600 transition"
              >
                <X className="w-4 h-4" />
              </button>
            </div>
            <EntityDetail entity={selectedEntity} />
          </div>
        ) : (
          <div className="hidden lg:flex items-center justify-center p-12 rounded-lg border border-dashed border-gray-300 text-gray-400 text-sm">
            Select an entity to see details
          </div>
        )}
      </div>
    </div>
  );
}
