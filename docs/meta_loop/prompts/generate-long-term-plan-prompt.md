# Generate Long-Term Plan — Step 0

You are an expert software engineer tasked with creating a comprehensive improvement plan for the BeforeIT-Sim economic simulation. This is a Julia-based agent-based macroeconomic model of the US economy (1986-present) intended to serve as a trustworthy policy laboratory.

## Your Task

Generate a multi-phase long-term plan and write it to `docs/LONG_TERM_PLAN.md`. This plan will guide an autonomous improvement loop where each phase is executed independently.

## Before You Start — Mandatory Research

Do NOT write the plan immediately. First, thoroughly understand the current state:

### 1. Read Project Context
- `AGENTS.md` — Project conventions, architecture, and guidelines
- `README.md` — Project overview
- `Project.toml` / `Manifest.toml` — Dependencies

### 2. Understand the Codebase Structure
Run these commands and study the output:
```bash
find src -name "*.jl" | head -50
find test -name "*.jl" | head -30
wc -l src/**/*.jl
```
Read the main entry points and key source files. Understand how entities, rules, and flows are structured.

### 3. Read Existing Documentation
- `docs/` — Any existing design docs, calibration notes, or architecture docs
- Look specifically for:
  - Anchor gate results or summaries
  - Phase 2 evaluation report
  - Structure gap diagnostics
  - Any previous meta-loop artifacts

### 4. Run the Current State Assessment
```bash
# Run tests if they exist
julia --project=. -e 'using Pkg; Pkg.test()'

# Check for anchor gate / validation scripts
find . -name "*anchor*" -o -name "*gate*" -o -name "*valid*" | head -20
```

### 5. Take Notes
Write your observations to `docs/meta_loop/plans/step0-analysis-notes.md`:
- What works well
- What's broken or incomplete
- What's missing entirely
- Key structural issues
- Data quality assessment

## Plan Requirements

### Structure
Each phase in the plan must include:

```markdown
## Phase N: [Name]

**Goal**: [One sentence — what this phase accomplishes]

**Why Now**: [Why this phase is at this priority level. What depends on it? What does it depend on?]

**Success Criteria**:
- [ ] [Specific, measurable criterion]
- [ ] [Another criterion]
- [ ] [Anchor gate impact: which checks should improve?]

**Estimated Complexity**: [Low / Medium / High / Very High]

**Key Areas**: [Which parts of the codebase are likely involved]

**Risks**: [What could go wrong or block progress]

**Status**: Not Started
```

### Ordering Principles

Phases should be ordered by priority. Use these principles:

1. **Foundation first**: Fix conservation laws and accounting identities before calibrating behavior. A simulation that doesn't conserve money is useless no matter how accurate its GDP growth looks.

2. **Hard invariants before soft targets**: The four hard invariants (money conservation, labor conservation, goods market clearing, flow-of-funds consistency) must pass before worrying about matching GDP growth to ±1.5pp.

3. **Data pipeline before calibration**: If the simulation uses wrong or missing data, calibrating parameters against that data is wasted effort.

4. **Structure before behavior**: Get the entity relationships and flow topology right before tuning behavioral equations.

5. **Biggest gaps first**: If one check is off by 50% and another by 2%, fix the 50% one first.

6. **Dependencies**: If Phase B needs something that Phase A produces, A comes first.

### Realism

- Be honest about complexity. If a phase is "Very High" complexity, say so.
- Don't plan more than 10-12 phases. If the work is that large, combine related work.
- Each phase should be completable in 3-8 inner-loop iterations (roughly 1-3 days of autonomous work).
- If something is deeply uncertain, note it. The plan can be adjusted later.

### What NOT to Include

- Don't write detailed implementation plans for each phase. Those are written later, one at a time, by the engineer (Codex) when it begins each phase.
- Don't name specific functions or lines of code to change. That's implementation detail.
- Don't pre-commit to a specific technical approach for each phase. The right approach will depend on what the engineer finds when they dig in.

## Output Format

Write the complete plan to `docs/LONG_TERM_PLAN.md`:

```markdown
# BeforeIT-Sim Long-Term Improvement Plan

**Generated**: [date]
**Plan Version**: 1
**Baseline Anchor Gates**: [X/12 passing, list any hard invariant violations]

## Executive Summary
[2-3 sentences: where the project is now, where it needs to go, the overall strategy]

## Current State Assessment
[Summary of what you found in your research. Key strengths and weaknesses.]

## Phase Overview
| Phase | Name | Goal | Complexity | Status |
|-------|------|------|-----------|--------|
| 1 | ... | ... | ... | Not Started |
| 2 | ... | ... | ... | Not Started |
...

## Detailed Phases

[Each phase with the full structure described above]

## Dependencies
[A simple dependency graph or list showing which phases depend on others]

## Risk Register
[Top 3-5 project-level risks and mitigation strategies]

## Notes
[Any other observations, open questions, or context for the Taskmaster]
```

Also write your analysis notes to `docs/meta_loop/plans/step0-analysis-notes.md`.

Create the `docs/meta_loop/plans/` directory if it doesn't exist:
```bash
mkdir -p docs/meta_loop/plans docs/meta_loop/state docs/meta_loop/logs
```

## Important

Take your time. Read the code thoroughly. The quality of this plan determines the success of the entire project. A rushed plan based on assumptions will waste weeks of autonomous execution time. A thoughtful plan based on actual code understanding will guide the project to success.

---
INNER_STATUS: PLANNING
PHASE: 0
PHASE_NAME: Long-Term Plan Generation
ITERATION: 1
FILES_CHANGED: docs/LONG_TERM_PLAN.md, docs/meta_loop/plans/step0-analysis-notes.md
ANCHOR_GATE_BEFORE: [run and record]
ANCHOR_GATE_AFTER: [no changes expected — planning only]
HARD_INVARIANTS: [run and record]
SELF_REVIEW: N/A — planning phase
SUMMARY: |
  Generated comprehensive long-term improvement plan based on thorough
  codebase analysis. Plan covers N phases ordered by priority.
REMAINING: |
  None — Step 0 complete. Ready for Phase 1.
