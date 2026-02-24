# Audit Report: `param.labor_force.max_layoff_rate`

## Current Value
**0.02 (2% per month)**

## What This Means (Plain English)
This is the speed limit for layoffs — even if a company is in deep trouble, it can only fire 2% of its workers per month. Think of it as the "worst month" cap. The question is: in real recessions, do companies actually fire faster than 2% in a single month? During COVID in April 2020, what actually happened?

## Real-World Evidence
BLS JOLTS data shows monthly layoffs and discharges rates (seasonally adjusted, total nonfarm):

| Period | Peak Monthly Rate | Notes |
|--------|-------------------|-------|
| 2008-2009 Financial Crisis | **1.8–2.0%** | Nov 2008–Jan 2009; sustained 1.5%+ in H2 2008 |
| COVID-19 (April 2020) | **1.4%** | Acute but short-lived spike |
| Recent (2024–2025) | ~1.1% | Stable, below historical peaks |

The 2008–2009 crisis was the worst in recent history, with manufacturing and construction driving peaks of ~2,400–2,600 thousand layoffs in a single month (~2% of employment).

WARN Act data shows mass layoff events (50+ workers per establishment) peaked at 2,333 events in November 2008, but these are aggregate events, not firm-level percentages.

## Historical Range (1985–2025)
- **Pre-2000:** Typical monthly layoff rates averaged 1.0–1.3%
- **2000 recession:** ~1.5%
- **2008–2009:** **1.8–2.0%** (historical maximum)
- **2020 COVID:** 1.4% (sharp but brief)
- **2021–2025:** 1.0–1.3% (post-pandemic normalization)

## Assessment
🟡 **MARGINAL** — The current value of 2% sits at the absolute upper bound of historical experience (2008–2009 crisis peak). It's defensible as a "worst-case" cap but is at the edge of plausibility. COVID showed 1.4% was sufficient for an acute shock. A slightly lower value would be more realistic while still allowing extreme scenarios.

## Recommended Value
**0.015 (1.5%)** — This provides a more realistic upper bound based on:
- COVID peak was only 1.4%
- 2008–2009 crisis peaked at ~1.8–2.0%, but 2% was rare and brief
- 1.5% still allows for severe recessions while being more grounded in typical crisis behavior

Alternatively, keep 2% if the model needs to capture "tail risk" scenarios at the absolute edge of historical experience.

## Sources
1. BLS JOLTS: JTULDL (layoffs and discharges rate) — https://fred.stlouisfed.org/series/JTULDL
2. BLS JOLTS: JTSLDL (layoffs levels in thousands) — https://fred.stlouisfed.org/series/JTSLDL
3. BLS Mass Layoff Statistics (MLS) — https://www.bls.gov/mls/
4. BLS Extended Mass Layoffs 2008–2009 — https://www.bls.gov/opub/reports/mass-layoffs/archive/extended_mass_layoffs2008.pdf
5. EPI JOLTS Analysis — https://www.epi.org/indicators/jolts/
