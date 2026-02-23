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
