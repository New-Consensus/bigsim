# Fiscal Labor Stabilizer Parameter Audit

**Audit Date:** 2026-02-24  
**Parameter Set:** FiscalLaborStabilizerParams  
**Repo:** /home/zack/repos/beforeit-sim

## Parameters Audited

| Parameter | Current Value | Recommendation |
|-----------|--------------|-----------------|
| `enabled` | true | **KEEP** (automatic stabilizers are essential) |
| `u3_target` | 0.03 | **CHANGE** → 0.045 |
| `u3_response_gain` | 0.8 | **KEEP** (reasonable sensitivity) |
| `debt_brake_start` | 0.15 | **CHANGE** → 0.80 |
| `debt_brake_full` | 0.60 | **CHANGE** → 1.50 |
| `max_transfer_uplift` | 0.10 | **KEEP** (reasonable cap) |
| `smoothing_months` | 6 | **KEEP** (reasonable horizon) |

---

## 1. enabled = true

### Assessment
Current value: **true**

### Real-World Evidence

**Automatic Stabilizers (Brookings, Tax Policy Center):**
- Built into tax and transfer system - no legislative action required
- Include: income taxes, payroll taxes, unemployment insurance, SNAP, Medicaid
- Automatically increase spending/decrease taxes during downturns

**Effectiveness:**
- Offset ~8% of any decline in GDP through reduced tax collection
- UI is **8x more effective per dollar** than tax cuts (recipients spend vs. save)
- CBO: automatic stabilizers added $386B to deficit in FY2012 (~2.3% of potential GDP)

### What This Means (Plain English)

Automatic stabilizers are the economic equivalent of a seatbelt - they kick in automatically when things go bad, without needing Congress to act. They're a fundamental part of how modern economies absorb shocks.

### Recommendation

**KEEP enabled = true.** Disabling would remove a crucial counter-cyclical mechanism.

---

## 2. u3_target = 0.03

### Current Value Assessment
Current value: **0.03 (3% unemployment)**

This is the target unemployment rate - when unemployment is above this, the stabilizer kicks in to provide transfer uplifts.

### Real-World Evidence

**NAIRU (Non-Accelerating Inflation Rate of Unemployment):**
- 2020s estimate: **4-5%** (Brookings, FRED NROU)
- Pre-COVID (Feb 2020): 3.5% (below NAIRU, tight labor market)
- COVID peak (Apr 2020): 14.8%
- 2025-2026: 4.3-4.6% (at/near NAIRU)

**Full Employment:**
- Generally defined as 3.5-4.5% unemployment
- Below 3.5% typically causes inflationary pressure

### What This Means (Plain English)

Setting `u3_target = 0.03` means the stabilizer only activates when unemployment exceeds **3%**. But 3% unemployment is *below* the natural rate - it's an extremely tight labor market where:
- Everyone who wants a job has one
- Employers are competing fiercely for workers
- There's upward pressure on wages and prices

In this environment, you don't need extra fiscal stimulus - the economy is already overheating. The stabilizer would essentially **never activate** in normal times.

### Recommendation

**CHANGE to 0.045 (4.5%)**

Rationale:
- 4.5% is near the *upper bound* of full employment
- At 4.5% unemployment, there's meaningful labor market slack
- This is where automatic stabilizers should realistically kick in
- Matches modern NAIRU estimates (4-5%)

---

## 3. u3_response_gain = 0.8

### Current Value Assessment
Current value: **0.8**

This controls how strongly the transfer uplift responds to each percentage point of unemployment gap.

### What This Means (Plain English)

With a gain of 0.8:
- If unemployment is 5.5% and target is 4.5%, the gap is 1.0 pp
- Transfer uplift = 1.0 × 0.8 = 80% of max

This seems reasonable - strong but not extreme.

### Recommendation

**KEEP at 0.8.** This is a sensible sensitivity level.

---

## 4. debt_brake_start = 0.15

### Current Value Assessment
Current value: **0.15 (15% debt/GDP)**

This is where the debt brake starts tapering down the transfer uplift - above 15% debt/GDP, the stabilizer begins to be suppressed.

### Real-World Evidence

**US Federal Debt:**
- Current (Q4 2025): **~122% of GDP** (CBO, Trading Economics)
- Historical average (post-WWII): ~60%
- 2020 COVID spike: ~134% (peak)
- CBO baseline (2036): ~120%

**International Debt Brakes:**
- Germany's debt brake: targets ~60% of GDP
- Swiss debt brake: constitutional rule with automatic corrections
- US has no formal debt brake - this is a model experiment

### What This Means (Plain English)

