# BeforeIT-Sim Meta-Loop Architecture v3 — "Overseer" Model

## Project Mission

Build a trustworthy, evidence-grounded agent-based macroeconomic simulation of the United States economy from 1986 to the present day, suitable for use as a **policy laboratory**. The simulator must:

- Reproduce key macroeconomic dynamics (GDP growth, inflation, unemployment, sectoral output, trade balance, government fiscal flows)
- Be grounded in real data: national accounts, labor statistics, trade data, monetary policy records
- Serve as an experimental platform where users can inject counterfactual policies (tax changes, spending programs, tariffs, monetary rules) and observe plausible macroeconomic consequences
- Maintain internal consistency: every dollar spent is a dollar earned; every job filled is a worker employed; every good produced is a good consumed, exported, or inventoried

## Core Principles

### 1. Conservation
Every flow must balance. Money, goods, labor, and time are conserved quantities. If the government spends, someone receives. If a firm hires, the labor pool shrinks. No flow appears from nothing or vanishes into nothing.

### 2. No Magic Numbers
Every parameter must trace back to either (a) published data, (b) an explicit calibration target with a citation, or (c) a clearly documented assumption with sensitivity analysis. "It seemed reasonable" is not a source.

### 3. Evidence-Grounded
The simulation must be validated against real historical data. Anchor gates define quantitative pass/fail criteria. If the sim can't reproduce history within stated tolerances, it isn't ready for counterfactual experiments.

### 4. Transparency Over Cleverness
Simple, readable code with clear intent beats clever optimizations. Every behavioral rule should be understandable by an economist who doesn't code. Comments explain *why*, not *what*.

### 5. Incremental Progress
Each change should be small enough to validate independently. Large refactors are decomposed into phases. Each phase has clear entry/exit criteria.

---

## v3 Architecture: The Overseer Model

### Problem with v2

v2 had Claude (outer loop) writing detailed implementation specifications: which files to change, what functions to modify, what the code should look like. This failed because:

- Claude couldn't see the actual code — it was generating specs from memory and summaries
- When bugs appeared, Claude tried to diagnose them without seeing the source, leading to hallucinated fixes
- Codex (inner loop) was reduced to a code typist rather than an engineer
- The specs were often wrong or out of date by the time Codex executed them

### v3 Solution: Flip the Responsibility

**Claude becomes the Taskmaster. Codex becomes the Engineer.**

Claude's job is strategic: pick the next phase, monitor results, course-correct. Claude never writes implementation specs, never names specific files or functions, never diagnoses code bugs.

Codex's job is tactical: understand the codebase deeply, write its own plans, implement, test, validate. Codex has full engineering autonomy within its assigned phase.

### Two-Layer Loop Structure

```
┌─────────────────────────────────────────────────────┐
│                   OUTER LOOP (Claude)                │
│                                                       │
│  Reads: long-term plan, current state, anchor gates  │
│  Decides: which phase, continue/restart/rollback     │
│  Outputs: directive for Codex (high-level only)      │
│                                                       │
│  ┌─────────────────────────────────────────────────┐ │
│  │              INNER LOOP (Codex)                  │ │
│  │                                                   │ │
│  │  Reads: assigned phase, full codebase            │ │
│  │  Writes: detailed plan for phase                 │ │
│  │  Executes: plan step by step                     │ │
│  │  Validates: full anchor gate suite               │ │
│  │  Reports: honest results                         │ │
│  │                                                   │ │
│  │  [Runs N iterations until phase complete          │ │
│  │   or max iterations reached]                      │ │
│  └─────────────────────────────────────────────────┘ │
│                                                       │
│  Post-phase: review panel → human report → next      │
└─────────────────────────────────────────────────────┘
```

### Outer Loop (Claude) — The Taskmaster

Claude's responsibilities:

1. **Phase Selection**: Read the long-term plan and current state. Pick the next phase to work on.
2. **Directive Issuance**: Tell Codex what phase to execute. Keep it high-level: "Execute Phase 3: Fiscal Flow Repair" — not "Open `src/government.jl` and fix the `collect_taxes` function."
3. **Continuation Decisions**: If Codex's inner loop ends without completing the phase (max iterations, stuck, partial progress), Claude decides: restart the inner loop, move to next phase, roll back, or adjust the plan.
4. **Quality Monitoring**: Compare anchor gate results before and after each phase. Detect regressions.
5. **Plan Adjustment**: If what Codex learned during a phase changes the landscape, Claude updates the long-term plan.
6. **Pacing Enforcement**: Ensure Codex takes time to understand the codebase before making changes. If Codex rushes, Claude tells it to slow down.

