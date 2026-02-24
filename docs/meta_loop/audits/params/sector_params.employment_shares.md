# Employment Shares Audit Report

**Date:** 2026-02-24  
**Parameter:** `SectorParams` employment shares  
**File:** `src/econsim/types/economy.jl`

---

## Summary

| Sector | Current Model | Real US (2022 BLS) | Verdict |
|--------|--------------|-------------------|---------|
| Private employment | 69.5% | 69.6% (for-profit) | ✅ OK |
| Government | 14.0% | 13.4% | ⚠️ Slight high |
| Nonprofit | 8.0% | 6.5% | ❌ Too high |
| Contractors | 5.8% | ~3-5% (est.) | ❌ Likely too high |
| Religious | 1.4% | ~1.0% | ❌ Slight high |
| Self-employed | 1.4% | 10.4% | ❌ **CRITICAL: WAY too low** |

**Current sum:** 100.1% | **Real sum:** 100% (by definition)

---

## Real-World Data Sources

### Primary Source: BLS "For-Profit, Nonprofit, and Government Sector Jobs in 2022"
- **URL:** https://www.bls.gov/spotlight/2023/for-profit-nonprofit-and-government-sector-jobs-in-2022/home.htm
- **Data year:** 2022
- **Total employed:** ~158 million

### Key Breakdown (2022)

| Class of Worker | Percentage |
|-----------------|-----------|
| Private for-profit | 69.6% |
| Government (total) | 13.4% |
| — Federal | 2.5% |
| — State | 4.5% |
| — Local | 6.4% |
| Private nonprofit | 6.5% |
| Self-employed (total) | 10.4% |
| — Incorporated | 4.2% |
| — Unincorporated | 6.2% |

### Additional Sources
- **Self-employment:** BLS CPS data confirms ~10% self-employment rate in 2021-2022
- **Religious employment:** ~1.5-1.6 million workers (IBISWorld 2025), or ~1% of workforce
- **Government contractors:** No precise BLS figure; various estimates suggest 3-6% of private employment

---

## Issues Identified

### 1. Self-Employed Share (CRITICAL)
**Current:** 1.4% | **Real:** 10.4% | **Gap:** +9.0 pp

This is the most significant error. Self-employment is a major sector of the US economy, comprising over 10% of all workers. The model's 1.4% drastically underrepresents gig workers, freelancers, small business owners, and independent contractors.

### 2. Nonprofit Share
**Current:** 8.0% | **Real:** 6.5% | **Gap:** +1.5 pp

The model overshoots nonprofit employment. Real nonprofits employ about 6.5% of the workforce (12.8 million jobs), concentrated in healthcare and education.

### 3. Government Contractor Share
**Current:** 5.8% | **Real:** ~3-5% (estimated) | **Gap:** +0.8 to +2.8 pp

The "contractor" category in the model represents workers at firms that primarily serve government. This is difficult to measure precisely, but 5.8% is likely too high.

### 4. Religious Employment Share
**Current:** 1.4% | **Real:** ~1.0% | **Gap:** +0.4 pp

Slight overestimate. Religious organizations employ roughly 1.5-1.6 million workers, or about 1% of total employment.

### 5. Government Employment Share
**Current:** 14.0% | **Real:** 13.4% | **Gap:** +0.6 pp

Acceptable. This is within reasonable tolerance.

### 6. Private Employment Share
**Current:** 69.5% | **Real:** 69.6% | **Gap:** -0.1 pp

Excellent match with private for-profit employment.

---

## What This Means (Plain English)

The US economy isn't monolithic — workers are spread across very different kinds of employers. About 70% work for private companies trying to make a profit, 13-14% work for government (federal, state, and local), 6-7% work for nonprofits like hospitals and universities, and over 10% are self-employed (freelancers, small business owners, gig workers). A small fraction work for religious organizations.

Getting these shares right matters because each sector has different wage dynamics, layoff patterns, and hiring behavior:

- **Self-employed workers** have no employer — they bear all the risk and often lack access to benefits or unemployment insurance. They tend to be older and more experienced.
- **Government workers** have strong job security and pensions but hire/fire slowly. Their wages are relatively stable.
- **Nonprofit workers** are concentrated in healthcare and education, with lower wages on average but different motivations.
- **Private for-profit workers** are most exposed to market forces — layoffs happen faster, but so do hiring booms in expansions.

The model's biggest problem is the self-employed share: at 1.4%, it captures only a tiny fraction of the gig economy, freelancers, and small business operators who actually make up over 10% of the workforce. This affects the simulation's ability to model:
- Business cycle sensitivity (self-employment is more procyclical)
- Income volatility (self-employed have more variable incomes)
- Unemployment dynamics (self-employed don't count in standard unemployment)

---

## Recommended Fixes

| Parameter | Current | Recommended | Change |
|-----------|---------|-------------|--------|
| `private_employment_share` | 0.695 | 0.696 | +0.001 |
| `government_employment_share` | 0.140 | 0.134 | -0.006 |
| `nonprofit_employment_share` | 0.080 | 0.065 | -0.015 |
| `contractor_employment_share` | 0.058 | 0.035 | -0.023 |
| `religious_employment_share` | 0.014 | 0.010 | -0.004 |
| `self_employed_share` | 0.014 | 0.104 | +0.090 |

**Sum:** 1.001 → 1.044 (need to normalize to 1.0)

After normalization:
- `private_employment_share` = 0.666
- `government_employment_share` = 0.128
- `nonprofit_employment_share` = 0.062
- `contractor_employment_share` = 0.033
- `religious_employment_share` = 0.010
- `self_employed_share` = 0.099

---

## Notes

- The "contractor" category doesn't map cleanly to BLS data. BLS tracks "workers supplied by contract firms" at 0.5%, but this is narrow. Government contractors broadly may be 3-5%. The 3.3% recommendation is an estimate.
- Religious workers are technically counted under "private nonprofit" in BLS data, but many are excluded from UI coverage. The 1% estimate is from IBISWorld/Data USA.
- Self-employment includes both incorporated (4.2%) and unincorporated (6.2%) businesses. Both should be included.
- These values represent 2022 "normal" conditions. During COVID, self-employment spiked higher (10.4% post-pandemic vs. ~9.5% pre-pandemic).
