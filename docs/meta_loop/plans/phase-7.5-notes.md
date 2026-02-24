# Phase 7.5 Notes — Debt Stabilization Revisit (Post-Output Repair)

Date: 2026-02-24
Phase: 7.5
Iteration: 1

## Step 1 Evidence (No simulation logic changes)

### Mandatory context reviewed

1. `AGENTS.md`
2. `docs/LONG_TERM_PLAN.md` (Phase 7.5 goal, implementation note, success criteria)
3. `docs/meta_loop/state/current-state.json`
4. `docs/meta_loop/plans/phase-4-notes.md`
5. `src/econsim/step_phases.jl`
6. `src/econsim/types/economy.jl`
7. `src/econsim/runtime_parameters.jl`
8. `test/test_step.jl`
9. `test/test_runtime_parameters.jl`

### Current strict anchor baseline (required)

Command:

`julia --project=. scripts/realism_scorecard/evaluate_anchor_gate.jl --strict`

Result (generated `2026-02-24T02:19:03Z`):

- Verdict: `FAIL`
- Threshold metrics passing: `1/12`
- Hard-fail seeds: `0/5`
- Strict errors: `0`
- Debt-to-GDP pass fraction (`anchor.fiscal.debt_to_gdp`): `0/5`

Seed-level debt/GDP (annual-average anchor metric):

- `42`: `0.9741`
- `123`: `1.0202`
- `456`: `0.7730`
- `789`: `0.1229`
- `101112`: `0.6991`

Target band: `0.40..0.52`.

### Fiscal channel implementation trace (Phase 4 surfaces)

All four channels are implemented in `src/econsim/step_phases.jl` with parameter surfaces in `src/econsim/types/economy.jl` and cross-field validation in `src/econsim/runtime_parameters.jl`.

1. Debt revenue stabilizer
- Helper: `_fiscal_debt_revenue_surtax_rate(...)`.
- Application point: tax collection in `fiscal_phase!` (income + corporate taxes multiplied by `1 + surtax_rate`).
- Accounting path: private-sector debits are explicit (`debit_wealth!` for households, `f.cash -= tax` for firms), then credited through `govt.tax_revenue`.
- Current default surface: **enabled**.

2. Debt primary-balance guardrail
- Helper: `_fiscal_debt_primary_balance_cut_share(...)`.
- Application point: after baseline spending/consolidation, apply bounded proportional cut to `govt.spending` and track in `govt.monthly_debt_guardrail_spending_cut`.
- Current default surface: **enabled**.

3. Debt stock levy
- Helper: `_fiscal_debt_stock_levy_rate(...)`.
- Application point: levy household wealth and private-firm cash, credit proceeds to `govt.tax_revenue`, track in `govt.monthly_debt_stock_levy_revenue`.
- Current default surface: **disabled**.

4. Debt surplus-target spending cap
- Helper: `_fiscal_debt_surplus_target_share(...)`.
- Application point: convert debt pressure to required monthly surplus and cap `govt.spending` by `govt.tax_revenue - required_surplus`; track cut in `govt.monthly_debt_surplus_target_spending_cut`.
- Current default surface: **disabled**.

### Interaction notes in existing fiscal flow

1. Ordering and coupling
- Revenue-side channels (surtax + levy) affect `govt.tax_revenue` before spending and debt update.
- Spending-side channels (primary-balance cut + surplus-target cap) reduce `govt.spending` later in the same fiscal phase.
- Debt recurrence remains `govt.deficit = govt.spending - govt.tax_revenue`, `govt.debt += govt.deficit`.

2. Shared unemployment relief taper
- Each channel applies U3-based relief with a floor, preserving some stabilization pressure under high slack.

3. Existing hard-floor state
- `debt_explosion` hard-fail currently absent on all calibration seeds (`0/5`), so Phase 7.5 must preserve this status while improving debt/GDP target fit.

### Initial diagnosis for Phase 7.5

- The dominant issue is not universal debt explosion anymore; it is cross-seed heterogeneity and mis-centering of debt/GDP:
  - high outliers (`~1.0`) and one deep under-target seed (`~0.12`) coexist.
