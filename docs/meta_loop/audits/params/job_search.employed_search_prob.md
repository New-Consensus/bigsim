# Realism Audit: param.job_search.employed_search_prob

## Current Value
0.10 (10% of employed workers search each month)

## Plain English
This parameter controls how often employed workers secretly look for a better job. Think of it as the "window shopping" rate — at 10%, about 1 in 10 workers are always browsing for better opportunities. The reason this matters: job switching is the main way workers negotiate higher wages. If too few people search, wage growth stalls and the labor market becomes stagnant. The current value of 10% was originally set to generate higher turnover in the simulation, but research shows only about 4.3% of employed workers actually search at any given time (Federal Reserve analysis of Census data). Younger workers search more (nearly 7% of 16-24 year-olds), while workers over 45 search much less (about 2.3%). The gap between searchers (4.3%) and actual quits (~2%) suggests roughly half of searchers eventually follow through with a job change.

## Real-World Evidence

### Key Finding: ~4.3% of Employed Workers Search Monthly
According to Federal Reserve Bank of San Francisco analysis of Current Population Survey (CPS) data (circa 2005):
- **4.3%** of employed U.S. wage and salary workers actively search for a new job at any given time
- This is a point-in-time prevalence, not an annualized rate

### Demographic Variation (CPS Data):
- **Younger workers (16-24)**: Nearly **7%** search while employed
- **Recent college graduates (22-27)**: **9.6%** search
- **Workers aged 45+**: About **2.3%** search

### BLS JOLTS Quits Rate (Complementary Evidence):
The BLS JOLTS survey provides monthly quits rates (~2.0% currently), which represents workers who *actually quit* each month. This is a subset of searchers—only those who find a sufficiently better offer and follow through. The gap between searchers (4.3%) and quitters (2%) suggests roughly half of job searchers convert to actual job changes.

## Historical Range (1985-2025)

### Quits Rate (BLS JOLTS, 2000-2025):
| Period | Quits Rate | Context |
|--------|------------|---------|
| 2000 | ~2.1% | Late expansion |
| 2005 | ~2.0% | Housing boom |
| 2010 | ~1.9% | Post-Great Recession |
| 2015 | ~2.1% | Expansion |
| 2020 | ~1.9% | COVID disruption |
| 2021-2022 | ~3-4% | Post-pandemic labor shortage |
| 2024-2025 | ~2.0% | Normalization |

- **Historical low**: 1.2% (August 2009, Great Recession)
- **Historical high**: ~3.0% (November 2021)

Note: JOLTS data only exists from December 2000 onward. No direct pre-2000 time series for quits, though related turnover metrics exist.

### Job Search Rate Trends:
Limited long-term data exists specifically for *search behavior* among the employed. The 4.3% figure from ~2005 appears reasonably stable based on repeated academic use. Google Trends for job-search-related queries show 2024-2025 at 20-year highs, suggesting increased search activity in the tight post-pandemic labor market.

## Assessment

🟡 **Needs Review** — The 10% base probability appears roughly **2x too high** relative to empirical estimates.

### Reasoning:

1. **Empirical search rate**: ~4.3% of employed workers actively search at any given time (FRBSF/CPS)

2. **Quits rate context**: Only ~2% of employed workers quit monthly, suggesting roughly half of searchers convert to quits. If 10% searched, we'd expect quits closer to 5% (assuming similar conversion rates), but quits are only 2%.

3. **Code adjustments**: The 10% is a *base* probability that gets reduced by:
   - Up to 70% in high-unemployment periods (caution factor)
   - 80-90% for government/nonprofit/religious workers
   - Only applies after minimum tenure threshold
   
   Even with these reductions, 10% as a starting point seems elevated.

4. **Cross-check with demographics**: The 10% matches the search rate of *young workers* (16-24) and *recent graduates* (22-27), but these are a small fraction of the workforce. The overall employed population includes many older, established workers who search much less frequently (~2.3% for 45+).

## Recommended Value

**Recommend: 0.04 to 0.05 (4-5%)**

Rationale:
- Aligns with the ~4.3% empirical estimate from CPS data
- Leaves room for the existing adjustment mechanisms (unemployment caution, sector factors) to further reduce search in appropriate contexts
- A lower base more accurately reflects that most employed workers are not actively job hunting at any given time
- The 10% value may have been set to generate higher turnover in the model; if that's the goal, it should be achieved through other mechanisms (e.g., search effectiveness, quit threshold) rather than inflated search probability

If the model's intended behavior is to have *higher* job turnover than the real economy (for某种 reason), that should be documented explicitly rather than using an unrealistically high search probability.

## Sources

1. **Federal Reserve Bank of San Francisco** — Analysis of CPS data on employed job searchers
   - https://www.frbsf.org/research-and-insights/publications/economic-letter/2015/03/labor-market-turnover-new-hire-recruitment/

2. **BLS JOLTS** — Job Openings and Labor Turnover Survey
   - https://www.bls.gov/jlt/
   - https://fred.stlouisfed.org/series/JTSQUR (Quits Rate series)

3. **Trading Economics** — Historical quits rate data
   - https://tradingeconomics.com/united-states/job-quits-rate

4. **BLS Current Population Survey** — Labor force microdata
   - https://www.bls.gov/cps/

5. **YCharts** — US Quits Rate historical data
   - https://ycharts.com/indicators/us_quits_rate_total_nonfarm
