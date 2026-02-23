# Realism Registry Reference

> **Generated**: 2026-02-23 12:10:32
> **Source of truth**: `docs/registry/data/*.yaml`
> **Generator**: `scripts/registry/generate_registry_docs.jl`

This file is generated. Edit registry YAML files or generation logic, then regenerate.

## Registry Row Counts

| Registry | Data file | Rows |
|---|---|---|
| Parameter Registry | parameters.yaml | 316 |
| Rule Registry | rules.yaml | 49 |
| Entity Registry | entities.yaml | 12 |
| Flow Registry | flows.yaml | 37 |
| Invariant Registry | invariants.yaml | 21 |
| Evidence Registry | evidence.yaml | 26 |

## Parameter Registry

| ID | Runtime path | Type | Units | Scaling | Status | Owner | Rule links | Invariant links | Evidence links | Last reviewed |
|---|---|---|---|---|---|---|---|---|---|---|
| param.bailout.bailout_trigger_ratio | bailout.bailout_trigger_ratio | Float64 | ratio | dimensionless | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.bailout.forced_merger_enabled | bailout.forced_merger_enabled | Bool | index | dimensionless | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.bailout.hamp_target_dti | bailout.hamp_target_dti | Float64 | ratio | dimensionless | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.bailout.homeowner_bailout_enabled | bailout.homeowner_bailout_enabled | Bool | index | dimensionless | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.bailout.homeowner_bailout_income_cap | bailout.homeowner_bailout_income_cap | Float64 | ratio | dimensionless | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.bailout.merger_sweetener | bailout.merger_sweetener | Float64 | index | derived | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.bailout.principal_reduction_ltv | bailout.principal_reduction_ltv | Float64 | ratio | dimensionless | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.bailout.tier1_coverage | bailout.tier1_coverage | Float64 | ratio | dimensionless | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.bailout.tier1_threshold | bailout.tier1_threshold | Float64 | ratio | dimensionless | active | core-model | 1 | 1 | 1 | 2026-02-20 |
| param.bailout.tier2_coverage | bailout.tier2_coverage | Float64 | ratio | dimensionless | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.bailout.tier2_threshold | bailout.tier2_threshold | Float64 | ratio | dimensionless | active | core-model | 1 | 1 | 1 | 2026-02-20 |
| param.bailout.tier3_coverage | bailout.tier3_coverage | Float64 | ratio | dimensionless | active | core-model | 1 | 1 | 1 | 2026-02-20 |
| param.banking.bank_dividend_payout_rate | banking.bank_dividend_payout_rate | Float64 | ratio | dimensionless | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.banking.bank_operating_cost_rate | banking.bank_operating_cost_rate | Float64 | ratio | dimensionless | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.banking.credit_procyclicality | banking.credit_procyclicality | Float64 | index | derived | active | core-model | 1 | 1 | 1 | 2026-02-20 |
| param.banking.credit_reduction_rate | banking.credit_reduction_rate | Float64 | ratio | dimensionless | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.banking.firm_default_recovery_rate | banking.firm_default_recovery_rate | Float64 | ratio | dimensionless | active | core-model | 1 | 1 | 1 | 2026-02-20 |
| param.banking.foreclosure_recovery_rate | banking.foreclosure_recovery_rate | Float64 | ratio | dimensionless | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.banking.max_debt_to_revenue_adjustment | banking.max_debt_to_revenue_adjustment | Float64 | usd_month | wage_scaled | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.banking.max_ltv_base | banking.max_ltv_base | Float64 | ratio | dimensionless | active | core-model | 1 | 1 | 1 | 2026-02-20 |
| param.banking.max_ltv_boom_adjustment | banking.max_ltv_boom_adjustment | Float64 | ratio | dimensionless | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.banking.min_capital_ratio | banking.min_capital_ratio | Float64 | ratio | dimensionless | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.banking.net_interest_margin | banking.net_interest_margin | Float64 | index | derived | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.banking.stress_capital_ratio | banking.stress_capital_ratio | Float64 | ratio | dimensionless | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.banking.target_capital_ratio | banking.target_capital_ratio | Float64 | ratio | dimensionless | active | core-model | 2 | 2 | 1 | 2026-02-20 |
| param.credit.capital_requirement | credit.capital_requirement | Float64 | ratio | dimensionless | active | core-model | 1 | 1 | 1 | 2026-02-20 |
| param.credit.deposit_spread | credit.deposit_spread | Float64 | ratio | dimensionless | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.credit.initial_bank_capital | credit.initial_bank_capital | Float64 | ratio | dimensionless | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.credit.max_loan_to_value | credit.max_loan_to_value | Float64 | usd_month | wage_scaled | active | core-model | 1 | 1 | 1 | 2026-02-20 |
| param.credit.max_single_loan | credit.max_single_loan | Float64 | usd_month | wage_scaled | active | core-model | 1 | 1 | 1 | 2026-02-20 |
| param.credit.reserve_ratio | credit.reserve_ratio | Float64 | ratio | dimensionless | active | core-model | 1 | 1 | 1 | 2026-02-20 |
| param.credit.spread | credit.spread | Float64 | ratio | dimensionless | active | core-model | 1 | 1 | 1 | 2026-02-20 |
| param.economy.base_markup | economy.base_markup | Float64 | ratio | dimensionless | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.economy.base_productivity | economy.base_productivity | Float64 | index | derived | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.economy.base_wage | economy.base_wage | Float64 | usd_month | wage_scaled | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.economy.init_borrower_cash | economy.init_borrower_cash | Float64 | usd_month | wage_scaled | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.economy.init_debt_multiplier | economy.init_debt_multiplier | Float64 | ratio | dimensionless | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.economy.init_employment_rate | economy.init_employment_rate | Float64 | ratio | dimensionless | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.economy.init_inventory_months | economy.init_inventory_months | Float64 | months | derived | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.economy.init_loan_fraction | economy.init_loan_fraction | Float64 | ratio | dimensionless | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.economy.init_loan_months | economy.init_loan_months | Float64 | months | wage_scaled | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.economy.init_retained_earnings | economy.init_retained_earnings | Float64 | index | derived | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.economy.initial_firm_cash | economy.initial_firm_cash | Float64 | usd_month | wage_scaled | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.economy.initial_wealth | economy.initial_wealth | Float64 | usd_month | wage_scaled | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.economy.n_firms | economy.n_firms | Int | count | population_scaled | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.economy.n_households | economy.n_households | Int | count | population_scaled | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.economy.output_buffer | economy.output_buffer | Float64 | index | derived | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.economy.sector_params.contract_revenue_cap | economy.sector_params.contract_revenue_cap | Float64 | ratio | dimensionless | active | unassigned | 1 | 0 | 1 | 2026-02-20 |
| param.economy.sector_params.contract_smoothing_weight | economy.sector_params.contract_smoothing_weight | Float64 | usd_month | wage_scaled | active | unassigned | 1 | 0 | 1 | 2026-02-20 |
| param.economy.sector_params.contract_stimulus_cap | economy.sector_params.contract_stimulus_cap | Float64 | ratio | dimensionless | active | unassigned | 1 | 0 | 1 | 2026-02-20 |
| param.economy.sector_params.contract_stimulus_threshold | economy.sector_params.contract_stimulus_threshold | Float64 | ratio | dimensionless | active | unassigned | 1 | 0 | 1 | 2026-02-20 |
| param.economy.sector_params.contractor_employment_share | economy.sector_params.contractor_employment_share | Float64 | ratio | dimensionless | active | unassigned | 1 | 0 | 1 | 2026-02-20 |
| param.economy.sector_params.contractor_entry_rate | economy.sector_params.contractor_entry_rate | Float64 | ratio | dimensionless | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.economy.sector_params.contractor_exit_rate | economy.sector_params.contractor_exit_rate | Float64 | ratio | dimensionless | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.economy.sector_params.contractor_firing_speed | economy.sector_params.contractor_firing_speed | Float64 | usd_month | wage_scaled | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.economy.sector_params.contractor_hiring_speed | economy.sector_params.contractor_hiring_speed | Float64 | usd_month | wage_scaled | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.economy.sector_params.contractor_wage_mult | economy.sector_params.contractor_wage_mult | Float64 | usd_month | wage_scaled | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.economy.sector_params.enable_sectors | economy.sector_params.enable_sectors | Bool | index | dimensionless | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.economy.sector_params.government_employment_share | economy.sector_params.government_employment_share | Float64 | ratio | dimensionless | active | unassigned | 1 | 0 | 1 | 2026-02-20 |
| param.economy.sector_params.government_firing_speed | economy.sector_params.government_firing_speed | Float64 | index | derived | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.economy.sector_params.government_hiring_speed | economy.sector_params.government_hiring_speed | Float64 | index | derived | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.economy.sector_params.government_wage_mult | economy.sector_params.government_wage_mult | Float64 | usd_month | wage_scaled | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.economy.sector_params.govt_cash_cap_months | economy.sector_params.govt_cash_cap_months | Float64 | ratio | dimensionless | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.economy.sector_params.govt_contracts_share | economy.sector_params.govt_contracts_share | Float64 | ratio | dimensionless | active | unassigned | 1 | 0 | 1 | 2026-02-20 |
| param.economy.sector_params.govt_direct_payroll_share | economy.sector_params.govt_direct_payroll_share | Float64 | ratio | dimensionless | active | unassigned | 1 | 0 | 1 | 2026-02-20 |
| param.economy.sector_params.govt_excess_stabilization_hold_share | economy.sector_params.govt_excess_stabilization_hold_share | Float64 | ratio | dimensionless | active | unassigned | 1 | 0 | 1 | 2026-02-20 |
| param.economy.sector_params.govt_grants_share | economy.sector_params.govt_grants_share | Float64 | ratio | dimensionless | active | unassigned | 1 | 0 | 1 | 2026-02-20 |
| param.economy.sector_params.govt_reserve_target_months | economy.sector_params.govt_reserve_target_months | Float64 | months | wage_scaled | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.economy.sector_params.govt_transfers_share | economy.sector_params.govt_transfers_share | Float64 | ratio | dimensionless | active | unassigned | 1 | 0 | 1 | 2026-02-20 |
| param.economy.sector_params.nonprofit_employment_share | economy.sector_params.nonprofit_employment_share | Float64 | ratio | dimensionless | active | unassigned | 1 | 0 | 1 | 2026-02-20 |
| param.economy.sector_params.nonprofit_entry_rate | economy.sector_params.nonprofit_entry_rate | Float64 | ratio | dimensionless | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.economy.sector_params.nonprofit_exit_rate | economy.sector_params.nonprofit_exit_rate | Float64 | ratio | dimensionless | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.economy.sector_params.nonprofit_firing_speed | economy.sector_params.nonprofit_firing_speed | Float64 | index | derived | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.economy.sector_params.nonprofit_hiring_speed | economy.sector_params.nonprofit_hiring_speed | Float64 | index | derived | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.economy.sector_params.nonprofit_reserve_target_months | economy.sector_params.nonprofit_reserve_target_months | Float64 | months | wage_scaled | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.economy.sector_params.nonprofit_wage_mult | economy.sector_params.nonprofit_wage_mult | Float64 | usd_month | wage_scaled | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.economy.sector_params.private_employment_share | economy.sector_params.private_employment_share | Float64 | ratio | dimensionless | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.economy.sector_params.private_entry_rate | economy.sector_params.private_entry_rate | Float64 | ratio | dimensionless | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.economy.sector_params.private_exit_rate | economy.sector_params.private_exit_rate | Float64 | ratio | dimensionless | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.economy.sector_params.private_firing_speed | economy.sector_params.private_firing_speed | Float64 | index | derived | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.economy.sector_params.private_hiring_speed | economy.sector_params.private_hiring_speed | Float64 | index | derived | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.economy.sector_params.private_wage_mult | economy.sector_params.private_wage_mult | Float64 | usd_month | wage_scaled | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.economy.sector_params.religious_employment_share | economy.sector_params.religious_employment_share | Float64 | ratio | dimensionless | active | unassigned | 1 | 0 | 1 | 2026-02-20 |
| param.economy.sector_params.religious_firing_speed | economy.sector_params.religious_firing_speed | Float64 | index | derived | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.economy.sector_params.religious_hiring_speed | economy.sector_params.religious_hiring_speed | Float64 | index | derived | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.economy.sector_params.religious_reserve_target_months | economy.sector_params.religious_reserve_target_months | Float64 | months | wage_scaled | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.economy.sector_params.religious_wage_mult | economy.sector_params.religious_wage_mult | Float64 | usd_month | wage_scaled | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.economy.sector_params.self_employed_share | economy.sector_params.self_employed_share | Float64 | ratio | dimensionless | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.economy.sector_params.self_employed_wage_mult | economy.sector_params.self_employed_wage_mult | Float64 | usd_month | wage_scaled | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.economy.wealth_inequality | economy.wealth_inequality | Float64 | usd_month | wage_scaled | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.fed.corporate_spread_base | fed.corporate_spread_base | Float64 | ratio | dimensionless | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.fed.emergency_cut_increment | fed.emergency_cut_increment | Float64 | index | derived | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.fed.inflation_target | fed.inflation_target | Float64 | index | derived | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.fed.mortgage_spread | fed.mortgage_spread | Float64 | ratio | dimensionless | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.fed.neutral_unemployment | fed.neutral_unemployment | Float64 | index | derived | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.fed.normal_rate | fed.normal_rate | Float64 | ratio | dimensionless | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.fed.rate_ceiling | fed.rate_ceiling | Float64 | ratio | dimensionless | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.fed.rate_cut_housing_trigger | fed.rate_cut_housing_trigger | Float64 | ratio | dimensionless | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.fed.rate_cut_increment | fed.rate_cut_increment | Float64 | ratio | dimensionless | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.fed.rate_cut_stock_trigger | fed.rate_cut_stock_trigger | Float64 | ratio | dimensionless | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.fed.rate_cut_unemployment_trigger | fed.rate_cut_unemployment_trigger | Float64 | ratio | dimensionless | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.fed.rate_floor | fed.rate_floor | Float64 | ratio | dimensionless | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.fed.rate_hike_increment | fed.rate_hike_increment | Float64 | ratio | dimensionless | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.fed.taylor_inflation_weight | fed.taylor_inflation_weight | Float64 | index | derived | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.fed.taylor_unemployment_weight | fed.taylor_unemployment_weight | Float64 | index | derived | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.firm_debt.base_interest_rate | firm_debt.base_interest_rate | Float64 | ratio | dimensionless | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.firm_debt.distress_cash_retention | firm_debt.distress_cash_retention | Float64 | usd_month | wage_scaled | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.firm_debt.distress_cash_threshold | firm_debt.distress_cash_threshold | Float64 | ratio | dimensionless | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.firm_debt.insolvency_months | firm_debt.insolvency_months | Int | months | wage_scaled | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.firm_debt.max_debt_to_revenue | firm_debt.max_debt_to_revenue | Float64 | usd_month | wage_scaled | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.firm_debt.principal_repayment_rate | firm_debt.principal_repayment_rate | Float64 | ratio | dimensionless | active | core-model | 1 | 1 | 1 | 2026-02-20 |
| param.firm_dynamics.entry_profit_threshold | firm_dynamics.entry_profit_threshold | Float64 | ratio | dimensionless | active | core-model | 1 | 1 | 2 | 2026-02-20 |
| param.firm_dynamics.entry_rate | firm_dynamics.entry_rate | Float64 | ratio | dimensionless | active | core-model | 1 | 1 | 2 | 2026-02-20 |
| param.firm_dynamics.exit_loss_months | firm_dynamics.exit_loss_months | Int | months | derived | active | core-model | 1 | 1 | 2 | 2026-02-20 |
| param.firm_dynamics.insolvency_recovery_rate | firm_dynamics.insolvency_recovery_rate | Int | ratio | dimensionless | active | core-model | 1 | 1 | 2 | 2026-02-20 |
| param.firm_dynamics.insolvency_recovery_threshold | firm_dynamics.insolvency_recovery_threshold | Int | ratio | dimensionless | active | core-model | 1 | 1 | 2 | 2026-02-20 |
| param.firm_dynamics.max_firms | firm_dynamics.max_firms | Int | count | population_scaled | active | core-model | 1 | 1 | 2 | 2026-02-20 |
| param.firm_dynamics.min_entry_credit | firm_dynamics.min_entry_credit | Float64 | index | derived | active | core-model | 1 | 1 | 2 | 2026-02-20 |
| param.firm_dynamics.min_firm_employees | firm_dynamics.min_firm_employees | Int | index | derived | active | core-model | 1 | 1 | 2 | 2026-02-20 |
| param.firm_dynamics.min_unemployment_for_entry | firm_dynamics.min_unemployment_for_entry | Float64 | index | derived | active | core-model | 1 | 1 | 2 | 2026-02-20 |
| param.firm_dynamics.startup_capital | firm_dynamics.startup_capital | Float64 | ratio | dimensionless | active | core-model | 1 | 1 | 2 | 2026-02-20 |
| param.firm_dynamics.startup_cash | firm_dynamics.startup_cash | Float64 | usd_month | wage_scaled | active | core-model | 1 | 1 | 2 | 2026-02-20 |
| param.fiscal_labor_stabilizer.debt_brake_full | fiscal_labor_stabilizer.debt_brake_full | Float64 | ratio | dimensionless | active | core-model | 1 | 1 | 1 | 2026-02-22 |
| param.fiscal_labor_stabilizer.debt_brake_start | fiscal_labor_stabilizer.debt_brake_start | Float64 | ratio | dimensionless | active | core-model | 1 | 1 | 1 | 2026-02-22 |
| param.fiscal_labor_stabilizer.enabled | fiscal_labor_stabilizer.enabled | Bool | index | dimensionless | active | core-model | 1 | 1 | 1 | 2026-02-22 |
| param.fiscal_labor_stabilizer.max_transfer_uplift | fiscal_labor_stabilizer.max_transfer_uplift | Float64 | ratio | dimensionless | active | core-model | 1 | 1 | 1 | 2026-02-22 |
| param.fiscal_labor_stabilizer.smoothing_months | fiscal_labor_stabilizer.smoothing_months | Int | months | derived | active | core-model | 1 | 1 | 1 | 2026-02-22 |
| param.fiscal_labor_stabilizer.u3_response_gain | fiscal_labor_stabilizer.u3_response_gain | Float64 | ratio | dimensionless | active | core-model | 5 | 2 | 1 | 2026-02-22 |
| param.fiscal_labor_stabilizer.u3_target | fiscal_labor_stabilizer.u3_target | Float64 | ratio | dimensionless | active | core-model | 1 | 1 | 1 | 2026-02-22 |
| param.foreclosure.fire_sale_price_impact | foreclosure.fire_sale_price_impact | Float64 | usd_month | wage_scaled | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.foreclosure.max_monthly_price_impact | foreclosure.max_monthly_price_impact | Float64 | months | wage_scaled | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.foreclosure.reo_discount | foreclosure.reo_discount | Float64 | index | population_scaled | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.foreclosure.reo_liquidation_rate | foreclosure.reo_liquidation_rate | Float64 | ratio | dimensionless | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.housing_market.appreciation_volatility | housing_market.appreciation_volatility | Float64 | ratio | dimensionless | active | core-model | 5 | 2 | 3 | 2026-02-20 |
| param.housing_market.base_appreciation | housing_market.base_appreciation | Float64 | index | derived | active | core-model | 5 | 2 | 3 | 2026-02-20 |
| param.housing_market.base_price_to_income | housing_market.base_price_to_income | Float64 | usd_month | wage_scaled | active | core-model | 5 | 2 | 3 | 2026-02-20 |
| param.housing_market.bubble_growth_threshold | housing_market.bubble_growth_threshold | Float64 | ratio | dimensionless | active | core-model | 5 | 2 | 3 | 2026-02-20 |
| param.housing_market.bubble_years_trigger | housing_market.bubble_years_trigger | Int | index | derived | active | core-model | 5 | 2 | 3 | 2026-02-20 |
| param.housing_market.crash_duration_years_max | housing_market.crash_duration_years_max | Float64 | ratio | dimensionless | active | core-model | 5 | 2 | 3 | 2026-02-20 |
| param.housing_market.crash_duration_years_min | housing_market.crash_duration_years_min | Float64 | ratio | dimensionless | active | core-model | 5 | 2 | 3 | 2026-02-20 |
| param.housing_market.crash_floor | housing_market.crash_floor | Float64 | ratio | dimensionless | active | core-model | 5 | 2 | 3 | 2026-02-20 |
| param.housing_market.crash_magnitude_mean | housing_market.crash_magnitude_mean | Float64 | index | derived | active | core-model | 5 | 2 | 3 | 2026-02-20 |
| param.housing_market.crash_magnitude_std | housing_market.crash_magnitude_std | Float64 | index | derived | active | core-model | 5 | 2 | 3 | 2026-02-20 |
| param.housing_market.crash_prob_base | housing_market.crash_prob_base | Float64 | ratio | dimensionless | active | core-model | 5 | 2 | 3 | 2026-02-20 |
| param.housing_market.foreclosure_months | housing_market.foreclosure_months | Int | months | derived | active | core-model | 5 | 2 | 3 | 2026-02-20 |
| param.housing_market.home_purchase_rate | housing_market.home_purchase_rate | Float64 | ratio | dimensionless | active | core-model | 5 | 2 | 3 | 2026-02-20 |
| param.housing_market.homeownership_rate | housing_market.homeownership_rate | Float64 | ratio | dimensionless | active | core-model | 5 | 2 | 3 | 2026-02-20 |
| param.housing_market.housing_turnover_rate | housing_market.housing_turnover_rate | Float64 | ratio | dimensionless | active | core-model | 5 | 2 | 3 | 2026-02-20 |
| param.housing_market.initial_ltv_mean | housing_market.initial_ltv_mean | Float64 | ratio | dimensionless | active | core-model | 5 | 2 | 3 | 2026-02-20 |
| param.housing_market.initial_ltv_std | housing_market.initial_ltv_std | Float64 | ratio | dimensionless | active | core-model | 5 | 2 | 3 | 2026-02-20 |
| param.housing_market.ltv_seasoning_rate | housing_market.ltv_seasoning_rate | Float64 | ratio | dimensionless | active | core-model | 5 | 2 | 3 | 2026-02-20 |
| param.housing_market.min_down_payment_pct | housing_market.min_down_payment_pct | Float64 | ratio | dimensionless | active | core-model | 5 | 2 | 3 | 2026-02-20 |
| param.housing_market.min_employment_months_to_buy | housing_market.min_employment_months_to_buy | Int | months | derived | active | core-model | 5 | 2 | 3 | 2026-02-20 |
| param.housing_market.momentum_persistence | housing_market.momentum_persistence | Float64 | ratio | dimensionless | active | core-model | 5 | 2 | 3 | 2026-02-20 |
| param.housing_market.mortgage_rate | housing_market.mortgage_rate | Float64 | ratio | dimensionless | active | core-model | 5 | 2 | 3 | 2026-02-20 |
| param.housing_market.mortgage_term_years | housing_market.mortgage_term_years | Int | index | derived | active | core-model | 5 | 2 | 3 | 2026-02-20 |
| param.housing_market.price_to_income_bubble | housing_market.price_to_income_bubble | Float64 | usd_month | wage_scaled | active | core-model | 5 | 2 | 3 | 2026-02-20 |
| param.housing_market.recovery_years | housing_market.recovery_years | Float64 | index | derived | active | core-model | 5 | 2 | 3 | 2026-02-20 |
| param.housing_market.speculation_momentum | housing_market.speculation_momentum | Float64 | index | derived | active | core-model | 5 | 2 | 3 | 2026-02-20 |
| param.housing_market.wealth_effect_loss_mult | housing_market.wealth_effect_loss_mult | Float64 | usd_month | wage_scaled | active | core-model | 5 | 2 | 3 | 2026-02-20 |
| param.housing_market.wealth_effect_mpc | housing_market.wealth_effect_mpc | Float64 | usd_month | wage_scaled | active | core-model | 5 | 2 | 3 | 2026-02-20 |
| param.inventory.depreciation_rate | inventory.depreciation_rate | Float64 | ratio | dimensionless | active | core-model | 2 | 1 | 1 | 2026-02-20 |
| param.inventory.max_months | inventory.max_months | Float64 | months | derived | active | core-model | 2 | 1 | 1 | 2026-02-20 |
| param.inventory.min_demand_fraction | inventory.min_demand_fraction | Float64 | ratio | dimensionless | active | core-model | 2 | 1 | 1 | 2026-02-20 |
| param.inventory.min_months | inventory.min_months | Float64 | months | derived | active | core-model | 2 | 1 | 1 | 2026-02-20 |
| param.inventory.production_adjustment_speed | inventory.production_adjustment_speed | Float64 | index | derived | active | core-model | 2 | 1 | 1 | 2026-02-20 |
| param.inventory.production_buffer | inventory.production_buffer | Float64 | index | derived | active | core-model | 2 | 1 | 1 | 2026-02-20 |
| param.inventory.replenishment_speed | inventory.replenishment_speed | Float64 | index | derived | active | core-model | 2 | 1 | 1 | 2026-02-20 |
| param.inventory.target_months | inventory.target_months | Float64 | months | derived | active | core-model | 2 | 1 | 1 | 2026-02-20 |
| param.investment.capacity_gap_threshold | investment.capacity_gap_threshold | Float64 | ratio | dimensionless | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.investment.capital_cost_base | investment.capital_cost_base | Float64 | ratio | dimensionless | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.investment.capital_productivity | investment.capital_productivity | Float64 | ratio | dimensionless | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.investment.depreciation_cost_fraction | investment.depreciation_cost_fraction | Float64 | ratio | dimensionless | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.investment.depreciation_rate | investment.depreciation_rate | Float64 | ratio | dimensionless | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.investment.dividend_rate | investment.dividend_rate | Float64 | ratio | dimensionless | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.investment.internal_finance_rate | investment.internal_finance_rate | Float64 | ratio | dimensionless | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.investment.investment_loan_rate | investment.investment_loan_rate | Float64 | ratio | dimensionless | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.investment.investment_rate | investment.investment_rate | Float64 | ratio | dimensionless | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.investment.max_leverage | investment.max_leverage | Float64 | index | derived | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.investment.profit_threshold | investment.profit_threshold | Float64 | ratio | dimensionless | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.job_search.employed_search_prob | job_search.employed_search_prob | Float64 | ratio | dimensionless | active | unassigned | 1 | 1 | 1 | 2026-02-20 |
| param.job_search.existing_wage_catch_up | job_search.existing_wage_catch_up | Float64 | usd_month | wage_scaled | active | unassigned | 1 | 1 | 1 | 2026-02-20 |
| param.job_search.min_tenure_to_quit | job_search.min_tenure_to_quit | Int | index | derived | active | unassigned | 1 | 1 | 1 | 2026-02-20 |
| param.job_search.quit_threshold | job_search.quit_threshold | Float64 | ratio | dimensionless | active | unassigned | 1 | 1 | 1 | 2026-02-20 |
| param.job_search.raise_existing_wages | job_search.raise_existing_wages | Bool | usd_month | dimensionless | active | unassigned | 1 | 1 | 1 | 2026-02-20 |
| param.job_search.search_sample_size | job_search.search_sample_size | Int | index | derived | active | unassigned | 1 | 1 | 1 | 2026-02-20 |
| param.job_search.target_turnover | job_search.target_turnover | Float64 | index | derived | active | unassigned | 1 | 1 | 1 | 2026-02-20 |
| param.job_search.turnover_ema_alpha | job_search.turnover_ema_alpha | Float64 | index | derived | active | unassigned | 1 | 1 | 1 | 2026-02-20 |
| param.job_search.unemployed_search_prob | job_search.unemployed_search_prob | Float64 | ratio | dimensionless | active | unassigned | 1 | 1 | 1 | 2026-02-20 |
| param.job_search.wage_posting_adjustment | job_search.wage_posting_adjustment | Float64 | usd_month | wage_scaled | active | unassigned | 1 | 1 | 1 | 2026-02-20 |
| param.labor_force.caregiver_to_unemployed | labor_force.caregiver_to_unemployed | Float64 | index | derived | active | unassigned | 1 | 1 | 1 | 2026-02-20 |
| param.labor_force.contractor_layoff_dampening | labor_force.contractor_layoff_dampening | Float64 | usd_month | wage_scaled | active | unassigned | 1 | 0 | 1 | 2026-02-20 |
| param.labor_force.discouraged_to_unemployed_base | labor_force.discouraged_to_unemployed_base | Float64 | index | derived | active | unassigned | 1 | 1 | 1 | 2026-02-20 |
| param.labor_force.discouraged_to_unemployed_boom | labor_force.discouraged_to_unemployed_boom | Float64 | index | derived | active | unassigned | 1 | 0 | 1 | 2026-02-20 |
| param.labor_force.discouraged_to_unemployed_random | labor_force.discouraged_to_unemployed_random | Float64 | index | derived | active | unassigned | 1 | 0 | 1 | 2026-02-20 |
| param.labor_force.employed_to_caregiver | labor_force.employed_to_caregiver | Float64 | index | derived | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.labor_force.init_caregiver_rate | labor_force.init_caregiver_rate | Float64 | ratio | dimensionless | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.labor_force.init_discouraged_rate | labor_force.init_discouraged_rate | Float64 | ratio | dimensionless | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.labor_force.max_layoff_rate | labor_force.max_layoff_rate | Float64 | ratio | dimensionless | active | unassigned | 1 | 1 | 1 | 2026-02-20 |
| param.labor_force.unemployed_to_discouraged_12mo | labor_force.unemployed_to_discouraged_12mo | Float64 | index | derived | active | unassigned | 1 | 0 | 1 | 2026-02-20 |
| param.labor_force.unemployed_to_discouraged_6mo | labor_force.unemployed_to_discouraged_6mo | Float64 | index | derived | active | unassigned | 1 | 0 | 1 | 2026-02-20 |
| param.labor_force.unemployed_to_discouraged_base | labor_force.unemployed_to_discouraged_base | Float64 | index | derived | active | unassigned | 1 | 1 | 1 | 2026-02-20 |
| param.market.consumption_floor_pct | market.consumption_floor_pct | Float64 | ratio | dimensionless | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.market.demand_price_elasticity | market.demand_price_elasticity | Float64 | ratio | dimensionless | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.market.mpc_investment_floor | market.mpc_investment_floor | Float64 | ratio | dimensionless | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.market.mpc_investment_offset | market.mpc_investment_offset | Float64 | index | derived | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.market.price_sensitivity | market.price_sensitivity | Float64 | ratio | dimensionless | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.market.rationing_threshold | market.rationing_threshold | Float64 | ratio | dimensionless | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.market.wealth_draw_rate | market.wealth_draw_rate | Float64 | ratio | dimensionless | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.nonprofit.donation_rate | nonprofit.donation_rate | Float64 | ratio | dimensionless | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.nonprofit.donation_safety_cap | nonprofit.donation_safety_cap | Float64 | ratio | dimensionless | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.nonprofit.fee_coverage_rate | nonprofit.fee_coverage_rate | Float64 | ratio | dimensionless | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.nonprofit.grant_coverage_rate | nonprofit.grant_coverage_rate | Float64 | ratio | dimensionless | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.nonprofit.overhead_multiplier | nonprofit.overhead_multiplier | Float64 | ratio | dimensionless | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.nonprofit.tithe_rate | nonprofit.tithe_rate | Float64 | ratio | dimensionless | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.nonprofit.transfer_bottom_pct | nonprofit.transfer_bottom_pct | Float64 | ratio | dimensionless | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.pricing.high_inventory_threshold | pricing.high_inventory_threshold | Float64 | ratio | dimensionless | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.pricing.low_inventory_threshold | pricing.low_inventory_threshold | Float64 | ratio | dimensionless | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.pricing.markup_adjustment_speed | pricing.markup_adjustment_speed | Float64 | ratio | dimensionless | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.pricing.markup_reversion_speed | pricing.markup_reversion_speed | Float64 | ratio | dimensionless | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.pricing.max_markup | pricing.max_markup | Float64 | ratio | dimensionless | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.pricing.min_markup | pricing.min_markup | Float64 | ratio | dimensionless | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.pricing.price_adjustment_speed_down | pricing.price_adjustment_speed_down | Float64 | usd_month | wage_scaled | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.pricing.price_adjustment_speed_up | pricing.price_adjustment_speed_up | Float64 | usd_month | wage_scaled | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.pricing.target_markup | pricing.target_markup | Float64 | ratio | dimensionless | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.productivity.base_growth_rate | productivity.base_growth_rate | Float64 | ratio | dimensionless | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.productivity.investment_boost | productivity.investment_boost | Float64 | index | derived | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.productivity.max_productivity | productivity.max_productivity | Float64 | index | derived | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.qe.max_balance_sheet | qe.max_balance_sheet | Float64 | usd_month | wage_scaled | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.qe.mbs_share | qe.mbs_share | Float64 | ratio | dimensionless | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.qe.monthly_purchases | qe.monthly_purchases | Float64 | months | wage_scaled | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.qe.taper_rate | qe.taper_rate | Float64 | ratio | dimensionless | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.qe.taper_unemployment | qe.taper_unemployment | Float64 | index | derived | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.qe.treasury_share | qe.treasury_share | Float64 | ratio | dimensionless | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.qe.trigger_rate | qe.trigger_rate | Float64 | ratio | dimensionless | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.qe.trigger_unemployment | qe.trigger_unemployment | Float64 | index | derived | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.stimulus.enhanced_ui_enabled | stimulus.enhanced_ui_enabled | Bool | index | dimensionless | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.stimulus.ppp_eligibility_threshold | stimulus.ppp_eligibility_threshold | Float64 | ratio | dimensionless | active | unassigned | 1 | 0 | 1 | 2026-02-20 |
| param.stimulus.ppp_enabled | stimulus.ppp_enabled | Bool | index | dimensionless | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.stimulus.ppp_forgiveness_rate | stimulus.ppp_forgiveness_rate | Float64 | ratio | dimensionless | active | unassigned | 1 | 0 | 1 | 2026-02-20 |
| param.stimulus.ppp_headcount_tolerance | stimulus.ppp_headcount_tolerance | Float64 | index | population_scaled | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.stimulus.ppp_months_covered | stimulus.ppp_months_covered | Int | months | derived | active | unassigned | 1 | 0 | 1 | 2026-02-20 |
| param.stimulus.progressive_tax_enabled | stimulus.progressive_tax_enabled | Bool | index | dimensionless | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.stimulus.spending_multiplier | stimulus.spending_multiplier | Float64 | ratio | dimensionless | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.stimulus.stimulus_check_amount | stimulus.stimulus_check_amount | Float64 | usd_month | wage_scaled | active | unassigned | 1 | 0 | 1 | 2026-02-20 |
| param.stimulus.stimulus_cooldown_months | stimulus.stimulus_cooldown_months | Int | months | derived | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.stimulus.stimulus_duration_months | stimulus.stimulus_duration_months | Int | ratio | dimensionless | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.stimulus.stimulus_gdp_decline_trigger | stimulus.stimulus_gdp_decline_trigger | Float64 | usd_month | wage_scaled | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.stimulus.stimulus_gdp_share | stimulus.stimulus_gdp_share | Float64 | ratio | dimensionless | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.stimulus.stimulus_income_cutoff | stimulus.stimulus_income_cutoff | Float64 | usd_month | wage_scaled | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.stimulus.stimulus_income_phaseout | stimulus.stimulus_income_phaseout | Float64 | usd_month | wage_scaled | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.stimulus.stimulus_safety_net_share | stimulus.stimulus_safety_net_share | Float64 | ratio | dimensionless | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.stimulus.stimulus_spending_share | stimulus.stimulus_spending_share | Float64 | ratio | dimensionless | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.stimulus.stimulus_tax_share | stimulus.stimulus_tax_share | Float64 | ratio | dimensionless | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.stimulus.stimulus_unemployment_trigger | stimulus.stimulus_unemployment_trigger | Float64 | index | derived | active | unassigned | 2 | 0 | 1 | 2026-02-20 |
| param.stimulus.tax_brackets | stimulus.tax_brackets | Float64 | index | derived | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.stimulus.tax_multiplier | stimulus.tax_multiplier | Float64 | ratio | dimensionless | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.stimulus.tax_rates | stimulus.tax_rates | Float64 | ratio | dimensionless | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.stimulus.transfer_multiplier | stimulus.transfer_multiplier | Float64 | ratio | dimensionless | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.stimulus.ui_bonus | stimulus.ui_bonus | Float64 | index | derived | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.stimulus.ui_enabled | stimulus.ui_enabled | Bool | index | dimensionless | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.stimulus.ui_extension_weeks | stimulus.ui_extension_weeks | Int | index | derived | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.stimulus.ui_max_weekly_benefit | stimulus.ui_max_weekly_benefit | Float64 | usd_month | wage_scaled | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.stimulus.ui_payroll_tax_rate | stimulus.ui_payroll_tax_rate | Float64 | ratio | dimensionless | active | unassigned | 1 | 0 | 1 | 2026-02-20 |
| param.stimulus.ui_replacement_rate | stimulus.ui_replacement_rate | Float64 | ratio | dimensionless | active | unassigned | 1 | 0 | 1 | 2026-02-20 |
| param.stimulus.ui_weeks | stimulus.ui_weeks | Int | index | derived | active | unassigned | 1 | 0 | 1 | 2026-02-20 |
| param.stock_market.base_pe | stock_market.base_pe | Float64 | index | derived | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.stock_market.base_return | stock_market.base_return | Float64 | index | derived | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.stock_market.bubble_years_trigger | stock_market.bubble_years_trigger | Int | index | derived | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.stock_market.crash_floor | stock_market.crash_floor | Float64 | ratio | dimensionless | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.stock_market.crash_mean | stock_market.crash_mean | Float64 | index | derived | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.stock_market.crash_prob_base | stock_market.crash_prob_base | Float64 | ratio | dimensionless | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.stock_market.crash_prob_severe | stock_market.crash_prob_severe | Float64 | ratio | dimensionless | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.stock_market.crash_std | stock_market.crash_std | Float64 | index | derived | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.stock_market.earnings_margin_proxy | stock_market.earnings_margin_proxy | Float64 | index | derived | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.stock_market.earnings_smoothing | stock_market.earnings_smoothing | Float64 | index | derived | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.stock_market.growth_bubble_threshold | stock_market.growth_bubble_threshold | Float64 | ratio | dimensionless | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.stock_market.momentum_persistence | stock_market.momentum_persistence | Float64 | ratio | dimensionless | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.stock_market.pe_adjustment_speed | stock_market.pe_adjustment_speed | Float64 | index | derived | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.stock_market.pe_bubble_threshold | stock_market.pe_bubble_threshold | Float64 | ratio | dimensionless | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.stock_market.pe_severe_bubble | stock_market.pe_severe_bubble | Float64 | index | derived | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.stock_market.recovery_years | stock_market.recovery_years | Float64 | index | derived | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.stock_market.speculation_momentum | stock_market.speculation_momentum | Float64 | index | derived | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.stock_market.volatility | stock_market.volatility | Float64 | ratio | dimensionless | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.stock_market.wealth_effect_loss_mult | stock_market.wealth_effect_loss_mult | Float64 | usd_month | wage_scaled | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.stock_market.wealth_effect_mpc | stock_market.wealth_effect_mpc | Float64 | usd_month | wage_scaled | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.transfer.eitc_enabled | transfer.eitc_enabled | Bool | index | dimensionless | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.transfer.eitc_income_threshold | transfer.eitc_income_threshold | Float64 | ratio | dimensionless | active | unassigned | 1 | 0 | 1 | 2026-02-20 |
| param.transfer.eitc_max_benefit_rate | transfer.eitc_max_benefit_rate | Float64 | ratio | dimensionless | active | unassigned | 1 | 0 | 1 | 2026-02-20 |
| param.transfer.eitc_phase_in_rate | transfer.eitc_phase_in_rate | Float64 | ratio | dimensionless | active | unassigned | 1 | 0 | 1 | 2026-02-20 |
| param.transfer.eitc_phase_out_rate | transfer.eitc_phase_out_rate | Float64 | ratio | dimensionless | active | unassigned | 1 | 0 | 1 | 2026-02-20 |
| param.transfer.eitc_phase_out_start | transfer.eitc_phase_out_start | Float64 | index | derived | active | unassigned | 1 | 0 | 1 | 2026-02-20 |
| param.transfer.medicaid_consumption_boost | transfer.medicaid_consumption_boost | Float64 | index | derived | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.transfer.medicaid_enabled | transfer.medicaid_enabled | Bool | index | dimensionless | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.transfer.medicaid_income_threshold | transfer.medicaid_income_threshold | Float64 | ratio | dimensionless | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.transfer.snap_baseline_unemployment | transfer.snap_baseline_unemployment | Float64 | index | derived | active | unassigned | 1 | 0 | 1 | 2026-02-20 |
| param.transfer.snap_benefit_reduction_rate | transfer.snap_benefit_reduction_rate | Float64 | ratio | dimensionless | active | unassigned | 1 | 0 | 1 | 2026-02-20 |
| param.transfer.snap_enabled | transfer.snap_enabled | Bool | index | dimensionless | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.transfer.snap_income_threshold | transfer.snap_income_threshold | Float64 | ratio | dimensionless | active | unassigned | 1 | 0 | 1 | 2026-02-20 |
| param.transfer.snap_max_benefit | transfer.snap_max_benefit | Float64 | usd_month | wage_scaled | active | unassigned | 1 | 0 | 1 | 2026-02-20 |
| param.transfer.snap_recession_multiplier | transfer.snap_recession_multiplier | Float64 | ratio | dimensionless | active | unassigned | 1 | 0 | 1 | 2026-02-20 |
| param.wage.base_wage | wage.base_wage | Float64 | usd_month | wage_scaled | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.wage.cola_margin_threshold | wage.cola_margin_threshold | Float64 | ratio | dimensionless | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.wage.cola_scaling_coefficient | wage.cola_scaling_coefficient | Float64 | usd_month | wage_scaled | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.wage.cola_scaling_range | wage.cola_scaling_range | Float64 | usd_month | wage_scaled | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.wage.cola_scaling_threshold | wage.cola_scaling_threshold | Float64 | ratio | dimensionless | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.wage.cola_severe_slack_rate | wage.cola_severe_slack_rate | Float64 | ratio | dimensionless | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.wage.cola_severe_slack_threshold | wage.cola_severe_slack_threshold | Float64 | ratio | dimensionless | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.wage.downward_stickiness | wage.downward_stickiness | Float64 | ratio | dimensionless | active | unassigned | 2 | 0 | 1 | 2026-02-20 |
| param.wage.max_wage_decrease | wage.max_wage_decrease | Float64 | usd_month | wage_scaled | active | unassigned | 0 | 0 | 0 | 2026-02-20 |
| param.wage.max_wage_increase | wage.max_wage_increase | Float64 | usd_month | wage_scaled | active | unassigned | 1 | 1 | 1 | 2026-02-20 |
| param.wage.min_wage | wage.min_wage | Float64 | usd_month | wage_scaled | active | unassigned | 1 | 0 | 1 | 2026-02-20 |
| param.wage.reservation_decay_rate | wage.reservation_decay_rate | Float64 | ratio | dimensionless | active | unassigned | 1 | 1 | 1 | 2026-02-20 |
| param.wage.reservation_premium | wage.reservation_premium | Float64 | usd_month | wage_scaled | active | unassigned | 1 | 1 | 1 | 2026-02-20 |
| param.wage.target_cola_monthly | wage.target_cola_monthly | Float64 | months | wage_scaled | active | unassigned | 1 | 1 | 1 | 2026-02-20 |
| param.wage.wage_adjustment_speed | wage.wage_adjustment_speed | Float64 | usd_month | wage_scaled | active | unassigned | 1 | 0 | 1 | 2026-02-20 |

