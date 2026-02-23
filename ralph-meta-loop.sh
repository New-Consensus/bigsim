#!/bin/bash
# Meta-Loop v2: Opus (strategist) + Codex (executor) + Review Panel + Human Reports
# Usage: ./ralph-meta-loop.sh [max_outer_iterations] [max_inner_iterations_per_outer]
#
# Outer loop: Claude Opus 4.6 via `claude` CLI — strategic reasoning
# Inner loop: Codex 5.3 via `codex exec` — code implementation
# Review panel + Human reports: Handled by OpenClaw (Evan) via cron job
#   - Script writes cycle context to docs/meta_loop/reports/
#   - OpenClaw cron picks it up, runs multi-model reviews, sends report to Zack
#   - Script pauses (early iterations) until .human-ack appears
#
# Both CLIs authenticated via subscription (no API keys needed)

set -euo pipefail
export PATH=/Users/evan/.local/bin:/opt/homebrew/bin:$PATH
export LANG=en_US.UTF-8

REPO_DIR=/Users/evan/repos/beforeit-sim
MAX_OUTER=${1:-10}
MAX_INNER=${2:-5}
LOG_DIR="$REPO_DIR/docs/meta_loop/logs"
SPEC_DIR="$REPO_DIR/docs/meta_loop/specs"
STATE_FILE="$REPO_DIR/docs/META_LOOP_STATE.md"
OUTER_PROMPT_FILE="$REPO_DIR/docs/meta_loop/OUTER_LOOP_PROMPT.md"
INNER_PROMPT_FILE="$REPO_DIR/docs/meta_loop/INNER_LOOP_PROMPT.md"
REPORT_DIR="$REPO_DIR/docs/meta_loop/reports"
SIGNAL_DIR="$REPO_DIR/docs/meta_loop"

MAX_RATE_LIMIT_RETRIES=3
RATE_LIMIT_BACKOFF_BASE=120  # seconds, doubles each retry

mkdir -p "$LOG_DIR" "$SPEC_DIR" "$REPORT_DIR"

# ─── Rate limit detection and backoff ───
# Checks output for rate limit / quota / overloaded signals
# Returns 0 if rate-limited, 1 if not
check_rate_limit() {
  local output="$1"
  if echo "$output" | grep -qiE 'rate.?limit|too many requests|429|quota exceeded|overloaded|capacity|try again later|billing|usage limit|throttl'; then
    return 0
  fi
  return 1
}

