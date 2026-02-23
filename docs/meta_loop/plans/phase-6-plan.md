# Phase 6: Credit Depth Structure Repair — Implementation Plan

## Current State Analysis

Baseline strict anchor (`2026-02-23T22:20:27.040`) remains `FAIL` with `1/12` threshold metrics passing and `3/5` hard-fail seeds (`debt_explosion`).

Phase-6 target metric remains fully missed:

- `anchor.credit.bank_loans_stock`: `0/5` pass fraction
- Seed range: `11.39` to `72.99` (billions) vs target `430–600`

From direct code + diagnostics review:

1. Supply-side choke:
- Post-warmup commercial-bank lending capacity commonly collapses to `0.0` because capital-room becomes negative.
- Warmup probe (`seed=42`) shows reserve room positive but capital too low (`~22k`) relative to outstanding loans (`~1.86M`) under capital requirement constraints.

2. Capital destruction path:
- Firm bankruptcy path (`process_firm_bankruptcy!`) writes off both working-capital and investment loans via `write_off_loan!` (capital hit), while liquidation value is distributed to households rather than partially recovering bank exposures.
- This can drain commercial-bank capital and suppress future credit creation.

3. Demand/channel structure gap:
- Working-capital borrowing is driven by a short-horizon cash-buffer trigger; investment borrowing exists but remains small.
- Credit flows are not purpose-segmented for stock-retention controls.

4. Creation-destruction coupling:
- Diagnostic pipeline confirms gross creation is repeatedly offset by repayment/write-off destruction before anchor-scale stock can accumulate.

5. Test/contract gap:
- Existing default credit directionality cases are about banking capital-ratio responses, not credit-depth stock mechanisms.
- `test/test_credit.jl` still uses legacy `CentralBank` assumptions, not the production `CommercialBank` flow.

## Approach

Implement a bounded structural repair centered on credit retention and bank-capacity survivability before adding broad demand-side expansion.

Why this approach:

- The immediate blocker is structural supply collapse (capacity `0.0`), so deepening demand alone will not scale stock.
- The highest-leverage fix is to stop over-destructive bank-capital loss mechanics in firm default/exit paths while preserving accounting realism.
- Then layer explicit credit-stock segmentation and diagnostics so demand/supply channels can be tuned without blind aggregate side effects.

## Steps

1. Add Phase-6 credit diagnostics scaffolding (no behavior change first)
- Add persistent per-step metrics for:
  - working-capital issuance/repayment/write-off
  - investment-loan issuance/repayment/write-off
  - commercial-bank capital-room and reserve-room decomposition
- Expected outcome: explicit visibility into creation vs destruction and binding constraints.

2. Repair firm-default loss allocation to include creditor recovery before full write-off
- Rework bankruptcy liquidation sequencing so available liquidation value offsets bank exposures before residual write-off.
- Preserve transaction accounting and sector stock consistency.
- Expected outcome: reduce artificial capital destruction and sustain non-zero lending capacity.

3. Introduce segmented credit-stock accounting (bounded first slice)
- Add minimal segmented stock state for at least:
  - working capital
  - investment loans
- Reconcile segment totals to aggregate `bank_loans` each step.
- Expected outcome: explicit retention controls per segment without breaking aggregate metrics.

4. Decouple destruction dynamics by segment
- Apply separate repayment/write-off multipliers or schedules for working-capital vs investment loans.
- Keep defaults conservative and bounded.
- Expected outcome: reduce over-tight coupling where short-horizon working-capital churn prevents stock accumulation.

5. Expand/repair credit tests and directionality cases
- Update/add tests for:
  - post-default bank-loss recovery path
  - segment reconciliation invariant
  - non-negative segment amortization/write-off and capacity decomposition
- Add directionality cases tied to credit-depth controls (stock-level, not only capital-ratio metrics).
- Expected outcome: Phase-6 mechanisms become regression-protected and auditable.

6. Validate and retain
- Run required command set + strict anchor + registry invariant/directionality checks.
- Compare anchor and hard-fail profile to baseline.
- Retain only if hard invariants are preserved and credit stock materially improves.

## Risk Assessment

1. Risk: Over-correcting defaults inflates bank capital unrealistically
- Mitigation: cap recoverable liquidation at firm available assets and keep loss recognition explicit.

2. Risk: Higher credit stock worsens debt-explosion hard-fail incidence
- Mitigation: run strict anchor after each major step and reject any retained state that increases hard-fail seeds.

3. Risk: Segment bookkeeping diverges from aggregate metrics
- Mitigation: add strict per-step reconciliation assertions and invariant tests.

4. Risk: Scope creep into firm-dynamics redesign
- Mitigation: confine firm-touching changes to creditor recovery ordering and debt accounting only.

5. Risk: Legacy tests create false confidence/noise
- Mitigation: prioritize runtime-relevant tests (`registry`, `baseline`, `runtime`, phase-specific unit tests) and modernize legacy credit tests if touched.

## Validation Criteria

1. Hard invariants (must not regress)
- No new violations in conservation/consistency checks.
- Hard-fail seed count must not increase above baseline `3/5`.

2. Required AGENTS command set
- `julia --project=. scripts/scenarios/test_phase1_quick.jl`
- `julia --project=. test/test_runtime_parameters.jl`
- `julia --project=. test/test_baseline_regression.jl`
- `CHECK=1 julia --project=. scripts/generate_parameter_reference.jl`

3. Registry/credit integrity checks
- `julia --project=. test/test_registry_invariants.jl`
- `julia --project=. test/test_registry_directionality.jl`

4. Anchor + credit diagnostics
- `julia --project=. scripts/realism_scorecard/evaluate_anchor_gate.jl --strict`
- `julia --project=. scripts/realism_scorecard/structure_gap/diagnose_gap3_credit.jl`
- Focus metrics:
  - `anchor.credit.bank_loans_stock`
  - pre/post lending-capacity decomposition
  - segment-level creation/destruction traces

## Estimated Iterations

6-8 inner iterations:

1. Diagnostics scaffolding
2. Bankruptcy recovery sequencing fix
3. Segmented credit-stock state wiring
4. Segment-specific destruction controls
5. Tests + directionality additions
6. Full validation + retention decision
7. Optional bounded follow-up if anchor response is directionally positive but still below target
