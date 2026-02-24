# Phase 6 Notes — Credit Depth Structure Repair

Date: 2026-02-23
Engineer: Codex inner-loop iteration 1

## Step 1 Evidence (No simulation logic changes)

### Mandatory context/docs reviewed

1. `AGENTS.md`
2. `docs/LONG_TERM_PLAN.md` (Phase 6 goal, success criteria, dependencies)
3. `docs/realism_scorecard/PHASE6_SLICE_PLAN_CREDIT_DEPTH.md`
4. `docs/realism_scorecard/STRUCTURE_GAP_BACKLOG.md`
5. `docs/realism_scorecard/artifacts/structure_gap/credit_spillover_matrix.md` (refreshed this iteration)

### Core code paths reviewed

1. `src/econsim/credit.jl`
   - `process_loan_requests!`
   - `process_loan_payments!`
   - `write_off_bad_debt!`
2. `src/econsim/types/commercial_bank.jl`
   - `lending_capacity`
   - `make_loan!`
   - `receive_loan_payment!`
   - `write_off_loan!`
3. `src/econsim/types/banking_sector.jl`
   - `sync_loans_to_banks!`
   - `process_firm_default!`
   - `update_banking_aggregates!`
4. `src/econsim/dynamics/investment.jl`
   - `calculate_financing`
   - `execute_investment!`
   - `process_investment_loan_payments!`
5. `src/econsim/step_phases.jl`
   - production-credit phase (`process_loan_requests!` call)
   - debt-service phase (`Phase 13a`, principal + interest repayment)
   - late-phase commercial-bank capital/reserve maintenance
   - banking-sector sync path
6. `src/econsim/dynamics/firm_dynamics.jl`
   - bankruptcy path (`process_firm_bankruptcy!`) and loan write-off behavior
7. `src/econsim/initialize.jl`
   - initial commercial-bank balance-sheet setup

### Related tests reviewed

1. `test/test_registry_invariants.jl` (credit multiplier bounds, bank-portfolio sync, bank identity checks)
2. `test/test_registry_directionality.jl`
3. `scripts/registry/run_sensitivity_smoke.jl` (`DEFAULT_CREDIT_CASES`)
4. `test/test_credit.jl` (legacy coverage; currently wired to `CentralBank` types despite production code using `CommercialBank`)

## Baseline Anchor Gate Run (Required)

Command:

`julia --project=. scripts/realism_scorecard/evaluate_anchor_gate.jl --strict`

Result:

- Verdict: `FAIL`
- Generated timestamp: `2026-02-23T22:20:27.040`
- Thresholds passing: `1/12`
- Hard-fail seeds: `3/5` (`42`, `123`, `101112`), all `debt_explosion`
- `anchor.credit.bank_loans_stock`: `0/5` pass fraction
  - Seed loan-stock observations (billions):
    - `42`: `56.36`
    - `123`: `11.39`
    - `456`: `72.99`
    - `789`: `68.89`
    - `101112`: `21.62`

Target band: `430–600` (1986 USD billions).

## Credit Gap Diagnostics (Refreshed in this iteration)

Command:

`julia --project=. scripts/realism_scorecard/structure_gap/diagnose_gap3_credit.jl`

Generated artifacts:

- `docs/realism_scorecard/artifacts/structure_gap/credit_segment_pipeline_20260223T222054.csv`
- `docs/realism_scorecard/artifacts/structure_gap/credit_spillover_matrix.md`

Diagnostic result:

- Classification remains `structure-limited`.
- Year-40 credit anchor closure remains `0/5` for all scenarios.
- Best bounded uplift vs baseline:
  - demand-side: `+17.783%`
  - supply-side: `+11.497%`
- Even with these bounded perturbations, loan stock remains orders of magnitude below anchor scale.

## Key implementation observations (root-cause focus)

### 1) Supply path frequently binds at zero lending capacity after warmup

In the refreshed pipeline CSV, `bank_capacity_snapshot_pre` is often `0.0` despite positive demand candidates.

Direct warmup probe (`seed=42`, calibration tier, after 240 months) shows:

- `reserve_ratio = 0.10`
- `deposits ≈ 115.7M`
- `reserves ≈ 17.35M`
- reserve room is positive (`≈ 5.78M`)
- but `capital ≈ 22,000` with `loans ≈ 1.86M`
- capital-room term is negative, so `lending_capacity = 0.0`

