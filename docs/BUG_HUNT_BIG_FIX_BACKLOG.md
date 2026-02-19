# Bug Hunt Big-Fix Backlog (Sessions 1-8 First Pass)

Date: 2026-02-19  
Scale policy used: `N_HOUSEHOLDS=20000`, `N_FIRMS=920` for dynamics checks; `<1000` only for smoke/wiring.  
Batch evidence file: `/tmp/bug_hunt_s2_s8_results.tsv`

## Scope Completed

- Session 1 (S1.1-S1.5): runtime merge/validation, runner scaling/warnings, regime runner safety.
- Sessions 2-8 first-pass directional sweep: S2.1-S8.4 at dynamics scale using seeded baseline/up/down perturbations.
- Session 8.5 (regime event loop): dedicated `run_regime_scenario.jl` baseline/up/down runs with unsorted events.

## Big Fix Execution Log

| Item ID | Severity | Root Cause | Fix Summary | Evidence Command(s) | Commit | Residual Risk |
|---|---|---|---|---|---|---|
| P1-1 (S5.2 credit spread) | P1 | `credit.spread` was not wired into `CommercialBank.lending_rate`, so spread perturbations did not change working-capital debt service. | Synced `cbank.lending_rate = fed_funds_rate + credit.spread` before `process_loan_payments!` and kept runtime banking params bound each step. | `N_HOUSEHOLDS=20000 N_FIRMS=920 PARAMETERS_FILE=/tmp/p1_credit_spread_up.yaml julia --project=. /tmp/bh_probe.jl`; `.../p1_credit_spread_down.yaml ...` | `73ca34f` | Year-40 endpoint remains nonlinear; spread sensitivity should be monitored across seeds. |
| P1-2 (S5.3/S5.4 banking sensitivity) | P1 | Phase-10 banking logic was using default `BankingParams` from initialization instead of runtime overrides; default-loss recovery was also double-counted into equity. | Rebound `economy.banking_sector.params = banking_params` each step; removed recovery double-counting in default/foreclosure paths; unified balance-sheet state updates and insolvency recalculation. | `N_HOUSEHOLDS=20000 N_FIRMS=920 PARAMETERS_FILE=/tmp/p1_recovery_up.yaml julia --project=. /tmp/bh_probe.jl`; `.../p1_recovery_down.yaml ...`; `.../p1_nim_up.yaml ...`; `.../p1_nim_down.yaml ...` | `73ca34f` | Some directions are still dominated by macro feedback loops; further decomposition may be needed for calibration-level sign expectations. |
| P1-3 (S8.1-S8.3 Fed/QE/bailout activation) | P1 | Real-US preset QE values were unscaled (`100`, `10000`) versus scaled Fed balance sheet baseline (`830000`), keeping QE at cap; bailout trigger excluded insolvent banks. | Scaled QE preset values (`monthly_purchases`, `max_balance_sheet`), widened QE start gating to crisis mode, and fixed bailout eligibility/insolvency reset after recapitalization. | `N_HOUSEHOLDS=20000 N_FIRMS=920 PARAMETERS_FILE=/tmp/p1_qe_up.yaml julia --project=. /tmp/bh_probe.jl`; `.../p1_qe_down.yaml ...`; `.../p1_bailout_up.yaml ...`; `.../p1_bailout_down.yaml ...` | `73ca34f` | QE up/down endpoint at year 40 can saturate at cap; intermediate-path metrics should be used for monotonic checks. |
| P2-1 (S2.2 wage cap sign) | P2 | First-pass sign mismatch was not persistent after P1 system fixes; channel is active at current baseline. | No code change; reclassified as resolved after fresh 20000/920 recheck. | `julia --project=. /tmp/p2_recheck.jl` (`S2.2`: up `2368.78` > down `2012.73`) | analysis-only | Sensitivity can vary with macro state; monitor across seeds. |
| P2-2 (S3.4 inventory target) | P2 | Parameter is wired, but Year-40 inventory endpoint remains dominated by nonlinear stockout/overhang regime shifts. | Deferred; no safe local wiring fix identified without broader inventory-policy retune. | `julia --project=. /tmp/p2_recheck.jl` (`S3.4`: up `0`, down `173703.6`); `N_HOUSEHOLDS=20000 N_FIRMS=920 PARAMETERS_FILE=/tmp/s34_up.yaml julia --project=. /tmp/bh_probe.jl`; `.../s34_down.yaml ...` | analysis-only | Endpoint metric remains unstable for monotonic diagnostics. |
| P2-3 (S4.2 insolvency months sign) | P2 | Exit tolerance perturbation is active but produced opposite Year-40 firm-count direction (likely lifecycle feedback, not dead wiring). | Deferred pending deeper decomposition of entry/exit interaction under high-distress regimes. | `julia --project=. /tmp/p2_recheck.jl` (`S4.2`: up `273`, down `375`) | analysis-only | May require redesigned metric (path average, not endpoint count). |
| P2-4 (S4.3 entry threshold insensitivity) | P2 | `entry_profit_threshold` perturbation is swamped by always-true alternative entry signals in tested state (high measured profit + ecosystem-crisis gate). | Deferred; direct threshold rewiring attempts were rolled back due baseline destabilization. | `julia --project=. /tmp/p2_recheck.jl` (`S4.3`: up/down both `367`); `julia --project=. /tmp/s43_signal_debug.jl` | analysis-only | Needs structural redesign of entry signal scaling to avoid crisis-gate dominance. |
| P2-5 (S5.1 LTV direction) | P2 | First-pass opposite sign no longer reproduces under current runtime after P1 fixes. | No code change; reclassified as resolved after fresh 20000/920 recheck. | `julia --project=. /tmp/p2_recheck.jl` (`S5.1`: up `8.30e8` > down `7.27e8`) | analysis-only | Continue monitoring in multi-seed runs. |
| P2-6 (S6.1-S6.3 fiscal/transfer/stabilizer) | P2 | Mixed result: S6.3 now passes, while S6.1/S6.2 remain opposite-sign due macro feedback (debt/fiscal-space dampening) rather than dead parameter wiring. | Deferred as partial: keep S6.3 resolved, schedule decomposition for S6.1/S6.2 with debt-ratio path metrics. | `julia --project=. /tmp/p2_recheck.jl` (`S6.1` mismatch, `S6.2` mismatch, `S6.3` pass) | analysis-only | High feedback complexity; endpoint GDP alone is insufficient diagnostic. |
| P2-7 (S7.4 housing wealth effect) | P2 | `calculate_housing_wealth_effect` updated `market.wealth_effect` but demand path ignored it, leaving GDP unchanged across perturbations. | Wired `housing_wealth_effect` through `clear_goods_market!` into household desired consumption with homeowner allocation and nonnegative demand clamps. | `N_HOUSEHOLDS=20000 N_FIRMS=920 PARAMETERS_FILE=/tmp/s74_up.yaml julia --project=. /tmp/bh_probe.jl`; `.../s74_down.yaml ...` (post-fix GDP up `8.1187e8` > down `6.9385e8`) | `1613c1e` | Magnitude calibration still open; only wiring path was fixed. |
| P2-8 (S7.5 stock momentum sign) | P2 | Momentum parameter is active, but Year-40 index sign is opposite due bubble/crash path dependence. | Deferred; no dead-path bug found. Recommend adding momentum-state metric to test harness. | `julia --project=. /tmp/p2_recheck.jl` (`S7.5`: up `1115.8`, down `1308.0`) | analysis-only | Terminal index is path-dependent and not a robust monotonic oracle. |
| P2-9 (S8.5 regime event intensity) | P2 | Event override applies at step 360, but changing `stimulus_check_amount` alone does not move final GDP in this run (checks not actively binding). | Deferred; scenario design needs guaranteed post-event stimulus activation metric, not just parameter overwrite. | `REGIME_FILE=/tmp/p2_regime_base.yaml N_HOUSEHOLDS=20000 N_FIRMS=920 julia --project=. scripts/scenarios/run_regime_scenario.jl`; same for `...up.yaml`, `...down.yaml` (all final GDP `702090248`) | analysis-only | Current S8.5 diagnostic is non-identifying without activation evidence. |

