# Parameter Catalog (Human Tuning Guide)

This file is the operator guide for calibration experiments.
It is intentionally **not** the source of exact defaults.

- Exact defaults and struct fields: `/Users/zvxy/repos/beforeit-sim/docs/parameter-reference.md` (generated)
- Generator: `/Users/zvxy/repos/beforeit-sim/scripts/generate_parameter_reference.jl`
- Freshness check: `CHECK=1 julia --project=. scripts/generate_parameter_reference.jl`

## Role Separation

- `parameter-reference.md`: machine-derived truth from code defaults.
- `PARAMETER_CATALOG.md` (this file): human tuning hypotheses, sweep bands, and workflow discipline.

## YAML-First Workflow

1. Edit `/Users/zvxy/repos/beforeit-sim/config/parameters.yaml` for baseline tuning.
2. For named variants, create `/Users/zvxy/repos/beforeit-sim/config/parameter_profiles/<name>.yaml`.
3. For scheduled interventions, use `/Users/zvxy/repos/beforeit-sim/config/regimes/<name>.yaml`.
4. Run baseline checks and multi-seed validation before promoting changes.

Runtime merge order is:

`defaults -> preset (if used) -> parameters/profile YAML -> explicit kwargs/API overrides`

Use `PRESET=none` when you want a pure YAML baseline path.

Current YAML groups are those listed in `parameter-reference.md` under Runtime Groups.
If a field is not in that runtime map, treat it as a logic/default promotion task rather than a profile tweak.

## Scaling Rules (Must Keep)

- Dollar-denominated knobs should scale with `economy.base_wage`.
- Dimensionless rates/ratios/multipliers should not be wage-scaled.
- Do not change `wage_scale = base_wage / 4000.0` in calibration plumbing.
- Do not brute-force outcomes (especially unemployment); tune input controls only.

## Tuning Loop

1. Define one falsifiable hypothesis.
2. Change a small, related key set in YAML.
3. Run multi-seed checks.
4. Keep only changes that improve targets without creating regressions.
5. Promote validated overrides into code defaults only after repeated wins.

## High-Impact Control Map

| Domain | YAML Keys (examples) | Suggested Sweep Band | Expected Directional Effect | Watch Metrics |
|---|---|---|---|---|
| Labor wage pressure | `wage.wage_adjustment_speed`, `wage.max_wage_increase`, `wage.target_cola_monthly` | `0.5x-1.5x` current | Higher values raise nominal wages faster; can reduce unemployment short-run but pressure margins/inflation | Unemployment, inflation, avg firm margin |
| Wage floor dynamics | `wage.min_wage`, `wage.reservation_decay_rate` | `min_wage: 0.85x-1.15x`, `decay: 0.5x-2x` | Higher wage floor supports demand but can increase layoffs if productivity/cash weak | U-3, layoffs, firm exits |
| Hiring/firing frictions | `labor_force.max_layoff_rate`, `labor_force.contractor_layoff_dampening` | `max_layoff_rate: 0.01-0.06` | Lower layoff rate smooths cycles; too low can trap low-productivity firms | Unemployment volatility, productivity, exit rate |
| Goods demand resilience | `market.consumption_floor_pct`, `market.wealth_draw_rate`, `market.demand_price_elasticity` | `floor: 0.2-0.4`, `wealth_draw: 0.04-0.12`, elasticity `-0.8` to `-0.2` | Higher floor/draw supports demand in downturns; weaker elasticity raises inflation persistence | Consumption share, inflation, bankruptcy rate |
| Credit supply | `credit.max_loan_to_value`, `credit.max_single_loan`, `banking.target_capital_ratio` | LTV `0.6-0.9`, capital ratio `0.08-0.14` | Easier credit lifts activity; tighter capital/ltv reduces fragility but can deepen slumps | Loan growth, defaults, bank capital ratio |
| Investment cycle | `investment.profit_threshold`, `investment.capacity_gap_threshold`, `investment.investment_rate`, `investment.dividend_rate` | thresholds `0.5x-1.5x`, invest rate `0.06-0.18`, dividend `0.25-0.60` | More investment raises capacity and medium-run growth; too aggressive can overbuild | Capacity utilization, productivity trend, debt/GDP |
| Firm churn | `firm_dynamics.entry_rate`, `firm_dynamics.exit_loss_months`, `firm_dynamics.min_entry_credit` | `entry_rate: 0.005-0.03` | Easier entry improves dynamism, but may increase failure churn if financing weak | Active firm count, entry/exit ratio |
| Housing amplification | `housing_market.home_purchase_rate`, `housing_market.base_price_to_income`, `housing_market.speculation_momentum`, `housing_market.crash_prob_base` | purchase `0.004-0.012`, P/I `2.5-4.5`, momentum `0.0-0.08` | Higher momentum and purchase rates can increase boom/bust amplitude | Homeownership, foreclosures, housing return volatility |
| Fiscal stabilizer | `economy.sector_params.contract_stimulus_threshold`, `economy.sector_params.contract_stimulus_cap`, `stimulus.ui_replacement_rate`, `stimulus.stimulus_check_amount` | threshold `0.04-0.08`, cap `1.1-1.6`, UI `0.35-0.75` | Stronger stabilizers support employment and demand in slumps, but can raise deficit/debt pressure | Unemployment, debt/GDP, tax revenue share |
| Fed reaction | `fed.rate_cut_unemployment_trigger`, `fed.rate_cut_increment`, `fed.emergency_cut_increment`, `qe.trigger_rate` | trigger `0.06-0.10`, cuts `0.002-0.015` | Faster easing can cushion downturns and support credit; may lift asset inflation | Fed rate path, credit multiplier, asset returns |
| Transfer safety net | `stimulus.ui_replacement_rate`, `transfer.snap_recession_multiplier`, `transfer.medicaid_consumption_boost` | replacement `0.35-0.75` | Stronger transfers stabilize demand, especially in high-unemployment regimes | Consumption floor adherence, poverty-proxy metrics |
| Labor-force participation | `labor_force.unemployed_to_discouraged_*`, `labor_force.discouraged_to_unemployed_*` | `0.5x-2x` | Strong discouragement lowers measured U-3 but weakens labor supply and demand | U-3 vs participation gap |

## YAML Patterns

Static profile override:

```yaml
economy:
  base_markup: 0.30
investment:
  dividend_rate: 0.35
```

Scheduled intervention (regime event):

```yaml
events:
  - step: 481
    label: "Post-year-40 shock policy"
    overrides:
      stimulus:
        enhanced_ui_enabled: true
        stimulus_check_amount: 1200.0
```

## Promotion Gate

Before promoting a profile into defaults:

1. Multi-seed Year-40 targets remain in band.
2. No new chronic debt spiral, firm-count collapse, or runaway inflation.
3. Behavior change is explainable by documented rule path in `LOGIC_CATALOG.md`.