Conclusion: the dominant immediate supply limiter post-warmup is capital adequacy, not reserves.

### 2) Commercial-bank capital is structurally eroded by full debt write-offs in firm exits

In `process_firm_bankruptcy!` (`firm_dynamics.jl`):

- both `loan_balance` and `investment_loan` are written off via `write_off_loan!(cbank, amount)`
- `write_off_loan!` directly reduces `cbank.capital`
- liquidation value is distributed to households, not used to offset bank losses

This creates strong capital destruction pressure that can choke future lending capacity.

### 3) Credit demand is concentrated in short-horizon working-capital borrowing

`process_loan_requests!` triggers mostly on a 3-month wage-bill cash target, constrained by:

- collateral proxy (`cash + inventory * avg_price`) via `max_loan_to_value`
- bank lending capacity
- `max_single_loan`

There is no segmented purpose-specific pipeline in current retained runtime path; investment loans exist but remain small relative to needed stock scale.

### 4) Creation-destruction coupling remains tight

Pipeline summary continues to show `loans_created` partially offset by `loan_destruction` (principal repayment + defaults), limiting stock persistence.

### 5) Credit directionality coverage is shallow for this phase goal

Current default credit directionality tests in `run_sensitivity_smoke.jl` cover banking capital-ratio/multiplier responses, not explicit bank-loan stock depth mechanisms.

### 6) Legacy credit unit tests are out of sync with production architecture

`test/test_credit.jl` still instantiates `CentralBank`, while production credit paths use `CommercialBank`. This is a reliability gap for Phase 6 modifications.

## Initial Phase 6 root-cause hypothesis

Credit under-scaling is not a single-parameter tuning problem. It is the combined result of:

1. post-warmup supply freeze from commercial-bank capital depletion,
2. non-segmented demand pipeline concentrated in short-horizon working-capital borrowing,
3. tight creation-destruction coupling that prevents loan-stock accumulation,
4. insufficient test/diagnostic contract around credit-depth-specific directionality.

## Scope guard for next step

- No simulation logic edits were made in this step.
- Next step is Phase 6 implementation planning (`docs/meta_loop/plans/phase-6-plan.md`) focused on structural repair in credit creation/retention while preserving hard invariants.

## Iteration 1 Execution (2026-02-23) — Bankruptcy creditor-priority repair

### Change implemented

File changed:

- `src/econsim/dynamics/firm_dynamics.jl`

Logic change in `process_bankruptcy!`:

1. Apply available firm cash to principal repayment first (working-capital + investment debt, pro-rata).
2. Call `receive_loan_payment!(cbank, principal, 0.0)` for that recovered amount.
3. Write off only residual debt balances via `write_off_loan!`.
4. Distribute shareholder liquidation value only after debt repayment.

Why:

- Previous flow wrote off full loan balances regardless of available firm cash, overstating bank losses and draining commercial-bank capital.
- This directly fed zero-lending-capacity states and suppressed credit depth.

### Test updates

File changed:

- `test/test_step.jl`

Added deterministic unit coverage:

- `bankruptcy handling preserves creditor seniority`
- Verifies:
  - debt repayment uses available firm cash before write-off,
  - bad-debt increase reflects residual shortfall only,
  - loan stock decreases by total resolved debt,
  - firm/employee cleanup still holds.

### Validation results

1. `julia --project=. test/test_runtime_parameters.jl`
- **PASS** (`43/43`)

2. `CHECK=1 julia --project=. scripts/generate_parameter_reference.jl`
- **PASS**

3. `julia --project=. scripts/scenarios/test_phase1_quick.jl`
- **PASS** (command completed end-to-end)

4. `julia --project=. test/test_baseline_regression.jl`
- **FAIL** (existing U3 lower-bound assertions)
  - `final.unemployment_rate_u3`: `0.0122` < `0.02`
  - `trailing_avg_unemp_u3`: `0.0122` < `0.02`

5. `julia --project=. test/test_step.jl`
- **FAIL** on many pre-existing legacy assertions unrelated to this slice.
- New bankruptcy creditor-priority test passes.

6. `julia --project=. scripts/realism_scorecard/evaluate_anchor_gate.jl --strict`
- Generated: `2026-02-23T22:39:09.725`
- Verdict: `FAIL`
- Threshold pass count: `0/12` (down from `1/12` baseline)
- Hard-fail seeds: `0/5` (improved from `3/5` baseline)
- `anchor.credit.bank_loans_stock` still `0/5`, but seed values improved:
  - pre-change range: `11.39–72.99`
  - post-change range: `83.82–247.27`

