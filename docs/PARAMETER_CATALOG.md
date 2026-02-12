# Parameter Catalog

Every tunable control in the model, organized by domain. Parameters in **bold** are currently hardcoded in behavioral code and should be extracted to structs.

**Status key:**
- ✅ In struct (configurable via presets)
- ⚠️ Hardcoded (hidden in behavioral code — extraction needed)
- 📌 Const (module-level constant)

---

## Macro / Economy

| ID | Name | Value | Status | Location | Description |
|----|------|-------|--------|----------|-------------|
| macro.n_households | Household Count | 1000 | ✅ | EconomyParams | Number of households |
| macro.n_firms | Firm Count | 80 | ✅ | EconomyParams | Number of firms |
| macro.base_wage | Base Wage | 10.0 | ✅ | EconomyParams | Starting wage level |
| macro.base_productivity | Base Productivity | 1.0 | ✅ | EconomyParams | Output per worker |
| macro.initial_wealth | Initial Wealth | 100.0 | ✅ | EconomyParams | Mean household wealth |
| macro.wealth_inequality | Wealth Inequality | 0.5 | ✅ | EconomyParams | Std dev of log-normal wealth |
| macro.output_buffer | Output Buffer | 0.2 | ✅ | EconomyParams | Extra production beyond demand |

## Initialization

| ID | Name | Value | Status | Location | Description |
|----|------|-------|--------|----------|-------------|
| init.employment_rate | Init Employment Rate | 0.93 | ✅ | EconomyParams | Starting employment rate |
| init.inventory_months | Init Inventory | 2.9 | ✅ | EconomyParams | Initial inventory months |
| init.debt_multiplier | Init Govt Debt | 7.0 | ✅ | EconomyParams | Initial govt debt × monthly GDP |
| init.loan_fraction | Init Loan Fraction | 0.40 | ✅ | EconomyParams | Fraction of firms with loans |
| init.loan_months | Init Loan Size | 3.0 | ✅ | EconomyParams | Loan size in months of wages |
| init.retained_earnings | Init Retained Earnings | 1.5 | ✅ | EconomyParams | RE × firm cash |
| init.borrower_cash | Init Borrower Cash | 1.0 | ✅ | EconomyParams | Cash multiplier for borrowers |
| init.firm_cash | Init Firm Cash | 800.0 | ✅ | EconomyParams | Starting cash per firm |

## Labor / Wages

| ID | Name | Value | Status | Location | Description |
|----|------|-------|--------|----------|-------------|
| labor.wage_adjustment_speed | Wage Adjustment Speed | 0.02 | ✅ | WageParams | Max wage adjustment per period |
| labor.max_wage_increase | Max Wage Increase | 0.003/mo | ✅ | WageParams | Cap on monthly wage increases |
| labor.max_wage_decrease | Max Wage Decrease | 0.005/mo | ✅ | WageParams | Cap on monthly wage decreases |
| labor.downward_stickiness | Downward Stickiness | 0.5 | ✅ | WageParams | Wages fall this fraction slower |
| labor.reservation_premium | Reservation Premium | 1.05 | ✅ | WageParams | Workers want this premium |
| labor.reservation_decay | Reservation Decay | 0.02 | ✅ | WageParams | Monthly reservation wage decay |
| labor.max_layoff_rate | Max Layoff Rate | 0.02 | ✅ | LaborForceParams | Max fraction of workforce laid off per month |
| labor.contractor_layoff_dampening | Layoff Dampening (contractor) | 0.70 | ✅ | LaborForceParams | Govt contractors fire at 70% of max rate |
| labor.cola_rate | COLA Rate | 0.003/mo (3.6%/yr) | ✅ | WageParams | Institutional cost-of-living adjustment |
| labor.cola_high_unemp_threshold | COLA High Unemp Cutoff | 0.10 | ✅ | WageParams | Above this unemployment, COLA drops to 30% |
| labor.cola_slack_multiplier | COLA Slack Multiplier | 0.30 | ✅ | WageParams | COLA multiplier in severe slack |
| labor.cola_mid_unemp_threshold | COLA Mid Unemp Cutoff | 0.06 | ✅ | WageParams | COLA starts reducing above this |
| labor.cola_margin_gate | COLA Margin Gate | 0.10 | ✅ | WageParams | Full COLA at 10%+ margin, partial below |

