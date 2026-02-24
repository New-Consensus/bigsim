# Phase 9 Notes — Anchor Calibration Pass (Post-Structure)

Date: 2026-02-24
Phase: 9
Iteration: 1

## Step 1 Evidence (No simulation logic changes)

### Mandatory context reviewed

1. `AGENTS.md`
2. `docs/LONG_TERM_PLAN.md` (Phase 9 goal/scope/success criteria)
3. `CLAUDE.md`
4. `docs/realism_scorecard/data/seed_batch_policy.yaml`
5. `docs/realism_scorecard/data/anchor_metrics.yaml`
6. `scripts/realism_scorecard/evaluate_anchor_gate.jl`
7. `config/parameters.yaml`
8. `src/econsim/types/economy.jl` (major calibration parameter surfaces)
9. `src/econsim/initialize.jl` (initial condition/randomized composition)
10. `src/econsim/step.jl` and `src/econsim/step_phases.jl` (labor/fiscal/goods/credit interactions)
11. `src/econsim/markets/labor_market.jl` and `src/econsim/markets/job_search.jl`
12. `src/econsim/dynamics/firm_dynamics.jl`
13. `test/test_baseline_regression.jl`
14. `test/test_runtime_parameters.jl`
15. `test/test_scorecard_snapshot_contract.jl`
16. `test/test_registry_directionality.jl`
17. `docs/meta_loop/plans/phase-8-notes.md` (latest cross-seed context)

### Fresh baseline anchor gate (strict)

Command:

`julia --project=. scripts/realism_scorecard/evaluate_anchor_gate.jl --strict`

Result (`generated_at=2026-02-24T03:37:27.276`):

- Verdict: `FAIL`
- Threshold metrics passing: `0/12`
- Critical metrics below threshold: `3`
- Non-critical metrics below threshold: `9`
- Hard-fail seeds: `0/5`
- Strict errors: `0`

Metric pass fractions:

- `anchor.credit.bank_loans_stock`: `1/5` (0.20)
- `anchor.housing.price_to_income_proxy`: `1/5` (0.20)
- All other anchor metrics: `0/5`

### Seed 789 divergence check against this baseline artifact

From `docs/realism_scorecard/artifacts/anchor_gate/anchor_gate_results.json` (same run above):

- `seed=789` shows outlier 1986 anchor values:
  - `anchor.labor.unemployment_u3 = 0.4255%`
  - `anchor.labor.participation = 79.7233%`
  - `anchor.output.real_gdp_level = 17112.2630`
  - `anchor.output.nominal_gdp_level = 8251.6981`
  - `anchor.fiscal.debt_to_gdp = 0.1067`
- Other seeds cluster in a different regime:
  - U3 roughly `8.25..12.22%`
  - LFPR roughly `60.05..61.30%`
  - Nominal GDP roughly `3340..3621`
  - Debt/GDP roughly `0.701..1.004`

### Priority diagnosis: seed-divergence mechanism

I ran controlled reproducibility probes with identical `runtime.params` and same `seed` value.

Observed:

- With only `seed=...` passed into `run_simulation_with_economy`, repeated runs for same seed are not stable.
- With both `Random.seed!(seed)` and `seed=...`, repeated runs are stable and exactly reproducible.

Concrete evidence:

- `seed=789`
  - no global reseed: `u3_1986 = 11.193`, then `10.611` (different)
  - with `Random.seed!(789)`: `u3_1986 = 0.425`, then `0.425` (identical)
- `seed=42`
  - no global reseed: `u3_1986 = 7.977`, then `10.050` (different)
  - with `Random.seed!(42)`: `u3_1986 = 11.801`, then `11.801` (identical)

Code-path cause identified:

- `src/econsim/dynamics/firm_dynamics.jl` contains a global RNG draw in `create_new_firm`:
  - `productivity = avg_productivity * (0.9 + 0.2 * rand())`
- This bypasses the threaded simulation RNG and makes seed outcomes depend on ambient global RNG state.

Implication for Phase 9:

- The seed-789 outlier is not purely a structural economic bifurcation signal.
- A material component is reproducibility drift from RNG hygiene: cross-seed variance is currently confounded by global RNG leakage.
- Calibration tuning before fixing this would be low-confidence and may retain settings optimized to RNG artifacts.

### Calibration-lever surface inventory (high relevance)

Primary levers found in `src/econsim/types/economy.jl` + `config/parameters.yaml`:

1. Labor state dynamics:
- `LaborForceParams`: discouraged/caregiver transitions + feasibility feedback bands

2. Wage and price transmission:
- `WageParams`: adjustment speeds/COLA controls
- `PricingParams`: target markup, markup adjustment/reversion, weak-demand damping

3. Firm population/churn:
- `FirmDynamicsParams`: `entry_rate`, `exit_loss_months`, entry credit thresholds, composition-aware relief

4. Credit depth:
- `CreditParams` and `FirmDebtParams`

5. Fiscal-labor coupling:
- `FiscalLaborStabilizerParams` and transfer parameters (`TransferParams`)

6. Housing calibration:
- `HousingMarketParams` and active YAML override (`housing_market.base_appreciation: 0.0495`)

Current YAML overrides in `config/parameters.yaml`:

- labor force:
  - `employed_to_caregiver: 0.0002`
  - `caregiver_to_unemployed: 0.03`
- transfer:
  - `eitc_max_benefit_rate: 0.13`
  - `snap_max_benefit: 0.065`
  - `snap_recession_multiplier: 0.10`
  - `medicaid_consumption_boost: 0.04`
- housing:
  - `housing_market.base_appreciation: 0.0495`

### Related test coverage status (read)

- `test/test_runtime_parameters.jl`: merge precedence + override validation for parameter surfaces.
- `test/test_baseline_regression.jl`: Year-1 anchor closeness and Year-40 stability checks.
- `test/test_registry_directionality.jl`: directional-sensitivity contracts for fiscal/labor/credit/housing/firm slices.
- `test/test_scorecard_snapshot_contract.jl`: hard-invariant surface contract presence.

### Step 1 conclusion

Phase 9 should begin with deterministic-seed hygiene repair (RNG leak closure) before any anchor tuning retention decisions.
Without this, the multi-seed retention discipline is weakened because observed differences can arise from global RNG state contamination rather than parameter/rule changes.

## Iteration 1 Implementation and Validation

Date: 2026-02-24
Phase: 9
Iteration: 1

### 1) Determinism fix retained (pre-calibration prerequisite)

Implemented RNG-plumbing fix in firm entry path:

- File: `src/econsim/dynamics/firm_dynamics.jl`
- Change:
  - `create_new_firm(...; rng::AbstractRNG = Random.default_rng())`
  - replaced global `rand()` with `rand(rng)` for new-firm productivity draw
  - threaded `rng` through `create_new_firm` call sites in `process_firm_entry!`

Rationale:

- Removes ambient global RNG dependence from seeded simulation trajectories.
- Ensures multi-seed calibration comparisons are attributable to model/settings, not hidden RNG state.

### 2) Added regression coverage

- New file: `test/test_seed_reproducibility.jl`
- Test behavior:
  - Builds runtime with forced entry activity (`firm_dynamics.entry_rate/min_entry_credit/min_unemployment_for_entry` overrides)
  - Runs same `(params, seed)` twice without global reseed and asserts identical signatures across labor + firm-stock fields
  - Verifies different seed gives different signature

Result:

- `julia --project=. test/test_seed_reproducibility.jl` → **PASS** (`2/2`)

### 3) Required validation command outcomes (post-change)

1. `julia --project=. scripts/scenarios/test_phase1_quick.jl`
- **PASS (execution)**
- Year-40 still macro-misaligned (high unemployment, debt instability), consistent with current Phase 9 work state.

2. `julia --project=. test/test_runtime_parameters.jl`
- **PASS** (`47/47`)

3. `julia --project=. test/test_baseline_regression.jl`
- **FAIL** (known low-U3 stability miss remains):
  - `final.unemployment_rate_u3 = 0.010999 < 0.02`
  - `trailing_avg_unemp_u3 = 0.011559 < 0.02`

4. `CHECK=1 julia --project=. scripts/generate_parameter_reference.jl`
- **PASS** (`Parameter reference is up to date`)

5. `julia --project=. scripts/realism_scorecard/evaluate_anchor_gate.jl --strict`
- **PASS (execution) / FAIL (gate verdict)**
- Generated: `2026-02-24T03:52:07.565`
- Verdict: `FAIL`
- Threshold metrics passing: `0/12`
- Hard-fail seeds: `1/5` (`seed 42`, `debt_explosion`)
- Strict errors: `0`

### 4) Seed-789 investigation status after determinism fix

Post-fix strict anchor run no longer shows `seed 789` as the extreme low-U3/high-LFPR outlier seen in pre-fix artifact.
Current per-seed U3/LFPR/debt values are now:

- `42`: U3 `13.754`, LFPR `64.712`, debt/GDP `0.919` (hard-fail debt_explosion)
- `123`: U3 `1.887`, LFPR `76.627`, debt/GDP `0.176`
- `456`: U3 `2.305`, LFPR `68.511`, debt/GDP `0.439`
- `789`: U3 `7.458`, LFPR `60.935`, debt/GDP `0.611`
- `101112`: U3 `13.001`, LFPR `52.152`, debt/GDP `1.209`

Interpretation:

- The original seed-789 trajectory anomaly was materially confounded by RNG leakage.
- After fixing RNG hygiene, cross-seed variance remains high, but the dominant outlier identity and shape changed.
- Next retained work should be calibration only after this deterministic baseline is accepted as the new reference.

## Iteration 2 Calibration Attempts (No Retained Calibration Change)

Date: 2026-02-24
Phase: 9
Iteration: 2

### Attempt A (reverted): labor-force feasibility corridor overrides in YAML

Edited `config/parameters.yaml` temporarily with:

- `labor_force.feasible_u3_ceiling: 0.09`
- `labor_force.feasible_lfpr_floor: 0.58`
- `labor_force.feasible_lfpr_ceiling: 0.73`
- `labor_force.feasibility_feedback_gain: 10.0`
- `labor_force.caregiver_to_unemployed: 0.026` (from `0.03`)

Strict anchor result (`generated_at=2026-02-24T03:56:34.625`):

- Verdict: `FAIL`
- Hard-fail seeds: `1/5` (moved to `seed=123`, `debt_explosion`)
- Critical pass fractions regressed:
  - `anchor.labor.unemployment_u3`: `0/5` (was `1/5`)
  - `anchor.labor.participation`: `0/5` (was `1/5`)
- Labor values shifted to an unstable mixed regime (both low and high U3 misses persisted, participation still failed universally).

Decision: **Reverted** these YAML changes immediately (not retained).

### Attempt B (reverted): labor-market throughput + separation corridor code tweak

Edited `src/econsim/markets/labor_market.jl` temporarily to:

- Increase high-unemployment hiring cap throughput.
- Tighten very-low-unemployment hiring caps.
- Make natural separation mildly state-dependent (`u3<5%` raise churn, `u3>9%` lower churn).

Strict anchor result (`generated_at=2026-02-24T04:00:12`):

- Verdict: `FAIL`
- Hard-fail seeds: `1/5` (`seed=42`, `debt_explosion`)
- Critical pass fractions regressed to:
  - `anchor.labor.unemployment_u3`: `0/5`
  - `anchor.labor.participation`: `0/5`
- Per-seed U3 moved broadly upward (`~9.7%..15.4%`), overshooting all seeds.

Decision: **Reverted** all labor_market edits (not retained).

### Re-baseline confirmation after reverts

Re-ran strict anchor on reverted code (`generated_at=2026-02-24T04:03:00Z`):