7. Focused credit diagnostic refresh:
- `SCENARIO_ID=baseline julia --project=. scripts/realism_scorecard/structure_gap/diagnose_gap3_credit.jl`
- New artifact: `credit_segment_pipeline_20260223T223930.csv`
- Capacity decomposition shift:
  - pre-step capacity zero fraction: `0.0000`
  - mean pre-step capacity: `411.45`
  - mean post-step capacity: `38829.43`
- Classification remains `structure-limited`.

### Assessment

- The supply-side freeze mechanism was materially reduced (hard-fail seeds dropped to zero, credit stock increased significantly), validating the core root-cause diagnosis around loss-allocation and capital survivability.
- Credit stock is still below anchor band and threshold gate remains failing; Phase 6 still needs segmented creation/retention controls and directionality/invariant expansion.

## Iteration 2 Execution (2026-02-23) — Segmented credit-stock wiring + reconciliation

### Change implemented

Files changed:

- `src/econsim/types/commercial_bank.jl`
- `src/econsim/credit.jl`
- `src/econsim/dynamics/investment.jl`
- `src/econsim/dynamics/firm_dynamics.jl`
- `src/econsim/step_phases.jl`
- `src/econsim/initialize.jl`
- `src/econsim/EconSim.jl`
- `test/test_registry_invariants.jl`

Phase-6 step delivered:

1. Added segmented commercial-bank state for:
   - stock: `working_capital_loans_outstanding`, `investment_loans_outstanding`
   - monthly flows: issuance/repayment/write-off per segment
2. Added segment-aware lending/payment/write-off APIs:
   - `make_segmented_loan!`
   - `receive_segmented_loan_payment!`
   - `write_off_segmented_loan!`
3. Routed runtime credit events through segment-aware APIs:
   - working-capital issuance/repayment/write-off (`credit.jl`, `step_phases.jl`, bankruptcy path)
   - investment issuance/repayment/write-off (`investment.jl`, startup financing, bankruptcy path)
4. Added monthly reconciliation hook:
   - `reconcile_credit_segments!(cbank, active_firms)` in `step_phases.jl` before bank-management logic
   - enforces aggregate `loans_outstanding == working_capital + investment` from firm ledgers
5. Extended bank diagnostics:
   - `lending_capacity_decomposition` with reserve-room/capital-room split
   - exposed decomposition in `bank_statistics`
6. Added registry invariant coverage:
   - `test_credit_segment_reconciliation(economy)` in `test/test_registry_invariants.jl`

Why:

- Phase-6 required explicit segmented stock controls before retention tuning.
- Event-level segment tagging plus month-end reconciliation creates a stable accounting surface for subsequent destruction decoupling (next step).

### Validation results

1. `julia --project=. test/test_runtime_parameters.jl`
- **PASS** (`43/43`)

2. `julia --project=. test/test_registry_invariants.jl`
- **FAIL** (pre-existing environment/test blockers)
  - `minimum_wealth` invariant failed in existing fiscal/labor smoke path
  - checkpoint replay errored due corrupted/incompatible checkpoint deserialize:
    `data/checkpoints/anchor_1986_default_direct.jls`

3. `julia --project=. scripts/scenarios/test_phase1_quick.jl`
- **FAIL** in default checkpoint mode (same checkpoint deserialize error)
- `INIT_MODE=scratch julia --project=. scripts/scenarios/test_phase1_quick.jl`
  - **PASS** end-to-end

4. `julia --project=. test/test_baseline_regression.jl`
- **FAIL** (blocked at checkpoint load; same deserialize error)

5. `CHECK=1 julia --project=. scripts/generate_parameter_reference.jl`
- **PASS** (up to date)

6. `julia --project=. scripts/realism_scorecard/evaluate_anchor_gate.jl --strict`
- Generated: `2026-02-23T22:49:27Z`
- Verdict: **FAIL**
- Per-seed metric pass totals: `2,1,0,1,0` (aggregate still below threshold gate)
- Hard-fail seeds: **`0/5`** (maintained improvement from iteration 1)
- `anchor.credit.bank_loans_stock`: **`0/5`** pass fraction, with observed values:
  - `42`: `187.01`
  - `123`: `247.27`
  - `456`: `83.82`
  - `789`: `100.47`
  - `101112`: `238.24`

