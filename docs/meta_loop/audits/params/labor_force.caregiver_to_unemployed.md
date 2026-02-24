# Parameter Audit: `param.labor_force.caregiver_to_unemployed`

## Current Value
**0.012** (1.2% monthly)

---

## What This Means (Plain English)

After someone leaves work to care for family (becomes a "caregiver" in labor force status), how quickly do they come back?

At **1.2% per month**, the model implies:
- About **14% per year** return to the workforce
- The **average caregiving spell** lasts roughly **7 years** before the person comes back (`1/0.012 ≈ 83 months`)

The question is whether that matches what we see in real life.

---

## Real-World Evidence

### General Population Benchmark
- **BLS Labor Force Flows**: The monthly transition rate from "not in labor force" to "employed" (NE flow) is approximately **4.5%** for the general population. This is the baseline for anyone re-entering the workforce.

### Caregiver-Specific Data
- **Caregiving Spell Duration**: Average family caregiving spell lasts **4-5 years** (varies 4-5.1 years depending on study)
- **Employment Impact**: Employment probability drops **3.5-4.5 percentage points** immediately when caregiving begins (SIPP data)
- **Recovery Pattern**: Female caregivers show evidence of returning to labor force around **2 years post-caregiving start**; by year 6, employment returns to pre-caregiving trends
- **Gender Differences**: Women are more likely to return (often with reduced hours/self-employment), while men's exits tend to be more permanent
- **Post-Pandemic**: 16% of working caregivers took a period not working; 32% took leave of absence

### Implied Re-Entry Rate from Duration
If average caregiving spell is 4-5 years:
- Monthly re-entry rate would be: ~1.7-2.1% (assuming constant hazard)
- Annual re-entry rate: ~20-25%

---

## Historical Range (1985-2025)

| Period | Women's LFPR (25-54) | Caregiver Context |
|--------|---------------------|-------------------|
| 1985 | ~54-55% (rising) | Higher exit rates due to fewer support structures |
| 1995 | ~74-75% | Continued rise; more support available |
| 2000+ | ~75-77% | Stabilization; policy improvements |
| 2020+ | ~78% (record) | Post-pandemic flexibility; remote work aiding return |

**Trend**: Return-to-work rates have likely **increased** over time due to:
- Better workplace flexibility
- Remote work adoption (accelerated post-2020)
- Lower stigma around caregiving leaves
- FMLA and state paid leave programs

---

## Assessment

⚠️ **The current value of 0.012 (1.2%) is likely TOO LOW**

**Reasons:**
1. Implies 7-year average caregiving spell, but real data shows 4-5 years
2. General population NE flow is 4.5% monthly — caregivers should be lower but not 4x lower
3. Research shows employment recovery begins within 2 years of starting caregiving

**Magnitude of error**: The current rate would cause:
- Too few caregivers returning to labor force over time
- Artificially low labor force participation rate (LFPR)
- Overstating the "stickiness" of caregiver status

---

## Recommended Value

**New value: 0.025** (2.5% monthly)

This implies:
- ~26% annual return rate
- Average spell of ~3.3 years (closer to the 4-5 year reality when accounting for distribution)
- Still lower than general NE flow (4.5%) but not unrealistically so

**Justification:**
- Falls between general population (4.5%) and the lower bound implied by caregiving duration (~1.7%)
- Reflects the higher barriers to re-entry caregivers face (skill depreciation, need for flexible work)
- Aligns with observed recovery patterns (2-year timeline for many)

---

## Sources

1. **BLS Labor Force Flows** - CPS transition matrix: NE flow ≈4.5% monthly (2025-2026 data)
2. **SIPP Analysis** (Maestas, Messel, Truskinovsky 2021) - 3.5-4.5pp employment drop, 2-year recovery pattern
3. **AARP Caregiving in the U.S. 2020/2023** - 61-70% of caregivers employed; 16% took period not working
4. **NCBI/ASPE** - Average caregiving spell 4-5.1 years
5. **BLS/DOL** - Women's LFPR trends 1985-2025
6. **S&P Global** - Working While Caregiving survey 2023
