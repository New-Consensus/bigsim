# Firm Dynamics Parameter Audit

**Audit Date:** 2026-02-24  
**Parameter Set:** FirmDynamicsParams  
**Repo:** /home/zack/repos/beforeit-sim

## Parameters Audited

| Parameter | Current Value | Recommendation |
|-----------|--------------|-----------------|
| `min_firm_employees` | 5 | **KEEP** (already realistic) |
| `min_unemployment_for_entry` | 0.02 | **CHANGE** → 0.035 |

---

## 1. min_firm_employees = 5

### Current Value Assessment
Current value: **5 employees**

This represents the minimum viable firm size in the simulation - firms with fewer employees are considered non-viable and exit.

### Real-World Evidence

**BLS Business Employment Dynamics (BED):**
- 1-year survival rate: ~78.5-79.6% (2023-2024 cohorts)
- 5-year survival rate: ~50.6-51.4%
- 10-year survival rate: 34.7% (2013 cohort)

**SBA Size Standards:**
- The SBA has **no minimum** employee requirement for small business qualification
- Sole proprietors with **zero employees** can qualify as small businesses
- Size standards define *maximum* limits by industry (e.g., 500-1,500 for manufacturing)

**Micro-business failure rates:**
- Businesses with 1-4 employees have significantly higher failure rates than 5+ employee firms
- Non-employer firms (~81% of small businesses per SBA) have different risk profiles than employer firms

### What This Means (Plain English)

Setting `min_firm_employees = 5` means the model treats firms with fewer than 5 workers as unsustainable. This is **conservative but realistic**:
- Very small firms (1-4 employees) have high failure rates in the real world
- A 5-person firm has enough scale to weather normal business cycles
- This prevents the simulation from being flooded with tiny, transient businesses

### Recommendation

**KEEP at 5.** This is a reasonable minimum that balances:
- Realistic firm survival patterns (most failures occur in micro-enterprises)
- Computational tractability (avoids excessive churn of non-viable firms)

---

## 2. min_unemployment_for_entry = 0.02

### Current Value Assessment
Current value: **0.02 (2% unemployment)**

This represents the unemployment rate threshold that must be met before new firms can enter the market. The idea is that firms need available labor to hire.

### Real-World Evidence

**Frictional vs. Natural Unemployment:**
- **Frictional unemployment:** 2-3% (normal job search, voluntary quits)
- **NAIRU (natural rate):** 4-5% in 2020s (BLS, FRED NROU)
- **Full employment:** Generally considered ~3.5-4.5%

**Business Entry Patterns (Research):**
- Business formation is **countercyclical** - rises during downturns when unemployment is higher
- Unemployed workers start businesses at higher rates due to lower opportunity costs
- No specific "threshold" triggers entry - it's a continuous relationship
- Entry rates correlate with unemployment *fluctuations*, not absolute levels

**What This Means:**
- 2% unemployment = extremely tight labor market (below frictional level)
- At 2% unemployment, virtually everyone who wants a job has one
- New firms would struggle to hire at 2% unemployment
- Current US unemployment: ~4.2-4.6% (2025-2026)

### What This Means (Plain English)

The current `min_unemployment_for_entry = 0.02` is **too low**. Here's why:

At 2% unemployment, the labor market is essentially exhausted - there's almost no one available to hire. New firms entering at this point would face severe staffing challenges. In reality:
- Full employment (where everyone who wants a job has one) is ~3.5-4.5%
- The "natural rate" of unemployment (frictional + structural) is 4-5%
- Setting the entry threshold at 2% means firms would try to enter when labor is impossibly tight

This parameter should be **higher** to reflect that new firms need a realistic pool of available workers.

### Recommendation

**CHANGE to 0.035 (3.5%)**

Rationale:
- 3.5% is near the lower bound of full employment
- Allows entry when labor is available but not oversupplied
- Reflects that firms need *meaningful* labor availability to succeed
- Aligns with historical lows during economic booms (pre-COVID 2020: 3.5%)

---

## Summary of Changes

| Parameter | Current | Recommended | Rationale |
|-----------|---------|-------------|-----------|
| `min_firm_employees` | 5 | 5 (keep) | Already realistic; micro-firms have high failure rates |
| `min_unemployment_for_entry` | 0.02 | 0.035 | 2% is below frictional unemployment; 3.5% allows realistic labor availability |

---

## Sources

- BLS Business Employment Dynamics: https://www.bls.gov/bdm/
- SBA Size Standards: https://www.sba.gov/document/support-table-size-standards
- FRED Natural Rate of Unemployment (NROU): https://fred.stlouisfed.org/series/NROU
- University of Maryland entrepreneurship research: http://econweb.umd.edu/~garcia/files/JMP_latestdraft.pdf
- Brookings Institution NAIRU analysis: https://www.brookings.edu/wp-content/uploads/2024/09/17160-BPEA-BPEA-FA24_WEB_MichaillatSaez.pdf
