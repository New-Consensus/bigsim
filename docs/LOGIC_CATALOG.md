# Model Logic Catalog (Phase 6: Initial Pass)

This catalog maps major behavioral rules to their function paths, controlling parameters, and expected macro effects.
Use it to decide whether a realism mismatch is likely a parameter issue or a logic issue.

## Step-Phase Backbone

| Step Phase | Function Path | Primary Control Surface | Macro Role |
|---|---|---|---|
| 1-2b Banking | `src/econsim/step_phases.jl::banking_phase!` | `banking.*`, `fed.*` | Resets income, applies deposit income, and transmits policy rates into firm borrowing costs. |
| 3-5f Production | `src/econsim/step_phases.jl::production_phase!` | `credit.*`, `investment.*`, `productivity.*`, `pricing.*`, `inventory.*`, `job_search.*` | Determines credit availability, output, pricing pressure, and near-term labor demand. |
| 6-7b Wage/Labor | `src/econsim/step_phases.jl::wage_and_labor_phase!` | `wage.*`, `labor_force.*` | Sets wage pressure, matching frictions, layoffs/hiring pace, and labor-force participation transitions. |
| 8-9a3 Fiscal | `src/econsim/step_phases.jl::fiscal_phase!` | `economy.sector_params.*`, `transfer.*`, `nonprofit.*` | Controls tax drain, transfer support, and government-flow demand injection channels. |
| 9b-12 Housing/Goods | `src/econsim/step_phases.jl::housing_and_goods_phase!` | `housing_market.*`, `market.*`, `inventory.*`, `economy.sector_params.*` | Couples housing wealth/rent and goods demand clearing into firm revenue and inventory cycles. |
| 13-14 Profit/Investment | `src/econsim/step_phases.jl::profit_and_investment_phase!` | `investment.*`, `firm_debt.*`, `stock_market.*`, `firm_dynamics.*`, `banking.*` | Converts revenue into solvency, dividends, investment, credit-cycle state, entry/exit dynamics. |
| 15-17 Stabilizer/Accounting | `src/econsim/step_phases.jl::stabilizer_and_accounting_phase!` | `stimulus.*`, `fed.*`, `qe.*`, `bailout.*`, `foreclosure.*` | Applies automatic stabilizers, updates Fed actions, and closes fiscal/financial accounting loop. |

## Labor Rules

| Rule | Function Path | Controlling Params | Expected Macro Effect |
|---|---|---|---|
| Wage pressure from slack/tight labor | `src/econsim/dynamics/wage_dynamics.jl::update_firm_wages!` | `wage.wage_adjustment_speed`, `wage.max_wage_increase`, `wage.max_wage_decrease`, `wage.downward_stickiness` | Faster upward adjustment raises inflation and labor share; stronger downward adjustment improves margin recovery in slumps. |
| COLA institutional floor | `src/econsim/step_phases.jl::wage_and_labor_phase!` | `wage.target_cola_monthly`, `wage.cola_*` | Higher COLA stabilizes nominal demand but can compress margins when productivity lags. |
| Reservation wage decay | `src/econsim/dynamics/wage_dynamics.jl::update_reservation_wages!` | `wage.reservation_premium`, `wage.reservation_decay_rate`, `wage.min_wage` | Slower decay increases wage stickiness and can lengthen unemployment spells. |
| Demand-targeted staffing | `src/econsim/markets/labor_market.jl::calculate_target_employees` | `economy.output_buffer`, firm-state signals | Higher buffers increase target employment and output volatility in booms. |
| Layoff throttling | `src/econsim/markets/labor_market.jl::process_layoffs!` | `labor_force.max_layoff_rate`, `labor_force.contractor_layoff_dampening` | Lower layoff cap dampens unemployment spikes but can slow reallocation. |
| Hiring frictions and caps | `src/econsim/markets/labor_market.jl::process_hiring!` | Hiring-cap logic + reservation wage tests (via `wage.*`) | Stronger frictions preserve frictional unemployment floor and reduce wage spirals. |
| Labor-force participation transitions | `src/econsim/step.jl::process_labor_transitions!` | `labor_force.*` transition probabilities | Higher discouraged-worker flows lower measured U-3 and weaken demand potential. |

## Goods and Demand Rules

