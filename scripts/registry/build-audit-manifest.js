#!/usr/bin/env node

const fs = require("node:fs");
const path = require("node:path");

function loadYaml() {
  try {
    return require("js-yaml");
  } catch (_err) {
    return require(path.resolve(__dirname, "../../dashboard/node_modules/js-yaml"));
  }
}

const yaml = loadYaml();
const REPO_ROOT = path.resolve(__dirname, "../..");
const REGISTRY_ROOT = path.join(REPO_ROOT, "registry");
const DEFAULT_OUTPUT_PATH = path.join(REGISTRY_ROOT, "audit-manifest.json");
const PILOT_DOMAINS = new Set([
  "banking",
  "credit",
  "foreclosure",
  "housing",
  "housing_market",
  "job_search",
  "labor_force",
  "transfer",
  "wage",
]);

function toPosix(p) {
  return p.split(path.sep).join("/");
}

function ensureArray(value) {
  return Array.isArray(value) ? value : [];
}

function collectYamlFiles(dir) {
  const out = [];
  for (const entry of fs.readdirSync(dir, { withFileTypes: true })) {
    const full = path.join(dir, entry.name);
    if (entry.isDirectory()) {
      out.push(...collectYamlFiles(full));
    } else if (entry.isFile() && (entry.name.endsWith(".yaml") || entry.name.endsWith(".yml"))) {
      out.push(full);
    }
  }
  return out.sort();
}

function inferRegistryType(relativeFile) {
  const parts = relativeFile.split("/");
  if (parts.length === 1 && parts[0] === "phases.yaml") return "phases";
  return parts[0] || "unknown";
}

