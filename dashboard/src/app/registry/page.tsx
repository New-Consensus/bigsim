"use client";

import { Suspense, useEffect, useState } from "react";
import { useRouter, useSearchParams } from "next/navigation";
import { Database } from "lucide-react";
import { ParameterBrowse } from "@/components/registry/ParameterBrowse";
import { RuleBrowse } from "@/components/registry/RuleBrowse";
import { EntityBrowse } from "@/components/registry/EntityBrowse";
import { FlowBrowse } from "@/components/registry/FlowBrowse";
import { EvidenceBrowse } from "@/components/registry/EvidenceBrowse";
import { EventBrowse } from "@/components/registry/EventBrowse";
import { InvariantBrowse } from "@/components/registry/InvariantBrowse";
import { ScenarioBrowse } from "@/components/registry/ScenarioBrowse";
import { StatusBadge } from "@/components/registry/StatusBadge";
import { GlobalSearch } from "@/components/registry/GlobalSearch";
import type { UnifiedRegistryIndex } from "@/components/registry/types";

const RECORD_TYPES = [
  { key: "parameter", label: "Parameter", countKey: "parameters" },
  { key: "rule", label: "Rule", countKey: "rules" },
  { key: "flow", label: "Flow", countKey: "flows" },
  { key: "entity", label: "Entity", countKey: "entities" },
  { key: "phase", label: "Phase", countKey: "phases" },
  { key: "event", label: "Event", countKey: "events" },
  { key: "evidence", label: "Evidence", countKey: "evidence" },
  { key: "invariant", label: "Invariant", countKey: "invariants" },
  { key: "scenario", label: "Scenario", countKey: "scenarios" },
] as const;

type RecordTypeKey = (typeof RECORD_TYPES)[number]["key"];

function prettyKey(key: string): string {
  return key.replace(/_/g, " ").replace(/\b\w/g, (c) => c.toUpperCase());
}

function ComingSoonView({
  type,
  count,
}: {
  type: string;
  count: number;
}) {
  return (
    <div className="flex flex-col items-center justify-center py-24 text-center">
      <div className="text-4xl mb-4">🚧</div>
      <h3 className="text-xl font-semibold text-[var(--nc-dark)] mb-2">
        {prettyKey(type)} Browse
      </h3>
      <p className="text-gray-500 max-w-md">
        Coming soon. The index has {count} {type} record{count !== 1 ? "s" : ""} ready to browse.
      </p>
    </div>
  );
}

