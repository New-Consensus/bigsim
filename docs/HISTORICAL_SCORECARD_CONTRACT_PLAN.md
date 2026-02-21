# Historical Scorecard Contract Plan (Phase 1)

Status: Active  
Owner: Codex + user  
Created: 2026-02-21  
Parent plan: `docs/HISTORICAL_REALISM_LONG_TERM_PLAN.md` (Phase 1)

## Objective

Define a versioned, testable realism contract for:

1. **1986 anchor realism** (initial-state alignment).
2. **40-year path realism** (trajectory/stylized-fact alignment).
3. **Seed-batch pass policy** (robustness criteria over stochastic runs).

This document is the execution checklist for that contract.

## Deliverables (Phase 1 Exit Criteria)

- [x] `docs/realism_scorecard/HISTORICAL_SCORECARD_CONTRACT.md` exists and is versioned.
- [x] 1986 anchor metric table includes target value, band, units, source, and formula for each metric.
- [x] 40-year path metric table includes target band/spec, units, source, and formula for each metric.
- [x] Seed-batch pass policy is explicit (pass fractions, critical metric rules, fail conditions).
- [x] Every scorecard metric has a mapped simulator metric path or declared proxy formula.
- [ ] Contract reviewed against registry objects (linked parameter/rule/invariant IDs where relevant).

## Scope of Metrics

## A) 1986 Anchor Metrics (Required)

- [x] Unemployment rate (U3 proxy)
- [ ] Broad unemployment / underutilization proxy (U6-like)
- [x] Labor force participation
- [ ] CPI inflation (monthly/annualized mapping note)
- [x] Real GDP level proxy (or normalized index baseline)
- [ ] Nominal GDP (or nominal activity proxy)
- [x] Debt/GDP (government debt ratio)
- [ ] Median/mean wage level (unit-consistent mapping)
- [ ] Firm count / establishment density proxy
- [x] Housing ownership rate
- [ ] Housing price-to-income ratio proxy
- [ ] Credit/debt stock proxy (bank loans, private debt aggregate)

## B) 40-Year Path Metrics (Required)

- [ ] Unemployment long-run mean and percentile band
- [ ] Unemployment crisis peak distribution band
- [ ] Inflation mean/volatility band
- [ ] Real GDP growth mean and recession drawdown band
- [ ] Debt/GDP path band (level + slope constraints)
- [ ] Wage growth trend band (real and/or nominal)
- [ ] Labor force participation trend band
- [ ] Firm churn path (entry/exit and active firm count band)
- [ ] Housing affordability/path bands (price-to-income, ownership, mortgage stress proxies)
- [ ] Credit cycle bands (loan growth, bad debt stress episodes)

## C) Seed-Batch Policy Metrics

- [x] Batch pass fraction rule (for example: >= X% of seeds pass core bands)
- [x] Critical-metric hard-fail rule (for example: debt explosion or impossible labor states)
- [x] Tolerance for non-critical misses (for example: <= Y outlier seeds)
- [x] Fixed seed sets by tier (smoke / calibration / promotion tiers)

## Work Phases

## Phase 1A: Contract Governance + Conventions

- [x] Create scorecard directory scaffold:
  - `docs/realism_scorecard/`
- [x] Define naming conventions for scorecard metric IDs:
  - `anchor.<domain>.<metric>`
  - `path.<domain>.<metric>`
- [x] Define units standard and normalization rules.
- [x] Define allowed band types:
  - level band,
  - trend/slope band,
  - volatility band,
  - event-frequency band.
- [x] Define confidence labels for each target:
  - high / medium / low.
- [x] Define "proxy accepted" policy when exact historical series is unavailable.

Acceptance:
- [x] Governance conventions documented in contract header.

## Phase 1B: Historical Data Source Mapping

- [x] Create source map table with IDs and links for:
  - BLS labor series,
  - BEA GDP series,
  - FRED macro/credit/debt/housing series,
  - Census or equivalent for ownership/demography proxies.
- [x] For each scorecard metric, record:
  - source series ID,
  - transformation formula,
  - reference period (1986 anchor and/or 1986-2026 path).
- [x] Record update cadence assumptions for each source.
- [x] Mark weak/estimated mappings with explicit assumption notes.

Acceptance:
- [x] 100% of scorecard metrics have source mapping or explicit assumption marker.

## Phase 1C: 1986 Anchor Contract Table

- [x] Build anchor table with columns:
  - metric ID,
  - historical target,
  - acceptable band,
  - simulator metric mapping,
  - units,
  - source ID,
  - confidence,
  - rationale.
- [x] Define default anchor evaluation seed(s) and run settings.
- [x] Define anchor fail severity:
  - P0 (critical),
  - P1 (important),
  - P2 (advisory).

Acceptance:
- [ ] Anchor table complete for all required anchor metrics.

## Phase 1D: 40-Year Path Contract Table

