# Phase 8 Notes — Data Pipeline and Proxy Hardening

Date: 2026-02-24
Phase: 8
Iteration: 1

## Step 1 Evidence (No simulation logic changes)

### Mandatory context reviewed

1. `AGENTS.md`
2. `docs/LONG_TERM_PLAN.md` (Phase 8 goal, scope, and success criteria)
3. `docs/meta_loop/state/current-state.json`
4. `docs/realism_scorecard/data/anchor_metrics.yaml`
5. `docs/realism_scorecard/data/path_metrics.yaml`
6. `docs/realism_scorecard/data/source_map.yaml`
7. `docs/realism_scorecard/OPEN_QUESTIONS.md`
8. `scripts/realism_scorecard/fetch_historical_series.jl`
9. `scripts/realism_scorecard/build_scorecard_snapshot.jl`
10. `scripts/realism_scorecard/evaluate_anchor_gate.jl`
11. `scripts/realism_scorecard/hard_invariant_contract.jl`
12. `test/test_scorecard_snapshot_contract.jl`

### Baseline anchor gate (strict)

Command:

`julia --project=. scripts/realism_scorecard/evaluate_anchor_gate.jl --strict`

Result (`generated_at=2026-02-24T03:00:02.189`):

- Verdict: `FAIL`
- Threshold metrics passing: `0/12`
- Hard-fail seeds: `0/5`
- Strict errors: `0`

### Current low-confidence proxy inventory

Low-confidence anchor metrics (`3`):

1. `anchor.labor.unemployment_u6_like` (backcast)
2. `anchor.firm.establishment_count_proxy` (`USNUM` proxy)
3. `anchor.housing.price_to_income_proxy` (index-ratio proxy)

Low-confidence path metrics (`3`):

1. `path.firm.establishment_count_mean` (`USNUM` proxy)
2. `path.firm.business_applications_mean` (post-2004 coverage)
3. `path.housing.price_to_income_proxy_mean` (index-ratio proxy)

### Pipeline and mapping observations

1. Source ingestion is deterministic but thin on freshness governance
- `fetch_historical_series.jl` fetches FRED CSV and writes raw + normalized artifacts.
- It does not enforce per-series staleness thresholds or domain-specific refresh policy checks.

2. Snapshot builder has explicit transform support but no mapping quality diagnostics
- `build_scorecard_snapshot.jl` supports direct and derived-ratio source transforms, plus optional affine transform.
- It computes values but does not produce ranking/explanations of mapping weakness.

3. Anchor evaluator enforces thresholds but not confidence-aware interpretation
- `evaluate_anchor_gate.jl` scores pass fractions across seeds and hard-fails.
- Confidence labels from metric YAML are not surfaced in gate decision interpretation.

4. Cross-seed heterogeneity is extreme in debt/GDP and not confined to low-confidence metrics
- `anchor.fiscal.debt_to_gdp` across seeds: `0.9621, 1.0042, 0.7462, 0.1067, 0.7015` (mean `0.7041`, CV `0.5097`).
- This supports the Phase 7.5 residual classification: denominator/output coupling remains dominant.

5. Weakest mapping candidates (proxy-risk first)
- U6-like backcast (no pre-1994 direct series)
- Establishment/churn proxies (`USNUM`, `BABATOTALSAUS`) vs simulator firm semantics
- Housing affordability index ratio (`USSTHPI / COMPRNFB`) vs household-income concept

### Initial diagnosis for Phase 8

- The data contract is complete enough to run, but currently lacks an automated quality lens that ranks weak mappings and links them to concrete hardening actions.
- Before replacing proxies, the immediate highest-leverage upgrade is to add a reproducible proxy-quality audit artifact that combines confidence labels, transform complexity, coverage limits, and observed cross-seed instability context.

## Iteration 1 Implementation and Validation

Date: 2026-02-24
Phase: 8
Iteration: 1