- Returned to deterministic baseline shape from Iteration 1:
  - `anchor.labor.unemployment_u3`: `1/5`
  - `anchor.labor.participation`: `1/5`
  - Hard-fail seeds: `1/5` (`seed=42`, `debt_explosion`)
  - Per-seed U3/LFPR restored:
    - `42`: U3 `13.7541`, LFPR `64.7121` (hard fail)
    - `123`: U3 `1.8872`, LFPR `76.6267`
    - `456`: U3 `2.3054`, LFPR `68.5108`
    - `789`: U3 `7.4576`, LFPR `60.9350`
    - `101112`: U3 `13.0015`, LFPR `52.1525`

### Iteration 2 conclusion

- Iteration objective (Calibration Pass A progression) executed with two bounded experiments.
- Neither experiment met retention criteria (majority-seed improvement without new hard-fail regressions).
- No new calibration logic retained in simulator code from Iteration 2.

## Iteration 3 Calibration Attempt (Pass B: Nominal-Demand/Price Stabilization)

Date: 2026-02-24
Phase: 9
Iteration: 3

### Attempt C (reverted): weak-demand markdown damping via pricing YAML overrides

Edited `config/parameters.yaml` temporarily with:

- `pricing.price_adjustment_speed_down: 0.18` (from `0.25`)
- `pricing.weak_demand_markup_downshift_floor: 0.35` (from `0.55`)
- `pricing.weak_demand_price_cut_floor: 0.30` (from `0.50`)

Rationale:

- Reduce chronic deflation by damping markdown and downward repricing pathways under weak demand.
- Keep intervention bounded to parameter overrides only (no structural code changes).

Strict anchor result after attempt (`verdict=FAIL`, artifact overwritten during run):

- Hard-fail seeds improved short-run (`0/5`, previously `1/5`), but critical labor metrics collapsed:
  - `anchor.labor.unemployment_u3`: `0/5` (from `1/5`)
  - `anchor.labor.participation`: `0/5` (from `1/5`)
  - `anchor.fiscal.debt_to_gdp`: `0/5` (from `1/5`)
- Inflation remained out of band (`anchor.prices.inflation_yoy: 0/5`) despite less severe deflation.
- Seed-level behavior shifted into an unrealistic near-full-employment regime for 4/5 seeds:
  - `42`: U3 `1.0646`, LFPR `76.9771`, inflation `-1.9705`, debt/GDP `0.1146`
  - `123`: U3 `0.1984`, LFPR `80.0046`, inflation `-2.8040`, debt/GDP `0.1735`
  - `456`: U3 `0.0250`, LFPR `80.0050`, inflation `-1.8713`, debt/GDP `0.2306`
  - `789`: U3 `0.0000`, LFPR `80.0046`, inflation `-1.5428`, debt/GDP `0.1473`
  - `101112`: U3 `6.2195`, LFPR `60.2363`, inflation `-3.2299`, debt/GDP `0.5657`

Decision: **Reverted** all pricing overrides (not retained).

### Re-baseline confirmation after revert

Re-ran strict anchor immediately after revert (current artifact):

- Returned to deterministic baseline shape from Iteration 1/2:
  - Verdict: `FAIL`
  - Hard-fail seeds: `1/5` (`seed=42`, `debt_explosion`)
  - `anchor.labor.unemployment_u3`: `1/5`
  - `anchor.labor.participation`: `1/5`
  - `anchor.fiscal.debt_to_gdp`: `1/5`
  - `anchor.prices.inflation_yoy`: `0/5`
- Per-seed U3/LFPR/debt restored exactly:
  - `42`: `13.7541`, `64.7121`, `0.9185` (hard fail)
  - `123`: `1.8872`, `76.6267`, `0.1762`
  - `456`: `2.3054`, `68.5108`, `0.4394`
  - `789`: `7.4576`, `60.9350`, `0.6106`
  - `101112`: `13.0015`, `52.1525`, `1.2089`

### Iteration 3 conclusion

- One bounded Pass-B pricing experiment was executed and rejected.
- No calibration parameter change was retained.
- Deterministic baseline remains stable and reproducible; next step should target a narrower nominal-demand lever with explicit labor-guard constraints.

### Attempt D (reverted): wage COLA uplift with tighter margin gate

Edited `config/parameters.yaml` temporarily with:

- `wage.target_cola_monthly: 0.0036` (from `0.0030`)
- `wage.cola_margin_threshold: 0.12` (from `0.10`)

Rationale:

- Alternative Pass-B lever: increase institutional nominal wage floor modestly while tightening profitability gate, aiming to lift inflation without direct demand-force or pricing-floor changes.

Strict anchor result after attempt (`verdict=FAIL`, artifact overwritten during run):

- Hard-fail seeds: `0/5` (improved from baseline `1/5`)
- But critical labor metrics regressed:
  - `anchor.labor.unemployment_u3`: `0/5` (from `1/5`)
  - `anchor.labor.participation`: `0/5` (from `1/5`)
  - `anchor.fiscal.debt_to_gdp`: `1/5` (unchanged)
- Inflation remained out of range (`anchor.prices.inflation_yoy: 0/5`) and stayed deflationary.
- Seed-level regime became unstable/mixed and non-retainable:
  - `42`: inflation `-4.3345`, U3 `9.7316`, LFPR `53.7383`, debt/GDP `1.4492`
  - `123`: inflation `-2.9320`, U3 `3.2804`, LFPR `73.8042`, debt/GDP `0.2479`
  - `456`: inflation `-3.8691`, U3 `5.9171`, LFPR `59.0412`, debt/GDP `0.4799`
  - `789`: inflation `-4.4480`, U3 `10.5374`, LFPR `60.3187`, debt/GDP `0.8798`
  - `101112`: inflation `-3.4869`, U3 `1.5242`, LFPR `75.0029`, debt/GDP `0.1522`

Decision: **Reverted** all COLA overrides (not retained).

### Final re-baseline confirmation after Iteration 3 reverts

Re-ran strict anchor after removing all Iteration 3 temporary YAML overrides.
Current artifact matches deterministic baseline exactly:

- Verdict: `FAIL`
- Hard-fail seeds: `1/5` (`seed=42`, `debt_explosion`)
- Critical pass fractions:
  - `anchor.labor.unemployment_u3`: `1/5`
  - `anchor.labor.participation`: `1/5`
  - `anchor.fiscal.debt_to_gdp`: `1/5`
- Inflation pass fraction remains `0/5`
- Per-seed U3/LFPR/debt restored to baseline values:
  - `42`: `13.7541`, `64.7121`, `0.9185` (hard fail)
  - `123`: `1.8872`, `76.6267`, `0.1762`
  - `456`: `2.3054`, `68.5108`, `0.4394`
  - `789`: `7.4576`, `60.9350`, `0.6106`
  - `101112`: `13.0015`, `52.1525`, `1.2089`

### Iteration 3 final status

- Executed two bounded Pass-B experiments (pricing damping, then COLA uplift).
- Both failed retention criteria due to critical labor-regime regressions.
- No calibration parameter changes retained in simulator/runtime config.

## Iteration 4 Calibration Attempt (Pass D: Housing + Firm Overshoot Controls)

Date: 2026-02-24
Phase: 9
Iteration: 4

### Iteration 4 starting baseline confirmation (strict)

Re-ran strict anchor before any new edit.

- Verdict: `FAIL`
- Hard-fail seeds: `1/5` (`seed=42`, `debt_explosion`)
- Critical pass fractions:
  - `anchor.labor.unemployment_u3`: `1/5`
  - `anchor.labor.participation`: `1/5`
  - `anchor.fiscal.debt_to_gdp`: `1/5`
- Noncritical pass fractions (selected):
  - `anchor.firm.establishment_count_proxy`: `2/5`
  - `anchor.housing.homeownership_rate`: `0/5`
  - `anchor.housing.price_to_income_proxy`: `2/5`
  - `anchor.prices.inflation_yoy`: `0/5`

Per-seed baseline snapshot (U3, LFPR, debt/GDP, nominal GDP):

- `42`: `13.7541`, `64.7121`, `0.9185`, `3549.9925` (hard fail)
- `123`: `1.8872`, `76.6267`, `0.1762`, `6417.7905`
- `456`: `2.3054`, `68.5108`, `0.4394`, `5899.1493`
- `789`: `7.4576`, `60.9350`, `0.6106`, `3684.2016`
- `101112`: `13.0015`, `52.1525`, `1.2089`, `2576.3015`

### Attempt E (reverted): bounded housing+firm overshoot dampers via YAML

Edited `config/parameters.yaml` temporarily with:

- `housing_market.homeownership_rate: 0.61` (from default/preset 0.65)
- `housing_market.home_purchase_rate: 0.006` (from default 0.008)
- `firm_dynamics.entry_rate: 0.012` (from default 0.015)
- `firm_dynamics.exit_loss_months: 18` (from default 24)

Rationale:

- Target Phase 9 Pass D directionality directly (homeownership and establishment-stock overshoot) with bounded scalar changes.
- Secondary goal: see whether lower net firm expansion reduces debt-explosion incidence without touching labor/pricing code paths.

Strict anchor result after attempt (`verdict=FAIL`, artifact overwritten during run):

- Hard-fail seeds improved mechanically: `0/5` (from `1/5`)
- But critical labor metrics regressed to zero pass fraction:
  - `anchor.labor.unemployment_u3`: `0/5` (from `1/5`)
  - `anchor.labor.participation`: `0/5` (from `1/5`)
  - `anchor.fiscal.debt_to_gdp`: remained `1/5`
- Overshoot target metrics did not reach threshold pass:
  - `anchor.firm.establishment_count_proxy`: `2/5` (unchanged)
  - `anchor.housing.homeownership_rate`: `0/5` (unchanged)
  - `anchor.housing.price_to_income_proxy`: `2/5` (unchanged)

Seed-level behavior showed a non-retainable regime shift (labor corridor flip):

- `42`: U3 `2.1621`, LFPR `71.6858`, debt/GDP `0.1909`, nominal GDP `5931.3103`
- `123`: U3 `9.7874`, LFPR `59.8746`, debt/GDP `0.7986`, nominal GDP `3429.2727`
- `456`: U3 `14.2331`, LFPR `59.3375`, debt/GDP `1.1680`, nominal GDP `3160.2066`
- `789`: U3 `2.4886`, LFPR `70.9358`, debt/GDP `0.4627`, nominal GDP `5550.1201`
- `101112`: U3 `6.0073`, LFPR `74.7008`, debt/GDP `0.3757`, nominal GDP `3863.9067`

Decision: **Reverted** all Attempt E YAML overrides (not retained).

### Re-baseline confirmation after revert

Re-ran strict anchor after removing Attempt E overrides.

- Restored exactly to deterministic baseline shape:
  - Verdict: `FAIL`
  - Hard-fail seeds: `1/5` (`seed=42`, `debt_explosion`)
  - `anchor.labor.unemployment_u3`: `1/5`
  - `anchor.labor.participation`: `1/5`
  - `anchor.fiscal.debt_to_gdp`: `1/5`
- Per-seed U3/LFPR/debt restored to baseline values:
  - `42`: `13.7541`, `64.7121`, `0.9185` (hard fail)
  - `123`: `1.8872`, `76.6267`, `0.1762`
  - `456`: `2.3054`, `68.5108`, `0.4394`
  - `789`: `7.4576`, `60.9350`, `0.6106`
  - `101112`: `13.0015`, `52.1525`, `1.2089`

### Iteration 4 conclusion

- Executed one bounded Pass-D experiment and rejected it.
- No calibration parameter or logic change retained.
- Empirical pattern remains: broad scalar dampers continue to induce labor-regime bifurcation across seeds; next iteration should isolate a single denominator-oriented lever (GDP/debt balance) with explicit labor guardrails.

## Iteration 5 Calibration Attempt (Pass C: GDP/Debt Denominator Balance)

Date: 2026-02-24
Phase: 9
Iteration: 5

### Iteration 5 starting baseline confirmation (strict)

Re-ran strict anchor before edits (`generated_at=2026-02-24T04:26:55.656`):