7. `SCENARIO_ID=baseline julia --project=. scripts/realism_scorecard/structure_gap/diagnose_gap3_credit.jl`
- Wrote:
  - `credit_segment_pipeline_20260223T224945.csv`
  - refreshed `credit_spillover_matrix.md`
- Classification remains `structure-limited`.

8. `julia --project=. test/test_registry_directionality.jl`
- **FAIL** with pre-existing non-credit case failures:
  - `labor.wage_max_wage_increase`
  - `firm.startup_capital_total_firm_debt`
- Credit directionality cases remained passing (`3/3`).

### Assessment

- Segmented credit-stock plumbing is now in the runtime path with reconciliation and invariant coverage, satisfying the bounded Step-3 objective.
- Credit depth improved versus pre-Phase-6 baseline but remains below anchor band; next step is segment-specific destruction controls (repayment/write-off dynamics) to raise stock retention without reintroducing hard fails.
- Validation remains partially blocked by checkpoint artifact incompatibility in this environment; scratch-mode executions and strict anchor runs still provide directional signal.

## Iteration 3 Execution (2026-02-23) — Segment-specific repayment controls (safe defaults)

### Change implemented

Files changed:

- `src/econsim/types/economy.jl`
- `src/econsim/dynamics/investment.jl`
- `src/econsim/step_phases.jl`
- `src/econsim/runtime_parameters.jl`
- `src/econsim/presets/real_us_economy.jl`
- `test/test_runtime_parameters.jl`

Phase-6 step delivered:

1. Added explicit segment-level amortization knobs:
   - `InvestmentParams.investment_principal_repayment_rate`
   - `FirmDebtParams.working_capital_principal_repayment_multiplier`
2. Wired runtime debt-service paths to segment knobs:
   - investment amortization now uses `params.investment_principal_repayment_rate` (`investment.jl`)
   - working-capital principal in Phase 13a now uses
     `principal_repayment_rate * working_capital_principal_repayment_multiplier` (clamped)
3. Added runtime range constraints for new knobs in `runtime_parameters.jl`.
4. Added runtime-parameter tests for new knobs (valid overrides + rejection of invalid ranges).

Safety retention decision in this iteration:

- Tried more aggressive retention tuning first (lower segment repayments), but strict anchor reintroduced a hard-fail seed (`debt_explosion`).
- Retained only the structural decoupling with **behavior-safe defaults** equivalent to prior effective rates:
  - `investment_principal_repayment_rate = 0.007`
  - `working_capital_principal_repayment_multiplier = 1.0`
  - preset override also set to `1.0`

Why:

- Phase-6 validation contract requires hard-fail seed count to not increase above the iteration-2 baseline (`0/5`).
- Keeping the knobs but neutral defaults preserves new segment-control surface without violating hard invariants.

### Validation results

1. `julia --project=. test/test_runtime_parameters.jl`
- **PASS** (`47/47`)

2. `julia --project=. scripts/scenarios/test_phase1_quick.jl`
- **FAIL** in this environment (Julia crash on default init path; checkpoint path instability remains)

3. `INIT_MODE=scratch julia --project=. scripts/scenarios/test_phase1_quick.jl`
- **PASS** end-to-end

4. `julia --project=. test/test_baseline_regression.jl`
- **FAIL** (pre-existing checkpoint deserialize blocker)
  - `data/checkpoints/anchor_1986_default_direct.jls` EOF/incompatible serialization

5. `julia --project=. scripts/realism_scorecard/evaluate_anchor_gate.jl --strict`
- Generated: `2026-02-23T23:09:24Z`
- Verdict: **FAIL**
- Hard-fail seeds: **`0/5`** (maintained iteration-2 level)
- Per-seed metric pass totals: `2,1,0,1,0`
- `anchor.credit.bank_loans_stock`: **`0/5`** pass fraction with values:
  - `42`: `187.01`
  - `123`: `247.27`
  - `456`: `83.82`
  - `789`: `100.47`
  - `101112`: `238.24`

6. `SCENARIO_ID=baseline julia --project=. scripts/realism_scorecard/structure_gap/diagnose_gap3_credit.jl`
- Wrote: `credit_segment_pipeline_20260223T230937.csv`
- Classification: `structure-limited`

7. Parameter docs freshness:
- `julia --project=. scripts/generate_parameter_reference.jl` → **PASS** (regenerated)
- `CHECK=1 julia --project=. scripts/generate_parameter_reference.jl` → **PASS**

