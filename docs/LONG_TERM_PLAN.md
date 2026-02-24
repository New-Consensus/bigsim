# BeforeIT-Sim Long-Term Improvement Plan

**Generated**: 2026-02-23
**Plan Version**: 2
**Baseline Anchor Gates**: 0/12 threshold-passing metrics on latest anchor artifact (`2026-02-23T18:01:44.041`); hard-fail conditions active on 4/5 seeds (`debt_explosion` only; labor/participation hard-fails cleared)

## Executive Summary
The simulator has strong infrastructure (modular runtime, registry tooling, anchor contract, and diagnostics), but realism gates remain far from passing at calibration scale. The highest-priority work is not parameter tuning; it is hard-invariant closure, structure repair in labor/fiscal/credit/firm/price transmission channels, and data-contract hardening. The strategy is to enforce conservation and accounting first, then repair structure, then calibrate behavior and path realism.

## Current State Assessment
Strengths: robust codebase organization, comprehensive docs, working registry validation pipeline, and reproducible anchor-gate harnesses; Phase 3 has cleared labor hard-fail conditions (`labor_state_impossible`, `participation_state_impossible`) across calibration seeds. Weaknesses: anchor gate remains FAIL with 4/5 debt hard-fail seeds (`debt_explosion`); baseline regression and directionality have active failures; high-impact metrics remain under-scaled or structurally inconsistent; some scorecard mappings are low-confidence proxies. Phase 4 closed as partial with a known residual (`debt_explosion` 4/5): key learning is that debt blow-up is downstream of GDP/output under-scaling and persistent structural deficits, not primarily a fiscal-response tuning problem. Three of four required verification commands are currently blocked by checkpoint deserialization failures (`segfault`/`EOFError`), so checkpoint infrastructure repair is now a sequencing blocker. `Pkg.test()` is not usable in this repo shape, so explicit script-based validation remains the operational standard.

## Phase Overview
| Phase | Name | Goal | Complexity | Status |
|-------|------|------|-----------|--------|
| 1 | Hard-Invariant Contract Unification | Make conservation and accounting hard invariants first-class release blockers. | High | Complete |
| 2 | Stock-Flow Reconciliation Backbone | Ensure monetary/fiscal/financial flow accounting closes each step and each run. | Very High | Complete |
| 3 | Labor-State Feasibility Repair | Eliminate impossible labor-state failures and restore participation/unemployment coherence. | High | Complete |
| 4 | Fiscal-Labor Coupling Redesign | Remove debt-explosion failure mode without collapsing labor support channels. | Very High | Partial - Closed With Known Residual (`debt_explosion` 4/5) |
| 4.5 | Checkpoint Infrastructure Repair | Restore checkpoint deserialization reliability so required validation commands run end-to-end. | Medium | Complete |
| 5 | Price-Output Transmission Stabilization | Resolve deflation and output under-scaling with stable nominal-demand transmission. | Very High | Partial - Closed With Known Residual (inflation/GDP 0/5, structure-limited) |
| 6 | Credit Depth Structure Repair | Fix chronic credit-stock under-scaling with structurally plausible demand/supply channels. | Very High | Partial - Closed With Known Residual (credit stock 134-340B vs 430-600B target) |
| 7 | Firm Population Dynamics Repair | Correct establishment-count under-scaling via composition-aware churn dynamics. | Very High | Partial - Closed With Known Residual (firm-count gap remains structure-limited) |
| 7.5 | Debt Stabilization Revisit (Post-Output Repair) | Revisit debt/GDP stabilization via existing fiscal channels before new mechanisms. | Medium | Partial - Closed With Known Residual (debt/GDP heterogeneity is denominator-driven, not resolvable via fiscal-channel-only tuning) |
| 8 | Data Pipeline and Proxy Hardening | Raise data confidence and reduce reliance on low-confidence realism proxies. | Medium | Complete |
| 9 | Cross-Seed Regime Convergence | Diagnose and reduce seed bifurcation and universal mechanism biases before renewed calibration. | Very High | Not Started |
| 9.5 | Anchor Calibration Pass (Post-Convergence) | Re-attempt 1986 anchor calibration after Phase 9 convergence work reduces cross-seed dispersion. | High | Not Started |
| 10 | Path Realism Calibration Pass | Fit 1986-present trajectory statistics (not just anchor year levels). | High | Not Started |
| 11 | Promotion-Grade Reliability and Meta-Loop Hardening | Make autonomous loop decisions and promotions gate-enforced and drift-resistant. | Medium | Not Started |

