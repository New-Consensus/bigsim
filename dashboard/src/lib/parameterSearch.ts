import Fuse from "fuse.js";
import type { ParameterEntry } from "./parameterData";

let fuseInstance: Fuse<ParameterEntry> | null = null;

export function getSearchIndex(params: ParameterEntry[]): Fuse<ParameterEntry> {
  if (!fuseInstance) {
    fuseInstance = new Fuse(params, {
      keys: [
        { name: "name", weight: 3 },
        { name: "struct", weight: 2 },
        { name: "description", weight: 1.5 },
        { name: "domain", weight: 1 },
        { name: "valueNote", weight: 0.8 },
        { name: "impact", weight: 0.5 },
        { name: "sources", weight: 0.3 },
      ],
      threshold: 0.35,
      includeScore: true,
      ignoreLocation: true,
      minMatchCharLength: 2,
    });
  }
  return fuseInstance;
}

export function searchParams(
  params: ParameterEntry[],
  query: string
): ParameterEntry[] {
  if (!query.trim()) return params;
  const fuse = getSearchIndex(params);
  return fuse.search(query).map((r) => r.item);
}
