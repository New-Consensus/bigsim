#!/usr/bin/env bash
set -euo pipefail

# Registry Phase 1 Build Loop
# Runs Claude Code for each ticket batch, validates, commits.
# Usage: ./scripts/registry/build-phase1.sh

cd "$(git rev-parse --show-toplevel)"

GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
NC='\033[0m'

log() { echo -e "${GREEN}[registry]${NC} $1"; }
warn() { echo -e "${YELLOW}[registry]${NC} $1"; }
fail() { echo -e "${RED}[registry]${NC} $1"; exit 1; }

validate() {
  log "Running quality gates..."
  
  log "  → registry:build-index"
  node scripts/registry/build-unified-index.js || fail "Index build failed"
  
  log "  → tsc --noEmit"
  cd dashboard && npx tsc --noEmit || { cd ..; fail "TypeScript check failed"; }
  cd ..
  
  log "  ✅ All gates passed"
}

commit_if_changed() {
  local msg="$1"
  if [ -n "$(git status --porcelain)" ]; then
    git add -A dashboard/src/components/registry/ dashboard/src/app/registry/ dashboard/public/data/
    git commit -m "$msg"
    log "Committed: $(git log --oneline -1)"
  else
    warn "No changes to commit"
  fi
}

# ─────────────────────────────────────────────
# BATCH 1: REG-006, REG-007, REG-008
# Evidence, Event, Invariant+Scenario browse views
# ─────────────────────────────────────────────
run_batch_1() {
  log "═══ BATCH 1: REG-006, REG-007, REG-008 ═══"
  
  claude --dangerously-skip-permissions 'You are implementing 3 registry browse components for the BigSim dashboard.

CONTEXT:
- Read docs/architecture/registry-master-plan.md for full plan
- Look at the EXISTING components in dashboard/src/components/registry/ — follow the exact same patterns
- Data comes from dashboard/public/data/unified-registry-index.json (loaded via fetch)
- The main page at dashboard/src/app/registry/page.tsx already has a type selector with tabs
- Types are defined in dashboard/src/components/registry/types.ts
- Use Tailwind dark theme classes matching existing components
- Use StatusBadge from ./StatusBadge
- Use lucide-react icons

IMPLEMENT THESE 3 COMPONENTS:

## REG-006: EvidenceBrowse.tsx
- List all evidence records with: title, source_type, confidence, status, citation (truncated), era range
- Filters: source_type (paper/dataset/government_report/etc), confidence (low/medium/high), status
- Click → detail: full citation, mapped params, mapped rules, mapped flows (all clickable IDs)
- Follow the exact same pattern as ParameterBrowse.tsx (search + filters + detail panel)

## REG-007: EventBrowse.tsx
- List events in timeline order (by enacted_date)
- Each card: name, category badge, enacted/effective dates, status, effect count
- Click → detail: full description, effects table (parameter_id, field, before→after, status)
- Filter by category, status

## REG-008: InvariantBrowse.tsx and ScenarioBrowse.tsx
- InvariantBrowse: severity-sorted list, show expression_description, scope, linked rules/flows
- ScenarioBrowse: card grid with name, timeline dates, included event count, enabled rule count, status
- Click → detail for both

ALSO: Update dashboard/src/app/registry/page.tsx to import and render these 4 new components in the type selector. The page currently has tabs but some types show placeholder text — replace those with the real components.

AFTER CHANGES: Do NOT run any build commands. Just write the files.

When completely finished, output: DONE_BATCH_1'

  validate
  commit_if_changed "feat(registry): REG-006–008 evidence, event, invariant, scenario browse views

- REG-006: EvidenceBrowse with source_type/confidence/status filters
- REG-007: EventBrowse timeline with effects detail panel
- REG-008: InvariantBrowse (severity-sorted) + ScenarioBrowse (card grid)
- Updated page.tsx to render all new browse components"
}