Setting `debt_brake_start = 0.15` (15% debt/GDP) makes **no sense** for modeling the US economy:
- The US already has debt at 122% of GDP
- 15% would have been reasonable in 1980 (debt was ~30%)
- At current values, the brake would be **fully engaged at all times**
- The stabilizer would effectively be disabled

This seems like a placeholder value that was never calibrated to real US data.

### Recommendation

**CHANGE to 0.80 (80% debt/GDP)**

Rationale:
- 80% is a more realistic threshold for when debt becomes concerning
- Allows the stabilizer to work during normal debt levels (60-80%)
- Above 80%, debt sustainability concerns become material
- Current US (~122%) would trigger the start of brake pressure, not full suppression

---

## 5. debt_brake_full = 0.60

### Current Value Assessment
Current value: **0.60 (60% debt/GDP)**

This is where the debt brake fully suppresses the transfer uplift.

### What This Means (Plain English)

At 60% debt/GDP, the uplift is completely disabled. Given that:
- Current US debt: ~122%
- This parameter would mean the stabilizer is **always fully suppressed**

This is unrealistic and defeats the purpose of the mechanism.

### Recommendation

**CHANGE to 1.50 (150% debt/GDP)**

Rationale:
- 150% debt/GDP represents severe but not unprecedented stress
- US peaked at ~134% during COVID (2020)
- This allows the stabilizer to function at realistic US debt levels (80-120%)
- Full suppression only at extreme, crisis-level debt

---

## 6. max_transfer_uplift = 0.10

### Current Value Assessment
Current value: **0.10 (10%)**

Maximum increase in transfers above baseline when stabilizer is fully engaged.

### Real-World Evidence

**ARRA (2009):**
- UI benefits extended from 26 to up to 99 weeks
- Emergency UI: +$600/week federal supplement
- About 30-50% increase in UI benefits for eligible recipients

**CARES Act (2020):**
- UI: +$600/week federal supplement (later $300)
- Stimulus checks: $1,200-$2,400/household
- PPP: 100% forgivable loans

### What This Means (Plain English)

10% uplift cap seems **conservative but reasonable**:
- ARRA/CARES provided much larger temporary boosts
- But automatic stabilizers are meant to be moderate, not emergency-level
- 10% keeps the mechanism as a stabilizer, not a stimulus program

### Recommendation

**KEEP at 0.10.** This is a sensible cap that prevents overshoot while providing meaningful support.

---

## 7. smoothing_months = 6

### Current Value Assessment
Current value: **6 months**

EMA (exponential moving average) horizon for smoothing the multiplier.

### What This Means (Plain English)

6 months of smoothing prevents the stabilizer from being too jittery:
- Responds to trends, not monthly noise
- Matches typical policy lag expectations
- Allows the mechanism to be proactive, not reactive

### Recommendation

**KEEP at 6.** This is a reasonable smoothing horizon.

---

## Summary of Changes

| Parameter | Current | Recommended | Rationale |
|-----------|---------|-------------|-----------|
| `enabled` | true | true | Essential mechanism |
| `u3_target` | 0.03 | 0.045 | 3% is below NAIRU; 4.5% is realistic full-employment threshold |
| `u3_response_gain` | 0.8 | 0.8 | Reasonable sensitivity |
| `debt_brake_start` | 0.15 | 0.80 | 15% is meaningless at US debt levels (~122%); 80% is realistic threshold |
| `debt_brake_full` | 0.60 | 1.50 | 60% always suppressed; 150% allows normal operation |
| `max_transfer_uplift` | 0.10 | 0.10 | Conservative but reasonable |
| `smoothing_months` | 6 | 6 | Good balance of responsiveness/smoothness |

---

## Sources

- Brookings Institution: "What Are Automatic Stabilizers": https://www.brookings.edu/articles/what-are-automatic-stabilizers/
- Tax Policy Center: https://taxpolicycenter.org/briefing-book/what-are-automatic-stabilizers-and-how-do-they-work
- CBO Automatic Stabilizers: https://www.hbs.edu/ris/Publication%20Files/17-009_e68959ed-8e3d-4e06-95d1-3985f4e73ebb.pdf
- FRED Natural Rate (NROU): https://fred.stlouisfed.org/series/NROU
- US Debt to GDP: https://www.cbo.gov/publication/61882
- Trading Economics: https://tradingeconomics.com/united-states/government-debt-to-gdp
- DOL: "Role of Unemployment Insurance as Automatic Stabilizer": https://www.dol.gov/agencies/eta/research/publications/role-unemployment-insurance-automatic-stabilizer-during
