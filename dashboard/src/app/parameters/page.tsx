"use client";

import { Suspense, useState, useMemo, useCallback, useEffect } from "react";
import { useSearchParams, useRouter } from "next/navigation";
import { SlidersHorizontal } from "lucide-react";
import type { ParameterData, ParameterEntry } from "@/lib/parameterData";
import { searchParams } from "@/lib/parameterSearch";
import { ParamSearch } from "@/components/parameters/ParamSearch";
import { ParamFilters, type FilterState } from "@/components/parameters/ParamFilters";
import { ParamCard } from "@/components/parameters/ParamCard";
import { ParamDetail } from "@/components/parameters/ParamDetail";
import { StructCard } from "@/components/parameters/StructCard";
import { StatsBar } from "@/components/parameters/StatsBar";

function useParameterData(): ParameterData | null {
  const [data, setData] = useState<ParameterData | null>(null);
  useEffect(() => {
    fetch("/data/parameters.json")
      .then((r) => r.json())
      .then(setData)
      .catch(console.error);
  }, []);
  return data;
}

function parseFiltersFromURL(sp: URLSearchParams): FilterState {
  return {
    domains: sp.get("domains")?.split(",").filter(Boolean) || [],
    classes: sp.get("classes")?.split(",").filter(Boolean) || [],
    verdicts: sp.get("verdicts")?.split(",").filter(Boolean) || [],
    struct: sp.get("struct") || null,
  };
}

function filtersToURL(filters: FilterState): string {
  const params = new URLSearchParams();
  if (filters.domains.length) params.set("domains", filters.domains.join(","));
  if (filters.classes.length) params.set("classes", filters.classes.join(","));
  if (filters.verdicts.length) params.set("verdicts", filters.verdicts.join(","));
  if (filters.struct) params.set("struct", filters.struct);
  const str = params.toString();
  return str ? `?${str}` : "";
}

function applyFilters(params: ParameterEntry[], filters: FilterState): ParameterEntry[] {
  return params.filter((p) => {
    if (filters.domains.length && !filters.domains.includes(p.domain)) return false;
    if (filters.classes.length && !filters.classes.includes(p.class)) return false;
    if (filters.verdicts.length) {
      const pVerdict = p.verdict || "unaudited";
      if (!filters.verdicts.includes(pVerdict)) return false;
    }
    if (filters.struct && p.struct !== filters.struct) return false;
    return true;
  });
}

