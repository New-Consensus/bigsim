#!/usr/bin/env bash
# ralph-meta-loop-v3.sh — Overseer Model orchestration script
# Runs on Mac mini. Orchestrates Claude (outer loop) + Codex (inner loop).
#
# Usage: ./ralph-meta-loop-v3.sh [--resume]
#   --resume: Skip Step 0 (long-term plan generation), resume from current state

set -euo pipefail

# ─────────────────────────────────────────────────────
# Configuration
# ─────────────────────────────────────────────────────
REPO="/Users/evan/repos/beforeit-sim"
STATE_DIR="$REPO/docs/meta_loop/state"
PLANS_DIR="$REPO/docs/meta_loop/plans"
LOGS_DIR="$REPO/docs/meta_loop/logs"
SIGNALS_DIR="$REPO/docs/meta_loop"
PROMPTS_DIR="$REPO/docs/meta_loop/prompts"

MAX_OUTER=50          # Maximum outer loop iterations
MAX_INNER=8           # Maximum inner loop iterations per phase
EARLY_PHASE_CUTOFF=3  # Phases <= this number pause for human ACK

# Rate limit backoff
BACKOFF_BASE=120      # 2 minutes in seconds
BACKOFF_MAX=480       # 8 minutes in seconds
MAX_RETRIES=3

# Environment
export PATH="/Users/evan/.local/bin:/opt/homebrew/bin:$PATH"
export LANG="en_US.UTF-8"
export LC_ALL="en_US.UTF-8"

# Timestamp helper
ts() { date '+%Y-%m-%d %H:%M:%S'; }
log() { echo "[$(ts)] $*" | tee -a "$LOGS_DIR/meta-loop.log"; }

# ─────────────────────────────────────────────────────
# Setup
# ─────────────────────────────────────────────────────
setup_dirs() {
    mkdir -p "$STATE_DIR" "$PLANS_DIR" "$LOGS_DIR" "$PROMPTS_DIR"
    log "Directories initialized"
}

# Initialize state file if it doesn't exist
init_state() {
    local state_file="$STATE_DIR/current-state.json"
    if [[ ! -f "$state_file" ]]; then
        cat > "$state_file" << 'EOF'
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
  "last_human_ack": null
}
EOF
        log "State file initialized"
    fi
}

# ─────────────────────────────────────────────────────
# Rate-limited execution wrapper
# ─────────────────────────────────────────────────────
run_with_backoff() {
    local description="$1"
    shift
    local attempt=0
    local backoff=$BACKOFF_BASE

    while (( attempt < MAX_RETRIES )); do
        attempt=$((attempt + 1))
        log "[$description] Attempt $attempt/$MAX_RETRIES"

        # Run the command, capture exit code
        local exit_code=0
        "$@" || exit_code=$?

        if (( exit_code == 0 )); then
            return 0
        fi

        # Check if it's a rate limit / transient error (non-zero exit)
        if (( attempt < MAX_RETRIES )); then
            log "[$description] Failed (exit $exit_code). Backing off ${backoff}s..."
            sleep "$backoff"
            backoff=$((backoff * 2))
            if (( backoff > BACKOFF_MAX )); then
                backoff=$BACKOFF_MAX
            fi
        fi
    done

    # All retries exhausted — permanent failure
    log "[$description] PERMANENT FAILURE after $MAX_RETRIES attempts"
    write_error_report "$description" "$exit_code"
    return 1
}

# ─────────────────────────────────────────────────────
# Error handling
# ─────────────────────────────────────────────────────
write_error_report() {
    local description="$1"
    local exit_code="$2"
    cat > "$STATE_DIR/error-report.md" << EOF
# Meta-Loop Error Report

**Time**: $(ts)
**Failed Operation**: $description
**Exit Code**: $exit_code
**Retries Exhausted**: $MAX_RETRIES attempts with exponential backoff

## State at Failure
$(cat "$STATE_DIR/current-state.json" 2>/dev/null || echo "State file unreadable")

## Action Required
The meta-loop has stopped due to a permanent failure. Human intervention needed.
Check logs at: $LOGS_DIR/meta-loop.log
EOF
    touch "$SIGNALS_DIR/ERROR"
    log "Error report written. ERROR flag set."
}

