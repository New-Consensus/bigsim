# Bug Hunt Session Plan (Systematic Rule + Parameter Audit)

Status: Active  
Owner: Codex + user  
Created: 2026-02-19

## Objective
Systematically verify that:

1. Parameters are wired into runtime behavior correctly.
2. Core model rules execute as intended.
3. Directional macro effects match expectations.
4. No hidden invariants are violated before further tuning.

## Session Cadence

1. Run exactly 5 checks per session.
2. Stop after 5 checks or 90 minutes, whichever comes first.
3. Start a fresh session after each batch of 5 checks.
4. Prioritize unresolved high-severity findings first in the next session.

## Scale and Guardrails

1. Use `N_HOUSEHOLDS=20000 N_FIRMS=920` for dynamics validation.
2. Use `N_HOUSEHOLDS=1000` only for smoke/wiring checks.
3. Treat `<1000` households as non-calibration smoke only.
4. Do not brute-force macro outcomes; only modify inputs/rules.
5. Forced interventions are scenario events only (for example post-year-40 AI shock).

## Standard Protocol For Every Check

1. Identify exact function path and controlling params.
2. Run baseline case and record key outputs.
3. Run one "up" perturbation and one "down" perturbation for the target param set.
4. Confirm expected directional response in at least one macro or meso metric.
5. Validate invariants (finite values, bounded rates, nonnegative core stocks).
6. Record severity and reproducibility if behavior deviates from expectation.

## Commands Used Repeatedly

1. `julia --project=. scripts/scenarios/test_phase1_quick.jl`
2. `N_HOUSEHOLDS=20000 N_FIRMS=920 julia --project=. scripts/scenarios/test_phase1_quick.jl`
3. `N_HOUSEHOLDS=20000 N_FIRMS=920 julia --project=. scripts/scenarios/baseline_multi_seed_regression.jl`
4. `julia --project=. test/test_runtime_parameters.jl`
5. `julia --project=. test/test_baseline_regression.jl`
6. `CHECK=1 julia --project=. scripts/generate_parameter_reference.jl`

## Session Map

### Session 1: Runtime + Runner Integrity

| Check | Function path(s) | What to verify |
|---|---|---|
| S1.1 | `src/econsim/runtime_parameters.jl::resolve_runtime_parameter_set` | Layer merge order and override precedence match documented behavior. |
| S1.2 | `src/econsim/runtime_parameters.jl::_validate_runtime_param_map!` | Unknown keys, type errors, range errors, and non-finite values fail fast. |
| S1.3 | `scripts/scenarios/run_parameter_profile.jl::{resolve_households, resolve_firms, warn_small_household_sample}` | Household and firm defaults, auto-scaling, and `<1000` warning behavior are correct. |
| S1.4 | `scripts/scenarios/baseline_multi_seed_regression.jl::{resolve_households, resolve_firms, warn_small_household_sample}` | Regression runner uses same scaling and warning policy as other runners. |
| S1.5 | `scripts/scenarios/run_regime_scenario.jl::{deep_merge!, parse_events, patch_struct, resolve_firms}` | Regime YAML parsing, coercion, event application, and firm resolution are deterministic and safe. |

### Session 2: Wage + Labor Mechanics

| Check | Function path(s) | What to verify |
|---|---|---|
| S2.1 | `src/econsim/dynamics/wage_dynamics.jl::update_wages!` | Wage update loop executes each step and respects parameterized adjustment controls. |
| S2.2 | `src/econsim/dynamics/wage_dynamics.jl::update_firm_wages!` | Tightness/slack effects and wage bounds produce expected directional wage movement. |
| S2.3 | `src/econsim/dynamics/wage_dynamics.jl::update_reservation_wages!` | Reservation wage decay/premium logic responds to unemployment duration as intended. |
| S2.4 | `src/econsim/markets/labor_market.jl::{update_expected_demand!, calculate_target_employees}` | Expected-demand and staffing target logic respond correctly to sales and distress state. |
| S2.5 | `src/econsim/markets/labor_market.jl::{process_layoffs!, process_hiring!}` + `src/econsim/markets/job_search.jl::run_job_search!` | Layoff caps, hiring frictions, and matching logic preserve plausible labor transitions. |

### Session 3: Goods Market + Inventory

| Check | Function path(s) | What to verify |
|---|---|---|
| S3.1 | `src/econsim/markets/goods_market.jl::calculate_desired_consumption` | Consumption floor, wealth draw, and income responsiveness are wired and bounded. |
| S3.2 | `src/econsim/markets/goods_market.jl::allocate_demand_by_price!` | Price sensitivity shifts demand shares in expected direction across firms. |
| S3.3 | `src/econsim/markets/goods_market.jl::clear_goods_market!` | Market clearing, rationing logic, and inflation signals behave coherently. |
| S3.4 | `src/econsim/dynamics/inventory_dynamics.jl::{update_production_target!, calculate_inventory_coverage}` | Inventory-target and coverage math produce expected production adjustments. |
| S3.5 | `src/econsim/step_phases.jl::production_phase!` | End-to-end production path integrates credit, inventory, and demand constraints without inconsistencies. |

### Session 4: Firm Lifecycle + Investment

| Check | Function path(s) | What to verify |
|---|---|---|
| S4.1 | `src/econsim/dynamics/firm_dynamics.jl::{identify_bankrupt_firms, process_bankruptcy!}` | Bankruptcy triggers, debt handling, and employee transitions are consistent. |
| S4.2 | `src/econsim/dynamics/firm_dynamics.jl::process_firm_exits!` | Exit logic removes weak firms without invalid state carryover. |
| S4.3 | `src/econsim/dynamics/firm_dynamics.jl::{can_create_new_firm, create_new_firm, process_firm_entry!}` | Entry gates and new-firm initialization produce realistic replenishment dynamics. |
| S4.4 | `src/econsim/dynamics/investment.jl::{should_invest, calculate_financing, execute_investment!}` | Investment triggers and financing constraints have expected directional effects on capacity and leverage. |
| S4.5 | `src/econsim/step_phases.jl::profit_and_investment_phase!` | Profit, debt service, dividends, investment, and lifecycle transitions are internally consistent. |