function RegistryContent() {
  const searchParams = useSearchParams();
  const router = useRouter();
  const [data, setData] = useState<UnifiedRegistryIndex | null>(null);

  const selectedType = (searchParams.get("type") ?? "parameter") as RecordTypeKey;
  const selectedRecordId = searchParams.get("id") ?? undefined;

  useEffect(() => {
    fetch("/data/unified-registry-index.json")
      .then((r) => r.json())
      .then((payload: UnifiedRegistryIndex) => setData(payload))
      .catch((err) => {
        console.error("Failed to load unified registry index", err);
      });
  }, []);

  function setType(type: RecordTypeKey) {
    const params = new URLSearchParams(searchParams.toString());
    params.set("type", type);
    params.delete("id");
    router.replace(`/registry?${params.toString()}`);
  }

  function setRecordId(id: string | null) {
    const params = new URLSearchParams(searchParams.toString());
    if (id) {
      params.set("id", id);
    } else {
      params.delete("id");
    }
    router.replace(`/registry?${params.toString()}`);
  }

  if (!data) {
    return (
      <div className="min-h-screen flex items-center justify-center bg-[var(--nc-cream)]">
        <div className="text-[var(--nc-dark-50)] text-lg">Loading unified registry index…</div>
      </div>
    );
  }

  function renderContent() {
    if (!data) return null;
    switch (selectedType) {
      case "parameter":
        return <ParameterBrowse data={data} initialSelectedId={selectedRecordId} onSelectId={setRecordId} />;
      case "rule":
        return <RuleBrowse data={data} initialSelectedId={selectedRecordId} onSelectId={setRecordId} />;
      case "flow":
        return <FlowBrowse data={data} initialSelectedId={selectedRecordId} onSelectId={setRecordId} />;
      case "entity":
        return <EntityBrowse data={data} initialSelectedId={selectedRecordId} onSelectId={setRecordId} />;
      case "evidence":
        return <EvidenceBrowse data={data} initialSelectedId={selectedRecordId} onSelectId={setRecordId} />;
      case "event":
        return <EventBrowse data={data} initialSelectedId={selectedRecordId} onSelectId={setRecordId} />;
      case "invariant":
        return <InvariantBrowse data={data} initialSelectedId={selectedRecordId} onSelectId={setRecordId} />;
      case "scenario":
        return <ScenarioBrowse data={data} initialSelectedId={selectedRecordId} onSelectId={setRecordId} />;
      default:
        return (
          <ComingSoonView
            type={selectedType}
            count={data.counts[RECORD_TYPES.find((t) => t.key === selectedType)?.countKey ?? ""] ?? 0}
          />
        );
    }
  }

  return (
    <div className="min-h-screen bg-[var(--nc-cream)]">
      {/* Header */}
      <section className="section-dark py-12 sm:py-16">
        <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
          <h1 className="heading-display text-4xl sm:text-5xl text-white mb-4">Unified Registry</h1>
          <p className="text-gray-400 text-lg max-w-3xl">
            Single source of truth for all simulation structure — parameters, rules, flows, entities, phases, events, evidence, invariants, and scenarios.
            <span className="block text-sm mt-2 text-gray-500">
              Index generated at {new Date(data.generated_at).toLocaleString()}
            </span>
          </p>

          {/* Summary count chips */}
          <div className="flex flex-wrap gap-2 mt-6">
            {RECORD_TYPES.map(({ key, label, countKey }) => {
              const count = data.counts[countKey] ?? 0;
              return (
                <button
                  key={key}
                  onClick={() => setType(key)}
                  className={`flex items-center gap-1.5 px-3 py-1.5 rounded-full text-sm border transition ${
                    selectedType === key
                      ? "bg-white text-[var(--nc-dark)] border-white font-semibold"
                      : "bg-transparent text-gray-300 border-gray-600 hover:border-gray-400 hover:text-white"
                  }`}
                >
                  <Database className="w-3.5 h-3.5" />
                  {label}
                  <span
                    className={`ml-0.5 px-1.5 py-0.5 rounded-full text-xs font-bold ${
                      selectedType === key ? "bg-[var(--nc-dark)] text-white" : "bg-gray-700 text-gray-300"
                    }`}
                  >
                    {count}
                  </span>
                </button>
              );
            })}
          </div>

          {/* Global search */}
          <div className="mt-6">
            <GlobalSearch data={data} />
          </div>
        </div>
      </section>

      {/* Type tab bar */}
      <div className="sticky top-0 z-40 bg-white border-b border-gray-200 shadow-sm">
        <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
          <div className="flex overflow-x-auto gap-0 -mb-px">
            {RECORD_TYPES.map(({ key, label, countKey }) => {
              const count = data.counts[countKey] ?? 0;
              const isActive = selectedType === key;
              const isImplemented = ["parameter", "rule", "flow", "entity", "evidence", "event", "invariant", "scenario"].includes(key);
              return (
                <button
                  key={key}
                  onClick={() => setType(key)}
                  className={`relative flex items-center gap-1.5 px-4 py-3.5 text-sm font-medium whitespace-nowrap border-b-2 transition shrink-0 ${
                    isActive
                      ? "border-[var(--nc-blue)] text-[var(--nc-blue)]"
                      : "border-transparent text-gray-500 hover:text-gray-700 hover:border-gray-300"
                  } ${!isImplemented ? "opacity-60" : ""}`}
                >
                  {label}
                  <span
                    className={`inline-flex items-center px-1.5 py-0.5 rounded-full text-[10px] font-bold ${
                      isActive
                        ? "bg-blue-100 text-[var(--nc-blue)]"
                        : "bg-gray-100 text-gray-500"
                    }`}
                  >
                    {count}
                  </span>
                </button>
              );
            })}
          </div>
        </div>
      </div>

      {/* Content */}
      <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 py-8">
        {/* Breadcrumb */}
        <div className="flex items-center gap-2 mb-6 text-sm text-gray-500">
          <span>Registry</span>
          <span>/</span>
          <span className="text-[var(--nc-dark)] font-medium">{prettyKey(selectedType)}</span>
          <StatusBadge
            status={data.counts[RECORD_TYPES.find((t) => t.key === selectedType)?.countKey ?? ""] ? "audited" : undefined}
            className="ml-2 hidden"
          />
        </div>

        {renderContent()}
      </div>
    </div>
  );
}

function LoadingScreen() {
  return (
    <div className="min-h-screen flex items-center justify-center bg-[var(--nc-cream)]">
      <div className="text-[var(--nc-dark-50)] text-lg">Loading registry…</div>
    </div>
  );
}

export default function RegistryPage() {
  return (
    <Suspense fallback={<LoadingScreen />}>
      <RegistryContent />
    </Suspense>
  );
}