# ─────────────────────────────────────────────────────
# Signal checking
# ─────────────────────────────────────────────────────
check_stop() {
    if [[ -f "$SIGNALS_DIR/STOP" ]]; then
        log "STOP signal detected. Halting."
        exit 0
    fi
}

check_skip() {
    if [[ -f "$SIGNALS_DIR/SKIP" ]]; then
        log "SKIP signal detected. Skipping current phase."
        rm -f "$SIGNALS_DIR/SKIP"
        return 0
    fi
    return 1
}

wait_for_ack() {
    local phase="$1"
    log "Phase $phase complete. Waiting for human ACK..."
    log "Create $SIGNALS_DIR/ACK to continue."

    # Update state to reflect waiting
    update_state ".human_ack_required = true"

    while [[ ! -f "$SIGNALS_DIR/ACK" ]]; do
        check_stop
        sleep 30
    done

    # Read ACK contents if any, then consume
    local ack_msg=""
    if [[ -s "$SIGNALS_DIR/ACK" ]]; then
        ack_msg=$(cat "$SIGNALS_DIR/ACK")
        log "ACK received with message: $ack_msg"
    else
        log "ACK received (no message)"
    fi
    rm -f "$SIGNALS_DIR/ACK"

    # Save feedback for next outer loop iteration
    if [[ -n "$ack_msg" ]]; then
        echo "$ack_msg" > "$SIGNALS_DIR/human-feedback.md"
        log "Human feedback saved for next outer loop prompt"
    fi

    update_state ".human_ack_required = false | .last_human_ack = \"$(ts)\""
}

# ─────────────────────────────────────────────────────
# State management (requires jq)
# ─────────────────────────────────────────────────────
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

# ─────────────────────────────────────────────────────
# Step 0: Generate Long-Term Plan
# ─────────────────────────────────────────────────────
generate_long_term_plan() {
    log "=== STEP 0: Generating Long-Term Plan ==="

    local prompt_file="$PROMPTS_DIR/generate-long-term-plan-prompt.md"
    local output_file="$LOGS_DIR/step0-plan-generation.log"

    if [[ ! -f "$prompt_file" ]]; then
        log "ERROR: Plan generation prompt not found at $prompt_file"
        log "Copy generate-long-term-plan-prompt.md to $prompt_file"
        exit 1
    fi

    local prompt
    prompt=$(cat "$prompt_file")

    local plan_output=""
    plan_output=$(run_with_backoff "Step0-PlanGeneration" \
        codex exec \
            --dangerously-bypass-approvals-and-sandbox \
            "$prompt" \
        2>&1) || {
        log "ERROR: Plan generation failed after all retries"
        write_error_report "Step0: Plan generation failed" "0"
        exit 1
    }
    echo "$plan_output" > "$output_file"
    log "Plan generation output saved to $output_file"

    if [[ ! -f "$REPO/docs/LONG_TERM_PLAN.md" ]]; then
        log "WARNING: LONG_TERM_PLAN.md not created. Checking output..."
        # Codex might have written it — verify
        if grep -q "LONG_TERM_PLAN" "$output_file"; then
            log "Plan generation output references LONG_TERM_PLAN but file not found."
            log "This may need manual intervention."
            write_error_report "Step0: LONG_TERM_PLAN.md not created" "1"
            exit 1
        fi
    fi

    update_state '.long_term_plan_version = 1 | .phase_status = "plan_generated"'
    log "Long-term plan generated successfully"

    # Commit the plan
    cd "$REPO"
    git add docs/LONG_TERM_PLAN.md
    git commit -m "Step 0: Generate initial long-term plan" || true
}