## Firms / Pricing

| ID | Name | Value | Status | Location | Description |
|----|------|-------|--------|----------|-------------|
| firm.base_markup | Base Markup | 0.35 | ✅ | EconomyParams | Initial firm markup (35%) |
| firm.min_markup | Min Markup | 0.15 | ✅ | PricingParams | Floor for markup |
| firm.max_markup | Max Markup | 0.50 | ✅ | PricingParams | Ceiling for markup |
| firm.target_markup | Target Markup | 0.35 | ✅ | PricingParams | Mean-reversion anchor |
| firm.markup_adjustment_speed | Markup Adjustment | 0.002 | ✅ | PricingParams | Per-period markup change from inventory |
| firm.markup_reversion_speed | Markup Reversion | 0.10 | ✅ | PricingParams | Speed of reversion to target |
| firm.high_inventory_threshold | High Inventory | 3.0 mo | ✅ | PricingParams | Cut prices above this |
| firm.low_inventory_threshold | Low Inventory | 0.5 mo | ✅ | PricingParams | Raise prices below this |
| firm.price_adjustment_speed_up | Price Adj Speed (up) | 0.50 | ✅ | PricingParams | Fast repricing upward (50% per period) |
| firm.price_adjustment_speed_down | Price Adj Speed (down) | 0.25 | ✅ | PricingParams | Sticky downward (25% per period, menu costs) |
| firm.depreciation_cost_fraction | Depreciation Cost Fraction | 0.12 | ✅ | InvestmentParams | Capital cost as fraction of wage (depreciation charge) |
| firm.replenishment_speed | Inventory Replenishment | 0.30 | ✅ | InventoryParams | Rebuild inventory at 30% of gap per period |
| firm.production_buffer | Production Buffer | 0.05 | ✅ | InventoryParams | 5% buffer above expected demand |
| firm.min_demand_fraction | Min Demand Production | 0.50 | ✅ | InventoryParams | Don't produce below 50% of expected demand |

## Firm Dynamics (Entry/Exit)

| ID | Name | Value | Status | Location | Description |
|----|------|-------|--------|----------|-------------|
| dynamics.entry_profit_threshold | Entry Profit Threshold | 0.08 | ✅ | FirmDynamicsParams | Industry profit rate to attract entry |
| dynamics.exit_loss_months | Exit Loss Months | 6 | ✅ | FirmDynamicsParams | Months of losses before exit |
| dynamics.min_entry_credit | Min Entry Credit | 5000.0 | ✅ | FirmDynamicsParams | Minimum credit for new firm |
| dynamics.startup_capital | Startup Capital | 500.0 | ✅ | FirmDynamicsParams | Initial capital for new firm |
| dynamics.startup_cash | Startup Cash | 1000.0 | ✅ | FirmDynamicsParams | Initial cash for new firm |
| dynamics.min_unemployment_for_entry | Min Unemp for Entry | 0.03 | ✅ | FirmDynamicsParams | Need labor available |
| dynamics.max_firms | Max Firms | 200 | ✅ | FirmDynamicsParams | Cap on number of firms |
| dynamics.entry_rate | Entry Rate | 0.02 | ✅ | FirmDynamicsParams | Max new firms per period |
| dynamics.min_firm_employees | Min Employees | 12 | ✅ | FirmDynamicsParams | Minimum firm size |
| dynamics.insolvency_recovery_threshold | Insolvency Recovery Thresh | 6 | ✅ | FirmDynamicsParams | Above this, recovery is gradual |
| dynamics.insolvency_recovery_rate | Insolvency Recovery Rate | 2 | ✅ | FirmDynamicsParams | Months reduced per period during recovery |

## Investment / Dividends