# ─────────────────────────────────────────────
# BATCH 2: REG-009, REG-010
# Universal detail panel + deep linking
# ─────────────────────────────────────────────
run_batch_2() {
  log "═══ BATCH 2: REG-009, REG-010 ═══"
  
  claude --dangerously-skip-permissions 'You are implementing cross-link navigation and deep linking for the BigSim registry dashboard.

CONTEXT:
- Read docs/architecture/registry-master-plan.md for the full plan
- Look at ALL existing components in dashboard/src/components/registry/
- The registry page uses ?type=parameter|rule|flow|entity|phase|event|evidence|invariant|scenario for browse views
- Each browse component already has a detail panel that opens when you click a record

IMPLEMENT:

## REG-009: Cross-link navigation between detail panels
Currently, detail panels show linked IDs as plain text. Make them clickable:
- In ParameterBrowse detail: consumed_by_rules, linked_flows, evidence_ids → clicking navigates to that record
- In RuleBrowse detail: reads_params, emits_flows, evidence_ids → clickable
- In FlowBrowse detail: linked_param_ids, linked_rule_ids → clickable  
- In EntityBrowse detail: linked_rules, linked_flows → clickable
- In EvidenceBrowse detail: mapped_param_ids, mapped_rule_ids, mapped_flow_ids → clickable
- In EventBrowse detail: effects[].parameter_id → clickable
- In InvariantBrowse detail: linked_rule_ids, linked_flow_ids → clickable
- In ScenarioBrowse detail: included_events, enabled_rules, tracked_invariants → clickable

Implementation approach:
- Create a shared CrossLink component that renders an ID as a clickable chip/badge
- On click, it updates the URL to ?type=<inferred_type>&id=<target_id>
- The page.tsx reads ?id= from URL and passes it to the appropriate browse component as initialSelectedId
- Each browse component accepts an optional initialSelectedId prop and auto-opens that record detail

## REG-010: Deep linking
- URL format: /registry?type=parameter&id=param.wage.base_wage
- Reading: page.tsx reads both ?type and ?id from searchParams
- Writing: selecting a type updates ?type; opening a detail updates ?id; closing detail removes ?id
- Browser back/forward should work naturally
- Sharing a URL should land on the exact record

AFTER CHANGES: Do NOT run any build commands. Just write the files.

When completely finished, output: DONE_BATCH_2'

  validate
  commit_if_changed "feat(registry): REG-009–010 cross-link navigation and deep linking

- REG-009: CrossLink component for clickable ID references across all browse views
- REG-010: URL-driven deep linking (?type=parameter&id=param.wage.base_wage)
- All detail panels now support initialSelectedId prop
- Browser back/forward works with registry navigation"
}

# ─────────────────────────────────────────────
# BATCH 3: REG-011
# Global search
# ─────────────────────────────────────────────
run_batch_3() {
  log "═══ BATCH 3: REG-011 ═══"
  
  claude --dangerously-skip-permissions 'You are implementing global search for the BigSim registry dashboard.

CONTEXT:
- Read docs/architecture/registry-master-plan.md for the full plan
- Look at dashboard/src/app/registry/page.tsx and all components in dashboard/src/components/registry/
- The unified index at dashboard/public/data/unified-registry-index.json has all 9 record types
- The page already has type tabs and browse views for all types

IMPLEMENT:

## REG-011: Global search across all record types

1. Create dashboard/src/components/registry/GlobalSearch.tsx:
   - Search input at the top of the registry page (above the type tabs)
   - Searches across ALL record types simultaneously
   - Searchable fields per type:
     - parameters: id, name, audit.note
     - rules: id, name, intent
     - flows: id, formula_summary
     - entities: id, name, description
     - evidence: id, title, citation
     - events: id, name, description
     - invariants: id, expression_description
     - scenarios: id, name, description
     - phases: id, legacy_step
   - Results grouped by type with type icon and count badge
   - Each result shows: type icon + name/title + snippet of matching text + status badge
   - Clicking a result navigates to ?type=<type>&id=<id> (uses deep linking from REG-010)
   - Implement with simple case-insensitive substring matching (index is small, no need for Fuse.js)
   - Show results in a dropdown panel below the search input
   - Clear search returns to normal browse view
   - Keyboard: Escape clears, Enter selects first result, arrow keys navigate

2. Update page.tsx to include GlobalSearch above the type tabs

AFTER CHANGES: Do NOT run any build commands. Just write the files.

When completely finished, output: DONE_BATCH_3'

  validate
  commit_if_changed "feat(registry): REG-011 global search across all record types

- GlobalSearch component with real-time search across all 9 registry types
- Results grouped by type with icons, snippets, and status badges
- Keyboard navigation (arrows, enter, escape)
- Integrates with deep linking (?type=X&id=Y)"
}

# ─────────────────────────────────────────────
# MAIN
# ─────────────────────────────────────────────

log "Starting Registry Phase 1 build loop"
log "Current commit: $(git log --oneline -1)"
echo ""

# Check for clean working tree
if [ -n "$(git status --porcelain)" ]; then
  warn "Working tree not clean. Stashing changes..."
  git stash
fi

run_batch_1
echo ""
run_batch_2
echo ""
run_batch_3

echo ""
log "═══════════════════════════════════════════"
log "Phase 1 complete! Summary:"
git log --oneline -4
echo ""
log "Files created:"
find dashboard/src/components/registry -type f | sort
echo ""
log "Run 'cd dashboard && npm run dev' to preview"
log "═══════════════════════════════════════════"