# ─────────────────────────────────────────────────────
# Outer Loop: Claude decides
# ─────────────────────────────────────────────────────
run_outer_loop() {
    local outer_iter="$1"
    local outer_log="$LOGS_DIR/outer-$(printf '%03d' "$outer_iter").log"
    local prompt_file="$PROMPTS_DIR/outer-loop-prompt-v3.md"

    log "--- Outer iteration $outer_iter ---"

    if [[ ! -f "$prompt_file" ]]; then
        log "ERROR: Outer loop prompt not found at $prompt_file"
        exit 1
    fi

    # Build the context: prompt + current files
    local context=""
    context+="$(cat "$prompt_file")"
    context+=$'\n\n---\n\n## Current State\n\n'

    if [[ -f "$STATE_DIR/current-state.json" ]]; then
        context+='```json\n'
        context+="$(cat "$STATE_DIR/current-state.json")"
        context+=$'\n```\n\n'
    fi

    context+="## Long-Term Plan\n\n"
    if [[ -f "$REPO/docs/LONG_TERM_PLAN.md" ]]; then
        context+="$(cat "$REPO/docs/LONG_TERM_PLAN.md")"
    else
        context+="*No long-term plan found.*"
    fi
    context+=$'\n\n'

    # Include latest cycle report if exists
    local latest_report
    latest_report=$(ls -t "$STATE_DIR"/cycle-report-*.md 2>/dev/null | head -1 || true)
    if [[ -n "$latest_report" ]]; then
        context+="## Latest Cycle Report\n\n"
        context+="$(cat "$latest_report")"
        context+=$'\n\n'
    fi

    # Include latest anchor gate results
    local latest_ag
    latest_ag=$(ls -t "$STATE_DIR"/anchor-gate-results-*.json 2>/dev/null | head -1 || true)
    if [[ -n "$latest_ag" ]]; then
        context+="## Latest Anchor Gate Results\n\n"
        context+='```json\n'
        context+="$(cat "$latest_ag")"
        context+=$'\n```\n\n'
    fi

    # Include current phase plan if exists
    local current_phase
    current_phase=$(read_state '.current_phase')
    if [[ -f "$PLANS_DIR/phase-${current_phase}-plan.md" ]]; then
        context+="## Current Phase Plan\n\n"
        context+="$(cat "$PLANS_DIR/phase-${current_phase}-plan.md")"
        context+=$'\n\n'
    fi

    # Include human feedback if present
    if [[ -f "$SIGNALS_DIR/human-feedback.md" ]]; then
        context+="## Human Feedback

"
        context+="$(cat "$SIGNALS_DIR/human-feedback.md")"
        context+=$'

'
        rm -f "$SIGNALS_DIR/human-feedback.md"
        log "Injected human feedback into outer prompt"
    fi

    # Call Claude
    local claude_output=""
    claude_output=$(run_with_backoff "Outer-$outer_iter" \
        bash -c "echo \"\$1\" | claude -p --model claude-opus-4-6" -- "$context" \
        2>"$outer_log.stderr") || {
            log "Outer loop Claude call failed permanently"
            return 1
        }

    echo "$claude_output" > "$outer_log"
    log "Claude output written to $outer_log"

    # Parse the footer
    OUTER_STATUS=$(echo "$claude_output" | grep '^OUTER_STATUS:' | head -1 | sed 's/^OUTER_STATUS: *//')
    OUTER_PHASE=$(echo "$claude_output" | grep '^PHASE:' | head -1 | sed 's/^PHASE: *//')
    OUTER_PHASE_NAME=$(echo "$claude_output" | grep '^PHASE_NAME:' | head -1 | sed 's/^PHASE_NAME: *//')
    OUTER_AG_SUMMARY=$(echo "$claude_output" | grep '^ANCHOR_GATE_SUMMARY:' | head -1 | sed 's/^ANCHOR_GATE_SUMMARY: *//')
    OUTER_CONCERNS=$(echo "$claude_output" | grep '^CONCERNS:' | head -1 | sed 's/^CONCERNS: *//')

    # Extract multi-line DIRECTIVE
    OUTER_DIRECTIVE=$(echo "$claude_output" | sed -n '/^DIRECTIVE: |/,/^[A-Z_]*:/{ /^DIRECTIVE: |/d; /^[A-Z_]*:/d; p; }')
    # Fallback: single-line directive
    if [[ -z "$OUTER_DIRECTIVE" ]]; then
        OUTER_DIRECTIVE=$(echo "$claude_output" | grep '^DIRECTIVE:' | head -1 | sed 's/^DIRECTIVE: *//')
    fi

    log "OUTER_STATUS=${OUTER_STATUS:-?} PHASE=${OUTER_PHASE:-?}"

    # Update state
    update_state ".outer_iteration = $outer_iter | .current_phase = ${OUTER_PHASE:-0} | .phase_status = \"$OUTER_STATUS\""
}

# ─────────────────────────────────────────────────────
# Inner Loop: Codex executes
# ─────────────────────────────────────────────────────
run_inner_loop() {
    local outer_iter="$1"
    local inner_iter="$2"
    local directive="$3"
    local phase="$4"
    local inner_log="$LOGS_DIR/inner-$(printf '%03d' "$outer_iter")-$(printf '%03d' "$inner_iter").log"

    log "    Inner iteration $outer_iter.$inner_iter (Phase $phase)"

    local prompt_file="$PROMPTS_DIR/inner-loop-prompt-v3.md"

    if [[ ! -f "$prompt_file" ]]; then
        log "ERROR: Inner loop prompt not found at $prompt_file"
        exit 1
    fi

    # Build Codex prompt: base prompt + directive + iteration context
    local codex_prompt=""
    codex_prompt+="$(cat "$prompt_file")"
    codex_prompt+=$'\n\n---\n\n'
    codex_prompt+="## Taskmaster Directive\n\n"
    codex_prompt+="$directive"
    codex_prompt+=$'\n\n'
    codex_prompt+="## Iteration Context\n\n"
    codex_prompt+="- Phase: $phase"$'\n'
    codex_prompt+="- Inner iteration: $inner_iter of $MAX_INNER"$'\n'
    codex_prompt+="- Outer iteration: $outer_iter"$'\n'

    # Include phase plan if it exists (for continuation iterations)
    if [[ -f "$PLANS_DIR/phase-${phase}-plan.md" ]]; then
        codex_prompt+=$'\n## Your Phase Plan\n\n'
        codex_prompt+="$(cat "$PLANS_DIR/phase-${phase}-plan.md")"
        codex_prompt+=$'\n\n'
    fi

    # Include phase notes if they exist
    if [[ -f "$PLANS_DIR/phase-${phase}-notes.md" ]]; then
        codex_prompt+=$'\n## Your Phase Notes\n\n'
        codex_prompt+="$(cat "$PLANS_DIR/phase-${phase}-notes.md")"
        codex_prompt+=$'\n\n'
    fi

    # Call Codex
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

    # Parse the footer
    INNER_STATUS=$(echo "$codex_output" | grep '^INNER_STATUS:' | tail -1 | sed 's/^INNER_STATUS: *//')
    INNER_FILES=$(echo "$codex_output" | grep '^FILES_CHANGED:' | tail -1 | sed 's/^FILES_CHANGED: *//')
    INNER_AG_BEFORE=$(echo "$codex_output" | grep '^ANCHOR_GATE_BEFORE:' | tail -1 | sed 's/^ANCHOR_GATE_BEFORE: *//')
    INNER_AG_AFTER=$(echo "$codex_output" | grep '^ANCHOR_GATE_AFTER:' | tail -1 | sed 's/^ANCHOR_GATE_AFTER: *//')
    INNER_HARD=$(echo "$codex_output" | grep '^HARD_INVARIANTS:' | tail -1 | sed 's/^HARD_INVARIANTS: *//')
    INNER_SELF_REVIEW=$(echo "$codex_output" | grep '^SELF_REVIEW:' | tail -1 | sed 's/^SELF_REVIEW: *//')

    # Extract multi-line SUMMARY
    INNER_SUMMARY=$(echo "$codex_output" | sed -n '/^SUMMARY: |/,/^[A-Z_]*:/{ /^SUMMARY: |/d; /^[A-Z_]*:/d; p; }')
    if [[ -z "$INNER_SUMMARY" ]]; then
        INNER_SUMMARY=$(echo "$codex_output" | grep '^SUMMARY:' | tail -1 | sed 's/^SUMMARY: *//')
    fi

    # Extract multi-line REMAINING
    INNER_REMAINING=$(echo "$codex_output" | sed -n '/^REMAINING: |/,/^[A-Z_]*:\|$/{ /^REMAINING: |/d; /^[A-Z_]*:/d; p; }')
    if [[ -z "$INNER_REMAINING" ]]; then
        INNER_REMAINING=$(echo "$codex_output" | grep '^REMAINING:' | tail -1 | sed 's/^REMAINING: *//')
    fi

    log "    INNER_STATUS=${INNER_STATUS:-?} AG=${INNER_AG_BEFORE:-?} -> ${INNER_AG_AFTER:-?} HARD=${INNER_HARD:-?}"

    # Update state
    update_state ".inner_iteration = $inner_iter"
}

# ─────────────────────────────────────────────────────
# Cycle Report
# ─────────────────────────────────────────────────────
write_cycle_report() {
    local outer_iter="$1"
    local phase="$2"
    local phase_name="$3"
    local report_file="$STATE_DIR/cycle-report-$(printf '%03d' "$outer_iter").md"

    cat > "$report_file" << EOF
# Cycle Report — Outer Iteration $outer_iter

**Time**: $(ts)
**Phase**: $phase — $phase_name

## Outer Loop Decision
- **Status**: $OUTER_STATUS
- **Anchor Gate Summary**: $OUTER_AG_SUMMARY
- **Concerns**: $OUTER_CONCERNS

## Inner Loop Results (last iteration)
- **Status**: ${INNER_STATUS:-N/A}
- **Files Changed**: ${INNER_FILES:-N/A}
- **Anchor Gate**: ${INNER_AG_BEFORE:-?} → ${INNER_AG_AFTER:-?}
- **Hard Invariants**: ${INNER_HARD:-N/A}
- **Self-Review**: ${INNER_SELF_REVIEW:-N/A}

## Summary
${INNER_SUMMARY:-No inner loop ran this cycle.}

## Remaining Work
${INNER_REMAINING:-N/A}

---
*Report generated by ralph-meta-loop-v3.sh*
EOF

    log "Cycle report written to $report_file"
}

# ─────────────────────────────────────────────────────
# OpenClaw notification (writes file for OpenClaw to pick up)
# ─────────────────────────────────────────────────────
notify_openclaw() {
    local outer_iter="$1"
    local phase="$2"
    local phase_name="$3"
    local status="$4"

    local notify_file="$STATE_DIR/openclaw-notify-$(printf '%03d' "$outer_iter").json"
    cat > "$notify_file" << EOF
{
  "type": "phase_report",
  "timestamp": "$(date -u '+%Y-%m-%dT%H:%M:%SZ')",
  "outer_iteration": $outer_iter,
  "phase": $phase,
  "phase_name": "$phase_name",
  "outer_status": "${OUTER_STATUS:-N/A}",
  "inner_status": "${INNER_STATUS:-N/A}",
  "anchor_gate_before": "${INNER_AG_BEFORE:-N/A}",
  "anchor_gate_after": "${INNER_AG_AFTER:-N/A}",
  "hard_invariants": "${INNER_HARD:-N/A}",
  "summary": $(echo "${INNER_SUMMARY:-No summary}" | jq -Rs .),
  "remaining": $(echo "${INNER_REMAINING:-N/A}" | jq -Rs .),
  "concerns": $(echo "${OUTER_CONCERNS:-None}" | jq -Rs .),
  "needs_human_ack": $(echo "$phase <= $EARLY_PHASE_CUTOFF" | bc),
  "cycle_report": "cycle-report-$(printf '%03d' "$outer_iter").md"
}
EOF

    log "OpenClaw notification written to $notify_file"
}