### 1) Phase 7.5 closure bookkeeping

- Updated `docs/LONG_TERM_PLAN.md`:
  - Added Phase `7.5` row in overview table.
  - Set Phase `7.5` status to:
    - `Partial - Closed With Known Residual (debt/GDP heterogeneity is denominator-driven, not resolvable via fiscal-channel-only tuning)`
  - Added closeout learning bullets reflecting retained evidence from Phase 7.5.
  - Updated execution priority to Phase 8.
- Updated `docs/meta_loop/state/current-state.json`:
  - `current_phase: 8`
  - `phase_status: IN_PROGRESS`
  - Added `7.5` to `completed_phases`
  - Updated `last_anchor_gate` to latest strict run.

### 2) Proxy-quality hardening implementation

- Added script:
  - `scripts/realism_scorecard/audit_proxy_quality.jl`
- Core behavior:
  - Loads anchor/path contracts and source map.
  - Optionally reads latest anchor gate artifact for seed-pass and heterogeneity context.
  - Scores each mapping using explicit reason tags (confidence level, proxy/backcast usage, derived transforms, source frequency, window span/coverage, anchor pass fraction, seed CV).
  - Produces deterministic artifacts:
    - `docs/realism_scorecard/artifacts/proxy_quality/proxy_quality_report.json`
    - `docs/realism_scorecard/artifacts/proxy_quality/proxy_quality_report.md`
- Added regression coverage:
  - `test/test_proxy_quality_audit.jl`
- Updated docs:
  - `docs/realism_scorecard/README.md`
  - `docs/realism_scorecard/OPEN_QUESTIONS.md`

### 3) Proxy-audit output highlights

Command:

`julia --project=. scripts/realism_scorecard/audit_proxy_quality.jl --strict`

Result:

- Metrics audited: `33`
- Top-ranked weak mappings:
  1. `anchor.labor.unemployment_u6_like` (score `18`)
  2. `anchor.housing.price_to_income_proxy` (score `14`)
  3. `anchor.firm.establishment_count_proxy` (score `13`)
  4. `anchor.fiscal.debt_to_gdp` (score `11`)
  5. `anchor.output.nominal_gdp_level` (score `11`)
  6. `anchor.output.real_gdp_level` (score `11`)

### 4) Required validation command status (post-change)

1. `julia --project=. scripts/scenarios/test_phase1_quick.jl`
- **PASS** (command completed; macro realism still poor with high long-run unemployment).

2. `julia --project=. test/test_runtime_parameters.jl`
- **PASS** (`47/47`).

3. `julia --project=. test/test_baseline_regression.jl`
- **FAIL** (known behavioral failure, not infra failure):
  - `final.unemployment_rate_u3` below lower bound (`0.01906 < 0.02`)
  - `trailing_avg_unemp_u3` below lower bound (`0.01538 < 0.02`)

4. `CHECK=1 julia --project=. scripts/generate_parameter_reference.jl`
- **PASS** (`Parameter reference is up to date`).

5. `julia --project=. scripts/realism_scorecard/evaluate_anchor_gate.jl --strict`
- **PASS (execution) / FAIL (gate verdict)**:
  - Verdict: `FAIL`
  - Threshold metrics passing: `0/12`
  - Hard-fail seeds: `0/5`
  - Strict errors: `0`

### Iteration-1 conclusion

- Phase 8 now has an executable proxy-risk surface rather than only descriptive proxy notes.
- The weakest mappings are explicitly ranked and reproducible, improving triage quality for denominator/proxy ambiguity revealed by cross-seed heterogeneity.
- Hard invariants remain preserved (`0/5` hard-fail seeds), while macro-fit remains outside target bands and requires subsequent structure/calibration work.

## Iteration 2 Implementation and Validation

Date: 2026-02-24
Phase: 8
Iteration: 2

### 1) Seed 789 bifurcation diagnosis

