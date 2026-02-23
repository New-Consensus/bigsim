# Meta-Loop Architecture: Autonomous Economic Model Development

Status: Draft v2  
Created: 2026-02-22  
Updated: 2026-02-22 (added review panel + human-in-the-loop)  
Owner: Zack + Evan  
Repo: `New-Consensus/econsim` (`beforeit-sim`)

## Project Mission

Build an agent-based simulation of the US economy that:

1. **Runs from 1986 to the present (~40 years)** and produces behavior that resembles the real US economy — not by reproducing exact historical events or hitting exact indicator ranges year-by-year, but by functioning *like* the real economy: the same kinds of dynamics, crises, cycles, and structural relationships.

2. **Serves as a laboratory for understanding how the economy works.** The simulator should be realistic enough that when you look at why something happens in the sim, the explanation maps to real economic reasoning.

3. **Can then be extended 10-20 years into the future** to test scenarios where we introduce exogenous shocks — specifically, AI-driven labor displacement at various scales — and examine how different government policy responses affect outcomes.

**Critical distinction:** During the historical period (1986-present), nothing is forced exogenously. All behavior must emerge from agents, rules, and structure. Exogenous forcing (AI layoffs, policy interventions) only happens in the *future scenario* period, and that's the whole point — to see how the economy responds to those shocks under different policy regimes.

**What "good enough" means:** The simulation doesn't need to match 1986 GDP to three decimal places. It needs to produce an economy where unemployment, debt, inflation, credit, and growth behave in realistic ranges and respond to each other the way the real economy does. The test is: "Is this a plausible US economy that we can trust as a laboratory?" — not "Does this exactly reproduce FRED data?"

## Meta-Loop Mission

Build a self-improving development process through a multi-layer autonomous loop:
- **Outer loop** (Strategist): decides *what* to change and *why*
- **Inner loop** (Executor): implements, tests, and validates each change
- **Review panel** (Consultants): independent model reviews for fresh perspectives
- **Human checkpoint** (Zack): strategic sign-off after each full cycle

The system must stay grounded in real economics — no magic, no exogenous forcing, no made-up mechanisms.

## Core Principles

1. **Everything must correspond to reality.** Every entity is a real actor. Every flow is a real transaction. Every rule is a real behavioral mechanism. Every parameter has real-world meaning.
2. **Nothing happens by magic.** No exogenous forcing of variables to target values. No "adjustment factors" that exist only to make math work. All outcomes must emerge from agent behavior.
3. **Conservation always holds.** Money cannot appear or disappear. Every flow has a source and destination. Accounting identities are inviolable.
4. **Evidence over intuition.** When adding a mechanism, cite why it exists in reality. Prefer well-documented mechanisms over clever inventions.
5. **Simplicity over complexity.** Prefer the simplest mechanism that captures the essential behavior. Each new mechanism adds coupling risk.
6. **Emergent behavior over scripted outcomes.** Crises, booms, and transitions must emerge from rules and interactions, never from forced events.
7. **The code must match the model.** Documentation says X, code must do X. Discrepancies are bugs, not features.
8. **Fresh eyes catch blind spots.** Different models have different strengths — use multi-model review to surface issues the primary model might miss.

## The Vocabulary: What Things Are

The model consists of six types of registered objects:

### Entities (the nouns — who/what exists)
Actors in the economy. Each has state (stocks), can participate in flows, and is subject to rules.
- Examples: `entity.household.worker_household`, `entity.firm.private_establishment`, `entity.bank.commercial_bank`, `entity.government.fiscal_authority`
- Current count: 12

### Rules (the verbs — what happens and why)
Behavioral logic that governs how entities act and interact. Each rule has documented intent, inputs, outputs, and expected directional effects.
- Examples: `rule.backbone.fiscal_phase`, `rule.labor.job_search_matching`, `rule.credit.working_capital_lending`
- Current count: 20+

### Flows (the transactions — what moves between entities)
Money, goods, or services moving from one entity to another. Each flow has a source, sink, instrument type, and conservation treatment.
- Examples: `flow.contractor_firm_to_household.wage`, `flow.household_to_government.income_tax`, `flow.government_to_household.transfer`
- Current count: 37

