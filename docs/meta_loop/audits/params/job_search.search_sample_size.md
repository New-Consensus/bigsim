# Parameter Audit: `param.job_search.search_sample_size`

## Current Value
**3** (integer) — Workers sample 3 firms when searching for a job and compare wage offers.

## Plain English
This parameter controls how many job opportunities a worker considers before making a decision. Think of it like apartment hunting — a worker with sample_size = 3 will tour 3 different "buildings" (firms) before deciding where to take a, most workers job. In reality receive far fewer offers — about one offer every 3-4 months according to academic research. The model uses 3 as a "reduced-form" parameter, meaning it's not meant to be literally realistic (workers don't actually get 3 offers per month) but rather to make the overall job market behave correctly. With a sample size of 3, workers can compare and pick the best offer, which creates wage dispersion and drives the wage negotiation dynamics that power the model's labor market. Keeping this at 3 is a modeling choice to generate realistic matching outcomes rather than literal offer rates.

## Real-World Evidence

### Direct Evidence on Offers Received
- **Offer arrival rate**: One empirical study estimates ~0.067 offers per week (~0.27/month), meaning the average job seeker receives roughly **one offer every 3-4 months**.[^1]
- **Job finding rate**: Shimer's (2005) calibration uses ~45% annual (~3.75% monthly) job finding rate for unemployed workers.[^2]
- **Applications → Offers conversion**: Unemployed workers send ~9 applications/month, but only ~2-3% result in interviews, and it takes 10-20 interviews per offer (~221-300 applications per offer).[^3]

### Search Intensity Data
- **Unemployed workers**: ~9 job applications per month, 12+ hours/week searching.[^4]
- **Employed workers**: Much lower — ~1 hour/week searching, ~1 application/month.[^4]
- **Quits rate** (JOLTS): ~2.0% monthly in 2025, down from 3.5% in 2021-2022.[^5]

### Key Academic Frameworks
- **Burdett-Mortensen model**: Treats offer arrival as a Poisson process; no fixed "number sampled" — it's stochastic based on market tightness.
- **Postel-Vinay & Robin**: Job offer arrival rates vary by worker type; mobility probability on outside offer ~50% (Jolivet et al. 2006).[^6]

## Historical Range (1985-2025)

| Period | Search Behavior | Implications for Sample Size |
|--------|-----------------|------------------------------|
| **1985-1995** (Pre-internet) | Fewer applications, more direct outreach, networking dominant | Fewer total applications but potentially higher offer rate per application |
| **1995-2005** (Job boards emerge) | Online applications surge (~1 in 5 companies recruiting online by 1997) | Massive increase in competition; offer rates per applicant likely fell |
| **2005-2025** (Mobile/internet) | 250+ applications per posting typical; resume floods; automated screening | Lower offer probability per application; more time between offers |

The **fundamental offer arrival rate** (offers received per month) has likely *decreased* due to increased competition from online applications, not increased.

## Assessment

🟡 **Needs Review**

**Reasoning:**
- The empirical offer arrival rate (~0.27/month or ~1 offer per 3-4 months) is far below 3 offers per search episode.
- If `search_sample_size = 3` represents **offers received per search**, this is **unrealistic** — the typical worker does not receive 3 wage offers in a month.
- However, if this parameter represents **firms contacted** or **prospective opportunities evaluated** (including applications, interviews in progress, etc.), it may be a reasonable reduced-form proxy for effective search intensity.
- The parameter's purpose is to produce realistic *matching outcomes*, not literal offer counts. The question is whether the model with `search_sample_size = 3` generates realistic job-finding rates and wage dispersion.

**Key uncertainty:**
- Without calibration testing, it's difficult to know whether this parameter produces empirically accurate job-finding rates and wage distributions.
- The value could be too high (overstating search intensity) or appropriately calibrated (representing effective matching beyond literal offers).

## Recommended Value

If the goal is literal realism (matching empirical offer arrival rates):
- **Recommended: 1** (or allow stochastic variation around 0.25-0.5)

If the goal is maintaining realistic *model outcomes* while using a reduced-form shortcut:
- **Keep at 3** but add documentation that this is a reduced-form parameter capturing effective search intensity beyond literal offers, and validate against labor market moments (quits rate, job-finding rate, wage dispersion).

## Sources

[^1]: Stanford I-RISE / Hall (2012): "Viewing Job-Seekers" — estimates ~0.067 offers/week (~0.27/month). https://web.stanford.edu/~rehall/Viewing%20Job-Seekers%202012

[^2]: Shimer (2005): "The Crysparity of Unemployment and Vacancies in the United States" — job finding rate ~45% annually. https://www.nber.org/system/files/working_papers/w11888/w11888.pdf

[^3]: CareerPlug / Zippia job search statistics (2024-2025): ~2-3% interview rate, 10-20 interviews per offer, 221-300 applications per offer. https://teamstage.io/job-interview-statistics/

[^4]: Chicago Fed (2020): Unemployed workers send >9 applications/month, search 12+ hours/week; employed workers ~1 hour/week, 1 application/month. https://www.chicagofed.org/publications/chicago-fed-letter/2020/441

[^5]: BLS JOLTS data (2025): Quits rate ~2.0% monthly. https://www.bls.gov/jlt/

[^6]: Jolivet, Postel-Vinay & Robin (2006): Mobility probability upon outside offer τ = 0.5. https://www.aeaweb.org/articles?id=10.1257%2Faer.104.6.1551