Cross-seed comparison confirms seed `789` divergence is not confined to weak proxy metrics and is therefore not a pure measurement artifact.

Anchor metric comparisons (`seed 789` vs median of other four seeds):

- `anchor.labor.unemployment_u3`: `0.4255` vs `10.4013` (ratio `0.041x`)
- `anchor.labor.participation`: `79.7233` vs `61.0300` (ratio `1.306x`)
- `anchor.output.real_gdp_level`: `17112.2630` vs `7263.1332` (ratio `2.356x`)
- `anchor.output.nominal_gdp_level`: `8251.6981` vs `3512.4523` (ratio `2.349x`)
- `anchor.fiscal.debt_to_gdp`: `0.1067` vs `0.8542` (ratio `0.125x`)
- `anchor.credit.bank_loans_stock`: `173.5770` vs `379.0661` (ratio `0.458x`)

Interpretation: seed `789` reflects a genuine model bifurcation regime (high-output / low-unemployment / low-debt state) rather than only proxy contamination. Proxy hardening improves measurement confidence, but structural dynamics remain the dominant cause of this seed split.

### 2) Top-3 weak mapping hardening

#### 2.1 U6-like backcast hardening

- Replaced fixed U3+spread backcast with reconstructed broad-underutilization mapping:
  - `UNRATE + 100 * (LNS12032194 / CLF16OV)` + overlap-calibrated affine offset (`+1.0004`)
- Added new source-map series:
  - `src.fred.part_time_economic_reasons`
  - `src.fred.civilian_labor_force_level`
- Extended snapshot builder with `components.formula_type: base_plus_ratio` for deterministic multi-series derived mappings.

#### 2.2 Housing price-to-income hardening

- Replaced index-over-index proxy (`USSTHPI / COMPRNFB`) with direct affordability ratio:
  - `MSPUS / MEHOINUSA646N`
- Added source-map series:
  - `src.fred.median_house_price`
  - `src.fred.median_household_income`

#### 2.3 Establishment count proxy hardening (BED/BDS alignment)

- Replaced stock proxy source from `USNUM` to Census BDS establishment stock:
  - `src.census.bds_establishment_count` (`ESTAB`, NAICS `00`, US total)
- Replaced entry-flow proxy metric source from post-2004 `BABATOTALSAUS` to BDS entries:
  - `src.census.bds_establishment_entry` (`ESTABS_ENTRY`)
- Added Census BDS provider support in fetch pipeline.

### 3) Freshness and traceability enforcement

- Added source-level quality policy enforcement in `fetch_historical_series.jl`:
  - staleness thresholds (`max_staleness_days`, frequency defaults),
  - minimum history checks (`min_history_start`),
  - strict-mode quality failures.
- Added traceability metadata to normalized source artifacts:
  - `citation`, `value_notes`, coverage dates, staleness diagnostics, quality block.
- Added snapshot coverage enforcement in `build_scorecard_snapshot.jl`:
  - metric window coverage ratio computed against expected frequency count,
  - `insufficient_coverage` status when ratio `< 0.8` (strict-mode failing).

### 4) Proxy audit impact after hardening

Command:

`julia --project=. scripts/realism_scorecard/audit_proxy_quality.jl --strict`

Key score changes:

- `anchor.labor.unemployment_u6_like`: `18 -> 11`
- `anchor.housing.price_to_income_proxy`: `14 -> 8`
- `anchor.firm.establishment_count_proxy`: `13 -> 7`

No hard-invariant regressions introduced by these data-pipeline changes.

### 5) Validation results (iteration 2)

Executed:

1. `julia --project=. scripts/scenarios/test_phase1_quick.jl` — **PASS** (execution; macro realism still poor)
2. `julia --project=. test/test_runtime_parameters.jl` — **PASS** (`47/47`)
3. `julia --project=. test/test_baseline_regression.jl` — **FAIL** (pre-existing U3 lower-bound miss)
4. `CHECK=1 julia --project=. scripts/generate_parameter_reference.jl` — **PASS**
5. `julia --project=. scripts/realism_scorecard/evaluate_anchor_gate.jl --strict` — **PASS (execution) / FAIL (gate verdict)**:
   - threshold metrics passing: `0/12`
   - hard-fail seeds: `0/5`
   - strict errors: `0`

