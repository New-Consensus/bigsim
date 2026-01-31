// API client for Julia simulation server

const API_BASE = process.env.NEXT_PUBLIC_API_URL || 'http://localhost:8765';

export interface SimulationConfig {
  periods: number;
  use_policy: boolean;
  check_every: number;
  // Creative destruction (Phase 1 & 2)
  enable_firm_exit?: boolean;
  bankruptcy_threshold?: number;
  enable_firm_entry?: boolean;
  entry_rate?: number;
  min_unemployment?: number;
  // Productivity dynamics (Phase 3)
  enable_productivity?: boolean;
  productivity_growth?: number;
  shock_probability?: number;
  shock_magnitude_min?: number;
  shock_magnitude_max?: number;
  // AI Revolution (Phase 5)
  enable_ai?: boolean;
  ai_start_period?: number;
  ai_adoption_rate?: number;
  ai_productivity_boost?: number;
  ai_labor_reduction?: number;
}

export interface EconomySnapshot {
  t: number;
  period: number;
  gdp: number;
  gdp_growth: number;
  unemployment_rate: number;
  employment: number;
  labor_force: number;
  num_firms: number;
  govt_spending: number;
  govt_debt: number;
  interest_rate: number;
  income_tax: number;
  corporate_tax: number;
  vat: number;
  unemployment_benefit: number;
  // Creative destruction fields (Phase 1 & 2)
  active_firms?: number;
  total_exits?: number;
  total_entries?: number;
  // Productivity dynamics fields (Phase 3)
  avg_productivity?: number;
  productivity_growth_pct?: number;
  total_shocks?: number;
  productivity_dispersion?: number;
  // AI Revolution fields (Phase 5)
  ai_firms_count?: number;
  non_ai_firms_count?: number;
  ai_adoption_pct?: number;
  total_ai_adoptions?: number;
  ai_employment?: number;
  non_ai_employment?: number;
  avg_ai_productivity?: number;
  avg_non_ai_productivity?: number;
  ai_workers_displaced?: number;
  ai_productivity_gap?: number;
}

export interface Intervention {
  period: number;
  issues: string[];
  changes: Record<string, number>;
  snapshot_before: EconomySnapshot;
}

export interface SimulationResult {
  history: EconomySnapshot[];
  interventions: Intervention[];
  final: EconomySnapshot;
  config: SimulationConfig;
}

export interface BatchConfig extends SimulationConfig {
  runs: number;
}

export interface BatchStats {
  unemployment: { mean: number; std: number; min: number; max: number };
  gdp: { mean: number; std: number; min: number; max: number };
  interventions: { mean: number; total: number };
  // Creative destruction stats
  firm_exits?: { mean: number; total: number; min: number; max: number };
  firm_entries?: { mean: number; total: number; min: number; max: number };
  // Productivity stats
  productivity?: {
    growth_pct_mean: number;
    growth_pct_std: number;
    growth_pct_min: number;
    growth_pct_max: number;
    total_shocks_mean: number;
    total_shocks_total: number;
  };
  // AI Revolution stats
  ai?: {
    adoption_pct_mean: number;
    adoption_pct_std: number;
    adoption_pct_min: number;
    adoption_pct_max: number;
    workers_displaced_mean: number;
    workers_displaced_total: number;
  };
}

export interface BatchResult {
  runs: Array<{
    run: number;
    history: EconomySnapshot[];
    interventions: Intervention[];
    final: EconomySnapshot;
  }>;
  stats: BatchStats;
  config: BatchConfig;
}

export async function runSimulation(config: Partial<SimulationConfig> = {}): Promise<SimulationResult> {
  const response = await fetch(`${API_BASE}/simulate`, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({
      periods: config.periods ?? 100,
      use_policy: config.use_policy ?? false,
      check_every: config.check_every ?? 4,
      // Creative destruction
      enable_firm_exit: config.enable_firm_exit ?? false,
      bankruptcy_threshold: config.bankruptcy_threshold ?? 4,
      enable_firm_entry: config.enable_firm_entry ?? false,
      entry_rate: config.entry_rate ?? 0.02,
      min_unemployment: config.min_unemployment ?? 0.02,
      // Productivity dynamics
      enable_productivity: config.enable_productivity ?? false,
      productivity_growth: config.productivity_growth ?? 0.02,
      shock_probability: config.shock_probability ?? 0.02,
      shock_magnitude_min: config.shock_magnitude_min ?? 0.90,
      shock_magnitude_max: config.shock_magnitude_max ?? 1.15,
      // AI Revolution
      enable_ai: config.enable_ai ?? false,
      ai_start_period: config.ai_start_period ?? 40,
      ai_adoption_rate: config.ai_adoption_rate ?? 0.05,
      ai_productivity_boost: config.ai_productivity_boost ?? 4.0,
      ai_labor_reduction: config.ai_labor_reduction ?? 0.75,
    }),
  });

  if (!response.ok) {
    const error = await response.json();
    throw new Error(error.error || 'Simulation failed');
  }

  return response.json();
}

export async function runBatch(config: Partial<BatchConfig> = {}): Promise<BatchResult> {
  const response = await fetch(`${API_BASE}/batch`, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({
      runs: config.runs ?? 10,
      periods: config.periods ?? 100,
      use_policy: config.use_policy ?? false,
      check_every: config.check_every ?? 4,
      // Creative destruction
      enable_firm_exit: config.enable_firm_exit ?? false,
      bankruptcy_threshold: config.bankruptcy_threshold ?? 4,
      enable_firm_entry: config.enable_firm_entry ?? false,
      entry_rate: config.entry_rate ?? 0.02,
      min_unemployment: config.min_unemployment ?? 0.02,
      // Productivity dynamics
      enable_productivity: config.enable_productivity ?? false,
      productivity_growth: config.productivity_growth ?? 0.02,
      shock_probability: config.shock_probability ?? 0.02,
      shock_magnitude_min: config.shock_magnitude_min ?? 0.90,
      shock_magnitude_max: config.shock_magnitude_max ?? 1.15,
      // AI Revolution
      enable_ai: config.enable_ai ?? false,
      ai_start_period: config.ai_start_period ?? 40,
      ai_adoption_rate: config.ai_adoption_rate ?? 0.05,
      ai_productivity_boost: config.ai_productivity_boost ?? 4.0,
      ai_labor_reduction: config.ai_labor_reduction ?? 0.75,
    }),
  });

  if (!response.ok) {
    const error = await response.json();
    throw new Error(error.error || 'Batch simulation failed');
  }

  return response.json();
}

export async function checkHealth(): Promise<boolean> {
  try {
    const response = await fetch(`${API_BASE}/health`);
    return response.ok;
  } catch {
    return false;
  }
}