### Session 5: Credit + Banking Transmission

| Check | Function path(s) | What to verify |
|---|---|---|
| S5.1 | `src/econsim/credit.jl::process_loan_requests!` | Loan approval constraints react correctly to cash need, collateral, and policy parameters. |
| S5.2 | `src/econsim/credit.jl::process_loan_payments!` | Interest/principal servicing behavior and delinquency handling are correct. |
| S5.3 | `src/econsim/credit.jl::write_off_bad_debt!` + `src/econsim/types/banking_sector.jl::process_firm_default!` | Firm default losses propagate to bank balance sheets as expected. |
| S5.4 | `src/econsim/types/banking_sector.jl::{update_bank_balance_sheet!, process_interest_income!}` | Capital ratio dynamics and profit distribution mechanisms behave as designed. |
| S5.5 | `src/econsim/presets/real_us_economy.jl::update_credit_cycle!` + `src/econsim/step_phases.jl::profit_and_investment_phase!` | Credit-cycle state feeds back into lending conditions with expected sign/magnitude. |

### Session 6: Fiscal + Transfer + Stabilizer Rules

| Check | Function path(s) | What to verify |
|---|---|---|
| S6.1 | `src/econsim/step_phases.jl::fiscal_phase!` | Tax collection and spending flow are consistent with parameterized policy settings. |
| S6.2 | `src/econsim/step.jl::process_government_transfers!` | Means-tested transfer formulas are wired and apply to correct household subsets. |
| S6.3 | `src/econsim/step_phases.jl::stabilizer_and_accounting_phase!` | UI/stimulus logic activates correctly under downturn conditions. |
| S6.4 | `src/econsim/step_phases.jl::{fiscal_phase!, housing_and_goods_phase!}` | Government payroll, grants, and contract channels follow `sector_params.govt_*_share` controls. |
| S6.5 | `src/econsim/types/government.jl` fields used in `fiscal_phase!` | Debt/fiscal-space threshold behavior activates at the intended debt-to-GDP levels. |

### Session 7: Housing + Wealth Channels

| Check | Function path(s) | What to verify |
|---|---|---|
| S7.1 | `src/econsim/types/housing_market.jl::{initialize_housing_market!, update_housing_market!}` | Price/rent and bubble-crash state transitions are coherent and bounded. |
| S7.2 | `src/econsim/types/housing_market.jl::{process_mortgage_payment!, process_foreclosure!}` | Mortgage stress and foreclosure pipeline triggers are correct. |
| S7.3 | `src/econsim/types/housing_market.jl::{process_home_purchases!, process_housing_turnover!}` | Ownership flow and turnover mechanisms maintain realistic housing-stock dynamics. |
| S7.4 | `src/econsim/types/housing_market.jl::{update_household_housing!, calculate_housing_wealth_effect}` | Wealth-effect channel signs and magnitudes are plausible. |
| S7.5 | `src/econsim/types/stock_market.jl::{update_stock_market!, run_household_investment_phase!}` | Financial-wealth channel and household portfolio update logic are consistent. |

### Session 8: Fed + Crisis Backstops + AI Shock Path

| Check | Function path(s) | What to verify |
|---|---|---|
| S8.1 | `src/econsim/types/federal_reserve.jl::{calculate_taylor_rule_rate, update_fed_rate!}` | Policy-rate reaction function behaves correctly to inflation/unemployment states. |
| S8.2 | `src/econsim/types/federal_reserve.jl::{should_start_qe, update_qe_state!, execute_qe_purchases!}` | QE trigger, execution, and taper path match policy design. |
| S8.3 | `src/econsim/types/federal_reserve.jl::{process_bank_bailouts!, process_homeowner_bailouts!, apply_fire_sale_impact!}` | Bailout and fire-sale channels activate only under intended stress conditions. |
| S8.4 | `src/econsim/ai_disruption.jl::{apply_ai_layoffs!, update_business_sentiment!}` + `src/econsim/types/housing_market.jl::check_and_trigger_ai_crash` | AI shock logic only affects intended periods and channels. |
| S8.5 | `scripts/scenarios/run_regime_scenario.jl` event application loop | Forced interventions stay scenario-event driven and do not hard-force macro outcomes. |

## Session Deliverable Template

Use this template at the end of each session:

```markdown
## Bug Hunt Session <N> Report
Date: YYYY-MM-DD
Scale: N_HOUSEHOLDS=<...>, N_FIRMS=<...>
Checks completed: S<N>.1, S<N>.2, S<N>.3, S<N>.4, S<N>.5

### Findings (ordered by severity)
1. [P0/P1/P2/P3] <title> - <function path>
   Evidence: <command + key output>
   Impact: <expected vs observed>
   Fix status: <none/proposed/applied>

### Confirmed-Correct Paths
1. <function path> - <what passed>

### Behavior Delta (Year 40)
1. Unemployment:
2. Active firms:
3. GDP per capita:
4. Debt/GDP:

### Next Session Carryover
1. <unresolved high-priority item>
```

## Exit Criteria For "Bug Hunt Complete"

1. All sessions S1-S8 executed at least once.
2. No unresolved P0/P1 wiring or logic defects remain.
3. Multi-seed baseline run at `20000/920` has no structural rule failures.
4. Remaining gaps are clearly classified as calibration/tuning, not logic bugs.