## Detailed Phases
## Phase 1: Hard-Invariant Contract Unification

**Goal**: Establish one authoritative hard-invariant suite for money conservation, labor conservation, goods market clearing, and flow-of-funds consistency.

**Why Now**: Current gate stack mixes registry invariants and anchor hard-fail conditions; this must be unified before structural tuning so regressions are unambiguous.

**Success Criteria**:
- [ ] Hard-invariant definitions are explicit, non-duplicative, and executable from one command path.
- [ ] Hard-invariant pass/fail is recorded alongside every anchor/path gate artifact.
- [ ] Anchor gate impact: hard-fail diagnosis becomes deterministic and comparable run-to-run (no ambiguity on invariant status).

**Estimated Complexity**: High

**Key Areas**: `docs/registry/`, `docs/realism_scorecard/`, `scripts/registry/`, `scripts/realism_scorecard/`, `test/`

**Risks**: Overlapping definitions can create false disagreement between gates; tightening checks may initially increase visible failures.

**Status**: Complete

## Phase 2: Stock-Flow Reconciliation Backbone

**Goal**: Enforce step-level and run-level stock-flow closure across households, firms, government, banking, and housing channels.

**Why Now**: Structure repair is unsafe until accounting closure is demonstrably correct under all active funding/transfer/debt channels.

**Success Criteria**:
- [ ] Reconciliation reports show bounded residuals for core stock-flow identities at calibration scale.
- [ ] No unexplained leakage/creation detected in fiscal, credit, and housing debt synchronization paths.
- [ ] Anchor gate impact: reduced incidence of debt-related hard-fails and improved fiscal metric stability.

**Estimated Complexity**: Very High

**Key Areas**: `src/econsim/step_phases.jl`, `src/econsim/credit.jl`, `src/econsim/types/*`, `src/econsim/metrics.jl`, `test/test_registry_invariants.jl`

**Risks**: Reconciliation logic can expose latent model-design assumptions that require broader mechanism changes.

**Status**: Complete

## Phase 3: Labor-State Feasibility Repair

**Goal**: Remove impossible labor-state trajectories and restore internal coherence between participation, U3, U6-like, and labor-status transitions.

**Why Now**: Labor-state hard-fails are universal across current anchor seeds and block meaningful interpretation of downstream fiscal/output behavior.

**Success Criteria**:
- [ ] `labor_state_impossible` and `participation_state_impossible` hard-fails are eliminated on calibration seeds.
- [ ] Labor identity checks remain stable across long runs and checkpoint starts.
- [ ] Anchor gate impact: material improvement in `anchor.labor.participation` and `anchor.labor.unemployment_u3` pass fractions.

**Estimated Complexity**: High

**Key Areas**: `src/econsim/step.jl`, `src/econsim/markets/labor_market.jl`, `src/econsim/markets/job_search.jl`, `src/econsim/metrics.jl`, labor scorecard artifacts

**Risks**: Fixing labor-state feasibility may shift unemployment dynamics and expose calibration debt elsewhere.

**Status**: Complete

## Phase 4: Fiscal-Labor Coupling Redesign

**Goal**: Redesign fiscal response channels so labor support and debt stability can be satisfied simultaneously.

**Why Now**: Debt-explosion hard-fail persists and is tightly coupled to labor-state dynamics; this is a major P0 blocker.

**Success Criteria**:
- [ ] `debt_explosion` hard-fail is eliminated for calibration seeds under retained settings.
- [ ] Fiscal flows remain bounded and policy-consistent across recessions and recoveries.
- [ ] Anchor gate impact: improved `anchor.fiscal.debt_to_gdp` pass fraction without regressing labor hard-fail recovery.