- Verdict: `FAIL`
- Hard-fail seeds: `1/5` (`seed=42`, `debt_explosion`)
- Critical pass fractions:
  - `anchor.labor.unemployment_u3`: `1/5`
  - `anchor.labor.participation`: `1/5`
  - `anchor.fiscal.debt_to_gdp`: `1/5`
- Selected noncritical pass fractions:
  - `anchor.firm.establishment_count_proxy`: `2/5`
  - `anchor.housing.homeownership_rate`: `0/5`
  - `anchor.output.nominal_gdp_level`: `0/5`
  - `anchor.prices.inflation_yoy`: `0/5`

Per-seed baseline snapshot (U3, LFPR, debt/GDP, nominal GDP, inflation):

- `42`: `13.7541`, `64.7121`, `0.9185`, `3549.9925`, `-3.7827` (hard fail)
- `123`: `1.8872`, `76.6267`, `0.1762`, `6417.7905`, `-4.2740`
- `456`: `2.3054`, `68.5108`, `0.4394`, `5899.1493`, `-4.5236`
- `789`: `7.4576`, `60.9350`, `0.6106`, `3684.2016`, `-2.5056`
- `101112`: `13.0015`, `52.1525`, `1.2089`, `2576.3015`, `-5.5880`

### Attempt F (reverted): debt-state stock levy guardrail via YAML

Edited `config/parameters.yaml` temporarily with:

- `fiscal_labor_stabilizer.debt_stock_levy_enabled: true`
- `fiscal_labor_stabilizer.debt_stock_levy_start: 0.80`
- `fiscal_labor_stabilizer.debt_stock_levy_full: 1.60`
- `fiscal_labor_stabilizer.debt_stock_levy_max_rate: 0.006`
- `fiscal_labor_stabilizer.debt_stock_levy_u3_relief_floor: 0.35`

Rationale:

- Isolate a denominator/stock-balance lever that only activates in high debt states.
- Attempt to reduce debt blow-up without touching labor market, wage, or pricing transition code paths.

Strict anchor result after attempt (`verdict=FAIL`, artifact overwritten during run):

- Hard-fail seeds regressed: `2/5` (from `1/5`)
  - `seed=42`: still `debt_explosion`
  - `seed=101112`: newly `debt_explosion`
- Critical pass fractions:
  - `anchor.labor.unemployment_u3`: `1/5` (unchanged)
  - `anchor.labor.participation`: `1/5` (unchanged)
  - `anchor.fiscal.debt_to_gdp`: `0/5` (regressed from `1/5`)
- Additional regressions:
  - `anchor.firm.establishment_count_proxy`: `1/5` (from `2/5`)
  - `anchor.output.nominal_gdp_level`: remained `0/5`
  - `anchor.prices.inflation_yoy`: remained `0/5`

Seed-level behavior under Attempt F (U3, LFPR, debt/GDP, nominal GDP, inflation):

- `42`: `13.7409`, `64.7150`, `0.9183`, `3550.4078`, `-3.7944` (hard fail)
- `123`: `1.8777`, `77.1650`, `0.1755`, `6448.0839`, `-4.5783`
- `456`: `2.4446`, `72.4517`, `0.1885`, `6090.3491`, `-3.7502`
- `789`: `7.1695`, `60.4446`, `0.5994`, `3676.5314`, `-2.3098`
- `101112`: `15.6806`, `50.4267`, `1.5184`, `2326.0018`, `-5.7917` (new hard fail)

Decision: **Reverted** all Attempt F YAML overrides (not retained).

### Re-baseline confirmation after revert

Re-ran strict anchor immediately after removing Attempt F overrides.
Current artifact returned to deterministic baseline values:

- Verdict: `FAIL`
- Hard-fail seeds: `1/5` (`seed=42`, `debt_explosion`)
- Critical pass fractions restored:
  - `anchor.labor.unemployment_u3`: `1/5`
  - `anchor.labor.participation`: `1/5`
  - `anchor.fiscal.debt_to_gdp`: `1/5`
- Per-seed U3/LFPR/debt/nominal GDP restored exactly:
  - `42`: `13.7541`, `64.7121`, `0.9185`, `3549.9925` (hard fail)
  - `123`: `1.8872`, `76.6267`, `0.1762`, `6417.7905`
  - `456`: `2.3054`, `68.5108`, `0.4394`, `5899.1493`
  - `789`: `7.4576`, `60.9350`, `0.6106`, `3684.2016`
  - `101112`: `13.0015`, `52.1525`, `1.2089`, `2576.3015`

### Iteration 5 conclusion

- Executed one bounded Pass-C experiment and rejected it.
- No calibration parameters were retained.
- Pattern reinforced: debt-state guardrails that tax private balance sheets can amplify cross-seed labor/GDP dispersion and produce new debt hard-fails in weak-output seeds.
- Next iteration should test a flow-side fiscal lever with stronger high-U3 relief (instead of stock levy) to avoid denominator collapse in fragile seeds.

## Iteration 6 Calibration Attempt (Pass C: Flow-Side Fiscal Relief Probe)

Date: 2026-02-24
Phase: 9
Iteration: 6

### Iteration 6 starting baseline confirmation (strict)

Re-ran strict anchor before edits (`generated_at=2026-02-24T04:35:53Z`):

- Verdict: `FAIL`
- Hard-fail seeds: `1/5` (`seed=42`, `debt_explosion`)
- Critical pass fractions:
  - `anchor.labor.unemployment_u3`: `1/5`
  - `anchor.labor.participation`: `1/5`
  - `anchor.fiscal.debt_to_gdp`: `1/5`
- Selected noncritical pass fractions:
  - `anchor.firm.establishment_count_proxy`: `2/5`
  - `anchor.housing.homeownership_rate`: `0/5`
  - `anchor.output.nominal_gdp_level`: `0/5`
  - `anchor.prices.inflation_yoy`: `0/5`

Per-seed baseline snapshot (U3, LFPR, debt/GDP, nominal GDP, inflation):

- `42`: `13.7541`, `64.7121`, `0.9185`, `3549.9925`, `-3.7827` (hard fail)
- `123`: `1.8872`, `76.6267`, `0.1762`, `6417.7905`, `-4.2740`
- `456`: `2.3054`, `68.5108`, `0.4394`, `5899.1493`, `-4.5236`
- `789`: `7.4576`, `60.9350`, `0.6106`, `3684.2016`, `-2.5056`
- `101112`: `13.0015`, `52.1525`, `1.2089`, `2576.3015`, `-5.5880`

### Attempt G (reverted): debt-revenue surtax high-U3 relief via YAML

Edited `config/parameters.yaml` temporarily with:

- `fiscal_labor_stabilizer.debt_revenue_start: 0.65` (from `0.55`)
- `fiscal_labor_stabilizer.debt_revenue_max_surtax: 0.50` (from `0.60`)
- `fiscal_labor_stabilizer.debt_revenue_relief_floor: 0.20` (from `0.40`)

Rationale:

- Run one bounded flow-side fiscal probe (no stock levy, no labor-market code edits).
- Reduce debt-revenue surcharge pressure in high-unemployment states to test whether denominator collapse in fragile seeds can be avoided without introducing new hard-fail conditions.

Strict anchor result after attempt (`generated_at=2026-02-24T04:39:08Z`, verdict `FAIL`):

- Hard-fail seeds: remained `1/5` (`seed=42`, `debt_explosion`)
- Critical pass fractions:
  - `anchor.labor.unemployment_u3`: `1/5` (unchanged)
  - `anchor.labor.participation`: `1/5` (unchanged)
  - `anchor.fiscal.debt_to_gdp`: `0/5` (regressed from `1/5`)
- Additional signals:
  - `anchor.firm.establishment_count_proxy`: `2/5` (unchanged)
  - `anchor.output.nominal_gdp_level`: `0/5` (unchanged)
  - `anchor.prices.inflation_yoy`: `0/5` (unchanged)

Seed-level behavior under Attempt G (U3, LFPR, debt/GDP, nominal GDP, inflation):

- `42`: `13.5218`, `64.5083`, `0.9142`, `3544.1002`, `-3.7071` (hard fail)
- `123`: `2.0962`, `76.4092`, `0.1791`, `6314.8379`, `-4.1875`
- `456`: `2.6956`, `69.5283`, `0.2639`, `5588.1282`, `-4.2690`
- `789`: `7.1978`, `61.0333`, `0.6217`, `3705.4137`, `-2.7371`
- `101112`: `14.4184`, `51.2763`, `1.3066`, `2445.5847`, `-5.8682`

Decision: **Reverted** all Attempt G YAML overrides (not retained).

### Re-baseline confirmation after revert

Re-ran strict anchor immediately after removing Attempt G overrides (`generated_at=2026-02-24T04:41:36Z`).
Current artifact returned to deterministic baseline values:

- Verdict: `FAIL`
- Hard-fail seeds: `1/5` (`seed=42`, `debt_explosion`)
- Critical pass fractions restored:
  - `anchor.labor.unemployment_u3`: `1/5`
  - `anchor.labor.participation`: `1/5`
  - `anchor.fiscal.debt_to_gdp`: `1/5`
- Per-seed U3/LFPR/debt/nominal GDP restored exactly:
  - `42`: `13.7541`, `64.7121`, `0.9185`, `3549.9925` (hard fail)
  - `123`: `1.8872`, `76.6267`, `0.1762`, `6417.7905`
  - `456`: `2.3054`, `68.5108`, `0.4394`, `5899.1493`
  - `789`: `7.4576`, `60.9350`, `0.6106`, `3684.2016`
  - `101112`: `13.0015`, `52.1525`, `1.2089`, `2576.3015`

### Iteration 6 conclusion

- Executed one bounded flow-side fiscal probe and rejected it.
- No calibration parameter changes were retained.
- Pattern remains consistent with earlier iterations: easing debt-revenue pressure in high-U3 states does not improve labor or inflation pass fractions and regresses debt/GDP pass fraction.
- Next iteration should shift away from debt-side fiscal levers and test a narrowly targeted nominal-demand/price transmission lever guarded against low-U3 collapse.

## Iteration 7 Calibration Attempt (Pass B: Narrow Pricing Transmission Probe)

Date: 2026-02-24
Phase: 9
Iteration: 7

### Iteration 7 starting baseline context

Starting point remained the deterministic post-RNG-fix baseline established in Iteration 6:

- Verdict: `FAIL`
- Hard-fail seeds: `1/5` (`seed=42`, `debt_explosion`)
- Critical pass fractions:
  - `anchor.labor.unemployment_u3`: `1/5`
  - `anchor.labor.participation`: `1/5`
  - `anchor.fiscal.debt_to_gdp`: `1/5`
- Persistent misses: deflation (`anchor.prices.inflation_yoy: 0/5`), nominal GDP (`0/5`), homeownership (`0/5`).

### Attempt H (reverted): narrow pricing target/reversion uplift via YAML

Edited `config/parameters.yaml` temporarily with:

- `pricing.target_markup: 0.30` (from default `0.28`)
- `pricing.markup_reversion_speed: 0.08` (from default `0.06`)

Rationale:

- Run a narrowly scoped nominal-demand/price-transmission probe without touching labor-force transitions, wage floor rules, or fiscal debt-state switches.
- Raise effective markup anchor modestly and make convergence to that anchor faster, aiming to reduce chronic deflation while avoiding the prior near-zero-U3 collapse mode.

Strict anchor result after Attempt H (`generated_at=2026-02-24T04:45:26Z`, verdict `FAIL`):

- Hard-fail seeds: `0/5` (improved from baseline `1/5`)
- Critical pass fractions:
  - `anchor.labor.unemployment_u3`: `1/5` (unchanged)
  - `anchor.labor.participation`: `0/5` (regressed from `1/5`)
  - `anchor.fiscal.debt_to_gdp`: `0/5` (regressed from `1/5`)