## Rule Registry

| ID | Phase | Function path | Entities | Flows | Directions | Evidence | Owner |
|---|---|---|---|---|---|---|---|
| rule.backbone.banking_phase | Step 1-2b Banking | src/econsim/step_phases.jl::banking_phase! | 0 | 0 | 1 | 0 | core-model |
| rule.backbone.fiscal_phase | Step 8-9a3 Fiscal | src/econsim/step_phases.jl::fiscal_phase! | 0 | 0 | 1 | 2 | core-model |
| rule.backbone.housing_goods_phase | Step 9b-12 Housing/Goods | src/econsim/step_phases.jl::housing_and_goods_phase! | 6 | 9 | 1 | 2 | core-model |
| rule.backbone.production_phase | Step 3-5f Production | src/econsim/step_phases.jl::production_phase! | 0 | 0 | 1 | 0 | core-model |
| rule.backbone.profit_investment_phase | Step 13-14 Profit/Investment | src/econsim/step_phases.jl::profit_and_investment_phase! | 5 | 6 | 1 | 2 | core-model |
| rule.backbone.stabilizer_accounting_phase | Step 15-17 Stabilizer/Accounting | src/econsim/step_phases.jl::stabilizer_and_accounting_phase! | 0 | 0 | 1 | 3 | core-model |
| rule.backbone.wage_labor_phase | Step 6-7b Wage/Labor | src/econsim/step_phases.jl::wage_and_labor_phase! | 7 | 6 | 1 | 2 | core-model |
| rule.credit.credit_cycle_procyclicality | Credit and Investment Rules | src/econsim/presets/real_us_economy.jl::update_credit_cycle! | 4 | 6 | 1 | 1 | core-model |
| rule.credit.loan_servicing_pressure | Credit and Investment Rules | src/econsim/credit.jl::process_loan_payments! | 4 | 3 | 1 | 2 | core-model |
| rule.credit.working_capital_lending | Credit and Investment Rules | src/econsim/credit.jl::process_loan_requests! | 4 | 3 | 1 | 2 | core-model |
| rule.fed.bank_recap_failure_handling | Fed and Financial Backstop Rules | src/econsim/types/federal_reserve.jl::process_bank_bailouts! | 2 | 1 | 1 | 1 | core-model |
| rule.fed.corporate_rate_passthrough | Fed and Financial Backstop Rules | src/econsim/types/federal_reserve.jl::get_corporate_rate | 0 | 0 | 1 | 0 | core-model |
| rule.fed.foreclosure_fire_sale_loop | Fed and Financial Backstop Rules | src/econsim/types/federal_reserve.jl::apply_fire_sale_impact! | 0 | 0 | 1 | 0 | core-model |
| rule.fed.mortgage_rate_passthrough | Fed and Financial Backstop Rules | src/econsim/types/federal_reserve.jl::get_mortgage_rate | 0 | 0 | 1 | 0 | core-model |
| rule.fed.qe_activation_taper | Fed and Financial Backstop Rules | src/econsim/types/federal_reserve.jl::update_qe_state! | 0 | 0 | 1 | 0 | core-model |
| rule.fed.taylor_emergency_policy | Fed and Financial Backstop Rules | src/econsim/types/federal_reserve.jl::update_fed_rate! | 0 | 0 | 1 | 0 | core-model |
| rule.firm.entry_exit_dynamics | Firm Dynamics Rules | src/econsim/dynamics/firm_dynamics.jl::run_firm_dynamics! | 6 | 7 | 1 | 2 | core-model |
| rule.fiscal.contractor_stimulus_channel | Fiscal and Transfer Rules | src/econsim/step_phases.jl::housing_and_goods_phase! | 0 | 0 | 1 | 1 | core-model |
| rule.fiscal.discretionary_checks_ppp | Fiscal and Transfer Rules | src/econsim/step_phases.jl::stabilizer_and_accounting_phase! | 0 | 0 | 1 | 1 | core-model |
| rule.fiscal.government_flow_allocation | Fiscal and Transfer Rules | src/econsim/step_phases.jl::fiscal_phase! | 0 | 0 | 2 | 4 | core-model |
| rule.fiscal.labor_slack_debt_brake_stabilizer | Fiscal and Transfer Rules | src/econsim/step_phases.jl::fiscal_phase! | 2 | 3 | 2 | 3 | core-model |
| rule.fiscal.means_tested_transfers | Fiscal and Transfer Rules | src/econsim/step.jl::process_government_transfers! | 0 | 0 | 1 | 3 | core-model |
| rule.fiscal.ui_automatic_stabilizer | Fiscal and Transfer Rules | src/econsim/step_phases.jl::stabilizer_and_accounting_phase! | 0 | 0 | 1 | 2 | core-model |
| rule.goods.desired_consumption | Goods and Demand Rules | src/econsim/markets/goods_market.jl::calculate_desired_consumption | 0 | 0 | 1 | 0 | core-model |
| rule.goods.inventory_depreciation | Goods and Demand Rules | src/econsim/dynamics/inventory_dynamics.jl::apply_inventory_depreciation! | 3 | 0 | 1 | 1 | core-model |
| rule.goods.inventory_replenishment | Goods and Demand Rules | src/econsim/dynamics/inventory_dynamics.jl::update_all_production_targets! | 3 | 1 | 1 | 1 | core-model |
| rule.goods.price_based_allocation | Goods and Demand Rules | src/econsim/markets/goods_market.jl::allocate_demand_by_price! | 0 | 0 | 1 | 0 | core-model |
| rule.goods.price_elasticity_scaling | Goods and Demand Rules | src/econsim/markets/goods_market.jl::clear_goods_market! | 0 | 0 | 1 | 0 | core-model |
| rule.goods.rationing_threshold | Goods and Demand Rules | src/econsim/markets/goods_market.jl::clear_goods_market! | 0 | 0 | 1 | 0 | core-model |
| rule.housing.landlord_profit_distribution | Housing Rules | src/econsim/types/housing.jl::distribute_landlord_profits! | 2 | 1 | 1 | 1 | core-model |
| rule.housing.maintenance_recirculation | Housing Rules | src/econsim/step_phases.jl::housing_and_goods_phase! | 4 | 1 | 1 | 1 | core-model |
| rule.housing.mortgage_burden_and_delinquency | Housing Rules | src/econsim/types/housing_market.jl::process_mortgage_payment! | 3 | 1 | 1 | 1 | core-model |
| rule.housing.mortgage_pool_refresh | Housing Rules | src/econsim/types/housing_market.jl::process_housing_turnover! | 3 | 1 | 1 | 1 | core-model |
| rule.housing.price_bubble_crash_dynamics | Housing Rules | src/econsim/types/housing_market.jl::update_housing_market! | 2 | 0 | 1 | 1 | core-model |
| rule.housing.rent_collection | Housing Rules | src/econsim/types/housing.jl::collect_rent! | 2 | 1 | 1 | 1 | core-model |
| rule.housing.renter_to_owner_flow | Housing Rules | src/econsim/types/housing_market.jl::process_home_purchases! | 3 | 1 | 1 | 2 | core-model |
| rule.housing.wealth_effect_on_demand | Housing Rules | src/econsim/types/housing_market.jl::calculate_housing_wealth_effect | 2 | 1 | 1 | 1 | core-model |
| rule.investment.capital_accumulation | Credit and Investment Rules | src/econsim/dynamics/investment.jl::run_investment_phase! | 0 | 0 | 1 | 0 | core-model |
| rule.investment.financing_mix | Credit and Investment Rules | src/econsim/dynamics/investment.jl::calculate_financing | 0 | 0 | 1 | 0 | core-model |
| rule.investment.trigger_logic | Credit and Investment Rules | src/econsim/dynamics/investment.jl::should_invest | 0 | 0 | 1 | 0 | core-model |
| rule.labor.cola_floor | Labor Rules | src/econsim/step_phases.jl::wage_and_labor_phase! | 3 | 2 | 1 | 1 | core-model |
| rule.labor.demand_targeted_staffing | Labor Rules | src/econsim/markets/labor_market.jl::calculate_target_employees | 3 | 2 | 1 | 1 | core-model |
| rule.labor.hiring_frictions | Labor Rules | src/econsim/markets/labor_market.jl::process_hiring! | 3 | 2 | 1 | 1 | core-model |
| rule.labor.job_search_matching | Labor Rules | src/econsim/markets/job_search.jl::run_job_search! | 3 | 2 | 1 | 1 | core-model |
| rule.labor.job_search_wage_posting | Labor Rules | src/econsim/markets/job_search.jl::update_posted_wages! | 3 | 2 | 1 | 1 | core-model |
| rule.labor.layoff_throttling | Labor Rules | src/econsim/markets/labor_market.jl::process_layoffs! | 3 | 2 | 1 | 1 | core-model |
| rule.labor.participation_transitions | Labor Rules | src/econsim/step.jl::process_labor_transitions! | 1 | 0 | 2 | 2 | core-model |
| rule.labor.reservation_wage_decay | Labor Rules | src/econsim/dynamics/wage_dynamics.jl::update_reservation_wages! | 3 | 2 | 1 | 1 | core-model |
| rule.labor.wage_pressure_from_slack | Labor Rules | src/econsim/dynamics/wage_dynamics.jl::update_firm_wages! | 3 | 2 | 1 | 2 | core-model |

