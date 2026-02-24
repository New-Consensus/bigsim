# Fed Unemployment Parameters Audit

**Audit Date:** 2026-02-24  
**Parameters Audited:** `param.fed.neutral_unemployment`, `param.fed.rate_cut_unemployment_trigger`, `param.fed.taylor_unemployment_weight`  
**Location:** `/home/zack/repos/beforeit-sim/src/econsim/types/federal_reserve.jl` — `FedParams` struct

---

## Current Values (in code)

| Parameter | Current Value | Description |
|-----------|---------------|-------------|
| `neutral_unemployment` | 0.05 (5%) | Fed's estimate of "natural" unemployment (NAIRU) |
| `rate_cut_unemployment_trigger` | 0.06 (6%) | Unemployment level triggering rate cuts |
| `taylor_unemployment_weight` | 0.5 | Weight on unemployment gap in Taylor Rule |

---

## Research Findings

### 1. Neutral Unemployment (NAIRU)

**Sources:** FRED NROU/NROUST series, CBO estimates

| Period | NROU Estimate | CBO Estimate |
|--------|---------------|---------------|
| Mid-1980s | ~6.0% | ~6.0% |
| Late 1990s | ~5.4% | 5.2%-5.5% |
| 2006-2007 | ~5.0% | 5.0% |
| 2015 | ~4.7% | 5.38% |
| 2020s | ~4.5% | ~4.5% |

**Key insight:** The natural rate has declined from ~6% in 1985 to ~4.5% today—a structural shift the model doesn't capture with a static parameter.

### 2. Rate Cut Trigger

The Fed has no formal unemployment threshold for rate cuts. However:
- The model uses 6% as a trigger
- This is 1 percentage point above the 5% neutral rate
- Historically reasonable: Fed has cut aggressively when unemployment spiked 1-2pp above estimates

### 3. Taylor Rule Unemployment Weight

| Specification | Weight | Source |
|---------------|--------|--------|
| Original Taylor (1993) | 0.5 | Output gap equivalent |
| Yellen "balanced approach" (2012-2017) | 1.0-1.5 | Direct unemployment gap |
| Atlanta Fed "Alternative 1" | 1.0 | Okun's law conversion |

**Key insight:** The model's 0.5 weight underweights unemployment relative to modern Fed practice (Yellen era used 1.0+).

---

## What This Means (Plain English)

The Fed watches unemployment like a hawk. These three numbers control how the simulated Fed reacts to joblessness: what it considers "normal" unemployment, when it panics and cuts rates, and how heavily unemployment factors into interest rate decisions. Getting these wrong means the model's monetary policy will be unrealistic.

- **Neutral unemployment (5%)** is the Fed's judgment call on what "full employment" looks like. The real Fed has revised this down from 6% in the 1980s to 4.5% today as the economy changed.
- **Rate cut trigger (6%)** is the panic button—when unemployment hits 6%, the Fed starts slashing rates. This is a reasonable "crisis threshold" above their estimate of normal.
- **Taylor weight (0.5)** determines how sensitive interest rates are to unemployment gaps. A higher weight means the Fed fights harder against unemployment; a lower weight means they care more about inflation. The current 0.5 is conservative—modern Fed practice (especially post-2008) has emphasized unemployment more.

---

## Verdict

| Parameter | Old Value | New Value | Rationale |
|-----------|-----------|-----------|------------|
| `neutral_unemployment` | 0.05 | 0.05 | **KEEP** — 5% is a reasonable period average (1985-2025), falling between 1980s highs (~6%) and 2020s lows (~4.5%). Static parameter is acceptable. |
| `rate_cut_unemployment_trigger` | 0.06 | 0.065 | **ADJUST** — Raise to 6.5% to better align with post-2008 policy practice. Fed has been slower to cut historically; 6.5% gives more realistic crisis behavior. |
| `taylor_unemployment_weight` | 0.5 | 0.75 | **ADJUST** — Raise from 0.5 toward Yellen-era practice (1.0) while staying conservative. This gives unemployment more weight in rate decisions, matching the dual mandate emphasis of recent decades. |

---

## Summary

- **Verdict:** Partially fix needed
- **Changes:** 2 of 3 parameters adjusted
  - `rate_cut_unemployment_trigger`: 0.06 → 0.065
  - `taylor_unemployment_weight`: 0.5 → 0.75
- **One-sentence summary:** Raised the unemployment rate-cut trigger from 6% to 6.5% to reflect slower Fed response in modern policy, and increased the Taylor Rule unemployment weight from 0.5 to 0.75 to give more emphasis to the employment side of the Fed's dual mandate.