- Noncritical directionality:
  - `anchor.prices.inflation_yoy`: `0/5` (unchanged; still deflationary)
  - `anchor.firm.establishment_count_proxy`: `2/5` (unchanged)
  - `anchor.housing.homeownership_rate`: `0/5` (unchanged)

Seed-level behavior under Attempt H (U3, LFPR, debt/GDP, nominal GDP, inflation):

- `42`: `2.2007`, `73.1408`, `0.3290`, `6335.8460`, `-2.6857`
- `123`: `2.7454`, `69.7567`, `0.2695`, `5623.8772`, `-3.9352`
- `456`: `7.0167`, `58.0183`, `0.6386`, `2825.9578`, `-3.6440`
- `789`: `10.6870`, `57.7842`, `0.8366`, `3173.7408`, `-3.8444`
- `101112`: `0.4588`, `80.0042`, `0.1063`, `9251.7705`, `-3.5219`

Interpretation:

- Attempt H removed the seed-42 hard fail but did so by shifting multiple seeds into opposite labor/debt regimes (very low debt/GDP with high LFPR in some seeds, weak participation with high debt in others), reducing cross-seed critical consistency.
- Inflation stayed out of band in all seeds, so the nominal-price objective was not met.
- Because critical pass fractions regressed (`participation` and `debt_to_gdp`), retention criteria were not satisfied.

Decision: **Reverted** all Attempt H YAML overrides (not retained).

### Re-baseline confirmation after revert

Re-ran strict anchor immediately after reverting `config/parameters.yaml` (`generated_at=2026-02-24T04:48:09Z`).

- Returned exactly to deterministic baseline:
  - Verdict: `FAIL`
  - Hard-fail seeds: `1/5` (`seed=42`, `debt_explosion`)
  - Critical pass fractions:
    - `anchor.labor.unemployment_u3`: `1/5`
    - `anchor.labor.participation`: `1/5`
    - `anchor.fiscal.debt_to_gdp`: `1/5`
  - `anchor.prices.inflation_yoy`: `0/5`

Per-seed U3/LFPR/debt/nominal GDP/inflation restored exactly:

- `42`: `13.7541`, `64.7121`, `0.9185`, `3549.9925`, `-3.7827` (hard fail)
- `123`: `1.8872`, `76.6267`, `0.1762`, `6417.7905`, `-4.2740`
- `456`: `2.3054`, `68.5108`, `0.4394`, `5899.1493`, `-4.5236`
- `789`: `7.4576`, `60.9350`, `0.6106`, `3684.2016`, `-2.5056`
- `101112`: `13.0015`, `52.1525`, `1.2089`, `2576.3015`, `-5.5880`

### Iteration 7 conclusion

- Executed one bounded Pass-B calibration probe and rejected it.
- No calibration or code changes were retained.
- Pattern remains unchanged: small global pricing anchor shifts can remove one hard fail but increase critical cross-seed inconsistency without fixing deflation.
- Final iteration should target a lever that narrows labor/debt bifurcation directly (likely labor-force feasibility corridor shape) while preserving deterministic baseline and avoiding debt hard-fail migration.

## Iteration 8 Calibration Attempt (Pass A: Feasibility Corridor Shape Probe)

Date: 2026-02-24
Phase: 9
Iteration: 8

### Iteration 8 starting baseline confirmation (strict)

Ran strict anchor before edits (`generated_at=2026-02-24T04:51:20.057`):

- Verdict: `FAIL`
- Hard-fail seeds: `1/5` (`seed=42`, `debt_explosion`)
- Critical pass fractions:
  - `anchor.labor.unemployment_u3`: `1/5`
  - `anchor.labor.participation`: `1/5`
  - `anchor.fiscal.debt_to_gdp`: `1/5`
- Persistent noncritical misses:
  - `anchor.prices.inflation_yoy`: `0/5`

Baseline per-seed snapshot (U3, LFPR, debt/GDP, nominal GDP, inflation):

- `42`: `13.7541`, `64.7121`, `0.9185`, `3549.9925`, `-3.7827` (hard fail)
- `123`: `1.8872`, `76.6267`, `0.1762`, `6417.7905`, `-4.2740`
- `456`: `2.3054`, `68.5108`, `0.4394`, `5899.1493`, `-4.5236`
- `789`: `7.4576`, `60.9350`, `0.6106`, `3684.2016`, `-2.5056`
- `101112`: `13.0015`, `52.1525`, `1.2089`, `2576.3015`, `-5.5880`

### Attempt I (reverted): narrow labor-force feasibility corridor overrides in YAML

Edited `config/parameters.yaml` temporarily with:

- `labor_force.feasible_u3_ceiling: 0.20` (default `0.30`)
- `labor_force.feasible_lfpr_floor: 0.52` (default `0.45`)
- `labor_force.feasible_lfpr_ceiling: 0.76` (default `0.80`)
- `labor_force.feasibility_feedback_gain: 9.0` (default `8.0`)

Rationale:

- Run one tightly bounded Pass-A probe to compress labor-feasibility corridor behavior across seeds without changing labor-market matching logic or debt-side fiscal switches.
- Explicitly test whether corridor tightening can reduce cross-seed U3/LFPR bifurcation and avoid hard-fail migration.

Strict anchor result after Attempt I (`generated_at=2026-02-24T04:54:33.187`, verdict `FAIL`):

- Hard-fail seeds: `2/5` (regressed from `1/5`)
- Critical pass fractions regressed to zero:
  - `anchor.labor.unemployment_u3`: `0/5`
  - `anchor.labor.participation`: `0/5`
  - `anchor.fiscal.debt_to_gdp`: `0/5`
- Additional noncritical regression:
  - `anchor.firm.establishment_count_proxy`: `0/5` (from baseline `2/5`)
- Inflation remained out of band (`anchor.prices.inflation_yoy`: `0/5`).

Seed-level behavior under Attempt I (U3, LFPR, debt/GDP, nominal GDP, inflation):

- `42`: `12.1880`, `61.5971`, `1.0152`, `3452.2478`, `-4.3395`
- `123`: `14.3885`, `70.1796`, `0.8457`, `3983.2685`, `-2.2958`
- `456`: `13.7121`, `62.2717`, `1.0900`, `3373.6514`, `-4.0626`
- `789`: `11.2636`, `58.3538`, `0.9296`, `3086.8826`, `-3.5781`
- `101112`: `16.0443`, `60.7058`, `1.1484`, `3066.9716`, `-3.4860`

Decision: **Reverted** all Attempt I YAML overrides (not retained).

### Re-baseline confirmation after revert

Re-ran strict anchor immediately after removing Attempt I overrides (`generated_at=2026-02-24T04:57:06.469`).

- Returned exactly to deterministic baseline:
  - Verdict: `FAIL`
  - Hard-fail seeds: `1/5` (`seed=42`, `debt_explosion`)
  - Critical pass fractions:
    - `anchor.labor.unemployment_u3`: `1/5`
    - `anchor.labor.participation`: `1/5`
    - `anchor.fiscal.debt_to_gdp`: `1/5`
  - `anchor.prices.inflation_yoy`: `0/5`

Per-seed U3/LFPR/debt/nominal GDP/inflation restored exactly:

- `42`: `13.7541`, `64.7121`, `0.9185`, `3549.9925`, `-3.7827` (hard fail)
- `123`: `1.8872`, `76.6267`, `0.1762`, `6417.7905`, `-4.2740`
- `456`: `2.3054`, `68.5108`, `0.4394`, `5899.1493`, `-4.5236`
- `789`: `7.4576`, `60.9350`, `0.6106`, `3684.2016`, `-2.5056`
- `101112`: `13.0015`, `52.1525`, `1.2089`, `2576.3015`, `-5.5880`

### Iteration 8 conclusion

- Executed one bounded Pass-A feasibility-corridor probe and rejected it.
- No calibration changes were retained.
- Across eight calibration iterations, all retained work remains the deterministic RNG-hygiene fix and its regression test; no multi-seed-safe calibration adjustment has yet improved strict anchor critical pass fractions without introducing compensating regressions.

## Iteration 2 (Current Directive): Step 1 Regime Map and Bifurcation Diagnostics

Date: 2026-02-24  
Phase: 9  
Inner Iteration: 2

### Scope constraint

- Executed as diagnosis-only iteration per directive.
- No simulation-structure parameter tuning retained.
- Added a standalone artifact generator only: `scripts/realism_scorecard/diagnose_phase9_regime_bifurcation.jl`.

### Baseline anchor gate reference (strict)

Command:

`julia --project=. scripts/realism_scorecard/evaluate_anchor_gate.jl --strict`

Result artifact (`generated_at=2026-02-24T05:09:45.507`):

- Verdict: `FAIL`
- Threshold metrics passing: `0/12`
- Critical metrics below threshold: `3`
- Noncritical metrics below threshold: `9`
- Hard-fail seeds: `1/5` (`seed=42`, `debt_explosion`)
- Strict errors: `0`

### New diagnostic artifact package (Step 1 deliverable)

Command:

`julia --project=. scripts/realism_scorecard/diagnose_phase9_regime_bifurcation.jl`

Generated:

1. `docs/realism_scorecard/artifacts/phase9/seed_regime_monthly_profile_20260224T051826.csv`
2. `docs/realism_scorecard/artifacts/phase9/seed_regime_snapshots_20260224T051826.csv`
3. `docs/realism_scorecard/artifacts/phase9/seed_regime_divergence_20260224T051826.csv`
4. `docs/realism_scorecard/artifacts/phase9/phase9_regime_map.md`

Coverage in artifact:

- Per-seed monthly trajectories (all 480 post-warmup months) for:
  - `U3`
  - `LFPR`
  - `active_firm_count`
  - `annual_nominal_gdp`
  - `debt_to_gdp`
- Regular snapshots every `60` months (+ month `1` and `480`).
- Labor transition flow counters each month (including `employed->unemployed`, `unemployed->employed`, discouraged/caregiver transitions).
- Firm entry/exit counts each month (`entries`, `exits`, `net`, `entry_exit_ratio`).

### Divergence timing (first sustained 12-month crossing)

From `phase9_regime_map.md`:

- `U3` range > `5pp`: month `1` (`1986`, early)
- `LFPR` range > `8pp`: month `1` (`1986`, early)
- `Nominal GDP` max/min > `1.5x`: month `1` (`1986`, early)
- `Debt/GDP` range > `0.35`: month `6` (`1986`, early)
- `Active firm count` range > `500`: month `342` (`2014`, late)

Interpretation:

- Primary cross-seed bifurcation is **early** (immediately post-warmup / first simulation year) in labor-output-fiscal indicators.
- Firm-count divergence is mostly a **late** amplifier, not the first split point.

### Reproducible regime taxonomy

Early-window regime classes (months `1..120`) with explicit rules:

- `tight_labor`: `u3 <= 4.0` and `lfpr >= 67.0`
- `slack_labor`: `u3 >= 9.0` or `lfpr <= 58.0` or `debt/gdp >= 0.9`
- else `mixed_transition`

Classification from artifact:

- `seed 42` -> `slack_labor` (early_u3 `11.974`, early_lfpr `60.264`, early_debt/gdp `1.707`)
- `seed 123` -> `tight_labor` (early_u3 `1.325`, early_lfpr `78.373`, early_debt/gdp `0.282`)
- `seed 456` -> `tight_labor` (early_u3 `1.903`, early_lfpr `76.355`, early_debt/gdp `0.475`)
- `seed 789` -> `tight_labor` (early_u3 `3.607`, early_lfpr `73.378`, early_debt/gdp `0.497`)
- `seed 101112` -> `mixed_transition` (early_u3 `5.474`, early_lfpr `67.797`, early_debt/gdp `0.890`)

### Labor transitions and firm churn signals (mechanism focus)

From first-10y vs last-10y transition summaries:

- All seeds show strongly negative early `net_unemp_flow`, then near-neutral or positive late values for weak seeds (`42`, `101112`), indicating early transition asymmetry is a key split driver.
- Weak/mixed seeds (`42`, `101112`) show late positive `net_unemp_flow` (re-adding unemployment pressure), while tight seeds are mostly negative/neutral late.
- Late firm net change is positive in several seeds (`456`, `789`, `101112`), reinforcing that firm dynamics increasingly diverge after the initial labor split.

### Step 1 conclusion

- Requested regime profile artifact is complete and reproducible.
- Seed divergence timing is localized primarily to the **first year** post-warmup for labor/output/debt indicators.
- Regime classes are now explicit and reproducible (`slack/tight/mixed`) using early-window criteria, with per-seed transition evidence.
- Step 2 should instrument labor transition rule activation and firm-entry gating around months `1..24` to isolate exact tipping triggers.

## Iteration 3 (Current Directive): Step 2 Tipping-Point Mechanism Tracing

Date: 2026-02-24  
Phase: 9  
Inner Iteration: 3

### Scope constraint

- Executed as diagnosis-only iteration.
- No retained simulation-logic parameter changes.
- Extended existing diagnostic generator:
  - `scripts/realism_scorecard/diagnose_phase9_regime_bifurcation.jl`

### Baseline anchor gate reference (strict)

Command:

`julia --project=. scripts/realism_scorecard/evaluate_anchor_gate.jl --strict`

Result artifact (`generated_at=2026-02-24T05:30:33Z`):

- Verdict: `FAIL`
- Threshold metrics passing: `0/12`
- Critical metrics below threshold: `3`
- Noncritical metrics below threshold: `9`
- Hard-fail seeds: `1/5` (`seed=42`, `debt_explosion`)
- Strict errors: `0`

### Step 2 artifact package (tipping instrumentation)

Command:

`julia --project=. scripts/realism_scorecard/diagnose_phase9_regime_bifurcation.jl`

Generated (`20260224T052614`):

1. `docs/realism_scorecard/artifacts/phase9/seed_regime_monthly_profile_20260224T052614.csv`
2. `docs/realism_scorecard/artifacts/phase9/seed_regime_snapshots_20260224T052614.csv`
3. `docs/realism_scorecard/artifacts/phase9/seed_regime_divergence_20260224T052614.csv`
4. `docs/realism_scorecard/artifacts/phase9/seed_regime_tipping_trace_20260224T052614.csv`
5. `docs/realism_scorecard/artifacts/phase9/seed_regime_tipping_summary_20260224T052614.csv`
6. `docs/realism_scorecard/artifacts/phase9/phase9_regime_map.md`
7. `docs/realism_scorecard/artifacts/phase9/phase9_tipping_trace.md`

### Instrumentation added (Step 2 requirements)

- Labor-market tipping proxies (per seed, per month):
  - Hiring-cap regime (`hiring_cap_rate`, `hiring_match_prob`, emergency-cap active flag)
  - U3/LFPR feasibility pressure (`u3_emergency_pressure`, near-emergency-floor, exit-smoothing zone flag)
  - Net unemployment transition pressure (`net_unemp_flow`)

- Firm churn/entry tipping proxies:
  - Entry-gate unemployment block (`nonemployment_rate < min_unemployment_for_entry`)
  - Entry/exit inversion (`firm_entries < firm_exits` when exits > 0)
  - Existing churn signals retained (`entry_exit_ratio`, net change)

- Debt/GDP decomposition (month-over-month):
  - `debt_ratio_delta`
  - debt-stock contribution (`debt_ratio_debt_side`)
  - denominator contribution (`debt_ratio_gdp_side`)
  - decomposition residual for accounting check

### Step 2 seed-level findings (months 1..24 / 1..120)

From `seed_regime_tipping_summary_20260224T052614.csv`:

- Labor split remains immediate and class-consistent:
  - `seed 42` (slack): high-U3 share `1.000`
  - `seed 101112` (mixed): high-U3 share `1.000`, low-LFPR share `1.000`

- Entry/exit inversion is concentrated in weak/mixed seeds:
  - `seed 42`: inversion share `0.500`
  - `seed 101112`: inversion share `0.708`
  - `seed 789`: inversion share `0.792` despite tight-labor early class

- Entry gate block by low nonemployment did not activate (`0.000` across seeds in months `1..24`).

- Debt/GDP early-rise attribution (`1..120`) is debt-stock-dominant in all seeds under this decomposition:
  - `seed 42`: rise `+331.4pp` (`debt_side +280.1pp`, `gdp_side +123.1pp`)
  - `seed 101112`: rise `+153.1pp` (`debt_side +183.7pp`, `gdp_side +13.9pp`)
  - Tight seeds show smaller but still positive debt-side dominance.

### Ranked mechanism drivers with code-level loci

From `phase9_tipping_trace.md`:

1. Early labor-state split (U3/LFPR corridor) — affected seed share `0.400`
   - loci: `src/econsim/markets/labor_market.jl:560`, `src/econsim/markets/labor_market.jl:700`
2. Entry/exit inversion (churn pressure) — affected seed share `0.400`
   - locus: `src/econsim/dynamics/firm_dynamics.jl:878`
3. Tight hiring-cap floor activation — affected seed share `0.000`
   - locus: `src/econsim/markets/labor_market.jl:560`
4. Firm-entry unemployment gate blocked — affected seed share `0.000`
   - locus: `src/econsim/dynamics/firm_dynamics.jl:690`
5. Debt/GDP denominator-collapse dominance — affected seed share `0.000` in this run
   - loci: `src/econsim/step_phases.jl:1189`, `src/econsim/metrics.jl:405`

### Iteration 3 conclusion

- Step 2 deliverable is complete: tipping-point diagnostics now include labor/firm trigger activation traces and debt-ratio decomposition by seed.
- The most actionable bifurcation drivers for Step 3 structural design are:
  - early labor-state corridor split,
  - early entry/exit inversion in weak/mixed seeds.
- Under current retained baseline, debt-ratio deterioration appears debt-stock-led rather than denominator-led in the first 10 years.

## Iteration 4 (Current Directive): Step 3 Universal Deflation Bias Diagnosis

Date: 2026-02-24  
Phase: 9  
Inner Iteration: 4

### Scope constraint

- Executed as diagnosis-only iteration for Step 3.
- No retained simulation-logic or runtime-parameter calibration changes.
- Extended diagnostic generator only:
  - `scripts/realism_scorecard/diagnose_phase9_regime_bifurcation.jl`

### Baseline anchor gate reference (strict)

Command:

`julia --project=. scripts/realism_scorecard/evaluate_anchor_gate.jl --strict`

Result artifact (`generated_at=2026-02-24T05:35:00.269`):

- Verdict: `FAIL`
- Threshold metrics passing: `0/12`
- Critical metrics below threshold: `3`
- Noncritical metrics below threshold: `9`
- Hard-fail seeds: `1/5` (`seed=42`, `debt_explosion`)
- Strict errors: `0`

### Step 3 artifact package (deflation diagnostics)

Command:

`julia --project=. scripts/realism_scorecard/diagnose_phase9_regime_bifurcation.jl`

Generated (`20260224T053513`):

1. `docs/realism_scorecard/artifacts/phase9/seed_regime_monthly_profile_20260224T053513.csv`
2. `docs/realism_scorecard/artifacts/phase9/seed_regime_snapshots_20260224T053513.csv`
3. `docs/realism_scorecard/artifacts/phase9/seed_regime_divergence_20260224T053513.csv`
4. `docs/realism_scorecard/artifacts/phase9/seed_regime_tipping_trace_20260224T053513.csv`
5. `docs/realism_scorecard/artifacts/phase9/seed_regime_tipping_summary_20260224T053513.csv`
6. `docs/realism_scorecard/artifacts/phase9/seed_regime_deflation_trace_20260224T053513.csv`
7. `docs/realism_scorecard/artifacts/phase9/seed_regime_deflation_summary_20260224T053513.csv`
8. `docs/realism_scorecard/artifacts/phase9/phase9_regime_map.md`
9. `docs/realism_scorecard/artifacts/phase9/phase9_tipping_trace.md`
10. `docs/realism_scorecard/artifacts/phase9/phase9_deflation_trace.md`

### Instrumentation added for Step 3

Deflation transmission trace rows now include (per seed, per month):

- Price path:
  - `monthly_inflation` (from `metrics.inflation`)
  - `is_deflation`
- Wage transmission:
  - `wage_growth_mom`
  - `wage_slack_signal`
- Demand/production transmission:
  - `demand_growth_mom`
  - `production_growth_mom`
  - `demand_weak_signal`
- Markup/inventory channels:
  - `markup_delta`
  - `markup_compression_signal`
  - `inventory_growth_mom`, `inventory_months`
  - `inventory_overhang_signal`
  - `supply_demand_gap_ratio`

### Step 3 seed-level findings

From `phase9_deflation_trace.md` and `seed_regime_deflation_summary_20260224T053513.csv`:

- Universal deflation remains present in all seeds:
  - `deflation_share_1_120`: `0.842..0.975`
  - `deflation_share_full`: `0.650..0.798`
- Early monthly inflation is negative for every seed:
  - `avg_monthly_inflation_1_120`: `-0.247..-0.123`
- Late-period monthly inflation remains negative in all seeds:
  - `avg_monthly_inflation_y35_40`: `-0.163..-0.030`

Ranked deflation pressure drivers (affected seed share):

1. Wage drift below stabilization floor: `0.400`
2. Markup compression under persistent slack: `0.200`
3. Weak nominal demand growth: `0.000`
4. Inventory overhang/supply-demand gap: `0.000`

### Mechanism-level interpretation

- The current baseline deflation bias appears more consistent with wage/markup transmission behavior than with broad demand-collapse or inventory-overhang channels under this diagnostic framing.
- Weak-demand and inventory-overhang indicators are present but not dominant at the selected trigger thresholds.
- Structural intervention design for next step should prioritize guarded wage-floor and markdown-reversion mechanisms over broad demand-force scalars.

### Step 3 conclusion

- Step 3 deliverable is complete: price/wage/demand transmission decomposition artifacts exist with seed-level summaries and ranked drivers.
- No structural change retained in this iteration (diagnosis-only by scope).
- Next step should proceed to mechanism-level homeownership overshoot diagnosis (Step 4) while preserving deterministic seeded baseline.

## Iteration 5 (Current Directive): Step 4 Homeownership Overshoot Diagnosis

Date: 2026-02-24  
Phase: 9  
Inner Iteration: 5

### Scope constraint

- Executed as diagnosis-only iteration for Step 4.
- No retained simulation-logic or runtime-parameter calibration changes.
- Extended diagnostic generator only:
  - `scripts/realism_scorecard/diagnose_phase9_regime_bifurcation.jl`

### Baseline anchor gate reference (strict)

Command:

`julia --project=. scripts/realism_scorecard/evaluate_anchor_gate.jl --strict`

Result artifact (`generated_at=2026-02-24T05:42:14.997`):

- Verdict: `FAIL`
- Threshold metrics passing: `0/12`
- Critical metrics below threshold: `3`
- Noncritical metrics below threshold: `9`
- Hard-fail seeds: `1/5` (`seed=42`, `debt_explosion`)
- Strict errors: `0`

Per-seed baseline snapshot (U3, LFPR, debt/GDP, nominal GDP, inflation):

- `42`: `13.7541`, `64.7121`, `0.9185`, `3549.9925`, `-3.7827` (hard fail)
- `123`: `1.8872`, `76.6267`, `0.1762`, `6417.7905`, `-4.2740`
- `456`: `2.3054`, `68.5108`, `0.4394`, `5899.1493`, `-4.5236`
- `789`: `7.4576`, `60.9350`, `0.6106`, `3684.2016`, `-2.5056`
- `101112`: `13.0015`, `52.1525`, `1.2089`, `2576.3015`, `-5.5880`

### Step 4 artifact package (homeownership diagnostics)

Command:

`julia --project=. scripts/realism_scorecard/diagnose_phase9_regime_bifurcation.jl`