| ID | Name | Value | Status | Location | Description |
|----|------|-------|--------|----------|-------------|
| invest.profit_threshold | Investment Profit Threshold | 0.02 | ✅ | InvestmentParams | Min profit to invest |
| invest.capacity_gap_threshold | Capacity Gap Threshold | 0.75 | ✅ | InvestmentParams | Utilization trigger |
| invest.investment_rate | Investment Rate | 0.12 | ✅ | InvestmentParams | Fill 12% of gap per period |
| invest.depreciation_rate | Depreciation Rate | 0.010 | ✅ | InvestmentParams | 1%/mo ≈ 11%/yr |
| invest.capital_productivity | Capital Productivity | 0.5 | ✅ | InvestmentParams | Output per capital unit |
| invest.max_leverage | Max Leverage | 0.8 | ✅ | InvestmentParams | Max debt/equity |
| invest.internal_finance_rate | Internal Finance | 0.20 | ✅ | InvestmentParams | Fraction from retained earnings |
| invest.dividend_rate | Dividend Rate | 0.40 | ✅ | InvestmentParams | Profits → dividends (40%) |

## Consumption / Goods Market

| ID | Name | Value | Status | Location | Description |
|----|------|-------|--------|----------|-------------|
| consumption.price_sensitivity | Price Sensitivity | 2.0 | ✅ | MarketParams | β in logit demand |
| consumption.rationing_threshold | Rationing Threshold | 1.01 | ✅ | MarketParams | Demand/supply for rationing |
| consumption.demand_price_elasticity | Demand Price Elasticity | -0.5 | ✅ | MarketParams | Price elasticity of demand; 10% price rise → ~5% demand drop |
| consumption.floor_pct | Consumption Floor | 0.30 | ✅ | MarketParams | Min consumption = 30% of avg wage |
| consumption.wealth_draw_rate | Wealth Draw Rate | 0.08 | ✅ | MarketParams | Monthly wealth drawdown for consumption |
| consumption.mpc_investment_floor | MPC Investment Floor | 0.30 | ✅ | MarketParams | Floor for MPC on investment income |
| consumption.mpc_investment_offset | MPC Investment Offset | 0.25 | ✅ | MarketParams | MPC on investment = max(floor, h.mpc - this) |

## Housing

| ID | Name | Value | Status | Location | Description |
|----|------|-------|--------|----------|-------------|
| housing.operating_costs_rate | Operating Cost Rate | 0.80 | ✅ | HousingParams | Rent → firm recirculation (80%) |
| housing.base_appreciation | Base Appreciation | 0.05/yr | ✅ (preset) | HousingMarketParams | Normal housing price growth |
| housing.bubble_growth_threshold | Bubble Growth Threshold | 0.08/yr | ✅ (preset) | HousingMarketParams | Growth rate = bubble |
| housing.crash_prob_base | Housing Crash Prob | 0.004/mo | ✅ (preset) | HousingMarketParams | Monthly crash probability |
| housing.speculation_momentum | Housing Momentum | 0.05 | ✅ (preset) | HousingMarketParams | FOMO coefficient |
| housing.home_purchase_rate | Home Purchase Rate | 0.008 | ✅ | HousingMarketParams | Base fraction of eligible renters buying per month (BUG-002 fix) |
| housing.min_employment_months_to_buy | Min Employment Months | 6 | ✅ | HousingMarketParams | Job stability requirement for home buying |
| housing.housing_turnover_rate | Housing Turnover Rate | 0.004/mo | ✅ | HousingMarketParams | Monthly sell-and-rebuy rate (~5%/yr) |
| housing.base_price_to_income | Price-to-Income | 3.0 | ✅ | HousingMarketParams | Home price as multiple of annual income |
| housing.min_down_payment_pct | Min Down Payment | 0.20 | ✅ | HousingMarketParams | Minimum 20% down payment |

## Financial / Stock Market