### Assessment

- Phase-6 Step-4 structural objective is now implemented: repayment destruction can be tuned independently by credit segment through explicit runtime knobs.
- Hard-invariant safety was preserved only after reverting to neutral defaults/preset, so this iteration should be treated as infrastructure-complete, calibration-neutral.
- Credit depth anchor remains far below target band; next work should use these knobs in bounded directionality sweeps plus additional retention mechanics/tests (Step 5+).

## Iteration 4 Execution (2026-02-23) — Credit tests + stock-depth directionality coverage

### Change implemented

Files changed:

- `scripts/registry/run_sensitivity_smoke.jl`
- `test/test_registry_directionality.jl`
- `test/test_credit.jl`

Phase-6 Step-5 coverage delivered:

1. Expanded default credit directionality cases from 3 to 5 with stock-depth controls:
   - `credit.working_capital_principal_multiplier_bank_loans`
   - `credit.investment_principal_repayment_rate_total_firm_debt`
2. Updated registry directionality test expectations to enforce presence of the two new credit-depth case IDs.
3. Replaced legacy `test/test_credit.jl` (CentralBank-oriented) with production-path tests on `CommercialBank` + segmented APIs:
   - segmented issuance/repayment/write-off non-negativity
   - segmented stock reconciliation to aggregate loan stock
   - lending-capacity decomposition/binding constraint checks
   - bankruptcy creditor-priority repayment-before-writeoff path

Why:

- Phase-6 needed regression coverage for segmented creation/destruction and capacity diagnostics, not only capital-ratio directionality.
- Legacy credit tests were out-of-sync with production `CommercialBank` flow and did not protect the new Phase-6 mechanisms.

### Validation results

1. `julia --project=. test/test_credit.jl`
- **PASS** (`37/37`)

2. Credit-directionality isolation probe (same harness used by registry smoke):
- command:
  - `julia --project=. -e 'include("scripts/registry/run_sensitivity_smoke.jl"); ...'`
- result by label:
  - fiscal: `6/6` pass
  - labor: `3/4` pass (`labor.wage_max_wage_increase` fails; pre-existing)
  - credit: **`5/5` pass**
  - housing: `2/2` pass
  - firm: `2/3` pass (`firm.startup_capital_total_firm_debt` fails; pre-existing)

3. `julia --project=. test/test_registry_directionality.jl`
- **FAIL** due pre-existing non-credit failures above; credit slice passes.

4. Required AGENTS command set:
- `julia --project=. test/test_runtime_parameters.jl` → **PASS** (`47/47`)
- `julia --project=. scripts/scenarios/test_phase1_quick.jl` → **FAIL** (Julia segfault in default init path)
- `INIT_MODE=scratch julia --project=. scripts/scenarios/test_phase1_quick.jl` → **PASS**
- `julia --project=. test/test_baseline_regression.jl` → **FAIL** (pre-existing checkpoint deserialize EOF)
- `CHECK=1 julia --project=. scripts/generate_parameter_reference.jl` → **PASS**

5. Registry invariant checks:
- `julia --project=. test/test_registry_invariants.jl` → **FAIL**
  - pre-existing wealth floor breach (`minimum_wealth = -123.307...`)
  - checkpoint deserialize EOF in replay block

6. Strict anchor:
- `julia --project=. scripts/realism_scorecard/evaluate_anchor_gate.jl --strict`
- generated: `2026-02-23T23:19:44.909`
- verdict: **FAIL**
- hard-fail seeds: **`0/5`** (maintained)
- `anchor.credit.bank_loans_stock`: **`0/5`** pass fraction
  - `42`: `187.01`
  - `123`: `247.27`
  - `456`: `83.82`
  - `789`: `100.47`
  - `101112`: `238.24`

7. Credit diagnostic refresh:
- `SCENARIO_ID=baseline julia --project=. scripts/realism_scorecard/structure_gap/diagnose_gap3_credit.jl`
- wrote: `credit_segment_pipeline_20260223T231728.csv`
- classification: `structure-limited`

### Assessment

- Phase-6 Step-5 test/directionality objective is now met for the credit slice: new stock-depth controls are regression-tested and directional behavior is verified (`5/5` credit cases passing).
- Hard-fail seed count remains improved at `0/5`, but anchor credit stock is still well below target band.
- Remaining blockers are primarily pre-existing/non-credit test failures and checkpoint artifact incompatibility in this environment.