## Fixed Already

1. Deterministic seeded regime runs
   - File: `/Users/zvxy/repos/beforeit-sim/scripts/scenarios/run_regime_scenario.jl:239`
   - Change: seed global RNG (`Random.seed!(seed)`) in addition to local RNG.
   - Commit: `b51069a`

## High-Priority Big Fix Candidates

1. [P1] Credit spread perturbation appears disconnected from observed unemployment response
   - Path: `/Users/zvxy/repos/beforeit-sim/src/econsim/credit.jl:162`
   - Evidence: S5.2 had identical unemployment in baseline/up/down (`0.081329...` each) despite changing `credit.spread`.
   - Why this matters: intended transmission from borrowing cost -> firm stress -> labor market is not visible in terminal macro output.
   - Status: **fixed** in `73ca34f` (post-fix 20000/920: unemployment moved with spread; up/down = `0.0511` / `0.0443`, pre-fix up/down were identical at `0.081329...`).

2. [P1] Banking default recovery and NIM perturbations appear disconnected from capital-ratio outcome
   - Paths:
     - `/Users/zvxy/repos/beforeit-sim/src/econsim/credit.jl:261`
     - `/Users/zvxy/repos/beforeit-sim/src/econsim/types/banking_sector.jl:533`
     - `/Users/zvxy/repos/beforeit-sim/src/econsim/types/banking_sector.jl:314`
     - `/Users/zvxy/repos/beforeit-sim/src/econsim/types/banking_sector.jl:679`
   - Evidence:
     - S5.3 `banking_capital_ratio` baseline/up/down all `0.10169193826122402`.
     - S5.4 `banking_capital_ratio` baseline/up/down all `0.10169193826122402`.
   - Why this matters: shocks to recovery and banking margins should materially shift aggregate capital dynamics.
   - Status: **fixed** in `73ca34f` (runtime `banking.*` overrides now propagate; post-fix recovery and NIM perturbations produce distinct capital-ratio and credit-multiplier paths).