## Entity Registry

| ID | Class | Objective | Struct paths | Stocks | Inflows | Outflows |
|---|---|---|---|---|---|---|
| entity.bank.commercial_bank | bank | profit | 1 | 6 | 0 | 0 |
| entity.bank.commercial_banking_sector | bank | profit | 1 | 4 | 5 | 4 |
| entity.firm.contractor_establishment | firm | profit | 1 | 5 | 3 | 3 |
| entity.firm.government_establishment | firm | policy_service | 1 | 3 | 1 | 2 |
| entity.firm.nonprofit_establishment | firm | policy_service | 1 | 3 | 3 | 2 |
| entity.firm.private_establishment | firm | profit | 1 | 5 | 6 | 3 |
| entity.firm.religious_establishment | firm | max_survival | 1 | 3 | 1 | 2 |
| entity.firm.self_employed_establishment | firm | max_survival | 1 | 5 | 1 | 2 |
| entity.government.fiscal_authority | government | policy_service | 2 | 7 | 4 | 9 |
| entity.household.worker_household | household | utility | 1 | 5 | 12 | 7 |
| entity.market.housing_market | market | policy_service | 1 | 7 | 0 | 0 |
| entity.market.housing_sector | market | policy_service | 1 | 6 | 1 | 2 |

## Flow Registry