## Iteration 5 Execution (2026-02-23) — Step-6 validation refresh and retention check

### Change implemented

Files changed:

- `docs/meta_loop/plans/phase-6-notes.md`

No simulation logic changes were retained in this iteration. The goal was to execute the Step-6 validation contract after the Step-5 test modernization and confirm retention status.

### Validation results

1. Required AGENTS command set:
- `julia --project=. scripts/scenarios/test_phase1_quick.jl` → **FAIL** (Julia segfault in default init path; environment/runtime instability)
- `INIT_MODE=scratch julia --project=. scripts/scenarios/test_phase1_quick.jl` → **PASS**
- `julia --project=. test/test_runtime_parameters.jl` → **PASS** (`47/47`)
- `julia --project=. test/test_baseline_regression.jl` → **FAIL** (pre-existing checkpoint deserialize EOF)
- `CHECK=1 julia --project=. scripts/generate_parameter_reference.jl` → **PASS**

2. Credit/unit + registry checks:
- `julia --project=. test/test_credit.jl` → **PASS** (`37/37`)
- `julia --project=. test/test_registry_invariants.jl` → **FAIL**
  - pre-existing minimum wealth floor breach (`minimum_wealth = -120.971...`)
  - pre-existing checkpoint deserialize EOF in replay block
- `julia --project=. test/test_registry_directionality.jl` → **FAIL** (pre-existing non-credit cases; credit cases remain passing)

3. Strict anchor:
- `julia --project=. scripts/realism_scorecard/evaluate_anchor_gate.jl --strict`
- generated: `2026-02-23T23:26:51.021`
- verdict: **FAIL**
- hard-fail seeds: **`0/5`** (maintained from iterations 1-4)
- per-seed metric pass totals: `2,1,0,1,0`
- `anchor.credit.bank_loans_stock`: **`0/5`** pass fraction with values:
  - `42`: `187.01`
  - `123`: `247.27`
  - `456`: `83.82`
  - `789`: `100.47`
  - `101112`: `238.24`

4. Credit diagnostics refresh:
- `SCENARIO_ID=baseline julia --project=. scripts/realism_scorecard/structure_gap/diagnose_gap3_credit.jl`
- wrote: `credit_segment_pipeline_20260223T232431.csv`
- classification: `structure-limited`

### Assessment

- Phase-6 retained mechanisms continue to hold the key hard-invariant improvement (`debt_explosion` hard-fail seeds stay at `0/5` vs baseline `3/5`).
- Credit depth remains materially improved over pre-Phase-6 baseline but still below anchor closure (`bank_loans_stock` remains `0/5` threshold pass).
- Iteration-5 output is a validation checkpoint, not a new behavioral slice; additional bounded follow-up tuning/mechanics are still required to close the remaining credit-depth gap.

## Iteration 6 Execution (2026-02-23) — Residual-default recovery path for commercial-bank credit losses

### Change implemented

Files changed:

- `src/econsim/types/commercial_bank.jl`
- `src/econsim/dynamics/firm_dynamics.jl`
- `src/econsim/step_phases.jl`
- `test/test_credit.jl`

Phase-6 bounded follow-up delivered:

1. Added `recover_segmented_loan!(...)` in commercial-bank accounting.
   - Removes recovered defaulted principal from loan assets/segment stock.
   - Does **not** treat recovery as a new capital loss (capital loss remains on residual write-off only).
2. Extended bankruptcy path to apply `firm_default_recovery_rate` on residual debt after cash-first repayment.
   - Sequence is now: cash repayment -> recovery on residual -> write off only remaining shortfall.
3. Threaded recovery rate from runtime banking params into firm-dynamics exit processing:
   - `run_firm_dynamics!` now accepts `firm_default_recovery_rate` kwarg.
   - `step_phases.jl` passes `banking_params.firm_default_recovery_rate`.
4. Added/updated credit tests:
   - Existing creditor-priority test remains.
   - New deterministic test verifies recovery-rate path lowers bad-debt recognition (capital-hit write-off) while fully clearing loan stock.

Why:

- Iterations 1-5 removed hard-fail debt explosions but credit stock remained below anchor band.
- This change targets remaining over-destructive bank-capital loss mechanics on firm exits without broad demand-side forcing.

### Validation results

