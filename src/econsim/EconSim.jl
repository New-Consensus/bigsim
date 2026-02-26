"""
    EconSim

A robust economic simulation module implementing a circular flow economy
with automatic stabilizers, inventory buffers, and credit dynamics.

# Overview
This module provides the core simulation framework for modeling economic
dynamics including:
- Households (consumers/workers)
- Firms (producers)
- Central bank (credit provider)
- Unemployment fund (automatic stabilizer)

# Phase 1 Features
- Inventory buffers (2-month target)
- Moving average demand forecasting (6-month EMA)
- Simple central bank credit
- Explicit market clearing mechanism
- Wage dynamics (labor market tightness)
- Automatic stabilizer (unemployment fund)

# Usage
```julia
using EconSim

# Create default parameters
params = EconomyParams()

# Initialize economy
economy = initialize_economy(params, Random.default_rng())

# Run simulation
for _ in 1:600  # 50 years
    step!(economy, params)
end
```

# Exported Types
- `Household`, `Firm`, `CentralBank`, `UnemploymentFund`, `Economy`
- `EconomyParams`, `WageParams`, `InventoryParams`, `MarketParams`, `CreditParams`

See also: IMPLEMENTATION_PLAN_V2.md for full specification.
"""
module EconSim

# External dependencies
using Base: @kwdef

#==============================================================================#
# Type definitions
#==============================================================================#

# Include and export all types
include("types/economy.jl")

# Export entity types
export Household
export Firm
export CentralBank
export CommercialBank
export Bank
export BankingSector
export BankingParams
export UnemploymentFund
export Government
export HousingSector
export HousingMarket
export StockMarket
export FederalReserve  # Phase 11
export Economy

# Export parameter types
export EconomyParams
export WageParams
export InventoryParams
export MarketParams
export CreditParams
export InvestmentParams
export FirmDynamicsParams
export ProductivityParams
export PricingParams
export JobSearchParams
export HousingParams
export HousingMarketParams
export SectorParams
export GovtSpendingFlow
export StockMarketParams

# Phase 13: Labor Force Participation
export LaborForceParams
export FiscalLaborStabilizerParams

# Government Transfer Programs
export TransferParams
export NonprofitParams

# Phase 11: Fed & Crisis Mechanics parameter types
export FedParams
export QEParams
export BailoutParams
export ForeclosureParams

# Phase 12: Fiscal Stimulus types
export StimulusParams
export StimulusState

# Phase 15: AI Disruption types
export AIDisruptionParams

# Export stock market functions
export initialize_stock_market!
export update_stock_market!
export scale_investment_wealth!
export stock_market_statistics
export get_buyback_rate
export get_investment_tax_rate

# Phase 9: Investment tracking functions
export get_share_price
export buy_shares!
export update_unrealized_gains!
export calculate_savings_rate
export process_household_investment!
export run_household_investment_phase!

# Export housing functions
export initialize_housing!
export collect_rent!
export distribute_landlord_profits!
export run_housing_construction!
export housing_statistics

# Export housing market functions (Phase 7)
export initialize_housing_market!
export update_housing_market!
export update_household_housing!
export process_mortgage_payment!
export process_foreclosure!
export process_home_purchases!, process_housing_turnover!
export calculate_mortgage_payment
export calculate_housing_wealth_effect
export housing_market_statistics

# Export firm helper functions
export total_debt, debt_to_equity, profit_rate, avg_profit
export update_profit_history!, calculate_production_capacity
export firm_net_worth, is_bankrupt

# Export commercial bank functions
export total_assets, total_liabilities, bank_equity, capital_ratio
export required_reserves, excess_reserves, lending_capacity, lending_capacity_decomposition
export accept_deposit!, withdraw_deposit!, make_loan!, make_segmented_loan!
export receive_loan_payment!, receive_segmented_loan_payment!
export write_off_loan!, write_off_segmented_loan!
export pay_deposit_interest!, calculate_period_profit!
export reset_period_accounting!, reconcile_credit_segments!, bank_statistics

# Export banking sector functions (Phase 10)
export create_banks, initialize_banking_sector!
export total_bank_assets, update_bank_balance_sheet!, update_banking_aggregates!
export calculate_credit_multiplier!, assign_bank_to_mortgage, assign_bank_to_firm
export sync_loans_to_banks!, process_firm_default!, process_foreclosure_loss!
export process_interest_income!
export banking_statistics, bank_details, print_banking_report

# Export Federal Reserve functions (Phase 11)
export calculate_taylor_rule_rate, should_cut_rates_emergency, update_fed_rate!
export get_mortgage_rate, get_corporate_rate
export should_start_qe, should_taper_qe, execute_qe_purchases!, update_qe_state!
export get_bank_tbtf_tier, bank_needs_bailout, calculate_bailout_amount
export execute_bank_bailout!, process_bank_bailouts!
export find_merger_acquirer, execute_forced_merger!
export household_eligible_for_bailout, calculate_hamp_modification
export calculate_principal_reduction, execute_homeowner_bailout!
export process_homeowner_bailouts!
export apply_fire_sale_impact!, add_to_reo!, liquidate_reo!
export update_federal_reserve!, fed_statistics, print_fed_report

# Phase 12: Fiscal Stimulus functions
export calculate_ui_benefit, calculate_enhanced_ui_benefit
export calculate_progressive_tax
export should_activate_stimulus, activate_stimulus!
export disburse_monthly_stimulus!, calculate_stimulus_check
export firm_eligible_for_ppp, calculate_ppp_grant, check_ppp_forgiveness

