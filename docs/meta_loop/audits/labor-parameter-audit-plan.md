# Labor Parameter Realism Audit — Analysis & Plan

> **Date:** 2026-02-24
> **Status:** Planning Phase (no code/parameter changes)
> **Scope:** All labor-market-related parameters in BeforeIT-Sim

---

## Table of Contents

1. [Complete Labor Parameter Inventory](#1-complete-labor-parameter-inventory)
2. [Logical Parameter Clusters](#2-logical-parameter-clusters)
3. [Impact Analysis — Which Parameters Matter Most](#3-impact-analysis)
4. [Realism Assessment — What "Realistic" Means Per Group](#4-realism-assessment)
5. [Red Flags — Obviously Wrong at First Glance](#5-red-flags)
6. [Parameter Dependencies & Interactions](#6-parameter-dependencies--interactions)
7. [Multi-Phase Audit Plan](#7-multi-phase-audit-plan)

---

## 1. Complete Labor Parameter Inventory

### 1A. LaborForceParams (17 parameters)

| # | Parameter | Default | Units | Description |
|---|-----------|---------|-------|-------------|
| 1 | `init_caregiver_rate` | 0.07 | fraction | 7% start as caregivers |
| 2 | `init_discouraged_rate` | 0.03 | fraction | 3% start as discouraged |
| 3 | `employed_to_caregiver` | 0.001 | monthly prob | 0.1% monthly transition rate |
| 4 | `caregiver_to_unemployed` | 0.012 | monthly prob | Caregiver → employed re-entry (legacy name) |
| 5 | `unemployed_to_discouraged_base` | 0.04 | monthly prob | 4% monthly base discouragement rate |
| 6 | `unemployed_to_discouraged_6mo` | 0.05 | monthly prob | 5% monthly after 6mo unemployed |
| 7 | `unemployed_to_discouraged_12mo` | 0.10 | monthly prob | 10% monthly after 12mo unemployed |
| 8 | `discouraged_to_unemployed_base` | 0.01 | monthly prob | 1% monthly re-entry in normal times |
| 9 | `discouraged_to_unemployed_boom` | 0.03 | monthly prob | 3% monthly when unemp < 4% |
| 10 | `discouraged_to_unemployed_random` | 0.005 | monthly prob | 0.5% rare spontaneous re-entry |
| 11 | `feasible_lfpr_floor` | 0.45 | fraction | Soft LFPR lower guardrail |
| 12 | `feasible_lfpr_floor_emergency` | 0.40 | fraction | Emergency LFPR floor |
| 13 | `feasible_lfpr_ceiling` | 0.80 | fraction | Soft LFPR upper guardrail |
| 14 | `feasible_u3_ceiling` | 0.30 | fraction | Soft U3 upper guardrail |
| 15 | `feasibility_feedback_gain` | 8.0 | dimensionless | Feedback intensity near guardrails |
| 16 | `max_layoff_rate` | 0.02 | monthly fraction | Max 2% of workforce laid off per period |
| 17 | `contractor_layoff_dampening` | 0.70 | multiplier | Govt contractors fire at 70% of max rate |

### 1B. WageParams (15 parameters)

| # | Parameter | Default | Units | Description |
|---|-----------|---------|-------|-------------|
| 18 | `base_wage` | 2075.0 | $/month | 1986 US median monthly household income |
| 19 | `min_wage` | 558.0 | $/month | 1986 federal minimum wage ($3.35/hr × 167 hrs/mo) |
| 20 | `wage_adjustment_speed` | 0.02 | fraction/month | Max firm wage adjustment per period |
| 21 | `max_wage_increase` | 0.003 | fraction/month | 0.3%/mo ≈ 3.6%/yr cap |
| 22 | `max_wage_decrease` | 0.005 | fraction/month | 0.5%/mo decline cap |
| 23 | `downward_stickiness` | 0.5 | multiplier | Wages fall at 50% of upward speed |
| 24 | `reservation_premium` | 1.05 | multiplier | Workers want 5% premium to switch |
| 25 | `reservation_decay_rate` | 0.02 | fraction/month | Unemployed lower expectations 2%/mo |
| 26 | `target_cola_monthly` | 0.003 | fraction/month | 3.6%/yr institutional wage floor |
| 27 | `cola_severe_slack_threshold` | 0.10 | fraction | U-rate above this → minimal COLA |
| 28 | `cola_severe_slack_rate` | 0.30 | multiplier | COLA at 30% of normal in severe slack |
| 29 | `cola_scaling_threshold` | 0.06 | fraction | U-rate above this → COLA scales down |
| 30 | `cola_scaling_coefficient` | 0.70 | dimensionless | COLA interpolation coefficient |
| 31 | `cola_scaling_range` | 0.04 | fraction | COLA interpolation denominator |
| 32 | `cola_margin_threshold` | 0.10 | fraction | Firm margin above this → full COLA |

### 1C. JobSearchParams (11 parameters)

| # | Parameter | Default | Units | Description |
|---|-----------|---------|-------|-------------|
| 33 | `employed_search_prob` | 0.10 | monthly prob | 10% of employed workers search each month |
| 34 | `unemployed_search_prob` | 1.0 | monthly prob | All unemployed search |
| 35 | `search_sample_size` | 3 | count | Firms sampled per search |
| 36 | `quit_threshold` | 0.10 | fraction | Quit if offer is 10% better |
| 37 | `min_tenure_to_quit` | 3 | months | Must work 3 months before quitting |
| 38 | `wage_posting_adjustment` | 0.005 | fraction/month | Max 0.5% posted wage change/period |
| 39 | `target_turnover` | 0.02 | monthly fraction | 2% monthly turnover is "normal" |
| 40 | `turnover_ema_alpha` | 0.3 | dimensionless | EMA smoothing for turnover rate |
| 41 | `raise_existing_wages` | true | boolean | Whether existing employees get raises |
| 42 | `existing_wage_catch_up` | 0.3 | fraction/month | Existing wages move 30% toward posted |
| 43 | `wage_dispersion` (init) | 0.10 | fraction | ±10% initial within-sector wage spread |

### 1D. FiscalLaborStabilizerParams (7 core + 25 debt sub-params)

| # | Parameter | Default | Units | Description |
|---|-----------|---------|-------|-------------|
| 44 | `enabled` | true | boolean | Whether fiscal-labor coupling is active |
| 45 | `u3_target` | 0.03 | fraction | Slack target for stabilizer activation |
| 46 | `u3_response_gain` | 0.8 | multiplier | Transfer uplift per 1.0 U3 gap |
| 47 | `debt_brake_start` | 0.15 | ratio | Start tapering at 15% debt/GDP |
| 48 | `debt_brake_full` | 0.60 | ratio | Full suppression at 60% debt/GDP |
| 49 | `max_transfer_uplift` | 0.10 | fraction | Cap at +10% above baseline transfers |
| 50 | `smoothing_months` | 6 | months | EMA horizon for multiplier smoothing |

*Plus 25 debt-related sub-parameters (revenue stabilizer, primary balance, stock levy, surplus target) — see FiscalLaborStabilizerParams in types/economy.jl.*

### 1E. SectorParams — Labor-Relevant Subset (24 parameters)

| # | Parameter | Default | Units | Description |
|---|-----------|---------|-------|-------------|
| 51 | `private_employment_share` | 0.695 | fraction | ~66% of employment |
| 52 | `contractor_employment_share` | 0.058 | fraction | ~5.8% |
| 53 | `nonprofit_employment_share` | 0.080 | fraction | ~8% |
| 54 | `government_employment_share` | 0.140 | fraction | ~14% |
| 55 | `religious_employment_share` | 0.014 | fraction | ~1.4% |
| 56 | `self_employed_share` | 0.014 | fraction | ~1.4% |
| 57-62 | `{sector}_wage_mult` | 0.70–1.0 | multiplier | Sector wage multipliers vs market |
| 63-67 | `{sector}_hiring_speed` | 0.3–1.0 | multiplier | Sector hiring speed vs private |
| 68-72 | `{sector}_firing_speed` | 0.3–1.0 | multiplier | Sector firing speed vs private |

### 1F. Hardcoded Constants in labor_market.jl

| # | Constant | Value | Description |
|---|----------|-------|-------------|
| H1 | `SALES_HISTORY_LENGTH` | 6 | Periods for demand forecasting EMA |
| H2 | `EMA_ALPHA` | 0.3 | Smoothing factor for demand EMA |
| H3 | `MAX_WORKFORCE_CHANGE_RATE` | 0.10 | Max workforce change per period |
| H4 | `MAX_LAYOFF_RATE` | 0.02 | Max layoff rate per period (also in params) |
| H5 | Natural separation rates | 0.2–2.0% | Sector-specific: private 2%, govt 1%, nonprofit 0.8%, religious 0.5%, self-employed 0.2% |
| H6 | Hiring cap schedule | varies | Piecewise function of unemployment rate |
| H7 | Match probability schedule | 0.60–0.95 | Piecewise function of unemployment rate |
| H8 | Sustainable wage growth cap | 0.0015/mo | ~1.8%/yr posted wage ceiling (in job_search.jl) |

### 1G. EconomyParams — Labor-Adjacent

| # | Parameter | Default | Description |
|---|-----------|---------|-------------|
| E1 | `init_employment_rate` | 0.930 | Initial 7% unemployment |
| E2 | `output_buffer` | 0.2 | Extra production beyond expected demand |
| E3 | `n_households` | 1000 | Agent count (affects matching dynamics) |
| E4 | `n_firms` | 80 | Firm count (affects search sample space) |

**Total parameter count: ~75 explicit parameters + ~8 hardcoded constants = ~83 labor-related knobs.**

---

## 2. Logical Parameter Clusters

### Cluster A: Initial Conditions & Calibration (6 params)
- `init_caregiver_rate`, `init_discouraged_rate`, `init_employment_rate`
- `base_wage`, `min_wage`, `wage_dispersion` (init)

**Purpose:** Set the starting state of the labor market at simulation t=0.

### Cluster B: Wage Dynamics (15 params)
- **Core:** `wage_adjustment_speed`, `max_wage_increase`, `max_wage_decrease`, `downward_stickiness`
- **COLA:** `target_cola_monthly`, `cola_severe_slack_threshold`, `cola_severe_slack_rate`, `cola_scaling_threshold`, `cola_scaling_coefficient`, `cola_scaling_range`, `cola_margin_threshold`
- **Reservation:** `reservation_premium`, `reservation_decay_rate`
- **Firm posted wages:** `wage_posting_adjustment`, sustainable wage cap (hardcoded 0.0015/mo)

**Purpose:** How wages adjust to labor market conditions. The most inflation-sensitive cluster.

### Cluster C: Job Search & Matching Frictions (11 params)
- `employed_search_prob`, `unemployed_search_prob`, `search_sample_size`
- `quit_threshold`, `min_tenure_to_quit`
- `target_turnover`, `turnover_ema_alpha`
- `raise_existing_wages`, `existing_wage_catch_up`
- Match probability schedule (hardcoded), hiring cap schedule (hardcoded)

**Purpose:** Govern frictional unemployment and job-to-job transitions.

### Cluster D: Labor Force Participation Transitions (10 params)
- `employed_to_caregiver`, `caregiver_to_unemployed`
- `unemployed_to_discouraged_base/6mo/12mo`
- `discouraged_to_unemployed_base/boom/random`

**Purpose:** Control LFPR dynamics and the discouraged worker margin.

### Cluster E: Hiring & Firing Mechanics (12 params)
- `max_layoff_rate`, `contractor_layoff_dampening`
- Natural separation rates (hardcoded by sector)
- `MAX_WORKFORCE_CHANGE_RATE` (hardcoded)
- Sector hiring/firing speed multipliers (10 params)
- Hiring cap schedule (hardcoded piecewise)

**Purpose:** How fast firms can adjust employment. Controls recession depth and recovery speed.

### Cluster F: Sector Employment Structure (12 params)
- Employment shares (6 sectors)
- Wage multipliers (6 sectors)

**Purpose:** Cross-sector composition of the labor market.

### Cluster G: Feasibility Guardrails (5 params)
- `feasible_lfpr_floor/ceiling`, `feasible_lfpr_floor_emergency`
- `feasible_u3_ceiling`, `feasibility_feedback_gain`

**Purpose:** Soft control bands to prevent labor-state drift into impossible territory.

### Cluster H: Fiscal-Labor Coupling (7+ params)
- `u3_target`, `u3_response_gain`, `max_transfer_uplift`
- Debt brake parameters, smoothing

**Purpose:** Automatic stabilizer intensity based on labor slack.

---

## 3. Impact Analysis — Which Parameters Matter Most

### Tier 1: High Impact (Drive Core Dynamics)

| Parameter | Why It Matters |
|-----------|---------------|
| `max_wage_increase` (0.003/mo) | **THE** wage-price spiral governor. Caps annual wage growth at ~3.6%. Too high → runaway inflation, too low → stagnant wages. |
| `max_layoff_rate` (0.02/mo) | **THE** recession depth governor. Limits how fast firms shed labor. At 2%/mo, a firm can halve its workforce in ~35 months. |
| `wage_adjustment_speed` (0.02) | Master sensitivity of wages to labor market tightness. Interacts with everything. |
| `target_cola_monthly` (0.003/mo) | Floor on nominal wage growth (~3.6%/yr). Directly sets the inflation anchor. |
| `init_employment_rate` (0.930) | Starting unemployment matters enormously for the first 24-month transient. |
| Hiring cap schedule (hardcoded) | THE determinant of recovery speed. Controls how fast unemployment can fall. |
| Natural separation rates (hardcoded) | Set the frictional unemployment floor. If private = 2%/mo and hiring cap = 3.3% at 4-5% unemp → frictional floor ≈ 4-5%. |

### Tier 2: Medium Impact (Shape Character of Dynamics)

| Parameter | Why It Matters |
|-----------|---------------|
| `downward_stickiness` (0.5) | Asymmetry between wage ups and downs. Governs recession wage dynamics. |
| `employed_search_prob` (0.10) | Drives job-to-job transitions (wage compression vs dispersion). |
| `search_sample_size` (3) | How efficient job matching is. More samples → tighter labor market. |
| `unemployed_to_discouraged_base/6mo/12mo` | Control the "hysteresis" of unemployment → permanent labor force exit. |
| `existing_wage_catch_up` (0.3) | How fast wage gains propagate within firms. |
| Sustainable wage cap (0.0015/mo hardcoded) | Secondary wage governor in job_search.jl. |
| Sector wage multipliers | Shape inequality and cross-sector wage structure. |

### Tier 3: Lower Impact (Fine-Tuning)

| Parameter | Why It Matters |
|-----------|---------------|
| `quit_threshold` (0.10) | How much better a job must be to induce quitting. |
| `min_tenure_to_quit` (3) | Mild friction on job-to-job transitions. |
| `reservation_premium` (1.05) | Worker wage expectations after employment. |
| `reservation_decay_rate` (0.02) | How fast the unemployed lower their standards. |
| `turnover_ema_alpha` (0.3) | Smoothing for firm turnover perception. |
| `contractor_layoff_dampening` (0.70) | Minor modifier for ~6% of employment. |
| COLA sub-params (scaling, margin threshold) | Fine-tune COLA behavior in edge cases. |
| Feasibility guardrails | Only matter in extreme scenarios (U3 > 30%, LFPR < 45%). |

---

## 4. Realism Assessment — What "Realistic" Means Per Group

### Cluster A: Initial Conditions

| Parameter | Current | Realistic Range | Assessment | Source |
|-----------|---------|-----------------|------------|--------|
| `init_caregiver_rate` | 7% | 5–8% | ✅ Plausible | CPS: ~5% of civilian pop is "not in labor force, want a job" + caregivers |
| `init_discouraged_rate` | 3% | 1–4% | ✅ Plausible | BLS: discouraged workers ~0.3% of civilian pop normally, but this model uses broader definition |
| `init_employment_rate` | 93% | 92–96% | ✅ Good for 1986 start | 1986 unemployment was ~7%, matching the 93% |
| `base_wage` | $2,075/mo | $1,800–2,200 | ✅ Good | 1986 median HH income ~$24,900/yr = $2,075/mo |
| `min_wage` | $558/mo | $550–560 | ✅ Correct | $3.35/hr × 167 hrs/mo = $559.45 |

**Verdict:** Initial conditions are well-calibrated for a 1986 US start.

### Cluster B: Wage Dynamics

| Parameter | Current | Realistic Range | Assessment | Source |
|-----------|---------|-----------------|------------|--------|
| `max_wage_increase` | 0.3%/mo = 3.6%/yr | 3–5%/yr normal | ⚠️ Slightly low | BLS ECI: nominal wage growth 3-5% in normal times, up to 6-7% in tight markets (2021-22) |
| `max_wage_decrease` | 0.5%/mo = 6%/yr | 2–6%/yr extreme | ⚠️ Potentially too fast | Wage cuts are rare; 6%/yr decline implies severe crisis |
| `wage_adjustment_speed` | 0.02 | 0.01–0.03 | ✅ Reasonable | Structural parameter, no direct empirical analog |
| `downward_stickiness` | 0.5 | 0.3–0.7 | ✅ Reasonable | Bewley (1999), Dickens et al. (2007): wages ~50-70% stickier downward |
| `target_cola_monthly` | 0.3%/mo = 3.6%/yr | 2–4%/yr | ⚠️ Slightly high for 1986 start | 1986 CPI was ~1.9%; COLA should track expected inflation, not exceed it by 2pp |
| `reservation_premium` | 1.05 | 1.05–1.15 | ✅ Conservative end | Hall & Mueller (2018): reservation wages ~5-20% above unemployment benefits |
| `reservation_decay_rate` | 0.02/mo | 0.01–0.03 | ✅ Plausible | Krueger & Mueller (2016): reservation wages decline ~5-7% over first year |

**Key concern:** The COLA target of 3.6%/yr is an *institutional* wage floor — it's above typical 1986-era CPI growth. This could be inflationary by design, or it could represent the combined effect of contractual raises + productivity gains. Needs careful verification against the simulation's inflation targets.

### Cluster C: Job Search & Matching

| Parameter | Current | Realistic Range | Assessment | Source |
|-----------|---------|-----------------|------------|--------|
| `employed_search_prob` | 10%/mo | 5–15%/mo | ✅ Plausible | Faberman et al. (2022): ~25% of employed search in any given quarter ≈ 8-10%/mo |
| `unemployed_search_prob` | 100% | 70–100% | ⚠️ Too high | Krueger & Mueller (2011): ~75% of unemployed actively search in any given week, but monthly = higher |
| `search_sample_size` | 3 | 2–8 | ✅ Low end | Structural; 3 firms per search is standard in ABM literature (Dawid et al., 2019) |
| `quit_threshold` | 10% | 5–20% | ✅ Reasonable | Job-to-job transitions typically require significant wage gain |
| `min_tenure_to_quit` | 3 months | 3–6 months | ✅ Low end | BLS: median tenure for job leavers ~12 months, but min is a floor not mean |
| `target_turnover` | 2%/mo | 2–4%/mo | ✅ Good | JOLTS: total separations ~3.5-4%/mo, but quits alone ~2-3% |
| `wage_posting_adjustment` | 0.5%/mo | 0.3–1.0%/mo | ✅ Reasonable | No direct empirical analog; structural |
| `existing_wage_catch_up` | 30%/mo | 10–50%/mo | ⚠️ Fast | 30% monthly catch-up means within-firm wage spreads close in ~3 months. Real firms adjust annually. |

**Key concern:** `existing_wage_catch_up` at 30%/month is very fast. Real firms adjust wages annually or semi-annually, not continuously. This could create unrealistic within-firm wage compression and amplify COLA transmission.

### Cluster D: Participation Transitions

| Parameter | Current | Realistic Range | Assessment | Source |
|-----------|---------|-----------------|------------|--------|
| `employed_to_caregiver` | 0.1%/mo = 1.2%/yr | 0.5–2.0%/yr | ✅ Plausible | Rough proxy for labor force exits (retirement, disability, caregiving) |
| `caregiver_to_unemployed` | 1.2%/mo | 1–3%/mo | ✅ Plausible | Re-entry rate; ~14%/yr return rate |
| `unemployed_to_discouraged_base` | 4%/mo | 2–6%/mo | ⚠️ High | Implies ~40% of unemployed become discouraged within a year; CPS shows ~1-2% marginally attached |
| `unemployed_to_discouraged_6mo` | 5%/mo | 3–8%/mo | ⚠️ High | Duration-dependent increase is realistic, but absolute level may be too high |
| `unemployed_to_discouraged_12mo` | 10%/mo | 5–15%/mo | ⚠️ High | Very aggressive long-term discouragement |
| `discouraged_to_unemployed_base` | 1%/mo | 1–3%/mo | ✅ Low but reasonable | Slow re-entry in normal times |
| `discouraged_to_unemployed_boom` | 3%/mo | 3–5%/mo | ✅ Reasonable | Faster re-entry when jobs are plentiful |

**Key concern:** The unemployed→discouraged rates seem high compared to CPS data. However, the model's "discouraged" may be a broader category than BLS's strict definition (which requires "searched in last 12 months but not in last 4 weeks"). If the model's "discouraged" includes all non-participating unemployed (including those who stopped looking entirely), the rates may be more reasonable. This needs careful definitional alignment with CPS categories.

### Cluster E: Hiring & Firing

| Parameter | Current | Realistic Range | Assessment | Source |
|-----------|---------|-----------------|------------|--------|
| `max_layoff_rate` | 2%/mo | 1–3%/mo | ✅ Good | JOLTS: layoffs/discharges ~1-2%/mo normally, spikes to 3%+ in recessions |
| Natural sep (private) | 2%/mo | 1.5–3.5%/mo | ✅ Good | JOLTS: total private separations ~3.5%/mo; our rate is for *involuntary* |
| Natural sep (govt) | 1%/mo | 0.5–1.5%/mo | ✅ Good | Government is much more stable |
| Hiring cap (4-5% unemp) | 3.3% of HH/mo | — | ⚠️ Novel mechanism | No real-world analog; this is a simulation friction. Needs verification against actual JOLTS hires rates. |
| Match probability | 60-95% | — | ⚠️ Novel mechanism | Structural parameter; 60% base match rate at low unemployment seems reasonable for search friction |

**Key concern:** The hardcoded piecewise hiring cap schedule is THE dominant mechanism controlling recovery speed, yet it has no empirical grounding. It's calibrated to produce ~4-5% frictional unemployment, but the shape of the schedule is ad hoc. JOLTS hires rate data could inform this.

### Cluster F: Sector Structure

| Parameter | Current | BLS Data | Assessment | Source |
|-----------|---------|----------|------------|--------|
| Private share | 69.5% | ~71% | ✅ Close | BLS CES: private nonfarm ~85% of total, but this model carves out contractors/nonprofits |
| Government share | 14.0% | ~15% | ✅ Close | BLS: federal+state+local ~15% of employment |
| Nonprofit share | 8.0% | ~10% | ⚠️ Slightly low | BLS QCEW: nonprofits ~10-12% of employment |
| Contractor share | 5.8% | ~4-6% | ✅ Reasonable | Hard to measure precisely; model includes defense contractors + IT services |
| Govt wage mult | 0.90 | 0.85–1.05 | ⚠️ Context-dependent | Federal pays MORE than private (CBO); state/local pays less. 0.90 is a blended estimate. |
| Nonprofit wage mult | 0.85 | 0.80–0.90 | ✅ Good | Consistent literature showing 10-20% nonprofit wage penalty |
| Religious wage mult | 0.70 | 0.60–0.80 | ✅ Plausible | Vocational discount is real but hard to measure |

### Cluster G: Feasibility Guardrails

These are not meant to be "realistic" — they're simulation safety nets. The question is whether they activate during normal simulation runs (they shouldn't).

| Parameter | Current | Assessment |
|-----------|---------|------------|
| LFPR floor | 45% | ✅ Well below historical minimum (~58% in 1950s). Should never bind. |
| LFPR ceiling | 80% | ✅ Well above historical maximum (~67.3% in 2000). Should never bind. |
| U3 ceiling | 30% | ✅ Well above Great Depression (~25%). Emergency-only. |

**Verdict:** Guardrails look appropriately wide. Only concern: `feasibility_feedback_gain = 8.0` is high — if guardrails *do* activate, they snap hard. This is by design but could cause abrupt behavioral changes near boundaries.

---

## 5. Red Flags — Obviously Wrong at First Glance

### 🔴 Red Flag 1: `existing_wage_catch_up = 0.3` (30%/month)
**Problem:** This implies within-firm wage compression happens in ~3 months. In reality, firms adjust wages annually (or semi-annually at best). At 30%/month, a newly posted higher wage propagates to all existing workers within a quarter, which is much faster than any real-world mechanism.

**Impact:** Amplifies wage-price spiral by making COLA and posted wage increases transmit to all workers almost immediately.

**Suggested fix:** Consider 0.05-0.10 (monthly) to simulate annual/semi-annual adjustments. Or make this explicitly tied to a "review cycle" (e.g., apply catch-up only every 12 months).

### 🔴 Red Flag 2: `target_cola_monthly = 0.003` (3.6%/yr) with 1986 start
**Problem:** In 1986, CPI inflation was ~1.9%. A 3.6%/yr COLA wage floor baked into the simulation exceeds actual inflation by ~1.7pp. Over 40 years, this compounds into significant upward wage drift relative to actual price dynamics.

**Impact:** This is intentional as a combined productivity+inflation anchor, but it may front-run the simulation's own endogenous inflation. The COLA should ideally respond to the simulation's realized inflation, not an exogenous constant.

**Suggested fix:** Consider making COLA track lagged CPI from the simulation rather than being a fixed parameter, or reduce to ~0.002/mo (2.4%/yr) to match a more neutral inflation target.

### 🟡 Yellow Flag 3: Hiring cap schedule is hardcoded, not parameterized
**Problem:** The piecewise hiring cap in `process_hiring!` is the single most important determinant of labor market dynamics (it literally controls how fast unemployment can fall), yet it's buried in code as hardcoded constants, not in the parameter registry. It can't be tuned via the API or calibrated by the meta-loop.

**Impact:** Makes the hiring friction schedule invisible to systematic calibration.

**Suggested fix:** Extract the cap_rate schedule into a parameter struct with named breakpoints.

### 🟡 Yellow Flag 4: Dual layoff rate definition
**Problem:** `max_layoff_rate` exists in BOTH `LaborForceParams` (= 0.02) AND as a hardcoded constant `MAX_LAYOFF_RATE` (= 0.02) in labor_market.jl. The code uses the parameterized version, but the constant is still defined. Risk of confusion if someone changes one but not the other.

### 🟡 Yellow Flag 5: `unemployed_to_discouraged_base = 0.04` seems high
**Problem:** 4% monthly base discouragement means ~40% of newly unemployed become discouraged within a year (without the 6mo/12mo escalation). CPS data shows marginally attached workers are ~1-2% of the unemployed stock, implying much lower flow rates.

**However:** The model's "discouraged" category may be broader than BLS definition. Needs definitional alignment before concluding it's wrong.

### 🟡 Yellow Flag 6: Asymmetric wage increase vs decrease caps
**Problem:** `max_wage_increase = 0.003` (3.6%/yr) but `max_wage_decrease = 0.005` (6%/yr). Wages can fall *faster* than they can rise, which contradicts the well-established empirical finding of downward nominal wage rigidity. The `downward_stickiness = 0.5` partially compensates, but the effective downward cap (0.005 × 0.5 = 0.0025/mo = 3%/yr) is still close to the upward cap.

**Real world:** Nominal wage cuts are extremely rare in normal times. The asymmetry should go the other way: wages should be able to rise much more easily than they fall.

### ℹ️ Note 7: Match probability of 60% at low unemployment
The base match rate of 60% when unemployment is < 8% is a structural friction that has no direct empirical counterpart. It implicitly controls the equilibrium unemployment rate. Since this is the most "ABM-specific" parameter, it should be calibrated against JOLTS job-finding rates (which are ~25-30% monthly for unemployed).

---

## 6. Parameter Dependencies & Interactions

### Critical Interaction Groups (must be checked together)

#### Group I: The Wage-Price Loop
```
wage_adjustment_speed ↔ max_wage_increase ↔ target_cola_monthly ↔ existing_wage_catch_up
↕                                                                    ↕
wage_posting_adjustment ←→ sustainable_wage_cap (0.0015/mo)    cola_margin_threshold
↕
downward_stickiness ↔ max_wage_decrease
```
**Why together:** These parameters jointly determine the equilibrium rate of nominal wage growth. Changing any one without adjusting others can create inflationary spirals or deflationary traps. The COLA floor (0.3%/mo) and sustainable cap (0.15%/mo) create a wage growth corridor that must be internally consistent.

**Critical tension:** `target_cola_monthly` (0.3%/mo) > `sustainable_wage_cap` in job_search.jl (0.15%/mo). This means COLA pushes `wage_offer` up by 0.3%/mo but `posted_wage` is capped at 0.15%/mo growth. This creates a growing gap between `wage_offer` and `posted_wage`, which then triggers `existing_wage_catch_up` adjustments in reverse. Needs careful analysis of which force wins.

#### Group II: The Unemployment Equilibrium
```
natural_separation_rates (hardcoded) → unemployment inflow
                                            ↕
hiring_cap_schedule (hardcoded) → unemployment outflow
                                            ↕
match_probability_schedule (hardcoded) → friction multiplier
                                            ↕
max_layoff_rate → recession inflow amplifier
```
**Why together:** These four mechanisms jointly determine the equilibrium (frictional) unemployment rate. In steady state: separations × employment ≈ hires × unemployment. The hiring cap and match probability ARE the unemployment rate, essentially.

#### Group III: The Participation Margin
```
employed_to_caregiver → LFPR outflow
caregiver_to_unemployed → LFPR inflow
unemployed_to_discouraged_* → LFPR outflow (unemployment-dependent)
discouraged_to_unemployed_* → LFPR inflow (economy-dependent)
                    ↕
feasibility_feedback_gain → dampens all near boundaries
```
**Why together:** These transition rates jointly determine the equilibrium LFPR. The discouraged worker margin is especially important because it creates unemployment hysteresis: a recession pushes people out of the labor force, and they don't all come back during recovery.

#### Group IV: Sector Wage Structure
```
{sector}_wage_mult → cross-sector wage dispersion
{sector}_hiring_speed → sector-specific matching friction
{sector}_firing_speed → sector-specific layoff speed
{sector}_employment_share → weight of each sector
```
**Why together:** The sector multipliers interact to determine the aggregate wage distribution. If government wages (14% of employment) are set at 90% of market, this creates a gravitational pull on the wage distribution that affects inequality metrics.

### Parameters That Can Be Checked Independently

These parameters have relatively isolated effects and can be audited one at a time:

- `min_wage` (just a floor — only matters if wages approach it)
- `init_caregiver_rate`, `init_discouraged_rate` (only matter at t=0)
- `min_tenure_to_quit` (minor friction parameter)
- `turnover_ema_alpha` (smoothing parameter, minimal macro impact)
- `search_sample_size` (moderate impact but structurally isolated)
- `contractor_layoff_dampening` (affects ~6% of employment)
- All feasibility guardrail parameters (only matter in extreme scenarios)

---

## 7. Multi-Phase Audit Plan

### Phase 1: Structural Review — Are All the Right Parameters Here?

**Objective:** Identify missing parameters and structural gaps before auditing existing values.

#### Step 1.1: Missing Labor Market Features

Check whether the model lacks parameters for:

| Missing Feature | Real-World Importance | Suggested Addition |
|----------------|----------------------|-------------------|
| **Unemployment insurance (UI) replacement rate** | HIGH — UI is the primary automatic stabilizer for consumption during unemployment. Currently, unemployed households just lose income. | Add `ui_replacement_rate` (typically 40-50% of prior wage) and `ui_duration_months` (26 weeks standard, extended in recessions) |
| **Skill depreciation during unemployment** | MEDIUM — Long-term unemployed lose skills, reducing re-employment probability | Add `skill_depreciation_rate` (reduces effective productivity during unemployment) |
| **Part-time / underemployment** | MEDIUM — U-6 vs U-3 distinction. Model is binary employed/unemployed | Add part-time status with reduced hours/income |
| **Retirement / aging** | HIGH — Model has no age structure. Workers never retire. The `employed_to_caregiver` rate is a crude proxy. | Consider adding age cohorts and retirement transitions |
| **Training / human capital investment** | LOW for short-term — but important for AI disruption scenarios | Could add `training_duration` and `post_training_productivity_boost` |
| **Geographic / industry matching** | LOW — Model uses random matching | The occupation/collar system partially addresses this |

#### Step 1.2: Hardcoded Constants Audit

Extract all hardcoded labor-market constants from code and decide which should be parameterized:

| File | Constant | Should Parameterize? |
|------|----------|---------------------|
| `labor_market.jl` | `SALES_HISTORY_LENGTH = 6` | LOW priority — structural |
| `labor_market.jl` | `EMA_ALPHA = 0.3` | MEDIUM — affects demand forecasting |
| `labor_market.jl` | `MAX_WORKFORCE_CHANGE_RATE = 0.10` | MEDIUM — limits workforce adjustment |
| `labor_market.jl` | Hiring cap schedule | **HIGH** — dominant mechanism |
| `labor_market.jl` | Match probability schedule | **HIGH** — dominant mechanism |
| `labor_market.jl` | Natural separation rates by sector | **HIGH** — set frictional floor |
| `labor_market.jl` | `natural_rate = 0.05` (hardcoded in wage dynamics) | **HIGH** — defines equilibrium |
| `job_search.jl` | `base_sustainable_rate = 0.0015` | **HIGH** — wage growth cap |
| `wage_dynamics.jl` | `0.15` profit margin gate for wage growth | MEDIUM — controls wage-profit coupling |
| `wage_dynamics.jl` | `0.02` buffer above natural rate for no-adjustment zone | MEDIUM |

**Deliverable:** List of constants to promote to parameters. Priority: hiring cap schedule, natural separation rates, sustainable wage cap, natural rate assumption.

#### Step 1.3: Parameter Registry Completeness

Verify that every parameterized value in the code is registered in `parameters.yaml`. Known gaps:
- Feasibility guardrail parameters (5 params) — appear to be in code but not in registry
- Sector hiring/firing speed multipliers — may not be in registry
- Debt sub-parameters of FiscalLaborStabilizerParams — partially registered

---

### Phase 2: Group-by-Group Deep Audit

For each cluster, follow this protocol:

#### Protocol for Each Parameter

1. **Identify the real-world analog** — What does this parameter represent?
2. **Find empirical data** — BLS, FRED, academic papers
3. **Compare current value** — Is it within the empirical range?
4. **Check the units** — Monthly vs annual? Flow vs stock?
5. **Run sensitivity test** — What happens if you double/halve it?
6. **Propose fix** — If wrong, what should it be? What's the evidence?

---

#### Phase 2A: Initial Conditions Audit (Cluster A)

**Priority:** LOW (already well-calibrated)

| Parameter | Data Source | Verification Method |
|-----------|-----------|-------------------|
| `base_wage` | Census Bureau, Historical Income Tables | Compare to 1986 median HH income |
| `min_wage` | DOL Wage and Hour Division history | Direct lookup: $3.35/hr in 1986 |
| `init_employment_rate` | BLS CPS historical tables | 1986 annual unemployment rate |
| `init_caregiver_rate` | CPS labor force status tables | Non-participants who want a job + caregivers |
| `init_discouraged_rate` | BLS discouraged workers series | Monthly CPS supplement data |

**Expected outcome:** Minimal changes. These are well-sourced.

---

#### Phase 2B: Wage Dynamics Audit (Cluster B)

**Priority:** HIGH — most inflation-sensitive cluster

##### Step 2B.1: Wage Growth Caps

| Parameter | Data Source | Specific Series |
|-----------|-----------|----------------|
| `max_wage_increase` | FRED: `ECIWAG` (ECI wages) | Annual % change, private industry wages |
| `max_wage_decrease` | FRED: `ECIWAG` | Look for negative quarters (extremely rare) |
| `wage_adjustment_speed` | No direct analog | Calibrate against ECI volatility |

**Benchmark:** 
- 1986-2019 average nominal wage growth: ~3.0%/yr
- Peak: ~5.5%/yr (2022)
- Trough: ~1.5%/yr (2009-2012)
- Negative: essentially never for aggregate wages

**Assessment protocol:**
1. Run simulation for 40 years
2. Compare simulated nominal wage growth path against FRED `ECIWAG` 
3. If simulation wage growth consistently exceeds/undershoots, adjust `max_wage_increase` and `target_cola_monthly`

##### Step 2B.2: COLA Parameters

| Parameter | Data Source | Verification |
|-----------|-----------|-------------|
| `target_cola_monthly` | FRED: `CPIAUCSL` | Should roughly match realized CPI + productivity growth |
| `cola_severe_slack_threshold` | FRED: `UNRATE` | When does COLA slow down? (Great Recession: ~10% unemployment) |
| `cola_margin_threshold` | BEA corporate profits / BLS PPI | When are firms profitable enough to pass through COLA? |

**Key question:** Is 3.6%/yr COLA appropriate for a model starting in 1986? Actual CPI 1986-2019 averaged ~2.5%. With ~1% productivity growth, ~3.5% nominal wage growth is reasonable. The parameter may be okay, but should be checked against the simulation's inflation dynamics.

##### Step 2B.3: Reservation Wage Behavior

| Parameter | Data Source |
|-----------|-----------|
| `reservation_premium` | Hall & Mueller (2018): "Wage Posting and Duration in the Reservation" |
| `reservation_decay_rate` | Krueger & Mueller (2016): "A Contribution to the Empirics of Reservation Wages" |

**Benchmark:** Reservation wages decline ~5-7% in the first year of unemployment. At 2%/month with duration-scaling, the model's decay is: month 1: 2%, month 6: 12%, month 12: 24%. This seems aggressive — real reservation wage decline is more like 5-7% *total* in the first year, not 24%.

**Likely fix needed:** Either reduce `reservation_decay_rate` to ~0.005/mo, or change the decay formula from `rate × months` to a logarithmic/square-root decay.

##### Step 2B.4: Downward Rigidity

| Parameter | Data Source |
|-----------|-----------|
| `downward_stickiness` | Dickens et al. (2007) "How Wages Change"; Bewley (1999) "Why Wages Don't Fall During a Recession" |
| `max_wage_decrease` | FRED: nominal wage growth distributions |

**Benchmark:** Dickens et al. find ~15-25% of workers experience nominal wage freezes but essentially zero receive nominal cuts in normal times. During recessions, ~5-10% may see nominal cuts. The model's `max_wage_decrease = 0.5%/mo = 6%/yr` is the maximum possible, gated by `downward_stickiness = 0.5`. Effective max: ~3%/yr. This is within range for recession scenarios.

---

#### Phase 2C: Job Search & Matching Audit (Cluster C)

**Priority:** HIGH — controls frictional unemployment

##### Step 2C.1: Search Behavior

| Parameter | Data Source | Specific Series |
|-----------|-----------|----------------|
| `employed_search_prob` | Faberman et al. (2022), ATUS time-use surveys | Fraction searching on-the-job |
| `unemployed_search_prob` | Krueger & Mueller (2011) | Job search intensity by duration |
| `search_sample_size` | No direct analog | Standard in ABM lit: 3-5 firms |

**Benchmark:**
- Faberman et al.: ~25% of employed search in any quarter → ~8-10%/month (model: 10% ✅)
- Krueger & Mueller: Job search time declines with unemployment duration. 100% search probability for all unemployed is a simplification. Consider adding duration-dependent search intensity.

##### Step 2C.2: Job-to-Job Transitions

| Parameter | Data Source |
|-----------|-----------|
| `quit_threshold` | CPS job-to-job transition data; Moscarini & Postel-Vinay (2016) |
| `min_tenure_to_quit` | BLS tenure data; JOLTS quits by tenure |

**Benchmark:** JOLTS quits rate ~2-3%/month in normal times, peaking at ~3% in 2021-2022. The model produces quits through the search mechanism; need to verify the emergent quit rate matches JOLTS.

##### Step 2C.3: Hiring Speed & Matching Efficiency

| Parameter | Data Source |
|-----------|-----------|
| Hiring cap schedule | JOLTS hires rate series |
| Match probability | JOLTS job-finding rate; Shimer (2005) |

**Critical benchmark:** 
- JOLTS monthly hires rate: ~3.5-4.5% of employment
- Unemployed job-finding rate: ~25-30%/month (CPS gross flows)
- Vacancy yield (hires/vacancies): ~1.0 in normal times

**Protocol:**
1. Run simulation at various unemployment rates
2. Extract emergent hires rate and job-finding rate
3. Compare against JOLTS/CPS data
4. If off, adjust hiring cap schedule breakpoints

---

#### Phase 2D: Participation Transitions Audit (Cluster D)

**Priority:** MEDIUM — important for long-run dynamics and hysteresis

| Parameter | Data Source | Verification |
|-----------|-----------|-------------|
| `employed_to_caregiver` | CPS labor force flows | Monthly employed→NILF flow rate |
| `caregiver_to_unemployed` | CPS labor force flows | Monthly NILF→employed flow rate |
| `unemployed_to_discouraged_*` | CPS labor force flows | Monthly unemployed→NILF by duration |
| `discouraged_to_unemployed_*` | CPS labor force flows | Monthly NILF→unemployed flow rate |

**Key data source:** BLS publishes gross labor force flows monthly (Table A, CPS). These give direct monthly transition probabilities between Employed (E), Unemployed (U), and Not in Labor Force (N):
- E→N: ~3.0% monthly (includes retirement, caregiving, discouragement)
- N→E: ~4.5% monthly
- U→N: ~20-25% monthly (much higher than model's 4-10%!)
- N→U: ~2-3% monthly

**Critical insight:** The BLS U→N flow rate (~20-25%/month) is MUCH higher than the model's `unemployed_to_discouraged` rates (4-10%/month). However, most U→N flows are temporary (people who briefly search, then stop). The model's lower rates may be more appropriate for "permanent" discouragement. This definitional alignment is the key issue.

---

#### Phase 2E: Hiring & Firing Mechanics Audit (Cluster E)

**Priority:** HIGH — controls recession depth and recovery speed

| Parameter | Data Source |
|-----------|-----------|
| `max_layoff_rate` | JOLTS layoffs/discharges rate |
| Natural sep rates (by sector) | JOLTS total separations by industry |
| Sector hiring/firing speeds | JOLTS hires by industry |

**Benchmark:**
- JOLTS layoffs/discharges: ~1.0-1.5%/month normally, spikes to ~2-3% in recessions
- Total separations (including quits): ~3.5-4.5%/month
- Government separations: ~1.5-2.0%/month (much lower than private)

**Protocol:**
1. Compare model's natural separation rates (2% private, 1% govt, 0.8% nonprofit) against JOLTS sector data
2. Verify the emergent separation rate (natural + layoffs) matches JOLTS total separations
3. Check that sector hiring/firing speed multipliers produce realistic sector-specific adjustment dynamics

---

#### Phase 2F: Sector Structure Audit (Cluster F)

**Priority:** MEDIUM

| Parameter | Data Source |
|-----------|-----------|
| Employment shares | BLS CES establishment survey |
| Wage multipliers | BLS OES wage data by ownership; CBO federal wage premium studies |

**Protocol:** Simple lookup comparison against BLS data. Most values are already close.

---

#### Phase 2G: Fiscal-Labor Stabilizer Audit (Cluster H)

**Priority:** MEDIUM-LOW (mostly affects extreme scenarios)

| Parameter | Data Source |
|-----------|-----------|
| `u3_target` | CBO natural rate estimates; FRED: `NROU` |
| `u3_response_gain` | Okun's law coefficient; IMF fiscal multiplier estimates |
| Debt brake parameters | Historical debt/GDP ratios and policy responses |

**Benchmark:** CBO estimates natural rate at 4.4% (2024). The model's `u3_target = 0.03` is below this, which means the stabilizer activates even when unemployment is at the natural rate. Consider raising to 0.04-0.045.

---

### Phase 3: Interaction Testing

After individual parameter fixes in Phase 2, run systematic interaction tests.

#### Step 3.1: Steady-State Validation

Run the simulation for 120 months (10 years) from 1986 start. Verify:

| Metric | Target | Source |
|--------|--------|--------|
| Equilibrium unemployment rate | 5-6% | BLS NAIRU estimates |
| LFPR | 63-66% | BLS CPS |
| Nominal wage growth | 3-4%/yr | FRED ECI |
| Real wage growth | 1-2%/yr | FRED ECI deflated |
| Quit rate | 2-3%/mo | JOLTS |
| Hires rate | 3.5-4.5%/mo | JOLTS |
| Layoff/discharge rate | 1-1.5%/mo | JOLTS |
| Wage dispersion (Gini of wages) | 0.30-0.40 | CPS ASEC |

#### Step 3.2: Recession Dynamics Test

Inject a demand shock (e.g., 15% drop in consumption). Verify:

| Metric | Target | Source |
|--------|--------|--------|
| Peak unemployment | 8-10% within 12 months | 2008-2009 recession |
| Unemployment duration | Peaks at 25-30 weeks | BLS median duration |
| Recovery time to pre-recession U-rate | 48-72 months | Great Recession: ~78 months |
| LFPR decline during recession | 1-3pp | 2008-2015: 66% → 63% |
| Wage growth during recession | Slows to ~1-2%/yr (doesn't go negative) | ECI during Great Recession |

#### Step 3.3: Wage-Price Spiral Test

Inject a tight labor market (unemployment forced to 3%). Verify:

| Metric | Target |
|--------|--------|
| Wage growth | Accelerates to 4-6%/yr, not explosive |
| Inflation | Rises modestly, doesn't runaway |
| After shock removal | Wages/prices stabilize within 24 months |

#### Step 3.4: Long-Run Stability Test

Run for 480 months (40 years). Verify:

| Metric | Target |
|--------|--------|
| Unemployment | Stays within 3-12% (no drift to 0% or 25%) |
| LFPR | Stays within 58-68% (no drift) |
| Real wages | Grow at ~1-2%/yr (matches productivity growth) |
| Wage/GDP ratio | Stays within 45-55% (no labor share collapse) |

---

## Appendix A: Data Sources Reference

| Source | URL/Series | What It Provides |
|--------|-----------|-----------------|
| FRED `UNRATE` | fred.stlouisfed.org | Monthly unemployment rate |
| FRED `CIVPART` | fred.stlouisfed.org | Monthly LFPR |
| FRED `ECIWAG` | fred.stlouisfed.org | Employment Cost Index (wages) |
| FRED `NROU` | fred.stlouisfed.org | CBO natural rate of unemployment |
| FRED `AWHAETP` | fred.stlouisfed.org | Average hourly earnings |
| BLS JOLTS | bls.gov/jlt/ | Hires, separations, quits, layoffs, vacancies |
| BLS CPS Flows | bls.gov/cps/cps_flows.htm | Gross labor force flows (E↔U↔N) |
| BLS CES | bls.gov/ces/ | Employment by sector/industry |
| BLS OES | bls.gov/oes/ | Wages by occupation and ownership |
| Census ASEC | census.gov/programs-surveys/cps | Income distribution, poverty |
| Dickens et al. (2007) | Brookings Papers | Downward nominal wage rigidity cross-country |
| Bewley (1999) | Yale Press | "Why Wages Don't Fall During a Recession" |
| Krueger & Mueller (2016) | AER | Reservation wages of the unemployed |
| Hall & Mueller (2018) | AER | Wage posting and job duration |
| Faberman et al. (2022) | QJE | On-the-job search in the US labor market |
| Shimer (2005) | AER | "The Cyclical Behavior of Equilibrium Unemployment and Vacancies" |
| Dawid et al. (2019) | Journal of Economic Dynamics and Control | Agent-based labor market models survey |

## Appendix B: Execution Order for Meta-Loop

If a meta-loop is executing this plan step-by-step, here is the recommended order:

1. **Phase 1.2** — Extract hardcoded constants → create new parameters
2. **Phase 1.1** — Evaluate missing features → decide which to add
3. **Phase 2E** — Hiring/firing mechanics (most impactful)
4. **Phase 2B** — Wage dynamics (second most impactful)
5. **Phase 2C** — Job search & matching (third)
6. **Phase 2D** — Participation transitions
7. **Phase 2F** — Sector structure
8. **Phase 2A** — Initial conditions (likely minimal changes)
9. **Phase 2G** — Fiscal-labor stabilizer
10. **Phase 3.1** — Steady-state validation
11. **Phase 3.2** — Recession dynamics test
12. **Phase 3.3** — Wage-price spiral test
13. **Phase 3.4** — Long-run stability test

**Estimated effort:** 2-3 days of focused work for a thorough audit with data verification.

---

*Generated by meta-loop labor parameter audit, 2026-02-24.*
