#!/bin/bash
# Ralph Loop Phase 5 — Structure Gap Diagnosis
# Usage: ./ralph-loop-phase5.sh [max_iterations]

export PATH=/opt/homebrew/bin:$PATH
REPO_DIR=/Users/evan/repos/beforeit-sim
MAX_ITERATIONS=${1:-30}
LOG_DIR="$REPO_DIR/docs/ralph-logs/phase5"
mkdir -p "$LOG_DIR"

PROMPT='Execute the Structure Gap Diagnosis Plan (Phase 5) in /Users/evan/repos/beforeit-sim.

This is DIAGNOSTIC ONLY. Do NOT attempt parameter tuning or structure fixes. The goal is to understand WHY the model fails, not to fix it yet.

Primary plan: /Users/evan/repos/beforeit-sim/docs/STRUCTURE_GAP_DIAGNOSIS_PLAN.md

Run-start requirements (every run):
1. Re-read:
   - /Users/evan/repos/beforeit-sim/AGENTS.md
   - /Users/evan/repos/beforeit-sim/docs/STRUCTURE_GAP_DIAGNOSIS_PLAN.md
   - /Users/evan/repos/beforeit-sim/docs/PHASE_2_EVALUATION_REPORT.md
   - /Users/evan/repos/beforeit-sim/docs/realism_scorecard/artifacts/anchor_gate/anchor_gate_summary.md
2. Check repo state: `git status --short --branch`.
3. Trust on-disk files over prior chat memory if anything differs.
4. Resume from the first incomplete gap or task in the plan.

Execution policy:
- Follow the per-gap diagnostic contract in the plan exactly.
- Generate instrumentation scripts, run diagnostic batches, produce evidence artifacts.
- Use calibration tier: 20000 households, 920 firms, seeds 42,123,456,789,101112.
- Classify each gap as: parameter-limited, rule-limited, or structure-limited.
- NEVER modify parameters.yaml to "fix" things — only temporary diagnostic perturbations that get reverted.
- Commit evidence artifacts and plan updates; push every 2-3 commits.
- Prefer small, reliable increments over long uninterrupted execution.

Validation commands (run as needed):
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

Stopping policy:
- Stop after completing one diagnostic bundle or evidence artifact set.
- Do NOT force long runs just to finish everything.

Output footer (required):
LOOP_STATUS: CONTINUE | COMPLETE | BLOCKED
GAP: <gap_id being worked on>
EVIDENCE: <artifact paths created/updated>
DECISION: <classification if ready, or pending>
NEXT_TASK: <exact next task>
CHANGED_FILES: <paths or none>
LAST_COMMIT: <hash or none>
PUSH_STATUS: <pushed / not pushed>
BLOCKER: <none or exact blocker>'

echo "========================================"
echo "Ralph Loop Phase 5 — Structure Gap Diagnosis"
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
  
  cd "$REPO_DIR"
  result=$(codex exec --dangerously-bypass-approvals-and-sandbox "$PROMPT" 2>&1)
  
  echo "$result" > "$LOG_FILE"
  echo "$result" | tail -25
  echo ""
  echo "--- Full log: $LOG_FILE ---"
  
  status=$(echo "$result" | grep -o 'LOOP_STATUS: [A-Z]*' | head -1 | cut -d' ' -f2)
  
  if [ "$status" = "COMPLETE" ]; then
    echo ""
    echo "🎉 PHASE 5 DIAGNOSIS COMPLETE after $i iterations!"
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
    sleep 10
  fi
done

echo ""
echo "========================================"
echo "Ralph Loop Phase 5 finished at $(date)"
echo "Total iterations: $i"
echo "Logs: $LOG_DIR"
echo "========================================"
