/**
 * Build script: Parse all YAML param metadata files into a single JSON blob.
 * Run with: npx tsx scripts/build-param-json.ts
 */
import * as fs from "fs";
import * as path from "path";
import * as yaml from "js-yaml";

// Struct-to-domain mapping (from spec)
const STRUCT_DOMAIN_MAP: Record<string, { domain: string; color: string }> = {
  WageParams: { domain: "Labor", color: "#3B82F6" },
  JobSearchParams: { domain: "Labor", color: "#3B82F6" },
  LaborForceParams: { domain: "Labor", color: "#3B82F6" },
  EconomyParams: { domain: "Core", color: "#6B7280" },
  SectorParams: { domain: "Core", color: "#6B7280" },
  FirmDynamicsParams: { domain: "Firms", color: "#10B981" },
  FirmDebtParams: { domain: "Firms", color: "#10B981" },
  InvestmentParams: { domain: "Firms", color: "#10B981" },
  InventoryParams: { domain: "Firms", color: "#10B981" },
  ProductivityParams: { domain: "Firms", color: "#10B981" },
  PricingParams: { domain: "Pricing", color: "#F97316" },
  MarketParams: { domain: "Pricing", color: "#F97316" },
  CreditParams: { domain: "Finance", color: "#8B5CF6" },
  BankingParams: { domain: "Finance", color: "#8B5CF6" },
  StockMarketParams: { domain: "Finance", color: "#8B5CF6" },
  FedParams: { domain: "Monetary", color: "#14B8A6" },
  QEParams: { domain: "Monetary", color: "#14B8A6" },
  HousingParams: { domain: "Housing", color: "#F59E0B" },
  HousingMarketParams: { domain: "Housing", color: "#F59E0B" },
  ForeclosureParams: { domain: "Housing", color: "#F59E0B" },
  TransferParams: { domain: "Fiscal", color: "#EF4444" },
  NonprofitParams: { domain: "Fiscal", color: "#EF4444" },
  FiscalLaborStabilizerParams: { domain: "Fiscal", color: "#EF4444" },
  StimulusParams: { domain: "Fiscal", color: "#EF4444" },
  BailoutParams: { domain: "Fiscal", color: "#EF4444" },
};

// Convert snake_case filename to PascalCase struct name
function fileNameToStructName(fileName: string): string {
  return fileName
    .replace(".yaml", "")
    .split("_")
    .map((w) => w.charAt(0).toUpperCase() + w.slice(1))
    .join("");
}

// Normalize verdict emoji to a stable key
function normalizeVerdict(verdict: string | null): string | null {
  if (!verdict) return null;
  if (verdict.includes("🟢") || verdict.toLowerCase() === "correct") return "correct";
  if (verdict.includes("🟡") || verdict.toLowerCase().includes("roughly")) return "roughly_right";
  if (verdict.includes("🔴") || verdict.toLowerCase() === "wrong") return "wrong";
  return null;
}

function verdictEmoji(verdict: string | null): string | null {
  if (verdict === "correct") return "🟢";
  if (verdict === "roughly_right") return "🟡";
  if (verdict === "wrong") return "🔴";
  return null;
}

// Derive tags from domain, class, and struct name
function deriveTags(domain: string, paramClass: string, structName: string): string[] {
  const tags: string[] = [domain.toLowerCase()];
  tags.push(paramClass.replace(/_/g, "-"));
  // Add struct-specific tags
  const structLower = structName
    .replace("Params", "")
    .replace(/([A-Z])/g, " $1")
    .trim()
    .toLowerCase();
  structLower.split(" ").forEach((w) => {
    if (w && !tags.includes(w)) tags.push(w);
  });
  return tags;
}

// Parse schedule from YAML format (object with date keys) to array
function parseSchedule(
  schedule: Record<string, number> | undefined
): Array<{ date: string; value: number }> | undefined {
  if (!schedule || typeof schedule !== "object") return undefined;
  return Object.entries(schedule)
    .map(([date, value]) => ({ date: String(date), value: Number(value) }))
    .sort((a, b) => a.date.localeCompare(b.date));
}

function str(v: unknown): string {
  if (v === null || v === undefined) return "";
  return String(v).trim();
}

// ---------- Main ----------

const yamlDir = path.resolve(__dirname, "../../config/param_metadata");
const outDir = path.resolve(__dirname, "../public/data");
const outFile = path.join(outDir, "parameters.json");

if (!fs.existsSync(yamlDir)) {
  console.error(`YAML directory not found: ${yamlDir}`);
  process.exit(1);
}

fs.mkdirSync(outDir, { recursive: true });

const yamlFiles = fs
  .readdirSync(yamlDir)
  .filter((f) => f.endsWith(".yaml"))
  .sort();

console.log(`Found ${yamlFiles.length} YAML files in ${yamlDir}`);

interface StructEntry {
  name: string;
  description: string;
  domain: string;
  domainColor: string;
  paramCount: number;
  auditedCount: number;
  sourceFile: string;
}

// eslint-disable-next-line @typescript-eslint/no-explicit-any
const allParams: any[] = [];
const structs: StructEntry[] = [];