| Rule | Function Path | Controlling Params | Expected Macro Effect |
|---|---|---|---|
| Household desired consumption | `src/econsim/markets/goods_market.jl::calculate_desired_consumption` | `market.consumption_floor_pct`, `market.wealth_draw_rate`, `market.mpc_investment_floor`, `market.mpc_investment_offset` | Higher floor/draw supports demand in recessions, with inflation/margin tradeoff. |
| Price elasticity scaling | `src/econsim/markets/goods_market.jl::clear_goods_market!` | `market.demand_price_elasticity` | More negative elasticity dampens inflation bursts and smooths quantity swings. |
| Price-based demand allocation | `src/econsim/markets/goods_market.jl::allocate_demand_by_price!` | `market.price_sensitivity` | Higher sensitivity intensifies price competition and can reduce markup persistence. |
| Rationing threshold regime switch | `src/econsim/markets/goods_market.jl::clear_goods_market!` | `market.rationing_threshold` | Lower threshold moves economy into rationing sooner during shortages. |
| Inventory replenishment dynamics | `src/econsim/step_phases.jl::production_phase!` + `src/econsim/dynamics/inventory_dynamics.jl` | `inventory.target_months`, `inventory.replenishment_speed`, `inventory.production_buffer`, `inventory.min_demand_fraction` | Higher targets/buffers raise inventory cushions and reduce stockout volatility at cost of working-capital needs. |

## Credit and Investment Rules

| Rule | Function Path | Controlling Params | Expected Macro Effect |
|---|---|---|---|
| Working-capital lending | `src/econsim/credit.jl::process_loan_requests!` | `credit.max_loan_to_value`, `credit.max_single_loan` | Easier lending reduces liquidity-driven layoffs/exit risk, but increases leverage. |
| Loan servicing pressure | `src/econsim/credit.jl::process_loan_payments!` | Commercial-bank lending rate path (Fed + spreads) | Higher debt-service burden increases distress/default probability. |
| Investment trigger logic | `src/econsim/dynamics/investment.jl::should_invest` | `investment.profit_threshold`, `investment.capacity_gap_threshold`, `investment.capital_productivity` | Lower thresholds increase capex frequency and medium-run capacity growth. |
| Investment financing mix | `src/econsim/dynamics/investment.jl::calculate_financing` | `investment.internal_finance_rate`, `investment.max_leverage` | Higher leverage ceiling supports expansion but can amplify downturn insolvency. |
| Capital accumulation and depreciation | `src/econsim/dynamics/investment.jl::run_investment_phase!` | `investment.investment_rate`, `investment.depreciation_rate`, `investment.capital_cost_base` | More net investment raises productivity/capacity; high depreciation erodes growth. |
| Credit-cycle procyclicality | `src/econsim/step_phases.jl::profit_and_investment_phase!` (`update_credit_cycle!`) | `banking.credit_procyclicality`, `banking.max_ltv_base` | Higher procyclicality amplifies boom-bust credit expansion/contraction. |

## Housing Rules

| Rule | Function Path | Controlling Params | Expected Macro Effect |
|---|---|---|---|
| Price index and bubble/crash dynamics | `src/econsim/types/housing_market.jl::update_housing_market!` | `housing_market.base_appreciation`, `housing_market.bubble_*`, `housing_market.crash_*`, `housing_market.speculation_momentum` | Higher momentum/lower crash thresholds increases boom amplitude and foreclosure risk. |
| Mortgage burden and delinquency | `src/econsim/types/housing_market.jl::process_mortgage_payment!` | `housing_market.mortgage_rate`, `housing_market.foreclosure_months` | Higher rate or tighter foreclosure window increases delinquency-to-foreclosure conversion. |
| Renter-to-owner flow | `src/econsim/types/housing_market.jl::process_home_purchases!` | `housing_market.home_purchase_rate`, `housing_market.homeownership_rate`, `housing_market.min_employment_months_to_buy`, `housing_market.base_price_to_income` | Higher purchase flow lifts ownership and mortgage creation; can raise fragility if credit loosens too far. |
| Mortgage-pool refresh | `src/econsim/types/housing_market.jl::process_housing_turnover!` | `housing_market.housing_turnover_rate` | Higher turnover prevents mortgage-stock decay and supports bank asset continuity. |
| Housing wealth effect on demand | `src/econsim/types/housing_market.jl::calculate_housing_wealth_effect` | `housing_market.wealth_effect_mpc`, `housing_market.wealth_effect_loss_mult` | Stronger wealth effects increase consumption cyclicality and crash transmission. |