**Estimated Complexity**: Very High

**Key Areas**: fiscal channels in step orchestration, government and transfer parameter surfaces, scorecard fiscal diagnostics

**Risks**: Overcorrecting debt dynamics can suppress stabilizers and worsen unemployment/output realism.

**Status**: Partial - Closed With Known Residual (`debt_explosion` 4/5)

**Phase Learning (Closeout)**: Debt-explosion is downstream of output/GDP denominator under-scaling plus persistent structural deficit generation; bounded fiscal-response channels alone did not resolve hard-fail incidence.

## Phase 4.5: Checkpoint Infrastructure Repair

**Goal**: Repair checkpoint serialization/deserialization so required verification commands execute reliably from checkpoint paths.

**Why Now**: During Phase 4, three of four required verification commands were repeatedly blocked by checkpoint load failures (`segfault`/`EOFError`), which removed required validation coverage and made retention decisions less trustworthy.

**Success Criteria**:
- [x] `julia --project=. scripts/scenarios/test_phase1_quick.jl` runs successfully through checkpoint path.
- [x] `julia --project=. test/test_runtime_parameters.jl` remains green (control check).
- [x] `julia --project=. test/test_baseline_regression.jl` runs without checkpoint deserialize crash.
- [x] `CHECK=1 julia --project=. scripts/generate_parameter_reference.jl` remains green.
- [x] `julia --project=. test/test_registry_invariants.jl` runs without checkpoint deserialize crash.

**Estimated Complexity**: Medium

**Key Areas**: checkpoint save/load utilities, anchor checkpoint artifacts, scenario/test harness checkpoint initialization path

**Risks**: Fixes that only bypass checkpoint paths can mask state-compatibility defects; acceptance requires full command-level recovery, not scratch-only fallback.

**Status**: Complete

**Phase Learning (Closeout)**: Checkpoint artifact refresh plus guardrail coverage restored required command-path reliability. Validation now executes through checkpoint initialization without checkpoint deserialize crashes/segfault failure mode in required workflows, so subsequent phase retention decisions have full command-level coverage again.

## Phase 5: Price-Output Transmission Stabilization

**Goal**: Stabilize nominal demand and price-output feedback to eliminate chronic deflation and GDP under-scaling.

**Why Now**: Debt/GDP stabilization requires a credible GDP denominator first; inflation, nominal GDP, and real GDP anchors currently fail together, signaling a shared transmission problem.

**Success Criteria**:
- [ ] Inflation dynamics avoid persistent deflation under calibration baseline.
- [ ] Real and nominal output levels improve without violating hard invariants.
- [ ] Anchor gate impact: improved pass fractions for `anchor.prices.inflation_yoy`, `anchor.output.nominal_gdp_level`, and `anchor.output.real_gdp_level`.

**Estimated Complexity**: Very High

**Key Areas**: goods market, inventory dynamics, investment/output coupling, pricing dynamics, macro metric collection

**Risks**: Fixes can overinflate or create unstable oscillations if nominal anchoring is too aggressive.

**Status**: Partial - Closed With Known Residual (inflation/GDP 0/5, structure-limited)

**Phase Learning (Closeout)**:
- Retained changes: goods-market settlement closure, demand-pressure unification, production/inventory coupling, markup damping, and inventory test hardening.
- Key insight: cross-seed heterogeneity (GDP spans roughly 50% undershoot to 33% overshoot) combined with universal deflation indicates output-level misses are downstream of structural gaps in credit depth, firm population, and labor-market behavior, not fixable by price-output coupling alone.
- Hard invariant improvement retained: debt-explosion hard-fail incidence improved from 4/5 seeds to 3/5 seeds.

## Phase 6: Credit Depth Structure Repair

**Goal**: Increase realism of credit creation and retention so bank-loan stock reaches plausible scale without destabilizing other sectors.

**Why Now**: This is now the highest-leverage structural blocker after Phase 5 closeout: bank loan stock remains around one-tenth of target across seeds, starving investment, suppressing output, and reinforcing deflation.