### Parameters (the settings — how much, how fast, how strong)
Numerical values within rules that control behavior. Each must have real-world units, plausible ranges, and ideally evidence backing.
- Examples: `param.labor.base_hiring_rate`, `param.housing_market.base_appreciation`, `param.fiscal_labor_stabilizer.u3_target`
- Current count: 200+

### Invariants (the constraints — what must always be true)
Accounting and consistency checks that the simulation must satisfy at all times. Violations indicate bugs or structural problems.
- Examples: `inv.fiscal.household_wealth.non_negative`, `inv.fiscal.stock_flow.government_channel_reconciliation`
- Current count: 18

### Evidence (the grounding — why we believe this)
Real-world citations, datasets, and empirical findings that justify parameters and rules.
- Examples: `ev.fiscal.2024.sector_employment_shares`, `ev.fiscal.2024.govt_flow_channel_mix`

## Allowed Actions (the menu)

The outer loop may ONLY request actions from this menu. The inner loop may ONLY execute actions from this menu. No freeform code rewriting.

### Structural Actions (changing the model)

| Action | Description | Requirements |
|--------|-------------|--------------|
| `ADD_ENTITY` | Add a new type of actor | Must correspond to a real-world actor. Must define stocks, constraints, and objective. |
| `ADD_RULE` | Add new behavioral logic | Must cite real mechanism. Must define intent, inputs, outputs, expected directions. |
| `ADD_FLOW` | Add a new transaction channel | Must have real source and sink entities. Must specify conservation and GDP treatment. |
| `MODIFY_RULE` | Change how existing logic works | Must explain why current logic is wrong/incomplete. Must preserve or update intent documentation. |
| `MODIFY_FLOW` | Change how a flow is calculated | Must explain the economic rationale for the change. |
| `SPLIT_ENTITY` | Differentiate an entity into subtypes | Must justify why the distinction matters economically (e.g., employed vs unemployed households). |
| `ADD_PARAMETER` | Add a new control knob to a rule | Must have real-world units, plausible range, and evidence or assumption note. |
| `MODIFY_PARAMETER` | Change a parameter's value or range | Must stay within plausible bounds. Must have rationale. |
| `REMOVE_RULE` | Remove unrealistic or redundant logic | Must explain why removal improves realism. Must not break invariants. |
| `REMOVE_FLOW` | Remove a flow that doesn't reflect reality | Must explain why the flow is unrealistic. |
| `SIMPLIFY` | Reduce complexity of a mechanism | Must preserve essential behavior while removing unnecessary detail. |

### Governance Actions (keeping it honest)

| Action | Description | Requirements |
|--------|-------------|--------------|
| `ADD_INVARIANT` | Add a new accounting/consistency check | Must be an identity that holds in real economies. |
| `ADD_EVIDENCE` | Research and cite real-world data | Must reference specific sources (papers, datasets, FRED series). |
| `ADD_DIRECTIONALITY` | Add a sensitivity test | Must express a real causal expectation (e.g., "higher interest rates reduce borrowing"). |
| `UPDATE_EVIDENCE` | Refresh outdated evidence citations | Must reference current data. |

### Diagnostic Actions (understanding the model)

| Action | Description | Requirements |
|--------|-------------|--------------|
| `AUDIT_RULE` | Verify code matches documented intent | Must compare function implementation to rule spec line by line. |
| `AUDIT_FLOW` | Verify flow implementation matches spec | Must trace actual source/sink/calculation in code. |
| `TRACE_MECHANISM` | Instrument and trace a mechanism through a run | Must produce artifact with per-step/per-seed trace data. |
| `BUG_HUNT` | Systematically find code-vs-spec discrepancies | Must document each finding with file/line reference. |
| `RESEARCH` | Study real-world economics for a domain | Must produce summary with citations and mechanism candidates. |

### Calibration Actions (tuning within structure)

| Action | Description | Requirements |
|--------|-------------|--------------|
| `CALIBRATE_DOMAIN` | Bounded parameter tuning within a domain | Must not use implausible values. Must not break other domains. |
| `RECALIBRATE` | Re-tune after structural change | Run after any structural action to find best settings within new structure. |

## Outer Loop Design

The outer loop runs as a Claude session that:
1. Reads the current state (gap reports, anchor gate results, evidence artifacts)
2. Thinks strategically about what the model needs
3. Selects an action from the menu with full rationale
4. Writes a detailed spec for the inner loop
5. Launches the inner loop
6. Evaluates results when the inner loop completes
7. **Solicits review panel opinions** (multi-model consultation)
8. **Reports to Zack** with summary + review panel insights
9. Decides next action (after Zack's input, at least in early iterations)

### Outer Loop Prompt Contract

Every outer loop iteration must:

1. **Read current state:**
   - `docs/realism_scorecard/artifacts/anchor_gate/anchor_gate_summary.md`
   - `docs/PHASE_2_EVALUATION_REPORT.md` (or latest evaluation)
   - `docs/META_LOOP_STATE.md` (running log of outer loop decisions)
   - Latest inner loop results
   - Latest review panel feedback (if any)

2. **Select exactly one action** from the allowed menu

3. **Produce a spec** with:
   - Action type (from menu)
   - Rationale (why this action, why now)
   - Theory of change (how this should improve realism)
   - Real-world grounding (evidence or mechanism citation)
   - Detailed implementation spec for the inner loop
   - Success criteria (how to know if it worked)
   - Anti-regression checklist (what must NOT break)

4. **Update `docs/META_LOOP_STATE.md`** with the decision

5. **Output footer:**
   ```
   OUTER_STATUS: CONTINUE | COMPLETE | BLOCKED
   ACTION: <action_type>
   TARGET: <what's being changed>
   THEORY: <one-line theory of change>
   INNER_LOOP_SPEC: <path to spec file>
   ```

### Outer Loop Guardrails

- May NOT write implementation code directly
- May NOT modify parameters.yaml or any source file
- May NOT skip the rationale/evidence requirements
- May NOT select actions outside the menu
- MUST explain why this action is higher priority than alternatives
- MUST reference the anchor gate metrics that this action targets

## Inner Loop Design

The inner loop runs as a Codex session that:
1. Reads the spec from the outer loop
2. Implements the specified action
3. Runs validation
4. Does a self-review of its own code
5. Reports results

### Inner Loop Prompt Contract

Every inner loop iteration must:

1. **Read the spec** from the outer loop
2. **Implement the action** as specified (no freelancing)
3. **Run full validation suite** (all 12 checks)
4. **Self-review step** (MANDATORY):
   - Re-read every file it changed
   - For each change, verify: does the code actually do what the spec says?
   - Document any discrepancies found
   - Fix discrepancies before committing
5. **Run anchor gate** to measure impact
6. **Commit and push**

7. **Output footer:**
   ```
   INNER_STATUS: CONTINUE | COMPLETE | BLOCKED
   ACTION_COMPLETED: <action_type>
   FILES_CHANGED: <paths>
   SELF_REVIEW: <pass/fail + findings>
   ANCHOR_GATE_BEFORE: <verdict + hard-fail count>
   ANCHOR_GATE_AFTER: <verdict + hard-fail count>
   IMPROVEMENT: <yes/no + details>
   LAST_COMMIT: <hash>
   ```

### Inner Loop Guardrails

- May NOT deviate from the outer loop's spec
- May NOT make changes the spec doesn't call for
- MUST run self-review before committing
- MUST run full validation suite
- MUST revert changes that fail validation (unless the spec explicitly expects temporary failures during multi-step work)
- MUST report honestly whether the change improved things

## Review Panel Design

After each inner loop completion (and before the outer loop picks its next action), a **review panel** step solicits independent opinions from other AI models. This serves as a "second opinion" mechanism to catch blind spots, surface alternative approaches, and unstick the process when progress stalls.

### Available Reviewers

| Model | Strength | Provider | Status |
|-------|----------|----------|--------|
| MiniMax M2.5 | Strong reasoning, good at novel approaches | minimax-portal | ✅ Available |
| Gemini 2.5 Pro | Math/science reasoning, broad knowledge | Google | ⏳ Not yet configured |

*(Add more models as they become available)*

### Review Panel Prompt

Each reviewer receives the same structured prompt:

```
You are reviewing a change to an agent-based US economic simulation (1986-present).

The simulation models households, firms, banks, and government interacting through flows of money, goods, and labor. The goal is realistic emergent behavior — not curve-fitting to historical data.

## What just happened
- Action taken: [ACTION_TYPE] — [TARGET]
- Theory of change: [THEORY]
- Files changed: [FILES]
- Anchor gate before: [BEFORE]
- Anchor gate after: [AFTER]

## Current spec
[Full spec content]

## Current anchor gate summary
[Gate summary]

## Your review (answer each):
1. **Economic validity:** Does this change make economic sense? Does the mechanism correspond to how the real economy works?
2. **Conservation check:** Could this change cause money to appear or disappear? Any accounting identity violations?
3. **Coupling risk:** Could this change break other parts of the model in non-obvious ways?
4. **Alternative approaches:** If you were making this model more realistic, what would YOU prioritize instead or in addition?
5. **Blind spots:** What might the primary model (Claude Opus) be missing or getting wrong?
6. **Confidence:** HIGH/MEDIUM/LOW that this change moves the model toward being a trustworthy policy laboratory.
```

### Review Panel Rules

- Reviews are **advisory**, not binding — the outer loop considers them but makes its own decisions
- Review panel feedback is saved to `docs/meta_loop/logs/review-panel-N.md`
- If reviewers flag conservation violations or serious economic errors → treat as blocking concern
- If reviewers suggest a fundamentally different approach → outer loop must address it in its next rationale
- Panel runs after EVERY inner loop completion (at least in early iterations; can be reduced once trust is established)

## Human-in-the-Loop Reporting

After each complete cycle (inner loop done + review panel done), a **human report** is generated and sent to Zack via WhatsApp. This ensures human strategic oversight and provides a natural point for course correction.

### Report Format

```
🔄 Meta-Loop Cycle [N] Complete

**Action:** [ACTION_TYPE] — [TARGET]
**Theory:** [one-line theory of change]

**Results:**
- Anchor gate: [BEFORE] → [AFTER]
- Metrics improved: [list]
- Metrics worsened: [list]
- Self-review: [PASS/FAIL + key findings]

**Review Panel:**
- MiniMax M2.5: [key takeaway, confidence level]
- [Other reviewer]: [key takeaway, confidence level]
- Consensus: [agree/disagree on direction]

**Recommendation:** [Continue this direction / Pivot to X / Need human decision on Y]

Reply with feedback, or 👍 to continue.
```

### Human Checkpoint Rules

- **Early phase (iterations 1-10):** Report after EVERY cycle, wait for Zack's input before proceeding
- **Mid phase (iterations 11-30):** Report every 3 cycles, proceed unless Zack intervenes
- **Late phase (30+):** Report every 5 cycles, proceed unless Zack intervenes
- **Always report immediately if:**
  - Anchor gate gets worse (regression)
  - Review panel flags a serious concern
  - The outer loop is stuck/blocked
  - A fundamental strategic pivot is proposed

## State Tracking

### `docs/META_LOOP_STATE.md`
Running log of outer loop decisions. Each entry records:
- Iteration number
- Date
- Action selected
- Rationale summary
- Inner loop result summary
- Review panel consensus
- Human feedback received
- Anchor gate delta
- Decision: continue this direction or pivot?

### Anchor Gate Dashboard
After each inner loop completion, the anchor gate summary serves as the objective scorecard. The outer loop uses the delta between before/after to evaluate whether its strategy is working.

## Orchestration

```
ralph-meta-loop.sh (runs on Mac mini):
  for each outer iteration:
    1. Codex gathers context from repo
    2. Claude Opus strategizes → produces spec file
    3. Codex saves spec, commits
    4. Codex executes spec (inner loop, up to N iterations)
    5. Claude Opus evaluates results
    6. Review panel: query MiniMax M2.5 (+ others when available)
    7. Generate human report, save to logs
    8. Send report to Zack via WhatsApp (through Evan/OpenClaw)
    9. Wait for human input (early phase) or continue (later phases)
   10. Log everything to META_LOOP_STATE.md
   11. Check: COMPLETE or BLOCKED? → stop
   12. Otherwise → next outer iteration
```

## When Is It Done?

The meta-loop is complete when:
1. Anchor gate passes for required metrics at calibration seed tier
2. No critical invariant regressions
3. No directionality regressions
4. All structural additions have evidence grounding
5. Code review finds no spec-vs-implementation discrepancies
6. Review panel has no outstanding blocking concerns

At that point, proceed to Phase 3 (path calibration) using the same meta-loop architecture but with 40-year trajectory targets instead of anchor targets.
