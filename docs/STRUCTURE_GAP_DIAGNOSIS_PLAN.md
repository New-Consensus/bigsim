# Structure Gap Diagnosis Plan (Phase 5)

Status: Active  
Owner: Codex + user  
Created: 2026-02-22  
Parent: `docs/HISTORICAL_REALISM_LONG_TERM_PLAN.md` (Phase 5)

## 1. Objective and Scope

## Objective

Diagnose why bounded parameter/rule tuning failed to satisfy 1986 anchor realism, and convert each unresolved miss into evidence-backed structure-gap specifications that are ready for bounded Phase 6 implementation slices.

## Scope

In scope:
1. Reproduce retained anchor failures and hard-fail signatures on calibration tier.
2. Diagnose mechanism-level failures for the prioritized structure-gap backlog.
3. Produce per-gap evidence packages (code-path map, stock-flow map, sensitivity envelope, failure mode statement).
4. Define Phase 6-ready slice specs with guardrails/invariants/directionality expectations.

Out of scope:
1. Full path calibration (Phase 3).
2. Implementing major new mechanisms (Phase 6 execution work).
3. Broad parameter tuning outside diagnostic experiments.

## 2. Inputs (Authoritative)

- `docs/PHASE_2_EVALUATION_REPORT.md`
- `docs/realism_scorecard/ANCHOR_PHASE_DECISION.md`
- `docs/realism_scorecard/ANCHOR_GAP_REPORT.md`
- `docs/realism_scorecard/STRUCTURE_GAP_BACKLOG.md`
- `docs/realism_scorecard/artifacts/anchor_gate/anchor_gate_results.json`
- `docs/realism_scorecard/artifacts/anchor_gate/anchor_gate_summary.md`
- `docs/realism_scorecard/data/anchor_metrics.yaml`
- `docs/realism_scorecard/data/seed_batch_policy.yaml`
- Registry data:
  - `docs/registry/data/parameters.yaml`
  - `docs/registry/data/rules.yaml`
  - `docs/registry/data/entities.yaml`
  - `docs/registry/data/flows.yaml`
  - `docs/registry/data/invariants.yaml`
  - `docs/registry/data/evidence.yaml`

## 3. Methodology

Each structure gap is diagnosed with the same five-step method:

1. Baseline reproduction
- Re-run strict anchor gate at calibration tier and record per-seed failure signatures.

2. Mechanism decomposition
- Trace code paths from parameter inputs to failing metrics.
- Build stock-flow decomposition for affected subsystems.

3. Local identifiability probes
- Run bounded one-factor and paired-factor probes around retained baseline.
- Measure sensitivity signs, magnitudes, and cross-domain side-effects.

4. Failure-mode classification
- Classify as one or more:
  - missing state variable
  - missing flow channel
  - collapsed heterogeneous populations into a single knob
  - unstable/nonlinear regime transition shape
  - incorrect coupling between nominal/real channels

5. Slice specification
- Write a Phase 6 implementation-ready spec:
  - candidate mechanism
  - required registry rows
  - invariants and directionality tests to add
  - acceptance/rollback criteria

## 4. Priority-Ordered Gap Backlog

Priority order for this phase:
1. Labor participation/unemployment mechanism
2. Fiscal stock-flow debt pressure
3. Credit demand/supply under-scaling
4. Firm count under-scaling
5. Price-output deflation problem

## 5. Per-Gap Diagnostic Playbooks

## 5.1 Gap 1: Labor Participation/Unemployment Mechanism

Problem signal:
- `anchor.labor.participation` and `anchor.labor.unemployment_u3` both fail `0/5` with persistent `participation_state_impossible` hard-fail.

Diagnostic steps:
1. Map labor state machine transitions (employed, unemployed, out-of-labor-force, caregiver/discouraged transitions).
2. Quantify monthly transition matrices by seed over warmup and anchor window.
3. Decompose U3 and participation into inflow/outflow contributions.
4. Run bounded transition-rate probes and verify whether any feasible combination can move both metrics toward band simultaneously.
5. Inspect U6-like proxy construction for structural conflation of unemployment and broader underutilization.

What to measure:
- Participation transition rates (`E->OLF`, `OLF->U`, `U->E`, etc.)
- Job-finding and separation rates
- Share of agents in discouraged/caregiver/underemployed-like states
- Hard-fail trigger timing and precursor conditions

Evidence to gather:
- Per-seed transition matrix tables and plots
- Code-path trace from labor rules to anchor metrics
- Probe matrix showing sign and cross-domain side-effects

Success criteria:
1. Clear statement of why current labor-state structure cannot reach both participation and U3 bands without regressions.
2. One bounded Phase 6 labor mechanism spec (state/flow additions and tests).

## 5.2 Gap 2: Fiscal Stock-Flow Debt Pressure

Problem signal:
- `anchor.fiscal.debt_to_gdp` fails `0/5`; `debt_explosion` persists in most/all seeds.