function ParametersPageInner() {
  const data = useParameterData();
  const searchParamsObj = useSearchParams();
  const router = useRouter();

  const [query, setQuery] = useState("");
  const [expandedParam, setExpandedParam] = useState<string | null>(null);
  const [mobileFiltersOpen, setMobileFiltersOpen] = useState(false);

  const filters = useMemo(() => parseFiltersFromURL(searchParamsObj), [searchParamsObj]);

  const setFilters = useCallback(
    (newFilters: FilterState) => {
      router.replace(`/parameters${filtersToURL(newFilters)}`, { scroll: false });
    },
    [router]
  );

  const filteredParams = useMemo(() => {
    if (!data) return [];
    const afterFilters = applyFilters(data.parameters, filters);
    return searchParams(afterFilters, query);
  }, [data, filters, query]);

  const counts = useMemo(() => {
    if (!data) return { domains: {}, classes: {}, verdicts: {} };
    const domains: Record<string, number> = {};
    const classes: Record<string, number> = {};
    const verdicts: Record<string, number> = {};
    for (const p of data.parameters) {
      domains[p.domain] = (domains[p.domain] || 0) + 1;
      classes[p.class] = (classes[p.class] || 0) + 1;
      const v = p.verdict || "unaudited";
      verdicts[v] = (verdicts[v] || 0) + 1;
    }
    return { domains, classes, verdicts };
  }, [data]);

  if (!data) {
    return (
      <div className="min-h-screen flex items-center justify-center">
        <div className="text-[var(--nc-dark-50)] text-lg">Loading parameters...</div>
      </div>
    );
  }

  const structNames = data.structs.map((s) => s.name);

  return (
    <div className="min-h-screen bg-[var(--nc-cream)]">
      {/* Hero */}
      <section className="section-dark py-16 sm:py-20">
        <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 text-center">
          <h1 className="heading-display text-4xl sm:text-5xl text-white mb-4">
            Parameter Explorer
          </h1>
          <p className="text-gray-400 text-lg mb-8 max-w-2xl mx-auto">
            {data.totalParams} parameters across {data.structs.length} structs.
            Every number has a reason.
          </p>
          <ParamSearch
            query={query}
            onChange={setQuery}
            resultCount={filteredParams.length}
            totalCount={data.totalParams}
          />
          <div className="mt-8">
            <StatsBar data={data} />
          </div>
        </div>
      </section>

      {/* Struct overview cards */}
      <section className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 -mt-8 relative z-10 mb-12">
        <div className="grid grid-cols-2 sm:grid-cols-3 md:grid-cols-4 lg:grid-cols-5 gap-3">
          {data.structs.map((s) => (
            <StructCard
              key={s.name}
              struct={s}
              onClick={() => setFilters({ ...filters, struct: s.name })}
            />
          ))}
        </div>
      </section>

      {/* Filter + param list */}
      <section className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 pb-16">
        {/* Mobile filter toggle */}
        <div className="lg:hidden mb-4">
          <button
            onClick={() => setMobileFiltersOpen(true)}
            className="btn btn-outline text-sm px-4 py-2 flex items-center gap-2"
          >
            <SlidersHorizontal className="w-4 h-4" />
            Filters
            {(filters.domains.length + filters.classes.length + filters.verdicts.length > 0 || filters.struct) && (
              <span className="ml-1 bg-[var(--nc-blue)] text-white rounded-full w-5 h-5 text-xs flex items-center justify-center">
                {filters.domains.length + filters.classes.length + filters.verdicts.length + (filters.struct ? 1 : 0)}
              </span>
            )}
          </button>
        </div>

        <div className="flex gap-8">
          <ParamFilters
            filters={filters}
            onChange={setFilters}
            structNames={structNames}
            counts={counts}
            isOpen={mobileFiltersOpen}
            onClose={() => setMobileFiltersOpen(false)}
          />

          {/* Main param list */}
          <div className="flex-1 min-w-0">
            <div className="flex items-center justify-between mb-4">
              <p className="text-sm text-[var(--nc-dark-50)]">
                {filteredParams.length} parameter{filteredParams.length !== 1 ? "s" : ""}
                {query && ` matching "${query}"`}
              </p>
            </div>

            <div className="space-y-3">
              {filteredParams.map((param) => {
                const key = `${param.struct}.${param.name}`;
                const isExpanded = expandedParam === key;
                return (
                  <div key={key}>
                    <ParamCard
                      param={param}
                      isExpanded={isExpanded}
                      onToggle={() => setExpandedParam(isExpanded ? null : key)}
                    />
                    {isExpanded && (
                      <div className="bg-white border-2 border-[var(--nc-blue)] border-t-0 rounded-b-xl px-6 pb-6 -mt-3 shadow-[var(--shadow-glow-blue)]">
                        <ParamDetail param={param} />
                      </div>
                    )}
                  </div>
                );
              })}
            </div>

            {filteredParams.length === 0 && (
              <div className="text-center py-16">
                <p className="text-[var(--nc-dark-50)] text-lg mb-2">No parameters found</p>
                <p className="text-[var(--nc-dark-50)] text-sm">
                  Try adjusting your search or filters
                </p>
              </div>
            )}
          </div>
        </div>
      </section>
    </div>
  );
}

export default function ParametersPage() {
  return (
    <Suspense
      fallback={
        <div className="min-h-screen flex items-center justify-center">
          <div className="text-[var(--nc-dark-50)] text-lg">Loading parameters...</div>
        </div>
      }
    >
      <ParametersPageInner />
    </Suspense>
  );
}
