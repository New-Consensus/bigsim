#!/bin/bash
# Meta-Loop: Opus (strategist) driving Codex (executor)
# Usage: ./ralph-meta-loop.sh [max_outer_iterations] [max_inner_iterations_per_outer]
#
# Outer loop: Claude Opus 4.6 — strategic reasoning, action selection
# Inner loop: Codex 5.3 — code implementation, testing, validation
#
# Requires: ANTHROPIC_API_KEY env var (for Opus API calls)
#           codex CLI (for inner loop execution)

set -euo pipefail
export PATH=/opt/homebrew/bin:$PATH
export LANG=en_US.UTF-8

REPO_DIR=/Users/evan/repos/beforeit-sim
MAX_OUTER=${1:-10}
MAX_INNER=${2:-5}
LOG_DIR="$REPO_DIR/docs/meta_loop/logs"
SPEC_DIR="$REPO_DIR/docs/meta_loop/specs"
STATE_FILE="$REPO_DIR/docs/META_LOOP_STATE.md"
OUTER_PROMPT_FILE="$REPO_DIR/docs/meta_loop/OUTER_LOOP_PROMPT.md"
INNER_PROMPT_FILE="$REPO_DIR/docs/meta_loop/INNER_LOOP_PROMPT.md"

mkdir -p "$LOG_DIR" "$SPEC_DIR"

# Check for API key
if [ -z "${ANTHROPIC_API_KEY:-}" ]; then
  echo "ERROR: ANTHROPIC_API_KEY not set"
  exit 1
fi

# Initialize state file if it doesn't exist
if [ ! -f "$STATE_FILE" ]; then
  cat > "$STATE_FILE" << 'EOF'
# Meta-Loop State Log

Tracks outer loop decisions, inner loop results, and anchor gate deltas.

## Iteration Log

EOF
fi

# Helper: call Opus API
call_opus() {
  local prompt="$1"
  local max_tokens="${2:-16000}"
  curl -s https://api.anthropic.com/v1/messages \
    -H "x-api-key: $ANTHROPIC_API_KEY" \
    -H "content-type: application/json" \
    -H "anthropic-version: 2023-06-01" \
    -d "{
      \"model\": \"claude-opus-4-6\",
      \"max_tokens\": $max_tokens,
      \"thinking\": {\"type\": \"enabled\", \"budget_tokens\": 10000},
      \"messages\": [{\"role\": \"user\", \"content\": $(echo "$prompt" | python3 -c 'import json,sys; print(json.dumps(sys.stdin.read()))')}]
    }" 2>&1 | python3 -c 'import json,sys; r=json.load(sys.stdin); blocks=r.get("content",[]); print("\n".join(b.get("text","") for b in blocks if b.get("type")=="text"))'
}