Generated (`20260224T053954`):

1. `docs/realism_scorecard/artifacts/phase9/seed_regime_monthly_profile_20260224T053954.csv`
2. `docs/realism_scorecard/artifacts/phase9/seed_regime_snapshots_20260224T053954.csv`
3. `docs/realism_scorecard/artifacts/phase9/seed_regime_divergence_20260224T053954.csv`
4. `docs/realism_scorecard/artifacts/phase9/seed_regime_tipping_trace_20260224T053954.csv`
5. `docs/realism_scorecard/artifacts/phase9/seed_regime_tipping_summary_20260224T053954.csv`
6. `docs/realism_scorecard/artifacts/phase9/seed_regime_deflation_trace_20260224T053954.csv`
7. `docs/realism_scorecard/artifacts/phase9/seed_regime_deflation_summary_20260224T053954.csv`
8. `docs/realism_scorecard/artifacts/phase9/seed_regime_homeownership_trace_20260224T053954.csv`
9. `docs/realism_scorecard/artifacts/phase9/seed_regime_homeownership_summary_20260224T053954.csv`
10. `docs/realism_scorecard/artifacts/phase9/phase9_regime_map.md`
11. `docs/realism_scorecard/artifacts/phase9/phase9_tipping_trace.md`
12. `docs/realism_scorecard/artifacts/phase9/phase9_deflation_trace.md`
13. `docs/realism_scorecard/artifacts/phase9/phase9_homeownership_trace.md`

### Instrumentation added for Step 4

Homeownership trace rows now include (per seed, per month):

- Housing stock/price state:
  - `homeownership_rate`
  - `target_homeownership_rate`
  - `homeownership_gap_pp`
  - `home_price_to_income`
  - `home_price_index`
- Flow/transition proxies:
  - `owner_stock_delta_pp`
  - `owner_growth_signal`
  - `overshoot_signal`
  - `overshoot_growth_signal`
- Affordability/leverage/credit stress:
  - `avg_ltv`
  - `high_ltv_signal`
  - `total_mortgage_debt`
  - `mortgage_debt_to_gdp`
  - `foreclosures_this_month`
  - `foreclosures_per_1k_homeowners`
  - `low_foreclosure_signal`

### Step 4 seed-level findings

From `phase9_homeownership_trace.md` and `seed_regime_homeownership_summary_20260224T053954.csv`:

- Homeownership overshoot is universal and persistent across all seeds:
  - `overshoot_share_1_120 = 1.000` for all seeds
  - `overshoot_share_full = 1.000` for all seeds
- Overshoot magnitude is large and worsens late in horizon:
  - `avg_gap_pp_1_120`: `+8.081 .. +9.730`
  - `avg_gap_pp_y35_40`: `+12.572 .. +14.410`
- Foreclosure correction remains weak while overshoot persists:
  - `low_foreclosure_share_1_120`: `0.883 .. 0.942`
- Overshoot with continued owner-stock growth is active in a majority of seeds:
  - `overshoot_growth_share_1_120`: `0.083 .. 0.692`

Ranked overshoot drivers (affected seed share):

1. Target-feedback overshoot persistence: `1.000`
2. Foreclosure correction too weak during overshoot: `1.000`
3. Net owner additions while already overshot: `0.600`
4. Price-to-income stretch during overshoot: `0.600`
5. High homeowner leverage (LTV channel): `0.000`

### Mechanism-level interpretation

- Universal overshoot is now traced to purchase-flow persistence relative to target feedback, not to high-LTV leverage stress in this baseline.
- The dominant pattern is a structural transition imbalance: owner inflows remain active in overshoot states while outflows (foreclosure correction) are too weak to mean-revert the stock.
- This supports Step 5 packaging around transition-friction and asymmetry mechanisms rather than direct target forcing or debt-side levers.

### Step 4 conclusion

- Step 4 deliverable is complete: homeownership mechanism diagnostics are now integrated into the Phase 9 artifact pipeline with ranked code-level drivers.
- No structural change retained in this iteration (diagnosis-only by scope).
- Next step should execute Step 5 convergence package design by combining retained diagnostic evidence from labor split, churn inversion, deflation transmission, and homeownership transition imbalance.

## Iteration 6 (Current Directive): Step 5 Cross-Seed Convergence Package Probe

Date: 2026-02-24  
Phase: 9  
Inner Iteration: 6

### Scope

- Executed Step 5 as a bounded structural package probe, then retained only what met convergence criteria.
- Tested (temporarily) two mechanism-level changes derived from Steps 3-4 diagnostics:
  - Deflation channel probe: slack-state wage-cut dampening guard in `wage_dynamics`.
  - Homeownership channel probe: asymmetric overshoot damping and overshoot-state zero-inflow allowance in `process_home_purchases!`.

### Attempt J (reverted): combined Step 5 structural package

Temporary implementation (not retained):

1. Wage deflation guard (structure)
- Added optional slack/deflation wage-cut dampening path (passed into `update_wages!`).

2. Homeownership overshoot asymmetry (structure)
- Added asymmetric ownership feedback gains (stronger damping above target).
- Allowed `n_to_buy = 0` while overshot (removed forced minimum one buyer in overshoot states).

Strict anchor result after Attempt J (`generated_at=2026-02-24T05:50:53Z`):

- Verdict: `FAIL`
- Hard-fail seeds: `1/5` (migrated to `seed=456`, `debt_explosion`)
- Critical pass fractions regressed:
  - `anchor.labor.unemployment_u3`: `0/5`
  - `anchor.labor.participation`: `0/5`
  - `anchor.fiscal.debt_to_gdp`: `0/5`
- Noncritical outcomes:
  - `anchor.housing.homeownership_rate`: remained `0/5`
  - `anchor.prices.inflation_yoy`: remained `0/5`

Seed snapshot (U3, LFPR, debt/GDP, nominal GDP, inflation, homeownership):
- `42`: `11.0960`, `70.0667`, `0.7855`, `4102.0367`, `-3.9231`, `70.7279`
- `123`: `9.1375`, `70.1150`, `0.6913`, `4222.1497`, `-5.9194`, `70.4133`
- `456`: `16.8858`, `63.6758`, `1.1276`, `3205.1519`, `-3.5366`, `71.5892` (hard fail)
- `789`: `9.3245`, `68.2888`, `0.7215`, `4117.9443`, `-5.4238`, `70.7829`
- `101112`: `5.9036`, `57.5333`, `0.6126`, `3191.1799`, `-3.7688`, `72.8008`

Decision: **Rejected and reverted Attempt J**.

### Attempt K (reverted): isolate housing-only structural change

To isolate package components, disabled wage deflation guard default and re-ran strict anchor while keeping housing overshoot asymmetry active.

Strict anchor result (`generated_at=2026-02-24T05:56:45Z`):

- Verdict: `FAIL`
- Hard-fail seeds: `0/5` (improved hard-fail count)
- But critical thresholds still regressed vs baseline:
  - `anchor.labor.unemployment_u3`: `0/5`
  - `anchor.labor.participation`: `1/5`
  - `anchor.fiscal.debt_to_gdp`: `0/5`

Decision: **Rejected and reverted Attempt K**.

### Re-baseline confirmation after full revert

All Step 5 structural edits were reverted.

Strict anchor result after revert (`generated_at=2026-02-24T06:00:15Z`):

- Returned to deterministic baseline shape used in prior iterations:
  - Verdict: `FAIL`
  - Hard-fail seeds: `1/5` (`seed=42`, `debt_explosion`)
  - Critical pass fractions:
    - `anchor.labor.unemployment_u3`: `1/5`
    - `anchor.labor.participation`: `1/5`
    - `anchor.fiscal.debt_to_gdp`: `1/5`

### Required validation command outcomes (post-revert)

1. `julia --project=. scripts/scenarios/test_phase1_quick.jl`
- **PASS (execution)**
- Year-40 remains macro-misaligned (known Phase 9 state; high unemployment and anchor mismatch).

2. `julia --project=. test/test_runtime_parameters.jl`
- **PASS** (`47/47`)

3. `julia --project=. test/test_baseline_regression.jl`
- **FAIL** (known low-U3 regression guard):
  - `final.unemployment_rate_u3 = 0.010999 < 0.02`
  - `trailing_avg_unemp_u3 = 0.011559 < 0.02`

4. `CHECK=1 julia --project=. scripts/generate_parameter_reference.jl`
- **PASS** (`Parameter reference is up to date`)

### Iteration 6 conclusion

- Step 5 convergence package probe was executed and evaluated.
- Both bounded structural variants (combined and isolated) failed retention criteria due critical-anchor regressions, despite temporary hard-fail reduction in one variant.
- **No simulator structural change retained** from this iteration.
- Next Step 5 work should likely target a more local intervention at early labor-state split/entry-exit inversion coupling (months `1..24`) before retrying broad cross-channel packaging.

## Iteration 7 (Current Directive): Step 6 Phase 9.5 Handoff Criteria and Baseline Freeze

Date: 2026-02-24  
Phase: 9  
Inner Iteration: 7

### Scope

- Executed Step 6 handoff formalization using existing Phase 9 diagnostics and current strict anchor artifact.
- No retained simulator structural/parameter changes.
- Extended diagnostic artifact generator to emit a handoff decision/report:
  - `scripts/realism_scorecard/diagnose_phase9_regime_bifurcation.jl`

### Code/Artifact changes retained

1. Added handoff output path and generator support
- New generated artifact:
  - `docs/realism_scorecard/artifacts/phase9/phase9_handoff.md`

2. Added anchor snapshot parsing in diagnostic script
- Reads `docs/realism_scorecard/artifacts/anchor_gate/anchor_gate_results.csv` to extract:
  - hard-fail seed count
  - per-metric pass fractions

3. Added convergence-dispersion baselining in diagnostic script
- Computes early-window (`months 1..24`) and late-window (`months 421..480`) mean dispersion for:
  - U3 range (pp)
  - debt/GDP range
  - nominal GDP max/min ratio

4. Added explicit Step 6 go/no-go criteria and bounded Phase 9.5 corridors
- `phase9_handoff.md` now reports:
  - `GO` vs `NO_GO`
  - blocking reasons
  - convergence baseline snapshot
  - bounded Phase 9.5-safe calibration corridors
  - explicit re-entry criteria

### Baseline anchor reference used in this iteration

Command:

`julia --project=. scripts/realism_scorecard/evaluate_anchor_gate.jl --strict`

Result artifact (`generated_at=2026-02-24T06:05:31Z`):

- Verdict: `FAIL`
- Hard-fail seeds: `1/5` (`seed=42`, `debt_explosion`)
- Critical pass fractions:
  - `anchor.labor.unemployment_u3`: `1/5`
  - `anchor.labor.participation`: `1/5`
  - `anchor.fiscal.debt_to_gdp`: `1/5`
- Universal-bias pass fractions:
  - `anchor.prices.inflation_yoy`: `0/5`
  - `anchor.housing.homeownership_rate`: `0/5`

### Step 6 artifact package (post-change)

Command:

`julia --project=. scripts/realism_scorecard/diagnose_phase9_regime_bifurcation.jl`

Generated (`20260224T060724`):