## Fiscal and Transfer Rules

| Rule | Function Path | Controlling Params | Expected Macro Effect |
|---|---|---|---|
| Government flow allocation | `src/econsim/step_phases.jl::fiscal_phase!` | `economy.sector_params.govt_*_share` | Shifts demand transmission between payroll, grants, contracts, and transfers. |
| Contractor stimulus channel | `src/econsim/step_phases.jl::housing_and_goods_phase!` | `economy.sector_params.contract_stimulus_threshold`, `economy.sector_params.contract_stimulus_cap`, `economy.sector_params.contract_smoothing_weight` | Stronger contract stimulus supports employment during high unemployment. |
| Means-tested transfer programs | `src/econsim/step.jl::process_government_transfers!` | `transfer.eitc_*`, `transfer.snap_*`, `transfer.medicaid_*` | Stronger transfers raise lower-income consumption floor and recession resilience. |
| UI automatic stabilizer | `src/econsim/step_phases.jl::stabilizer_and_accounting_phase!` | `stimulus.ui_enabled`, `stimulus.ui_replacement_rate`, `stimulus.ui_weeks`, `stimulus.ui_payroll_tax_rate` | More generous UI stabilizes demand but can increase fiscal burden during long slumps. |
| Discretionary checks/PPP | `src/econsim/step_phases.jl::stabilizer_and_accounting_phase!` | `stimulus.stimulus_check_amount`, `stimulus.enhanced_ui_*`, `stimulus.ppp_*` | Larger discretionary support offsets deep demand collapses at debt-cost tradeoff. |

## Fed and Financial Backstop Rules

| Rule | Function Path | Controlling Params | Expected Macro Effect |
|---|---|---|---|
| Taylor + emergency rate policy | `src/econsim/types/federal_reserve.jl::update_fed_rate!` | `fed.normal_rate`, `fed.rate_floor`, `fed.rate_cut_*`, `fed.rate_hike_increment`, `fed.emergency_cut_increment`, `fed.inflation_target`, `fed.neutral_unemployment` | Faster/larger cuts support credit and activity in crises; slow cuts can deepen downturns. |
| Mortgage/corporate rate pass-through | `src/econsim/types/federal_reserve.jl::get_mortgage_rate`, `src/econsim/types/federal_reserve.jl::get_corporate_rate` | `fed.mortgage_spread`, `fed.corporate_spread_base` | Wider spreads tighten private credit for same policy rate. |
| QE activation/taper | `src/econsim/types/federal_reserve.jl::update_qe_state!`, `src/econsim/types/federal_reserve.jl::execute_qe_purchases!` | `qe.trigger_rate`, `qe.trigger_unemployment`, `qe.monthly_purchases`, `qe.max_balance_sheet`, `qe.taper_*` | Stronger QE improves bank balance sheets/liquidity and can support asset prices. |
| Bank recap and failure handling | `src/econsim/types/federal_reserve.jl::process_bank_bailouts!` | `bailout.tier*_threshold`, `bailout.tier*_coverage`, banking capital targets | More aggressive recap reduces credit crunch duration but increases fiscal exposure. |
| Foreclosure fire-sale loop | `src/econsim/types/federal_reserve.jl::apply_fire_sale_impact!` | `foreclosure.fire_sale_price_impact`, `foreclosure.max_monthly_price_impact` | Stronger fire-sale channel increases housing-bust persistence and banking losses. |

## Scenario Event Hooks (YAML Regimes)

| Rule | Function Path | Control Surface | Expected Macro Effect |
|---|---|---|---|
| Scheduled override layering | `scripts/scenarios/run_regime_scenario.jl::deep_merge!` + `resolve_runtime` | Regime `events[].overrides` (same schema as runtime YAML) | Allows step-timed policy shifts without adding new hardcoded preset architecture. |
| AI disruption event patching | `scripts/scenarios/run_regime_scenario.jl::patch_struct` | Regime `events[].ai_disruption` | Injects explicit scenario shocks (for example post-year-40) without brute-forcing outcomes. |

## Practical Diagnosis Rule

- If target metrics move in the expected direction when a mapped parameter moves, stay in parameter space.
- If mapped parameters cannot produce expected directional response across seeds, escalate to logic review at the listed function path.