| ID | Phase | Source entity | Sink entity | Instrument | Conservation | GDP | Function path |
|---|---|---|---|---|---|---|---|
| flow.banking_sector_to_contractor_firm.working_capital_loan | Step 3-5f Production | entity.bank.commercial_banking_sector | entity.firm.contractor_establishment | loan_principal | money_creation | indirect | src/econsim/credit.jl::process_loan_requests! |
| flow.banking_sector_to_household.mortgage_credit | Step 9b-12 Housing/Goods | entity.bank.commercial_banking_sector | entity.household.worker_household | loan_principal | asset_swap | indirect | src/econsim/types/housing_market.jl::process_home_purchases! |
| flow.banking_sector_to_private_firm.working_capital_loan | Step 3-5f Production | entity.bank.commercial_banking_sector | entity.firm.private_establishment | loan_principal | money_creation | indirect | src/econsim/credit.jl::process_loan_requests! |
| flow.banking_sector_to_self_employed_firm.working_capital_loan | Step 3-5f Production | entity.bank.commercial_banking_sector | entity.firm.self_employed_establishment | loan_principal | money_creation | indirect | src/econsim/credit.jl::process_loan_requests! |
| flow.contractor_firm_to_banking_sector.working_capital_debt_service | Step 3-5f Production | entity.firm.contractor_establishment | entity.bank.commercial_banking_sector | debt_service | money_destruction | excluded | src/econsim/credit.jl::process_loan_payments! |
| flow.contractor_firm_to_government.corporate_tax | Step 8-9a3 Fiscal | entity.firm.contractor_establishment | entity.government.fiscal_authority | tax | redistribution | excluded | src/econsim/step_phases.jl::fiscal_phase! |
| flow.contractor_firm_to_household.wage | Step 8-9a3 Fiscal | entity.firm.contractor_establishment | entity.household.worker_household | wage | redistribution | included | src/econsim/step_phases.jl::fiscal_phase! |
| flow.gov_firm_to_household.wage | Step 8-9a3 Fiscal | entity.firm.government_establishment | entity.household.worker_household | wage | redistribution | included | src/econsim/step_phases.jl::fiscal_phase! |
| flow.gov_firm_to_private_firm.overhead_procurement | Step 9b-12 Housing/Goods | entity.firm.government_establishment | entity.firm.private_establishment | contract | redistribution | included | src/econsim/step_phases.jl::housing_and_goods_phase! |
| flow.government_to_banking_sector.recapitalization | Fed and Financial Backstop Rules | entity.government.fiscal_authority | entity.bank.commercial_banking_sector | subsidy | redistribution | excluded | src/econsim/types/federal_reserve.jl::process_bank_bailouts! |
| flow.government_to_contractor_firm.contract | Step 9b-12 Housing/Goods | entity.government.fiscal_authority | entity.firm.contractor_establishment | contract | redistribution | included | src/econsim/step_phases.jl::housing_and_goods_phase! |
| flow.government_to_contractor_firm.grant | Step 15-17 Stabilizer/Accounting | entity.government.fiscal_authority | entity.firm.contractor_establishment | grant | redistribution | indirect | src/econsim/step_phases.jl::stabilizer_and_accounting_phase! |
| flow.government_to_gov_firm.payroll | Step 8-9a3 Fiscal | entity.government.fiscal_authority | entity.firm.government_establishment | wage | redistribution | included | src/econsim/step_phases.jl::fiscal_phase! |
| flow.government_to_household.stimulus_transfer | Step 15-17 Stabilizer/Accounting | entity.government.fiscal_authority | entity.household.worker_household | transfer | redistribution | excluded | src/econsim/step_phases.jl::stabilizer_and_accounting_phase! |
| flow.government_to_household.transfer | Step 8-9a3 Fiscal | entity.government.fiscal_authority | entity.household.worker_household | transfer | redistribution | excluded | src/econsim/step_phases.jl::fiscal_phase! |
| flow.government_to_household.transfer_program | Step 8-9a3 Fiscal | entity.government.fiscal_authority | entity.household.worker_household | transfer | redistribution | excluded | src/econsim/step.jl::process_government_transfers! |
| flow.government_to_household.ui_benefit | Step 15-17 Stabilizer/Accounting | entity.government.fiscal_authority | entity.household.worker_household | transfer | redistribution | excluded | src/econsim/step_phases.jl::stabilizer_and_accounting_phase! |
| flow.government_to_nonprofit_firm.grant | Step 8-9a3 Fiscal | entity.government.fiscal_authority | entity.firm.nonprofit_establishment | grant | redistribution | indirect | src/econsim/step_phases.jl::fiscal_phase! |
| flow.government_to_private_firm.grant | Step 15-17 Stabilizer/Accounting | entity.government.fiscal_authority | entity.firm.private_establishment | grant | redistribution | indirect | src/econsim/step_phases.jl::stabilizer_and_accounting_phase! |
| flow.household_to_banking_sector.mortgage_payment | Step 9b-12 Housing/Goods | entity.household.worker_household | entity.bank.commercial_banking_sector | debt_service | money_destruction | excluded | src/econsim/types/housing_market.jl::process_mortgage_payment! |
| flow.household_to_government.income_tax | Step 8-9a3 Fiscal | entity.household.worker_household | entity.government.fiscal_authority | tax | redistribution | excluded | src/econsim/step_phases.jl::fiscal_phase! |
| flow.household_to_government.ui_payroll_tax | Step 15-17 Stabilizer/Accounting | entity.household.worker_household | entity.government.fiscal_authority | tax | redistribution | excluded | src/econsim/step_phases.jl::stabilizer_and_accounting_phase! |
| flow.household_to_housing_sector.rent | Step 9b-12 Housing/Goods | entity.household.worker_household | entity.market.housing_sector | rent | redistribution | included | src/econsim/types/housing.jl::collect_rent! |
| flow.household_to_nonprofit_firm.donation | Step 8-9a3 Fiscal | entity.household.worker_household | entity.firm.nonprofit_establishment | donation | redistribution | excluded | src/econsim/step_phases.jl::fiscal_phase! |
| flow.household_to_nonprofit_firm.fee | Step 8-9a3 Fiscal | entity.household.worker_household | entity.firm.nonprofit_establishment | fee | redistribution | included | src/econsim/step_phases.jl::fiscal_phase! |
| flow.household_to_religious_firm.donation | Step 8-9a3 Fiscal | entity.household.worker_household | entity.firm.religious_establishment | donation | redistribution | excluded | src/econsim/step_phases.jl::fiscal_phase! |
| flow.housing_sector_to_household.profit_distribution | Step 9b-12 Housing/Goods | entity.market.housing_sector | entity.household.worker_household | profit_distribution | redistribution | excluded | src/econsim/types/housing.jl::distribute_landlord_profits! |
| flow.housing_sector_to_private_firm.maintenance | Step 9b-12 Housing/Goods | entity.market.housing_sector | entity.firm.private_establishment | contract | redistribution | included | src/econsim/step_phases.jl::housing_and_goods_phase! |
| flow.nonprofit_firm_to_household.wage | Step 8-9a3 Fiscal | entity.firm.nonprofit_establishment | entity.household.worker_household | wage | redistribution | included | src/econsim/step_phases.jl::fiscal_phase! |
| flow.nonprofit_firm_to_private_firm.overhead_procurement | Step 9b-12 Housing/Goods | entity.firm.nonprofit_establishment | entity.firm.private_establishment | contract | redistribution | included | src/econsim/step_phases.jl::housing_and_goods_phase! |
| flow.private_firm_to_banking_sector.working_capital_debt_service | Step 3-5f Production | entity.firm.private_establishment | entity.bank.commercial_banking_sector | debt_service | money_destruction | excluded | src/econsim/credit.jl::process_loan_payments! |
| flow.private_firm_to_government.corporate_tax | Step 8-9a3 Fiscal | entity.firm.private_establishment | entity.government.fiscal_authority | tax | redistribution | excluded | src/econsim/step_phases.jl::fiscal_phase! |
| flow.private_firm_to_household.wage | Step 8-9a3 Fiscal | entity.firm.private_establishment | entity.household.worker_household | wage | redistribution | included | src/econsim/step_phases.jl::fiscal_phase! |
| flow.religious_firm_to_household.wage | Step 8-9a3 Fiscal | entity.firm.religious_establishment | entity.household.worker_household | wage | redistribution | included | src/econsim/step_phases.jl::fiscal_phase! |
| flow.religious_firm_to_private_firm.overhead_procurement | Step 9b-12 Housing/Goods | entity.firm.religious_establishment | entity.firm.private_establishment | contract | redistribution | included | src/econsim/step_phases.jl::housing_and_goods_phase! |
| flow.self_employed_firm_to_banking_sector.working_capital_debt_service | Step 3-5f Production | entity.firm.self_employed_establishment | entity.bank.commercial_banking_sector | debt_service | money_destruction | excluded | src/econsim/credit.jl::process_loan_payments! |
| flow.self_employed_firm_to_household.wage | Step 8-9a3 Fiscal | entity.firm.self_employed_establishment | entity.household.worker_household | wage | redistribution | included | src/econsim/step_phases.jl::fiscal_phase! |

