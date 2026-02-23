# Cycle 1 Review Panel

## MiniMax M2.5 Review
**Date:** 2026-02-22T19:32:00-06:00
**Iteration:** 1
**Action:** MODIFY_RULE — process_labor_transitions! caregiver branch

### 1. Economic Validity

The theory of change doesn't match the code. The spec claimed the caregiver branch "already reads h.labor_status = :unemployed" but MiniMax's reading shows line 78 reads `h.labor_status = :employed`. This is a critical discrepancy.

The current model has caregivers transitioning directly to :employed (skipping :unemployed), which is not unrealistic — caregivers can return directly to work. The 1.2% monthly re-entry rate (~83 months average) is slow but reasonable.

**Verdict:** Since no code changed, there's nothing to validate economically. The diagnosis appears to have misidentified the problem.

### 2. Conservation Check

No code change = no accounting violations to check.

### 3. Coupling Risk

No code change = no coupling risks introduced.

### 4. Alternative Approaches

The diagnosis of **labor leakage** is correct. The core problem is that :caregiver and :discouraged are "absorbing" for the hiring function — `process_hiring!` explicitly filters for `h.labor_status == :unemployed` only.

**Specific recommendations:**

1. **Add a direct hiring path for :discouraged workers** — Add a small probability (0.5-2%) of spontaneous hiring for discouraged workers each month.
2. **Add a direct hiring path for :caregivers** — Some caregivers get hired directly without first registering as unemployed.
3. **Increase discouraged → unemployed re-entry rate** — The base rate of 1% monthly (100 months average) is too slow. Bump to 2-3% base, 5% in booms.
4. **Fix the :caregiver employed flag sync** — Potential bug: when a caregiver transitions to :employed, `h.employed = true` may not be set. The transition function only changes labor_status, not the employed flag.
5. **Add reservation wage adjustment** — Allow gradual wage reduction for discouraged/caregivers to improve matching.
6. **Consider adding a :retired state** — If retirement is meant to exist, it needs explicit modeling.

### 5. Blind Spots

1. **The spec described a bug that doesn't exist** — The diagnosis said caregiver → unemployed was the problem, but code does caregiver → employed.
2. **LFPR calculation is conceptually correct** — The real problem is too many people transitioning to non-LFPR states, not bad math.
3. **30% GDP gap and deflation suggest demand-side collapse** — Labor participation is a symptom creating a death spiral: fewer workers → less demand → more layoffs.
4. **Hiring cap mechanism may be too aggressive** — Lines 485-509 reduce hiring when unemployment is low, potentially preventing recovery.
5. **No separation between partner-employed and person-employed** — Single-person caregivers are completely trapped.

### 6. Confidence: LOW

- No actual code was modified
- The diagnosis misidentifies the problem
- All 5 seeds still hard-fail identically
- The fundamental labor leakage issue remains unaddressed

**What would move the needle:** Actually implement labor re-entry paths, verify the employed flag sync, run diagnostics on state distribution, and check if initial conditions (7% caregivers, 3% discouraged) are too high.
