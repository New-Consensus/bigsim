# Labor Force Status Feature Plan

## Goal
Add realistic labor force participation to the model. Currently every household is binary (employed/not). In reality, ~37% of working-age adults are "not in the labor force" — they're not unemployed, they're caregivers, discouraged workers, students, etc.

This lets us report U-3 (official unemployment), U-6 (broad), and labor force participation rate — making our numbers directly comparable to real-world data and showing how official stats hide the true pain of recessions.

## Real-World Data

### Labor Force Participation Rate (LFPR)
- US LFPR: ~62.5% (2024)
- Peak: ~67% (2000)
- Of those NOT in labor force (~100M):
  - Retirees: ~55M (we already model separately)
  - Disabled: ~11M (we already model separately)
  - Stay-at-home parents/caregivers: ~10-12M
  - Discouraged workers: ~5-7M (broadly defined; official BLS count ~500K is very narrow)
  - Full-time students: ~15-20M
  - Other: ~10M

### For Our Model (excluding retirees/disabled we already have)
Among our working-age, non-disabled, non-retired households:
- **Caregivers**: ~7-8% of working-age adults (stay-at-home parents)
- **Discouraged**: ~3-5% (broadly defined — stopped looking)
- **Active labor force**: ~87-90% of working-age adults

### Key Constraint from Zack
Do NOT make caregiver status more likely for low-wage households unless supported by data. Research shows caregiving is roughly evenly distributed across income levels (both high-income "can afford to" and low-income "childcare costs too much" effects exist, roughly canceling out).

## Architecture

### New Labor Status Field
Add to Household struct:
```julia
labor_status::Symbol  # :employed, :unemployed, :caregiver, :discouraged
```

### Initialization (Stage 1)
- ~7% of households start as `:caregiver` (income-neutral selection)
- ~3% start as `:discouraged` (slightly biased toward previously lower-wage)
- ~5% start as `:unemployed` (existing behavior, but now explicit)
- ~85% start as `:employed`

### Transition Logic (Stage 2)
Monthly transitions:

**Employed → Caregiver**:
- Small monthly probability (~0.1%) for any employed household
- Not income-dependent
- Represents life changes (new baby, eldercare need)

**Caregiver → Employed**:
- Monthly re-entry probability (~0.5-1%)
- Represents kids growing up, eldercare ending
- Average caregiver duration: ~5-8 years (matches real data)

**Unemployed → Discouraged**:
- After 6+ months unemployed: ~5% monthly chance of becoming discouraged
- After 12+ months: ~10% monthly chance
- Represents giving up the job search

**Discouraged → Employed**:
- When unemployment rate is low (<5%): ~2% monthly re-entry
- When economy is booming: ~3-4% monthly re-entry
- Discouraged workers DO come back when jobs are plentiful

**Discouraged → Unemployed**:
- ~1% monthly (start looking again)

### Metrics (Stage 3)
Add to StepMetrics:
- `unemployment_rate_u3::Float64` — unemployed / (employed + unemployed) — official rate
- `unemployment_rate_u6::Float64` — (unemployed + discouraged) / (employed + unemployed + discouraged) — broad rate
- `labor_force_participation::Float64` — (employed + unemployed) / total_working_age
- `n_caregivers::Int` — count
- `n_discouraged::Int` — count
- Keep existing `unemployment_rate` as-is (it becomes equivalent to U-3)

### Dashboard (Stage 4)
- Update Unemployment Rate chart to show BOTH U-3 and U-6 lines
- Add Labor Force Participation Rate as a separate chart or combined
- Color coding: U-3 in blue, U-6 in red/orange

## Task Breakdown

### Task 1: Julia Model Changes (Sub-agent)
Files to modify:
- `src/econsim/types/economy.jl` — Add labor_status to Household, add LaborParams struct
- `src/econsim/step.jl` — Add process_labor_transitions! function, call it in step
- `src/econsim/metrics.jl` — Add U-3, U-6, LFPR, n_caregivers, n_discouraged to StepMetrics
- `src/econsim/presets/real_us_economy.jl` — Add labor params to preset

Deliverable: Model compiles, runs, reports U-3/U-6/LFPR in metrics. Run diagnostic with seed 42 to verify.

### Task 2: Dashboard Changes (Sub-agent, after Task 1)
Files to modify:
- `src/econsim_server.jl` — Include new metrics in API response
- `src/dashboard/src/components/EconSimCharts.tsx` — Update unemployment chart with U-3/U-6 dual lines

Deliverable: Dashboard shows U-3 and U-6 on the unemployment chart.

## Success Criteria
- U-3 (official) unemployment: ~4-5% in normal times, ~8-10% in recessions
- U-6 (broad): ~8-10% in normal times, ~15-20% in recessions
- LFPR: ~85-90% of working-age (excluding retirees/disabled we model separately)
- Caregivers: ~7-8% of working-age
- Discouraged: ~3-5% in normal times, spikes during recessions
- Existing model behavior (GDP, crashes, bailouts) largely unchanged