1. Targeted tests:
- `julia --project=. test/test_credit.jl` → **PASS** (`41/41`)
- `julia --project=. test/test_runtime_parameters.jl` → **PASS** (`47/47`)

2. Strict anchor:
- `julia --project=. scripts/realism_scorecard/evaluate_anchor_gate.jl --strict`
- generated: `2026-02-23T23:32:48.366`
- verdict: **FAIL**
- hard-fail seeds: **`0/5`** (maintained)
- per-seed metric pass totals: `1,1,3,1,0`
- `anchor.credit.bank_loans_stock`: **`0/5`** pass fraction, but improved values vs iteration 5:
  - `42`: `234.61` (was `187.01`)
  - `123`: `316.43` (was `247.27`)
  - `456`: `173.86` (was `83.82`)
  - `789`: `134.42` (was `100.47`)
  - `101112`: `339.54` (was `238.24`)

3. Credit diagnostics refresh:
- `SCENARIO_ID=baseline julia --project=. scripts/realism_scorecard/structure_gap/diagnose_gap3_credit.jl`
- wrote: `credit_segment_pipeline_20260223T233322.csv`
- classification: `structure-limited`

4. Required AGENTS command set:
- `julia --project=. scripts/scenarios/test_phase1_quick.jl` → **FAIL** (Julia segfault in default init mode; pre-existing environment instability)
- `INIT_MODE=scratch julia --project=. scripts/scenarios/test_phase1_quick.jl` → **PASS**
- `julia --project=. test/test_baseline_regression.jl` → **FAIL** (pre-existing checkpoint deserialize EOF)
- `CHECK=1 julia --project=. scripts/generate_parameter_reference.jl` → **PASS**

5. Registry checks (for completeness):
- `julia --project=. test/test_registry_invariants.jl` → **FAIL**
  - pre-existing minimum wealth floor breach (`minimum_wealth = -121.937...`)
  - pre-existing checkpoint deserialize EOF in replay block
  - intermittent Julia segfault observed post-failure in this environment
- `julia --project=. test/test_registry_directionality.jl` → **FAIL** (same pre-existing non-credit directionality failures)

### Assessment

- This iteration preserves the key Phase-6 safety property (`debt_explosion` hard-fail seeds remain `0/5`) while materially lifting bank-loan stock in all seeds.
- Credit depth is still below the 430-600 anchor band, but this is the strongest post-Phase-6 retained level so far.
- Remaining work is calibration/retention tuning on top of the now-implemented recovery + segmentation mechanisms, with environment checkpoint instability still limiting parts of the full test contract.

## Iteration 7 Execution (2026-02-23) — Bounded retention tuning attempt (rejected) + safety rollback

### Change attempt (not retained)

Attempted a preset-only Phase-6 calibration slice in `real_us_economy.jl`:

1. Increased `banking_params.firm_default_recovery_rate` to `0.45`.
2. Reduced `firm_debt_params.working_capital_principal_repayment_multiplier` to `0.95`.
3. Added `investment_params.investment_principal_repayment_rate = 0.0065`.

Initial regression issue:

- `test/test_runtime_parameters.jl` failed due `UndefVarError: InvestmentParams not defined in Main.EconSim.Presets`.
- Cause: `presets/presets.jl` import list did not include `InvestmentParams`.
- Temporary fix applied by importing `InvestmentParams`; tests then passed.

### Validation outcome of attempted tuning

Command:

`julia --project=. scripts/realism_scorecard/evaluate_anchor_gate.jl --strict`

Generated summary timestamp: `2026-02-23T23:41:14Z`

Result:

- Verdict: **FAIL**
- Hard-fail seeds: **`4/5`** (`debt_explosion`) — regression from retained baseline `0/5`
- `anchor.credit.bank_loans_stock`: `1/5` threshold pass fraction (directional uplift but invariant safety failure)

Retention decision:

- **Rejected** per Phase-6 contract (hard-fail seeds must not regress).

### Rollback (retained state)

Rolled back all iteration-7 tuning edits:

- Removed preset recovery-rate and amortization changes from `real_us_economy.jl`.
- Removed `investment_params` preset block.
- Removed temporary `InvestmentParams` import from `presets/presets.jl`.

### Post-rollback validation

1. `julia --project=. test/test_runtime_parameters.jl`
- **PASS** (`47/47`)

2. `julia --project=. test/test_credit.jl`
- **PASS** (`41/41`)