Additional Phase-8 tests:

- `julia --project=. test/test_proxy_quality_audit.jl` — **PASS**
- `julia --project=. test/test_historical_series_fetch.jl` — **PASS**
- `julia --project=. test/test_scorecard_snapshot_contract.jl` — **PASS**

## Iteration 3 Closeout and Retention

Date: 2026-02-24
Phase: 8
Iteration: 3

### 1) Human-readable source catalog refresh

- Updated `docs/realism_scorecard/SOURCE_MAP.md` to match the active `data/source_map.yaml` contract.
- Reflected Phase 8 hardened mappings and provider mix:
  - U-6 reconstruction inputs (`LNS12032194`, `CLF16OV`)
  - Direct housing affordability ratio (`MSPUS / MEHOINUSA646N`)
  - Census BDS establishment stock/entry sources (`ESTAB`, `ESTABS_ENTRY`)
- Added explicit freshness defaults and strict-mode coverage/freshness expectations.

### 2) Validation rerun (closeout evidence)

Executed:

1. `julia --project=. scripts/scenarios/test_phase1_quick.jl` — **PASS** (execution complete)
2. `julia --project=. test/test_runtime_parameters.jl` — **PASS** (`47/47`)
3. `julia --project=. test/test_baseline_regression.jl` — **FAIL** (pre-existing U3 lower-bound miss)
   - `0.02 <= final.unemployment_rate_u3` violated (`0.0190613`)
   - `0.02 <= trailing_avg_unemp_u3` violated (`0.0153752`)
4. `CHECK=1 julia --project=. scripts/generate_parameter_reference.jl` — **PASS** (`up to date`)
5. `scripts/ci/check_generated_docs.sh` — **PASS** after one regeneration step
   - Initial run flagged stale registry generated docs.
   - Regenerated via `julia --project=. scripts/registry/generate_registry_docs.jl`.
   - Re-run passed (`parameter reference` + `registry docs` up to date).
6. `julia --project=. scripts/realism_scorecard/evaluate_anchor_gate.jl --strict` — **PASS (execution) / FAIL (gate verdict)**
   - `generated_at`: `2026-02-24T03:31:07.059`
   - Threshold metrics passing: `0/12`
   - Hard-fail seeds: `0/5`
   - Strict errors: `0`

Additional Phase-8 contract checks:

- `julia --project=. scripts/realism_scorecard/audit_proxy_quality.jl --strict` — **PASS** (`33` metrics audited)
- `julia --project=. test/test_proxy_quality_audit.jl` — **PASS** (`14/14`)
- `julia --project=. test/test_historical_series_fetch.jl` — **PASS** (`5/5` across suites)
- `julia --project=. test/test_scorecard_snapshot_contract.jl` — **PASS** (`17/17` across suites)

### 3) Phase 8 status and handoff

- Updated `docs/LONG_TERM_PLAN.md` to mark Phase 8 as **Complete** and recorded closeout learnings.
- Updated `docs/meta_loop/state/current-state.json`:
  - `current_phase: 9`
  - `phase_status: START_PHASE`
  - added `8` to `completed_phases`
  - refreshed `last_anchor_gate` timestamp/details.

### Iteration-3 conclusion

Phase 8 hardening is retained and operationally complete: proxy audit surface is executable, highest-risk mappings are hardened, source freshness/coverage enforcement is strict-mode gateable, and human-readable source documentation now matches the active contract. Hard-invariant conditions remain preserved (`0/5` hard-fail seeds), while macro-fit gaps remain explicit for Phase 9 calibration work.
