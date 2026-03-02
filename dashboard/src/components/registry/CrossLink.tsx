"use client";

import { useRouter } from "next/navigation";

const PREFIX_TO_TYPE: Record<string, string> = {
  param: "parameter",
  rule: "rule",
  flow: "flow",
  entity: "entity",
  evidence: "evidence",
  ev: "evidence",
  event: "event",
  invariant: "invariant",
  inv: "invariant",
  scenario: "scenario",
  phase: "phase",
};

function inferType(id: string): string | null {
  const prefix = id.split(".")[0];
  return PREFIX_TO_TYPE[prefix] ?? null;
}

export function CrossLink({ id, type }: { id: string; type?: string }) {
  const router = useRouter();
  const resolvedType = type ?? inferType(id);

  if (!resolvedType) {
    return <span className="font-mono text-xs text-gray-600">{id}</span>;
  }

  return (
    <button
      onClick={(e) => {
        e.stopPropagation();
        router.push(`/registry?type=${resolvedType}&id=${encodeURIComponent(id)}`);
      }}
      className="inline font-mono text-xs text-blue-600 hover:text-blue-800 hover:underline cursor-pointer truncate text-left"
      title={`Go to ${resolvedType}: ${id}`}
    >
      {id}
    </button>
  );
}
