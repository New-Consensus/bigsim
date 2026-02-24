# Audit Report: `param.labor_force.init_discouraged_rate`

## Current Value
**0.03 (3%)**

## What This Means (Plain English)
These are people who've essentially given up looking for work — not because they don't want a job, but because they've been rejected so many times they've stopped trying. The BLS calls them "discouraged workers": they're part of the broader "marginally attached" group who wanted a job, searched in the past year, but quit looking in the last 4 weeks because they believed no work was available for them.

This matters because discouraged workers show up in the broader unemployment measures (U-4 and U-5) but not the official U-3 rate. They represent hidden labor market weakness — people who would work if given a chance. The tricky part is that this number swings dramatically with the business cycle: it nearly triples during recessions, then falls back in recoveries. So the "right" starting value depends heavily on where you think the economy is in the cycle.

## Real-World Evidence
According to BLS Current Population Survey (CPS) data via FRED series LNU05026645:

| Year | Discouraged Workers (thousands) | Working-Age Population (16+, millions) | Percentage |
|------|----------------------------------|----------------------------------------|------------|
| 2000 | 395 | ~211 | **0.19%** |
| 2005 | 425 | ~228 | **0.19%** |
| 2010 | 1,270 | ~237 | **0.54%** (recession peak) |
| 2015 | 595 | ~250 | **0.24%** |
| 2020 | 1,050 | ~260 | **0.40%** |
| 2024 | ~459 | ~265 | **~0.17%** |

Recent data (2025-2026): ~475,000 discouraged workers, roughly **0.18%** of working-age population.

## Historical Range (1985-2025)
- **Normal periods**: 0.15% – 0.25% (typical range)
- **Recession peaks**: 0.50% – 0.60% (2009-2010, 2020)
- **Overall range**: 0.15% to 0.60% of working-age population

## Assessment
⚠️ **Value is significantly overstated**

The current value of 3% is approximately **6-15 times higher** than real-world data. At 3%, the simulation would have ~7.5 million discouraged workers (assuming 250M working-age population), but in reality the US has never exceeded ~1.3 million even during the worst recessions.

## Recommended Value
**0.0025 (0.25%)**

This represents a realistic starting point for a normal economic period, roughly in line with 2015 conditions. It's slightly above the very lowest values (2000-2005) to account for structural labor market issues that persist even in good times.

## Sources
- BLS Current Population Survey, Table A-38 (discouraged workers)
- FRED series LNU05026645 (Not in Labor Force - Want a Job Now, Marginally Attached, Discouraged Workers)
- FRED series U4RATENSA (U-4 unemployment rate)
- BLS Employment Situation release, Table A-16