for (const file of yamlFiles) {
  const filePath = path.join(yamlDir, file);
  const raw = fs.readFileSync(filePath, "utf-8");
  // eslint-disable-next-line @typescript-eslint/no-explicit-any
  const doc = yaml.load(raw) as any;

  if (!doc || !doc.struct || !doc.parameters) {
    console.warn(`Skipping ${file}: missing struct or parameters`);
    continue;
  }

  const structName = doc.struct as string;
  const structDesc = str(doc.description);
  const sourceFile = str(doc.source_file);
  const mapping = STRUCT_DOMAIN_MAP[structName] || { domain: "Other", color: "#9CA3AF" };

  const paramEntries = doc.parameters as Record<string, Record<string, unknown>>;
  const paramNames = Object.keys(paramEntries);
  let auditedCount = 0;

  for (const paramName of paramNames) {
    const p = paramEntries[paramName];
    const verdict = normalizeVerdict(p.verdict as string | null);
    if (verdict) auditedCount++;

    const paramClass = str(p.class) as
      | "initial_condition"
      | "fixed_exogenous"
      | "time_varying_exogenous"
      | "simulation_knob";

    allParams.push({
      name: paramName,
      struct: structName,
      structDescription: structDesc,
      sourceFile,
      type: str(p.type),
      default: p.default ?? "",
      class: paramClass,
      units: str(p.units),
      domain: mapping.domain,
      domainColor: mapping.color,
      tags: deriveTags(mapping.domain, paramClass, structName),
      description: str(p.description),
      impact: str(p.impact),
      // Class-specific fields
      ...(p.value !== undefined ? { value: p.value } : {}),
      ...(p.value_note ? { valueNote: str(p.value_note) } : {}),
      ...(p.value_1986 !== undefined ? { value1986: p.value_1986 } : {}),
      ...(p.value_1986_note ? { value1986Note: str(p.value_1986_note) } : {}),
      ...(p.real_index_2025 !== undefined ? { realIndex2025: p.real_index_2025 } : {}),
      ...(p.real_index_2025_note ? { realIndex2025Note: str(p.real_index_2025_note) } : {}),
      ...(p.historical_range ? { historicalRange: p.historical_range } : {}),
      ...(p.historical_range_note ? { historicalRangeNote: str(p.historical_range_note) } : {}),
      ...(p.tolerance !== undefined ? { tolerance: p.tolerance } : {}),
      ...(p.tolerance_note ? { toleranceNote: str(p.tolerance_note) } : {}),
      ...(p.calibration_note ? { calibrationNote: str(p.calibration_note) } : {}),
      ...(p.schedule ? { schedule: parseSchedule(p.schedule as Record<string, number>) } : {}),
      ...(p.interpolation ? { interpolation: p.interpolation } : {}),
      ...(p.schedule_note ? { scheduleNote: str(p.schedule_note) } : {}),
      ...(p.sensitivity ? { sensitivity: str(p.sensitivity) } : {}),
      sources: Array.isArray(p.sources) ? p.sources.map(String) : [],
      linkedRules: Array.isArray(p.linked_rules) ? p.linked_rules.map(String) : [],
      linkedInvariants: Array.isArray(p.linked_invariants) ? p.linked_invariants.map(String) : [],
      linkedFlows: Array.isArray(p.linked_flows) ? p.linked_flows.map(String) : [],
      lastAudited: p.last_audited ? String(p.last_audited) : null,
      verdict,
      verdictEmoji: verdictEmoji(verdict),
      auditNote: p.audit_note ? str(p.audit_note) : null,
    });
  }

  structs.push({
    name: structName,
    description: structDesc,
    domain: mapping.domain,
    domainColor: mapping.color,
    paramCount: paramNames.length,
    auditedCount,
    sourceFile,
  });
}

// Sort params alphabetically
allParams.sort((a, b) => a.name.localeCompare(b.name));

const output = {
  generatedAt: new Date().toISOString(),
  totalParams: allParams.length,
  structs: structs.sort((a, b) => a.name.localeCompare(b.name)),
  parameters: allParams,
};

fs.writeFileSync(outFile, JSON.stringify(output, null, 2));
console.log(`Wrote ${allParams.length} parameters from ${structs.length} structs to ${outFile}`);

// Summary
const domains = new Map<string, number>();
const classes = new Map<string, number>();
let audited = 0;
let withSources = 0;
for (const p of allParams) {
  domains.set(p.domain, (domains.get(p.domain) || 0) + 1);
  classes.set(p.class, (classes.get(p.class) || 0) + 1);
  if (p.verdict) audited++;
  if (p.sources.length > 0) withSources++;
}
console.log("\nBy domain:");
for (const [d, c] of [...domains.entries()].sort()) console.log(`  ${d}: ${c}`);
console.log("\nBy class:");
for (const [d, c] of [...classes.entries()].sort()) console.log(`  ${d}: ${c}`);
console.log(`\nAudited: ${audited}/${allParams.length} (${((audited / allParams.length) * 100).toFixed(0)}%)`);
console.log(`With sources: ${withSources}/${allParams.length} (${((withSources / allParams.length) * 100).toFixed(0)}%)`);
