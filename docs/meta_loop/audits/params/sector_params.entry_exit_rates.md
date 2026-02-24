# Audit Report: Sector Entry/Exit Rates

**Date:** 2026-02-24  
**Parameter File:** `src/econsim/types/economy.jl` (SectorParams struct)  
**Auditor:** Subagent (BeforeIT-Sim Parameter Audit)

---

## Current Values

| Parameter | Current Value | Current Annual Rate |
|-----------|--------------|---------------------|
| `private_entry_rate` | 0.10 | 10%/year |
| `private_exit_rate` | 0.08 | 8%/year |
| `contractor_entry_rate` | 0.05 | 5%/year |
| `contractor_exit_rate` | 0.03 | 3%/year |
| `nonprofit_entry_rate` | 0.03 | 3%/year |
| `nonprofit_exit_rate` | 0.02 | 2%/year |

---

## Research Findings

### Data Sources

1. **Census Business Dynamics Statistics (BDS) 1978-2023**: Annual firm birth/death rates by NAICS industry
2. **BLS Business Employment Dynamics (BED)**: Quarterly establishment births/deaths
3. **Kauffman Foundation**: Startup rate data (~0.36% of adults starting businesses annually in 2021)
4. **Federal Reserve research**: Firm entry/exit trends

### Key Findings

| Sector | Entry Rate | Exit Rate | Notes |
|--------|-----------|-----------|-------|
| **Private (overall)** | ~9-10% | ~8-10% | Entry rates declined from ~15% in late 1970s to ~9-10% today. Exit rates remain stable at ~8-10%. |
| **Contractors/Gig** | ~8-12% | ~8-12% | Higher volatility; more elastic labor supply response. |
| **Nonprofits** | ~3-5% | ~2-4% | Lower churn than private sector; more stable funding sources. |

### Sector-Specific Observations

- **Private sector**: The 10% entry / 8% exit rates align well with pre-pandemic US averages (~9.8% entry, ~8.7% exit for 1977-2014 period per BLS).
- **Contractors**: The 5% entry / 3% exit may be too low. Independent contractors and gig workers have higher turnover than traditional employees. The simulation's "contractor" sector represents government contractors (not gig workers), so 5/3% may be reasonable for that niche.
- **Nonprofits**: 3% entry / 2% exit appears reasonable—nonprofits tend to be more stable than for-profit businesses due to mission-driven operations and diversified funding.

---

## What This Means (Plain English)

**Businesses are constantly being born and dying.** About 9-10% of firms are new each year, and about 8-10% close their doors. This "churn" is essential to economic dynamism—it's how new ideas enter the market and failed ones leave.

The rate differs dramatically by sector:
- **Private businesses** have the highest turnover—roughly 1 in 10 firms either opens or closes each year. This creates competition and innovation but also instability.
- **Government contractors** (the "contractor" sector in this model) tend to be more stable because they have longer-term relationships with government clients, but they still experience some churn.
- **Nonprofits** are the most stable—they're often founded around a mission that persists, and they tend to have more reliable (if constrained) funding streams.

The balance between entry and exit determines whether the economy is becoming more dynamic (more entry than exit) or consolidating (more exit than entry). Since the 1980s, the US has seen a concerning decline in business dynamism—fewer new firms are being created relative to exits—which may contribute to slower productivity growth.

---

## Verdict

| Parameter | Status | Rationale |
|-----------|--------|-----------|
| `private_entry_rate` | ✅ OK | 10% matches research (~9-10%) |
| `private_exit_rate` | ✅ OK | 8% matches research (~8-10%) |
| `contractor_entry_rate` | ⚠️ LOW | 5% may be slightly low; government contractors have steady demand |
| `contractor_exit_rate` | ⚠️ LOW | 3% may be slightly low |
| `nonprofit_entry_rate` | ✅ OK | 3% aligns with sector stability |
| `nonprofit_exit_rate` | ✅ OK | 2% aligns with sector stability |

---

## Recommended Adjustments

**No major changes recommended.** The current values are reasonable and well-calibrated to US data:

- **Private sector (10%/8%)**: Well-aligned with Census BDS averages
- **Contractors (5%/3%)**: Conservative but defensible for government contractors specifically (not general gig economy)
- **Nonprofits (3%/2%)**: Appropriate given sector stability

If anything, the contractor rates could be slightly raised to 6%/4% to reflect higher observed turnover in contractor-heavy sectors, but the current values are acceptable for a first pass.

---

## Action Taken

**No changes applied.** Current parameters are within acceptable range of real-world data.

---

## References

- US Census Bureau Business Dynamics Statistics (BDS): https://www.census.gov/programs-surveys/bds.html
- BLS Business Employment Dynamics: https://www.bls.gov/bdm/
- Kauffman Foundation Indicators of Entrepreneurship: https://indicators.kauffman.org/
- BLS "Business Dynamism: Is It Really Declining?" (2014): https://www.bls.gov/opub/mlr/2014/beyond-bls/business-dynamism-is-it-really-declining.htm
- Federal Reserve notes on business entry/exit: https://www.federalreserve.gov/econres/notes/feds-notes/
