"use client";

import { X } from "lucide-react";
import { DOMAIN_COLORS, CLASS_LABELS, VERDICT_CONFIG } from "@/lib/parameterData";

export interface FilterState {
  domains: string[];
  classes: string[];
  verdicts: string[]; // "correct" | "roughly_right" | "wrong" | "unaudited"
  struct: string | null;
}

interface ParamFiltersProps {
  filters: FilterState;
  onChange: (filters: FilterState) => void;
  structNames: string[];
  counts: {
    domains: Record<string, number>;
    classes: Record<string, number>;
    verdicts: Record<string, number>;
  };
  isOpen: boolean;
  onClose: () => void;
}

function toggleItem(arr: string[], item: string): string[] {
  return arr.includes(item) ? arr.filter((i) => i !== item) : [...arr, item];
}

export function ParamFilters({ filters, onChange, structNames, counts, isOpen, onClose }: ParamFiltersProps) {
  const hasActiveFilters =
    filters.domains.length > 0 ||
    filters.classes.length > 0 ||
    filters.verdicts.length > 0 ||
    filters.struct !== null;

  const content = (
    <div className="space-y-6">
      <div className="flex items-center justify-between">
        <h3 className="font-bold text-sm uppercase tracking-wider text-[var(--color-ink)]">Filters</h3>
        {hasActiveFilters && (
          <button
            onClick={() => onChange({ domains: [], classes: [], verdicts: [], struct: null })}
            className="text-xs text-[var(--nc-blue)] hover:underline font-medium"
          >
            Clear all
          </button>
        )}
      </div>

      {/* Domain */}
      <div>
        <h4 className="text-xs font-semibold uppercase tracking-wider text-[var(--nc-dark-50)] mb-2">Domain</h4>
        <div className="space-y-1">
          {Object.entries(DOMAIN_COLORS).map(([domain, color]) => (
            <label key={domain} className="flex items-center gap-2 cursor-pointer group py-0.5">
              <input
                type="checkbox"
                checked={filters.domains.includes(domain)}
                onChange={() => onChange({ ...filters, domains: toggleItem(filters.domains, domain) })}
                className="rounded border-gray-300 accent-[var(--nc-blue)]"
              />
              <span
                className="w-2 h-2 rounded-full flex-shrink-0"
                style={{ backgroundColor: color }}
              />
              <span className="text-sm text-[var(--color-ink)] group-hover:text-[var(--nc-blue)] transition">
                {domain}
              </span>
              <span className="ml-auto text-xs text-[var(--nc-dark-50)]">
                {counts.domains[domain] || 0}
              </span>
            </label>
          ))}
        </div>
      </div>

      {/* Class */}
      <div>
        <h4 className="text-xs font-semibold uppercase tracking-wider text-[var(--nc-dark-50)] mb-2">Class</h4>
        <div className="space-y-1">
          {Object.entries(CLASS_LABELS).map(([cls, label]) => (
            <label key={cls} className="flex items-center gap-2 cursor-pointer group py-0.5">
              <input
                type="checkbox"
                checked={filters.classes.includes(cls)}
                onChange={() => onChange({ ...filters, classes: toggleItem(filters.classes, cls) })}
                className="rounded border-gray-300 accent-[var(--nc-blue)]"
              />
              <span className="text-sm text-[var(--color-ink)] group-hover:text-[var(--nc-blue)] transition">
                {label}
              </span>
              <span className="ml-auto text-xs text-[var(--nc-dark-50)]">
                {counts.classes[cls] || 0}
              </span>
            </label>
          ))}
        </div>
      </div>

      {/* Audit Status */}
      <div>
        <h4 className="text-xs font-semibold uppercase tracking-wider text-[var(--nc-dark-50)] mb-2">
          Audit Status
        </h4>
        <div className="space-y-1">
          {Object.entries(VERDICT_CONFIG).map(([key, config]) => (
            <label key={key} className="flex items-center gap-2 cursor-pointer group py-0.5">
              <input
                type="checkbox"
                checked={filters.verdicts.includes(key)}
                onChange={() => onChange({ ...filters, verdicts: toggleItem(filters.verdicts, key) })}
                className="rounded border-gray-300 accent-[var(--nc-blue)]"
              />
              <span>{config.emoji}</span>
              <span className="text-sm text-[var(--color-ink)] group-hover:text-[var(--nc-blue)] transition">
                {config.label}
              </span>
              <span className="ml-auto text-xs text-[var(--nc-dark-50)]">
                {counts.verdicts[key] || 0}
              </span>
            </label>
          ))}
          <label className="flex items-center gap-2 cursor-pointer group py-0.5">
            <input
              type="checkbox"
              checked={filters.verdicts.includes("unaudited")}
              onChange={() => onChange({ ...filters, verdicts: toggleItem(filters.verdicts, "unaudited") })}
              className="rounded border-gray-300 accent-[var(--nc-blue)]"
            />
            <span className="w-2 h-2 rounded-full bg-gray-300" />
            <span className="text-sm text-[var(--color-ink)] group-hover:text-[var(--nc-blue)] transition">
              Unaudited
            </span>
            <span className="ml-auto text-xs text-[var(--nc-dark-50)]">
              {counts.verdicts["unaudited"] || 0}
            </span>
          </label>
        </div>
      </div>

      {/* Struct */}
      <div>
        <h4 className="text-xs font-semibold uppercase tracking-wider text-[var(--nc-dark-50)] mb-2">Struct</h4>
        <select
          value={filters.struct || ""}
          onChange={(e) => onChange({ ...filters, struct: e.target.value || null })}
          className="w-full text-sm rounded-lg border border-gray-200 bg-white px-3 py-2 text-[var(--color-ink)] focus:outline-none focus:border-[var(--nc-blue)]"
        >
          <option value="">All structs</option>
          {structNames.map((s) => (
            <option key={s} value={s}>
              {s}
            </option>
          ))}
        </select>
      </div>
    </div>
  );

  return (
    <>
      {/* Desktop sidebar */}
      <aside className="hidden lg:block w-64 flex-shrink-0">
        <div className="sticky top-8 bg-white rounded-xl border border-[var(--color-border)] p-5">
          {content}
        </div>
      </aside>

      {/* Mobile drawer */}
      {isOpen && (
        <>
          <div className="fixed inset-0 bg-black/50 z-40 lg:hidden" onClick={onClose} />
          <div className="fixed inset-y-0 left-0 w-80 max-w-[85vw] bg-white z-50 shadow-xl overflow-y-auto p-6 lg:hidden">
            <div className="flex items-center justify-between mb-4">
              <h3 className="font-bold text-lg">Filters</h3>
              <button onClick={onClose} className="p-1 rounded hover:bg-gray-100">
                <X className="w-5 h-5" />
              </button>
            </div>
            {content}
          </div>
        </>
      )}
    </>
  );
}
