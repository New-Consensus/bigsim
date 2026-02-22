#!/bin/bash
# Ralph Loop for Codex — CrashLab Simulator
# Usage: ./ralph-loop.sh [max_iterations]
# Run inside tmux on the mini: tmux new -s ralph

export PATH=/opt/homebrew/bin:$PATH
REPO_DIR=/Users/evan/repos/beforeit-sim
MAX_ITERATIONS=${1:-20}
LOG_DIR="$REPO_DIR/docs/ralph-logs"
mkdir -p "$LOG_DIR"

PROMPT='Continue execution in /Users/evan/repos/beforeit-sim using a bounded-pass workflow.

Primary goal:
- Progress the active plan at /Users/evan/repos/beforeit-sim/docs/ANCHOR_CALIBRATION_PASS_PLAN.md.
- It is explicitly OK to stop at natural boundaries and resume in a fresh run.
- Do whatever analysis is needed for correctness before editing.

Run-start requirements (every run):
1. Re-read:
   - /Users/evan/repos/beforeit-sim/AGENTS.md
   - /Users/evan/repos/beforeit-sim/docs/ANCHOR_CALIBRATION_PASS_PLAN.md
   - /Users/evan/repos/beforeit-sim/docs/HISTORICAL_REALISM_LONG_TERM_PLAN.md
   - /Users/evan/repos/beforeit-sim/docs/realism_scorecard/ANCHOR_GAP_REPORT.md
   - /Users/evan/repos/beforeit-sim/docs/realism_scorecard/data/anchor_metrics.yaml
   - /Users/evan/repos/beforeit-sim/docs/realism_scorecard/data/seed_batch_policy.yaml
   - /Users/evan/repos/beforeit-sim/scripts/realism_scorecard/evaluate_anchor_gate.jl
   - /Users/evan/repos/beforeit-sim/docs/realism_scorecard/artifacts/anchor_gate/anchor_gate_summary.md
2. Check repo state: `git status --short --branch`.
3. Trust on-disk files over prior chat memory if anything differs.

Execution policy:
- Pick the first unchecked plan task (or latest explicit "Next task") and complete one logical chunk.
- Prefer small, reliable increments over long uninterrupted execution.
- Keep scope aligned to the current plan phase/task.
- Validate relevant changes before stopping.
- Update the session log in /Users/evan/repos/beforeit-sim/docs/ANCHOR_CALIBRATION_PASS_PLAN.md with exact commands/results.
- Refresh anchor artifacts when relevant:
  - /Users/evan/repos/beforeit-sim/docs/realism_scorecard/artifacts/anchor_gate/anchor_gate_results.json
  - /Users/evan/repos/beforeit-sim/docs/realism_scorecard/artifacts/anchor_gate/anchor_gate_results.csv
  - /Users/evan/repos/beforeit-sim/docs/realism_scorecard/artifacts/anchor_gate/anchor_gate_summary.md
- Commit logical chunks; push every 2-3 commits.

Validation commands (run as needed for touched scope; run full set when required by plan):
1. julia --project=. scripts/realism_scorecard/fetch_historical_series.jl --strict
2. julia --project=. scripts/realism_scorecard/build_scorecard_snapshot.jl --strict
3. julia --project=. scripts/realism_scorecard/evaluate_anchor_gate.jl --strict
4. julia --project=. test/test_registry_sync.jl
5. julia --project=. test/test_registry_schema.jl
6. julia --project=. test/test_registry_invariants.jl
7. julia --project=. test/test_registry_directionality.jl
8. julia --project=. test/test_runtime_parameters.jl
9. julia --project=. test/test_baseline_regression.jl
10. CHECK=1 julia --project=. scripts/generate_parameter_reference.jl
11. CHECK=1 julia --project=. scripts/registry/generate_registry_docs.jl
12. scripts/ci/check_generated_docs.sh

Stopping policy (fresh-context friendly):
- You may stop after a coherent checkpoint when:
  - useful progress is made,
  - validations for that chunk are done,
  - next task is explicit.
- Do NOT force long runs just to finish everything in one pass.

Output footer (required for automation):
LOOP_STATUS: CONTINUE | COMPLETE | BLOCKED
LOOP_SUMMARY: <short summary>
NEXT_TASK: <exact next task or none>
CHANGED_FILES: <paths or none>
COMMAND_RESULTS: <pass/fail summary>
LAST_COMMIT: <hash or none>
PUSH_STATUS: <pushed / not pushed>
BLOCKER: <none or exact blocker>'

echo "========================================"
echo "Ralph Loop — CrashLab Simulator"
echo "Max iterations: $MAX_ITERATIONS"
echo "Repo: $REPO_DIR"
echo "Started: $(date)"
echo "========================================"

for i in $(seq 1 $MAX_ITERATIONS); do
  TIMESTAMP=$(date +%Y%m%d-%H%M%S)
  LOG_FILE="$LOG_DIR/iteration-${i}-${TIMESTAMP}.log"
  
  echo ""
  echo "=== Iteration $i of $MAX_ITERATIONS — $(date) ==="
  echo ""
  
  # Run codex exec
  cd "$REPO_DIR"
  result=$(codex exec --dangerously-bypass-approvals-and-sandbox "$PROMPT" 2>&1)
  
  # Save full output to log
  echo "$result" > "$LOG_FILE"
  
  # Print summary
  echo "$result" | tail -20
  echo ""
  echo "--- Full log: $LOG_FILE ---"
  
  # Check loop status
  status=$(echo "$result" | grep -o 'LOOP_STATUS: [A-Z]*' | head -1 | cut -d' ' -f2)
  
  if [ "$status" = "COMPLETE" ]; then
    echo ""
    echo "🎉 ALL TASKS COMPLETE after $i iterations!"
    echo "Finished: $(date)"
    break
  elif [ "$status" = "BLOCKED" ]; then
    blocker=$(echo "$result" | grep 'BLOCKER:' | head -1)
    echo ""
    echo "🚫 BLOCKED after $i iterations!"
    echo "$blocker"
    echo "Stopped: $(date)"
    break
  else
    echo "✅ Iteration $i complete — continuing..."
    sleep 10  # brief pause between iterations
  fi
done

echo ""
echo "========================================"
echo "Ralph Loop finished at $(date)"
echo "Total iterations: $i"
echo "Logs: $LOG_DIR"
echo "========================================"