## Invariant Registry

| ID | Scope | Severity | Test path | Tolerance | Entities | Flows | Rules |
|---|---|---|---|---|---|---|---|
| inv.credit.balance_sheet.bank_identity_consistency | run | P1 | test/test_registry_invariants.jl::test_credit_bank_balance_sheet_identity | 1.0e-6 | 2 | 2 | 2 |
| inv.credit.metrics.credit_multiplier_bounds | step | P1 | test/test_registry_invariants.jl::test_credit_multiplier_bounds | 1.0e-10 | 1 | 2 | 2 |
| inv.credit.stock_flow.bank_loan_portfolio_sync | run | P1 | test/test_registry_invariants.jl::test_credit_bank_loan_portfolio_sync | 1.0e-6 | 4 | 6 | 2 |
| inv.firm.inventory.non_negative | step | P1 | test/test_registry_invariants.jl::test_inventory_non_negative | 1.0e-8 | 3 | 1 | 2 |
| inv.firm.metrics.active_firm_count_sector_consistency | step | P1 | test/test_registry_invariants.jl::test_active_firm_count_sector_consistency | 0.0 | 6 | 4 | 2 |
| inv.fiscal.household_wealth.non_negative | run | P0 | test/test_registry_invariants.jl::test_household_wealth_non_negative | 1.0e-8 | 1 | 5 | 2 |
| inv.fiscal.stock_flow.government_channel_reconciliation | step | P1 | test/test_registry_invariants.jl::test_gov_spending_flow_reconciliation | 0.1 | 1 | 4 | 1 |
| inv.fiscal.stock_flow.government_debt_recurrence | step | P1 | test/test_registry_invariants.jl::test_government_debt_recurrence | 0.01 | 1 | 4 | 1 |
| inv.fiscal.stock_flow.stabilizer_multiplier_bounds | step | P1 | test/test_registry_invariants.jl::test_stabilizer_multiplier_bounds | 1.0e-10 | 1 | 2 | 1 |
| inv.fiscal.stock_flow.stabilizer_transfer_reconciliation | step | P1 | test/test_registry_invariants.jl::test_stabilizer_transfer_reconciliation | 1.0e-8 | 2 | 3 | 2 |
| inv.hard_invariant.debt_explosion_absent | run | P0 | test/test_hard_invariant_contract.jl::test_hard_invariant_debt_explosion_absent | 0.0 | 1 | 3 | 2 |
| inv.hard_invariant.labor_state_possible | step | P0 | test/test_hard_invariant_contract.jl::test_hard_invariant_labor_state_possible | 0.0 | 1 | 2 | 2 |
| inv.hard_invariant.participation_state_possible | step | P0 | test/test_hard_invariant_contract.jl::test_hard_invariant_participation_state_possible | 0.0 | 1 | 2 | 2 |
| inv.housing.metrics.homeownership_bounds | step | P1 | test/test_registry_invariants.jl::test_housing_homeownership_bounds | 1.0e-10 | 2 | 2 | 2 |
| inv.housing.metrics.rent_growth_bounds | step | P2 | test/test_registry_invariants.jl::test_housing_rent_growth_bounds | 1.0e-10 | 2 | 3 | 3 |
| inv.housing.stock_flow.mortgage_debt_sync | run | P1 | test/test_registry_invariants.jl::test_housing_mortgage_debt_sync | 1.0e-6 | 3 | 2 | 2 |
| inv.labor.metrics.participation_identity | step | P1 | test/test_registry_invariants.jl::test_labor_participation_identity | 1.0e-10 | 1 | 2 | 2 |
| inv.labor.metrics.unemployment_consistency | step | P1 | test/test_registry_invariants.jl::test_labor_unemployment_metric_consistency | 1.0e-10 | 1 | 2 | 4 |
| inv.labor.wage.avg_wage_floor | step | P2 | test/test_registry_invariants.jl::test_labor_avg_wage_floor | 0.0 | 3 | 5 | 3 |
| inv.resume.checkpoint_replay.deterministic_metrics | resume | P1 | test/test_registry_invariants.jl::test_checkpoint_replay_deterministic | 0.005 | 0 | 0 | 2 |
| inv.resume.checkpoint_replay.warmup_ignored | resume | P2 | test/test_registry_invariants.jl::test_checkpoint_warmup_ignored | 0.005 | 0 | 0 | 1 |