- This suggests broad aggressive activation of all debt-tightening channels is risky; it could worsen low-debt seeds while helping high-debt seeds.
- A conservative revisit should prioritize bounded, late-activation, debt-state-contingent shaping and strict hard-fail non-regression checks after each behavioral change.

## Iteration 1 Implementation and Validation

### Phase 4.5 formal closure updates (requested pre-step)

- Updated `docs/meta_loop/state/current-state.json`:
  - added `4.5` to `completed_phases`.
- Updated `docs/LONG_TERM_PLAN.md`:
  - Phase-overview table marks Phase `4.5` as `Complete`.
  - Phase 4.5 detailed status set to `Complete`.
  - Phase 4.5 success-criteria checklist marked complete.
  - Execution-order note updated to next priority `Phase 7.5`.

### Phase 7.5 behavioral slices executed

1. Revenue stabilizer retune (retained)
- `debt_revenue_start`: `0.60 -> 0.55`
- `debt_revenue_full`: `1.40 -> 1.25`
- `debt_revenue_max_surtax`: `0.55 -> 0.60`
- `debt_revenue_relief_floor`: `0.35 -> 0.40`

Strict anchor result (`2026-02-24T02:23:27Z`):
- Hard-fail seeds: `0/5` (preserved)
- Debt/GDP by seed: `0.9621, 1.0042, 0.7462, 0.1067, 0.7015`
- Debt pass fraction remains `0/5`.

2. Primary-balance guardrail retune trial (rejected)
- Tried earlier/stronger guardrail activation in defaults.
- Strict anchor showed negligible additional benefit versus slice 1.
- Reverted guardrail fields to pre-slice values to keep minimal retained delta.

Final retained tuning for Phase 7.5 iteration keeps only slice (1).

### Required-command validation status (post-retained state)

1. `julia --project=. scripts/scenarios/test_phase1_quick.jl`
- Initially failed due checkpoint EOF deserialize.
- Regenerated canonical direct checkpoint with:
  - `julia --project=. scripts/scenarios/generate_1986_anchor_checkpoint_direct.jl`
- Re-run after regeneration: **PASS** (command completes).

2. `julia --project=. test/test_runtime_parameters.jl`
- **PASS** (`47/47`).

3. `julia --project=. test/test_baseline_regression.jl`
- **FAIL** (behavioral thresholds, not checkpoint crash).
- Failing assertions: Year-40 U3 lower-bound checks (`final.unemployment_rate_u3`, `trailing_avg_unemp_u3` below `0.02`).

4. `CHECK=1 julia --project=. scripts/generate_parameter_reference.jl`
- Initially stale after parameter change.
- Regenerated docs then CHECK: **PASS**.

### Final strict anchor confirmation on retained state

Command:

`julia --project=. scripts/realism_scorecard/evaluate_anchor_gate.jl --strict`

Result (`2026-02-24T02:30:39Z`):

- Verdict: `FAIL`
- Threshold metrics passing: `1/12`
- Hard-fail seeds: `0/5` (no regression)
- Debt/GDP pass fraction: `0/5`
- Debt/GDP seeds:
  - `42`: `0.9621` (baseline `0.9741`)
  - `123`: `1.0042` (baseline `1.0202`)
  - `456`: `0.7462` (baseline `0.7730`)
  - `789`: `0.1067` (baseline `0.1229`)
  - `101112`: `0.7015` (baseline `0.6991`)

### Iteration-1 conclusion

- Phase 7.5 revisit confirms the existing Phase 4 channels can modestly compress high-debt seeds while preserving the critical `0/5` hard-fail floor.
- However, debt/GDP remains structurally off-target across seeds, especially the low-debt outlier (`seed 789`) and high-debt cluster (`42/123/456/101112`).
- Residual remains cross-domain/denominator-coupled and not closable via bounded fiscal-channel retune alone in this iteration.

## Iteration 2 Implementation and Validation

Date: 2026-02-24
Phase: 7.5
Iteration: 2

### Iteration-2 strict baseline confirmation

Command:

`julia --project=. scripts/realism_scorecard/evaluate_anchor_gate.jl --strict`

Result (`2026-02-24T02:33:17Z`):

- Verdict: `FAIL`
- Threshold metrics passing: `0/12` (schema uses threshold-level summary)
- Hard-fail seeds: `0/5`
- Debt/GDP seeds:
  - `42`: `0.9621208998`
  - `123`: `1.0042141215`
  - `456`: `0.7461895890`
  - `789`: `0.1067249172`
  - `101112`: `0.7014653113`

### Behavioral slice A: narrow stock-levy pilot (rejected)

Trial defaults:

- `debt_stock_levy_enabled = true`
- `debt_stock_levy_start = 0.90`
- `debt_stock_levy_full = 1.60`
- `debt_stock_levy_max_rate = 0.002`
- `debt_stock_levy_u3_relief_floor = 0.20`

Strict anchor result (`2026-02-24T02:36:00Z`):

- Hard-fail seeds: `0/5` (preserved)
- Debt/GDP seeds:
  - `42`: `0.9621208403`
  - `123`: `1.0042129375`
  - `456`: `0.7484808599`
  - `789`: `0.1079844941`
  - `101112`: `0.6937702776`

Assessment:

- Effect size was very small and mixed (minor improvement in some seeds, deterioration in others).
- No meaningful debt-to-target closure; slice rejected.

### Behavioral slice B: narrow surplus-target pilot (rejected)

Trial defaults:

- `debt_surplus_target_enabled = true`
- `debt_surplus_target_start = 0.95`
- `debt_surplus_target_full = 1.50`
- `debt_surplus_target_max_annual_gdp_share = 0.01`
- `debt_surplus_target_u3_relief_floor = 0.10`

Strict anchor result (`2026-02-24T02:38:31Z`):

- Hard-fail seeds: `1/5` (**regression**)
- Debt/GDP seeds:
  - `42`: `0.9621208998`
  - `123`: `1.0020551772`
  - `456`: `1.3846178726`
  - `789`: `0.1249123171`
  - `101112`: `1.4353550451`

Assessment:

- Severe cross-seed instability with debt blow-up in `456` and `101112`.
- Violates hard-floor non-regression requirement; slice immediately rolled back.

### Post-rollback strict confirmation

Command:

`julia --project=. scripts/realism_scorecard/evaluate_anchor_gate.jl --strict`

Result (`2026-02-24T02:40:53Z`):

- Verdict: `FAIL`
- Threshold metrics passing: `0/12`
- Hard-fail seeds: `0/5` (restored)
- Debt/GDP seeds restored to retained baseline:
  - `42`: `0.9621208998`
  - `123`: `1.0042141215`
  - `456`: `0.7461895890`
  - `789`: `0.1067249172`
  - `101112`: `0.7014653113`

### Iteration-2 conclusion

- Step-5/Step-6 fallback pilots were explored and both rejected: stock levy for negligible/mixed effect, surplus target for hard-fail regression.
- Retained Phase 7.5 parameter state is unchanged from iteration 1 (revenue stabilizer retune only).
- Current evidence indicates debt heterogeneity is not closing via bounded debt-channel retuning without violating stability.

## Iteration 3 Implementation and Validation

Date: 2026-02-24
Phase: 7.5
Iteration: 3

### Iteration-3 strict baseline confirmation

Command:

`julia --project=. scripts/realism_scorecard/evaluate_anchor_gate.jl --strict`

Result (`2026-02-24T02:42:58Z`):

- Verdict: `FAIL`
- Hard-fail seeds: `0/5`
- Strict errors: `0`
- Debt/GDP seeds:
  - `42`: `0.9621208998`
  - `123`: `1.0042141215`
  - `456`: `0.7461895890`
  - `789`: `0.1067249172`
  - `101112`: `0.7014653113`

### Behavioral slice C: high-debt-focused revenue+guardrail retune (rejected)

Trial defaults:

- `debt_revenue_start = 0.60`
- `debt_revenue_full = 1.10`
- `debt_revenue_max_surtax = 0.75`
- `debt_primary_balance_start = 0.90`
- `debt_primary_balance_full = 1.50`
- `debt_primary_balance_max_cut = 0.40`

Strict anchor result (`2026-02-24T02:46:42Z`):

- Verdict: `FAIL`
- Hard-fail seeds: `0/5` (preserved)
- Strict errors: `0`
- Debt/GDP seeds:
  - `42`: `0.9467204903` (improved)
  - `123`: `1.0070388807` (worse)
  - `456`: `0.7642068934` (worse)
  - `789`: `0.1122887094` (improved but still far below target)
  - `101112`: `0.6980849411` (slight improvement)

Assessment:

- Slice remained hard-fail safe but worsened the mid-high debt seed (`456`) and slightly worsened the top seed (`123`).
- Net debt-to-target closure remained insufficient and mixed across seeds.
- Slice rejected and fully rolled back.

### Post-rollback strict confirmation

Command:

`julia --project=. scripts/realism_scorecard/evaluate_anchor_gate.jl --strict`

Result (`2026-02-24T02:49:39Z`):

- Verdict: `FAIL`
- Hard-fail seeds: `0/5` (restored)
- Strict errors: `0`
- Debt/GDP seeds restored to retained baseline:
  - `42`: `0.9621208998`
  - `123`: `1.0042141215`
  - `456`: `0.7461895890`
  - `789`: `0.1067249172`
  - `101112`: `0.7014653113`

### Iteration-3 conclusion

- A stronger bounded retune of existing revenue + primary-balance channels stayed hard-fail safe but did not produce robust cross-seed debt/GDP improvement.
- Retained Phase 7.5 defaults remain unchanged from iteration 1 (revenue stabilizer retune only).
- Evidence continues to indicate residual debt heterogeneity is not closable via bounded debt-channel retuning alone.

## Iteration 4 Implementation and Validation

Date: 2026-02-24
Phase: 7.5
Iteration: 4

### Iteration-4 diagnostic objective

- Test whether current debt heterogeneity is primarily induced by active debt channels vs structural denominator/cross-domain dynamics.
- Method: temporarily disable both retained Phase 4 debt channels, run strict anchor once, then fully roll back and re-run strict anchor.

### Behavioral slice D: dual-channel off diagnostic (rejected)

Temporary defaults:

- `debt_revenue_stabilizer_enabled = false`
- `debt_primary_balance_enabled = false`

Strict anchor result (`2026-02-24T02:53:14.486`):

- Verdict: `FAIL`
- Hard-fail seeds: `2/5` (**regression**)
- Threshold metrics passing: `0/12`
- Debt/GDP seeds:
  - `42`: `1.3634162829772587`
  - `123`: `1.0232992305104882`
  - `456`: `0.7719014821429808`
  - `789`: `0.20476577220774714`
  - `101112`: `0.696584686874875`

Assessment:

- Disabling both active channels triggers debt-explosion hard fails (`2/5`), confirming these channels are necessary for hard-floor stability.
- The low-debt outlier (`789`) remains below target even with both channels off, indicating debt-channel pressure is not the main cause of that outlier.
- Slice rejected and reverted immediately.

### Post-rollback strict confirmation

Restored defaults:

- `debt_revenue_stabilizer_enabled = true`
- `debt_primary_balance_enabled = true`

Command:

`julia --project=. scripts/realism_scorecard/evaluate_anchor_gate.jl --strict`

Result (`2026-02-24T02:55:34.600`):

- Verdict: `FAIL`
- Hard-fail seeds: `0/5` (restored)
- Threshold metrics passing: `0/12`
- Debt/GDP seeds restored to retained baseline:
  - `42`: `0.9621208997731582`
  - `123`: `1.0042141215065425`
  - `456`: `0.7461895890464388`
  - `789`: `0.10672491717852599`
  - `101112`: `0.7014653112682634`

### Iteration-4 conclusion

- Existing retained Phase 4 channels are required to preserve hard-fail safety (`debt_explosion`), but bounded retuning of those channels has not produced debt/GDP closure into `0.40..0.52`.
- The low-debt seed remains far below target regardless of channel pressure direction, reinforcing a cross-domain/denominator-coupled residual beyond fiscal-channel scope.
