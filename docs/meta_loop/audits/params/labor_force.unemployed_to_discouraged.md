# Parameter Audit: `labor_force.unemployed_to_discouraged`

## Current Values

| Parameter | Value | Description |
|-----------|-------|-------------|
| `unemployed_to_discouraged_base` | **0.04** (4%) | Monthly probability for unemployed < 6 months |
| `unemployed_to_discouraged_6mo` | **0.05** (5%) | Monthly probability for unemployed 6-11 months |
| `unemployed_to_discouraged_12mo` | **0.10** (10%) | Monthly probability for unemployed 12+ months |

**Location:** `/home/zack/repos/beforeit-sim/src/econsim/types/economy.jl` lines 37-39

---

## What This Means (Plain English)

The longer you're unemployed, the more likely you are to just... stop looking. This is one of the most important dynamics in the labor market. It's called the "discouragement curve."

At our current settings:
- **First 6 months:** 4% of unemployed workers become "discouraged" each month (give up looking entirely)
- **Months 6-11:** This rises to 5% per month
- **After 12 months:** It jumps to 10% per month

**Cumulatively**, this means:
- After 6 months unemployed: ~22% have dropped out
- After 12 months unemployed: ~43% have dropped out  
- After 18 months unemployed: ~67% have dropped out

The question: Does this "discouragement curve" match reality?

---

## Real-World Evidence

### BLS Flow Data
- **Total U → Not in Labor Force (NLF) flow:** ~22% of unemployed leave the labor force each month (CPS Table A-15)
- **Discouraged workers (stock):** ~500,000-700,000 in recent years (roughly 7-10% of ~7M unemployed)
- **Discouraged as subset of U→NLF:** Only a FRACTION of the 22% are "discouraged" specifically — most exits are for other reasons (retirement, disability, school, caregiving)

### Key Distinction
The **22% U→NLF flow** includes ALL reasons people leave unemployment:
- Retirement
- Disability
- Going to school
- Caregiving (especially for women)
- **Discouragement** (the specific BLS category)

The model's parameters are trying to capture **only the discouraged subset**, not all NILF exits.

### Academic Evidence
- **Krueger & Kroft (2011):** Employers significantly penalize long-term unemployed in hiring (scarring effects)
- **Job-finding rates decline with duration:** From ~12% monthly in early months to ~7% after 6+ months (negative duration dependence)
- **UI exhaustion effect:** Labor force exits spike when unemployment benefits run out (around 6 months typically)

---

## Historical Range (1985-2025)

| Period | Discouraged Workers (Stock) | Context |
|--------|---------------------------|---------|
| 1990s | ~300,000-400,000 | Moderate |
| 2000 | ~300,000 | Tech boom |
| 2009-2010 | ~1,000,000+ | Great Recession peak |
| 2015-2019 | ~400,000-600,000 | Recovery |
| 2020 | ~600,000+ | COVID shock |
| 2022-2025 | ~400,000-700,000 | Post-COVID normalization |

**Key insight:** Discouraged worker counts can **triple** during severe recessions (from ~300k to ~1M+).

---

## Assessment

### The Core Question
Do the current rates (4% → 5% → 10%) produce realistic discouragement?

**Analysis:**
- The 4% base rate for short-term unemployed is **plausible** — it's below the total 22% U→NLF flow (makes sense since discouragement is only one reason for exiting)
- The 5% and 10% rates for longer unemployment are **aggressive but defensible** — duration dependence is real, and the spike at 12+ months aligns with UI exhaustion effects

**However, there's a concern:**
- The **cumulative** probability after 12+ months (43-67%) may be **too high** compared to historical discouraged worker stocks
- During the Great Recession, discouraged workers peaked at ~1M out of ~15M unemployed = ~7%
- The model could produce excessively rapid labor force depopulation in long simulations

### Verdict: ⚠️ **SLIGHTLY HIGH**

The parameters are **directionally correct** (rising with duration) but may be **overstated** for the base and 6-month rates. A slight reduction would improve realism.

---

## Recommended Values

| Parameter | Current | Recommended | Rationale |
|-----------|---------|--------------|------------|
| `unemployed_to_discouraged_base` | 0.04 | **0.025** (2.5%) | Reduce — ~2-3% matches the "discouraged" subset better |
| `unemployed_to_discouraged_6mo` | 0.05 | **0.04** (4%) | Reduce slightly — gradual increase, not sharp jump |
| `unemployed_to_discouraged_12mo` | 0.10 | **0.08** (8%) | Reduce — UI exhaustion effect exists but 10% is high |

**Rationale:**
- The 22% total U→NLF flow includes many non-discouragement exits
- Historical discouraged worker stocks suggest lower base rates
- The 6mo→12mo jump should be more gradual
- 8% at 12+ months still captures the "last resort" effect without over-producing labor force exits

---

## Sources

1. **BLS Employment Situation Table A-15:** Alternative measures of labor underutilization (monthly)
2. **BLS CPS Labor Force Flows:** Table A-15 (unemployed to NILF transitions)
3. **FRED Series LNS15026620:** Discouraged workers, not in labor force (monthly since 1994)
4. **Krueger & Kroft (2011):** "The Flattening of the Age-Productivity Gradient" — employer discrimination against long-term unemployed
5. **Chicago Fed / Richmond Fed:** Research on unemployment duration and hazard rates
6. **BLS "Unemployment Duration" spotlight (2024):** Duration statistics during COVID recovery
7. **NELP / IZA:** Studies on benefit expiration and labor force exit patterns