# Runs a command with rate-limit retry + exponential backoff
# Usage: run_with_backoff "description" command args...
# Sets global $LAST_OUTPUT with the command output
# Returns 0 on success, 1 on permanent rate limit failure
run_with_backoff() {
  local desc="$1"
  shift
  local retry=0
  local backoff=$RATE_LIMIT_BACKOFF_BASE

  while [ $retry -le $MAX_RATE_LIMIT_RETRIES ]; do
    LAST_OUTPUT=$("$@" 2>&1) || true

    if check_rate_limit "$LAST_OUTPUT"; then
      retry=$((retry + 1))
      if [ $retry -gt $MAX_RATE_LIMIT_RETRIES ]; then
        echo "  ❌ RATE LIMITED: $desc — failed after $MAX_RATE_LIMIT_RETRIES retries"
        echo "  Last error: $(echo "$LAST_OUTPUT" | grep -iE 'rate.?limit|429|quota|overloaded|throttl' | head -3)"
        echo "  ⏸️  STOPPING — fix the rate limit issue and restart the script"

        # Write error report so OpenClaw can notify Zack
        cat > "$REPORT_DIR/rate-limit-error.md" << RLERR
# ⚠️ Meta-Loop Rate Limited

**Time:** $(date)
**Step:** $desc
**Iteration:** ${outer_i:-unknown}
**Retries exhausted:** $MAX_RATE_LIMIT_RETRIES attempts with backoff

**Error output:**
\`\`\`
$(echo "$LAST_OUTPUT" | grep -iE 'rate.?limit|429|quota|overloaded|throttl|error' | head -10)
\`\`\`

**Action needed:** Check API quotas/billing, then restart: \`./ralph-meta-loop.sh\`
RLERR
        echo "rate-limit" > "$SIGNAL_DIR/.pending-review"
        return 1
      fi

      echo "  ⚠️  Rate limited on $desc (attempt $retry/$MAX_RATE_LIMIT_RETRIES)"
      echo "  Backing off for ${backoff}s..."
      sleep $backoff
      backoff=$((backoff * 2))
    else
      return 0
    fi
  done
}

# Initialize state file if it doesn't exist
if [ ! -f "$STATE_FILE" ]; then
  cat > "$STATE_FILE" << 'EOF'
# Meta-Loop State Log

Tracks outer loop decisions, inner loop results, review panel feedback, and anchor gate deltas.

## Iteration Log

EOF
fi

echo "========================================================"
echo "  Meta-Loop v2: Opus 4.6 + Codex 5.3 + Review Panel"
echo "  Outer iterations: $MAX_OUTER"
echo "  Inner iterations per outer: $MAX_INNER"
echo "  Repo: $REPO_DIR"
echo "  Started: $(date)"
echo "========================================================"

for outer_i in $(seq 1 $MAX_OUTER); do
  OUTER_TIMESTAMP=$(date +%Y%m%d-%H%M%S)

  echo ""
  echo "================================================================"
  echo "  OUTER LOOP — Iteration $outer_i of $MAX_OUTER — $(date)"
  echo "================================================================"

  cd "$REPO_DIR"

  # Check for human stop signal
  if [ -f "$SIGNAL_DIR/.human-stop" ]; then
    echo "  🛑 Human stop signal found — exiting"
    rm -f "$SIGNAL_DIR/.human-stop"
    break
  fi

  # ─── STEP 1: Codex gathers context ───
  echo "  >>> Step 1: Codex gathering context..."
  run_with_backoff "Step 1: Codex context gathering" codex exec --dangerously-bypass-approvals-and-sandbox \
    "Read and output the FULL contents of these files, separated by ===FILE: <path>=== headers. Also run the listed commands and include their output. No commentary — just file contents and command output.

Files:
1. docs/META_LOOP_STATE.md
2. docs/realism_scorecard/artifacts/anchor_gate/anchor_gate_summary.md
3. docs/meta_loop/META_LOOP_DESIGN.md (only the 'Project Mission' and 'Allowed Actions' sections)

Commands (include output after ===COMMAND: <cmd>=== header):
1. git log --oneline -10
2. ls docs/realism_scorecard/artifacts/structure_gap/ 2>/dev/null || echo 'no artifacts yet'
3. ls -t docs/meta_loop/logs/inner-*.log 2>/dev/null | head -1 | xargs tail -30 2>/dev/null || echo 'no inner logs yet'
4. ls -t docs/meta_loop/logs/review-panel-*.md 2>/dev/null | head -1 | xargs cat 2>/dev/null || echo 'no review panel feedback yet'
5. ls -t docs/meta_loop/reports/cycle-*-reviews.md 2>/dev/null | head -1 | xargs cat 2>/dev/null || echo 'no review panel results yet'" || { echo "  💀 Aborting iteration due to rate limit"; break; }
  context="$LAST_OUTPUT"

  echo "$context" > "$LOG_DIR/outer-${outer_i}-context-${OUTER_TIMESTAMP}.txt"
  echo "  Context gathered ($(echo "$context" | wc -c | tr -d ' ') bytes)"

  # ─── STEP 2: Opus strategic thinking ───
  echo "  >>> Step 2: Opus 4.6 strategic reasoning..."
  OUTER_PROMPT=$(cat "$OUTER_PROMPT_FILE")

  FULL_OUTER_PROMPT="$OUTER_PROMPT

--- BEGIN CURRENT STATE (gathered by Codex from repo) ---
$context
--- END CURRENT STATE ---

This is outer loop iteration $outer_i. Based on the above state, select your next action and produce the full spec.
Write the complete spec content in your response (it will be saved to a file by Codex in the next step).
End with the required OUTER_STATUS footer."

  run_with_backoff "Step 2: Opus strategic reasoning" bash -c "echo \"\$FULL_OUTER_PROMPT\" | claude -p --model claude-opus-4-6" || { echo "  💀 Aborting iteration due to rate limit"; break; }
  opus_output="$LAST_OUTPUT"

  echo "$opus_output" > "$LOG_DIR/outer-${outer_i}-opus-${OUTER_TIMESTAMP}.txt"
  echo "$opus_output" | tail -10
  echo ""

  # Extract status fields
  outer_status=$(echo "$opus_output" | grep 'OUTER_STATUS:' | head -1 | sed 's/.*OUTER_STATUS: *//')
  action=$(echo "$opus_output" | grep '^ACTION:' | head -1 | sed 's/ACTION: *//')
  spec_ref=$(echo "$opus_output" | grep 'INNER_LOOP_SPEC:' | head -1 | sed 's/.*INNER_LOOP_SPEC: *//')
  theory=$(echo "$opus_output" | grep '^THEORY:' | head -1 | sed 's/THEORY: *//')
  metrics_targeted=$(echo "$opus_output" | grep 'METRICS_TARGETED:' | head -1 | sed 's/.*METRICS_TARGETED: *//')

  echo "  Decision: $action"
  echo "  Spec: $spec_ref"
  echo "  Theory: $theory"
  echo "  Status: $outer_status"

  if [ "$outer_status" = "COMPLETE" ]; then
    echo "  🎉 OUTER LOOP COMPLETE after $outer_i iterations!"
    break
  elif [ "$outer_status" = "BLOCKED" ]; then
    echo "  🚫 OUTER LOOP BLOCKED"
    # Still generate report so human can unblock
  fi

  # ─── STEP 3: Codex saves spec and updates state ───
  echo "  >>> Step 3: Codex saving spec and state..."
  run_with_backoff "Step 3: Codex saving spec" codex exec --dangerously-bypass-approvals-and-sandbox \
    "The strategic layer (Claude Opus 4.6) produced the following output for meta-loop iteration $outer_i.

Your tasks:
1. Extract the spec content from the output and write it to: $spec_ref
   (Create parent directories if needed)
2. Append a summary entry to docs/META_LOOP_STATE.md for iteration $outer_i
3. git add and commit with message: 'meta-loop outer $outer_i: $action'
4. git push

Opus output:
$opus_output" || { echo "  💀 Aborting iteration due to rate limit"; break; }
  echo "$LAST_OUTPUT" > "$LOG_DIR/outer-${outer_i}-save-${OUTER_TIMESTAMP}.log"

  echo "  Spec saved and committed"

  if [ "$outer_status" = "BLOCKED" ]; then
    echo "  Skipping inner loop (BLOCKED)"
    inner_final_status="BLOCKED"
    inner_last_output="BLOCKED by outer loop"
    inner_files="N/A"
    inner_self_review="N/A"
    anchor_before="N/A"
    anchor_after="N/A"
    improvement="N/A"
    last_commit="N/A"
    eval_output="Outer loop BLOCKED — awaiting human input"
  else
    # ─── STEP 4: Inner loop (Codex executes the spec) ───
    echo ""
    echo "  >>> Step 4: Inner loop (Codex 5.3, up to $MAX_INNER iterations)..."

    INNER_PROMPT=$(sed "s|\[SPEC_PATH will be injected\]|$spec_ref|" "$INNER_PROMPT_FILE")

    inner_final_status="UNKNOWN"
    inner_last_output=""

    for inner_i in $(seq 1 $MAX_INNER); do
      INNER_TIMESTAMP=$(date +%Y%m%d-%H%M%S)
      INNER_LOG="$LOG_DIR/inner-${outer_i}.${inner_i}-${INNER_TIMESTAMP}.log"

      echo "    --- Inner $inner_i/$MAX_INNER — $(date) ---"

      cd "$REPO_DIR"
      run_with_backoff "Inner loop $inner_i" codex exec --dangerously-bypass-approvals-and-sandbox "$INNER_PROMPT" || { echo "  💀 Inner loop aborted due to rate limit"; inner_final_status="RATE_LIMITED"; break; }
      inner_result="$LAST_OUTPUT"
      echo "$inner_result" > "$INNER_LOG"
      echo "$inner_result" | tail -12
      inner_last_output="$inner_result"

      inner_status=$(echo "$inner_result" | grep 'INNER_STATUS:' | head -1 | sed 's/.*INNER_STATUS: *//')
      inner_final_status="$inner_status"

      if [ "$inner_status" = "COMPLETE" ]; then
        echo "    ✅ Inner loop COMPLETE"
        break
      elif [ "$inner_status" = "BLOCKED" ]; then
        echo "    🚫 Inner loop BLOCKED"
        break
      else
        echo "    ↻ Continuing..."
        sleep 10
      fi
    done

    # Extract inner loop metrics
    inner_files=$(echo "$inner_last_output" | grep 'FILES_CHANGED:' | head -1 | sed 's/.*FILES_CHANGED: *//')
    inner_self_review=$(echo "$inner_last_output" | grep 'SELF_REVIEW:' | head -1 | sed 's/.*SELF_REVIEW: *//')
    anchor_before=$(echo "$inner_last_output" | grep 'ANCHOR_GATE_BEFORE:' | head -1 | sed 's/.*ANCHOR_GATE_BEFORE: *//')
    anchor_after=$(echo "$inner_last_output" | grep 'ANCHOR_GATE_AFTER:' | head -1 | sed 's/.*ANCHOR_GATE_AFTER: *//')
    improvement=$(echo "$inner_last_output" | grep 'IMPROVEMENT:' | head -1 | sed 's/.*IMPROVEMENT: *//')
    last_commit=$(echo "$inner_last_output" | grep 'LAST_COMMIT:' | head -1 | sed 's/.*LAST_COMMIT: *//')

    # ─── STEP 5: Opus evaluates results ───
    echo ""
    echo "  >>> Step 5: Opus evaluating results..."

    run_with_backoff "Step 5a: Codex gathering eval context" codex exec --dangerously-bypass-approvals-and-sandbox \
      "Output full contents with ===FILE=== headers:
1. $spec_ref
2. docs/realism_scorecard/artifacts/anchor_gate/anchor_gate_summary.md
3. Run: git log --oneline -5" || { echo "  ⚠️ Eval context gather failed, using fallback"; LAST_OUTPUT="eval context unavailable"; }
    eval_context="$LAST_OUTPUT"

    run_with_backoff "Step 5b: Opus evaluation" bash -c "echo \"You are evaluating meta-loop iteration $outer_i (action: $action).

$eval_context

Write a concise evaluation (10-15 lines):
- Did the action achieve its success criteria?
- Which anchor metrics improved/worsened/unchanged?
- Should we continue this direction, pivot, or is there a blocker?
- What should iteration $((outer_i+1)) focus on?
- Rate confidence: HIGH/MEDIUM/LOW that we're making real progress.\" | claude -p --model claude-opus-4-6" || { echo "  ⚠️ Opus eval failed, continuing with partial results"; LAST_OUTPUT="Evaluation unavailable due to rate limit"; }
    eval_output="$LAST_OUTPUT"

    echo "$eval_output" | tee "$LOG_DIR/outer-${outer_i}-eval-${OUTER_TIMESTAMP}.txt"

    # Codex appends evaluation to state file
    run_with_backoff "Step 5c: Codex saving evaluation" codex exec --dangerously-bypass-approvals-and-sandbox \
      "Append this evaluation to docs/META_LOOP_STATE.md under '### Iteration $outer_i Evaluation', then commit 'meta-loop eval $outer_i' and push:

$eval_output" || echo "  ⚠️ Eval save failed, continuing"
    echo "$LAST_OUTPUT" > "$LOG_DIR/outer-${outer_i}-eval-save.log"
  fi

  # ─── STEP 6: Write report for OpenClaw (review panel + human delivery) ───
  echo ""
  echo "  >>> Step 6: Writing cycle report for review panel + human delivery..."

  REPORT_FILE="$REPORT_DIR/cycle-${outer_i}-context.md"

  cat > "$REPORT_FILE" << REPORT_EOF
# Meta-Loop Cycle $outer_i Context

**Date:** $(date)
**Iteration:** $outer_i
**Action:** $action
**Theory:** $theory
**Metrics Targeted:** $metrics_targeted

## Inner Loop Results
- **Status:** $inner_final_status
- **Anchor gate before:** $anchor_before
- **Anchor gate after:** $anchor_after
- **Improvement:** $improvement
- **Self-review:** $inner_self_review
- **Last commit:** $last_commit
- **Files changed:** $inner_files

## Opus Evaluation
$eval_output

## Spec
$(cat "$spec_ref" 2>/dev/null || echo "Spec not found at $spec_ref")

## Anchor Gate Summary
$(cat docs/realism_scorecard/artifacts/anchor_gate/anchor_gate_summary.md 2>/dev/null || echo "Not found")
REPORT_EOF

  # Signal to OpenClaw that a report needs review panel + human delivery
  echo "$outer_i" > "$SIGNAL_DIR/.pending-review"
  
  cd "$REPO_DIR"
  git add "$REPORT_FILE" "$SIGNAL_DIR/.pending-review" 2>/dev/null
  git commit -m "meta-loop cycle $outer_i: report ready for review" --allow-empty 2>/dev/null
  git push 2>/dev/null

  echo "  📋 Report written and flagged for OpenClaw pickup"

  # ─── STEP 7: Wait for human acknowledgment (early phase) ───
  if [ "$outer_i" -le 10 ]; then
    echo ""
    echo "  ⏸️  PAUSED — Waiting for review panel + human input (iteration $outer_i ≤ 10)"
    echo "  Report: $REPORT_FILE"
    echo "  To continue: touch $SIGNAL_DIR/.human-ack"
    echo "  To stop: touch $SIGNAL_DIR/.human-stop"

    # Wait for acknowledgment (check every 60s, timeout after 24h)
    wait_count=0
    while [ ! -f "$SIGNAL_DIR/.human-ack" ] && [ ! -f "$SIGNAL_DIR/.human-stop" ]; do
      sleep 60
      wait_count=$((wait_count + 1))
      if [ $wait_count -ge 1440 ]; then
        echo "  ⏰ Timed out waiting for input after 24h"
        break
      fi
      # Print a dot every 5 minutes
      if [ $((wait_count % 5)) -eq 0 ]; then
        echo "  ... still waiting ($((wait_count)) min)"
      fi
    done

    if [ -f "$SIGNAL_DIR/.human-stop" ]; then
      echo "  🛑 Human requested stop"
      rm -f "$SIGNAL_DIR/.human-stop"
      break
    fi

    rm -f "$SIGNAL_DIR/.human-ack"
    rm -f "$SIGNAL_DIR/.pending-review"
    echo "  ▶️  Acknowledged — continuing to next iteration"
  else
    # Later phase: don't wait, but still write reports
    echo "  ▶️  Late phase (iteration $outer_i > 10) — continuing without waiting"
    sleep 15
  fi

  if [ "$outer_status" = "BLOCKED" ]; then
    echo "  🚫 Outer loop was BLOCKED — stopping"
    break
  fi

  echo ""
  echo "  ✅ Outer iteration $outer_i complete"
  sleep 10
done

echo ""
echo "========================================================"
echo "  Meta-Loop finished at $(date)"
echo "  Outer iterations completed: ${outer_i:-0}"
echo "  Logs: $LOG_DIR"
echo "  Reports: $REPORT_DIR"
echo "  State: $STATE_FILE"
echo "========================================================"