**Success Criteria**:
- [ ] Credit stock metrics move materially toward target bands across calibration seeds.
- [ ] Credit-directionality tests pass consistently, including previously failing credit-related sensitivities.
- [ ] Anchor gate impact: improved `anchor.credit.bank_loans_stock` pass fraction with no new hard-fails.

**Estimated Complexity**: Very High

**Key Areas**: `src/econsim/credit.jl`, `src/econsim/types/banking_sector.jl`, investment-credit interactions, registry flows/invariants

**Risks**: Credit deepening can induce asset-price or debt-instability side effects if not coupled with safeguards.

**Status**: Partial - Closed With Known Residual (credit stock 134-340B vs 430-600B target)

**Phase Learning (Closeout)**: Credit depth improved ~4x through structural supply-side repair (creditor priority, recovery path, segmented accounting), but residual gap (134-340B vs 430-600B target) is downstream of firm-population under-scaling and demand/output coupling, not addressable through credit-mechanism tuning alone. Parameter probes on recovery/repayment rates showed non-monotonic or debt-explosion-coupled responses, confirming structure-limited classification.

## Phase 7: Firm Population Dynamics Repair

**Goal**: Correct establishment-count under-scaling via structure-aware entry/exit/composition dynamics.

**Why Now**: Firm-count miss is large and coupled to labor, output, and credit channels; scalar churn tuning has not closed the gap.

**Success Criteria**:
- [ ] Active-firm population dynamics remain stable and plausible across calibration seeds.
- [ ] Directionality case `firm.startup_capital_total_firm_debt` (currently failing) is resolved and suite returns green.
- [ ] Anchor gate impact: improved `anchor.firm.establishment_count_proxy` pass fraction without fiscal/labor regressions.

**Estimated Complexity**: Very High

**Key Areas**: `src/econsim/dynamics/firm_dynamics.jl`, `src/econsim/initialize.jl`, firm-related scorecard diagnostics

**Risks**: Increasing firm counts without demand/credit support can create churn instability and false activity.

**Status**: Complete

**Phase Learning (Closeout)**:
- Added deterministic proxy-quality audit artifacts (`JSON` + `Markdown`) with explicit reason tags and remediation hints, making weak mappings operationally visible instead of descriptive-only.
- Hardened the top proxy mappings (U-6 reconstruction, housing direct price-to-income ratio, establishment count/entry alignment to Census BDS) and retained strict pipeline compatibility.
- Added strict-mode freshness/history enforcement in source fetch plus strict snapshot coverage checks, improving traceability and failure diagnostics without touching simulator flow mechanics.
- Residual anchor-gate misses are now more clearly attributable to model-structure/calibration gaps rather than stale-source ambiguity.

## Phase 7.5: Debt Stabilization Revisit (Post-Output Repair)

**Goal**: Revisit debt/GDP stabilization after output denominator repair using existing Phase 4 fiscal control surfaces before adding new fiscal mechanisms.

**Why Now**: Phase 4 evidence indicates fiscal channels were not the primary blocker; they should be re-evaluated only after Price-Output transmission (Phase 5) improves GDP scaling.

**Implementation Note**: Reuse and retune the four Phase 4 channels already scaffolded, tested, and retained as default-off surfaces:
- [x] debt revenue stabilizer
- [x] debt primary-balance guardrail
- [x] debt stock levy
- [x] debt surplus-target spending cap

**Success Criteria**:
- [ ] `debt_explosion` hard-fail incidence decreases versus Phase 4 retained baseline without labor hard-fail regressions.
- [ ] Any channel activation retained in baseline remains bounded and accounting-consistent under registry invariants.

**Estimated Complexity**: Medium

**Key Areas**: fiscal channels in `step_phases.jl`, fiscal diagnostics and anchor hard-fail artifacts

**Risks**: Premature activation before output denominator recovery can recreate Phase 4 failure pattern.

**Status**: Partial - Closed With Known Residual (debt/GDP heterogeneity is denominator-driven, not resolvable via fiscal-channel-only tuning)

