# BigSim Session Handoff — April 28, 2026

## What Happened

This session moved the project from a high-level discussion about realism auditing into a more concrete structure program for the model definition.

Two related chunks landed:

1. a planning/documentation pass that defined the target structure for the model before the realism audit begins, and
2. a registry-plumbing pass that fixed artifact-shape handling and added the first starter registries for relationships, regimes, and interventions.

The practical result is that the repo now has a clearer target ontology and a more trustworthy machine-readable surface for the next stage of work.

## Commits Landed

### 1. Registry normalization and realism-audit plan

- Commit: `4508db8`
- Message: `docs: plan registry normalization and realism audit structure`

What changed:

- Added `docs/architecture/model-structure-and-realism-audit-plan.md`
- Updated `docs/ARCHITECTURE.md`
- Updated `docs/README.md`

Main decisions captured in that plan:

- add `relationships`, `regimes`, and `interventions` as first-class registries now
- treat scenarios as run definitions rather than as containers for hidden regime/intervention logic
- normalize registry ingestion around explicit artifact shapes
- classify auditable records by both ontology and data shape
- build the realism audit around a generated manifest rather than ad hoc spot checks

### 2. Registry shape fixes and starter registries

- Commit: `16629de`
- Message: `registry: normalize artifact shapes and seed new registries`

What changed:

- Updated `scripts/registry/build-unified-index.js`
- Updated `dashboard/src/lib/registry-loader.ts`
- Updated `dashboard/src/components/registry/types.ts`
- Updated `registry/schema/unified-registry.schema.json`
- Added `registry/relationships/core.yaml`
- Added `registry/regimes/post_1982_buyback_permissive.yaml`
- Added `registry/interventions/homeowner_bailout_package.yaml`
- Regenerated `dashboard/public/data/unified-registry-index.json`

## Structural Problems Fixed

The main bug fixed in this session was incorrect handling of mixed registry artifact shapes.

Before this work:

- singleton entity and scenario artifacts could be skipped by the loader/indexer
- the ingestion logic relied too heavily on plural-key scraping
- scenario `events:` selections could be misread as event-registry rows

After this work:

- singleton-style artifacts are indexed correctly
- collection-style artifacts still work
- scenario event references are no longer counted as actual event records
- the registry surface is closer to the 12-registry target defined in the audit plan

## Current Registry State

After the plumbing fix, a fresh unified index build reported:

- `artifact_files`: `100`
- `entities`: `18`
- `relationships`: `4`
- `parameters`: `420`
- `rules`: `52`
- `phases`: `10`
- `flows`: `59`
- `evidence`: `22`
- `invariants`: `15`
- `events`: `32`
- `regimes`: `1`
- `interventions`: `1`
- `scenarios`: `12`

These counts are useful as a restart checkpoint for the next session.

## Validation Run

The following checks were run successfully as part of the registry-plumbing pass:

1. `node scripts/registry/build-unified-index.js`
2. `npm --prefix dashboard run build`

The dashboard build initially exposed one TypeScript predicate issue in `dashboard/src/lib/registry-loader.ts`; that was fixed before commit `16629de`.

## Important Documents

If the next session needs orientation first, start here:

- `docs/ARCHITECTURE.md`
- `docs/architecture/model-structure-and-realism-audit-plan.md`
- `registry/schema/unified-registry.schema.json`
- `scripts/registry/build-unified-index.js`
- `dashboard/src/lib/registry-loader.ts`

## What Is Still Not Done

The realism audit itself has not started yet.

The project now has a better structure for that audit, but we still need to make the auditable records declare more explicitly what kind of data they hold and how they should be checked.

The biggest remaining structural gap is on the control-record side:

- many control records still do not declare a first-class value-shape contract
- time behavior is not yet consistently machine-readable
- audit method is not yet explicit enough to drive a generated work queue

## Recommended Next Step

The next logical chunk is to extend control records with explicit audit-shape metadata and then generate the first audit manifest.

That means:

1. add fields such as `value_shape`, `time_behavior`, and `audit_method`
2. pilot them on a few high-impact parameter domains
3. generate a machine-readable manifest of auditable records
4. then begin domain-by-domain realism review using primary sources

Suggested pilot domains:

- labor and wages
- fiscal transfers
- housing
- banking and credit

## Notes For The Next Session

- The current git worktree was clean after commit `16629de`.
- The new structural direction is already documented in the canonical docs; the next session should build on that rather than reopening the ontology question from scratch.
- Regimes and interventions should be treated as first-class now, not as a later nice-to-have.
