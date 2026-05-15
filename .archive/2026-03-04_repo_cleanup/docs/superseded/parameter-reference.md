# CrashLab Parameter Reference

> **Generated**: 2026-02-24 00:00:30
> **Source of truth**: Julia defaults in `src/econsim/types/*.jl`
> **Generator**: `scripts/generate_parameter_reference.jl`

This file is generated. Edit parameter defaults in code, then regenerate.

## Runtime Groups

| Group | Runtime key | Struct |
|---|---|---|
| `economy` | `params` | `EconomyParams` |
| `wage` | `wage_params` | `WageParams` |
| `inventory` | `inventory_params` | `InventoryParams` |
| `market` | `market_params` | `MarketParams` |
| `credit` | `credit_params` | `CreditParams` |
| `investment` | `investment_params` | `InvestmentParams` |
| `firm_dynamics` | `firm_dynamics_params` | `FirmDynamicsParams` |
| `productivity` | `productivity_params` | `ProductivityParams` |
| `pricing` | `pricing_params` | `PricingParams` |
| `job_search` | `job_search_params` | `JobSearchParams` |
| `stock_market` | `stock_market_params` | `StockMarketParams` |
| `housing_market` | `housing_market_params` | `HousingMarketParams` |
| `firm_debt` | `firm_debt_params` | `Main.EconSim.FirmDebtParams` |
| `banking` | `banking_params` | `BankingParams` |
| `fed` | `fed_params` | `FedParams` |
| `qe` | `qe_params` | `QEParams` |
| `bailout` | `bailout_params` | `BailoutParams` |
| `foreclosure` | `foreclosure_params` | `ForeclosureParams` |
| `stimulus` | `stimulus_params` | `StimulusParams` |
| `labor_force` | `labor_force_params` | `LaborForceParams` |
| `fiscal_labor_stabilizer` | `fiscal_labor_stabilizer_params` | `FiscalLaborStabilizerParams` |
| `transfer` | `transfer_params` | `TransferParams` |
| `nonprofit` | `nonprofit_params` | `NonprofitParams` |

## Struct Defaults

Each table is code-derived from the no-arg constructor defaults.

### `EconomyParams`

- Source hint: `economy.jl:281`

| Field | Type | Default |
|---|---|---|
| `n_households` | `Int64` | `1000` |
| `n_firms` | `Int64` | `80` |
| `base_wage` | `Float64` | `2075.0` |
| `base_productivity` | `Float64` | `1.0` |
| `base_markup` | `Float64` | `0.28` |
| `initial_wealth` | `Float64` | `38000.0` |
| `wealth_inequality` | `Float64` | `0.5` |
| `initial_firm_cash` | `Float64` | `40000.0` |
| `output_buffer` | `Float64` | `0.2` |
| `init_employment_rate` | `Float64` | `0.93` |
| `init_inventory_months` | `Float64` | `2.9` |
| `init_debt_multiplier` | `Float64` | `4.6` |
| `init_loan_fraction` | `Float64` | `0.4` |
| `init_loan_months` | `Float64` | `3.0` |
| `init_retained_earnings` | `Float64` | `1.5` |
| `init_borrower_cash` | `Float64` | `1.0` |
| `sector_params` | `SectorParams` | `SectorParams(...)` |

### `SectorParams`

- Source hint: `economy.jl:66`

