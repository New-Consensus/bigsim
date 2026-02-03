// API client for EconSim Julia server (NEW circular flow economy model)

// Local dev: .env.local sets NEXT_PUBLIC_ECONSIM_API_URL=http://localhost:8181
// Production: nginx proxies /api/* to Julia, so leave unset (defaults to relative URL)
const API_BASE = process.env.NEXT_PUBLIC_ECONSIM_API_URL || '';

export interface EconSimConfig {
  n_households: number;
  n_firms: number;
  periods: number;
  seed?: number | null;
  // Tunable init params
  initial_wealth?: number;
  initial_firm_cash?: number;
  base_markup?: number;
  wealth_inequality?: number;
  output_buffer?: number;
  init_employment_rate?: number;
  init_inventory_months?: number;
  init_debt_multiplier?: number;
  init_loan_fraction?: number;
  init_loan_months?: number;
  init_retained_earnings?: number;
  init_borrower_cash?: number;
}

export interface StepMetrics {
  step: number;
  gdp: number;
  total_consumption: number;
  total_production: number;
  unemployment_rate: number;
  avg_wage: number;
  avg_price: number;
  inflation: number;
  avg_profit_margin: number;
  total_inventory: number;
  active_firm_count: number;
  bank_loans: number;
  bad_debt: number;
  // NEW: Diagnostic metrics
  avg_productivity: number;
  avg_capacity_utilization: number;
  inventory_months: number;
  total_dividends: number;
  avg_markup: number;
  total_firm_cash: number;
  total_household_wealth: number;
  consumption_rate: number;
  government_spending: number;
  government_revenue: number;
  government_debt: number;
  // Housing sector
  housing_rent?: number;
  housing_vacancy?: number;
  housing_rent_growth?: number;
  landlord_profit?: number;
}

export interface SimulationSummary {
  n_steps: number;
  avg_unemployment: number;
  avg_inflation: number;
  gdp_growth: number;
  max_unemployment: number;
  min_gdp: number;
  total_bad_debt: number;
}

export interface EconomyFinal {
  n_households: number;
  n_firms: number;
  n_employed: number;
  n_unemployed: number;
  unemployment_rate: number;
  avg_wage: number;
  min_wage: number;
  max_wage: number;
  avg_firm_size: number;
  total_wealth: number;
  total_firm_cash: number;
  bank_loans: number;
  unemployment_fund_balance: number;
}

export interface EconSimResult {
  config: EconSimConfig;
  initial_valid: boolean;
  history: StepMetrics[];
  summary: SimulationSummary;
  final: EconomyFinal;
}

export async function runEconSimulation(config: Partial<EconSimConfig> = {}): Promise<EconSimResult> {
  const response = await fetch(`${API_BASE}/api/simulate`, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({
      n_households: config.n_households ?? 1000,
      n_firms: config.n_firms ?? 100,
      periods: config.periods ?? 120,
      seed: config.seed ?? null,
    }),
  });

  if (!response.ok) {
    const error = await response.json();
    throw new Error(error.error || 'Simulation failed');
  }

  return response.json();
}

export async function checkEconSimHealth(): Promise<boolean> {
  try {
    const response = await fetch(`${API_BASE}/api/health`);
    return response.ok;
  } catch {
    return false;
  }
}