1. `docs/realism_scorecard/artifacts/phase9/seed_regime_monthly_profile_20260224T060724.csv`
2. `docs/realism_scorecard/artifacts/phase9/seed_regime_snapshots_20260224T060724.csv`
3. `docs/realism_scorecard/artifacts/phase9/seed_regime_divergence_20260224T060724.csv`
4. `docs/realism_scorecard/artifacts/phase9/seed_regime_tipping_trace_20260224T060724.csv`
5. `docs/realism_scorecard/artifacts/phase9/seed_regime_tipping_summary_20260224T060724.csv`
6. `docs/realism_scorecard/artifacts/phase9/seed_regime_deflation_trace_20260224T060724.csv`
7. `docs/realism_scorecard/artifacts/phase9/seed_regime_deflation_summary_20260224T060724.csv`
8. `docs/realism_scorecard/artifacts/phase9/seed_regime_homeownership_trace_20260224T060724.csv`
9. `docs/realism_scorecard/artifacts/phase9/seed_regime_homeownership_summary_20260224T060724.csv`
10. `docs/realism_scorecard/artifacts/phase9/phase9_regime_map.md`
11. `docs/realism_scorecard/artifacts/phase9/phase9_tipping_trace.md`
12. `docs/realism_scorecard/artifacts/phase9/phase9_deflation_trace.md`
13. `docs/realism_scorecard/artifacts/phase9/phase9_homeownership_trace.md`
14. `docs/realism_scorecard/artifacts/phase9/phase9_handoff.md`

### Step 6 decision outcome

From `phase9_handoff.md`:

- Handoff status: **`NO_GO`**
- Blocking reasons:
  - hard-fail seeds present (`1/5`)
  - critical anchor pass fractions below threshold (`u3=0.2`, `lfpr=0.2`, `debt=0.2`)
  - universal deflation persists across all seeds
  - universal homeownership overshoot persists across all seeds

Convergence snapshot in handoff artifact:

- Early-window mean dispersion (`1..24`):
  - `u3_range = 13.412pp`
  - `debt_to_gdp_range = 0.727`
  - `nominal_gdp_ratio = 2.244x`
- Late-window mean dispersion (`421..480`):
  - `u3_range = 0.864pp`
  - `debt_to_gdp_range = 0.204`
  - `nominal_gdp_ratio = 1.201x`
- Early bifurcation pressure shares:
  - `labor_split = 0.4`
  - `entry_exit_inversion = 0.4`

### Phase 9.5 bounded corridors captured

`phase9_handoff.md` now records provisional bounded corridors, including:

- pricing corridor caps (`target_markup`, `markup_reversion_speed`) with small positive-only deltas
- labor feasibility corridor freeze at current baseline values
- housing target freeze at current baseline value pending structural transition fixes
- debt-state fiscal sweep freeze while early debt drift remains debt-stock dominant

### Iteration 7 conclusion

- Step 6 deliverable is now implemented and reproducible via the Phase 9 diagnostic script.
- Current evidence remains `NO_GO` for Phase 9.5 re-entry under explicit criteria.
- No simulator economic logic changes were retained in this iteration; retained changes are diagnostic/handoff artifact infrastructure only.

## Iteration 8 (Current Directive): Early Labor/Firm Coupling Localization (Months 1..24)

Date: 2026-02-24  
Phase: 9  
Inner Iteration: 8

### Scope

- Executed a focused Step 5 follow-up to localize early bifurcation coupling between labor transitions, firm churn inversion, and debt-ratio drift in months `1..24`.
- No retained simulator structural/parameter calibration changes.
- Extended diagnostic artifact generator only:
  - `scripts/realism_scorecard/diagnose_phase9_regime_bifurcation.jl`

### Baseline anchor reference (strict)

Command:

`julia --project=. scripts/realism_scorecard/evaluate_anchor_gate.jl --strict`

Result artifact (`generated_at=2026-02-24T06:13:56Z`):

- Verdict: `FAIL`
- Hard-fail seeds: `1/5` (`seed=42`, `debt_explosion`)
- Critical pass fractions:
  - `anchor.labor.unemployment_u3`: `1/5`
  - `anchor.labor.participation`: `1/5`
  - `anchor.fiscal.debt_to_gdp`: `1/5`
- Universal-bias pass fractions:
  - `anchor.prices.inflation_yoy`: `0/5`
  - `anchor.housing.homeownership_rate`: `0/5`

### Retained diagnostic enhancement

Added early coupling diagnostics to the Phase 9 generator:

- New CSV outputs:
  - `seed_regime_early_coupling_trace_<timestamp>.csv`
  - `seed_regime_early_coupling_summary_<timestamp>.csv`
- New markdown report:
  - `phase9_early_coupling_trace.md`

New Step-5-follow-up signals (months `1..24`):

- `positive_unemp_flow` (`net_unemp_flow > 0`)
- `entry_exit_inversion`
- `debt_rising` (`debt_ratio_delta > 0`)
- `hiring_floor_binding`
- `slack_state`
- `coupling_score = positive_unemp_flow + entry_exit_inversion + debt_rising` (0..3)
- `coupled_stress_signal = (coupling_score >= 2) AND (slack_state OR hiring_floor_binding)`

### Step 5 follow-up artifact package

Command:

`julia --project=. scripts/realism_scorecard/diagnose_phase9_regime_bifurcation.jl`

Generated (`20260224T061335`):

1. `docs/realism_scorecard/artifacts/phase9/seed_regime_monthly_profile_20260224T061335.csv`
2. `docs/realism_scorecard/artifacts/phase9/seed_regime_snapshots_20260224T061335.csv`
3. `docs/realism_scorecard/artifacts/phase9/seed_regime_divergence_20260224T061335.csv`
4. `docs/realism_scorecard/artifacts/phase9/seed_regime_tipping_trace_20260224T061335.csv`
5. `docs/realism_scorecard/artifacts/phase9/seed_regime_tipping_summary_20260224T061335.csv`
6. `docs/realism_scorecard/artifacts/phase9/seed_regime_deflation_trace_20260224T061335.csv`
7. `docs/realism_scorecard/artifacts/phase9/seed_regime_deflation_summary_20260224T061335.csv`
8. `docs/realism_scorecard/artifacts/phase9/seed_regime_homeownership_trace_20260224T061335.csv`
9. `docs/realism_scorecard/artifacts/phase9/seed_regime_homeownership_summary_20260224T061335.csv`
10. `docs/realism_scorecard/artifacts/phase9/seed_regime_early_coupling_trace_20260224T061335.csv`
11. `docs/realism_scorecard/artifacts/phase9/seed_regime_early_coupling_summary_20260224T061335.csv`
12. `docs/realism_scorecard/artifacts/phase9/phase9_regime_map.md`
13. `docs/realism_scorecard/artifacts/phase9/phase9_tipping_trace.md`
14. `docs/realism_scorecard/artifacts/phase9/phase9_deflation_trace.md`
15. `docs/realism_scorecard/artifacts/phase9/phase9_homeownership_trace.md`
16. `docs/realism_scorecard/artifacts/phase9/phase9_early_coupling_trace.md`
17. `docs/realism_scorecard/artifacts/phase9/phase9_handoff.md`

### Early coupling findings (months 1..24)

From `phase9_early_coupling_trace.md` and `seed_regime_early_coupling_summary_20260224T061335.csv`:

- `seed 42` (`slack_labor`):
  - `first_coupled_month=2`
  - `coupled_stress_share_1_24=0.542`
  - `avg_coupling_score_1_24=1.833`
- `seed 101112` (`mixed_transition`):
  - `first_coupled_month=4`
  - `coupled_stress_share_1_24=0.708`
  - `avg_coupling_score_1_24=1.792`
- `seed 789` (`tight_labor` early class):
  - `first_coupled_month=6`
  - `coupled_stress_share_1_24=0.042`
  - very high `entry_exit_inversion_share_1_24=0.792`, but with limited coupled-stress activation due weaker slack-state co-occurrence.
- `seeds 123` and `456`:
  - `first_coupled_month=0`
  - `coupled_stress_share_1_24=0.000`

Interpretation:

- The earliest reproducible coupled-stress trigger appears in weak/mixed regimes (`42`, `101112`) by months `2..4`.
- `seed 789` shows inversion-heavy churn without full stress coupling, suggesting inversion alone is insufficient unless paired with slack/hiring-floor conditions.
- This narrows the structural intervention surface to first-year labor-transition and churn-coupling guards, rather than broad global pricing/fiscal sweeps.

### Iteration 8 conclusion

- Added and validated a dedicated early-coupling diagnostic surface for Phase 9 Step-5 follow-up.
- No simulator economic logic changes retained in this iteration; retained changes are diagnostic-only infrastructure and artifacts.
- With bounded 8/8 inner iterations exhausted and handoff still `NO_GO`, Phase 9 remains **partial** pending a new cycle focused on localized months-`1..24` labor/churn coupling interventions.

## Iteration 1 (New Directive): Structural Intervention Attempts (Independent)

Date: 2026-02-24  
Phase: 9  
Inner Iteration: 1

### Starting baseline (strict)

`generated_at=2026-02-24T06:33:18.804`

- Verdict: `FAIL`
- Hard-fail seeds: `1/5` (`seed=42`, debt explosion)
- Critical pass fractions:
  - `anchor.labor.unemployment_u3`: `1/5`
  - `anchor.labor.participation`: `1/5`
  - `anchor.fiscal.debt_to_gdp`: `1/5`
- Universal misses:
  - `anchor.prices.inflation_yoy`: `0/5`
  - `anchor.housing.homeownership_rate`: `0/5`

### Attempt L (reverted): early labor bifurcation damping (months 1..24)

Change scope:
- `src/econsim/markets/labor_market.jl`
- `src/econsim/step_phases.jl`

Mechanism:
- Added temporary month-1..24 convergence nudges to hiring cap and natural separations near the known split loci.

Strict result (`generated_at=2026-02-24T06:23:07.515`):
- Hard-fail seeds: `0/5` (improved)
- Critical pass fractions:
  - `U3`: `0/5` (regressed)
  - `LFPR`: `1/5` (unchanged)
  - `debt/GDP`: `0/5` (regressed)

Decision: **Rejected and reverted** (critical-regression fail).

### Attempt M (reverted): state-conditional deflation wage-cut guard

Change scope:
- `src/econsim/dynamics/wage_dynamics.jl`
- `src/econsim/step_phases.jl`
- `src/econsim/step.jl`
- `src/econsim/types/economy.jl`

Mechanism:
- Added temporary wage-cut dampening only when prior inflation was deflationary and unemployment slack was elevated.

Strict result (`generated_at=2026-02-24T06:26:48.547`):
- Hard-fail seeds: `0/5` (improved)
- Critical pass fractions:
  - `U3`: `2/5` (improved)
  - `LFPR`: `0/5` (regressed)
  - `debt/GDP`: `1/5` (unchanged)
- Inflation remained `0/5`.

Decision: **Rejected and reverted** (critical pass-fraction regression in LFPR).

### Attempt N (reverted): homeownership overshoot asymmetry correction

Change scope:
- `src/econsim/types/housing_market.jl`

Mechanism:
- Added temporary overshoot-state purchase suppression and overshoot-conditioned foreclosure acceleration.

Strict result (`generated_at=2026-02-24T06:30:29.294`):
- Hard-fail seeds: `1/5` (count unchanged, migrated hard-fail seed)
- Critical pass fractions:
  - `U3`: `1/5` (unchanged)
  - `LFPR`: `0/5` (regressed)
  - `debt/GDP`: `0/5` (regressed)
- Homeownership remained `0/5`.

Decision: **Rejected and reverted**.

### Post-revert confirmation

Strict rerun after full reverts (`generated_at=2026-02-24T06:33:18.804`) returned exactly to deterministic baseline shape:

- Hard-fail seeds: `1/5` (`seed=42`, debt explosion)
- Critical pass fractions restored:
  - `U3`: `1/5`
  - `LFPR`: `1/5`
  - `debt/GDP`: `1/5`
- `inflation`: `0/5`
- `homeownership`: `0/5`

### Iteration 1 conclusion

- Executed three narrow structural attempts independently, in requested priority order.
- None met retention criteria (each introduced at least one critical regression and/or hard-fail migration).
- No structural simulator changes retained from this iteration.

## Iteration 2 (New Directive): Early Entry/Exit Inversion Guard Probe

Date: 2026-02-24  
Phase: 9  
Inner Iteration: 2

### Starting baseline (strict)

`generated_at=2026-02-24T06:37:00Z`