| Field | Type | Default |
|---|---|---|
| `private_employment_share` | `Float64` | `0.695` |
| `contractor_employment_share` | `Float64` | `0.058` |
| `nonprofit_employment_share` | `Float64` | `0.08` |
| `government_employment_share` | `Float64` | `0.14` |
| `religious_employment_share` | `Float64` | `0.014` |
| `self_employed_share` | `Float64` | `0.014` |
| `govt_direct_payroll_share` | `Float64` | `0.5` |
| `govt_grants_share` | `Float64` | `0.2` |
| `govt_contracts_share` | `Float64` | `0.2` |
| `govt_transfers_share` | `Float64` | `0.1` |
| `private_wage_mult` | `Float64` | `1.0` |
| `contractor_wage_mult` | `Float64` | `1.0` |
| `nonprofit_wage_mult` | `Float64` | `0.85` |
| `government_wage_mult` | `Float64` | `0.9` |
| `religious_wage_mult` | `Float64` | `0.7` |
| `self_employed_wage_mult` | `Float64` | `0.8` |
| `private_hiring_speed` | `Float64` | `1.0` |
| `contractor_hiring_speed` | `Float64` | `1.0` |
| `nonprofit_hiring_speed` | `Float64` | `0.5` |
| `government_hiring_speed` | `Float64` | `0.7` |
| `religious_hiring_speed` | `Float64` | `0.3` |
| `private_firing_speed` | `Float64` | `1.0` |
| `contractor_firing_speed` | `Float64` | `1.0` |
| `nonprofit_firing_speed` | `Float64` | `0.5` |
| `government_firing_speed` | `Float64` | `0.3` |
| `religious_firing_speed` | `Float64` | `0.5` |
| `private_entry_rate` | `Float64` | `0.1` |
| `private_exit_rate` | `Float64` | `0.08` |
| `contractor_entry_rate` | `Float64` | `0.05` |
| `contractor_exit_rate` | `Float64` | `0.03` |
| `nonprofit_entry_rate` | `Float64` | `0.03` |
| `nonprofit_exit_rate` | `Float64` | `0.02` |
| `enable_sectors` | `Bool` | `true` |
| `govt_reserve_target_months` | `Float64` | `1.0` |
| `nonprofit_reserve_target_months` | `Float64` | `1.5` |
| `religious_reserve_target_months` | `Float64` | `1.5` |
| `govt_excess_stabilization_hold_share` | `Float64` | `0.2` |
| `govt_cash_cap_months` | `Float64` | `3.0` |
| `contract_smoothing_weight` | `Float64` | `0.85` |
| `contract_revenue_cap` | `Float64` | `1.5` |
| `contract_stimulus_cap` | `Float64` | `1.3` |
| `contract_stimulus_threshold` | `Float64` | `0.06` |

### `WageParams`

- Source hint: `economy.jl:317`

| Field | Type | Default |
|---|---|---|
| `base_wage` | `Float64` | `2075.0` |
| `min_wage` | `Float64` | `558.0` |
| `wage_adjustment_speed` | `Float64` | `0.02` |
| `max_wage_increase` | `Float64` | `0.003` |
| `max_wage_decrease` | `Float64` | `0.005` |
| `downward_stickiness` | `Float64` | `0.5` |
| `reservation_premium` | `Float64` | `1.05` |
| `reservation_decay_rate` | `Float64` | `0.02` |
| `target_cola_monthly` | `Float64` | `0.003` |
| `cola_severe_slack_threshold` | `Float64` | `0.1` |
| `cola_severe_slack_rate` | `Float64` | `0.3` |
| `cola_scaling_threshold` | `Float64` | `0.06` |
| `cola_scaling_coefficient` | `Float64` | `0.7` |
| `cola_scaling_range` | `Float64` | `0.04` |
| `cola_margin_threshold` | `Float64` | `0.1` |

### `InventoryParams`

- Source hint: `economy.jl:349`

| Field | Type | Default |
|---|---|---|
| `target_months` | `Float64` | `1.5` |
| `min_months` | `Float64` | `0.5` |
| `max_months` | `Float64` | `4.0` |
| `depreciation_rate` | `Float64` | `0.02` |
| `production_adjustment_speed` | `Float64` | `0.2` |
| `replenishment_speed` | `Float64` | `0.3` |
| `production_buffer` | `Float64` | `0.05` |
| `min_demand_fraction` | `Float64` | `0.5` |
| `demand_pressure_blend_weight` | `Float64` | `0.2` |
| `demand_pressure_cap` | `Float64` | `0.15` |
| `demand_pressure_inventory_weight` | `Float64` | `0.2` |
| `expected_demand_adjustment_cap` | `Float64` | `0.06` |

### `MarketParams`

- Source hint: `economy.jl:376`