3. `julia --project=. scripts/realism_scorecard/evaluate_anchor_gate.jl --strict`
- Generated: `2026-02-23T23:44:00Z`
- Verdict: **FAIL**
- Hard-fail seeds: **`0/5`** (restored retained safety baseline)
- `anchor.credit.bank_loans_stock`: **`0/5`**
  - `42`: `234.61`
  - `123`: `316.43`
  - `456`: `173.86`
  - `789`: `134.42`
  - `101112`: `339.54`

4. `SCENARIO_ID=baseline julia --project=. scripts/realism_scorecard/structure_gap/diagnose_gap3_credit.jl`
- Wrote: `credit_segment_pipeline_20260223T234412.csv`
- Classification remains `structure-limited`

5. `CHECK=1 julia --project=. scripts/generate_parameter_reference.jl`
- **PASS** (up to date)

### Assessment

- Bounded retention tuning can raise credit depth but is currently tightly coupled to `debt_explosion` hard-fail risk.
- Iteration 7 therefore retains **no new simulation behavior**, but confirms the current Phase-6 retained mechanism set remains stable (`0/5` hard fails) after rejecting unsafe calibration.

## Iteration 8 Execution (2026-02-23) — Single-knob recovery-rate probe (rejected) + baseline revalidation

### Change attempt (not retained)

Attempted a narrowly scoped preset-only Phase-6 tuning probe in `real_us_economy.jl`:

1. Increased `banking_params.firm_default_recovery_rate` from implicit baseline `0.30` to `0.33`.
2. Left all repayment controls unchanged (`working_capital_principal_repayment_multiplier = 1.00`, `investment_principal_repayment_rate = 0.007`).

Why this probe:

- Iteration 7 showed multi-knob retention tuning can raise credit depth but caused hard-fail regressions.
- This iteration isolated a **single** conservative knob to test whether additional credit-depth uplift was available without destabilizing hard invariants.

### Validation outcome of attempted tuning

1. Fast guards:
- `julia --project=. test/test_runtime_parameters.jl` → **PASS** (`47/47`)
- `julia --project=. test/test_credit.jl` → **PASS** (`41/41`)

2. Strict anchor on tuned attempt:
- `julia --project=. scripts/realism_scorecard/evaluate_anchor_gate.jl --strict`
- generated: `2026-02-23T23:51:17.397`
- verdict: **FAIL**
- hard-fail seeds: **`0/5`** (safety maintained)
- per-seed metric pass totals: `1,1,3,1,0`
- `anchor.credit.bank_loans_stock`: **`0/5`**, but materially worse than retained iteration-7 baseline:
  - `42`: `165.69` (was `234.61`)
  - `123`: `133.47` (was `316.43`)
  - `456`: `318.98` (was `173.86`)
  - `789`: `131.00` (was `134.42`)
  - `101112`: `211.44` (was `339.54`)

Retention decision:

- **Rejected** due directional regression in aggregate credit depth despite invariant safety.

### Rollback (retained state)

Reverted the iteration-8 preset edit in `real_us_economy.jl`.

### Post-rollback validation

1. Fast guards:
- `julia --project=. test/test_runtime_parameters.jl` → **PASS** (`47/47`)
- `julia --project=. test/test_credit.jl` → **PASS** (`41/41`)

2. Strict anchor (restored retained baseline):
- `julia --project=. scripts/realism_scorecard/evaluate_anchor_gate.jl --strict`
- generated: `2026-02-23T23:54:27.486`
- verdict: **FAIL**
- hard-fail seeds: **`0/5`**
- per-seed metric pass totals: `1,1,3,1,0`
- `anchor.credit.bank_loans_stock`: **`0/5`**
  - `42`: `234.61`
  - `123`: `316.43`
  - `456`: `173.86`
  - `789`: `134.42`
  - `101112`: `339.54`

3. Credit diagnostics refresh:
- `SCENARIO_ID=baseline julia --project=. scripts/realism_scorecard/structure_gap/diagnose_gap3_credit.jl`
- wrote: `credit_segment_pipeline_20260223T235441.csv`
- classification: `structure-limited`

### Assessment

- A single-knob recovery-rate uplift is not monotonic for credit-depth closure in the current coupled system; it preserved hard invariants but worsened the credit-stock target metric.
- Iteration 8 therefore retains **no new simulation behavior** and confirms the best-known retained Phase-6 state remains the post-iteration-6/7 baseline (`0/5` hard fails, improved but sub-target credit stock).
