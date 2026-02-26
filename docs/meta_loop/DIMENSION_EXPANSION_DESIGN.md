# Dimension Expansion Meta-Loop Design

**Created:** 2026-02-26
**Authors:** Zack + Evan

## Overview

A two-layer autonomous loop system that systematically discovers, prioritizes, and implements new dimensions of realism in the BeforeIT-Sim economic model.

## Architecture

```
┌───────────────────────────────────────────────────────┐
│           OUTER LOOP — The Cartographer                │
│                                                         │
│  Input: Current model inventory (all YAML registries)   │
│         + Reality Checklist (NIPA, BLS, Census, Fed)    │
│                                                         │
│  Process:                                               │
│    1. Inventory scan — what does the model currently     │
│       capture?                                          │
│    2. Reality checklist comparison — what's missing?     │
│    3. Gap analysis with impact scoring                  │
│    4. Produce ranked Dimension Expansion Proposals       │
│                                                         │
│  Output: Ranked DEPs in config/dimensions/registry.yaml │
│                                                         │
│  Human gate: Zack reviews, approves, reorders           │
│                                                         │
│  ┌───────────────────────────────────────────────────┐  │
│  │        INNER LOOP — The Builder                    │  │
│  │                                                     │  │
│  │  For each approved dimension:                       │  │
│  │    Step 1: Research Sprint (gather data)            │  │
│  │    Step 2: Schema Design (YAML + Julia types)       │  │
│  │    Step 3: Implementation (code, N iterations)      │  │
│  │    Step 4: Validation (anchors + new checks)        │  │
│  │    Step 5: Documentation (metadata, cross-refs)     │  │
│  │                                                     │  │
│  │  Quality gate: All existing anchors still pass?     │  │
│  │    Yes → mark dimension implemented                 │  │
│  │    No  → iterate (max 5 before escalation)          │  │
│  │                                                     │  │
│  │  ┌─────────────────────────────────────────────┐    │  │
│  │  │  INTERACTION SUB-LOOP (post-implementation)  │    │  │
│  │  │  Check: new dimension × all existing dims    │    │  │
│  │  │  Identify missing cross-effects              │    │  │
│  │  │  Implement interaction rules                 │    │  │
│  │  └─────────────────────────────────────────────┘    │  │
│  └───────────────────────────────────────────────────┘  │
│                                                         │
│  After each dimension: re-run Cartographer              │
│  (priorities shift as model grows)                      │
└───────────────────────────────────────────────────────┘
```

## Key Principles

1. **Ground truth = real data.** Every dimension must be calibrated against BEA, BLS, Census, Fed, CBO, or peer-reviewed literature. No "seems about right."

2. **Non-regression.** Adding a dimension must not break existing anchors. The model gets MORE realistic, never less.

3. **Human in the loop.** The Cartographer proposes; Zack decides. No dimension gets implemented without explicit approval.

4. **Incremental complexity.** Each dimension is a standalone addition. No "we need to add 5 things at once." One at a time, validated, then next.

5. **Everything must happen inside the sim exogenously.** You can't make up magical rules that don't exist in reality. All new rules must correspond to real economic mechanisms.

6. **LLM diversity for discovery.** Run the Cartographer prompt through multiple models (Claude, GPT, Gemini) and merge results. Different training data → different gaps noticed.

## Files

- `config/dimensions/registry.yaml` — Master dimension registry
- `config/dimensions/DEP_SCHEMA.yaml` — Schema for dimension proposals
- `config/dimensions/proposals/` — Detailed per-dimension proposal files
- `docs/meta_loop/CARTOGRAPHER_PROMPT.md` — Outer loop prompt template
- `docs/meta_loop/BUILDER_PROMPT.md` — Inner loop prompt template (per-dimension)
- `docs/meta_loop/DIMENSION_EXPANSION_DESIGN.md` — This file

## Scoring Formula

Priority score = weighted average of:
- GDP share (0-1, weight 0.25)
- Distributional impact (1-4 scale, weight 0.25)
- Policy relevance for MFA (1-4 scale, weight 0.30)
- Data availability (1-4 scale, weight 0.10)
- Implementation feasibility = inverse of complexity (1-4, weight 0.10)

Score = 0.25×GDP + 0.25×(dist/4) + 0.30×(policy/4) + 0.10×(data/4) + 0.10×(feasibility/4)
Normalized to 1-10 scale.

## Running the System

### First Run (Cartographer)
```bash
# 1. Generate the model inventory snapshot
./scripts/dimension-inventory.sh > /tmp/model-inventory.md

# 2. Run the Cartographer (via sub-agent or direct prompt)
# Input: model-inventory.md + CARTOGRAPHER_PROMPT.md
# Output: ranked DEPs → config/dimensions/registry.yaml

# 3. Human review: Zack picks the first dimension to implement
```

### Implementation Run (Builder)
```bash
# 1. For the approved dimension, generate the Builder prompt
# Input: DEP file + current codebase + BUILDER_PROMPT.md
# Output: New Julia code + YAML metadata + tests

# 2. Run via Codex/Claude sub-agent
# 3. Validate: run anchor tests
# 4. If pass: commit, mark implemented, run interaction sub-loop
# 5. If fail: iterate (up to 5 times)
```
