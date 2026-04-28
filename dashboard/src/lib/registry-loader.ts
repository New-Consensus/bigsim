import fs from "node:fs";
import path from "node:path";
import yaml from "js-yaml";
import type {
  UnifiedRegistryIndex,
  EventEffect,
} from "@/components/registry/types";

const REGISTRY_ROOT = path.resolve(process.cwd(), "..", "registry");
const DEFAULT_TRACE_PARAM_ID = "param.transfer.eitc_max_benefit_rate";

function toPosix(p: string): string {
  return p.split(path.sep).join("/");
}

function ensureArray<T>(value: unknown): T[] {
  return Array.isArray(value) ? value : [];
}

function collectYamlFiles(dir: string): string[] {
  const out: string[] = [];
  const entries = fs.readdirSync(dir, { withFileTypes: true });
  for (const entry of entries) {
    const full = path.join(dir, entry.name);
    if (entry.isDirectory()) {
      out.push(...collectYamlFiles(full));
      continue;
    }
    if (entry.isFile() && (entry.name.endsWith(".yaml") || entry.name.endsWith(".yml"))) {
      out.push(full);
    }
  }
  return out.sort();
}

function inferRegistryType(relativeFile: string): string {
  const parts = relativeFile.split("/");
  if (parts.length === 1 && parts[0] === "phases.yaml") return "phases";
  return parts[0] || "unknown";
}

interface RawRecord {
  id?: string;
  [key: string]: unknown;
}

function normalizeRegistryType(rawType: string): string {
  switch (rawType) {
    case "entity":
    case "entities":
      return "entities";
    case "relationship":
    case "relationships":
      return "relationships";
    case "parameter":
    case "parameters":
      return "parameters";
    case "rule":
    case "rules":
      return "rules";
    case "phase":
    case "phases":
      return "phases";
    case "flow":
    case "flows":
      return "flows";
    case "evidence":
      return "evidence";
    case "invariant":
    case "invariants":
      return "invariants";
    case "event":
    case "events":
      return "events";
    case "regime":
    case "regimes":
      return "regimes";
    case "intervention":
    case "interventions":
      return "interventions";
    case "scenario":
    case "scenarios":
      return "scenarios";
    default:
      return rawType || "unknown";
  }
}

function titleToSlug(value: unknown): string {
  return String(value || "")
    .trim()
    .replace(/([a-z0-9])([A-Z])/g, "$1_$2")
    .replace(/[^a-zA-Z0-9]+/g, "_")
    .replace(/^_+|_+$/g, "")
    .toLowerCase();
}

function deriveEntityId(record: RawRecord, sourceFile: string): string {
  if (typeof record.id === "string" && record.id.startsWith("entity.")) {
    return record.id;
  }
  if (typeof record.id === "string" && record.id.startsWith("registry.entity.")) {
    return record.id.replace(/^registry\./, "");
  }
  const fileSlug = path.basename(sourceFile, path.extname(sourceFile)).toLowerCase();
  return `entity.${fileSlug}`;
}

function normalizeEntityFields(entityId: string, rawFields: unknown): RawRecord[] {
  const entitySlug = entityId.replace(/^entity\./, "");
  return ensureArray<RawRecord>(rawFields).map((field, index) => {
    const rawId =
      typeof field.id === "string"
        ? field.id
        : typeof field.field === "string"
          ? `field.${entitySlug}.${titleToSlug(field.field)}`
          : `field.${entitySlug}.unknown_${index}`;

    return {
      ...field,
      id: rawId,
      role: field.role || field.kind || undefined,
    };
  });
}

function toMonthDate(year: unknown, month: unknown): string | null {
  if (!Number.isInteger(year) || !Number.isInteger(month)) return null;
  return `${String(year).padStart(4, "0")}-${String(month).padStart(2, "0")}-01`;
}

function normalizeEntityRecord(record: RawRecord, sourceFile: string): RawRecord {
  const entityId = deriveEntityId(record, sourceFile);
  return {
    ...record,
    id: entityId,
    class: record.class || titleToSlug(record.name || entityId.replace(/^entity\./, "")),
    fields: normalizeEntityFields(entityId, record.fields),
    _artifact_id: typeof record.id === "string" ? record.id : null,
    _source_file: sourceFile,
  };
}