- [x] Build path table with columns:
  - metric ID,
  - statistic type (mean/volatility/peak/frequency/trend),
  - historical target/range,
  - acceptable band,
  - simulator metric mapping,
  - units,
  - source ID,
  - confidence,
  - rationale.
- [x] Define crisis/event interpretation rules:
  - crash severity bands,
  - crash frequency windowing,
  - non-timing-specific matching policy.
- [x] Define warmup and measurement window policy.

Acceptance:
- [ ] Path table complete for all required path metrics.

## Phase 1E: Seed-Batch Pass Policy (Contract Logic)

- [x] Define seed tiers and intended use:
  - smoke,
  - calibration,
  - promotion.
- [x] Define pass criteria per tier:
  - pass fraction thresholds,
  - critical metric hard-fail rules,
  - max allowable outliers.
- [x] Define escalation policy:
  - when to tune parameters,
  - when to flag structure gap candidate.
- [x] Define contract verdict outputs:
  - PASS,
  - PASS_WITH_WARNINGS,
  - FAIL.

Acceptance:
- [x] Seed-batch rules are precise enough to automate without interpretation.

## Phase 1F: Registry Linkage and Review

- [ ] Link scorecard metrics to relevant registry objects where possible:
  - `param.*`,
  - `rule.*`,
  - `inv.*`,
  - `ev.*`.
- [ ] Identify unmapped high-impact metrics and create backlog entries.
- [ ] Peer review pass for target plausibility and band width sanity.

Acceptance:
- [ ] No high-impact scorecard metric remains unlinked or unreviewed.

## Output Artifacts (Required)

- [x] `docs/realism_scorecard/HISTORICAL_SCORECARD_CONTRACT.md`
- [x] `docs/realism_scorecard/SOURCE_MAP.md`
- [x] `docs/realism_scorecard/SEED_BATCH_POLICY.md`
- [x] `docs/realism_scorecard/CHANGELOG.md`

Optional but recommended:

- [ ] `docs/realism_scorecard/METRIC_DICTIONARY.md`
- [ ] `docs/realism_scorecard/OPEN_QUESTIONS.md`

## Guardrails for This Phase

- [x] Do not tune model parameters in this phase unless needed to validate metric measurability.
- [x] Do not broaden bands to hide known model misses.
- [x] Do not require exact crash dates; require crash-shape/statistics realism.
- [x] Keep all assumptions explicit and reviewable.

## Risks and Mitigations

1. Risk: metric mismatch between historical series and simulator definitions.
   - [x] Mitigation: require explicit transformation formulas and proxy notes.

2. Risk: over-strict bands that reject plausible stochastic paths.
   - [x] Mitigation: use seed-batch pass fractions and confidence labels.

3. Risk: over-loose bands that permit unrealistic dynamics.
   - [x] Mitigation: designate critical P0/P1 metrics with tighter thresholds.

4. Risk: hidden calibration goals.
   - [x] Mitigation: maintain scorecard changelog with reason for every threshold change.

## Execution Order (Session-Friendly)

1. [x] Phase 1A governance conventions
2. [x] Phase 1B source mapping
3. [x] Phase 1C anchor table
4. [x] Phase 1D path table
5. [x] Phase 1E seed-batch rules
6. [ ] Phase 1F registry linkage + review

## Definition of Done (Phase 1)

Phase 1 is done when:

- [ ] The full contract is documented and versioned.
- [ ] Every required metric has source + mapping + band + confidence.
- [x] Seed-batch pass logic is explicit and automatable.
- [ ] Review signoff completed with unresolved questions logged.

## Session Log

### 2026-02-21
- Created Phase 1 execution plan and checklist.
- Next task: Phase 1A governance conventions.

### 2026-02-21 (Session 2)
- Scope: Phase 1C/1D first-pass execution using existing scorecard scaffold/scripts.
- Tasks completed:
  - Ran `fetch_historical_series.jl` and `build_scorecard_snapshot.jl`.
  - Fixed derived-ratio scaling in snapshot builder for mixed-unit metrics.
  - Filled target/bands for all current anchor/path metrics.
  - Added explicit source/transform/proxy documentation and seed-batch policy docs.
  - Updated seed batch YAML with hard-fail conditions.
- Artifacts produced:
  - `docs/realism_scorecard/HISTORICAL_SCORECARD_CONTRACT.md`
  - `docs/realism_scorecard/SOURCE_MAP.md`
  - `docs/realism_scorecard/SEED_BATCH_POLICY.md`
  - `docs/realism_scorecard/CHANGELOG.md`
- Open questions:
  - Remaining required anchor/path metrics are not yet in the machine-readable YAML contract.
  - Registry object linkage (`param.*`, `rule.*`, `inv.*`, `ev.*`) is still pending.
- Next task: Add remaining required metrics (starting with anchor U6-like underutilization proxy and CPI inflation anchor mapping note).

### Session Log Template
- Date:
- Scope:
- Tasks completed:
- Artifacts produced:
- Open questions:
- Next task:
