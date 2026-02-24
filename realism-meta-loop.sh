#!/usr/bin/env bash
# realism-meta-loop.sh — Realism-First double-loop orchestrator for BeforeIT-Sim
#
# Outer loop (Claude Opus): Economist realism auditor
# Inner loop (Codex): Engineer implementing realism work orders
#
# Usage:
#   ./realism-meta-loop.sh
#   ./realism-meta-loop.sh --resume
#   ./realism-meta-loop.sh --skip-audit-sprint

set -euo pipefail

# ─────────────────────────────────────────────────────
# Configuration
# ─────────────────────────────────────────────────────
REPO="/Users/evan/repos/beforeit-sim"
STATE_DIR="$REPO/docs/meta_loop/state"
PLANS_DIR="$REPO/docs/meta_loop/plans"
LOGS_DIR="$REPO/docs/meta_loop/logs"
AUDITS_DIR="$REPO/docs/meta_loop/audits"
SIGNALS_DIR="$REPO/docs/meta_loop"
PROMPTS_DIR="$REPO/docs/meta_loop/prompts"
REALISM_SCORE_FILE="$STATE_DIR/realism-scores.json"

OUTER_PROMPT_FILE="$PROMPTS_DIR/outer-loop-realism-prompt.md"
OUTER_AUDIT_PROMPT_FILE="$PROMPTS_DIR/outer-loop-audit-sprint-prompt.md"
INNER_PROMPT_FILE="$PROMPTS_DIR/inner-loop-realism-prompt.md"

MAX_OUTER=80
MAX_INNER=8

# Rate limit backoff
BACKOFF_BASE=120
BACKOFF_MAX=480
MAX_RETRIES=3

# Canonical sector progression
SECTORS=("Firms" "Labor" "Credit" "Pricing" "Fiscal" "Housing" "Households" "Fed")

# Environment
export PATH="/Users/evan/.local/bin:/opt/homebrew/bin:$PATH"
export LANG="en_US.UTF-8"
export LC_ALL="en_US.UTF-8"

# ─────────────────────────────────────────────────────
# Logging + helpers
# ─────────────────────────────────────────────────────
ts() { date '+%Y-%m-%d %H:%M:%S'; }
log() { echo "[$(ts)] $*" | tee -a "$LOGS_DIR/meta-loop.log"; }

score_emoji() {
    case "$(echo "${1:-}" | tr '[:lower:]' '[:upper:]')" in
        GREEN) echo "🟢" ;;
        YELLOW) echo "🟡" ;;
        RED) echo "🔴" ;;
        *) echo "⚪" ;;
    esac
}

normalize_score() {
    local raw="${1:-UNKNOWN}"
    local v
    v=$(echo "$raw" | tr '[:lower:]' '[:upper:]')

    case "$v" in
        *GREEN*|*"🟢"*) echo "GREEN" ;;
        *YELLOW*|*"🟡"*) echo "YELLOW" ;;
        *RED*|*"🔴"*) echo "RED" ;;
        *) echo "UNKNOWN" ;;
    esac
}

is_pass_token() {
    local v
    v=$(echo "${1:-}" | tr '[:lower:]' '[:upper:]')
    [[ "$v" == PASS* ]]
}

slugify() {
    echo "${1:-}" | tr '[:upper:]' '[:lower:]' | tr ' /' '--' | tr -cd 'a-z0-9._-'
}

extract_footer_value() {
    local key="$1"
    local text="$2"
    echo "$text" | grep "^${key}:" | tail -1 | sed "s/^${key}: *//"
}

extract_footer_block() {
    local key="$1"
    local text="$2"
    echo "$text" | sed -n "/^${key}: |/,/^[A-Z0-9_]*:/{ /^${key}: |/d; /^[A-Z0-9_]*:/d; p; }"
}

sector_index() {
    local target="$1"
    local i=0
    local s
    for s in "${SECTORS[@]}"; do
        i=$((i + 1))
        if [[ "$s" == "$target" ]]; then
            echo "$i"
            return
        fi
    done
    echo "0"
}

next_unfinished_sector() {
    local s
    for s in "${SECTORS[@]}"; do
        if ! jq -e --arg s "$s" '((.completed_sectors // []) | index($s)) != null' "$STATE_DIR/current-state.json" >/dev/null 2>&1; then
            echo "$s"
            return
        fi
    done
    echo ""
}

sector_audit_acknowledged() {
    local sector="$1"
    jq -e --arg s "$sector" '((.sector_audit_acks // []) | index($s)) != null' "$STATE_DIR/current-state.json" >/dev/null 2>&1
}

# ─────────────────────────────────────────────────────
# Setup
# ─────────────────────────────────────────────────────
setup_dirs() {
    mkdir -p "$STATE_DIR" "$PLANS_DIR" "$LOGS_DIR" "$PROMPTS_DIR" "$AUDITS_DIR"
    log "Directories initialized"
}

