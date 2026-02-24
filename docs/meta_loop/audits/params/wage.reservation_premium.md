# Wage Parameter Audit: reservation_premium

## Current Value
- **Value:** 1.10 (10% above reference wage)
- **Type:** Float64 multiplier
- **Where Used:** `src/econsim/dynamics/wage_dynamics.jl` line 311:
  ```julia
  h.reservation_wage = h.wage * params.reservation_premium
  ```

## Real-World Evidence

### Job Switcher Wage Premiums
| Study | Premium | Notes |
|-------|---------|-------|
| Ireland (Central Bank, 2024) | 7.5% raw, 2.3-2.4% controlled | Raw gains vs. controlled for demographics |
| US (various) | 2-10% | Pro-cyclical, peaks in tight labor markets |
| ADP 2026 data | 1.9 pp median | Gap between job-changers vs. stayers |

### Key Academic Findings
- **Krueger & Mueller (2016)** studied *unemployed* reservation wages — not employed workers switching jobs. Their finding that initial reservation wages are ~25% *below* prior wages is about setting initial expectations, not job-to-job premiums.
- Job switchers typically earn **2-10% more** than comparable stayers, with controlled estimates around **2-4%**.
- The premium is **pro-cyclical**: higher in tight labor markets (peaked ~4% in 2022), lower in slack markets.

## Assessment
🟡 **Needs Adjustment (Slightly High)**

The current value of 10% is on the **high end** of the empirical range (2-10%). While 10% could occur in very tight labor markets, as a baseline parameter it may:
- Overstate the premium needed to induce job switches
- Make workers too "picky" about moving, reducing labor market churning
- Be more appropriate for boom conditions than long-run average

**Recommended Value:** **1.05** (5% premium)

Rationale: A 5% premium aligns with the controlled empirical estimates (2.3-4%) while providing a modest buffer. This creates more realistic job-switching behavior without overstating labor market frictions.

## Plain English

This parameter controls how much extra money an employed worker wants before they'll leave their current job for a new one. Think of it as the "I'm comfortable where I am, what's the extra reward to make me move?" factor.

The current setting says workers want 10% more to switch jobs. But research shows most workers actually get about 2-5% more when they change jobs (after accounting for age, education, and other factors). The 10% figure is more typical of very tight labor markets, not an average year.

We recommend setting it to 5%. This means workers will consider moving for a modest raise, which matches what happens in the real world. This keeps the labor market fluid — people switch jobs enough to spread skills and innovation around, but not so much that everyone's constantly job-hopping.

## Sources
- Krueger & Mueller (2016) "A Contribution to the Empirics of Reservation Wages" — AEJ: Economic Policy
- Central Bank of Ireland (2024) "Job Switching Wage Premium" — RT24/07
- ADP Research Institute "Pay Trends to Watch 2026"
- Chicago Fed Letter 2015:337 on job switching and wage growth