| Field | Type | Default |
|---|---|---|
| `price_sensitivity` | `Float64` | `2.0` |
| `rationing_threshold` | `Float64` | `1.01` |
| `demand_price_elasticity` | `Float64` | `-0.5` |
| `consumption_floor_pct` | `Float64` | `0.3` |
| `wealth_draw_rate` | `Float64` | `0.08` |
| `mpc_investment_floor` | `Float64` | `0.3` |
| `mpc_investment_offset` | `Float64` | `0.25` |

### `CreditParams`

- Source hint: `economy.jl:405`

| Field | Type | Default |
|---|---|---|
| `max_single_loan` | `Float64` | `2.075e6` |
| `max_loan_to_value` | `Float64` | `0.8` |
| `spread` | `Float64` | `0.02` |
| `deposit_spread` | `Float64` | `0.01` |
| `reserve_ratio` | `Float64` | `0.1` |
| `capital_requirement` | `Float64` | `0.08` |
| `initial_bank_capital` | `Float64` | `2.075e6` |

### `InvestmentParams`

- Source hint: `economy.jl:435`

| Field | Type | Default |
|---|---|---|
| `profit_threshold` | `Float64` | `0.02` |
| `capacity_gap_threshold` | `Float64` | `0.75` |
| `investment_rate` | `Float64` | `0.12` |
| `depreciation_rate` | `Float64` | `0.01` |
| `depreciation_cost_fraction` | `Float64` | `0.12` |
| `capital_productivity` | `Float64` | `0.5` |
| `max_leverage` | `Float64` | `1.5` |
| `internal_finance_rate` | `Float64` | `0.08` |
| `investment_loan_rate` | `Float64` | `0.05` |
| `investment_principal_repayment_rate` | `Float64` | `0.007` |
| `dividend_rate` | `Float64` | `0.4` |
| `capital_cost_base` | `Float64` | `2075.0` |

### `FirmDynamicsParams`

- Source hint: `economy.jl:515`

| Field | Type | Default |
|---|---|---|
| `entry_profit_threshold` | `Float64` | `0.05` |
| `exit_loss_months` | `Int64` | `24` |
| `min_entry_credit` | `Float64` | `100000.0` |
| `startup_capital` | `Float64` | `30000.0` |
| `startup_cash` | `Float64` | `30000.0` |
| `min_unemployment_for_entry` | `Float64` | `0.02` |
| `max_firms` | `Int64` | `0` |
| `entry_rate` | `Float64` | `0.015` |
| `min_firm_employees` | `Int64` | `5` |
| `entry_replacement_weight` | `Float64` | `1.0` |
| `entry_expansion_weight` | `Float64` | `0.5` |
| `entry_floor_weight` | `Float64` | `0.05` |
| `exit_relief_private_max` | `Float64` | `1.3` |
| `exit_relief_contractor_max` | `Float64` | `1.45` |
| `exit_relief_deficit_half_saturation` | `Float64` | `0.2` |
| `exit_relief_insolvency_weight` | `Float64` | `0.35` |
| `exit_relief_zero_employee_weight` | `Float64` | `1.0` |
| `exit_relief_micro_weight` | `Float64` | `0.7` |
| `insolvency_recovery_threshold` | `Int64` | `6` |
| `insolvency_recovery_rate` | `Int64` | `2` |

### `ProductivityParams`

- Source hint: `economy.jl:460`

| Field | Type | Default |
|---|---|---|
| `base_growth_rate` | `Float64` | `0.00025` |
| `investment_boost` | `Float64` | `0.001` |
| `max_productivity` | `Float64` | `10.0` |

### `PricingParams`

- Source hint: `economy.jl:478`

| Field | Type | Default |
|---|---|---|
| `min_markup` | `Float64` | `0.1` |
| `max_markup` | `Float64` | `0.35` |
| `target_markup` | `Float64` | `0.28` |
| `markup_adjustment_speed` | `Float64` | `0.004` |
| `markup_reversion_speed` | `Float64` | `0.06` |
| `high_inventory_threshold` | `Float64` | `3.0` |
| `low_inventory_threshold` | `Float64` | `0.5` |
| `price_adjustment_speed_up` | `Float64` | `0.5` |
| `price_adjustment_speed_down` | `Float64` | `0.25` |
| `weak_demand_pressure_threshold` | `Float64` | `1.0` |
| `weak_demand_markup_upshift_floor` | `Float64` | `0.4` |
| `weak_demand_markup_downshift_floor` | `Float64` | `0.55` |
| `weak_demand_price_cut_floor` | `Float64` | `0.5` |

