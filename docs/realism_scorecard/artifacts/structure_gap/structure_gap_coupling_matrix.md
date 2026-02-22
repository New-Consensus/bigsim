# Structure Gap Coupling Matrix (Phase 5C)

Generated: 2026-02-22T23:45:00Z

## Scope
- Tier: calibration (`20000` households, `920` firms)
- Seeds: `42,123,456,789,101112`
- Evidence inputs:
  - `docs/realism_scorecard/artifacts/structure_gap/labor_impossible_state_incidents.md`
  - `docs/realism_scorecard/artifacts/structure_gap/fiscal_stabilizer_probe_comparison.md`
  - `docs/realism_scorecard/artifacts/structure_gap/credit_spillover_matrix.md`
  - `docs/realism_scorecard/artifacts/structure_gap/firm_composition_dependency_map.md`
  - `docs/realism_scorecard/artifacts/structure_gap/deflation_instability_envelope.md`
  - `docs/realism_scorecard/artifacts/anchor_gate/anchor_gate_summary.md`

Coupling legend:
- `H`: high coupling (repeated large movement or hard-fail linkage)
- `M`: medium coupling (consistent movement without primary hard-fail role)
- `L`: low coupling (secondary or limited movement)

## Cross-Gap Coupling Matrix

| Gap ID | Labor (U3/LFPR/U6) | Fiscal Debt/GDP | Credit Stock | Firm Count | Prices/Output | Housing | Primary evidence signals |
|---|---|---|---|---|---|---|---|
| `gap1_labor_participation_unemployment` | H | M | L | M | M | L | Hard-fail participation impossible in `25/25` labor probes; onset months `112..214`; labor transitions stay accounting-feasible but still produce impossible LFPR bounds. |
| `gap2_fiscal_stock_flow_debt_pressure` | H | H | M | M | M | L | Debt-explosion in `24/25` probes; joint debt+labor anchor closure `0/5` for all scenarios; debt brake active share `0.684..0.832` with transfer uplift ~`1.00x`. |
| `gap3_credit_demand_supply_under_scaling` | M | H | H | H | M | M | Year-40 credit feasibility `0/5` in all scenarios; best demand-side lift `0.588%`, best supply-side lift `4.179%`; spillovers move debt/labor/housing before closure. |
| `gap4_firm_count_under_scaling` | H | H | H | H | M | M | Year-40 firm feasibility `0/5` in all scenarios; mean active firms `289.817..444.900` vs `13000..15500`; scalar/cohort probes alter debt/labor/credit strongly. |
| `gap5_price_output_deflation` | M | M | L | M | H | L | Joint inflation+nominal GDP+real GDP closure `0/5` in all scenarios; deflation-slump month share `0.114..0.429`, overshoot share `0.235..0.379`. |

## Ranked Structure Candidates (Evidence-Backed)

| Rank | Candidate | Gap basis | Classification | Expected impact | Complexity | Why ranked here |
|---:|---|---|---|---|---|---|
| 1 | Fiscal-labor decoupled stabilizer channel | Gap 2 | `structure-limited` | Very high | L | Only all-seed hard-fail family with debt/labor joint infeasibility under bounded probes (`0/5` joint closure in all scenarios). |
| 2 | Segmented credit channels (purpose + amortization controls) | Gap 3 | `structure-limited` | High | L | Deep under-scaling persists with dual-axis bounded probes and cross-domain regressions before closure. |
| 3 | Composition-aware firm entry/exit viability states | Gap 4 | `structure-limited` | High | L | Global scalar and cohort probes both fail (`0/5`), with strong coupling into labor/fiscal/credit. |
| 4 | Nominal-demand anchoring in price-output pipeline | Gap 5 | `structure-limited` | High | L | Orthogonal probes stay inside instability envelope and never achieve joint closure. |
| 5 | Labor transition-rule redesign for participation feasibility | Gap 1 | `rule-limited` | Medium-high | M | Participation impossible-state persists in every bounded labor probe despite feasible transition accounting. |

## Dependency-Aware Phase 6 Sequence

1. Land fiscal-labor decoupled stabilizer channel first (reduces dominant hard-fail pressure and debt-labor conflict).
2. Add segmented credit channels second (improves financing depth needed by firm and output mechanisms).
3. Implement composition-aware firm entry/exit third (uses improved credit depth; targets establishment scaling).
4. Add nominal-demand anchor fourth (stabilizes inflation/output once labor-fiscal-credit constraints are less binding).
5. Apply labor transition-rule redesign fifth (closes participation infeasibility contract after upstream macro coupling reductions).

## Notes
- This matrix is diagnostic synthesis only; no calibration retuning or structure implementation is included.
- Coupling/intensity assignments are evidence-backed from the five per-gap artifact bundles above.