- Verdict: `FAIL`
- Hard-fail seeds: `1/5` (`seed=42`, debt explosion)
- Critical pass fractions:
  - `anchor.labor.unemployment_u3`: `1/5`
  - `anchor.labor.participation`: `1/5`
  - `anchor.fiscal.debt_to_gdp`: `1/5`

### Attempt O (reverted): state-conditional anti-inversion entry support

Temporary change scope:
- `src/econsim/dynamics/firm_dynamics.jl`

Mechanism:
- Added a bounded entry-attempt/success uplift that activates only when:
  - unemployment slack is elevated (`u > 9%`),
  - current-month exits are nonzero, and
  - exit pressure exceeds ~1% of active firm stock.

Rationale:
- Directly target the Step-5 diagnosed early coupling path where weak/mixed seeds show entry/exit inversion in the same window as labor slack and rising debt pressure.

Strict result under Attempt O (`generated_at=2026-02-24T06:40:25Z`):

- Verdict: `FAIL`
- Hard-fail seeds: `0/5` (improved from `1/5`)
- Critical pass fractions:
  - `anchor.labor.unemployment_u3`: `0/5` (regressed)
  - `anchor.labor.participation`: `0/5` (regressed)
  - `anchor.fiscal.debt_to_gdp`: `1/5` (unchanged)
- Noncritical:
  - `anchor.housing.price_to_income_proxy`: `3/5` (improved)
  - `anchor.firm.establishment_count_proxy`: `0/5` (regressed)

Decision: **Rejected and reverted** due critical labor regressions.

### Re-baseline confirmation after revert

Strict rerun after full revert (`generated_at=2026-02-24T06:42:54Z`) returned to deterministic baseline:

- Verdict: `FAIL`
- Hard-fail seeds: `1/5` (`seed=42`, debt explosion)
- Critical pass fractions restored:
  - `anchor.labor.unemployment_u3`: `1/5`
  - `anchor.labor.participation`: `1/5`
  - `anchor.fiscal.debt_to_gdp`: `1/5`

### Iteration 2 conclusion

- Executed one targeted Step-5 follow-up structural probe against early entry/exit inversion coupling.
- Probe removed hard-fail count but did not meet retention criteria because both critical labor pass fractions regressed.
- No structural simulator changes retained from this iteration.

## Iteration 3 (New Directive): Coupled-Stress Entry Support Probe

Date: 2026-02-24  
Phase: 9  
Inner Iteration: 3

### Starting baseline (strict)

Command:

`julia --project=. scripts/realism_scorecard/evaluate_anchor_gate.jl --strict`

Baseline artifact (`generated_at=2026-02-24T06:48:07.480`):

- Verdict: `FAIL`
- Hard-fail seeds: `1/5` (`seed=42`, `debt_explosion`)
- Critical pass fractions:
  - `anchor.labor.unemployment_u3`: `1/5`
  - `anchor.labor.participation`: `1/5`
  - `anchor.fiscal.debt_to_gdp`: `1/5`
- Universal misses remained:
  - `anchor.prices.inflation_yoy`: `0/5`
  - `anchor.housing.homeownership_rate`: `0/5`

### Attempt P1 (reverted): early-window anti-inversion entry support (month-gated)

Temporary change scope:
- `src/econsim/dynamics/firm_dynamics.jl`

Mechanism:
- Added bounded entry-probability uplift (`+0.08`) under a coupled-stress gate:
  - high labor slack (`u3_status >= 9%`),
  - low participation (`lfpr_status <= 62%`),
  - active exits (`n_exits > 0`),
  - and intended early-window gate (`economy.step <= 24`).

Strict result (`generated_at=2026-02-24T06:50:43.647`):

- Verdict: `FAIL`
- Hard-fail seeds: `1/5` (unchanged)
- Critical pass fractions: unchanged (`U3 1/5`, `LFPR 1/5`, `debt/GDP 1/5`)
- Per-seed critical metrics were identical to baseline.

Root-cause finding:
- Probe was effectively inert because `economy.step` includes warmup months.
- In strict anchor runs (`warmup=240`), recording starts after this threshold; `step <= 24` never activates.

Decision: **Rejected and reverted Attempt P1**.

### Attempt P2 (reverted): coupled-stress entry support without invalid month gate

Temporary change scope:
- `src/econsim/dynamics/firm_dynamics.jl`

Mechanism:
- Removed the invalid `step <= 24` condition.
- Kept the same bounded uplift (`+0.08`) only when coupled-stress state was active:
  - `u3_status >= 9%`, `lfpr_status <= 62%`, and `n_exits > 0`.

Strict result (`generated_at=2026-02-24T06:53:43.166`):

- Verdict: `FAIL`
- Hard-fail seeds: `1/5` (unchanged; still `seed=42`)
- Critical pass fractions: unchanged (`U3 1/5`, `LFPR 1/5`, `debt/GDP 1/5`)
- Noncritical movement was mixed and non-retainable:
  - `anchor.housing.price_to_income_proxy`: `2/5 -> 3/5` (temporary)
  - `noncritical_metric_failures`: `9 -> 8` (temporary)
  - Inflation and homeownership remained `0/5`.

Per-seed movement (illustrative):
- `123`: U3 `1.887 -> 1.861`, LFPR `76.627 -> 76.824`, debt/GDP `0.176 -> 0.217`
- `101112`: U3 `13.001 -> 12.236`, LFPR `52.152 -> 51.973`, debt/GDP `1.209 -> 1.153`

Decision: **Rejected and reverted Attempt P2** (no critical/hard-fail improvement; convergence criteria not met).

### Re-baseline confirmation after full revert

Strict rerun after reverting probe edits (`generated_at=2026-02-24T06:56:45.150`):

- Returned to deterministic baseline exactly:
  - Hard-fail seeds: `1/5` (`seed=42`, `debt_explosion`)
  - Critical pass fractions:
    - `anchor.labor.unemployment_u3`: `1/5`
    - `anchor.labor.participation`: `1/5`
    - `anchor.fiscal.debt_to_gdp`: `1/5`
  - `anchor.prices.inflation_yoy`: `0/5`
  - `anchor.housing.homeownership_rate`: `0/5`

Baseline per-seed critical snapshot restored exactly:
- `42`: U3 `13.7541`, LFPR `64.7121`, debt/GDP `0.9185`, nominal GDP `3549.9925` (`debt_explosion`)
- `123`: U3 `1.8872`, LFPR `76.6267`, debt/GDP `0.1762`, nominal GDP `6417.7905`
- `456`: U3 `2.3054`, LFPR `68.5108`, debt/GDP `0.4394`, nominal GDP `5899.1493`
- `789`: U3 `7.4576`, LFPR `60.9350`, debt/GDP `0.6106`, nominal GDP `3684.2016`
- `101112`: U3 `13.0015`, LFPR `52.1525`, debt/GDP `1.2089`, nominal GDP `2576.3015`

### Iteration 3 conclusion

- Executed two tightly bounded structural probes targeting the diagnosed labor/churn coupling path.
- Identified a concrete implementation pitfall (`economy.step` warmup-inclusive indexing) and corrected it within the probe cycle.
- Neither active probe met retention criteria; no structural simulator changes were retained from this iteration.

## Iteration 4 (New Directive): Stronger Coupled-Stress Entry Support Probe

Date: 2026-02-24  
Phase: 9  
Inner Iteration: 4

### Starting baseline (strict)

Command:

`julia --project=. scripts/realism_scorecard/evaluate_anchor_gate.jl --strict`

Baseline artifact (`generated_at=2026-02-24T06:56:45.150` from prior iteration context):

- Verdict: `FAIL`
- Hard-fail seeds: `1/5` (`seed=42`, `debt_explosion`)
- Critical pass fractions:
  - `anchor.labor.unemployment_u3`: `1/5`
  - `anchor.labor.participation`: `1/5`
  - `anchor.fiscal.debt_to_gdp`: `1/5`

### Attempt Q (reverted): stronger coupled-stress entry support in firm entry path

Temporary change scope:
- `src/econsim/dynamics/firm_dynamics.jl`

Mechanism:
- Added a bounded, state-conditional coupled-stress gate in `process_firm_entry!` using labor-status U3/LFPR plus exit pressure:
  - `u3_status >= 9%`
  - `lfpr_status <= 62%`
  - `exit_pressure >= 1%` of active firms
- Under that gate only:
  - increased `max_new_firms` by `+1`
  - increased sector `entry_prob` by `+0.20` (clamped)

Rationale:
- Prior coupled-stress probe (`+0.08` entry-prob uplift only) was effectively neutral on critical pass fractions.
- This follow-up tested a stronger but still tightly gated anti-inversion response for weak/mixed regimes.

Strict result under Attempt Q (`generated_at=2026-02-24T07:00:55.449`):

- Verdict: `FAIL`
- Hard-fail seeds: `2/5` (regressed from `1/5`)
  - `seed=42`: `debt_explosion`
  - `seed=101112`: `debt_explosion` (new hard fail)
- Critical pass fractions:
  - `anchor.labor.unemployment_u3`: `1/5` (unchanged)
  - `anchor.labor.participation`: `1/5` (unchanged)
  - `anchor.fiscal.debt_to_gdp`: `0/5` (regressed from `1/5`)
- Universal misses remained:
  - `anchor.prices.inflation_yoy`: `0/5`
  - `anchor.housing.homeownership_rate`: `0/5`

Seed snapshot (U3, LFPR, debt/GDP, nominal GDP, inflation, homeownership):
- `42`: `13.7541`, `64.7121`, `0.9185`, `3549.9925`, `-3.7827`, `73.0617` (`debt_explosion`)
- `123`: `2.1262`, `76.7704`, `0.1742`, `6500.7392`, `-4.3393`, `73.5496`
- `456`: `2.6349`, `71.1308`, `0.2050`, `5829.9312`, `-3.7870`, `73.8042`
- `789`: `7.3803`, `60.7350`, `0.6304`, `3666.1424`, `-2.3783`, `73.5646`
- `101112`: `14.5484`, `51.5250`, `2.0612`, `2442.5104`, `-5.7733`, `75.3833` (`debt_explosion`)

Decision: **Rejected and reverted Attempt Q** due debt hard-fail regression and `debt_to_gdp` pass-fraction collapse.

### Re-baseline confirmation after full revert

Re-ran strict anchor after reverting probe edits (`generated_at=2026-02-24T07:03:48.093`):

- Returned to deterministic baseline shape:
  - Verdict: `FAIL`
  - Hard-fail seeds: `1/5` (`seed=42`, `debt_explosion`)
  - Critical pass fractions:
    - `anchor.labor.unemployment_u3`: `1/5`
    - `anchor.labor.participation`: `1/5`
    - `anchor.fiscal.debt_to_gdp`: `1/5`
  - `anchor.prices.inflation_yoy`: `0/5`
  - `anchor.housing.homeownership_rate`: `0/5`

Per-seed critical snapshot restored exactly:
- `42`: U3 `13.7541`, LFPR `64.7121`, debt/GDP `0.9185`, nominal GDP `3549.9925` (`debt_explosion`)
- `123`: U3 `1.8872`, LFPR `76.6267`, debt/GDP `0.1762`, nominal GDP `6417.7905`
- `456`: U3 `2.3054`, LFPR `68.5108`, debt/GDP `0.4394`, nominal GDP `5899.1493`
- `789`: U3 `7.4576`, LFPR `60.9350`, debt/GDP `0.6106`, nominal GDP `3684.2016`
- `101112`: U3 `13.0015`, LFPR `52.1525`, debt/GDP `1.2089`, nominal GDP `2576.3015`

### Iteration 4 conclusion

- Executed one stronger but tightly state-gated structural probe targeting the diagnosed labor/churn coupling path.
- Probe did not improve critical labor pass fractions and worsened debt stability (`hard_fail_seeds 1 -> 2`, `debt_to_gdp pass 1/5 -> 0/5`).
- No structural simulator changes were retained from this iteration.
