// API client for EconSim Julia server (NEW circular flow economy model)

// Local dev: .env.local sets NEXT_PUBLIC_ECONSIM_API_URL=http://localhost:8181
// Production: nginx proxies /api/* to Julia, so leave unset (defaults to relative URL)
const API_BASE = process.env.NEXT_PUBLIC_ECONSIM_API_URL || '';

// Parameter struct interfaces (match Julia @kwdef structs)
// All fields are optional — server uses defaults for unspecified values.

export interface WageParamsConfig {
  base_wage?: number;
  min_wage?: number;
  wage_adjustment_speed?: number;
  max_wage_increase?: number;
  max_wage_decrease?: number;
  downward_stickiness?: number;
  reservation_premium?: number;
  reservation_decay_rate?: number;
}

export interface InventoryParamsConfig {
  target_months?: number;
  min_months?: number;
  max_months?: number;
  depreciation_rate?: number;
  production_adjustment_speed?: number;
}

export interface MarketParamsConfig {
  price_sensitivity?: number;
  rationing_threshold?: number;
}

export interface CreditParamsConfig {
  max_single_loan?: number;
  max_loan_to_value?: number;
  spread?: number;
  deposit_spread?: number;
  reserve_ratio?: number;
  capital_requirement?: number;
  initial_bank_capital?: number;
}

export interface InvestmentParamsConfig {
  profit_threshold?: number;
  capacity_gap_threshold?: number;
  investment_rate?: number;
  depreciation_rate?: number;
  capital_productivity?: number;
  max_leverage?: number;
  internal_finance_rate?: number;
  investment_loan_rate?: number;
  dividend_rate?: number;
}

export interface ProductivityParamsConfig {
  base_growth_rate?: number;
  investment_boost?: number;
  max_productivity?: number;
}

export interface PricingParamsConfig {
  min_markup?: number;
  max_markup?: number;
  target_markup?: number;
  markup_adjustment_speed?: number;
  markup_reversion_speed?: number;
  high_inventory_threshold?: number;
  low_inventory_threshold?: number;
  competition_markup_floor?: number;
  markup_target_competition_sensitivity?: number;
}

export interface FirmDynamicsParamsConfig {
  entry_profit_threshold?: number;
  exit_loss_months?: number;
  min_entry_credit?: number;
  startup_capital?: number;
  startup_cash?: number;
  min_unemployment_for_entry?: number;
  max_firms?: number;
  entry_rate?: number;
  min_firm_employees?: number;
}

export interface JobSearchParamsConfig {
  employed_search_prob?: number;
  unemployed_search_prob?: number;
  search_sample_size?: number;
  quit_threshold?: number;
  min_tenure_to_quit?: number;
  wage_posting_adjustment?: number;
  target_turnover?: number;
  turnover_ema_alpha?: number;
  raise_existing_wages?: boolean;
  existing_wage_catch_up?: number;
}

export interface FiscalPolicyParamsConfig {
  cola_target_annual?: number;
  cola_severe_slack_threshold?: number;
  cola_severe_slack_multiplier?: number;
  cola_moderate_slack_threshold?: number;
  cola_tight_labor_threshold?: number;
  cola_tight_labor_multiplier?: number;
  govt_wage_multiplier?: number;
  spending_multiplier_cap?: number;
  boom_surplus_multiplier?: number;
  spending_multiplier_floor?: number;
  max_spending_gdp_fraction?: number;
  potential_gdp_up_speed?: number;
  potential_gdp_down_speed?: number;
  mild_consolidation_threshold?: number;
  mild_consolidation_rate?: number;
  mild_consolidation_cap?: number;
  moderate_consolidation_threshold?: number;
  moderate_consolidation_rate?: number;
  moderate_consolidation_cap?: number;
  severe_debt_threshold?: number;
  crisis_debt_threshold?: number;
  debt_hard_cap?: number;
  debt_restructuring_target?: number;
  max_govt_employment_fraction?: number;
  govt_hiring_threshold?: number;
  govt_hiring_target_unemp?: number;
  govt_hiring_rate?: number;
  govt_max_hires_per_period?: number;
  govt_release_threshold?: number;
  govt_release_rate?: number;
  govt_aggressive_release_threshold?: number;
  govt_aggressive_release_rate?: number;
  bank_emergency_min_capital?: number;
  bank_min_capital_ratio?: number;
  bank_min_target_capital?: number;
  bank_min_lending_capacity?: number;
  bank_max_injection_per_period?: number;
  bank_reserve_injection_ratio?: number;
  bank_bad_debt_writeoff_rate?: number;
  bank_reserve_floor_ratio?: number;
}

export interface ProductionParamsConfig {
  inventory_replenishment_speed?: number;
  production_buffer?: number;
  min_production_rate?: number;
  price_adjustment_speed?: number;
  depreciation_cost_wage_multiplier?: number;
  depreciation_cost_floor?: number;
}

export interface LaborMarketParamsConfig {
  sales_history_length?: number;
  ema_alpha?: number;
  ema_alpha_rising?: number;
  max_workforce_change_rate?: number;
  max_layoff_rate?: number;
  natural_separation_rate?: number;
  match_probability?: number;
  min_months_to_hire?: number;
  max_vacancy_fill_rate?: number;
  min_hires_per_firm?: number;
  min_hires_economy?: number;
  cap_rate_high_unemp?: number;
  cap_rate_moderate_unemp?: number;
  cap_rate_normal?: number;
  cap_rate_tight?: number;
  cap_rate_very_tight?: number;
  cap_rate_frictional?: number;
  high_unemp_threshold?: number;
  moderate_unemp_threshold?: number;
  tight_threshold?: number;
  very_tight_threshold?: number;
  frictional_threshold?: number;
  capacity_util_threshold?: number;
  supply_constrained_demand_boost?: number;
}