| ID | Name | Value | Status | Location | Description |
|----|------|-------|--------|----------|-------------|
| stock.base_pe | Base P/E | 17.0 | ✅ (preset) | StockMarketParams | Mean-reversion P/E |
| stock.pe_bubble_threshold | Bubble P/E | 23.0 | ✅ (preset) | StockMarketParams | P/E above this = bubble |
| stock.pe_severe_bubble | Severe Bubble P/E | 32.0 | ✅ (preset) | StockMarketParams | Severe bubble territory |
| stock.crash_prob_base | Crash Prob (base) | 0.03/mo | ✅ (preset) | StockMarketParams | Monthly crash probability |
| stock.crash_prob_severe | Crash Prob (severe) | 0.10/mo | ✅ (preset) | StockMarketParams | Monthly severe crash prob |
| stock.crash_mean | Crash Magnitude | -0.40 | ✅ (preset) | StockMarketParams | Average crash size |
| stock.speculation_momentum | Stock Momentum | 0.25 | ✅ (preset) | StockMarketParams | FOMO coefficient |
| stock.momentum_persistence | Momentum Persistence | 0.95 | ✅ (preset) | StockMarketParams | How sticky momentum is |
| stock.volatility | Volatility | 0.05 | ✅ (preset) | StockMarketParams | Monthly std dev |
| stock.pe_adjustment_speed | P/E Adjustment | 0.15 | ✅ (preset) | StockMarketParams | P/E tracking speed |

## Banking / Credit

| ID | Name | Value | Status | Location | Description |
|----|------|-------|--------|----------|-------------|
| banking.min_capital_ratio | Min Capital Ratio | 0.04 | ✅ (preset) | BankingParams | Insolvency threshold |
| banking.target_capital_ratio | Target Capital Ratio | 0.10 | ✅ (preset) | BankingParams | Healthy target |
| banking.credit_procyclicality | Credit Procyclicality | 0.30 | ✅ (preset) | BankingParams | How much banks loosen in booms |
| banking.max_ltv_base | Max LTV (base) | 0.80 | ✅ (preset) | BankingParams | Normal max loan-to-value |
| banking.max_ltv_boom_adjustment | LTV Boom Adjustment | 0.15 | ✅ (preset) | BankingParams | LTV can rise to 95% in booms |
| banking.net_interest_margin | Net Interest Margin | 0.025 | ✅ | BankingParams | Annual NIM on loan portfolio (2.5%) |
| banking.bank_operating_cost_rate | Operating Cost Rate | 0.55 | ✅ | BankingParams | Fraction of gross NIM as operating expenses (recirculated as HH income) |
| banking.bank_dividend_payout_rate | Dividend Payout Rate | 0.40 | ✅ | BankingParams | Fraction of net income as dividends (unused — capital-ratio-targeting used instead) |
| banking.stress_capital_ratio | Stress Capital Ratio | 0.06 | ✅ | BankingParams | Below this, bank reduces lending |
| banking.credit_reduction_rate | Credit Reduction Rate | 0.20 | ✅ | BankingParams | Lending reduction per 1% below target |
| banking.foreclosure_recovery_rate | Foreclosure Recovery | 0.60 | ✅ | BankingParams | Recovery on foreclosed mortgages |
| banking.firm_default_recovery_rate | Firm Default Recovery | 0.30 | ✅ | BankingParams | Recovery on firm defaults |
| banking.min_capital_ratio_step | Min Capital Ratio (step) | 0.10 | ✅ | BankingParams.target_capital_ratio | Target capital ratio used in bailout logic |

## Federal Reserve / Monetary Policy

| ID | Name | Value | Status | Location | Description |
|----|------|-------|--------|----------|-------------|
| fed.normal_rate | Normal Rate | 0.04 | ✅ (preset) | FedParams | Normal Fed funds rate |
| fed.rate_floor | Rate Floor | 0.0 | ✅ | FedParams | Zero lower bound |
| fed.rate_ceiling | Rate Ceiling | 0.20 | ✅ | FedParams | Volcker-era ceiling |
| fed.rate_cut_unemp_trigger | Unemployment Trigger | 0.08 | ✅ (preset) | FedParams | Cut rates above this |
| fed.rate_cut_stock_trigger | Stock Trigger | -0.20 | ✅ (preset) | FedParams | Cut on 20% stock decline |
| fed.rate_cut_housing_trigger | Housing Trigger | -0.10 | ✅ | FedParams | Cut on 10% housing decline |
| fed.rate_cut_increment | Rate Cut Size | 0.005 | ✅ (preset) | FedParams | 50bp cuts |
| fed.rate_hike_increment | Rate Hike Size | 0.0025 | ✅ (preset) | FedParams | 25bp hikes |
| fed.emergency_cut_increment | Emergency Cut | 0.01 | ✅ (preset) | FedParams | 100bp emergency cuts |
| fed.mortgage_spread | Mortgage Spread | 0.015 | ✅ (preset) | FedParams | Mortgages = fed + 1.5% |
| fed.corporate_spread_base | Corporate Spread | 0.02 | ✅ | FedParams | Corporate = fed + 2% |
| fed.inflation_target | Inflation Target | 0.02 | ✅ | FedParams | 2% target |
| fed.neutral_unemployment | Neutral Unemployment | 0.05 | ✅ | FedParams | Natural rate |
| fed.crisis_exit_months | Crisis Exit Months | 12 | ✅ | federal_reserve.jl | Consecutive normal months to exit crisis |
| fed.crisis_hike_start_months | Crisis Hike Start | 6 | ⚠️ | federal_reserve.jl:361 | Normal months before hiking during crisis |