function normalizeRegistryType(rawType) {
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

function singularType(registryType) {
  if (registryType === "evidence") return "evidence";
  if (registryType === "entities") return "entity";
  if (registryType.endsWith("ies")) return `${registryType.slice(0, -3)}y`;
  if (registryType.endsWith("s")) return registryType.slice(0, -1);
  return registryType;
}

function shouldUseSingletonShape(parsed, normalizedType) {
  if (!parsed || typeof parsed !== "object") return false;
  if (normalizedType === "phases") return false;
  if (!parsed.id) return false;
  return !Array.isArray(parsed[normalizedType]);
}

function collectRecords(parsed, normalizedType) {
  if (normalizedType === "phases") return ensureArray(parsed.phases);
  if (Array.isArray(parsed[normalizedType])) return parsed[normalizedType];
  if (shouldUseSingletonShape(parsed, normalizedType)) return [parsed];
  return [];
}

function domainFromId(recordId, fallbackFile) {
  if (typeof recordId === "string") {
    const parts = recordId.split(".");
    if (parts.length > 1) return parts[1];
  }
  const basename = path.basename(fallbackFile, path.extname(fallbackFile));
  return basename.replace(/_params$/, "");
}

function normalizeTargetId(record, targetType, relativeFile) {
  if (targetType === "entity" && typeof record.id === "string" && record.id.startsWith("registry.entity.")) {
    return record.id.replace(/^registry\./, "");
  }
  return record.id || `${targetType}.${domainFromId(null, relativeFile)}.unknown`;
}

function hasSchedule(record) {
  return Boolean(record.schedule || record.time_varying_schedule || record.scheduled_values);
}

function inferValueShape(record, targetType) {
  if (record.value_shape) return { value: record.value_shape, source: "record" };
  if (targetType !== "parameter") return { value: "nested_ref", source: "inferred" };

  const type = String(record.type || "").toLowerCase();
  if (type === "bool" || type === "boolean" || typeof record.default === "boolean" || typeof record.value === "boolean") {
    return { value: "boolean", source: "inferred" };
  }
  if (Array.isArray(record.default) || Array.isArray(record.value) || type.includes("vector") || type.includes("array")) {
    return { value: "vector", source: "inferred" };
  }
  if (type === "string" && Array.isArray(record.allowed_values)) {
    return { value: "enum", source: "inferred" };
  }
  if ((record.default && typeof record.default === "object") || (record.value && typeof record.value === "object")) {
    return { value: "nested_ref", source: "inferred" };
  }
  return { value: "scalar", source: "inferred" };
}

function inferTimeBehavior(record, targetType) {
  if (record.time_behavior) return { value: record.time_behavior, source: "record" };

  const klass = String(record.class || "").toLowerCase();
  if (targetType === "event" || targetType === "regime" || targetType === "scenario") {
    return { value: "scheduled", source: "inferred" };
  }
  if (targetType === "intervention") {
    return { value: "event_mutable", source: "inferred" };
  }
  if (targetType !== "parameter") {
    return { value: "static", source: "inferred" };
  }
  if (hasSchedule(record)) return { value: "scheduled", source: "inferred" };
  if (klass === "initial_condition") return { value: "initial_only", source: "inferred" };
  if (klass.includes("time_varying")) return { value: "scheduled", source: "inferred" };
  if (klass.includes("policy") || klass.includes("intervention")) return { value: "event_mutable", source: "inferred" };
  return { value: "static", source: "inferred" };
}

function inferAuditMethod(record, targetType) {
  if (record.audit_method) return { value: record.audit_method, source: "record" };
  if (targetType !== "parameter") return { value: "structural_assumption", source: "inferred" };

  const klass = String(record.class || "").toLowerCase();
  const dataKind = String(record.data_kind || "").toLowerCase();
  if (hasSchedule(record)) return { value: "scheduled_series", source: "inferred" };
  if (klass === "initial_condition") return { value: "anchor_1986", source: "inferred" };
  if (dataKind === "calibration" || klass === "simulation_knob") return { value: "simulation_knob", source: "inferred" };
  if (Array.isArray(record.historical_range)) return { value: "historical_band", source: "inferred" };
  if (ensureArray(record.sources).length) return { value: "structural_assumption", source: "inferred" };
  return { value: "simulation_knob", source: "inferred" };
}

function sourceTierFor(auditMethod) {
  switch (auditMethod) {
    case "anchor_1986":
    case "historical_band":
    case "scheduled_series":
    case "distribution_match":
    case "cross_sectional_share":
      return "primary_empirical";
    case "behavioral_literature":
      return "secondary_literature";
    case "behavioral_eval":
    case "simulation_knob":
      return "model_validation";
    case "structural_assumption":
    default:
      return "structural_review";
  }
}

function normalizeVerdict(verdict) {
  if (!verdict) return null;
  if (String(verdict).includes("🟢")) return "audited";
  if (String(verdict).includes("🟡")) return "needs_review";
  if (String(verdict).includes("🔴")) return "failed";
  return String(verdict);
}

function targetStatus(record, artifactStatus) {
  return record.audit_status
    || record.status
    || normalizeVerdict(record.verdict)
    || (record.last_audited ? "audited" : null)
    || artifactStatus
    || "unaudited";
}

function ownerNotes(record) {
  return record.audit_notes
    || record.audit_note
    || record.assumption_note
    || record.calibration_note
    || null;
}

function buildTarget(record, targetType, relativeFile, artifactStatus) {
  const targetId = normalizeTargetId(record, targetType, relativeFile);
  const valueShape = inferValueShape(record, targetType);
  const timeBehavior = inferTimeBehavior(record, targetType);
  const auditMethod = inferAuditMethod(record, targetType);

  return {
    target_id: targetId,
    target_type: targetType,
    registry_file: relativeFile,
    domain: domainFromId(targetId, relativeFile),
    value_shape: valueShape.value,
    value_shape_source: valueShape.source,
    time_behavior: timeBehavior.value,
    time_behavior_source: timeBehavior.source,
    audit_method: auditMethod.value,
    audit_method_source: auditMethod.source,
    source_tier_required: sourceTierFor(auditMethod.value),
    evidence_ids: ensureArray(record.evidence_ids),
    source_ids: ensureArray(record.source_ids),
    source_count: ensureArray(record.sources).length,
    status: targetStatus(record, artifactStatus),
    last_audited: record.last_audited || null,
    owner_notes: ownerNotes(record),
  };
}

function increment(map, key) {
  map[key] = (map[key] || 0) + 1;
}

function buildManifest() {
  const targets = [];
  const yamlFiles = collectYamlFiles(REGISTRY_ROOT);

  for (const file of yamlFiles) {
    const parsed = yaml.load(fs.readFileSync(file, "utf8")) || {};
    if (!parsed || typeof parsed !== "object") continue;

    const relativeFile = toPosix(path.relative(REPO_ROOT, file));
    const declaredRegistryType = typeof parsed.registry_type === "string"
      ? parsed.registry_type
      : inferRegistryType(relativeFile.replace(/^registry\//, ""));
    const registryType = normalizeRegistryType(declaredRegistryType);
    const targetType = singularType(registryType);

    if (targetType === "evidence") continue;

    for (const record of collectRecords(parsed, registryType)) {
      if (!record || typeof record !== "object" || !record.id) continue;
      targets.push(buildTarget(record, targetType, relativeFile, parsed.status || null));
    }
  }

  targets.sort((a, b) => `${a.target_type}|${a.target_id}`.localeCompare(`${b.target_type}|${b.target_id}`));

  const byTargetType = {};
  const byDomain = {};
  const byAuditMethod = {};
  const explicitParameterMetadata = {
    value_shape: 0,
    time_behavior: 0,
    audit_method: 0,
    all_three: 0,
  };

  for (const target of targets) {
    increment(byTargetType, target.target_type);
    increment(byDomain, target.domain);
    increment(byAuditMethod, target.audit_method);
    if (target.target_type === "parameter") {
      const hasValue = target.value_shape_source === "record";
      const hasTime = target.time_behavior_source === "record";
      const hasAudit = target.audit_method_source === "record";
      if (hasValue) explicitParameterMetadata.value_shape += 1;
      if (hasTime) explicitParameterMetadata.time_behavior += 1;
      if (hasAudit) explicitParameterMetadata.audit_method += 1;
      if (hasValue && hasTime && hasAudit) explicitParameterMetadata.all_three += 1;
    }
  }

  const parameterCount = byTargetType.parameter || 0;
  return {
    generated_at: new Date().toISOString(),
    source_root: "registry",
    counts: {
      targets: targets.length,
      by_target_type: byTargetType,
      by_domain: byDomain,
      by_audit_method: byAuditMethod,
    },
    coverage: {
      parameter_count: parameterCount,
      explicit_parameter_metadata: explicitParameterMetadata,
      explicit_parameter_metadata_pct: parameterCount === 0
        ? 0
        : Number((explicitParameterMetadata.all_three / parameterCount).toFixed(4)),
    },
    targets,
  };
}

function parseArgs(argv) {
  const out = {
    output: DEFAULT_OUTPUT_PATH,
    checkPilotMetadata: false,
  };
  for (let i = 0; i < argv.length; i += 1) {
    const arg = argv[i];
    if (arg === "--output") {
      out.output = path.resolve(argv[i + 1]);
      i += 1;
    } else if (arg === "--check-pilot-metadata") {
      out.checkPilotMetadata = true;
    }
  }
  return out;
}

function checkPilotMetadata(manifest) {
  const failures = manifest.targets.filter((target) => (
    target.target_type === "parameter"
    && PILOT_DOMAINS.has(target.domain)
    && (
      target.value_shape_source !== "record"
      || target.time_behavior_source !== "record"
      || target.audit_method_source !== "record"
    )
  ));

  if (failures.length) {
    console.error(`Pilot audit metadata check failed for ${failures.length} parameter(s):`);
    for (const target of failures.slice(0, 25)) {
      console.error(`- ${target.target_id} (${target.registry_file})`);
    }
    if (failures.length > 25) console.error(`...and ${failures.length - 25} more`);
    process.exit(1);
  }
}

const args = parseArgs(process.argv.slice(2));
const manifest = buildManifest();
checkPilotMetadata(args.checkPilotMetadata ? manifest : { targets: [] });
fs.writeFileSync(args.output, `${JSON.stringify(manifest, null, 2)}\n`);

console.log(`Wrote ${toPosix(path.relative(REPO_ROOT, args.output))}`);
console.log(`Targets: ${manifest.counts.targets}`);
console.log(`Parameters with explicit audit-shape metadata: ${manifest.coverage.explicit_parameter_metadata.all_three}/${manifest.coverage.parameter_count}`);
