# Audit Report: Economy Labor Anchor Parameters

**Date:** 2026-02-24  
**File:** `src/econsim/types/economy.jl` (EconomyParams struct)  
**Parameters Audited:**
- `param.economy.base_wage`
- `param.economy.init_employment_rate`

---

## 1. Current Values Found in Code

| Parameter | Current Value | Units | Notes |
|-----------|--------------|-------|-------|
| `base_wage` | **2075.0** | $/month | 1986 US median monthly household income |
| `init_employment_rate` | **0.930** | fraction | Implies 7% unemployment rate |

---

## 2. Verification Against Historical US Data (1986)

### base_wage

**Source:** US Census Bureau (March 1987 Current Population Survey)

| Metric | Value | Source |
|--------|-------|--------|
| Median household income (1986) | $24,900/year | Census |
| Monthly equivalent | **$2,075/month** | $24,900 ÷ 12 |

**Verdict:** ✅ **ACCURATE** — Current value (2075.0) matches 1986 median household income exactly.

**Duplicate Check:** Also found in `WageParams.base_wage = 2075.0` with comment: "1986 median monthly household income (matches EconomyParams)". This is intentional duplication for modularity.

---

### init_employment_rate

**Sources:** BLS Employment Situation reports, FRED

| Metric | 1986 Value | Source |
|--------|-----------|--------|
| Unemployment rate (annual avg) | **7.0%** | BLS |
| Unemployment rate (Q4 1986) | 6.8% | BLS |
| Employment-population ratio | 60.7% | BLS |
| Labor force participation rate (LFPR) | 63.0% | BLS |

**Current code interpretation:** `init_employment_rate = 0.930` means **93% employment = 7% unemployment** (based on labor force, not working-age population).

**Verdict:** ✅ **ACCURATE** — Current value (0.930 → 7% unemployment) matches 1986 US unemployment rate exactly.

---

## 3. What This Means (Plain English)

These two parameters anchor the simulation's starting point to the real 1986 US economy:

- **base_wage = $2,075/month**: This is what a typical American household earned in 1986. The simulation uses this as the baseline wage level from which all other wages and prices adjust. It's not a minimum wage—it's the median, meaning half of households earned more, half earned less.

- **init_employment_rate = 93%**: This means when the simulation starts, 93% of people in the labor force have jobs and 7% are unemployed. Seven percent unemployment was normal for 1986 America—still elevated from the 1979 lows but well down from the deep recession of 1982-83 (when unemployment hit 10.8%). The comment in the code notes this is "slightly above natural rate to prevent init overshoot," which is a reasonable calibration choice.

Together, these anchor the model to a real historical economy rather than starting from abstract numbers.

---

## 4. Recommendation

**No fix required.** Both parameters are historically accurate and appropriately calibrated.

| Parameter | Old Value | New Value | Status |
|-----------|-----------|-----------|--------|
| `base_wage` | 2075.0 | — | ✅ Already correct |
| `init_employment_rate` | 0.930 | — | ✅ Already correct |

---

## 5. Sources

- BLS (1986). "The Employment Situation: 1986." Bureau of Labor Statistics.
- US Census Bureau (1987). "Money Income of Households, Families, and Persons in the United States: 1986." Current Population Survey.
- FRED (Federal Reserve Economic Data): UNRATE series, EMRATIO series, LNS12300060 (LFPR).
