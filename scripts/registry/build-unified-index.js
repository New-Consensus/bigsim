#!/usr/bin/env node

const fs = require("node:fs");
const path = require("node:path");

function loadYaml() {
  try {
    return require("js-yaml");
  } catch (_err) {
    const dashboardPath = path.resolve(__dirname, "../../dashboard/node_modules/js-yaml");
    try {
      return require(dashboardPath);
    } catch (_err2) {
      console.error("Unable to load js-yaml. Install it or run dashboard install first.");
      process.exit(1);
    }
  }
}

const yaml = loadYaml();
const REPO_ROOT = path.resolve(__dirname, "../..");
const REGISTRY_ROOT = path.join(REPO_ROOT, "registry");
const OUTPUT_PATH = path.join(REPO_ROOT, "dashboard/public/data/unified-registry-index.json");
const DEFAULT_TRACE_PARAM_ID = "param.transfer.eitc_max_benefit_rate";
const TRACE_SEED_PARAM_IDS = [
  DEFAULT_TRACE_PARAM_ID,
  "param.job_search.unemployed_search_prob",
];

function toPosix(p) {
  return p.split(path.sep).join("/");
}

function ensureArray(value) {
  return Array.isArray(value) ? value : [];
}

function collectYamlFiles(dir) {
  const out = [];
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

function inferRegistryType(relativeFile) {
  const parts = relativeFile.split("/");
  if (parts.length < 2) return "unknown";
  if (parts[1] === "phases.yaml") return "phases";
  return parts[1] || "unknown";
}

function addRecords(bucket, records, sourceFile) {
  for (const record of ensureArray(records)) {
    if (!record || typeof record !== "object") continue;
    bucket.push({ ...record, _source_file: sourceFile });
  }
}

function addEdge(list, seen, edge, keyFields) {
  for (const field of keyFields) {
    if (!edge[field] || typeof edge[field] !== "string") return;
  }
  const key = keyFields.map((field) => edge[field]).join("::");
  if (seen.has(key)) return;
  seen.add(key);
  list.push(edge);
}

function sortById(a, b) {
  return String(a.id || "").localeCompare(String(b.id || ""));
}

if (!fs.existsSync(REGISTRY_ROOT)) {
  console.error(`Registry root does not exist: ${REGISTRY_ROOT}`);
  process.exit(1);
}

const yamlFiles = collectYamlFiles(REGISTRY_ROOT);

const entities = [];
const parameters = [];
const rules = [];
const flows = [];
const evidence = [];
const invariants = [];
const events = [];
const scenarios = [];
const phases = [];
const artifacts = [];

for (const file of yamlFiles) {
  const raw = fs.readFileSync(file, "utf8");
  const parsed = yaml.load(raw) || {};
  if (!parsed || typeof parsed !== "object") continue;

  const relativeFile = toPosix(path.relative(REPO_ROOT, file));
  const registryType = typeof parsed.registry_type === "string"
    ? parsed.registry_type
    : inferRegistryType(relativeFile.replace(/^registry\//, ""));

  artifacts.push({
    file: relativeFile,
    registry_type: registryType,
    id: parsed.id || null,
    status: parsed.status || null,
    version: parsed.version || null,
  });

  addRecords(entities, parsed.entities, relativeFile);
  addRecords(parameters, parsed.parameters, relativeFile);
  addRecords(rules, parsed.rules, relativeFile);
  addRecords(flows, parsed.flows, relativeFile);
  addRecords(evidence, parsed.evidence, relativeFile);
  addRecords(invariants, parsed.invariants, relativeFile);
  addRecords(events, parsed.events, relativeFile);
  addRecords(scenarios, parsed.scenarios, relativeFile);
  addRecords(phases, parsed.phases, relativeFile);
}

entities.sort(sortById);
parameters.sort(sortById);
rules.sort(sortById);
flows.sort(sortById);
evidence.sort(sortById);
invariants.sort(sortById);
events.sort(sortById);
scenarios.sort(sortById);
phases.sort((a, b) => Number(a.order || 0) - Number(b.order || 0));
artifacts.sort((a, b) => a.file.localeCompare(b.file));

const paramsById = new Map(parameters.filter((p) => typeof p.id === "string").map((p) => [p.id, p]));
const rulesById = new Map(rules.filter((r) => typeof r.id === "string").map((r) => [r.id, r]));
const flowsById = new Map(flows.filter((f) => typeof f.id === "string").map((f) => [f.id, f]));
const evidenceById = new Map(evidence.filter((e) => typeof e.id === "string").map((e) => [e.id, e]));
const eventsById = new Map(events.filter((e) => typeof e.id === "string").map((e) => [e.id, e]));

const parametersToRules = [];
const rulesToFlows = [];
const evidenceToTargets = [];
const eventsToEffects = [];

const p2rSeen = new Set();
const r2fSeen = new Set();
const e2tSeen = new Set();

for (const parameter of parameters) {
  const parameterId = parameter.id;
  for (const ruleId of ensureArray(parameter.consumed_by_rules)) {
    addEdge(parametersToRules, p2rSeen, {
      parameter_id: parameterId,
      rule_id: ruleId,
      source: "parameter.consumed_by_rules",
    }, ["parameter_id", "rule_id"]);
  }
  for (const ruleId of ensureArray(parameter.linked_rules)) {
    addEdge(parametersToRules, p2rSeen, {
      parameter_id: parameterId,
      rule_id: ruleId,
      source: "parameter.linked_rules",
    }, ["parameter_id", "rule_id"]);
  }
}

for (const rule of rules) {
  const ruleId = rule.id;
  for (const parameterId of ensureArray(rule.reads_params)) {
    addEdge(parametersToRules, p2rSeen, {
      parameter_id: parameterId,
      rule_id: ruleId,
      source: "rule.reads_params",
    }, ["parameter_id", "rule_id"]);
  }
  for (const flowId of [...ensureArray(rule.emits_flows), ...ensureArray(rule.touched_flows)]) {
    addEdge(rulesToFlows, r2fSeen, {
      rule_id: ruleId,
      flow_id: flowId,
      source: "rule.emits_or_touched_flows",
    }, ["rule_id", "flow_id"]);
  }
}

for (const flow of flows) {
  const flowId = flow.id;
  for (const ruleId of ensureArray(flow.linked_rule_ids)) {
    addEdge(rulesToFlows, r2fSeen, {
      rule_id: ruleId,
      flow_id: flowId,
      source: "flow.linked_rule_ids",
    }, ["rule_id", "flow_id"]);
  }
}

for (const ev of evidence) {
  const evidenceId = ev.id;
  for (const parameterId of ensureArray(ev.mapped_param_ids)) {
    addEdge(evidenceToTargets, e2tSeen, {
      evidence_id: evidenceId,
      target_type: "parameter",
      target_id: parameterId,
    }, ["evidence_id", "target_type", "target_id"]);
  }
  for (const ruleId of ensureArray(ev.mapped_rule_ids)) {
    addEdge(evidenceToTargets, e2tSeen, {
      evidence_id: evidenceId,
      target_type: "rule",
      target_id: ruleId,
    }, ["evidence_id", "target_type", "target_id"]);
  }
  for (const flowId of ensureArray(ev.mapped_flow_ids)) {
    addEdge(evidenceToTargets, e2tSeen, {
      evidence_id: evidenceId,
      target_type: "flow",
      target_id: flowId,
    }, ["evidence_id", "target_type", "target_id"]);
  }
}

for (const event of events) {
  const eventId = event.id;
  for (const effect of ensureArray(event.effects)) {
    if (!effect || typeof effect !== "object") continue;
    eventsToEffects.push({
      event_id: eventId,
      effect_id: effect.id || null,
      parameter_id: effect.parameter_id || null,
      field: effect.field || null,
      before: effect.before,
      after: effect.after,
      status: effect.status || null,
    });
  }
}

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

function uniq(values) {
  return [...new Set(values.filter((value) => typeof value === "string"))].sort((a, b) => a.localeCompare(b));
}

function buildTrace(parameterId) {
  const parameter = paramsById.get(parameterId) || null;

  const ruleIds = uniq([
    ...parametersToRules.filter((edge) => edge.parameter_id === parameterId).map((edge) => edge.rule_id),
    ...ensureArray(parameter && parameter.consumed_by_rules),
  ]);

  const flowIds = uniq([
    ...rulesToFlows
      .filter((edge) => ruleIds.includes(edge.rule_id))
      .map((edge) => edge.flow_id),
    ...ensureArray(parameter && parameter.linked_flows),
  ]);

  const evidenceIds = uniq([
    ...evidenceToTargets
      .filter((edge) => edge.target_type === "parameter" && edge.target_id === parameterId)
      .map((edge) => edge.evidence_id),
    ...evidenceToTargets
      .filter((edge) => edge.target_type === "rule" && ruleIds.includes(edge.target_id))
      .map((edge) => edge.evidence_id),
    ...evidenceToTargets
      .filter((edge) => edge.target_type === "flow" && flowIds.includes(edge.target_id))
      .map((edge) => edge.evidence_id),
    ...ensureArray(parameter && parameter.evidence_ids),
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
  ...TRACE_SEED_PARAM_IDS,
  ...parameters.map((parameter) => parameter.id),
]);

const traces = {};
for (const parameterId of traceParamIds) {
  traces[parameterId] = buildTrace(parameterId);
}

const output = {
  generated_at: new Date().toISOString(),
  source_root: "registry",
  default_trace_parameter_id: DEFAULT_TRACE_PARAM_ID,
  counts: {
    artifact_files: artifacts.length,
    entities: entities.length,
    parameters: parameters.length,
    rules: rules.length,
    phases: phases.length,
    flows: flows.length,
    evidence: evidence.length,
    invariants: invariants.length,
    events: events.length,
    scenarios: scenarios.length,
  },
  artifacts,
  entities,
  parameters,
  rules,
  phases,
  flows,
  evidence,
  invariants,
  events,
  scenarios,
  links: {
    parameters_to_rules: parametersToRules,
    rules_to_flows: rulesToFlows,
    evidence_to_targets: evidenceToTargets,
    events_to_effects: eventsToEffects,
  },
  traces,
};

fs.mkdirSync(path.dirname(OUTPUT_PATH), { recursive: true });
fs.writeFileSync(OUTPUT_PATH, JSON.stringify(output, null, 2));

console.log(`Wrote unified registry index: ${toPosix(path.relative(REPO_ROOT, OUTPUT_PATH))}`);
console.log(`Counts: ${JSON.stringify(output.counts)}`);