Diagnostic steps:
1. Build fiscal stock-flow bridge from monthly primary balance to debt stock.
2. Decompose deficit drivers (transfers, contracts, revenue, interest burden).
3. Separate cyclical vs structural deficit components in anchor window.
4. Re-evaluate stabilizer probes in terms of fiscal impulse path and debt dynamics, not only endpoint means.
5. Identify missing debt-discipline mechanism or mis-specified coupling to labor slack.

What to measure:
- Primary deficit/GDP and interest/GDP trajectories
- Debt accumulation identity residual checks
- Transfer and tax elasticities to labor/output states
- Seed-wise debt-explosion onset month

Evidence to gather:
- Waterfall decomposition of debt/GDP gap
- Time-series charts for fiscal flows/stocks by seed
- Sensitivity table for stabilizer parameters vs debt dynamics

Success criteria:
1. Quantified root cause of persistent debt pressure (not just observed symptom).
2. One bounded Phase 6 fiscal mechanism spec with invariant requirements.

## 5.3 Gap 3: Credit Demand/Supply Under-Scaling

Problem signal:
- `anchor.credit.bank_loans_stock` remains deeply below band (`0/5`), with credit-lift candidates causing housing/fiscal regressions.

Diagnostic steps:
1. Decompose loan stock by borrower type and loan purpose (household, working capital, investment).
2. Trace underwriting constraints and repayment flows in `credit.jl` and banking-sector code.
3. Measure demand shortfall vs supply constraint: denied loan demand, approval rates, effective interest burden.
4. Run segmented bounded probes (demand-side only, supply-side only, mixed) with strict guardrail tracking.
5. Determine whether missing segmentation (product types/risk buckets) is blocking realistic scaling.

What to measure:
- Loan originations, denials, amortization/prepayment flows
- Outstanding principal composition
- Effective LTV/DTI and underwriting rejection causes
- Spillovers to housing affordability and firm dynamics

Evidence to gather:
- Credit flow Sankey/stock table per seed
- Constraint-binding diagnostics (which constraint binds most often)
- Probe matrix with cross-domain regression labels

Success criteria:
1. Clear attribution: demand insufficiency, supply throttling, or both.
2. One Phase 6 credit-depth slice spec with explicit guardrails.

## 5.4 Gap 4: Firm Count Under-Scaling

Problem signal:
- `anchor.firm.establishment_count_proxy` remains `0/5`; entry/exit tuning either fails to lift enough or breaks labor/fiscal/housing/credit guardrails.

Diagnostic steps:
1. Decompose firm population dynamics into entry cohorts, exits, and survivorship.
2. Audit initialization composition vs long-run composition drift by sector/type.
3. Quantify exit reasons (loss streak, credit, demand collapse, policy channels).
4. Replay prior candidate sweeps and isolate causal pathways for regressions.
5. Determine whether single global entry/exit knobs are structurally insufficient.

What to measure:
- Active firm count trajectory by type
- Entry and exit hazard rates
- Survival curves by cohort
- Capacity/output contribution by firm-size bucket

Evidence to gather:
- Cohort survival tables/plots
- Firm-composition mismatch report (target vs simulated shares)
- Guardrail impact matrix for firm probes

Success criteria:
1. Evidence-backed diagnosis of under-scaling mechanism.
2. One Phase 6 composition-aware firm slice spec.

## 5.5 Gap 5: Price-Output Deflation Problem

Problem signal:
- `anchor.prices.inflation_yoy`, `anchor.output.real_gdp_level`, `anchor.output.nominal_gdp_level` all fail `0/5`; bounded candidates led to deflation persistence or implausible overshoot.

Diagnostic steps:
1. Build nominal-real decomposition linking demand, pricing, wages, and output.
2. Trace markup and price-adjustment rules under low-demand regimes.
3. Inspect inventory and investment feedback loops that amplify deflation/output collapse.
4. Run bounded decomposition probes that isolate pricing-speed vs markup-target vs demand elasticity channels.
5. Identify missing nominal anchor/floor mechanism and threshold nonlinearities.

What to measure:
- Price change distribution and markup distribution over time
- Nominal demand growth vs real output growth decomposition
- Inventory pressure, utilization, and investment response
- Regime transition points into/out of deflationary state

Evidence to gather:
- Phase diagrams (inflation vs output gap)
- Counterfactual probe traces with guardrail overlays
- Rule-level elasticity estimates from local perturbations

Success criteria:
1. Mechanistic explanation for persistent deflation-underoutput basin.
2. One Phase 6 nominal-transmission slice spec with anti-overshoot guardrails.

## 6. Work Phases

## Phase 5A: Baseline Reproduction and Instrumentation

- [ ] Freeze retained baseline commit and artifact hashes.
- [ ] Add/verify diagnostic extract scripts for transition matrices, stock-flow decomposition, and per-seed time-series exports.
- [ ] Produce `phase5_baseline_packet` artifact bundle.

## Phase 5B: Gap 1 + Gap 2 (Labor/Fiscal core hard-fail pair)

- [ ] Execute labor mechanism diagnostics.
- [ ] Execute fiscal stock-flow diagnostics.
- [ ] Publish combined hard-fail causality memo.