## QE

| ID | Name | Value | Status | Location | Description |
|----|------|-------|--------|----------|-------------|
| qe.trigger_rate | QE Trigger Rate | 0.005 | ✅ (preset) | QEParams | Start QE at 0.5% |
| qe.monthly_purchases | Monthly Purchases | 100.0 | ✅ (preset) | QEParams | $100B/month |
| qe.max_balance_sheet | Max Balance Sheet | 10000.0 | ✅ (preset) | QEParams | $10T ceiling |
| qe.mbs_share | MBS Share | 0.60 | ✅ (preset) | QEParams | 60% of QE in MBS |

## Government / Fiscal

| ID | Name | Value | Status | Location | Description |
|----|------|-------|--------|----------|-------------|
| fiscal.income_tax_rate | Income Tax Rate | 0.22 | ✅ | Government | Effective flat rate (federal 12% + FICA 7.65% + state ~3%) |
| fiscal.corporate_tax_rate | Corporate Tax Rate | 0.12 | ✅ | Government | Effective corporate rate after deductions |
| fiscal.investment_tax_rate | Investment Tax Rate | 0.10 | ✅ | Government | Tax on dividends/capital gains |
| fiscal.base_spending | Base Spending | 0.17 | ✅ | Government | Baseline govt purchases as fraction of potential GDP |
| fiscal.target_unemployment | Target Unemployment | 0.05 | ✅ | Government | Natural rate target |
| fiscal.spending_response | Spending Response | 8.0 | ✅ | Government | Countercyclical multiplier per pp above target |
| fiscal.spending_multiplier_cap | Spending Multiplier Cap | 2.0 | ✅ | Government | Max spending multiplier during recession |
| fiscal.surplus_spending_response | Surplus Response | 5.0 | ✅ | Government | Spending reduction per pp below target unemployment |
| fiscal.surplus_spending_floor | Surplus Floor | 0.70 | ✅ | Government | Min spending as fraction of base during booms |
| fiscal.fiscal_space_threshold | Fiscal Space Threshold | 0.80 | ✅ | Government | Dampen counter-cyclical bonus above this debt/GDP |
| fiscal.fiscal_space_rate | Fiscal Space Rate | 0.50 | ✅ | Government | Rate of dampening per unit above threshold |
| fiscal.fiscal_space_floor | Fiscal Space Floor | 0.40 | ✅ | Government | Min fiscal space (40% of bonus preserved) |
| fiscal.fiscal_mild_threshold | Mild Consolidation | 0.60 | ✅ | Government | Debt/GDP ratio for mild spending cuts |
| fiscal.fiscal_moderate_threshold | Moderate Consolidation | 1.00 | ✅ | Government | Debt/GDP for moderate cuts |
| fiscal.fiscal_strong_threshold | Strong Consolidation | 1.50 | ✅ | Government | Debt/GDP for strong cuts |
| fiscal.severe_stress_threshold | Severe Stress | 1.50 | ✅ | Government | Debt/GDP for 10% spending reduction |
| fiscal.sovereign_crisis_threshold | Sovereign Crisis | 1.80 | ✅ | Government | Debt/GDP for near-balanced budget |
| fiscal.post_warmup_debt_ratio | Post-Warmup Debt | 0.20 | ✅ | Government | Reset debt to 20% of annual GDP after warmup |
| fiscal.contract_stimulus_threshold | Contract Stimulus Threshold | 0.06 | ✅ | SectorParams | Unemployment above this → more contracting |
| fiscal.govt_cash_cap_months | Govt Cash Cap | 3.0 | ✅ | SectorParams | Max govt firm cash in months of wages |
| fiscal.contract_smoothing_weight | Contract Smoothing | 0.85 | ✅ | SectorParams | Weight on previous revenue (15% new) |
| fiscal.contract_revenue_cap | Contract Revenue Cap | 1.5 | ✅ | SectorParams | Max contract rev as multiple of avg private |
| fiscal.contract_stimulus_cap | Contract Stimulus Cap | 1.3 | ✅ | SectorParams | Max contract multiplier during high unemp |