### `JobSearchParams`

- Source hint: `economy.jl:613`

| Field | Type | Default |
|---|---|---|
| `employed_search_prob` | `Float64` | `0.1` |
| `unemployed_search_prob` | `Float64` | `1.0` |
| `search_sample_size` | `Int64` | `3` |
| `quit_threshold` | `Float64` | `0.1` |
| `min_tenure_to_quit` | `Int64` | `3` |
| `wage_posting_adjustment` | `Float64` | `0.005` |
| `target_turnover` | `Float64` | `0.02` |
| `turnover_ema_alpha` | `Float64` | `0.3` |
| `raise_existing_wages` | `Bool` | `true` |
| `existing_wage_catch_up` | `Float64` | `0.3` |

### `StockMarketParams`

- Source hint: `stock_market.jl:40`

| Field | Type | Default |
|---|---|---|
| `base_pe` | `Float64` | `17.0` |
| `earnings_smoothing` | `Float64` | `0.2` |
| `pe_bubble_threshold` | `Float64` | `25.0` |
| `pe_severe_bubble` | `Float64` | `35.0` |
| `growth_bubble_threshold` | `Float64` | `0.15` |
| `bubble_years_trigger` | `Int64` | `3` |
| `crash_prob_base` | `Float64` | `0.02` |
| `crash_prob_severe` | `Float64` | `0.08` |
| `crash_mean` | `Float64` | `-0.35` |
| `crash_std` | `Float64` | `0.1` |
| `crash_floor` | `Float64` | `-0.55` |
| `recovery_years` | `Float64` | `4.0` |
| `wealth_effect_mpc` | `Float64` | `0.03` |
| `wealth_effect_loss_mult` | `Float64` | `1.5` |
| `base_return` | `Float64` | `0.1` |
| `volatility` | `Float64` | `0.04` |
| `pe_adjustment_speed` | `Float64` | `0.1` |
| `speculation_momentum` | `Float64` | `0.0` |
| `momentum_persistence` | `Float64` | `0.8` |
| `earnings_margin_proxy` | `Float64` | `0.1` |

### `HousingMarketParams`

- Source hint: `housing_market.jl:48`

| Field | Type | Default |
|---|---|---|
| `base_appreciation` | `Float64` | `0.045` |
| `appreciation_volatility` | `Float64` | `0.004` |
| `homeownership_rate` | `Float64` | `0.65` |
| `initial_ltv_mean` | `Float64` | `0.8` |
| `initial_ltv_std` | `Float64` | `0.1` |
| `ltv_seasoning_rate` | `Float64` | `0.002` |
| `bubble_growth_threshold` | `Float64` | `0.12` |
| `bubble_years_trigger` | `Int64` | `4` |
| `price_to_income_bubble` | `Float64` | `5.5` |
| `crash_prob_base` | `Float64` | `0.002` |
| `crash_duration_years_min` | `Float64` | `3.0` |
| `crash_duration_years_max` | `Float64` | `5.0` |
| `crash_magnitude_mean` | `Float64` | `-0.2` |
| `crash_magnitude_std` | `Float64` | `0.05` |
| `crash_floor` | `Float64` | `-0.3` |
| `recovery_years` | `Float64` | `5.0` |
| `wealth_effect_mpc` | `Float64` | `0.07` |
| `wealth_effect_loss_mult` | `Float64` | `1.3` |
| `mortgage_rate` | `Float64` | `0.065` |
| `mortgage_term_years` | `Int64` | `30` |
| `foreclosure_months` | `Int64` | `12` |
| `home_purchase_rate` | `Float64` | `0.008` |
| `min_employment_months_to_buy` | `Int64` | `6` |
| `housing_turnover_rate` | `Float64` | `0.004` |
| `base_price_to_income` | `Float64` | `3.0` |
| `min_down_payment_pct` | `Float64` | `0.2` |
| `speculation_momentum` | `Float64` | `0.0` |
| `momentum_persistence` | `Float64` | `0.9` |