# ─────────────────────────────────────────────────────
# Main Loop
# ─────────────────────────────────────────────────────
main() {
    local resume=false
    if [[ "${1:-}" == "--resume" ]]; then
        resume=true
    fi

    cd "$REPO"
    setup_dirs
    init_state

    log "=========================================="
    log "BeforeIT-Sim Meta-Loop v3 — Overseer Model"
    log "=========================================="

    # Copy prompts to repo if not already there
    for pfile in outer-loop-prompt-v3.md inner-loop-prompt-v3.md generate-long-term-plan-prompt.md; do
        if [[ ! -f "$PROMPTS_DIR/$pfile" ]] && [[ -f "$(dirname "$0")/$pfile" ]]; then
            cp "$(dirname "$0")/$pfile" "$PROMPTS_DIR/$pfile"
            log "Copied $pfile to prompts directory"
        fi
    done

    # Step 0: Generate long-term plan (skip if resuming or plan exists)
    if [[ "$resume" == false ]] && [[ ! -f "$REPO/docs/LONG_TERM_PLAN.md" ]]; then
        generate_long_term_plan
    else
        log "Long-term plan exists or --resume flag set. Skipping Step 0."
    fi

    # Main outer loop
    local outer_iter
    outer_iter=$(read_state '.outer_iteration')

    while (( outer_iter < MAX_OUTER )); do
        outer_iter=$((outer_iter + 1))
        check_stop

        log "====== OUTER ITERATION $outer_iter ======"

        # ── Outer loop: Claude decides ──
        if ! run_outer_loop "$outer_iter"; then
            log "Outer loop failed. Stopping."
            exit 1
        fi

        # Handle outer loop decisions
        case "$OUTER_STATUS" in
            COMPLETE)
                log "🎉 Meta-loop COMPLETE. All phases done."
                write_cycle_report "$outer_iter" "${OUTER_PHASE:-0}" "${OUTER_PHASE_NAME:-Complete}"
                notify_openclaw "$outer_iter" "${OUTER_PHASE:-0}" "${OUTER_PHASE_NAME:-Complete}" "COMPLETE"
                exit 0
                ;;

            REQUEST_HUMAN)
                log "Claude requests human input."
                write_cycle_report "$outer_iter" "${OUTER_PHASE:-0}" "${OUTER_PHASE_NAME:-N/A}"
                notify_openclaw "$outer_iter" "${OUTER_PHASE:-0}" "${OUTER_PHASE_NAME:-N/A}" "REQUEST_HUMAN"
                wait_for_ack "${OUTER_PHASE:-0}"
                continue
                ;;

            ROLLBACK_PHASE)
                log "Claude says ROLLBACK. Passing rollback directive to Codex."
                # Run one inner iteration with the rollback directive
                run_inner_loop "$outer_iter" 1 "$OUTER_DIRECTIVE" "${OUTER_PHASE:-0}" || true
                write_cycle_report "$outer_iter" "${OUTER_PHASE:-0}" "${OUTER_PHASE_NAME:-Rollback}"
                notify_openclaw "$outer_iter" "${OUTER_PHASE:-0}" "${OUTER_PHASE_NAME:-Rollback}" "ROLLBACK"
                continue
                ;;

            ADJUST_PLAN)
                log "Claude says ADJUST_PLAN."
                # Run one inner iteration to update the plan
                run_inner_loop "$outer_iter" 1 "$OUTER_DIRECTIVE" "${OUTER_PHASE:-0}" || true
                write_cycle_report "$outer_iter" "${OUTER_PHASE:-0}" "${OUTER_PHASE_NAME:-Plan Adjustment}"
                continue
                ;;

            ASK_CODEX)
                log "Claude asking Codex a diagnostic question."
                run_inner_loop "$outer_iter" 1 "$OUTER_DIRECTIVE" "${OUTER_PHASE:-0}" || true
                write_cycle_report "$outer_iter" "${OUTER_PHASE:-0}" "${OUTER_PHASE_NAME:-Diagnostic}"
                # Next outer iteration will see Codex's answer in the cycle report
                continue
                ;;

            START_PHASE|GENERATE_PLAN|CONTINUE_PHASE)
                # These all involve running the inner loop
                log "Running inner loop for Phase $OUTER_PHASE: $OUTER_PHASE_NAME ($OUTER_STATUS)"
                ;;

            *)
                log "WARNING: Unknown OUTER_STATUS '$OUTER_STATUS'. Treating as CONTINUE_PHASE."
                ;;
        esac

        # ── Inner loop: Codex executes ──
        local inner_iter=0
        local phase_done=false

        while (( inner_iter < MAX_INNER )) && [[ "$phase_done" == false ]]; do
            inner_iter=$((inner_iter + 1))
            check_stop

            if check_skip; then
                log "SKIP signal — breaking inner loop"
                INNER_STATUS="SKIPPED"
                break
            fi

            if ! run_inner_loop "$outer_iter" "$inner_iter" "$OUTER_DIRECTIVE" "$OUTER_PHASE"; then
                log "Inner loop failed at iteration $inner_iter. Breaking."
                INNER_STATUS="FAILED"
                break
            fi

            case "$INNER_STATUS" in
                PHASE_COMPLETE)
                    log "    ✅ Phase $OUTER_PHASE complete!"
                    phase_done=true
                    ;;
                BLOCKED|NEEDS_GUIDANCE)
                    log "    ⚠️ Codex reports: $INNER_STATUS"
                    break  # Let the outer loop handle it
                    ;;
                PLANNING|IN_PROGRESS)
                    log "    ⏳ Codex still working ($INNER_STATUS)"
                    # Update directive for continuation: tell Codex to keep going
                    OUTER_DIRECTIVE="Continue your current work on Phase $OUTER_PHASE. Pick up where you left off — review your plan and notes, then proceed to the next step."
                    ;;
                PHASE_PARTIAL)
                    log "    📊 Partial progress. Continuing..."
                    OUTER_DIRECTIVE="Continue Phase $OUTER_PHASE. You reported partial progress — review what's done and what remains, then keep going."
                    ;;
                *)
                    log "    ❓ Unknown INNER_STATUS: $INNER_STATUS"
                    ;;
            esac
        done

        if (( inner_iter >= MAX_INNER )) && [[ "$phase_done" == false ]]; then
            log "    Max inner iterations reached ($MAX_INNER). Returning to outer loop."
            INNER_STATUS="${INNER_STATUS:-PHASE_PARTIAL}"
        fi

        # ── Write cycle report ──
        write_cycle_report "$outer_iter" "$OUTER_PHASE" "$OUTER_PHASE_NAME"
        notify_openclaw "$outer_iter" "$OUTER_PHASE" "$OUTER_PHASE_NAME" "$INNER_STATUS"

        # ── Human ACK for early phases ──
        if [[ "$phase_done" == true ]] && [ "$(echo "$OUTER_PHASE <= $EARLY_PHASE_CUTOFF" | bc)" = "1" ]; then
            log "Early phase $OUTER_PHASE complete — waiting for human ACK."
            wait_for_ack "$OUTER_PHASE"
        fi

        log "====== END OUTER ITERATION $outer_iter ======"
        echo ""
    done

    log "Max outer iterations reached ($MAX_OUTER). Stopping."
    write_error_report "Max outer iterations reached" "0"
}

# ─────────────────────────────────────────────────────
# Entry point
# ─────────────────────────────────────────────────────
main "$@"