## Nonprofit / Religious

| ID | Name | Value | Status | Location | Description |
|----|------|-------|--------|----------|-------------|
| nonprofit.overhead_multiplier | Overhead Multiplier | 1.3 | ✅ | NonprofitParams | Operating costs = wage_bill × this |
| nonprofit.grant_coverage_rate | Grant Coverage Rate | 0.60 | ✅ | NonprofitParams | Grants cover 60% of nonprofit costs |
| nonprofit.donation_rate | Donation Rate | 0.015 | ✅ | NonprofitParams | Employed HH donate 1.5% of income |
| nonprofit.donation_safety_cap | Donation Safety Cap | 0.05 | ✅ | NonprofitParams | Max donation as fraction of wealth |
| nonprofit.tithe_rate | Tithe Rate | 0.035 | ✅ | NonprofitParams | Religious tithing (3.5% of income) |
| nonprofit.fee_coverage_rate | Fee Coverage Rate | 0.25 | ✅ | NonprofitParams | Fees cover 25% of operating costs |
| nonprofit.transfer_bottom_pct | Transfer Bottom % | 0.50 | ✅ | NonprofitParams | Govt transfers target bottom 50% |

## Transfer Programs (EITC, SNAP, Medicaid)

| ID | Name | Value | Status | Location | Description |
|----|------|-------|--------|----------|-------------|
| transfer.eitc_phase_in_rate | EITC Phase-In Rate | 0.30 | ✅ | TransferParams | 30 cents per dollar earned in phase-in range |

## Stimulus

| ID | Name | Value | Status | Location | Description |
|----|------|-------|--------|----------|-------------|
| stimulus.ui_enabled | UI Enabled | true | ✅ (preset) | StimulusParams | Unemployment insurance |
| stimulus.ui_weeks | UI Duration | 26 weeks | ✅ (preset) | StimulusParams | Standard UI duration |
| stimulus.ui_replacement_rate | UI Replacement | 0.50 | ✅ (preset) | StimulusParams | 50% wage replacement |
| stimulus.enhanced_ui_enabled | Enhanced UI | false | ✅ (preset) | StimulusParams | COVID-style $600 boost |
| stimulus.ppp_enabled | PPP Enabled | false | ✅ (preset) | StimulusParams | Paycheck Protection |

## Firm Debt

| ID | Name | Value | Status | Location | Description |
|----|------|-------|--------|----------|-------------|
| debt.max_debt_to_revenue | Max Debt/Revenue | 4.0 | ✅ (preset) | FirmDebtParams | Maximum leverage |
| debt.principal_repayment_rate | Repayment Rate | 0.008 | ✅ (preset) | FirmDebtParams | Monthly paydown |
| debt.insolvency_months | Insolvency Months | 4 | ✅ (preset) | FirmDebtParams | Distress tolerance |
| debt.distress_cash_retention | Distress Cash Retention | 0.80 | ✅ | FirmDebtParams | Keep 80% of cash during partial debt payment |

## Bailouts

| ID | Name | Value | Status | Location | Description |
|----|------|-------|--------|----------|-------------|
| bailout.homeowner_enabled | Homeowner Bailout | false | ✅ (preset) | BailoutParams | Key counterfactual toggle |
| bailout.tier1_coverage | Tier 1 Coverage | 1.0 | ✅ (preset) | BailoutParams | 100% recap for TBTF |
| bailout.tier2_coverage | Tier 2 Coverage | 0.85 | ✅ (preset) | BailoutParams | 85% for mid-size |
| bailout.forced_merger | Forced Merger | true | ✅ (preset) | BailoutParams | FDIC-style mergers |