## Evidence Registry

| ID | Source type | Confidence | Era | Title | Param links | Rule links |
|---|---|---|---|---|---|---|
| ev.credit.2024.bank_capital_liquidity_constraints | government_report | medium | 2010-2024 | US bank capital and liquidity constraint anchors | 7 | 2 |
| ev.credit.2024.corporate_credit_spreads | historical_series | medium | 1990-2024 | Corporate credit spread dynamics over the cycle | 1 | 2 |
| ev.credit.2024.corporate_default_recovery | historical_series | medium | 1990-2024 | Corporate default recovery and debt-service stress envelope | 3 | 1 |
| ev.credit.2024.credit_cycle_lending_standards | dataset | medium | 1990-2024 | Credit-cycle procyclicality in lending standards | 2 | 1 |
| ev.credit.2024.sme_working_capital_terms | dataset | medium | 2016-2024 | Working-capital LTV and facility-size underwriting envelope | 2 | 1 |
| ev.firm.2024.business_dynamics_entry_exit | dataset | medium | 2000-2024 | Firm entry-exit churn and population stability anchors | 7 | 2 |
| ev.firm.2024.startup_financing_constraints | dataset | medium | 2010-2024 | Startup financing constraints for new-firm formation | 4 | 1 |
| ev.fiscal.2024.contractor_stimulus_assumption | paper | low | 2001-2024 | Contractor stimulus response under high unemployment | 4 | 1 |
| ev.fiscal.2024.govt_flow_channel_mix | government_report | low | 2010-2024 | Government spending channel mix for payroll, grants, contracts, and transfers | 5 | 2 |
| ev.fiscal.2024.sector_employment_shares | dataset | medium | 2019-2024 | US employment shares for government, nonprofit, and religious sectors | 4 | 2 |
| ev.fiscal.2026.auto_stabilizer_response_envelope | paper | low | 1980-2025 | Automatic stabilizer response envelope for labor-slack transfer support | 4 | 4 |
| ev.fiscal.2026.debt_brake_guardrail_assumption | paper | low | 1980-2025 | Debt-brake guardrail assumption for fiscal-labor stabilizer | 2 | 2 |
| ev.housing.2024.homeownership_affordability | dataset | medium | 2000-2024 | Homeownership and affordability anchors | 5 | 3 |
| ev.housing.2024.mortgage_foreclosure_pipeline | government_report | medium | 2005-2024 | Mortgage-rate and foreclosure-pipeline envelope | 8 | 3 |
| ev.housing.2024.price_cycle_dynamics | historical_series | medium | 1987-2024 | Housing price-cycle dynamics and wealth effects | 15 | 3 |
| ev.housing.2024.rent_maintenance_recirculation | paper | low | 2000-2024 | Rent burden and maintenance-recirculation assumptions | 0 | 4 |
| ev.inventory.2024.inventory_to_sales_buffers | historical_series | medium | 1992-2024 | Inventory buffer and inventory-to-sales calibration envelope | 8 | 2 |
| ev.labor.2024.downward_wage_rigidity | paper | medium | 1990-2024 | Downward wage rigidity and reservation-wage behavior | 4 | 2 |
| ev.labor.2024.job_search_turnover_bounds | dataset | medium | 2001-2024 | Job-search and turnover calibration bounds | 10 | 4 |
| ev.labor.2024.layoff_rates_jolts | dataset | medium | 2001-2024 | Layoff-rate anchors for labor-market shock throttling | 2 | 1 |
| ev.labor.2024.participation_transition_assumptions | historical_series | low | 1990-2024 | Labor-force participation transition assumptions | 7 | 2 |
| ev.labor.2024.wage_growth_anchors | historical_series | medium | 2000-2024 | Nominal wage-growth anchors for wage adjustment and COLA | 3 | 3 |
| ev.stimulus.2021.checks_ppp_crisis_programs | government_report | medium | 2020-2021 | Crisis-era direct checks and PPP policy envelope | 4 | 2 |
| ev.stimulus.2024.ui_stabilizer_defaults | government_report | medium | 2000-2024 | UI replacement, duration, and payroll-tax anchors | 4 | 2 |
| ev.transfer.2024.eitc_schedule | government_report | medium | 2018-2024 | EITC phase-in and phase-out schedule anchors | 5 | 1 |
| ev.transfer.2024.snap_program_design | government_report | medium | 2018-2024 | SNAP eligibility and benefit-reduction policy anchors | 5 | 1 |

