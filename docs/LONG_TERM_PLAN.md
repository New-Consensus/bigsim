# BeforeIT-Sim Long-Term Improvement Plan

**Generated**: 2026-02-23
**Plan Version**: 1
**Baseline Anchor Gates**: 1/12 threshold-passing metrics (`anchor.housing.homeownership_rate` only) on latest anchor artifact (`2026-02-23T01:43:25.795`); hard-fail conditions active on 5/5 seeds (`labor_state_impossible`, `participation_state_impossible`, `debt_explosion`)

## Executive Summary
The simulator has strong infrastructure (modular runtime, registry tooling, anchor contract, and diagnostics), but realism gates remain far from passing at calibration scale. The highest-priority work is not parameter tuning; it is hard-invariant closure, structure repair in labor/fiscal/credit/firm/price transmission channels, and data-contract hardening. The strategy is to enforce conservation and accounting first, then repair structure, then calibrate behavior and path realism.

## Current State Assessment
Strengths: robust codebase organization, comprehensive docs, working registry validation pipeline, and reproducible anchor-gate harnesses. Weaknesses: anchor gate remains FAIL with 5/5 hard-fail seeds; baseline regression and directionality have active failures; high-impact metrics remain under-scaled or structurally inconsistent; some scorecard mappings are low-confidence proxies. `Pkg.test()` is not usable in this repo shape, so explicit script-based validation remains the operational standard.

## Phase Overview
| Phase | Name | Goal | Complexity | Status |
|-------|------|------|-----------|--------|
| 1 | Hard-Invariant Contract Unification | Make conservation and accounting hard invariants first-class release blockers. | High | Not Started |
| 2 | Stock-Flow Reconciliation Backbone | Ensure monetary/fiscal/financial flow accounting closes each step and each run. | Very High | Not Started |
| 3 | Labor-State Feasibility Repair | Eliminate impossible labor-state failures and restore participation/unemployment coherence. | High | Not Started |
| 4 | Fiscal-Labor Coupling Redesign | Remove debt-explosion failure mode without collapsing labor support channels. | Very High | Not Started |
| 5 | Credit Depth Structure Repair | Fix chronic credit-stock under-scaling with structurally plausible demand/supply channels. | Very High | Not Started |
| 6 | Firm Population Dynamics Repair | Correct establishment-count under-scaling via composition-aware churn dynamics. | Very High | Not Started |
| 7 | Price-Output Transmission Stabilization | Resolve deflation and output under-scaling with stable nominal-demand transmission. | Very High | Not Started |
| 8 | Data Pipeline and Proxy Hardening | Raise data confidence and reduce reliance on low-confidence realism proxies. | Medium | Not Started |
| 9 | Anchor Calibration Pass (Post-Structure) | Recalibrate 1986 anchors after structural repairs under strict seed policy. | High | Not Started |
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

**Status**: Not Started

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

**Status**: Not Started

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

**Status**: Not Started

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

**Status**: Not Started

## Phase 5: Credit Depth Structure Repair

**Goal**: Increase realism of credit creation and retention so bank-loan stock reaches plausible scale without destabilizing other sectors.

**Why Now**: Credit under-scaling is severe and repeatedly resistant to bounded tuning, indicating structural limitations.

**Success Criteria**:
- [ ] Credit stock metrics move materially toward target bands across calibration seeds.
- [ ] Credit-directionality tests pass consistently, including previously failing credit-related sensitivities.
- [ ] Anchor gate impact: improved `anchor.credit.bank_loans_stock` pass fraction with no new hard-fails.

**Estimated Complexity**: Very High

**Key Areas**: `src/econsim/credit.jl`, `src/econsim/types/banking_sector.jl`, investment-credit interactions, registry flows/invariants

**Risks**: Credit deepening can induce asset-price or debt-instability side effects if not coupled with safeguards.

**Status**: Not Started

## Phase 6: Firm Population Dynamics Repair

**Goal**: Correct establishment-count under-scaling via structure-aware entry/exit/composition dynamics.

**Why Now**: Firm-count miss is large and coupled to labor, output, and credit channels; scalar churn tuning has not closed the gap.

**Success Criteria**:
- [ ] Active-firm population dynamics remain stable and plausible across calibration seeds.
- [ ] Directionality case `firm.startup_capital_total_firm_debt` (currently failing) is resolved and suite returns green.
- [ ] Anchor gate impact: improved `anchor.firm.establishment_count_proxy` pass fraction without fiscal/labor regressions.

**Estimated Complexity**: Very High

**Key Areas**: `src/econsim/dynamics/firm_dynamics.jl`, `src/econsim/initialize.jl`, firm-related scorecard diagnostics

**Risks**: Increasing firm counts without demand/credit support can create churn instability and false activity.

**Status**: Not Started

## Phase 7: Price-Output Transmission Stabilization

**Goal**: Stabilize nominal demand and price-output feedback to eliminate chronic deflation and GDP under-scaling.

**Why Now**: Inflation, nominal GDP, and real GDP anchors all fail together, signaling a shared transmission problem.

**Success Criteria**:
- [ ] Inflation dynamics avoid persistent deflation under calibration baseline.
- [ ] Real and nominal output levels improve without violating hard invariants.
- [ ] Anchor gate impact: improved pass fractions for `anchor.prices.inflation_yoy`, `anchor.output.nominal_gdp_level`, and `anchor.output.real_gdp_level`.

**Estimated Complexity**: Very High

**Key Areas**: goods market, inventory dynamics, investment/output coupling, pricing dynamics, macro metric collection

**Risks**: Fixes can overinflate or create unstable oscillations if nominal anchoring is too aggressive.

**Status**: Not Started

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

## Phase 9: Anchor Calibration Pass (Post-Structure)

**Goal**: Achieve a passing 1986 anchor gate under calibration-tier seed policy after structural and data-quality repairs.

**Why Now**: Calibration should only occur after invariant closure, structural repair, and metric-quality improvements.

**Success Criteria**:
- [ ] Critical anchor thresholds meet required pass fractions for calibration tier.
- [ ] Hard-fail seed count is reduced to zero under strict mode.
- [ ] Anchor gate impact: transition from FAIL to PASS (or bounded PASS_WITH_WARNINGS policy outcome, if defined).

**Estimated Complexity**: High

**Key Areas**: runtime parameter surfaces, anchor evaluator, scorecard artifacts, retained baseline configs

**Risks**: Local improvements can regress other domains without careful multi-seed retention discipline.

**Status**: Not Started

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
- Phase 5 depends on Phase 2 and Phase 4.
- Phase 6 depends on Phase 3 and Phase 5.
- Phase 7 depends on Phase 4, Phase 5, and Phase 6.
- Phase 8 can run in parallel after Phase 1, but must complete before Phase 9 sign-off.
- Phase 9 depends on Phases 1-8.
- Phase 10 depends on Phase 9.
- Phase 11 depends on Phase 10.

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

