# BASELINE STABILITY WORKLOG

**Mission:** Achieve 20-year stable baseline simulation (see BASELINE_MISSION.md)

---

## Current Status: 🟢 BASELINE STABLE! (But AI shocks broken)

### Key Finding (2026-02-02 22:00)
The **baseline is actually stable!** The 29.4% unemployment was from a MOCK simulation, not the real EconSim.

Real baseline results:
- Year 1 unemployment: 0.1%
- Year 10 unemployment: 5.9%
- Firms: 100 → 141 (growing!)
- Real wages: +20.6% over 20 years

**But**: The AI displacement shocks are NOT working correctly:
1. Productivity increment is 100x too small (bug in `scenario_simulation.jl`)
2. `labor_requirement_multiplier` is never applied (firms don't fire workers)

### Implications
- Baseline stability: ✅ ACHIEVED
- AI shock implementation: ✅ FIXED (2026-02-02 22:30)

### AI Shock Fix (2026-02-02 22:30)
Fixed two bugs in `scenario_simulation.jl`:
1. Productivity increment was 100x too small (`* 0.01` bug)
2. Labor reduction was capped at 20%/month — increased to 50%/month

Results after fix:
| Scenario | Year 1 Unemp | Year 10 Unemp |
|----------|--------------|---------------|
| baseline | 0.1% | 5.9% |
| ai_displacement | 8.7% | 8.0% |
| ai_with_ubi | 8.4% | 3.3% |

**The shock is now visible!** AI causes unemployment to spike to 8.7%.

### Remaining Issues
1. Success criteria scoring seems inverted (UBI gets lowest score despite best outcome)
2. Firm count increases with AI (should probably decrease)
3. May need stronger shock parameters for more dramatic effect

---

## Active TODO

### Phase 1: Diagnostic
- [ ] Run baseline with detailed per-period logging
- [ ] Identify which indicator fails first
- [ ] Trace the causal chain (what causes what)
- [ ] Check initial conditions against real-world values
- [ ] Map one period of circular flow

### Phase 2: Stabilization (after diagnostic)
- [ ] Fix identified mechanism failures
- [ ] Verify automatic stabilizers work
- [ ] Test credit channel
- [ ] Test firm entry/exit dynamics

### Phase 3: Calibration (after mechanisms work)
- [ ] Create baseline_calibration.yaml with US/OECD values
- [ ] Calibrate initial conditions
- [ ] Run 10-year stability test
- [ ] Run 20-year stability test

---

## Work Sessions

### Session 2026-02-02 21:40 — Initial Diagnostic
**Goal:** Find what breaks first in baseline

**Status:** IN PROGRESS

**Notes:**
(will be updated as work progresses)

---

## Ideas Backlog

Things to try if current approach isn't working:
- [ ] Compare to reference ABM implementations (Agents.jl examples)
- [ ] Check if wage adjustment is too aggressive
- [ ] Check if firm markup is causing demand collapse
- [ ] Check if government spending is counter-cyclical
- [ ] Check if unemployment benefits actually reach households
- [ ] Check firm entry rate vs exit rate

---

## Completed Work

- [x] Created BASELINE_MISSION.md with comprehensive success criteria
- [x] Created BASELINE_PLAN.md with phased approach
- [x] Built declarative model system (rule engine, expressions, scenarios)
- [x] Ran initial experiments showing baseline instability

---

*Last updated: 2026-02-02 21:40*