3. [P1] Fed/QE/bailout channels not activating under tested perturbations
   - Paths:
     - `/Users/zvxy/repos/beforeit-sim/src/econsim/types/federal_reserve.jl:328`
     - `/Users/zvxy/repos/beforeit-sim/src/econsim/types/federal_reserve.jl:439`
     - `/Users/zvxy/repos/beforeit-sim/src/econsim/types/federal_reserve.jl:543`
     - `/Users/zvxy/repos/beforeit-sim/src/econsim/types/federal_reserve.jl:484`
     - `/Users/zvxy/repos/beforeit-sim/src/econsim/types/federal_reserve.jl:677`
   - Evidence:
     - S8.1: `fed_funds_rate` baseline/up `0.0`, down `0.038...` (opposite of expected sign for chosen perturbation).
     - S8.2: `fed_balance_sheet` baseline/up/down all `830000.0`.
     - S8.3: `fed_bank_bailout_cost` baseline/up/down all `0.0`.
   - Why this matters: monetary and crisis backstop policy channels are central to model behavior under stress.
   - Status: **fixed** in `73ca34f` (QE now activates at scaled cap and bailouts trigger under stress; baseline fed balance sheet now reaches `2.075e6` vs pre-fix `830000.0`).

## Medium-Priority Big Fix Candidates

1. [P2] Wage cap perturbation sign mismatch (S2.2)
   - Path: `/Users/zvxy/repos/beforeit-sim/src/econsim/dynamics/wage_dynamics.jl:128`
   - Evidence: `avg_wage` baseline `1706.44`, up `1806.54`, down `2135.44` (down > up).
   - Note: may be nonlinear interaction with margin gating and labor-market state, but should be investigated.
   - Status: **fixed (no code change)** after current recheck (`/tmp/p2_recheck_results.tsv`: up `2368.78` > down `2012.73`).

2. [P2] Inventory target perturbation sign mismatch (S3.4)
   - Paths:
     - `/Users/zvxy/repos/beforeit-sim/src/econsim/dynamics/inventory_dynamics.jl:67`
     - `/Users/zvxy/repos/beforeit-sim/src/econsim/dynamics/inventory_dynamics.jl:248`
   - Evidence: `total_inventory` baseline `0`, up `0`, down `133491.26`.
   - Note: indicates either saturation/stockout regime behavior or counterintuitive target dynamics.
   - Status: **deferred** (still mismatch in current recheck: up `0` vs down `173703.62`; no safe local wiring fix).

3. [P2] Firm insolvency sensitivity opposite sign in exit path (S4.2)
   - Path: `/Users/zvxy/repos/beforeit-sim/src/econsim/dynamics/firm_dynamics.jl:216`
   - Evidence: `active_firms` baseline `360`, up `368`, down `387` (down > up).
   - Status: **deferred** (`/tmp/p2_recheck_results.tsv` remains opposite-sign: up `273`, down `375`).

4. [P2] Entry threshold perturbation appears insensitive (S4.3)
   - Paths:
     - `/Users/zvxy/repos/beforeit-sim/src/econsim/dynamics/firm_dynamics.jl:279`
     - `/Users/zvxy/repos/beforeit-sim/src/econsim/dynamics/firm_dynamics.jl:485`
   - Evidence: `active_firms` baseline/up/down all `360`.
   - Status: **deferred** (still flat at `367/367`; signal debug in `/tmp/s43_signal_debug.out` shows threshold-insensitive alternative entry signals active).

