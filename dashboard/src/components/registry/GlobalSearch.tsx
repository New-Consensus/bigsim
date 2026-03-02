"use client";

import { useCallback, useEffect, useMemo, useRef, useState } from "react";
import { useRouter } from "next/navigation";
import {
  Search,
  X,
  SlidersHorizontal,
  Scale,
  ArrowRightLeft,
  Users,
  FileText,
  Calendar,
  ShieldCheck,
  Layers,
  Zap,
} from "lucide-react";
import { StatusBadge } from "./StatusBadge";
import type { UnifiedRegistryIndex } from "./types";

interface SearchResult {
  type: string;
  typeLabel: string;
  id: string;
  displayName: string;
  snippet: string;
  status?: string | null;
}

const TYPE_CONFIG: Record<
  string,
  { label: string; icon: typeof Search; countKey: string; fields: string[][] }
> = {
  parameter: {
    label: "Parameter",
    icon: SlidersHorizontal,
    countKey: "parameters",
    fields: [
      ["id"],
      ["name"],
      ["audit", "note"],
    ],
  },
  rule: {
    label: "Rule",
    icon: Scale,
    countKey: "rules",
    fields: [["id"], ["name"], ["intent"]],
  },
  flow: {
    label: "Flow",
    icon: ArrowRightLeft,
    countKey: "flows",
    fields: [["id"], ["formula_summary"]],
  },
  entity: {
    label: "Entity",
    icon: Users,
    countKey: "entities",
    fields: [["id"], ["name"], ["description"]],
  },
  evidence: {
    label: "Evidence",
    icon: FileText,
    countKey: "evidence",
    fields: [["id"], ["title"], ["citation"]],
  },
  event: {
    label: "Event",
    icon: Calendar,
    countKey: "events",
    fields: [["id"], ["name"], ["description"]],
  },
  invariant: {
    label: "Invariant",
    icon: ShieldCheck,
    countKey: "invariants",
    fields: [["id"], ["expression_description"]],
  },
  scenario: {
    label: "Scenario",
    icon: Layers,
    countKey: "scenarios",
    fields: [["id"], ["name"], ["description"]],
  },
  phase: {
    label: "Phase",
    icon: Zap,
    countKey: "phases",
    fields: [["id"], ["legacy_step"]],
  },
};

function getNestedField(obj: Record<string, unknown>, path: string[]): string | null {
  let current: unknown = obj;
  for (const key of path) {
    if (current == null || typeof current !== "object") return null;
    current = (current as Record<string, unknown>)[key];
  }
  if (current == null) return null;
  return String(current);
}

function getDisplayName(type: string, record: Record<string, unknown>): string {
  switch (type) {
    case "evidence":
      return (record.title as string) ?? (record.id as string);
    case "invariant":
      return (record.expression_description as string) ?? (record.id as string);
    case "flow":
      return (record.formula_summary as string) ?? (record.id as string);
    case "phase":
      return (record.legacy_step as string) ?? (record.id as string);
    default:
      return (record.name as string) ?? (record.id as string);
  }
}

function findSnippet(
  record: Record<string, unknown>,
  fields: string[][],
  query: string,
): string {
  const lower = query.toLowerCase();
  for (const path of fields) {
    const value = getNestedField(record, path);
    if (value && value.toLowerCase().includes(lower)) {
      const idx = value.toLowerCase().indexOf(lower);
      const start = Math.max(0, idx - 30);
      const end = Math.min(value.length, idx + query.length + 30);
      let snippet = value.slice(start, end);
      if (start > 0) snippet = "…" + snippet;
      if (end < value.length) snippet = snippet + "…";
      return snippet;
    }
  }
  return "";
}