### `Main.EconSim.FirmDebtParams`

- Source hint: `economy.jl:579`

| Field | Type | Default |
|---|---|---|
| `max_debt_to_revenue` | `Float64` | `3.0` |
| `principal_repayment_rate` | `Float64` | `0.01` |
| `working_capital_principal_repayment_multiplier` | `Float64` | `1.0` |
| `base_interest_rate` | `Float64` | `0.05` |
| `distress_cash_retention` | `Float64` | `0.8` |
| `insolvency_months` | `Int64` | `6` |
| `distress_cash_threshold` | `Float64` | `0.5` |

### `BankingParams`

- Source hint: `banking_sector.jl:25`

| Field | Type | Default |
|---|---|---|
| `min_capital_ratio` | `Float64` | `0.04` |
| `target_capital_ratio` | `Float64` | `0.1` |
| `stress_capital_ratio` | `Float64` | `0.06` |
| `credit_reduction_rate` | `Float64` | `0.2` |
| `foreclosure_recovery_rate` | `Float64` | `0.6` |
| `firm_default_recovery_rate` | `Float64` | `0.3` |
| `net_interest_margin` | `Float64` | `0.025` |
| `bank_operating_cost_rate` | `Float64` | `0.55` |
| `bank_dividend_payout_rate` | `Float64` | `0.4` |
| `credit_procyclicality` | `Float64` | `0.0` |
| `max_ltv_base` | `Float64` | `0.8` |
| `max_ltv_boom_adjustment` | `Float64` | `0.15` |
| `max_debt_to_revenue_adjustment` | `Float64` | `1.0` |

### `FedParams`

- Source hint: `federal_reserve.jl:25`

| Field | Type | Default |
|---|---|---|
| `normal_rate` | `Float64` | `0.05` |
| `rate_floor` | `Float64` | `0.0` |
| `rate_ceiling` | `Float64` | `0.2` |
| `rate_cut_unemployment_trigger` | `Float64` | `0.06` |
| `rate_cut_stock_trigger` | `Float64` | `-0.2` |
| `rate_cut_housing_trigger` | `Float64` | `-0.1` |
| `rate_cut_increment` | `Float64` | `0.0025` |
| `rate_hike_increment` | `Float64` | `0.0025` |
| `emergency_cut_increment` | `Float64` | `0.0075` |
| `mortgage_spread` | `Float64` | `0.015` |
| `corporate_spread_base` | `Float64` | `0.02` |
| `inflation_target` | `Float64` | `0.02` |
| `neutral_unemployment` | `Float64` | `0.05` |
| `taylor_inflation_weight` | `Float64` | `0.5` |
| `taylor_unemployment_weight` | `Float64` | `0.5` |

### `QEParams`

- Source hint: `federal_reserve.jl:71`

| Field | Type | Default |
|---|---|---|
| `trigger_rate` | `Float64` | `0.0025` |
| `trigger_unemployment` | `Float64` | `0.08` |
| `monthly_purchases` | `Float64` | `17638.0` |
| `max_balance_sheet` | `Float64` | `1.8675e6` |
| `mbs_share` | `Float64` | `0.6` |
| `treasury_share` | `Float64` | `0.4` |
| `taper_unemployment` | `Float64` | `0.065` |
| `taper_rate` | `Float64` | `0.1` |

### `BailoutParams`

- Source hint: `federal_reserve.jl:112`

| Field | Type | Default |
|---|---|---|
| `tier1_threshold` | `Float64` | `0.05` |
| `tier2_threshold` | `Float64` | `0.02` |
| `bailout_trigger_ratio` | `Float64` | `0.04` |
| `tier1_coverage` | `Float64` | `1.0` |
| `tier2_coverage` | `Float64` | `0.8` |
| `tier3_coverage` | `Float64` | `0.0` |
| `forced_merger_enabled` | `Bool` | `true` |
| `merger_sweetener` | `Float64` | `0.2` |
| `homeowner_bailout_enabled` | `Bool` | `false` |
| `hamp_target_dti` | `Float64` | `0.31` |
| `principal_reduction_ltv` | `Float64` | `1.0` |
| `homeowner_bailout_income_cap` | `Float64` | `75000.0` |

