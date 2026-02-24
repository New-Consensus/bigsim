# Hiring/Firing Speed Parameters Audit

**Audit Date:** 2026-02-24  
**File:** `src/econsim/types/economy.jl`  
**Parameter Set:** SectorParams - hiring and firing speed multipliers

---

## Current Values

| Sector | Hiring Speed | Firing Speed |
|--------|-------------|--------------|
| Private | 1.0 | 1.0 |
| Contractor | 1.0 | 1.0 |
| Nonprofit | 0.5 | 0.5 |
| Government | 0.7 | 0.3 |
| Religious | 0.3 | 0.5 |

---

## Research Findings

### Private Sector
- **Hiring timeline:** 44-68 days average time-to-fill (varies by role/company size)
- **Firing:** At-will employment dominates — relatively fast terminations
- **Source:** SHRM, various industry surveys 2023-2026

### Government (Federal)
- **Hiring timeline:** OPM reports **101.2 days average** to fill position (FY2023)
- **Target under reforms:** 80 days maximum
- **Firing:** Civil service protections make terminations very difficult — months/years
- **Source:** OPM Time to Hire Dashboard

### Federal Contractors
- **Hiring timeline:** 6-12 months for cleared positions; 30-60 days for uncleared
- **Key bottleneck:** Security clearance processing
- **However:** Not all contractor positions require clearances
- **Source:** Industry reports on DoD/cleared hiring

### Nonprofit Organizations
- **Turnover:** 19% average (vs 12% all-industry); 67% actively job-seeking
- **Hiring:** Can be faster (mission-driven candidates) but thorough screening
- **Firing:** Often more process-heavy due to board requirements
- **Source:** Nonprofit HR 2023, Candid 2024 surveys

### Religious Organizations
- **Turnover:** 12-22% annually (varies by congregation size)
- **Hiring:** Less formal HR processes, but smaller staff
- **Source:** Unstuck Group surveys

---

## Analysis: Current vs Realistic

| Sector | Current Hiring | Realistic Range | Current Firing | Realistic Range |
|--------|---------------|-----------------|----------------|-----------------|
| Private | 1.0 ✓ | 1.0 (baseline) | 1.0 ✓ | 1.0 (baseline) |
| Contractor | 1.0 ⚠️ | 0.7-0.8 | 1.0 ⚠️ | 0.8-1.0 |
| Nonprofit | 0.5 ⚠️ | 0.6-0.7 | 0.5 ⚠️ | 0.6-0.7 |
| Government | 0.7 ⚠️ | 0.4-0.5 | 0.3 ⚠️ | 0.15-0.25 |
| Religious | 0.3 ✗ | 0.6-0.8 | 0.5 ✓ | 0.5-0.7 |

### Issues Identified:

1. **Government hiring (0.7):** Still too fast. OPM data shows ~101 days vs private ~44-68 days = roughly 40-60% of private speed. Should be 0.4-0.5.

2. **Government firing (0.3):** Actually reasonable but could be slower. Real government terminations are extremely difficult (months/years). Could be 0.15-0.25.

3. **Contractor (1.0):** Federal contractors with security clearances face 6-12 month delays, but uncleared roles are faster. Average ~70-80% of private speed. Should be 0.7-0.8.

4. **Religious hiring (0.3):** Too slow. Religious orgs have less formal HR, often faster hiring. Should be 0.6-0.8.

5. **Nonprofit (0.5):** Reasonable but on low end. High turnover suggests active labor market. Could be 0.6-0.7.

---

## What This Means (Plain English)

How quickly can different types of employers hire or fire people? **Private companies can move fast** — a startup might hire someone in a week or two, larger companies take 1-2 months. Firing is also quick (at-will employment). **Government is the slowest** — OPM reports it takes an average of **101 days** just to fill a position, and actually firing someone is notoriously difficult due to civil service protections (can take months of paperwork and appeals). **Federal contractors** fall in between — they move faster than government but face delays from security clearances. **Nonprofits and religious organizations** have less bureaucracy but also less resources, so they fall in the middle.

These speeds matter because they affect how quickly the economy responds to shocks. When a recession hits, private companies can lay off workers quickly (helping them adjust costs) but also hire quickly when recovering. Government hiring lags, meaning public-sector employment recovers slowly after downturns. This rigidity in government labor markets can slow economic recovery and affects unemployment dynamics.

---

## Recommended Fixes

| Parameter | Old Value | New Value | Change |
|-----------|-----------|-----------|--------|
| government_hiring_speed | 0.7 | 0.45 | -36% |
| government_firing_speed | 0.3 | 0.20 | -33% |
| contractor_hiring_speed | 1.0 | 0.75 | -25% |
| religious_hiring_speed | 0.3 | 0.65 | +117% |
| nonprofit_hiring_speed | 0.5 | 0.60 | +20% |
| nonprofit_firing_speed | 0.5 | 0.60 | +20% |

---

## Verdict

**Fix required.** Key issues:
- Government hiring too fast relative to OPM data
- Religious hiring unrealistically slow
- Contractor hiring doesn't account for clearance delays

After fixes, speeds better match:
- OPM federal hiring timelines (~101 days)
- Private sector benchmarks (44-68 days)
- Contractor clearance realities (6-12 months for cleared)
- Religious org informal hiring processes