function normalizeScenarioRecord(record: RawRecord, sourceFile: string): RawRecord {
  const timelineRecord =
    record.timeline && typeof record.timeline === "object"
      ? (record.timeline as RawRecord)
      : null;
  const startDate = timelineRecord?.start_date || toMonthDate(record.start_year, record.start_month);
  const endDate = timelineRecord?.end_date || toMonthDate(record.end_year, record.end_month);
  const cadence = timelineRecord?.cadence || "monthly";
  const includedEvents = Array.isArray(record.included_events)
    ? record.included_events
    : ensureArray<RawRecord>(record.events)
        .map((event) => (typeof event.id === "string" ? event.id : null))
        .filter((eventId): eventId is string => Boolean(eventId));
  const eventSelections = Array.isArray(record.events)
    ? ensureArray<RawRecord>(record.events)
        .map((event) =>
          typeof event.id === "string"
            ? {
                id: event.id,
                mode: typeof event.mode === "string" ? event.mode : undefined,
              }
            : null
        )
        .filter((event): event is { id: string; mode: string | undefined } => Boolean(event))
    : undefined;

  return {
    ...record,
    status: record.status || "assumption",
    timeline:
      startDate && endDate
        ? {
            start_date: startDate,
            end_date: endDate,
            cadence,
          }
        : record.timeline,
    included_events: includedEvents,
    event_selections: eventSelections,
    _source_file: sourceFile,
  };
}

function normalizeSingletonRecord(normalizedType: string, record: RawRecord, sourceFile: string): RawRecord {
  switch (normalizedType) {
    case "entities":
      return normalizeEntityRecord(record, sourceFile);
    case "scenarios":
      return normalizeScenarioRecord(record, sourceFile);
    default:
      return { ...record, _source_file: sourceFile };
  }
}

function addRecords(
  bucket: RawRecord[],
  records: unknown,
  sourceFile: string,
  normalizedType: string,
) {
  for (const record of ensureArray<RawRecord>(records)) {
    if (!record || typeof record !== "object") continue;
    bucket.push(normalizeSingletonRecord(normalizedType, record, sourceFile));
  }
}

function addSingletonRecord(
  bucket: RawRecord[],
  record: RawRecord,
  sourceFile: string,
  normalizedType: string,
) {
  if (!record || typeof record !== "object") return;
  bucket.push(normalizeSingletonRecord(normalizedType, record, sourceFile));
}

function shouldUseSingletonShape(parsed: Record<string, unknown>, normalizedType: string): boolean {
  if (normalizedType === "phases") return false;
  if (!parsed.id) return false;
  return !Array.isArray(parsed[normalizedType]);
}

interface Edge {
  [key: string]: unknown;
}

function addEdge(list: Edge[], seen: Set<string>, edge: Edge, keyFields: string[]) {
  for (const field of keyFields) {
    if (!edge[field] || typeof edge[field] !== "string") return;
  }
  const key = keyFields.map((field) => edge[field]).join("::");
  if (seen.has(key)) return;
  seen.add(key);
  list.push(edge);
}

function sortById(a: RawRecord, b: RawRecord): number {
  return String(a.id || "").localeCompare(String(b.id || ""));
}

function uniq(values: unknown[]): string[] {
  return [...new Set(values.filter((v): v is string => typeof v === "string"))].sort();
}

export async function loadRegistryIndex(): Promise<UnifiedRegistryIndex> {
  if (!fs.existsSync(REGISTRY_ROOT)) {
    throw new Error(`Registry root does not exist: ${REGISTRY_ROOT}`);
  }

  const repoRoot = path.resolve(REGISTRY_ROOT, "..");
  const yamlFiles = collectYamlFiles(REGISTRY_ROOT);

  const entities: RawRecord[] = [];
  const relationships: RawRecord[] = [];
  const parameters: RawRecord[] = [];
  const rules: RawRecord[] = [];
  const flows: RawRecord[] = [];
  const evidence: RawRecord[] = [];
  const invariants: RawRecord[] = [];
  const events: RawRecord[] = [];
  const regimes: RawRecord[] = [];
  const interventions: RawRecord[] = [];
  const scenarios: RawRecord[] = [];
  const phases: RawRecord[] = [];
  const artifacts: Array<{
    file: string;
    registry_type: string;
    declared_registry_type?: string | null;
    id: string | null;
    status: string | null;
    version: string | null;
  }> = [];

  for (const file of yamlFiles) {
    const raw = fs.readFileSync(file, "utf8");
    const parsed = yaml.load(raw) as Record<string, unknown> | null;
    if (!parsed || typeof parsed !== "object") continue;

    const relativeFile = toPosix(path.relative(repoRoot, file));
    const declaredRegistryType =
      typeof parsed.registry_type === "string"
        ? parsed.registry_type
        : inferRegistryType(relativeFile.replace(/^registry\//, ""));
    const registryType = normalizeRegistryType(declaredRegistryType);

    artifacts.push({
      file: relativeFile,
      registry_type: registryType,
      declared_registry_type: declaredRegistryType,
      id: (parsed.id as string) || null,
      status: (parsed.status as string) || null,
      version: (parsed.version as string) || null,
    });

    switch (registryType) {
      case "entities":
        if (Array.isArray(parsed.entities)) addRecords(entities, parsed.entities, relativeFile, registryType);
        else if (shouldUseSingletonShape(parsed, registryType)) addSingletonRecord(entities, parsed, relativeFile, registryType);
        break;
      case "relationships":
        if (Array.isArray(parsed.relationships)) addRecords(relationships, parsed.relationships, relativeFile, registryType);
        else if (shouldUseSingletonShape(parsed, registryType)) addSingletonRecord(relationships, parsed, relativeFile, registryType);
        break;
      case "parameters":
        addRecords(parameters, parsed.parameters, relativeFile, registryType);
        break;
      case "rules":
        addRecords(rules, parsed.rules, relativeFile, registryType);
        break;
      case "phases":
        addRecords(phases, parsed.phases, relativeFile, registryType);
        break;
      case "flows":
        addRecords(flows, parsed.flows, relativeFile, registryType);
        break;
      case "evidence":
        addRecords(evidence, parsed.evidence, relativeFile, registryType);
        break;
      case "invariants":
        addRecords(invariants, parsed.invariants, relativeFile, registryType);
        break;
      case "events":
        addRecords(events, parsed.events, relativeFile, registryType);
        break;
      case "regimes":
        if (Array.isArray(parsed.regimes)) addRecords(regimes, parsed.regimes, relativeFile, registryType);
        else if (shouldUseSingletonShape(parsed, registryType)) addSingletonRecord(regimes, parsed, relativeFile, registryType);
        break;
      case "interventions":
        if (Array.isArray(parsed.interventions)) addRecords(interventions, parsed.interventions, relativeFile, registryType);
        else if (shouldUseSingletonShape(parsed, registryType)) addSingletonRecord(interventions, parsed, relativeFile, registryType);
        break;
      case "scenarios":
        if (Array.isArray(parsed.scenarios)) addRecords(scenarios, parsed.scenarios, relativeFile, registryType);
        else if (shouldUseSingletonShape(parsed, registryType)) addSingletonRecord(scenarios, parsed, relativeFile, registryType);
        break;
      default:
        break;
    }
  }

  entities.sort(sortById);
  relationships.sort(sortById);
  parameters.sort(sortById);
  rules.sort(sortById);
  flows.sort(sortById);
  evidence.sort(sortById);
  invariants.sort(sortById);
  events.sort(sortById);
  regimes.sort(sortById);
  interventions.sort(sortById);
  scenarios.sort(sortById);
  phases.sort((a, b) => Number(a.order || 0) - Number(b.order || 0));
  artifacts.sort((a, b) => a.file.localeCompare(b.file));

  // Build lookup maps
  const paramsById = new Map(
    parameters.filter((p) => typeof p.id === "string").map((p) => [p.id!, p])
  );
  const rulesById = new Map(
    rules.filter((r) => typeof r.id === "string").map((r) => [r.id!, r])
  );
  const flowsById = new Map(
    flows.filter((f) => typeof f.id === "string").map((f) => [f.id!, f])
  );
  const evidenceById = new Map(
    evidence.filter((e) => typeof e.id === "string").map((e) => [e.id!, e])
  );
  const eventsById = new Map(
    events.filter((e) => typeof e.id === "string").map((e) => [e.id!, e])
  );

  // Build cross-reference edges
  const parametersToRules: Edge[] = [];
  const rulesToFlows: Edge[] = [];
  const evidenceToTargets: Edge[] = [];
  const eventsToEffects: EventEffect[] = [];

  const p2rSeen = new Set<string>();
  const r2fSeen = new Set<string>();
  const e2tSeen = new Set<string>();

  for (const parameter of parameters) {
    const parameterId = parameter.id;
    for (const ruleId of ensureArray<string>(parameter.consumed_by_rules)) {
      addEdge(parametersToRules, p2rSeen, {
        parameter_id: parameterId,
        rule_id: ruleId,
        source: "parameter.consumed_by_rules",
      }, ["parameter_id", "rule_id"]);
    }
    for (const ruleId of ensureArray<string>(parameter.linked_rules)) {
      addEdge(parametersToRules, p2rSeen, {
        parameter_id: parameterId,
        rule_id: ruleId,
        source: "parameter.linked_rules",
      }, ["parameter_id", "rule_id"]);
    }
  }

  for (const rule of rules) {
    const ruleId = rule.id;
    for (const parameterId of ensureArray<string>(rule.reads_params)) {
      addEdge(parametersToRules, p2rSeen, {
        parameter_id: parameterId,
        rule_id: ruleId,
        source: "rule.reads_params",
      }, ["parameter_id", "rule_id"]);
    }
    for (const flowId of [
      ...ensureArray<string>(rule.emits_flows),
      ...ensureArray<string>(rule.touched_flows),
    ]) {
      addEdge(rulesToFlows, r2fSeen, {
        rule_id: ruleId,
        flow_id: flowId,
        source: "rule.emits_or_touched_flows",
      }, ["rule_id", "flow_id"]);
    }
  }

  for (const flow of flows) {
    const flowId = flow.id;
    for (const ruleId of ensureArray<string>(flow.linked_rule_ids)) {
      addEdge(rulesToFlows, r2fSeen, {
        rule_id: ruleId,
        flow_id: flowId,
        source: "flow.linked_rule_ids",
      }, ["rule_id", "flow_id"]);
    }
  }

  for (const ev of evidence) {
    const evidenceId = ev.id;
    for (const parameterId of ensureArray<string>(ev.mapped_param_ids)) {
      addEdge(evidenceToTargets, e2tSeen, {
        evidence_id: evidenceId,
        target_type: "parameter",
        target_id: parameterId,
      }, ["evidence_id", "target_type", "target_id"]);
    }
    for (const ruleId of ensureArray<string>(ev.mapped_rule_ids)) {
      addEdge(evidenceToTargets, e2tSeen, {
        evidence_id: evidenceId,
        target_type: "rule",
        target_id: ruleId,
      }, ["evidence_id", "target_type", "target_id"]);
    }
    for (const flowId of ensureArray<string>(ev.mapped_flow_ids)) {
      addEdge(evidenceToTargets, e2tSeen, {
        evidence_id: evidenceId,
        target_type: "flow",
        target_id: flowId,
      }, ["evidence_id", "target_type", "target_id"]);
    }
  }

  for (const event of events) {
    const eventId = event.id;
    for (const effect of ensureArray<Record<string, unknown>>(event.effects)) {
      if (!effect || typeof effect !== "object") continue;
      eventsToEffects.push({
        event_id: eventId!,
        effect_id: (effect.id as string) || null,
        parameter_id: (effect.parameter_id as string) || null,
        field: (effect.field as string) || null,
        before: effect.before,
        after: effect.after,
        status: (effect.status as string) || null,
      });
    }
  }

  // Sort edges
  parametersToRules.sort((a, b) => {
    const aKey = `${a.parameter_id}|${a.rule_id}`;
    const bKey = `${b.parameter_id}|${b.rule_id}`;
    return aKey.localeCompare(bKey);
  });

  rulesToFlows.sort((a, b) => {
    const aKey = `${a.rule_id}|${a.flow_id}`;
    const bKey = `${b.rule_id}|${b.flow_id}`;
    return aKey.localeCompare(bKey);
  });

  evidenceToTargets.sort((a, b) => {
    const aKey = `${a.evidence_id}|${a.target_type}|${a.target_id}`;
    const bKey = `${b.evidence_id}|${b.target_type}|${b.target_id}`;
    return aKey.localeCompare(bKey);
  });

  eventsToEffects.sort((a, b) => {
    const aKey = `${a.event_id}|${a.parameter_id || ""}|${a.field || ""}`;
    const bKey = `${b.event_id}|${b.parameter_id || ""}|${b.field || ""}`;
    return aKey.localeCompare(bKey);
  });

  // Build traces
  function buildTrace(parameterId: string) {
    const parameter = paramsById.get(parameterId) || null;

    const ruleIds = uniq([
      ...parametersToRules
        .filter((edge) => edge.parameter_id === parameterId)
        .map((edge) => edge.rule_id as string),
      ...ensureArray<string>(parameter && parameter.consumed_by_rules),
    ]);

    const flowIds = uniq([
      ...rulesToFlows
        .filter((edge) => ruleIds.includes(edge.rule_id as string))
        .map((edge) => edge.flow_id as string),
      ...ensureArray<string>(parameter && parameter.linked_flows),
    ]);

    const evidenceIds = uniq([
      ...evidenceToTargets
        .filter((edge) => edge.target_type === "parameter" && edge.target_id === parameterId)
        .map((edge) => edge.evidence_id as string),
      ...evidenceToTargets
        .filter((edge) => edge.target_type === "rule" && ruleIds.includes(edge.target_id as string))
        .map((edge) => edge.evidence_id as string),
      ...evidenceToTargets
        .filter((edge) => edge.target_type === "flow" && flowIds.includes(edge.target_id as string))
        .map((edge) => edge.evidence_id as string),
      ...ensureArray<string>(parameter && parameter.evidence_ids),
    ]);

    const eventIds = uniq(
      eventsToEffects
        .filter((edge) => edge.parameter_id === parameterId)
        .map((edge) => edge.event_id)
    );

    return {
      parameter: parameter || { id: parameterId, missing: true },
      rules: ruleIds.map((id) => rulesById.get(id)).filter(Boolean),
      flows: flowIds.map((id) => flowsById.get(id)).filter(Boolean),
      evidence: evidenceIds.map((id) => evidenceById.get(id)).filter(Boolean),
      events: eventIds.map((id) => eventsById.get(id)).filter(Boolean),
      event_effects: eventsToEffects.filter((edge) => edge.parameter_id === parameterId),
    };
  }

  const traceParamIds = uniq([
    DEFAULT_TRACE_PARAM_ID,
    ...parameters.map((p) => p.id),
  ]);

  const traces: Record<string, ReturnType<typeof buildTrace>> = {};
  for (const parameterId of traceParamIds) {
    traces[parameterId] = buildTrace(parameterId);
  }

  return {
    generated_at: new Date().toISOString(),
    source_root: "registry",
    default_trace_parameter_id: DEFAULT_TRACE_PARAM_ID,
    counts: {
      artifact_files: artifacts.length,
      entities: entities.length,
      relationships: relationships.length,
      parameters: parameters.length,
      rules: rules.length,
      phases: phases.length,
      flows: flows.length,
      evidence: evidence.length,
      invariants: invariants.length,
      events: events.length,
      regimes: regimes.length,
      interventions: interventions.length,
      scenarios: scenarios.length,
    },
    artifacts,
    entities: entities as UnifiedRegistryIndex["entities"],
    relationships: relationships as UnifiedRegistryIndex["relationships"],
    parameters: parameters as UnifiedRegistryIndex["parameters"],
    rules: rules as UnifiedRegistryIndex["rules"],
    phases: phases as UnifiedRegistryIndex["phases"],
    flows: flows as UnifiedRegistryIndex["flows"],
    evidence: evidence as UnifiedRegistryIndex["evidence"],
    invariants: invariants as UnifiedRegistryIndex["invariants"],
    events: events as UnifiedRegistryIndex["events"],
    regimes: regimes as UnifiedRegistryIndex["regimes"],
    interventions: interventions as UnifiedRegistryIndex["interventions"],
    scenarios: scenarios as UnifiedRegistryIndex["scenarios"],
    links: {
      parameters_to_rules: parametersToRules as UnifiedRegistryIndex["links"]["parameters_to_rules"],
      rules_to_flows: rulesToFlows as UnifiedRegistryIndex["links"]["rules_to_flows"],
      evidence_to_targets: evidenceToTargets as UnifiedRegistryIndex["links"]["evidence_to_targets"],
      events_to_effects: eventsToEffects,
    },
    traces,
  } as UnifiedRegistryIndex;
}