export interface HousingParamsConfig {
  rent_to_income_target?: number;
  vacancy_target?: number;
  construction_rate?: number;
  operating_cost_rate?: number;
  landlord_share?: number;
  max_rent_increase?: number;
  max_rent_decrease?: number;
}

export interface SectorParamsConfig {
  enabled?: boolean;
  cross_sector_search_prob?: number;
  retraining_months?: number;
  retraining_success_prob?: number;
  entry_sector_profit_weight?: number;
}

export interface AIAdoptionParamsConfig {
  enabled?: boolean;
  start_period?: number;
  base_cost_per_worker?: number;
  profitability_threshold?: number;
  competitor_pressure_weight?: number;
  adoption_decision_prob?: number;
  learning_curve_months?: number;
  ai_productivity_multiplier?: number;
  displacement_speed?: number;
  ai_maintenance_cost_rate?: number;
}

export interface PublicOwnershipParamsConfig {
  enabled?: boolean;
  nationalization_adoption_threshold?: number;
  nationalization_profit_threshold?: number;
  public_markup?: number;
  public_wage_floor?: number;
  min_hours?: number;
  hours_reduction_speed?: number;
  nationalization_rate?: number;
}

export interface UBIParamsConfig {
  enabled?: boolean;
  start_period?: number;
  amount_per_household?: number;
  funding_source?: 'deficit' | 'corporate_tax';
  corporate_tax_increase?: number;
}

export interface EconSimConfig {
  n_households: number;
  n_firms: number;
  periods: number;
  seed?: number | null;
  // Init params (flat, backward compatible)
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
  // Simulation parameter structs (nested objects)
  wage_params?: WageParamsConfig;
  inventory_params?: InventoryParamsConfig;
  market_params?: MarketParamsConfig;
  credit_params?: CreditParamsConfig;
  investment_params?: InvestmentParamsConfig;
  firm_dynamics_params?: FirmDynamicsParamsConfig;
  productivity_params?: ProductivityParamsConfig;
  pricing_params?: PricingParamsConfig;
  job_search_params?: JobSearchParamsConfig;
  fiscal_params?: FiscalPolicyParamsConfig;
  production_params?: ProductionParamsConfig;
  labor_market_params?: LaborMarketParamsConfig;
  housing_params?: HousingParamsConfig;
  sector_params?: SectorParamsConfig;
  ai_params?: AIAdoptionParamsConfig;
  po_params?: PublicOwnershipParamsConfig;
  ubi_params?: UBIParamsConfig;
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
  // Sector metrics (Phase B1)
  sector_names?: string[];
  sector_unemployment?: number[];
  sector_avg_wage?: number[];
  sector_avg_productivity?: number[];
  sector_firm_count?: number[];
  sector_employment?: number[];
  // AI adoption (Phase B2)
  avg_ai_adoption?: number;
  sector_ai_adoption?: number[];
  total_ai_capital?: number;
  ai_displaced_workers?: number;
  // Public ownership (Phase B3)
  public_firm_count?: number;
  public_firm_employment?: number;
  avg_hours_per_worker?: number;
  public_firm_hours?: number;
  leisure_index?: number;
  // Tax decomposition (Phase B4)
  income_tax_revenue?: number;
  corporate_tax_revenue?: number;
  total_tax_base?: number;
  labor_share_of_gdp?: number;
  ubi_monthly_cost?: number;
  ubi_funding_gap?: number;
  required_corp_tax_rate?: number;
  debt_to_gdp?: number;
  // Wage distribution (Phase B5)
  gini_coefficient?: number;
  wage_p90_p10?: number;
  median_income?: number;
  bottom_quintile_income?: number;
  top_quintile_income?: number;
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
  // Build request body — include all provided fields, let server use defaults for the rest
  const body: Record<string, unknown> = {
    n_households: config.n_households ?? 1000,
    n_firms: config.n_firms ?? 100,
    periods: config.periods ?? 120,
    seed: config.seed ?? null,
  };

  // Flat init params (backward compatible)
  const initKeys = [
    'initial_wealth', 'initial_firm_cash', 'base_markup', 'wealth_inequality',
    'output_buffer', 'init_employment_rate', 'init_inventory_months',
    'init_debt_multiplier', 'init_loan_fraction', 'init_loan_months',
    'init_retained_earnings', 'init_borrower_cash',
  ] as const;
  for (const key of initKeys) {
    if (config[key] !== undefined) body[key] = config[key];
  }

  // Nested parameter structs
  const structKeys = [
    'wage_params', 'inventory_params', 'market_params', 'credit_params',
    'investment_params', 'firm_dynamics_params', 'productivity_params',
    'pricing_params', 'job_search_params', 'fiscal_params',
    'production_params', 'labor_market_params', 'housing_params',
    'sector_params', 'ai_params', 'po_params', 'ubi_params',
  ] as const;
  for (const key of structKeys) {
    if (config[key] !== undefined) body[key] = config[key];
  }

  const response = await fetch(`${API_BASE}/api/simulate`, {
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

export async function checkEconSimHealth(): Promise<boolean> {
  try {
    const response = await fetch(`${API_BASE}/api/health`);
    return response.ok;
  } catch {
    return false;
  }
}