**Phase Learning (Closeout)**:
- Retained tuning from the revisit is limited to modest debt revenue stabilizer compression at high debt states; it preserves hard-fail safety.
- All four existing Phase 4 fiscal channels were exercised in bounded slices, including stock-levy and surplus-target pilots.
- Existing channels are necessary for hard-fail safety (`debt_explosion` remained `0/5` only with active channel protections), but insufficient for debt/GDP target closure.
- Residual heterogeneity is denominator/output-driven across seeds (including the low-debt outlier behavior) and is not closable through fiscal-channel-only tuning.

## Phase 8: Data Pipeline and Proxy Hardening

**Goal**: Improve source quality, metric mappings, and confidence labels so calibration is performed against robust targets.

**Why Now**: Several high-impact scorecard metrics are still low-confidence proxies; calibration on weak targets wastes cycles.

**Success Criteria**:
- [ ] Low-confidence anchor/path mappings are reduced or explicitly justified with stronger evidence notes.
- [ ] Source freshness and transform traceability are automated for critical metrics.
- [ ] Anchor gate impact: improved interpretability of failures and reduced proxy-driven ambiguity in pass/fail decisions.

**Estimated Complexity**: Medium

**Key Areas**: `docs/realism_scorecard/data/*`, `scripts/realism_scorecard/*`, `docs/registry/data/evidence.yaml`

**Risks**: Better data may initially worsen apparent fit by removing permissive proxies.

**Status**: Not Started

## Phase 9: Cross-Seed Regime Convergence

**Goal**: Diagnose and repair structural tipping-point dynamics that create cross-seed labor/fiscal/output regime bifurcation and universal mechanism biases.

**Why Now**: The prior calibration pass was exhaustively attempted and closed with no retainable parameter-only improvements. Calibration is currently blocked by structural dispersion and universal misses, not by missing parameter probes.

**Success Criteria**:
- [ ] Bifurcation drivers are explicitly diagnosed with reproducible seed-class evidence (tight-labor vs slack-labor regimes).
- [ ] Universal deflation bias is reduced through mechanism-level changes (not scalar tuning only).
- [ ] Universal homeownership overshoot is reduced through mechanism-level housing adjustments.
- [ ] Cross-seed dispersion narrows enough that calibration pass/fail movement becomes stable and interpretable.
- [ ] Anchor gate impact: improved cross-seed consistency on critical labor/fiscal domains without hard-invariant regressions.

**Estimated Complexity**: Very High

**Key Areas**: labor market transitions and matching throughput, pricing/nominal-demand transmission, housing ownership transition mechanics, seed-policy diagnostics/artifacts

**Risks**: Structural edits can improve one seed class while destabilizing another unless diagnostics are treated as first-class gates.

**Status**: Not Started

## Phase 9.5: Anchor Calibration Pass (Post-Convergence)

**Goal**: Re-attempt 1986 anchor calibration once Phase 9 convergence work has reduced seed bifurcation and universal mechanism bias.

**Why Now**: Calibration retention must be postponed until convergence work restores a meaningful, low-dispersion response surface.

**Success Criteria**:
- [ ] Critical anchor thresholds meet required pass fractions for calibration tier.
- [ ] Hard-fail seed count is reduced to zero under strict mode.
- [ ] Anchor gate impact: transition from FAIL to PASS (or bounded PASS_WITH_WARNINGS policy outcome, if defined).

**Estimated Complexity**: High

**Key Areas**: runtime parameter surfaces, anchor evaluator, scorecard artifacts, retained baseline configs

**Risks**: Premature retuning before convergence closure can reintroduce compensating regressions and false retention decisions.

**Status**: Not Started

**Phase Learning (Former Phase 9 Closeout, 2026-02-24)**:
- Closed as **Partial - Closed With Known Residual** after eight bounded calibration iterations with zero retainable parameter-only improvements.
- Cross-seed regime bifurcation remained large (U3 roughly `1.9%..13.8%`; nominal GDP roughly `$2.6T..$6.4T` scale-equivalent spread).
- Universal mechanism biases persisted across seeds (deflation roughly `-2.5%..-5.6%`; homeownership overshoot roughly `+8..+10pp`).
- Conclusion: parameter-only calibration is blocked until structural convergence is addressed first.