Claude does NOT:
- Write implementation specifications
- Name specific files or functions to change
- Diagnose code bugs
- Prescribe solutions to technical problems
- Micromanage how Codex structures its work

### Inner Loop (Codex) — The Engineer

Codex's responsibilities:

1. **Deep Understanding**: Read the assigned phase description. Study the relevant parts of the codebase thoroughly. Take notes.
2. **Planning**: Write a detailed implementation plan for the phase. Save to `docs/meta_loop/plans/phase-N-plan.md`. This plan is Codex's own — it decides the approach.
3. **Iterative Execution**: Execute the plan step by step. Each iteration: make changes, run tests, check anchor gates, assess progress.
4. **Self-Review**: After implementation, review own changes for correctness, conservation law compliance, and code quality.
5. **Validation**: Run the full 12-check anchor gate suite. Record before/after metrics.
6. **Honest Reporting**: Report what worked, what didn't, what's left to do. No sugar-coating.

Codex has FULL autonomy over:
- Which files to modify
- What approach to take
- How to structure the code
- How to debug problems
- How many iterations to use within its allocation

### Pre-requisite: Long-term Plan (Step 0)

Before the meta-loop starts its outer/inner cycle, Codex generates an initial multi-phase long-term plan. This plan lives in `docs/LONG_TERM_PLAN.md` and contains:

- Ordered phases (highest priority first)
- Each phase: name, goal, success criteria, estimated complexity
- Dependencies between phases
- Current status tracking

**Critical**: Detailed implementation plans for each phase are NOT written upfront. Only the phase-level descriptions exist in the long-term plan. Detailed plans are written one-at-a-time by Codex when it begins a phase, because earlier phases change the codebase landscape.

---

## Vocabulary

Consistent terminology across all prompts, logs, and documentation:

| Term | Definition |
|------|-----------|
| **Entity** | An agent in the simulation: household, firm, bank, government, central bank, foreign sector |
| **Rule** | A behavioral equation or decision procedure that an entity follows (e.g., consumption function, pricing rule, hiring decision) |
| **Flow** | A transfer of money, goods, or labor between entities in a single time step. Every flow has a source and a sink. |
| **Parameter** | A numerical constant or calibrated coefficient used in a rule. Must have a source citation. |
| **Invariant** | A conservation law or accounting identity that must hold at all times (e.g., ΣΔM = 0 for money creation/destruction) |
| **Evidence** | Real-world data used for calibration or validation. Must include: source, date range, units, and retrieval method. |
| **Anchor Gate** | A quantitative test comparing simulation output to historical data. Has a metric, tolerance, and pass/fail threshold. |
| **Phase** | A unit of work in the long-term plan. Has a name, goal, success criteria, and estimated complexity. |
| **Cycle** | One complete outer-loop iteration: Claude decides → Codex executes → review → report. |
| **Directive** | The high-level instruction Claude gives Codex for a phase. Strategic, not tactical. |

---

## Anchor Gate Suite (12 Checks)

The anchor gate suite validates simulation fidelity against historical data:

1. **Real GDP Growth** — Annual growth rate within ±1.5pp of BEA data
2. **CPI Inflation** — Annual CPI inflation within ±1.5pp of BLS data
3. **Unemployment Rate** — Within ±2pp of BLS data
4. **Government Debt/GDP** — Within ±5pp of Treasury data
5. **Federal Funds Rate** — Within ±2pp of FRED data (when endogenous)
6. **Trade Balance/GDP** — Within ±3pp of BEA data
7. **Sectoral Output Shares** — Major sectors within ±5pp of BEA data
8. **Household Savings Rate** — Within ±3pp of BEA data
9. **Money Conservation** — ΔM_total = 0 every period (exact)
10. **Labor Conservation** — Employment + Unemployment = Labor Force (exact)
11. **Goods Market Clearing** — Production = Consumption + Investment + Government + Net Exports + ΔInventory (within numerical tolerance)
12. **Flow-of-Funds Consistency** — Every flow has matching source and sink entries (exact)

Checks 9-12 are **hard invariants** — any violation is a critical failure regardless of other results.

---

## State Tracking

The meta-loop maintains state in `docs/meta_loop/state/`:

### `current-state.json`
```json
{
  "current_phase": 3,
  "phase_status": "in_progress",
  "outer_iteration": 7,
  "inner_iteration": 3,
  "last_anchor_gate": {
    "timestamp": "2026-02-22T19:00:00Z",
    "passed": 8,
    "failed": 4,
    "hard_invariant_violations": 0,
    "details_file": "anchor-gate-results-007.json"
  },
  "long_term_plan_version": 2,
  "human_ack_required": false,
  "last_human_ack": "2026-02-22T15:30:00Z"
}
```

### `cycle-report-NNN.md`
Written after each outer iteration. Contains:
- Phase worked on
- Directive given
- Inner loop iterations used
- Anchor gate before/after
- Files changed
- Codex's self-assessment
- Claude's evaluation
- Next action decision

### `anchor-gate-results-NNN.json`
Full anchor gate results for each cycle. Machine-readable for trend analysis.

---

## Review Panel

After each phase completes, a review panel evaluates the work:

### Reviewers
- **MiniMax M2.5** — Reviews code changes, architecture decisions, and conservation law compliance. Invoked as an OpenClaw sub-agent (not part of the shell script).

### Review Process
1. Cycle report is written to `docs/meta_loop/state/cycle-report-NNN.md`
2. OpenClaw detects the new report (or is notified by the script)
3. OpenClaw spawns a sub-agent with MiniMax M2.5 to review
4. Review results are appended to the cycle report
5. If review flags critical issues → human notification is escalated

### Review Criteria
- **Conservation compliance**: Do all flows balance? Any new invariant violations?
- **Code quality**: Is the code readable, well-commented, and consistent with project style?
- **Anchor gate trajectory**: Are we making progress? Any unexpected regressions?
- **Scope discipline**: Did the phase stay within its defined boundaries?

---

## Human-in-the-Loop Reporting

### WhatsApp Reports
After each completed phase (not each inner iteration), a summary is sent to Zack via WhatsApp:
- Phase name and status (complete/partial/failed)
- Anchor gates: passed/failed counts, any new invariant violations
- Key changes made
- Claude's next-phase recommendation
- Any decisions that need human input

### Pause Points
- **Phases 1-3** (early phases): Pause after completion and wait for Zack's acknowledgment before proceeding. These phases lay the foundation — human oversight is critical.
- **Phases 4+**: Continue automatically unless the script detects a critical issue (invariant violation, anchor gate regression > 2 checks, Claude requests human input).

### Human Control Signals
- **STOP file** (`docs/meta_loop/STOP`): If this file exists, the loop halts immediately after the current inner iteration completes. Used for emergency stops.
- **ACK file** (`docs/meta_loop/ACK`): Human acknowledgment. When the loop is paused waiting for human input, creating this file (with optional contents) resumes execution. The file is consumed (deleted) after reading.
- **SKIP file** (`docs/meta_loop/SKIP`): Skip the current phase and move to the next one. Useful when a phase is stuck and human decides to deprioritize it.

---

## Rate Limit Protection

All API calls (Claude CLI, Codex CLI) go through a `run_with_backoff` wrapper:

- **Retries**: 3 attempts
- **Backoff schedule**: 2 minutes → 4 minutes → 8 minutes (exponential)
- **On transient failure** (rate limit, timeout, 5xx): retry with backoff
- **On permanent failure** (auth error, invalid request, all retries exhausted): 
  1. Stop the loop
  2. Write error report to `docs/meta_loop/state/error-report.md`
  3. Create a flag file for OpenClaw: `docs/meta_loop/ERROR`
  4. Send WhatsApp notification

---

## File Layout

```
docs/
  LONG_TERM_PLAN.md              ← Multi-phase plan (generated by Step 0)
  meta_loop/
    state/
      current-state.json          ← Live state tracking
      cycle-report-NNN.md         ← Per-cycle reports
      anchor-gate-results-NNN.json ← Per-cycle anchor gate data
      error-report.md             ← Written on permanent failure
    plans/
      phase-N-plan.md             ← Codex's detailed plan per phase
    logs/
      outer-NNN.log               ← Raw Claude output per outer iteration
      inner-NNN-MMM.log           ← Raw Codex output per inner iteration
    STOP                          ← Human stop signal (presence = stop)
    ACK                           ← Human acknowledgment (presence = continue)
    SKIP                          ← Human skip signal (presence = skip phase)
    ERROR                         ← Error flag for OpenClaw
```
