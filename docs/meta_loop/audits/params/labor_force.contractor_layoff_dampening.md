# Parameter Audit: `labor_force.contractor_layoff_dampening`

## Current Value
**0.70 (70%)** — Government contractors fire workers at this fraction of the normal max layoff rate. With `max_layoff_rate = 2%`, contractors can lay off at most 1.4% per period vs. 2% for regular private sector.

---

## What This Means (Plain English)

Government contractors — companies like Lockheed Martin, Booz Allen, Raytheon, or firms that build highways for state governments — tend to have more stable employment than purely private-sector companies. Why? Their revenue comes from government contracts that span years, not from competitive markets that can turn on a dime. Even during the 2008-2009 Great Recession, defense contractors remained relatively stable because military spending continued. 

This parameter says contractors fire at **70% of the max rate** — so if the economy is tanking and normal companies are laying off 2% of workers per month, contractors only lay off 1.4%. They're not immune to downturns, but they're buffered by longer-term government commitments.

---

## Real-World Evidence

### Defense Contractors During 2008-2009 Recession
- Government contracting sector was "less affected" than staffing, manufacturing, and construction
- Global staffing revenues fell 12% (2007-2009), temp employment dropped 11.6%, but defense contracts remained stable due to consistent public funding
- Major defense contractors (Lockheed, Boeing, Raytheon) saw workforce peaks around 2008; the 14% decline came later (through 2014), driven by post-recession sequestration rather than the recession itself
- Federal employment actually rose 5% from Feb 2008 to late 2009, contrasting with 6.9% decline in manufacturing

### Recent Data (2023-2026)
- Professional services (NAICS 54), which includes many government contractors: unemployment rate 3.0-3.2% (late 2025) — very low by historical standards
- Defense contractors showed no major layoffs in 2025-2026 despite federal budget pressures under DOGE
- Federal government cuts (308,167 jobs in 2025) primarily affected direct federal employees, not contractors
- One defense contractor (Systems Planning & Analysis) actually *added* 1,200 jobs in 2025

### Data Limitations
- BLS does not specifically track "government contractors" as a separate industry category
- They're counted within private sector employment, making direct comparison difficult
- Best available proxies: defense contractors, professional services sector, government-related employment

---

## Historical Range (1985| Period | Contractor-2025)

 Stability | Context |
|--------|---------------------|---------|
| 1985-2001 | High | Cold War defense spending; stable contractor workforce |
| 2001-2008 | High | Post-9/11 defense boom; increased contractor reliance |
| 2008-2012 | Moderate-High | Recession stability, but sequestration loomed |
| 2013-2019 | Moderate | Sequestration cuts (2013), but contractors adapted |
| 2020-2021 | Moderate | COVID shock, then rapid recovery |
| 2022-2025 | High | Strong defense budgets, despite recent federal cuts |

The overall pattern: government contractors have consistently shown more employment stability than the broader private sector, with the main disruptions coming from policy changes (sequestration) rather than business cycle downturns.

---

## Assessment

🟡 **Marginal Case for Change**

The current value of 0.70 reflects that contractors fire at 70% of the normal max rate — roughly 30% more stable than general private sector. This is **broadly consistent** with the evidence:

- Defense contractors were notably stable during 2008-2009 (relative to manufacturing/temp workers)
- Professional services unemployment stays low (3%)
- Recent federal cuts hit direct employees, not contractors significantly

**However**, the evidence suggests contractors may actually be *more* stable than 70% implies — perhaps 50-60% would be more accurate for the most defense-heavy contractors. The current value treats all contractors uniformly, which may overstate layoff sensitivity for stable defense firms.

---

## Recommended Value

**Keep at 0.70** or consider lowering to **0.60** if you want to model defense-heavy contractors as more stable.

**Rationale for keeping 0.70:**
1. The parameter applies to *all* government contractors, not just defense — includes lower-skill firms (janitorial, construction) that may have higher turnover
2. 70% already captures meaningful stability relative to pure private sector
3. No strong evidence that 70% is wildly off — BLS simply doesn't track this precisely

**Rationale for lowering to 0.60 (optional):**
- Defense contractors specifically show very high stability (nearly recession-proof during 2008-2009)
- If the simulation aims to capture the "insulation" effect more precisely, 60% would better reflect the upper bound of contractor stability

---

## Sources

1. BLS JOLTS data (layoffs/discharges rate 1.1% nationally, Dec 2025)
2. BLS Employment Situation (federal -327,000 jobs since Oct 2024)
3. Politico: "Defense Industry Shrinking" (2014) — post-sequestration workforce declines
4. RecruiterFlow: Great Recession analysis — government contracting stability
5. BLS NAICS 54 data — professional services unemployment 3.0-3.2% (late 2025)
6. Virginia Business: "Contractor Backs Retrenchment by Growing" (2025) — defense contractor hiring
7. DOL Budget FY2026 — federal workforce data
8. Brookings: "The Closing of the Jobs Gap" — recession recovery employment data

---

## Metadata
- **Audit date:** 2026-02-24
- **Parameter location:** `/home/zack/repos/beforeit-sim/src/econsim/types/economy.jl` line 56
- **Related parameters:** `max_layoff_rate` (0.02), `contractor_employment_share` (0.058)