## Productivity

| ID | Name | Value | Status | Location | Description |
|----|------|-------|--------|----------|-------------|
| productivity.base_growth_rate | Base Growth | 0.0005/mo | ✅ | ProductivityParams | ≈ 0.6%/year TFP growth |
| productivity.investment_boost | Investment Boost | 0.001 | ✅ | ProductivityParams | Learning by doing |
| productivity.max | Max Productivity | 10.0 | ✅ | ProductivityParams | Runaway prevention |

---

## Summary

| Domain | Total | ✅ In Struct | ⚠️ Hardcoded | 📌 Const |
|--------|-------|-------------|-------------|---------|
| Macro | 7 | 7 | 0 | 0 |
| Init | 8 | 8 | 0 | 0 |
| Labor/Wages | 15 | 15 | 0 | 0 |
| Firms/Pricing | 14 | 14 | 0 | 0 |
| Firm Dynamics | 11 | 11 | 0 | 0 |
| Investment | 8 | 8 | 0 | 0 |
| Consumption | 7 | 7 | 0 | 0 |
| Housing | 10 | 10 | 0 | 0 |
| Financial | 10 | 10 | 0 | 0 |
| Banking | 6 | 6 | 0 | 0 |
| Fed | 15 | 14 | 1 | 0 |
| QE | 4 | 4 | 0 | 0 |
| Gov/Fiscal | 14 | 14 | 0 | 0 |
| Nonprofit | 7 | 7 | 0 | 0 |
| Transfer | 1 | 1 | 0 | 0 |
| Stimulus | 5 | 5 | 0 | 0 |
| Firm Debt | 4 | 4 | 0 | 0 |
| Bailouts | 4 | 4 | 0 | 0 |
| Productivity | 3 | 3 | 0 | 0 |
| **TOTAL** | **153** | **152** | **1** | **0** |

**99% of parameters are properly in structs** (was 89%). Task #7 extracted 24 magic numbers from step_phases.jl. Task #8 extracted the remaining 9 from goods_market.jl (consumption floor, wealth draw, MPC investment), labor_market.jl (layoff rate, contractor dampening), step.jl (EITC phase-in), step_phases.jl (banking capital ratio, contract stimulus threshold). 1 remains hardcoded: `fed.crisis_hike_start_months` in federal_reserve.jl.

---

## Extraction Priority

**Extracted in Task #7 (24 params):**
- ✅ `labor.cola_*` (5 params) → WageParams (extracted in prior task)
- ✅ `firm.price_adjustment_speed_up/down` (2 params) → PricingParams
- ✅ `firm.replenishment_speed/production_buffer/min_demand_fraction` (3 params) → InventoryParams
- ✅ `nonprofit.*` (7 params) → NonprofitParams (new struct)
- ✅ `fiscal.govt_cash_cap_months/contract_*` (4 params) → SectorParams
- ✅ `dynamics.insolvency_recovery_*` (2 params) → FirmDynamicsParams
- ✅ `debt.distress_cash_retention` (1 param) → FirmDebtParams

**Extracted in Task #8 (9 params):**
- ✅ `consumption.floor_pct` → MarketParams.consumption_floor_pct
- ✅ `consumption.wealth_draw_rate` → MarketParams.wealth_draw_rate
- ✅ `consumption.mpc_investment` → MarketParams.mpc_investment_floor + mpc_investment_offset
- ✅ `labor.layoff_dampening` → LaborForceParams.contractor_layoff_dampening
- ✅ `labor.max_layoff_rate` → LaborForceParams.max_layoff_rate (was module const)
- ✅ `banking.min_capital_ratio_step` → uses BankingParams.target_capital_ratio
- ✅ `firm.depreciation_cost_rate` → was already InvestmentParams.depreciation_cost_fraction
- ✅ `fiscal.contract_stimulus_threshold` → SectorParams.contract_stimulus_threshold
- ✅ `transfer.eitc_phase_in_rate` → TransferParams.eitc_phase_in_rate

**Remaining (1 param — LOW priority):**
1. `fed.crisis_hike_start_months` (federal_reserve.jl:361) — hardcoded `6` for normal months before hiking during crisis