#==============================================================================#
# Calibration Data (Phase 2: Worker Heterogeneity)
#==============================================================================#

include("calibration.jl")

export OccupationData, IndustryData, CalibrationData
export load_calibration_data, default_calibration_data
export assign_occupation, get_occupation_wage, get_ai_exposure
export assign_industry, get_industry_occupation_mix, get_industry_avg_firm_size

#==============================================================================#
# Initialization (Chunk 2)
#==============================================================================#

include("initialize.jl")

export initialize_economy
export verify_initial_equilibrium

#==============================================================================#
# Goods Market (Chunk 3)
#==============================================================================#

include("markets/goods_market.jl")

export clear_goods_market!
export allocate_demand_by_price!
export calculate_desired_consumption
export calculate_total_supply

#==============================================================================#
# Labor Market (Chunk 4)
#==============================================================================#

include("markets/labor_market.jl")

export update_expected_demand!
export calculate_target_employees
export calculate_ema
export process_layoffs!
export process_hiring!
export run_labor_market!
export count_employed
export count_unemployed
export unemployment_rate
export total_vacancies

# Constants
export SALES_HISTORY_LENGTH
export EMA_ALPHA
export MAX_WORKFORCE_CHANGE_RATE
export MAX_LAYOFF_RATE

#==============================================================================#
# Agent-Based Job Search
#==============================================================================#

include("markets/job_search.jl")

export JobSearchParams
export run_job_search!
export update_posted_wages!
export initialize_job_search_state!

#==============================================================================#
# Wage Dynamics (Chunk 5)
#==============================================================================#

include("dynamics/wage_dynamics.jl")

export update_wages!
export calculate_labor_market_tightness
export update_firm_wages!
export update_reservation_wages!
export average_wage
export wage_dispersion

#==============================================================================#
# Inventory Dynamics (Chunk 6)
#==============================================================================#

include("dynamics/inventory_dynamics.jl")

export update_production_target!
export update_all_production_targets!
export apply_inventory_depreciation!
export calculate_avg_sales
export calculate_production_adjustment
export calculate_inventory_coverage
export inventory_statistics

# Constants
export URGENT_ADJUSTMENT_MULTIPLIER
export MIN_AVG_SALES

#==============================================================================#
# Investment Dynamics
#==============================================================================#

include("dynamics/investment.jl")

export should_invest
export calculate_desired_investment
export calculate_financing
export execute_investment!
export apply_depreciation!
export process_investment_loan_payments!
export run_investment_phase!
export investment_statistics

#==============================================================================#
# Firm Dynamics (Entry/Exit)
#==============================================================================#

include("dynamics/firm_dynamics.jl")

export identify_bankrupt_firms
export process_bankruptcy!
export process_firm_exits!
export calculate_industry_profit_rate
export can_create_new_firm
export create_new_firm
export process_firm_entry!
export run_firm_dynamics!
export firm_population_statistics

#==============================================================================#
# Credit System (Chunk 7)
#==============================================================================#

include("credit.jl")

export process_loan_requests!
export process_loan_payments!
export write_off_bad_debt!
export calculate_average_price
export calculate_firm_assets
export calculate_max_borrowing
export calculate_monthly_interest
export firm_needs_loan
export firm_can_pay_interest
export credit_statistics

#==============================================================================#
# Metrics Collection (Chunk 8)
#==============================================================================#

include("metrics.jl")

export StepMetrics
export collect_metrics
export validate_metrics
export is_economy_stable
export summarize_history

#==============================================================================#
# Anchor Checkpointing (warmup-free baseline initialization)
#==============================================================================#

include("checkpointing.jl")

export AnchorMetricTarget
export AnchorTargetSpec
export AnchorCheckpointV1
export default_anchor_target_path
export load_anchor_target, validate_anchor_target!, required_anchor_metric_names
export default_anchor_checkpoint_path
export create_anchor_checkpoint
export save_anchor_checkpoint, load_anchor_checkpoint, validate_anchor_checkpoint!

#==============================================================================#
# Step Phase Functions (extracted from step! for maintainability)
#==============================================================================#

include("step_phases.jl")

#==============================================================================#
# Phase 15: AI Disruption Mechanics
#==============================================================================#

include("ai_disruption.jl")

#==============================================================================#
# Step Function & Simulation (Chunk 8)
#==============================================================================#

include("step.jl")

export step!
export run_simulation
export run_simulation_with_economy
export default_runtime_checkpoint_path
export process_government_transfers!

#==============================================================================#
# Scenario Integration (Phase 5)
#==============================================================================#

include("scenario_simulation.jl")

export run_scenario_simulation
export run_scenario_experiment

#==============================================================================#
# Phase 14: Scenario Presets
#==============================================================================#

include("presets/presets.jl")

using .Presets

export load_preset, list_presets, describe_presets
export load_neolib_utopia, load_real_us_economy, load_homeowner_bailout
export neolib_utopia_params, real_us_economy_params, homeowner_bailout_params
export update_credit_cycle!

#==============================================================================#
# Runtime Parameter Resolution (baseline default + external overrides)
#==============================================================================#

include("runtime_parameters.jl")

export resolve_runtime_parameter_set
export default_parameters_yaml_path, active_baseline_preset

end # module
