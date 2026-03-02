# Unified Registry Migration Plan

Status: active (taxation + labor vertical slices complete)
Last updated: 2026-03-02

## Scope

Migrate from mixed sources to the unified 9-registry layout under `registry/` while preserving existing IDs and audited metadata where available.

## Canonical Targets

- `registry/entities/*.yaml`
- `registry/parameters/*.yaml`
- `registry/rules/*.yaml`
- `registry/phases.yaml`
- `registry/flows/*.yaml`
- `registry/evidence/*.yaml`
- `registry/invariants/*.yaml`
- `registry/events/*.yaml`
- `registry/scenarios/*.yaml`

## Source-of-Truth Inputs To Port

- Current parameter metadata (audited): `config/param_metadata/*.yaml`
- Legacy six-registry snapshot (archived):
  - `.archive/julia-v1/registry/data/rules.yaml`
  - `.archive/julia-v1/registry/data/flows.yaml`
  - `.archive/julia-v1/registry/data/evidence.yaml`
  - `.archive/julia-v1/registry/data/invariants.yaml`
  - `.archive/julia-v1/registry/data/entities.yaml`
  - `.archive/julia-v1/registry/data/parameters.yaml`
- Phase ordering and function catalog:
  - `docs/LOGIC_CATALOG.md`
  - `.archive/julia-v1/econsim/step_phases.jl`
  - `.archive/julia-v1/econsim/step.jl`

## Porting Checklist

### 1. ID and shape governance

- [ ] Freeze ID aliases for any renamed legacy IDs (`param.*`, `rule.*`, `flow.*`, `ev.*`, `inv.*`, `event.*`, `scenario.*`, `entity.*`).
- [ ] Add automated check that each ID appears at most once across all `registry/**/*.yaml`.
- [ ] Add schema validation command that applies `registry/schema/unified-registry.schema.json` to all artifacts.

### 2. Parameter migration

- [x] Taxation slice copied/adapted into:
  - `registry/parameters/transfer_params.yaml`
  - `registry/parameters/economy_params.yaml`
- [x] Labor slice parameter groups ported:
  - `registry/parameters/labor_force_params.yaml`
  - `registry/parameters/job_search_params.yaml`
  - `registry/parameters/wage_params.yaml` (core labor subset)
- [ ] Port remaining metadata structs from `config/param_metadata/*.yaml` into one file per runtime group.
- [ ] For each migrated parameter: copy audit fields if audited, otherwise mark `status: assumption` or `status: unaudited` explicitly.
- [ ] Preserve original source pointer in `source_ref`.

### 3. Rule migration

- [x] Taxation rules added in `registry/rules/taxation.yaml`.
- [x] Labor-market rules added in `registry/rules/labor_market.yaml`.
- [ ] Port fiscal/labor backbone rules from `.archive/julia-v1/registry/data/rules.yaml` to thematic files.
- [ ] For each rule, include `reads_params`, `emits_flows`, and `phase_id`.
- [ ] Add unresolved-function backlog for rules still pointing to archived paths.

### 4. Flow migration

- [x] Tax flows added in `registry/flows/taxes.yaml`.
- [x] Labor flows added in `registry/flows/labor.yaml`.
- [ ] Port remaining flows from `.archive/julia-v1/registry/data/flows.yaml` into thematic files (`wages`, `transfers`, `housing`, `finance`, etc.).
- [ ] Ensure every flow has both endpoint entity IDs and at least one linked rule ID.

### 5. Evidence migration

- [x] Taxation evidence added in `registry/evidence/fiscal.yaml`.
- [x] Labor evidence added in `registry/evidence/labor.yaml`.
- [ ] Port remaining evidence from `.archive/julia-v1/registry/data/evidence.yaml` by domain.
- [ ] Require each evidence row to map to at least one parameter or rule.
- [ ] Mark low-confidence rows explicitly as assumption-backed.

### 6. Invariant migration

- [x] Taxation invariants added in `registry/invariants/fiscal.yaml`.
- [x] Labor invariants added in `registry/invariants/labor.yaml`.
- [ ] Port archived invariants from `.archive/julia-v1/registry/data/invariants.yaml`.
- [ ] Link every invariant to at least one rule or flow.

### 7. Events and scenarios migration

- [x] Tax policy events added in `registry/events/policy_tax_changes.yaml` (TRA 1986, TCJA 2017).
- [x] Baseline taxation scenario added in `registry/scenarios/baseline_1986_2026.yaml`.
- [x] Labor shock events added in `registry/events/labor_shocks.yaml` (union trend, COVID labor shock).
- [x] Baseline labor scenario added in `registry/scenarios/labor_baseline_1986_2026.yaml`.
- [ ] Port regime events from `config/regimes/*.yaml` into unified event/scenario form with immutable IDs.

### 8. Phase pipeline migration

- [x] Full monthly pipeline with explicit taxation phase added in `registry/phases.yaml`.
- [x] Wage/labor phase now includes explicit labor rule IDs from `registry/rules/labor_market.yaml`.
- [ ] Map each phase to executable runtime function references in current (non-archived) paths.
- [ ] Add rule coverage check: every rule must appear in at least one phase.

### 9. Index and dashboard wiring

- [x] Index builder script added: `scripts/registry/build-unified-index.js`.
- [x] Dashboard view wired: `dashboard/src/app/registry/page.tsx`.
- [x] Multi-parameter trace view now includes taxation + labor defaults with lightweight type chips.
- [ ] Integrate index build into dashboard prebuild or CI freshness checks.

## Quality Gates (next)

- [ ] `node scripts/registry/build-unified-index.js` produces no missing-link warnings.
- [ ] Schema validation passes for all unified artifacts.
- [ ] Dashboard registry page renders at least one end-to-end trace for each major domain (fiscal first, then labor/credit/housing).