export function GlobalSearch({ data }: { data: UnifiedRegistryIndex }) {
  const router = useRouter();
  const [query, setQuery] = useState("");
  const [isOpen, setIsOpen] = useState(false);
  const [activeIndex, setActiveIndex] = useState(0);
  const inputRef = useRef<HTMLInputElement>(null);
  const panelRef = useRef<HTMLDivElement>(null);

  const results = useMemo(() => {
    const q = query.trim();
    if (q.length < 2) return [];

    const lower = q.toLowerCase();
    const matches: SearchResult[] = [];

    for (const [type, config] of Object.entries(TYPE_CONFIG)) {
      const records = data[config.countKey as keyof UnifiedRegistryIndex];
      if (!Array.isArray(records)) continue;

      for (const record of records) {
        const rec = record as Record<string, unknown>;
        let matched = false;
        for (const path of config.fields) {
          const value = getNestedField(rec, path);
          if (value && value.toLowerCase().includes(lower)) {
            matched = true;
            break;
          }
        }
        if (matched) {
          matches.push({
            type,
            typeLabel: config.label,
            id: rec.id as string,
            displayName: getDisplayName(type, rec),
            snippet: findSnippet(rec, config.fields, q),
            status: rec.status as string | null,
          });
        }
      }
    }

    return matches;
  }, [query, data]);

  // Group results by type
  const grouped = useMemo(() => {
    const groups: Record<string, SearchResult[]> = {};
    for (const r of results) {
      if (!groups[r.type]) groups[r.type] = [];
      groups[r.type].push(r);
    }
    return groups;
  }, [results]);

  // Flat list for keyboard navigation
  const flatResults = useMemo(() => {
    const flat: SearchResult[] = [];
    for (const type of Object.keys(TYPE_CONFIG)) {
      if (grouped[type]) flat.push(...grouped[type]);
    }
    return flat;
  }, [grouped]);

  const navigate = useCallback(
    (result: SearchResult) => {
      router.push(`/registry?type=${result.type}&id=${encodeURIComponent(result.id)}`);
      setIsOpen(false);
      setQuery("");
    },
    [router],
  );

  // Reset active index when results change
  useEffect(() => {
    setActiveIndex(0);
  }, [results]);

  // Close on outside click
  useEffect(() => {
    function handleClick(e: MouseEvent) {
      if (
        panelRef.current &&
        !panelRef.current.contains(e.target as Node) &&
        inputRef.current &&
        !inputRef.current.contains(e.target as Node)
      ) {
        setIsOpen(false);
      }
    }
    document.addEventListener("mousedown", handleClick);
    return () => document.removeEventListener("mousedown", handleClick);
  }, []);

  function handleKeyDown(e: React.KeyboardEvent) {
    if (e.key === "Escape") {
      setQuery("");
      setIsOpen(false);
      inputRef.current?.blur();
      return;
    }
    if (!isOpen || flatResults.length === 0) return;

    if (e.key === "ArrowDown") {
      e.preventDefault();
      setActiveIndex((prev) => Math.min(prev + 1, flatResults.length - 1));
    } else if (e.key === "ArrowUp") {
      e.preventDefault();
      setActiveIndex((prev) => Math.max(prev - 1, 0));
    } else if (e.key === "Enter") {
      e.preventDefault();
      if (flatResults[activeIndex]) {
        navigate(flatResults[activeIndex]);
      }
    }
  }

  // Scroll active item into view
  useEffect(() => {
    if (!panelRef.current) return;
    const active = panelRef.current.querySelector("[data-active='true']");
    if (active) {
      active.scrollIntoView({ block: "nearest" });
    }
  }, [activeIndex]);

  const showResults = isOpen && query.trim().length >= 2;

  return (
    <div className="relative w-full max-w-2xl">
      {/* Search input */}
      <div className="relative">
        <Search className="absolute left-3 top-1/2 -translate-y-1/2 w-4 h-4 text-gray-400 pointer-events-none" />
        <input
          ref={inputRef}
          type="text"
          value={query}
          onChange={(e) => {
            setQuery(e.target.value);
            setIsOpen(true);
          }}
          onFocus={() => {
            if (query.trim().length >= 2) setIsOpen(true);
          }}
          onKeyDown={handleKeyDown}
          placeholder="Search all registry records…"
          className="w-full pl-10 pr-10 py-2.5 rounded-lg border border-gray-600 bg-[var(--nc-dark)]/50 text-white placeholder-gray-400 text-sm focus:outline-none focus:ring-2 focus:ring-[var(--nc-blue)] focus:border-transparent"
        />
        {query && (
          <button
            onClick={() => {
              setQuery("");
              setIsOpen(false);
              inputRef.current?.focus();
            }}
            className="absolute right-3 top-1/2 -translate-y-1/2 text-gray-400 hover:text-white"
          >
            <X className="w-4 h-4" />
          </button>
        )}
      </div>

      {/* Results dropdown */}
      {showResults && (
        <div
          ref={panelRef}
          className="absolute top-full left-0 right-0 mt-2 bg-white rounded-lg shadow-xl border border-gray-200 max-h-[28rem] overflow-y-auto z-50"
        >
          {flatResults.length === 0 ? (
            <div className="px-4 py-8 text-center text-gray-500 text-sm">
              No results for &ldquo;{query.trim()}&rdquo;
            </div>
          ) : (
            <>
              <div className="px-3 py-2 border-b border-gray-100 text-xs text-gray-400">
                {flatResults.length} result{flatResults.length !== 1 ? "s" : ""} across{" "}
                {Object.keys(grouped).length} type{Object.keys(grouped).length !== 1 ? "s" : ""}
              </div>
              {Object.keys(TYPE_CONFIG).map((type) => {
                const group = grouped[type];
                if (!group || group.length === 0) return null;
                const config = TYPE_CONFIG[type];
                const Icon = config.icon;
                return (
                  <div key={type}>
                    {/* Group header */}
                    <div className="sticky top-0 bg-gray-50 px-3 py-1.5 flex items-center gap-2 border-b border-gray-100">
                      <Icon className="w-3.5 h-3.5 text-gray-500" />
                      <span className="text-xs font-semibold text-gray-600 uppercase tracking-wide">
                        {config.label}
                      </span>
                      <span className="ml-auto text-xs font-bold text-gray-400 bg-gray-200 rounded-full px-1.5 py-0.5 leading-none">
                        {group.length}
                      </span>
                    </div>
                    {/* Group items */}
                    {group.map((result) => {
                      const flatIdx = flatResults.indexOf(result);
                      const isActive = flatIdx === activeIndex;
                      return (
                        <button
                          key={result.id}
                          data-active={isActive}
                          onClick={() => navigate(result)}
                          onMouseEnter={() => setActiveIndex(flatIdx)}
                          className={`w-full text-left px-3 py-2 flex items-start gap-2.5 text-sm transition-colors ${
                            isActive ? "bg-blue-50" : "hover:bg-gray-50"
                          }`}
                        >
                          <Icon className="w-4 h-4 text-gray-400 mt-0.5 shrink-0" />
                          <div className="flex-1 min-w-0">
                            <div className="flex items-center gap-2">
                              <span className="font-medium text-[var(--nc-dark)] truncate">
                                {result.displayName}
                              </span>
                              <StatusBadge status={result.status} />
                            </div>
                            {result.snippet && (
                              <div className="text-xs text-gray-500 mt-0.5 truncate font-mono">
                                {highlightMatch(result.snippet, query.trim())}
                              </div>
                            )}
                            <div className="text-[10px] text-gray-400 mt-0.5 font-mono truncate">
                              {result.id}
                            </div>
                          </div>
                        </button>
                      );
                    })}
                  </div>
                );
              })}
            </>
          )}
        </div>
      )}
    </div>
  );
}

function highlightMatch(text: string, query: string): React.ReactNode {
  if (!query) return text;
  const lower = text.toLowerCase();
  const qLower = query.toLowerCase();
  const idx = lower.indexOf(qLower);
  if (idx === -1) return text;

  return (
    <>
      {text.slice(0, idx)}
      <span className="bg-yellow-200 text-yellow-900 rounded-sm px-0.5">
        {text.slice(idx, idx + query.length)}
      </span>
      {text.slice(idx + query.length)}
    </>
  );
}
