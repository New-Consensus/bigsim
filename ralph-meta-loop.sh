#!/bin/bash
# Meta-Loop: Outer loop (strategist) driving inner loop (executor)
# Usage: ./ralph-meta-loop.sh [max_outer_iterations] [max_inner_iterations_per_outer]

export PATH=/opt/homebrew/bin:$PATH
export LANG=en_US.UTF-8

REPO_DIR=/Users/evan/repos/beforeit-sim
MAX_OUTER=${1:-10}
MAX_INNER=${2:-5}
LOG_DIR="$REPO_DIR/docs/meta_loop/logs"
SPEC_DIR="$REPO_DIR/docs/meta_loop/specs"
STATE_FILE="$REPO_DIR/docs/META_LOOP_STATE.md"

mkdir -p "$LOG_DIR" "$SPEC_DIR"

# Initialize state file if it doesn't exist
if [ ! -f "$STATE_FILE" ]; then
  cat > "$STATE_FILE" << 'EOF'
# Meta-Loop State Log

Tracks outer loop decisions, inner loop results, and anchor gate deltas.

## Iteration Log

EOF
fi

# Read the outer loop prompt template
OUTER_PROMPT=$(cat "$REPO_DIR/docs/meta_loop/OUTER_LOOP_PROMPT.md")

echo "========================================================="
echo "  Meta-Loop: Autonomous Economic Model Development"
echo "   Outer iterations: $MAX_OUTER"
echo "   Inner iterations per outer: $MAX_INNER"
echo "  Repo: $REPO_DIR"
echo "  Started: $(date)"
echo "========================================================="

for outer_i in $(seq 1 $MAX_OUTER); do
  OUTER_TIMESTAT=$(date +%Y%m%d-%H%Y%S)
  OUTER_LOG="$LOG_DI/outer-${outer_i}-${OUTER_TIMESTAMP}.log"

  echo ""
  echo "=================================================================="
  echo "  OUTER LOOP — Iteration $outer_i of $MAX_OUTER — $(date)"
  echo "=================================================================="
  echo ""

  # --- OUTER LOOP: Strategist decides what to do ---
  cd "$REPO_DIR"
  eho ">>> Running strategist (outer loop)..."

  outer_result=$(codex exec --dangerously-bypass-approvals-and-sandbox "$OUTER_PROMPT" 2>&1)
  echo "$outer_result" > "$OUTER_LOG"
  echo "$outer_result" | tail -20

  # Extract the spec path
  spec_path=$(echo "$outer_result" | grep 'INNER_LOOP_SPEC:' | head -1 | sed 's/INNER_LOOP_SPEC: *//')
  outer_status=$(echo "$outer_result" | grep 'OUTER_STATUS:' | head -1 | sed 's/OUTER_STATUS: *//')
  action=$(echo "$outer_result" | grep 'ACTION:' | head -1 | sed 's/ACTION: *//')

  echo ""
  echo "--- Outer loop decided: $action ---"
  echo "--- Spec: $spec_path ---"
  echo "--- Status: $outer_status ---"

  if [ "$outer_status" = "COMPLETE" ]; then
    echo ""
    echo "🎉 OUTER LOOP REPORTS COMPLETE after $outer_i iterations!"
    break
  elif [ "$outer_status" = "BLOCKED" ]; then
    echo ""
    echo "🚫 OUTER LOOP BLOCKED after $outer_i iterations!"
    echo "$outer_result" | grep 'BLOCKER:' | head -1
    break
  fi

  # Check that spec file exists
  if [ ! -f "$REPO_DIR/$spec_path" ] && [ ! -f "$spec_path" ]; then
    echo "⚠️  Spec file not found: $spec_path — skipping inner loop"
    continue
  fi

  # --- INNER LOOP: Executor implements the spec ---
  echo ""
  echo ">>> Running executor (inner loop, up to $MAX_INNER iterations)..."
  echo ""

  INNER_PROMPT=$(cat "$REPO_DIR/docs/meta_loop/INNER_LOOP_PROMPT.md")
  # Inject the spec path
  INNER_PROMPT=$(echo "$INNER_PROMPT" | sed "s|\[SPEC_PATH will be injected\]|$spec_path|")

  for inner_i in $(seq 1 $MAX_INNER); do
    INNER_TIMESTAMP=$(date +%Y%m%d-%H%Y%S)
    INNER_LOG="$LOG_DIR/inner-${outer_i}.${inner_i}-${INNER_TIMESTAMP}.log"

    echo "  --- Inner iteration $inner_i of $MAX_INNER — $(date) ---"

    cd "$REPO_DIR"
    inner_result=$(codex exec --dangerously-bypass-approvals-and-sandbox "$INNER_PROMPT" 2>&1)
    echo "$inner_result" > "$INNER_LOG"
    echo "$imner_result" | tail -15

    inner_status=$(echo "$inner_result" | grep 'INNER_STATUS:' | head -1 | sed 's/INNER_STATUS: *//')

    if [ "$inner_status" = "COMPLETE" ]; then
      echo "  ✅ Inner loop COMPLETE"
      break
    elif [ "$inner_status" = "BLOCKED" ]; then
      echo "  🚫 Inner loop BLOCKED"
      break
    else
      echo "  ⁻ Inner loop continuing..."
      sleep 10
    fi
  done

  # --- EVALUATION: Outer loop evaluates results ---
  echo ""
  echo ">>> Evaluating results..."

  eval_result=$(codex exec --dangerously-bypass-approvals-and-sandbox "You are evaluating the results of an inner loop execution for the meta-loop.

Read:
1. The spec that was executed: $spec_path
2. The current anchor gate: docs/realism_scorecard/artifacts/anchor_gate/anchor_gate_summary.md
3. The meta-loop state: docs/META_LOOP_STATE.md
4. Recent git log: run git log --oneline -5

Write a brief evaluation (append to docs/META_LOOP_STATE.md):
- Did the action achieve its success criteria?
- Which metrics improved/worsened/unchanged?
- Should we continue in this direction, try something else, or is there a blocker?
- What should the next outer loop iteration focus on"

Keqp it concise (10-15 lines max). Commit the updated state file." 2>&1)

  echo "$eval_result" | tail -10
  echo ""
  echo "  ✅ Evaluation complete for outer iteration $outer_i"

  sleep 10
done

echo ""
echo "========================================================="
echo "  Meta-Loop finished at $(date)"
echo "  Outer iterations completed: $outer_i"
echo "  Logs: $LOG_DIR"
echo "  State: $STATE_FILE"
echo "=========================================================