5. [P2] LTV loosening test gave opposite GDP direction (S5.1)
   - Path: `/Users/zvxy/repos/beforeit-sim/src/econsim/credit.jl:46`
   - Evidence: GDP baseline `7.03e8`, up `7.94e8`, down `8.61e8` (down > up).
   - Status: **fixed (no code change)** in current recheck (`/tmp/p2_recheck_results.tsv`: up `8.30e8` > down `7.27e8`).

6. [P2] Fiscal transfer/stabilizer perturbations showed opposite GDP sign in selected tests (S6.1-S6.3)
   - Paths:
     - `/Users/zvxy/repos/beforeit-sim/src/econsim/step_phases.jl:671`
     - `/Users/zvxy/repos/beforeit-sim/src/econsim/step.jl:127`
     - `/Users/zvxy/repos/beforeit-sim/src/econsim/step_phases.jl:2130`
   - Evidence:
     - S6.1: base `7.03e8`, up `7.87e8`, down `8.82e8`.
     - S6.2: base `7.03e8`, up `6.96e8`, down `7.09e8`.
     - S6.3: base `7.03e8`, up `6.49e8`, down `8.50e8`.
   - Note: could be policy endogeneity or dominant debt/inflation feedback loops; requires targeted decomposition.
   - Status: **deferred (partial)** (`S6.3` now passes, but `S6.1` and `S6.2` remain opposite-sign in `/tmp/p2_recheck_results.tsv`).

7. [P2] Housing wealth-effect perturbation appears inactive at aggregate GDP endpoint (S7.4)
   - Path: `/Users/zvxy/repos/beforeit-sim/src/econsim/types/housing_market.jl:825`
   - Evidence: annual GDP baseline/up/down all identical `7.034030287860514e8`.
   - Status: **fixed** in `1613c1e` (post-fix recheck: GDP up `8.1187e8` > down `6.9385e8` using `/tmp/s74_up.yaml` and `/tmp/s74_down.yaml`).

8. [P2] Stock momentum perturbation sign mismatch at year-40 stock index (S7.5)
   - Paths:
     - `/Users/zvxy/repos/beforeit-sim/src/econsim/types/stock_market.jl:192`
     - `/Users/zvxy/repos/beforeit-sim/src/econsim/types/stock_market.jl:614`
   - Evidence: stock index baseline `1002.99`, up `1143.57`, down `1215.99` (down > up).
   - Status: **deferred** (parameter is active but terminal-index sign remains opposite in current recheck: up `1115.80`, down `1307.98`).

9. [P2] Regime event intensity perturbation (stimulus_check_amount) did not show monotonic GDP response (S8.5)
   - Paths:
     - `/Users/zvxy/repos/beforeit-sim/scripts/scenarios/run_regime_scenario.jl:49`
     - `/Users/zvxy/repos/beforeit-sim/scripts/scenarios/run_regime_scenario.jl:110`
     - `/Users/zvxy/repos/beforeit-sim/scripts/scenarios/run_regime_scenario.jl:131`
     - `/Users/zvxy/repos/beforeit-sim/scripts/scenarios/run_regime_scenario.jl:174`
   - Evidence (`N_HOUSEHOLDS=20000`, auto `N_FIRMS=920`):
     - baseline GDP `57112690`
     - up GDP `56400876`
     - down GDP `56702707`
   - Note: event sorting and application are working, but macro response was non-monotonic.
   - Status: **deferred** (with proper `REGIME_FILE` invocation at 20000/920, event applies but final GDP is identical across baseline/up/down: `702090248`).

## Confirmed-Correct First-Pass Paths (Directional PASS)

- S2.1, S2.3, S2.4, S2.5
- S3.1, S3.2, S3.3, S3.5
- S4.1, S4.4, S4.5
- S5.5
- S6.4, S6.5
- S7.1, S7.2, S7.3
- S8.4
- P2 recheck PASS: S2.2, S5.1, S6.3, S7.4

## Notes

- Invariants passed across all batch checks (`finite`, bounded core rates, nonnegative core stocks).
- Directional mismatch does not prove a logic bug by itself; it indicates either:
  - parameter not wired/insufficiently activating the intended path,
  - strong nonlinear feedback dominating the direct channel, or
  - the chosen endpoint metric not sensitive to the local mechanism.