## Phase 5C: Gap 3 (Credit)

- [ ] Execute credit demand/supply decomposition diagnostics.
- [ ] Publish under-scaling attribution memo.

## Phase 5D: Gap 4 (Firms)

- [ ] Execute composition/churn diagnostics.
- [ ] Publish firm under-scaling memo.

## Phase 5E: Gap 5 (Prices/Output)

- [ ] Execute nominal-real transmission diagnostics.
- [ ] Publish deflation-basin memo.

## Phase 5F: Synthesis and Phase 6 Handoff Pack

- [ ] Consolidate all gap findings into ranked implementation-ready specs.
- [ ] Produce final Phase 5 decision note (ready/not-ready for Phase 6 implementation).

## 7. Autonomous Loop Contract

Use this contract when running repeated autonomous executor loops against this plan.

Required every loop run:
1. Re-read `AGENTS.md`, this plan, and files listed in the latest session-log next task.
2. Check repo state with `git status --short --branch` before edits.
3. Resume from first unchecked task unless session log explicitly overrides.
4. Execute work end-to-end for one bounded diagnostic slice (instrument -> run -> artifact -> update docs/logs).
5. Run required validation commands for touched scope and report exact pass/fail.
6. Commit/push in logical chunks at least every 2-3 commits.

Allowed stop states:
1. `CONTINUE`: progress made; next task explicit.
2. `COMPLETE`: all Phase 5 exit criteria met.
3. `BLOCKED`: explicit blocker named plus first remaining unchecked task.

Loop response footer (for automation):
- `LOOP_STATUS: CONTINUE | COMPLETE | BLOCKED`
- `NEXT_TASK: <exact next unchecked task or none>`
- `LAST_COMMIT: <hash or none>`
- `PUSH_STATUS: <pushed / not pushed>`
- `BLOCKER: <none or exact blocker>`

## 8. Required Validation Set

Run after relevant code/registry/script changes:
1. `julia --project=. scripts/realism_scorecard/evaluate_anchor_gate.jl --strict`
2. `julia --project=. test/test_registry_sync.jl`
3. `julia --project=. test/test_registry_schema.jl`
4. `julia --project=. test/test_registry_invariants.jl`
5. `julia --project=. test/test_registry_directionality.jl`
6. `julia --project=. test/test_runtime_parameters.jl`
7. `julia --project=. test/test_baseline_regression.jl`
8. `CHECK=1 julia --project=. scripts/generate_parameter_reference.jl`

For docs/diagnostic-only loops with no runtime/registry/code changes, run at minimum:
1. `julia --project=. scripts/realism_scorecard/evaluate_anchor_gate.jl --strict`
2. Any diagnostic extract script(s) modified in that loop.

## 9. Exit Criteria (Phase 5 Complete)

Phase 5 is complete when all are true:
1. Each priority gap has a completed diagnostic dossier with reproduced evidence.
2. Each gap has a root-cause classification tied to specific code paths and flow identities.
3. Each gap has at least one bounded Phase 6 slice spec with explicit invariants/directionality additions.
4. Cross-gap dependency map is documented (what must be implemented first).
5. Phase 6 handoff package is published and approved.

## 10. Deliverables

Required artifacts:
1. `docs/realism_scorecard/PHASE5_BASELINE_PACKET.md`
2. `docs/realism_scorecard/PHASE5_GAP1_LABOR_DIAGNOSIS.md`
3. `docs/realism_scorecard/PHASE5_GAP2_FISCAL_DIAGNOSIS.md`
4. `docs/realism_scorecard/PHASE5_GAP3_CREDIT_DIAGNOSIS.md`
5. `docs/realism_scorecard/PHASE5_GAP4_FIRMS_DIAGNOSIS.md`
6. `docs/realism_scorecard/PHASE5_GAP5_PRICES_OUTPUT_DIAGNOSIS.md`
7. `docs/realism_scorecard/PHASE5_STRUCTURE_SLICE_SPECS.md`
8. `docs/realism_scorecard/PHASE5_PHASE6_HANDOFF.md`

## 11. Handoff Specification for Phase 6

Phase 6 must receive, per selected slice:
1. Problem statement tied to failed anchors/hard-fails and seed evidence.
2. Minimal mechanism proposal (new state(s), flow(s), rule(s)).
3. Exact code touch-list (files/functions).
4. Registry touch-list across all six registries.
5. New/updated invariants with expected bounds and severity.
6. New/updated directionality cases with expected sign and test envelope.
7. Acceptance tests and rollback triggers.
8. Dependency order across slices (for example labor/fiscal before credit/firms before price/output refinements).

Phase 6 entry gate:
1. At least one approved slice spec for Gap 1 or Gap 2.
2. No unresolved ambiguity on root-cause classification for the first slice.
3. Validation baseline green on retained branch before implementation starts.

## 12. Session Log (Kickoff)

### 2026-02-22

- Created Phase 5 structure-gap diagnosis execution plan.
- Next task: Phase 5A baseline reproduction and instrumentation packet.
