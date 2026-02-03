# BASELINE STABILITY PLAN

**Goal:** Achieve 20-year stable baseline simulation before introducing AI displacement.

---

## Current State

From today's experiments, the baseline is **unstable**:
- Baseline unemployment hit 29.4% by year 10
- This is worse than with AI displacement (24.6%)!
- Something is fundamentally wrong with the base calibration

This actually proves Zack's point: we can't test policy responses if the baseline itself is broken.

---

## Phase 1: Diagnostic (Next Session)

### Step 1.1: Identify the failure mode
Run baseline for 10 years with detailed logging:
```julia
# Track ALL indicators every period
# Identify which indicator goes off the rails first
# Trace the causal chain
```

**Questions to answer:**
- What spirals first? (unemployment, firm deaths, demand, credit?)
- When does it start? (year 1? year 3?)
- What's the mechanism? (demand collapse? credit crunch? wage-price spiral?)

### Step 1.2: Check initial conditions
Compare our starting values to realistic benchmarks:
- GDP per capita vs US data
- Unemployment starting point
- Government debt/GDP
- Household wealth/income
- Firm markup and profit margins
- Bank loan/GDP ratio

**Create:** `config/baseline_calibration.yaml` with documented sources

### Step 1.3: Map the circular flow
Trace one period of money flow:
```
Wages → Consumption → Revenue → Wages
```
- Is the loop closing?
- Where are leakages?
- Are government transfers filling gaps?

---

## Phase 2: Stabilization

### Approach: Fix mechanisms, not symptoms

**Bad:** Clamping values ("unemployment can't exceed 15%")
**Good:** Fixing why unemployment rises ("demand falls because X")

### Priority mechanisms to verify:

1. **Wage-price dynamics**
   - Do wages track productivity?
   - Is real wage (wage/price) stable?
   - Is there wage-price spiral or collapse?

2. **Government automatic stabilizers**
   - Does unemployment insurance actually flow to households?
   - Does counter-cyclical spending actually increase in downturns?
   - Are tax revenues tracking GDP correctly?

3. **Credit channel**
   - Are banks lending to firms that need it?
   - Are bad loans being written off correctly?
   - Is credit growth matching economic activity?

4. **Firm dynamics**
   - Are dying firms replaced by new entrants?
   - Is firm entry responding to profit opportunities?
   - Are profitable firms actually accumulating cash?

5. **Household behavior**
   - Are savings/consumption decisions realistic?
   - Do unemployed households actually spend unemployment benefits?
   - Is wealth accumulating at reasonable rates?

---

## Phase 3: Realistic Calibration

Once mechanisms work, calibrate to real-world data.

### Target: Generic OECD economy
Use US/OECD averages as starting point:

| Parameter | Target | Source |
|-----------|--------|--------|
| Unemployment | 5% | Natural rate |
| Inflation | 2% | Target |
| Gov spending/GDP | 22% | OECD average |
| Gov debt/GDP | 80% | OECD average |
| Tax revenue/GDP | 20% | US average |
| Bank loans/GDP | 100% | Rough estimate |
| Labor share | 60% | US average |
| Household wealth/income | 6x | US average |

### Process
1. Set initial conditions to match targets
2. Run 5 years
3. Check drift
4. Adjust parameters until stable
5. Extend to 10 years
6. Check for slow-building instabilities
7. Extend to 20 years

---

## Phase 4: Validation

### 4.1: Stability tests
- [ ] 10-year run: all indicators in acceptable range
- [ ] 20-year run: all indicators in acceptable range
- [ ] No single indicator acting as "release valve"
- [ ] Economy recovers from natural oscillations

### 4.2: Sanity checks
- [ ] GDP grows 1-3% annually (or stable)
- [ ] Unemployment stays 4-10%
- [ ] Inflation stays 0-5%
- [ ] Government debt stays < 150% GDP
- [ ] Bank loans stay proportional to GDP
- [ ] Firm count stays stable (births ≈ deaths)

### 4.3: Stress tests (after baseline passes)
- [ ] Small recession: recover within 2-3 years
- [ ] Medium shock: recover within 5 years
- [ ] Policy changes have expected effects

---

## What We're NOT Doing Yet

- ❌ AI displacement scenarios
- ❌ Policy comparisons (UBI vs JG)
- ❌ 50-year runs
- ❌ Multiple shock combinations
- ❌ Fancy visualizations
- ❌ Public website updates

**Focus:** Baseline stability only until success criteria are met.

---

## Success Criteria Summary

**We're done with Phase 1-4 when:**

1. 20-year baseline runs to completion
2. Every indicator in BASELINE_MISSION.md stays within hard limits
3. Most indicators stay in target range most of the time
4. The economy is stable through realistic mechanisms, not artificial constraints
5. We can explain WHY it's stable (document the stabilizing forces)

**Then and only then:** Introduce AI displacement and see what breaks.

---

## Session Notes

Use this space to track progress:

### Session [DATE]
- Ran diagnostic...
- Found...
- Fixed...
- Next: ...

---

*Keep this doc updated as we work through the plan.*
