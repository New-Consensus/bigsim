// API client for EconSim Julia server (NEW circular flow economy model)

// Local dev: .env.local can set NEXT_PUBLIC_ECONSIM_API_URL=http://localhost:8181
// Production: nginx can proxy /api/* to Julia, so base may remain empty.
const CONFIGURED_API_BASE = process.env.NEXT_PUBLIC_ECONSIM_API_URL?.trim();
const LOCAL_API_FALLBACK = 'http://localhost:8181';

function getApiBase(): string {
  if (CONFIGURED_API_BASE && CONFIGURED_API_BASE.length > 0) {
    return CONFIGURED_API_BASE.replace(/\/+$/, '');
  }

  // Browser-side localhost fallback for local runs without .env.local
  if (typeof window !== 'undefined') {
    const host = window.location.hostname;
    if (host === 'localhost' || host === '127.0.0.1') {
      return LOCAL_API_FALLBACK;
    }
  }

  // Dev fallback for non-browser contexts (tests/build-time usage)
  if (process.env.NODE_ENV === 'development') {
    return LOCAL_API_FALLBACK;
  }

  return '';
}

function apiUrl(path: string): string {
  return `${getApiBase()}${path}`;
}

export interface EconSimConfig {
  n_households: number;
  n_firms: number;
  periods: number;
  seed?: number | null;
  preset?: string | null;
  warmup_months?: number;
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
  // Output & Activity
  gdp: number;
  total_consumption: number;
  total_production: number;
  // Labor Market
  unemployment_rate: number;
  unemployment_rate_u3: number;
  unemployment_rate_u6: number;
  labor_force_participation: number;
  n_caregivers: number;
  n_discouraged: number;
  avg_wage: number;
  // Prices
  avg_price: number;
  inflation: number;
  // Firm Health
  avg_profit_margin: number;
  total_inventory: number;
  active_firm_count: number;
  // Financial
  bank_loans: number;
  bad_debt: number;
  // Government
  government_spending: number;
  government_revenue: number;
  government_debt: number;
  govt_transfer_eitc: number;
  govt_transfer_snap: number;
  govt_transfer_medicaid: number;
  govt_transfers_total: number;
  // Diagnostic metrics
  avg_productivity: number;
  avg_capacity_utilization: number;
  inventory_months: number;
  total_dividends: number;
  avg_markup: number;
  total_firm_cash: number;
  total_household_wealth: number;
  consumption_rate: number;
  // Housing sector (basic)
  housing_rent: number;
  housing_vacancy: number;
  housing_rent_growth: number;
  landlord_profit: number;
  // Sector breakdown
  private_firm_count: number;
  nonprofit_firm_count: number;
  government_firm_count: number;
  religious_firm_count: number;
  private_employment: number;
  nonprofit_employment: number;
  government_employment: number;
  religious_employment: number;
  contractor_firm_count: number;
  self_employed_count: number;
  contractor_employment: number;
  self_employed_employment: number;
  // Government spending flow
  govt_flow_direct_payroll: number;
  govt_flow_grants: number;
  govt_flow_contracts: number;
  govt_flow_transfers: number;
  // Stock Market (Phase 6)
  stock_index: number;
  stock_pe_ratio: number;
  stock_annual_return: number;
  stock_monthly_return: number;
  stock_is_bubble: boolean;
  stock_is_crashing: boolean;
  stock_wealth_effect: number;
  total_investment_wealth: number;
  // Housing Market (Phase 7)
  home_price_index: number;
  home_price_to_income: number;
  home_annual_return: number;
  home_monthly_return: number;
  home_is_bubble: boolean;
  home_is_crashing: boolean;
  home_wealth_effect: number;
  homeownership_rate: number;
  avg_ltv: number;
  total_home_equity: number;
  total_mortgage_debt: number;
  foreclosures_this_month: number;
  total_foreclosures: number;
  // Firm Debt & Insolvency (Phase 8)
  total_firm_debt: number;
  avg_debt_to_revenue: number;
  firms_in_distress: number;
  insolvencies_this_month: number;
  total_insolvencies: number;
  debt_defaults_this_month: number;
  // Investment Tracking (Phase 9)
  total_shares_held: number;
  total_cost_basis: number;
  total_unrealized_gain: number;
  n_shareholders: number;
  avg_gain_q5: number;
  avg_gain_q1: number;
  pct_underwater: number;
  // Banking Sector (Phase 10)
  banking_total_assets: number;
  banking_total_equity: number;
  banking_avg_capital_ratio: number;
  banking_credit_multiplier: number;
  banking_insolvent_count: number;
  banking_stressed_count: number;
  banking_bad_debt_month: number;
  banking_cumulative_bad_debt: number;
  // Federal Reserve (Phase 11)
  fed_funds_rate: number;
  fed_target_rate: number;
  fed_balance_sheet: number;
  fed_is_crisis_mode: boolean;
  fed_is_qe_active: boolean;
  fed_qe_purchases: number;
  fed_cumulative_qe: number;
  fed_bank_bailout_cost: number;
  fed_homeowner_bailout_cost: number;
  fed_banks_bailed_out: number;
  fed_homeowners_helped: number;
  fed_reo_units: number;
  mortgage_rate: number;
  corporate_rate: number;
  // Fiscal Stimulus (Phase 12)
  stimulus_is_active: boolean;
  stimulus_months_active: number;
  ui_payments_this_month: number;
  enhanced_ui_payments: number;
  stimulus_tax_cuts: number;
  stimulus_spending: number;
  stimulus_transfers: number;
  stimulus_checks_paid: number;
  ppp_disbursed: number;
  ppp_forgiven: number;
  total_ui_paid: number;
  total_stimulus_cost: number;
  n_receiving_ui: number;
  n_receiving_enhanced_ui: number;
  n_ppp_firms: number;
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
  config: EconSimConfig & { preset?: string; warmup_months?: number };
  initial_valid: boolean;
  history: StepMetrics[];
  summary: SimulationSummary;
  final: EconomyFinal;
}

export interface PresetInfo {
  name: string;
  display_name: string;
  description: string;
}

export async function runEconSimulation(config: Partial<EconSimConfig> = {}): Promise<EconSimResult> {
  const body: Record<string, unknown> = {
    n_households: config.n_households ?? 20000,
    n_firms: config.n_firms ?? 920,
    periods: config.periods ?? 480,
    seed: config.seed ?? null,
  };

  if (config.preset) {
    body.preset = config.preset;
  }
  if (config.warmup_months !== undefined) {
    body.warmup_months = config.warmup_months;
  }

  // Pass through any init params
  for (const key of [
    'initial_wealth', 'initial_firm_cash', 'base_markup', 'wealth_inequality',
    'output_buffer', 'init_employment_rate', 'init_inventory_months',
    'init_debt_multiplier', 'init_loan_fraction', 'init_loan_months',
    'init_retained_earnings', 'init_borrower_cash',
  ] as const) {
    if (config[key] !== undefined) {
      body[key] = config[key];
    }
  }

  const response = await fetch(apiUrl('/api/simulate'), {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify(body),
  });

  if (!response.ok) {
    const error = await response.json();
    throw new Error(error.error || 'Simulation failed');
  }

  return response.json();
}

export async function fetchPresets(): Promise<PresetInfo[]> {
  const response = await fetch(apiUrl('/api/presets'));
  if (!response.ok) {
    throw new Error('Failed to fetch presets');
  }
  return response.json();
}

export async function checkEconSimHealth(): Promise<boolean> {
  try {
    const response = await fetch(apiUrl('/api/health'));
    return response.ok;
  } catch {
    return false;
  }
}