ensure_prompt_files() {
    if [[ ! -f "$OUTER_AUDIT_PROMPT_FILE" ]]; then
        cat > "$OUTER_AUDIT_PROMPT_FILE" << 'PROMPT_AUDIT'
# Outer Loop Prompt — Realism Audit Sprint (Claude Opus)

You are **The Economist** for BeforeIT-Sim. Your mission is realism-first auditing, not calibration optimization.

## Mode: Phase 1 Audit Sprint (Breadth-First)

This run is an initial breadth-first scan across all sectors:

1. Firms
2. Labor
3. Credit
4. Pricing
5. Fiscal
6. Housing
7. Households
8. Fed

## What you must do

- Review registry snapshots (parameters, rules, flows, evidence, invariants, entities)
- Identify realism gaps: unrealistic assumptions, missing mechanisms, wrong causal channels
- Assign each sector a realism score:
  - RED = major structural realism problems
  - YELLOW = partial realism, important gaps
  - GREEN = plausible structural mechanics
- Produce a priority ranking for implementation order (highest leverage first)
- Provide **diagnostic** comments on anchor-gate trajectory only (no pass/fail gating)

## Constraints

- **No code implementation directives yet.** This is audit sprint only.
- Do not recommend rollback/revert behavior tied to anchor gates.
- Use economic structure and evidence quality as primary criteria.

## Output format

End with exactly this footer:

---
OUTER_STATUS: [AUDIT_COMPLETE|REQUEST_HUMAN]
PHASE: 1
PHASE_NAME: Audit Sprint
DIRECTIVE: |
  [Short next-step directive for after Zack ACKs the sprint report.]
SCORE_FIRMS: [RED|YELLOW|GREEN]
SCORE_LABOR: [RED|YELLOW|GREEN]
SCORE_CREDIT: [RED|YELLOW|GREEN]
SCORE_PRICING: [RED|YELLOW|GREEN]
SCORE_FISCAL: [RED|YELLOW|GREEN]
SCORE_HOUSING: [RED|YELLOW|GREEN]
SCORE_HOUSEHOLDS: [RED|YELLOW|GREEN]
SCORE_FED: [RED|YELLOW|GREEN]
PRIORITY_RANKING: [comma-separated sectors in priority order]
ANCHOR_GATE_DIAGNOSTICS: [diagnostic summary only]
CONCERNS: [major risks or "None"]
PROMPT_AUDIT
    fi

    if [[ ! -f "$OUTER_PROMPT_FILE" ]]; then
        cat > "$OUTER_PROMPT_FILE" << 'PROMPT_OUTER'
# Outer Loop Prompt — Realism-First Economist (Claude Opus)

You are **The Economist** in a realism-first double loop for BeforeIT-Sim.

## Your role

For the assigned sector, produce a realism audit and a precise implementation work order for the engineer.

## Required approach

1. Audit registry-backed mechanics for this sector (parameters, rules, flows, evidence, invariants, entities).
2. Identify what is unrealistic, missing, or wrong.
3. Explain why it matters for emergent macro behavior.
4. Produce a prioritized **Realism Work Order** for Codex.
5. Score the sector realism before implementation (RED/YELLOW/GREEN).

## Constraints

- Anchor gates are **diagnostic only**.
- Never recommend rollback/revert based on anchor-gate results.
- Focus on structural realism, not target-fitting outcomes.
- Keep work order implementation-oriented but mechanism-level, not line-by-line coding.

## Output format

End with exactly this footer:

---
OUTER_STATUS: [REALISM_WORK_ORDER|REQUEST_HUMAN|COMPLETE]
PHASE: [sector index 1-8]
PHASE_NAME: [sector name]
DIRECTIVE: |
  [Realism Work Order for Codex. Include goals, constraints, acceptance criteria.]
REALISM_SCORE_BEFORE: [RED|YELLOW|GREEN]
TARGET_SCORE_AFTER_IMPLEMENTATION: [RED|YELLOW|GREEN]
ANCHOR_GATE_DIAGNOSTICS: [diagnostic summary only]
CONCERNS: [major risks or "None"]
PROMPT_OUTER
    fi

    if [[ ! -f "$INNER_PROMPT_FILE" ]]; then
        cat > "$INNER_PROMPT_FILE" << 'PROMPT_INNER'
# Inner Loop Prompt — Realism Engineer (Codex)

You are **The Engineer** for BeforeIT-Sim.

You receive a Realism Work Order and implement structural changes.

## Success criteria

- Hard invariants pass
- Simulation runs without crashes/NaN blowups
- New mechanics activate in runtime (not dead code)
- Code is clean, coherent, and reviewable

## Important constraints

- Anchor gates are **diagnostics only**.
- Never revert solely because anchor gates are weak.
- If hard invariants fail, fix before claiming sector improvement.
- Stay within assigned sector scope unless touching adjacent code is necessary.

## Required execution

1. Read and understand relevant code before edits
2. Implement work-order mechanics
3. Run hard invariants and relevant tests
4. Run sim diagnostics and note activation evidence
5. Run anchor gates for diagnostic tracking only
6. Report exactly what changed and what remains

## Output format

End with exactly this footer:

---
INNER_STATUS: [IN_PROGRESS|SECTOR_PARTIAL|BLOCKED|NEEDS_GUIDANCE|SECTOR_IMPROVED]
SECTOR: [sector name]
FILES_CHANGED: [comma-separated files]
HARD_INVARIANTS: [PASS|FAIL - details]
SIM_RUN: [PASS|FAIL - details]
MECHANICS_ACTIVATED: [PASS|FAIL - details]
CODE_CLEAN: [PASS|FAIL - details]
ANCHOR_GATE_DIAGNOSTICS: [before -> after summary, diagnostics only]
REALISM_SCORE_AFTER: [RED|YELLOW|GREEN]
SUMMARY: |
  [2-6 sentences on what changed and why]
REMAINING: |
  [what remains, or "None — sector improved"]
PROMPT_INNER
    fi
}

