// Type definitions for the Parameter Explorer data

export interface ParameterEntry {
  // Identity
  name: string;
  struct: string;
  structDescription: string;
  sourceFile: string;

  // Classification
  type: string;
  default: number | string;
  class: "initial_condition" | "fixed_exogenous" | "time_varying_exogenous" | "simulation_knob";
  units: string;

  // Derived
  domain: string;
  domainColor: string;
  tags: string[];

  // Documentation
  description: string;
  impact: string;

  // Class-specific
  value?: number | string;
  valueNote?: string;
  value1986?: number;
  value1986Note?: string;
  realIndex2025?: number;
  realIndex2025Note?: string;
  historicalRange?: [number, number];
  historicalRangeNote?: string;
  tolerance?: number;
  toleranceNote?: string;
  calibrationNote?: string;
  schedule?: Array<{ date: string; value: number }>;
  interpolation?: "step" | "linear";
  scheduleNote?: string;
  sensitivity?: string;

  // Evidence
  sources: string[];

  // Cross-references
  linkedRules: string[];
  linkedInvariants: string[];
  linkedFlows: string[];

  // Audit
  lastAudited: string | null;
  verdict: "correct" | "roughly_right" | "wrong" | null;
  verdictEmoji: string | null;
  auditNote: string | null;
}

export interface StructInfo {
  name: string;
  description: string;
  domain: string;
  domainColor: string;
  paramCount: number;
  auditedCount: number;
  sourceFile: string;
}

export interface ParameterData {
  generatedAt: string;
  totalParams: number;
  structs: StructInfo[];
  parameters: ParameterEntry[];
}

// Domain mapping from struct name
export const STRUCT_DOMAIN_MAP: Record<string, { domain: string; color: string }> = {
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

export const DOMAIN_COLORS: Record<string, string> = {
  Labor: "#3B82F6",
  Core: "#6B7280",
  Firms: "#10B981",
  Pricing: "#F97316",
  Finance: "#8B5CF6",
  Monetary: "#14B8A6",
  Housing: "#F59E0B",
  Fiscal: "#EF4444",
};

export const CLASS_LABELS: Record<string, string> = {
  initial_condition: "Initial Condition",
  fixed_exogenous: "Fixed Exogenous",
  time_varying_exogenous: "Time-Varying",
  simulation_knob: "Simulation Knob",
};

export const VERDICT_CONFIG: Record<string, { label: string; emoji: string; color: string }> = {
  correct: { label: "Correct", emoji: "🟢", color: "#10B981" },
  roughly_right: { label: "Roughly Right", emoji: "🟡", color: "#F59E0B" },
  wrong: { label: "Wrong", emoji: "🔴", color: "#EF4444" },
};