echo "========================================================"
echo "  Meta-Loop: Opus (strategist) + Codex (executor)"
echo "  Outer iterations: $MAX_OUTER (Opus 4.6)"
echo "  Inner iterations per outer: $MAX_INNER (Codex 5.3)"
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

  # ─── STEP 1: Codex gathers context (it can read repo files) ───
  echo "  >>> Step 1: Codex gathering context..."
  context=$(codex exec --dangerously-bypass-approvals-and-sandbox \
    "Read and output the FULL contents of these files, separated by ===FILE: <path>=== headers. Also run the listed commands and include their output. No commentary — just file contents and command output.

Files:
1. docs/META_LOOP_STATE.md
2. docs/realism_scorecard/artifacts/anchor_gate/anchor_gate_summary.md
3. docs/meta_loop/META_LOOP_DESIGN.md (only the 'Project Mission' and 'Allowed Actions' sections)

Commands (include output):
1. git log --oneline -10
2. ls docs/realism_scorecard/artifacts/structure_gap/ 2>/dev/null || echo 'no artifacts yet'
3. ls -t docs/meta_loop/logs/inner-*.log 2>/dev/null | head -1 | xargs tail -30 2>/dev/null || echo 'no inner logs yet'" 2>&1)

  echo "$context" > "$LOG_DIR/outer-${outer_i}-context-${OUTER_TIMESTAMP}.txt"
  echo "  Context gathered ($(echo "$context" | wc -c | tr -d ' ') bytes)"

  # ─── STEP 2: Opus does strategic thinking ───
  echo "  >>> Step 2: Opus strategic reasoning..."
  OUTER_PROMPT=$(cat "$OUTER_PROMPT_FILE")

  opus_output=$(call_opus "$OUTER_PROMPT

--- BEGIN CURRENT STATE (gathered by Codex from repo) ---
$context
--- END CURRENT STATE ---

This is outer loop iteration $outer_i. Based on the above state, select your next action and produce the full spec.
Write the complete spec content in your response (it will be saved to a file by Codex in the next step).
End with the required OUTER_STATUS footer.")

  echo "$opus_output" > "$LOG_DIR/outer-${outer_i}-opus-${OUTER_TIMESTAMP}.txt"
  echo "$opus_output" | tail -10
  echo ""

  # Extract status
  outer_status=$(echo "$opus_output" | grep 'OUTER_STATUS:' | head -1 | sed 's/.*OUTER_STATUS: *//')
  action=$(echo "$opus_output" | grep '^ACTION:' | head -1 | sed 's/ACTION: *//')
  spec_ref=$(echo "$opus_output" | grep 'INNER_LOOP_SPEC:' | head -1 | sed 's/.*INNER_LOOP_SPEC: *//')

  echo "  Decision: $action"
  echo "  Spec: $spec_ref"
  echo "  Status: $outer_status"

  if [ "$outer_status" = "COMPLETE" ]; then
    echo "  🎉 OUTER LOOP COMPLETE after $outer_i iterations!"
    break
  elif [ "$outer_status" = "BLOCKED" ]; then
    echo "  🚫 OUTER LOOP BLOCKED"
    break
  fi

  # ─── STEP 3: Codex saves the spec file and updates state ───
  echo "  >>> Step 3: Codex saving spec and state..."
  codex exec --dangerously-bypass-approvals-and-sandbox \
    "The strategic layer (Claude Opus 4.6) produced the following output for meta-loop iteration $outer_i.

Your tasks:
1. Extract the spec content from the output and write it to: $spec_ref
   (Create parent directories if needed)
2. Append a summary entry to docs/META_LOOP_STATE.md for iteration $outer_i
3. git add and commit with message: 'meta-loop outer $outer_i: $action'
4. git push

Opus output:
$opus_output" > "$LOG_DIR/outer-${outer_i}-save-${OUTER_TIMESTAMP}.log" 2>&1

  # ─── STEP 4: Inner loop (Codex executes the spec) ───
  echo ""
  echo "  >>> Step 4: Inner loop (Codex executor, up to $MAX_INNER iterations)..."

  INNER_PROMPT=$(cat "$INNER_PROMPT_FILE" | sed "s|\[SPEC_PATH will be injected\]|$spec_ref|")

  for inner_i in $(seq 1 $MAX_INNER); do
    INNER_TIMESTAMP=$(date +%Y%m%d-%H%M%S)
    INNER_LOG="$LOG_DIR/inner-${outer_i}.${inner_i}-${INNER_TIMESTAMP}.log"

    echo "    --- Inner $inner_i/$MAX_INNER — $(date) ---"

    cd "$REPO_DIR"
    inner_result=$(codex exec --dangerously-bypass-approvals-and-sandbox "$INNER_PROMPT" 2>&1)
    echo "$inner_result" > "$INNER_LOG"
    echo "$inner_result" | tail -12

    inner_status=$(echo "$inner_result" | grep 'INNER_STATUS:' | head -1 | sed 's/.*INNER_STATUS: *//')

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

  # ─── STEP 5: Opus evaluates results ───
  echo ""
  echo "  >>> Step 5: Opus evaluating results..."

  eval_context=$(codex exec --dangerously-bypass-approvals-and-sandbox \
    "Output full contents with ===FILE=== headers:
1. $spec_ref
2. docs/realism_scorecard/artifacts/anchor_gate/anchor_gate_summary.md
3. git log --oneline -5 (run command)" 2>&1)

  eval_output=$(call_opus "You are evaluating meta-loop iteration $outer_i (action: $action).

$eval_context

Write a concise evaluation (10-15 lines):
- Did the action achieve its success criteria?
- Which anchor metrics improved/worsened/unchanged?
- Should we continue this direction, pivot, or is there a blocker?
- What should iteration $((outer_i+1)) focus on?
- Rate confidence: HIGH/MEDIUM/LOW that we're making real progress." 4000)

  echo "$eval_output" | tee "$LOG_DIR/outer-${outer_i}-eval-${OUTER_TIMESTAMP}.txt"

  # Have Codex append evaluation to state file
  codex exec --dangerously-bypass-approvals-and-sandbox \
    "Append this evaluation to docs/META_LOOP_STATE.md under a new section '### Iteration $outer_i Evaluation', then commit with message 'meta-loop eval $outer_i' and push:

$eval_output" > "$LOG_DIR/outer-${outer_i}-eval-save.log" 2>&1

  echo ""
  echo "  ✅ Outer iteration $outer_i complete"
  sleep 10
done

echo ""
echo "========================================================"
echo "  Meta-Loop finished at $(date)"
echo "  Outer iterations completed: ${outer_i:-0}"
echo "  Logs: $LOG_DIR"
echo "  State: $STATE_FILE"
echo "========================================================"