### `ForeclosureParams`

- Source hint: `federal_reserve.jl:147`

| Field | Type | Default |
|---|---|---|
| `fire_sale_price_impact` | `Float64` | `0.001` |
| `max_monthly_price_impact` | `Float64` | `0.02` |
| `reo_liquidation_rate` | `Float64` | `0.1` |
| `reo_discount` | `Float64` | `0.35` |

### `StimulusParams`

- Source hint: `fiscal_stimulus.jl:77`

| Field | Type | Default |
|---|---|---|
| `ui_weeks` | `Int64` | `26` |
| `ui_replacement_rate` | `Float64` | `0.5` |
| `ui_payroll_tax_rate` | `Float64` | `0.006` |
| `ui_max_weekly_benefit` | `Float64` | `500.0` |
| `ui_enabled` | `Bool` | `true` |
| `progressive_tax_enabled` | `Bool` | `false` |
| `tax_brackets` | `Vector{Float64}` | `Array(...)` |
| `tax_rates` | `Vector{Float64}` | `Array(...)` |
| `stimulus_unemployment_trigger` | `Float64` | `0.08` |
| `stimulus_gdp_decline_trigger` | `Float64` | `-0.02` |
| `stimulus_cooldown_months` | `Int64` | `24` |
| `stimulus_gdp_share` | `Float64` | `0.05` |
| `stimulus_tax_share` | `Float64` | `0.33` |
| `stimulus_spending_share` | `Float64` | `0.4` |
| `stimulus_safety_net_share` | `Float64` | `0.27` |
| `stimulus_duration_months` | `Int64` | `24` |
| `tax_multiplier` | `Float64` | `0.75` |
| `spending_multiplier` | `Float64` | `1.7` |
| `transfer_multiplier` | `Float64` | `1.5` |
| `enhanced_ui_enabled` | `Bool` | `false` |
| `ui_bonus` | `Float64` | `600.0` |
| `ui_extension_weeks` | `Int64` | `13` |
| `stimulus_check_amount` | `Float64` | `0.0` |
| `stimulus_income_cutoff` | `Float64` | `75000.0` |
| `stimulus_income_phaseout` | `Float64` | `25000.0` |
| `ppp_enabled` | `Bool` | `false` |
| `ppp_months_covered` | `Int64` | `2` |
| `ppp_forgiveness_rate` | `Float64` | `1.0` |
| `ppp_eligibility_threshold` | `Float64` | `500.0` |
| `ppp_headcount_tolerance` | `Float64` | `0.1` |

### `LaborForceParams`

- Source hint: `economy.jl:32`

| Field | Type | Default |
|---|---|---|
| `init_caregiver_rate` | `Float64` | `0.07` |
| `init_discouraged_rate` | `Float64` | `0.03` |
| `employed_to_caregiver` | `Float64` | `0.001` |
| `caregiver_to_unemployed` | `Float64` | `0.012` |
| `unemployed_to_discouraged_base` | `Float64` | `0.04` |
| `unemployed_to_discouraged_6mo` | `Float64` | `0.05` |
| `unemployed_to_discouraged_12mo` | `Float64` | `0.1` |
| `discouraged_to_unemployed_base` | `Float64` | `0.01` |
| `discouraged_to_unemployed_boom` | `Float64` | `0.03` |
| `discouraged_to_unemployed_random` | `Float64` | `0.005` |
| `feasible_lfpr_floor` | `Float64` | `0.45` |
| `feasible_lfpr_floor_emergency` | `Float64` | `0.4` |
| `feasible_lfpr_ceiling` | `Float64` | `0.8` |
| `feasible_u3_ceiling` | `Float64` | `0.3` |
| `feasibility_feedback_gain` | `Float64` | `8.0` |
| `max_layoff_rate` | `Float64` | `0.02` |
| `contractor_layoff_dampening` | `Float64` | `0.7` |

### `FiscalLaborStabilizerParams`

- Source hint: `economy.jl:217`