## Phase 10: Path Realism Calibration Pass

**Goal**: Fit long-run path statistics (1986-present) across labor, inflation, growth, debt, housing, credit, and churn metrics.

**Why Now**: Path calibration is meaningful only once anchor realism is credible and structural channels are stable.

**Success Criteria**:
- [ ] Path metrics reach configured pass-fraction thresholds on promotion-relevant seed tiers.
- [ ] Crisis-tail and volatility metrics are plausible without forcing exact event timing.
- [ ] Anchor gate impact: anchor pass is retained while path gate moves to passing status.

**Estimated Complexity**: High

**Key Areas**: path scorecard pipeline, simulation runner policy, cross-domain calibration settings

**Risks**: Overfitting to path summaries can hide mechanism weaknesses unless invariants remain strict.

**Status**: Not Started

## Phase 11: Promotion-Grade Reliability and Meta-Loop Hardening

**Goal**: Make autonomous improvement cycles safe and repeatable with enforced gate discipline and drift detection.

**Why Now**: Once realism quality improves, governance must prevent regression and false promotions.

**Success Criteria**:
- [ ] CI/reporting enforces hard invariants + anchor/path gates as promotion requirements.
- [ ] Meta-loop state/report artifacts consistently capture before/after gate baselines per phase.
- [ ] Anchor gate impact: no unreviewed regression in hard-fail conditions across subsequent iterations.

**Estimated Complexity**: Medium

**Key Areas**: `docs/meta_loop/`, CI workflows, gate scripts, artifact generation and freshness checks

**Risks**: Operational complexity may rise; poor automation ergonomics can reduce iteration speed.

**Status**: Not Started

## Dependencies
- Phase 1 -> prerequisite for all later phases.
- Phase 2 depends on Phase 1.
- Phase 3 depends on Phase 2.
- Phase 4 depends on Phase 3.
- Phase 4.5 depends on Phase 4 closeout evidence and is a blocker for subsequent phase validation coverage.
- Phase 5 depends on Phase 4 and Phase 4.5.
- Phase 6 depends on Phase 2 and Phase 5.
- Phase 7 depends on Phase 3, Phase 5, and Phase 6.
- Phase 7.5 depends on Phase 5 and should be evaluated before Phase 9 retention decisions.
- Phase 8 can run in parallel after Phase 1, but must complete before Phase 9 sign-off.
- Phase 9 depends on Phases 1-8 and Phase 7.5.
- Phase 9.5 depends on Phase 9.
- Phase 10 depends on Phase 9.5.
- Phase 11 depends on Phase 10.

## Execution Order Update
- Next execution priority is **Phase 9 (Cross-Seed Regime Convergence)**.
- Sequencing after that is **Phase 9.5 -> Phase 10 -> Phase 11**.

## Risk Register
1. Structural coupling risk
Mitigation: enforce bounded phase scope and require multi-seed regression checks after every retained change.

2. Metric-quality risk (proxy fragility)
Mitigation: prioritize data/proxy hardening before final calibration retention decisions.

3. Hidden accounting leakage risk
Mitigation: unify hard invariants and reconciliation diagnostics before behavior tuning.

4. Regression drift across autonomous iterations
Mitigation: gate-based retention policy and explicit before/after artifact logging in meta-loop state.

5. Computational throughput risk (slow full-scale validation)
Mitigation: tiered validation workflow (smoke -> calibration -> promotion) with strict retention at calibration/promotion tiers.

## Notes
- This plan intentionally avoids prescribing implementation-level edits; those belong in per-phase execution plans.
- Current baseline includes mixed validation state: registry invariants pass, but directionality and baseline regression currently fail in specific slices and must be treated as first-class blockers.
- `ANCHOR_GATE_AFTER` is expected unchanged for Step 0 because this phase is planning-only.