init_state() {
    local state_file="$STATE_DIR/current-state.json"
    if [[ ! -f "$state_file" ]]; then
        cat > "$state_file" << 'STATE_JSON'
{
  "current_phase": 0,
  "phase_status": "not_started",
  "outer_iteration": 0,
  "inner_iteration": 0,
  "last_anchor_gate": {
    "timestamp": null,
    "passed": 0,
    "failed": 12,
    "hard_invariant_violations": 0,
    "details_file": null
  },
  "long_term_plan_version": 0,
  "human_ack_required": false,
  "last_human_ack": null,
  "completed_phases": [],
  "mode": "audit_sprint",
  "audit_sprint_complete": false,
  "current_sector": null,
  "completed_sectors": [],
  "sector_audit_acks": [],
  "realism_scores_file": "docs/meta_loop/state/realism-scores.json",
  "latest_audit_file": null
}
STATE_JSON
        log "State file initialized"
    fi

    # Backfill new fields if state pre-exists
    local tmp_file="$state_file.tmp"
    jq '
      .completed_phases = (.completed_phases // []) |
      .mode = (.mode // "audit_sprint") |
      .audit_sprint_complete = (.audit_sprint_complete // false) |
      .current_sector = (.current_sector // null) |
      .completed_sectors = (.completed_sectors // []) |
      .sector_audit_acks = (.sector_audit_acks // []) |
      .realism_scores_file = (.realism_scores_file // "docs/meta_loop/state/realism-scores.json") |
      .latest_audit_file = (.latest_audit_file // null)
    ' "$state_file" > "$tmp_file" && mv "$tmp_file" "$state_file"
}

init_realism_scores() {
    if [[ ! -f "$REALISM_SCORE_FILE" ]]; then
        cat > "$REALISM_SCORE_FILE" << STATE_SCORES
{
  "updated_at": "$(date -u '+%Y-%m-%dT%H:%M:%SZ')",
  "sectors": {
    "Firms": {"score": "RED", "emoji": "🔴", "notes": "Initial default before audit", "last_updated": null, "last_audit_file": null},
    "Labor": {"score": "RED", "emoji": "🔴", "notes": "Initial default before audit", "last_updated": null, "last_audit_file": null},
    "Credit": {"score": "RED", "emoji": "🔴", "notes": "Initial default before audit", "last_updated": null, "last_audit_file": null},
    "Pricing": {"score": "RED", "emoji": "🔴", "notes": "Initial default before audit", "last_updated": null, "last_audit_file": null},
    "Fiscal": {"score": "RED", "emoji": "🔴", "notes": "Initial default before audit", "last_updated": null, "last_audit_file": null},
    "Housing": {"score": "RED", "emoji": "🔴", "notes": "Initial default before audit", "last_updated": null, "last_audit_file": null},
    "Households": {"score": "RED", "emoji": "🔴", "notes": "Initial default before audit", "last_updated": null, "last_audit_file": null},
    "Fed": {"score": "RED", "emoji": "🔴", "notes": "Initial default before audit", "last_updated": null, "last_audit_file": null}
  }
}
STATE_SCORES
        log "Realism score file initialized"
    fi
}

update_state() {
    local expr="$1"
    local state_file="$STATE_DIR/current-state.json"
    local tmp_file="$state_file.tmp"
    jq "$expr" "$state_file" > "$tmp_file" && mv "$tmp_file" "$state_file"
}

read_state() {
    local field="$1"
    jq -r "$field" "$STATE_DIR/current-state.json"
}

set_realism_score() {
    local sector="$1"
    local raw_score="$2"
    local notes="$3"
    local audit_file="${4:-null}"

    local score
    score=$(normalize_score "$raw_score")
    local emoji
    emoji=$(score_emoji "$score")

    local tmp_file="$REALISM_SCORE_FILE.tmp"
    jq \
      --arg s "$sector" \
      --arg score "$score" \
      --arg emoji "$emoji" \
      --arg notes "$notes" \
      --arg updated "$(date -u '+%Y-%m-%dT%H:%M:%SZ')" \
      --arg audit_file "$audit_file" \
      '.updated_at = $updated
       | .sectors[$s].score = $score
       | .sectors[$s].emoji = $emoji
       | .sectors[$s].notes = $notes
       | .sectors[$s].last_updated = $updated
       | .sectors[$s].last_audit_file = (if $audit_file == "null" then .sectors[$s].last_audit_file else $audit_file end)
      ' "$REALISM_SCORE_FILE" > "$tmp_file" && mv "$tmp_file" "$REALISM_SCORE_FILE"
}

# ─────────────────────────────────────────────────────
# Error handling + signals
# ─────────────────────────────────────────────────────
write_error_report() {
    local description="$1"
    local exit_code="$2"
    cat > "$STATE_DIR/error-report.md" << ERROR_REPORT
# Realism Meta-Loop Error Report

**Time**: $(ts)
**Failed Operation**: $description
**Exit Code**: $exit_code
**Retries Exhausted**: $MAX_RETRIES attempts with exponential backoff

## State at Failure
$(cat "$STATE_DIR/current-state.json" 2>/dev/null || echo "State file unreadable")

## Action Required
The realism meta-loop stopped due to a permanent failure. Human intervention needed.
Check logs at: $LOGS_DIR/meta-loop.log
ERROR_REPORT
    touch "$SIGNALS_DIR/ERROR"
    log "Error report written. ERROR flag set."
}

run_with_backoff() {
    local description="$1"
    shift
    local attempt=0
    local backoff=$BACKOFF_BASE

    while (( attempt < MAX_RETRIES )); do
        attempt=$((attempt + 1))
        log "[$description] Attempt $attempt/$MAX_RETRIES"

        local exit_code=0
        "$@" || exit_code=$?

        if (( exit_code == 0 )); then
            return 0
        fi

        if (( attempt < MAX_RETRIES )); then
            log "[$description] Failed (exit $exit_code). Backing off ${backoff}s..."
            sleep "$backoff"
            backoff=$((backoff * 2))
            if (( backoff > BACKOFF_MAX )); then
                backoff=$BACKOFF_MAX
            fi
        fi
    done

    log "[$description] PERMANENT FAILURE after $MAX_RETRIES attempts"
    write_error_report "$description" "$exit_code"
    return 1
}

check_stop() {
    if [[ -f "$SIGNALS_DIR/STOP" ]]; then
        log "STOP signal detected. Halting."
        exit 0
    fi
}

check_skip() {
    if [[ -f "$SIGNALS_DIR/SKIP" ]]; then
        log "SKIP signal detected. Skipping current sector."
        rm -f "$SIGNALS_DIR/SKIP"
        return 0
    fi
    return 1
}

wait_for_ack() {
    local tag="$1"
    log "Waiting for human ACK [$tag]..."
    log "Create $SIGNALS_DIR/ACK to continue."

    update_state ".human_ack_required = true"

    while [[ ! -f "$SIGNALS_DIR/ACK" ]]; do
        check_stop
        sleep 30
    done

    local ack_msg=""
    if [[ -s "$SIGNALS_DIR/ACK" ]]; then
        ack_msg=$(cat "$SIGNALS_DIR/ACK")
        log "ACK received with message: $ack_msg"
    else
        log "ACK received (no message)"
    fi
    rm -f "$SIGNALS_DIR/ACK"

    if [[ -n "$ack_msg" ]]; then
        echo "$ack_msg" > "$SIGNALS_DIR/human-feedback.md"
        log "Human feedback saved for next outer prompt"
    fi

    update_state ".human_ack_required = false | .last_human_ack = \"$(ts)\""
}

# ─────────────────────────────────────────────────────
# Registry context builders
# ─────────────────────────────────────────────────────
build_registry_overview() {
    local out_file="$1"

    ruby - "$REPO" > "$out_file" << 'RUBY_OVERVIEW'
require 'yaml'
require 'time'
repo = ARGV[0]
base = File.join(repo, 'docs/registry/data')

sectors = {
  'Firms' => %w[firm firm_dynamics investment inventory productivity establishment],
  'Labor' => %w[labor wage job_search labor_force unemployment hiring layoff],
  'Credit' => %w[credit bank banking firm_debt loan mortgage recapitalization],
  'Pricing' => %w[pricing market markup inflation goods inventory],
  'Fiscal' => %w[fiscal transfer stimulus bailout government tax debt ui],
  'Housing' => %w[housing rent mortgage foreclosure homeownership],
  'Households' => %w[household consumption savings wealth transfer stock_market],
  'Fed' => %w[fed qe policy_rate reserve interest monetary]
}

files = %w[parameters rules flows evidence invariants entities]

def load_yaml(path)
  YAML.load_file(path) || []
rescue
  []
end

def match?(row, keywords)
  text = row.to_s.downcase
  keywords.any? { |k| text.include?(k.downcase) }
end

puts "# Registry Breadth-First Overview"
puts
puts "Generated: #{Time.now.utc.iso8601}"
puts

files_data = {}
files.each do |f|
  files_data[f] = load_yaml(File.join(base, "#{f}.yaml"))
end

sectors.each do |sector, keywords|
  puts "## #{sector}"
  files.each do |f|
    rows = files_data[f]
    matched = rows.select { |r| match?(r, keywords) }
    sample_ids = matched.first(6).map { |r| r['id'] }.compact
    puts "- #{f}: #{matched.size} matched"
    unless sample_ids.empty?
      puts "  - sample_ids: #{sample_ids.join(', ')}"
    end
  end
  puts
end
RUBY_OVERVIEW
}

build_sector_registry_snapshot() {
    local sector="$1"
    local out_file="$2"

    ruby - "$REPO" "$sector" > "$out_file" << 'RUBY_SECTOR'
require 'yaml'
require 'time'
repo = ARGV[0]
sector = ARGV[1]
base = File.join(repo, 'docs/registry/data')

keywords = {
  'Firms' => %w[firm firm_dynamics investment inventory productivity establishment],
  'Labor' => %w[labor wage job_search labor_force unemployment hiring layoff],
  'Credit' => %w[credit bank banking firm_debt loan mortgage recapitalization],
  'Pricing' => %w[pricing market markup inflation goods inventory],
  'Fiscal' => %w[fiscal transfer stimulus bailout government tax debt ui],
  'Housing' => %w[housing rent mortgage foreclosure homeownership],
  'Households' => %w[household consumption savings wealth transfer stock_market],
  'Fed' => %w[fed qe policy_rate reserve interest monetary]
}

limits = {
  'parameters' => 36,
  'rules' => 20,
  'flows' => 24,
  'evidence' => 16,
  'invariants' => 16,
  'entities' => 12
}

files = %w[parameters rules flows evidence invariants entities]

kws = keywords[sector] || []

def load_yaml(path)
  YAML.load_file(path) || []
rescue
  []
end

def match?(row, keywords)
  text = row.to_s.downcase
  keywords.any? { |k| text.include?(k.downcase) }
end

puts "# Registry Snapshot — #{sector}"
puts
puts "Generated: #{Time.now.utc.iso8601}"
puts "Keywords: #{kws.join(', ')}"
puts

files.each do |f|
  rows = load_yaml(File.join(base, "#{f}.yaml"))
  matched = rows.select { |r| match?(r, kws) }
  puts "## #{f}.yaml (matched #{matched.size})"

  matched.first(limits[f]).each do |r|
    id = r['id'] || 'unknown-id'
    case f
    when 'parameters'
      path = r['runtime_path']
      min = r['plausible_min']
      max = r['plausible_max']
      units = r['units']
      puts "- #{id} :: #{path} [#{min}..#{max}] #{units}"
    when 'rules'
      phase = r['phase']
      intent = r['intent']
      puts "- #{id} :: phase=#{phase} :: #{intent}"
    when 'flows'
      src = r['source_entity_id']
      sink = r['sink_entity_id']
      inst = r['instrument']
      puts "- #{id} :: #{src} -> #{sink} (#{inst})"
    when 'evidence'
      title = r['title']
      value = r['value_or_range']
      puts "- #{id} :: #{title} :: #{value}"
    when 'invariants'
      sev = r['severity']
      expr = r['expression_description']
      puts "- #{id} :: #{sev} :: #{expr}"
    when 'entities'
      klass = r['class']
      obj = r['objective']
      puts "- #{id} :: class=#{klass} :: objective=#{obj}"
    end
  end

  if matched.size > limits[f]
    puts "- ... (#{matched.size - limits[f]} additional entries omitted)"
  end
  puts
end
RUBY_SECTOR
}

# ─────────────────────────────────────────────────────
# Outer loop — Audit Sprint
# ─────────────────────────────────────────────────────
run_audit_sprint() {
    local outer_iter="$1"
    local outer_log="$LOGS_DIR/outer-audit-sprint-$(printf '%03d' "$outer_iter").log"
    local overview_file="$STATE_DIR/registry-overview-audit-sprint.md"
    local audit_file="$AUDITS_DIR/audit-sprint-$(printf '%03d' "$outer_iter").md"

    log "--- Outer iteration $outer_iter (Audit Sprint) ---"

    if [[ ! -f "$OUTER_AUDIT_PROMPT_FILE" ]]; then
        log "ERROR: Audit sprint prompt not found at $OUTER_AUDIT_PROMPT_FILE"
        exit 1
    fi

    build_registry_overview "$overview_file"

    local context=""
    context+="$(cat "$OUTER_AUDIT_PROMPT_FILE")"
    context+=$'\n\n---\n\n## Current State\n\n'
    context+='```json\n'
    context+="$(cat "$STATE_DIR/current-state.json")"
    context+=$'\n```\n\n'

    context+="## Current Realism Scores\n\n"
    context+='```json\n'
    context+="$(cat "$REALISM_SCORE_FILE")"
    context+=$'\n```\n\n'

    context+="## Registry Breadth-First Snapshot\n\n"
    context+="$(cat "$overview_file")"
    context+=$'\n\n'

    local latest_ag
    latest_ag=$(ls -t "$STATE_DIR"/anchor-gate-results-*.json 2>/dev/null | head -1 || true)
    if [[ -n "$latest_ag" ]]; then
        context+="## Latest Anchor Gate Results (Diagnostics Only)\n\n"
        context+='```json\n'
        context+="$(cat "$latest_ag")"
        context+=$'\n```\n\n'
    fi

    local claude_output=""
    claude_output=$(run_with_backoff "Outer-AuditSprint-$outer_iter" \
        bash -c "echo \"\$1\" | claude -p --model claude-opus-4-6" -- "$context" \
        2>"$outer_log.stderr") || {
            log "Audit sprint Claude call failed permanently"
            return 1
        }

    echo "$claude_output" > "$outer_log"
    echo "$claude_output" > "$audit_file"
    log "Audit sprint output written to $outer_log and $audit_file"

    OUTER_STATUS=$(extract_footer_value "OUTER_STATUS" "$claude_output")
    OUTER_PHASE=$(extract_footer_value "PHASE" "$claude_output")
    OUTER_PHASE_NAME=$(extract_footer_value "PHASE_NAME" "$claude_output")
    OUTER_DIRECTIVE=$(extract_footer_block "DIRECTIVE" "$claude_output")
    if [[ -z "$OUTER_DIRECTIVE" ]]; then
        OUTER_DIRECTIVE=$(extract_footer_value "DIRECTIVE" "$claude_output")
    fi

    OUTER_AG_DIAGNOSTICS=$(extract_footer_value "ANCHOR_GATE_DIAGNOSTICS" "$claude_output")
    OUTER_CONCERNS=$(extract_footer_value "CONCERNS" "$claude_output")
    PRIORITY_RANKING=$(extract_footer_value "PRIORITY_RANKING" "$claude_output")

    SCORE_FIRMS=$(extract_footer_value "SCORE_FIRMS" "$claude_output")
    SCORE_LABOR=$(extract_footer_value "SCORE_LABOR" "$claude_output")
    SCORE_CREDIT=$(extract_footer_value "SCORE_CREDIT" "$claude_output")
    SCORE_PRICING=$(extract_footer_value "SCORE_PRICING" "$claude_output")
    SCORE_FISCAL=$(extract_footer_value "SCORE_FISCAL" "$claude_output")
    SCORE_HOUSING=$(extract_footer_value "SCORE_HOUSING" "$claude_output")
    SCORE_HOUSEHOLDS=$(extract_footer_value "SCORE_HOUSEHOLDS" "$claude_output")
    SCORE_FED=$(extract_footer_value "SCORE_FED" "$claude_output")

    set_realism_score "Firms" "${SCORE_FIRMS:-RED}" "Audit sprint baseline" "$audit_file"
    set_realism_score "Labor" "${SCORE_LABOR:-RED}" "Audit sprint baseline" "$audit_file"
    set_realism_score "Credit" "${SCORE_CREDIT:-RED}" "Audit sprint baseline" "$audit_file"
    set_realism_score "Pricing" "${SCORE_PRICING:-RED}" "Audit sprint baseline" "$audit_file"
    set_realism_score "Fiscal" "${SCORE_FISCAL:-RED}" "Audit sprint baseline" "$audit_file"
    set_realism_score "Housing" "${SCORE_HOUSING:-RED}" "Audit sprint baseline" "$audit_file"
    set_realism_score "Households" "${SCORE_HOUSEHOLDS:-RED}" "Audit sprint baseline" "$audit_file"
    set_realism_score "Fed" "${SCORE_FED:-RED}" "Audit sprint baseline" "$audit_file"

    update_state \
      ".outer_iteration = $outer_iter
       | .phase_status = \"AUDIT_COMPLETE\"
       | .audit_sprint_complete = true
       | .mode = \"sector_loop\"
       | .latest_audit_file = \"$audit_file\""

    log "Audit sprint complete. Priority ranking: ${PRIORITY_RANKING:-N/A}"
}

# ─────────────────────────────────────────────────────
# Outer loop — Per sector economist work order
# ─────────────────────────────────────────────────────
run_outer_sector_loop() {
    local outer_iter="$1"
    local sector="$2"
    local phase
    phase=$(sector_index "$sector")
    local slug
    slug=$(slugify "$sector")

    local outer_log="$LOGS_DIR/outer-$(printf '%03d' "$outer_iter").log"
    local prompt_file="$OUTER_PROMPT_FILE"
    local sector_registry_file="$STATE_DIR/registry-${slug}-$(printf '%03d' "$outer_iter").md"
    local audit_file="$AUDITS_DIR/sector-$(printf '%02d' "$phase")-${slug}-outer-$(printf '%03d' "$outer_iter").md"

    log "--- Outer iteration $outer_iter (Sector: $sector) ---"

    if [[ ! -f "$prompt_file" ]]; then
        log "ERROR: Outer loop prompt not found at $prompt_file"
        exit 1
    fi

    build_sector_registry_snapshot "$sector" "$sector_registry_file"

    local context=""
    context+="$(cat "$prompt_file")"
    context+=$'\n\n---\n\n'
    context+="## Assigned Sector\n\n"
    context+="- Sector: $sector\n"
    context+="- Sector index: $phase\n\n"

    context+="## Current State\n\n"
    context+='```json\n'
    context+="$(cat "$STATE_DIR/current-state.json")"
    context+=$'\n```\n\n'

    context+="## Realism Scores\n\n"
    context+='```json\n'
    context+="$(cat "$REALISM_SCORE_FILE")"
    context+=$'\n```\n\n'

    context+="## Sector Registry Snapshot\n\n"
    context+="$(cat "$sector_registry_file")"
    context+=$'\n\n'

    local latest_report
    latest_report=$(ls -t "$STATE_DIR"/cycle-report-*.md 2>/dev/null | head -1 || true)
    if [[ -n "$latest_report" ]]; then
        context+="## Latest Cycle Report\n\n"
        context+="$(cat "$latest_report")"
        context+=$'\n\n'
    fi

    local latest_ag
    latest_ag=$(ls -t "$STATE_DIR"/anchor-gate-results-*.json 2>/dev/null | head -1 || true)
    if [[ -n "$latest_ag" ]]; then
        context+="## Latest Anchor Gate Results (Diagnostics Only)\n\n"
        context+='```json\n'
        context+="$(cat "$latest_ag")"
        context+=$'\n```\n\n'
    fi

    if [[ -f "$SIGNALS_DIR/human-feedback.md" ]]; then
        context+="## Human Feedback\n\n"
        context+="$(cat "$SIGNALS_DIR/human-feedback.md")"
        context+=$'\n\n'
        rm -f "$SIGNALS_DIR/human-feedback.md"
        log "Injected human feedback into outer prompt"
    fi

    local claude_output=""
    claude_output=$(run_with_backoff "Outer-$outer_iter" \
        bash -c "echo \"\$1\" | claude -p --model claude-opus-4-6" -- "$context" \
        2>"$outer_log.stderr") || {
            log "Outer loop Claude call failed permanently"
            return 1
        }

    echo "$claude_output" > "$outer_log"
    echo "$claude_output" > "$audit_file"
    log "Claude output written to $outer_log and $audit_file"

    OUTER_STATUS=$(extract_footer_value "OUTER_STATUS" "$claude_output")
    OUTER_PHASE=$(extract_footer_value "PHASE" "$claude_output")
    OUTER_PHASE_NAME=$(extract_footer_value "PHASE_NAME" "$claude_output")
    OUTER_SCORE_BEFORE=$(extract_footer_value "REALISM_SCORE_BEFORE" "$claude_output")
    OUTER_TARGET_SCORE=$(extract_footer_value "TARGET_SCORE_AFTER_IMPLEMENTATION" "$claude_output")
    OUTER_AG_DIAGNOSTICS=$(extract_footer_value "ANCHOR_GATE_DIAGNOSTICS" "$claude_output")
    OUTER_CONCERNS=$(extract_footer_value "CONCERNS" "$claude_output")

    OUTER_DIRECTIVE=$(extract_footer_block "DIRECTIVE" "$claude_output")
    if [[ -z "$OUTER_DIRECTIVE" ]]; then
        OUTER_DIRECTIVE=$(extract_footer_value "DIRECTIVE" "$claude_output")
    fi

    # Use assigned sector as source of truth for progression
    OUTER_PHASE="$phase"
    OUTER_PHASE_NAME="$sector"

    set_realism_score "$sector" "${OUTER_SCORE_BEFORE:-UNKNOWN}" "Economist audit score before implementation" "$audit_file"

    update_state \
      ".outer_iteration = $outer_iter
       | .current_phase = $phase
       | .phase_status = \"${OUTER_STATUS:-REALISM_WORK_ORDER}\"
       | .current_sector = \"$sector\"
       | .latest_audit_file = \"$audit_file\""

    log "OUTER_STATUS=${OUTER_STATUS:-?} SECTOR=$sector SCORE_BEFORE=${OUTER_SCORE_BEFORE:-?} TARGET=${OUTER_TARGET_SCORE:-?}"
}

# ─────────────────────────────────────────────────────
# Inner loop — Codex implementation
# ─────────────────────────────────────────────────────
run_inner_loop() {
    local outer_iter="$1"
    local inner_iter="$2"
    local sector="$3"
    local directive="$4"

    local phase
    phase=$(sector_index "$sector")
    local inner_log="$LOGS_DIR/inner-$(printf '%03d' "$outer_iter")-$(printf '%03d' "$inner_iter").log"

    log "    Inner iteration $outer_iter.$inner_iter (Sector $sector)"

    if [[ ! -f "$INNER_PROMPT_FILE" ]]; then
        log "ERROR: Inner loop prompt not found at $INNER_PROMPT_FILE"
        exit 1
    fi

    local latest_audit
    latest_audit=$(ls -t "$AUDITS_DIR"/sector-$(printf '%02d' "$phase")-$(slugify "$sector")-outer-*.md 2>/dev/null | head -1 || true)

    local codex_prompt=""
    codex_prompt+="$(cat "$INNER_PROMPT_FILE")"
    codex_prompt+=$'\n\n---\n\n'
    codex_prompt+="## Sector\n\n- Name: $sector\n- Index: $phase\n\n"
    codex_prompt+="## Realism Work Order\n\n"
    codex_prompt+="$directive"
    codex_prompt+=$'\n\n'
    codex_prompt+="## Iteration Context\n\n"
    codex_prompt+="- Outer iteration: $outer_iter"$'\n'
    codex_prompt+="- Inner iteration: $inner_iter of $MAX_INNER"$'\n'
    codex_prompt+="- Anchor gates are diagnostics only; do not revert based on them."$'\n\n'

    if [[ -n "$latest_audit" ]]; then
      codex_prompt+="## Latest Economist Audit\n\n"
      codex_prompt+="$(cat "$latest_audit")"
      codex_prompt+=$'\n\n'
    fi

    local codex_output=""
    cd "$REPO"
    codex_output=$(run_with_backoff "Inner-$outer_iter.$inner_iter" \
        codex exec \
          --dangerously-bypass-approvals-and-sandbox \
          "$codex_prompt" \
        2>"$inner_log.stderr") || {
            log "Inner loop Codex call failed permanently"
            return 1
        }

    echo "$codex_output" > "$inner_log"
    log "    Codex output written to $inner_log"

    INNER_STATUS=$(extract_footer_value "INNER_STATUS" "$codex_output")
    INNER_SECTOR=$(extract_footer_value "SECTOR" "$codex_output")
    INNER_FILES=$(extract_footer_value "FILES_CHANGED" "$codex_output")
    INNER_HARD=$(extract_footer_value "HARD_INVARIANTS" "$codex_output")
    INNER_SIM_RUN=$(extract_footer_value "SIM_RUN" "$codex_output")
    INNER_MECH=$(extract_footer_value "MECHANICS_ACTIVATED" "$codex_output")
    INNER_CODE_CLEAN=$(extract_footer_value "CODE_CLEAN" "$codex_output")
    INNER_AG_DIAGNOSTICS=$(extract_footer_value "ANCHOR_GATE_DIAGNOSTICS" "$codex_output")
    INNER_SCORE_AFTER=$(extract_footer_value "REALISM_SCORE_AFTER" "$codex_output")

    INNER_SUMMARY=$(extract_footer_block "SUMMARY" "$codex_output")
    if [[ -z "$INNER_SUMMARY" ]]; then
      INNER_SUMMARY=$(extract_footer_value "SUMMARY" "$codex_output")
    fi

    INNER_REMAINING=$(extract_footer_block "REMAINING" "$codex_output")
    if [[ -z "$INNER_REMAINING" ]]; then
      INNER_REMAINING=$(extract_footer_value "REMAINING" "$codex_output")
    fi

    update_state ".inner_iteration = $inner_iter"

    log "    INNER_STATUS=${INNER_STATUS:-?} HARD=${INNER_HARD:-?} SIM=${INNER_SIM_RUN:-?} MECH=${INNER_MECH:-?} CLEAN=${INNER_CODE_CLEAN:-?}"
}

# ─────────────────────────────────────────────────────
# Reporting
# ─────────────────────────────────────────────────────
write_cycle_report() {
    local outer_iter="$1"
    local phase="$2"
    local sector="$3"
    local report_file="$STATE_DIR/cycle-report-$(printf '%03d' "$outer_iter").md"

    local current_score
    current_score=$(jq -r --arg s "$sector" '.sectors[$s].score // "UNKNOWN"' "$REALISM_SCORE_FILE" 2>/dev/null || echo "UNKNOWN")
    local current_emoji
    current_emoji=$(score_emoji "$current_score")

    cat > "$report_file" << CYCLE_REPORT
# Realism Cycle Report — Outer Iteration $outer_iter

**Time**: $(ts)
**Sector**: $phase — $sector
**Realism Score (current)**: $current_emoji $current_score

## Outer Loop (Economist)
- **Status**: ${OUTER_STATUS:-N/A}
- **Score Before**: ${OUTER_SCORE_BEFORE:-N/A}
- **Target Score**: ${OUTER_TARGET_SCORE:-N/A}
- **Anchor Diagnostics**: ${OUTER_AG_DIAGNOSTICS:-N/A}
- **Concerns**: ${OUTER_CONCERNS:-N/A}

## Inner Loop (Engineer — last iteration)
- **Status**: ${INNER_STATUS:-N/A}
- **Files Changed**: ${INNER_FILES:-N/A}
- **Hard Invariants**: ${INNER_HARD:-N/A}
- **Sim Run**: ${INNER_SIM_RUN:-N/A}
- **Mechanics Activated**: ${INNER_MECH:-N/A}
- **Code Clean**: ${INNER_CODE_CLEAN:-N/A}
- **Anchor Diagnostics**: ${INNER_AG_DIAGNOSTICS:-N/A}
- **Reported Score After**: ${INNER_SCORE_AFTER:-N/A}

## Summary
${INNER_SUMMARY:-No inner-loop execution in this cycle.}

## Remaining Work
${INNER_REMAINING:-N/A}

---
*Report generated by realism-meta-loop.sh*
CYCLE_REPORT

    log "Cycle report written to $report_file"
}

notify_openclaw() {
    local outer_iter="$1"
    local phase="$2"
    local sector="$3"
    local status="$4"

    local notify_file="$STATE_DIR/openclaw-notify-$(printf '%03d' "$outer_iter").json"
    cat > "$notify_file" << NOTIFY_JSON
{
  "type": "realism_phase_report",
  "timestamp": "$(date -u '+%Y-%m-%dT%H:%M:%SZ')",
  "outer_iteration": $outer_iter,
  "phase": $phase,
  "sector": "$sector",
  "outer_status": "${OUTER_STATUS:-N/A}",
  "inner_status": "${INNER_STATUS:-N/A}",
  "hard_invariants": "${INNER_HARD:-N/A}",
  "sim_run": "${INNER_SIM_RUN:-N/A}",
  "mechanics_activated": "${INNER_MECH:-N/A}",
  "code_clean": "${INNER_CODE_CLEAN:-N/A}",
  "anchor_gate_diagnostics": $(echo "${INNER_AG_DIAGNOSTICS:-${OUTER_AG_DIAGNOSTICS:-N/A}}" | jq -Rs .),
  "realism_score_before": "${OUTER_SCORE_BEFORE:-N/A}",
  "realism_score_after": "${INNER_SCORE_AFTER:-N/A}",
  "summary": $(echo "${INNER_SUMMARY:-No summary}" | jq -Rs .),
  "remaining": $(echo "${INNER_REMAINING:-N/A}" | jq -Rs .),
  "status": "$status",
  "cycle_report": "cycle-report-$(printf '%03d' "$outer_iter").md"
}
NOTIFY_JSON

    log "OpenClaw notification written to $notify_file"
}

# ─────────────────────────────────────────────────────
# Main loop
# ─────────────────────────────────────────────────────
main() {
    local resume=false
    local skip_audit_sprint=false

    while [[ $# -gt 0 ]]; do
        case "$1" in
            --resume)
                resume=true
                shift
                ;;
            --skip-audit-sprint)
                skip_audit_sprint=true
                shift
                ;;
            *)
                echo "Unknown option: $1"
                echo "Usage: $0 [--resume] [--skip-audit-sprint]"
                exit 1
                ;;
        esac
    done

    cd "$REPO"
    setup_dirs
    ensure_prompt_files
    init_state
    init_realism_scores

    log "======================================================"
    log "BeforeIT-Sim Realism-First Meta-Loop"
    log "Outer: Economist (Claude Opus) | Inner: Engineer (Codex)"
    log "======================================================"

    local outer_iter
    outer_iter=$(read_state '.outer_iteration')

    local audit_complete
    audit_complete=$(read_state '.audit_sprint_complete')

    if [[ "$skip_audit_sprint" == true ]]; then
        log "--skip-audit-sprint set: forcing sector loop mode"
        update_state '.audit_sprint_complete = true | .mode = "sector_loop"'
        audit_complete="true"
    fi

    # Phase 1: audit sprint only (no code changes)
    if [[ "$audit_complete" != "true" ]] && [[ "$resume" == false || "$audit_complete" != "true" ]]; then
        outer_iter=$((outer_iter + 1))
        check_stop

        if ! run_audit_sprint "$outer_iter"; then
            log "Audit sprint failed. Stopping."
            exit 1
        fi

        OUTER_PHASE="1"
        OUTER_PHASE_NAME="Audit Sprint"
        INNER_STATUS="NOT_RUN"
        INNER_SUMMARY="Audit sprint only. No inner-loop implementation by design."
        INNER_REMAINING="Awaiting Zack ACK, then begin sector implementation loop."
        write_cycle_report "$outer_iter" "$OUTER_PHASE" "$OUTER_PHASE_NAME"
        notify_openclaw "$outer_iter" "$OUTER_PHASE" "$OUTER_PHASE_NAME" "AUDIT_COMPLETE"

        wait_for_ack "audit-sprint-review"
    else
        log "Audit sprint already complete or skipped; entering sector loop"
    fi

    # Main sector-by-sector loop
    while (( outer_iter < MAX_OUTER )); do
        check_stop

        local sector
        sector=$(next_unfinished_sector)

        if [[ -z "$sector" ]]; then
            log "🎉 All sectors complete. Realism-first loop finished."
            OUTER_STATUS="COMPLETE"
            OUTER_PHASE="9"
            OUTER_PHASE_NAME="Complete"
            INNER_STATUS="N/A"
            INNER_SUMMARY="All sectors completed in realism progression order."
            INNER_REMAINING="None"
            write_cycle_report "$outer_iter" "$OUTER_PHASE" "$OUTER_PHASE_NAME"
            notify_openclaw "$outer_iter" "$OUTER_PHASE" "$OUTER_PHASE_NAME" "COMPLETE"
            update_state '.phase_status = "COMPLETE" | .current_phase = 9 | .current_sector = null'
            exit 0
        fi

        local phase
        phase=$(sector_index "$sector")

        outer_iter=$((outer_iter + 1))
        log "====== OUTER ITERATION $outer_iter — SECTOR $phase: $sector ======"

        # Outer loop: Economist audit + work order
        if ! run_outer_sector_loop "$outer_iter" "$sector"; then
            log "Outer loop failed. Stopping."
            exit 1
        fi

        case "$OUTER_STATUS" in
            REQUEST_HUMAN)
                log "Economist requested human input for sector $sector"
                INNER_STATUS="NOT_RUN"
                INNER_SUMMARY="Economist requested human input before engineering implementation."
                INNER_REMAINING="Pending ACK feedback"
                write_cycle_report "$outer_iter" "$phase" "$sector"
                notify_openclaw "$outer_iter" "$phase" "$sector" "REQUEST_HUMAN"
                wait_for_ack "economist-request-$sector"
                continue
                ;;
            COMPLETE)
                log "Economist reported COMPLETE. Verifying all sectors state."
                ;;
            REALISM_WORK_ORDER|AUDIT_COMPLETE|"")
                # normal path
                ;;
            *)
                log "WARNING: Unknown OUTER_STATUS '$OUTER_STATUS'. Proceeding with directive."
                ;;
        esac

        # ACK gate for sector audit review before implementation
        if ! sector_audit_acknowledged "$sector"; then
            log "Sector audit ready for review — waiting ACK before implementation ($sector)"
            wait_for_ack "sector-audit-$sector"
            update_state ".sector_audit_acks = ((.sector_audit_acks // []) + [\"$sector\"] | unique)"
        fi

        # Inner loop: Engineer implementation
        local inner_iter=0
        local sector_done=false

        while (( inner_iter < MAX_INNER )) && [[ "$sector_done" == false ]]; do
            inner_iter=$((inner_iter + 1))
            check_stop

            if check_skip; then
                log "SKIP signal — marking sector as skipped this cycle"
                INNER_STATUS="SECTOR_PARTIAL"
                INNER_SUMMARY="Skipped by human signal"
                INNER_REMAINING="Sector work remains"
                break
            fi

            if ! run_inner_loop "$outer_iter" "$inner_iter" "$sector" "$OUTER_DIRECTIVE"; then
                log "Inner loop failed at iteration $inner_iter."
                INNER_STATUS="BLOCKED"
                INNER_SUMMARY="Inner loop execution failed"
                INNER_REMAINING="Requires intervention"
                break
            fi

            case "$INNER_STATUS" in
                SECTOR_IMPROVED)
                    if is_pass_token "$INNER_HARD" && is_pass_token "$INNER_SIM_RUN" && is_pass_token "$INNER_MECH" && is_pass_token "$INNER_CODE_CLEAN"; then
                        sector_done=true
                        local final_score
                        final_score=$(normalize_score "${INNER_SCORE_AFTER:-${OUTER_TARGET_SCORE:-YELLOW}}")
                        set_realism_score "$sector" "$final_score" "Engineer reported sector improved" "$(read_state '.latest_audit_file')"
                        log "    ✅ Sector $sector improved with hard criteria satisfied"
                    else
                        log "    ⚠️ SECTOR_IMPROVED reported but hard criteria not all PASS; continuing"
                        OUTER_DIRECTIVE="Continue sector $sector work order. Hard criteria still failing. Remaining notes:\n${INNER_REMAINING:-N/A}"
                    fi
                    ;;
                BLOCKED|NEEDS_GUIDANCE)
                    log "    ⚠️ Inner loop status: $INNER_STATUS"
                    break
                    ;;
                IN_PROGRESS|SECTOR_PARTIAL|""|*)
                    log "    ⏳ Sector still in progress (${INNER_STATUS:-UNKNOWN})"
                    OUTER_DIRECTIVE="Continue sector $sector realism work order. Remaining items:\n${INNER_REMAINING:-N/A}"
                    ;;
            esac
        done

        if (( inner_iter >= MAX_INNER )) && [[ "$sector_done" == false ]]; then
            log "    Max inner iterations reached ($MAX_INNER)."
            INNER_STATUS="SECTOR_PARTIAL"
        fi

        if [[ "$sector_done" == true ]]; then
            update_state \
              ".completed_sectors = ((.completed_sectors // []) + [\"$sector\"] | unique)
               | .completed_phases = ((.completed_phases // []) + [$phase] | unique)
               | .phase_status = \"SECTOR_IMPROVED\""

            # ACK gate between sectors
            wait_for_ack "sector-complete-$sector"
        else
            update_state ".phase_status = \"${INNER_STATUS:-SECTOR_PARTIAL}\""
        fi

        write_cycle_report "$outer_iter" "$phase" "$sector"
        notify_openclaw "$outer_iter" "$phase" "$sector" "${INNER_STATUS:-UNKNOWN}"

        log "====== END OUTER ITERATION $outer_iter ======"
        echo ""
    done

    log "Max outer iterations reached ($MAX_OUTER). Stopping."
    write_error_report "Max outer iterations reached" "0"
}

main "$@"