| Field | Type | Default |
|---|---|---|
| `enabled` | `Bool` | `true` |
| `u3_target` | `Float64` | `0.03` |
| `u3_response_gain` | `Float64` | `0.8` |
| `debt_brake_start` | `Float64` | `0.15` |
| `debt_brake_full` | `Float64` | `0.6` |
| `max_transfer_uplift` | `Float64` | `0.1` |
| `smoothing_months` | `Int64` | `6` |
| `debt_revenue_stabilizer_enabled` | `Bool` | `true` |
| `debt_revenue_start` | `Float64` | `0.55` |
| `debt_revenue_full` | `Float64` | `1.25` |
| `debt_revenue_max_surtax` | `Float64` | `0.6` |
| `debt_revenue_relief_u3_start` | `Float64` | `0.07` |
| `debt_revenue_relief_u3_full` | `Float64` | `0.11` |
| `debt_revenue_relief_floor` | `Float64` | `0.4` |
| `debt_primary_balance_enabled` | `Bool` | `true` |
| `debt_primary_balance_start` | `Float64` | `1.0` |
| `debt_primary_balance_full` | `Float64` | `1.8` |
| `debt_primary_balance_max_cut` | `Float64` | `0.35` |
| `debt_primary_balance_u3_relief_start` | `Float64` | `0.07` |
| `debt_primary_balance_u3_relief_full` | `Float64` | `0.12` |
| `debt_primary_balance_u3_relief_floor` | `Float64` | `0.4` |
| `debt_stock_levy_enabled` | `Bool` | `false` |
| `debt_stock_levy_start` | `Float64` | `1.1` |
| `debt_stock_levy_full` | `Float64` | `2.2` |
| `debt_stock_levy_max_rate` | `Float64` | `0.015` |
| `debt_stock_levy_u3_relief_start` | `Float64` | `0.07` |
| `debt_stock_levy_u3_relief_full` | `Float64` | `0.12` |
| `debt_stock_levy_u3_relief_floor` | `Float64` | `0.3` |
| `debt_surplus_target_enabled` | `Bool` | `false` |
| `debt_surplus_target_start` | `Float64` | `1.0` |
| `debt_surplus_target_full` | `Float64` | `1.9` |
| `debt_surplus_target_max_annual_gdp_share` | `Float64` | `0.04` |
| `debt_surplus_target_u3_relief_start` | `Float64` | `0.07` |
| `debt_surplus_target_u3_relief_full` | `Float64` | `0.12` |
| `debt_surplus_target_u3_relief_floor` | `Float64` | `0.2` |

### `TransferParams`

- Source hint: `economy.jl:185`

| Field | Type | Default |
|---|---|---|
| `eitc_enabled` | `Bool` | `true` |
| `eitc_income_threshold` | `Float64` | `0.8` |
| `eitc_max_benefit_rate` | `Float64` | `0.15` |
| `eitc_phase_out_start` | `Float64` | `0.4` |
| `eitc_phase_out_rate` | `Float64` | `0.2` |
| `eitc_phase_in_rate` | `Float64` | `0.3` |
| `snap_enabled` | `Bool` | `true` |
| `snap_income_threshold` | `Float64` | `0.5` |
| `snap_max_benefit` | `Float64` | `0.08` |
| `snap_benefit_reduction_rate` | `Float64` | `0.3` |
| `snap_recession_multiplier` | `Float64` | `0.15` |
| `snap_baseline_unemployment` | `Float64` | `0.05` |
| `medicaid_enabled` | `Bool` | `true` |
| `medicaid_income_threshold` | `Float64` | `0.55` |
| `medicaid_consumption_boost` | `Float64` | `0.05` |

### `NonprofitParams`

- Source hint: `economy.jl:164`

| Field | Type | Default |
|---|---|---|
| `overhead_multiplier` | `Float64` | `1.3` |
| `grant_coverage_rate` | `Float64` | `0.6` |
| `donation_rate` | `Float64` | `0.015` |
| `donation_safety_cap` | `Float64` | `0.05` |
| `tithe_rate` | `Float64` | `0.035` |
| `fee_coverage_rate` | `Float64` | `0.25` |
| `transfer_bottom_pct` | `Float64` | `0.5` |

