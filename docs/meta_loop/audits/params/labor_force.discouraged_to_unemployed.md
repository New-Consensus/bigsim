# Audit Report: Discouraged-to-Unemployed Transition Rates

## Current Values

| Parameter | Current Value | Description |
|-----------|---------------|-------------|
| `discouraged_to_unemployed_base` | 0.01 (1%) | Monthly transition in normal times |
| `discouraged_to_unemployed_boom` | 0.03 (3%) | Monthly transition when unemployment < 4% |
| `discouraged_to_unemployed_random` | 0.005 (0.5%) | Spontaneous monthly re-entry |

## What This Means (Plain English)

Once someone has given up looking for work, what brings them back? Three things in our model:
- **Normal gradual re-entry (1%/month):** In typical economic conditions, about 1% of discouraged workers start looking again each month — a slow trickle back as circumstances slowly improve
- **Hot job markets pulling people back (3%/month):** When unemployment drops below 4%, jobs become plentiful enough that even the discouraged get pulled back in at 3x the normal rate
- **Random life changes (0.5%/month):** Some people return to the labor force for unrelated reasons — a spouse's job, kids leaving the nest, inheritance, health changes — regardless of the job market

**Combined, in a normal economy about 1.5% of discouraged workers start looking again each month.** In a boom (unemployment < 4%), this jumps to about 3.5%.

The question is: are these rates realistic for the US economy?

## Real-World Evidence

### BLS CPS Gross Flows Data (January 2026)
From the Current Population Survey transition matrix:
- **NILF → Unemployed:** 2,087 thousand / 103,951 thousand = **~2.0% monthly**
- **NILF → Employed:** 4,619 thousand / 103,951 thousand = **~4.4% monthly**

*Note: These are aggregate flows for ALL NILF, not just discouraged workers. Discouraged workers are a subset (~475,000 people or ~0.28% of labor force).*

### Academic Research

**Elsby et al. (2010s):**
- N→U (NILF to unemployed) transition probabilities are **countercyclical** — more people flow from NILF to unemployment during recessions, not fewer
- This contradicts the simple "discouraged worker effect" story and suggests complex dynamics

**Barnichon & Figura:**
- Transition probabilities between labor force states vary significantly with the business cycle
- I→E (NILF to employed) transitions are procyclical and significant
- The participation margin accounts for ~1/3 of cyclical unemployment variation

### Historical Context
- Discouraged workers peaked at ~1.3 million during 2007-09 recession (from ~350k pre-recession)
- During COVID, discouraged workers spiked again, then fell as economy recovered
- Reentry tends to be gradual — discouraged workers don't all flood back immediately when unemployment falls

## Historical Range

| Metric | Value |
|--------|-------|
| Aggregate NILF→Unemployed | 1.5% - 2.5% (varies with cycle) |
| Aggregate NILF→Employed | 3.5% - 5.0% |
| Discouraged workers (normal) | ~350,000 - ~500,000 |
| Discouraged workers (recession peak) | ~1.0M - ~1.5M |

## Assessment

**Verdict: ⚠️ NEEDS ADJUSTMENT**

The current **base rate of 1%** is reasonable and falls within the aggregate NILF→U range, but:
1. The **boom rate of 3%** when unemployment < 4% seems too low — if jobs are plentiful, discouraged workers would return at higher rates
2. The **random rate of 0.5%** is reasonable for life changes unrelated to the job market
3. **Combined 1.5%** in normal times is plausible but on the low end

The bigger issue: **discouraged workers specifically likely have higher re-entry rates than the aggregate NILF population** because they:
- Already have work experience
- Want to work (unlike general NILF)
- Are only "discouraged" about job availability, not work desire

## Recommended Values

| Parameter | Current | Recommended | Rationale |
|-----------|---------|-------------|-----------|
| `discouraged_to_unemployed_base` | 0.01 | **0.015 (1.5%)** | Slightly higher — discouraged workers are more job-ready than average NILF |
| `discouraged_to_unemployed_boom` | 0.03 | **0.05 (5%)** | Significantly higher — when jobs are plentiful, re-entry accelerates dramatically |
| `discouraged_to_unemployed_random` | 0.005 | **0.005 (0.5%)** | Keep unchanged — reasonable for life circumstance changes |

**Rationale for boom increase:** When unemployment < 4%, the labor market is extremely tight. Discouraged workers (who want jobs but stopped looking) would be strongly pulled back. A 5% monthly rate means ~60% of discouraged workers would re-enter within a year of a boom — more realistic than the current ~30%.

## Sources

1. BLS CPS Gross Flows: https://www.bls.gov/web/empsit/cps_flows_current.htm
2. Elsby, Hobijn & Şahin (2010) - "The Labor Market in the Great Recession" - Brookings Papers
3. Barnichon & Figura - Research on labor force flows and participation cyclicality
4. BLS Economic News Release: https://www.bls.gov/news.release/empsit.nr0.htm
5. FRED Labor Force Flows: https://fred.stlouisfed.org/release?rid=334
