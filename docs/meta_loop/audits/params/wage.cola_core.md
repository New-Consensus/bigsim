# COLA Core Parameters Audit

**Date:** 2026-02-24  
**Auditor:** Subagent (BeforeIT-Sim Parameter Audit)  
**Parameters Reviewed:** 
- `param.wage.target_cola_monthly` = 0.003 (3.6%/year)
- `param.wage.cola_margin_threshold` = 0.10 (10%)

---

## Summary

**Verdict:** Both parameters need adjustment.

| Parameter | Current Value | Issue | Recommended Fix |
|-----------|--------------|-------|-----------------|
| `target_cola_monthly` | 0.003 (3.6%/yr) | Too high vs historical COLA | → 0.002 (2.4%/yr) |
| `cola_margin_threshold` | 0.10 (10%) | Excludes majority of firms | → 0.05 (5%) |

---

## Research Findings

### 1. Historical Social Security COLA (1985-2025)

The Social Security COLA mechanism uses CPI-W (Consumer Price Index for Urban Wage Earners) to calculate annual adjustments. Historical data:

| Period | Average COLA |
|--------|--------------|
| 1985-1990 | ~3.1% (higher inflation post-1980) |
| 1990-2000 | ~2.5% |
| 2000-2010 | ~2.3% |
| 2010-2020 | ~1.7% |
| 2021-2025 | ~2.5-3.2% |

**Key insight:** The 40-year average is approximately **2.0-2.5%**. The model's 3.6% is nearly double the historical average and closer to the 1980s peak inflation era.

### 2. Fed Inflation Target

The Federal Reserve's official inflation target is **2%** (PCE inflation). The model aims for 3.6% — significantly above the Fed's target.

### 3. Union Contract COLA Provisions

Union contracts typically include:
- **Minimum + maximum caps**: 2-4% range
- **CPI-based triggers**: Reopen negotiations when CPI exceeds thresholds
- **Guaranteed minimums**: e.g., 2.5% regardless of inflation

Most union COLAs are **capped at 3-4%** to protect employers from high-inflation scenarios.

### 4. Corporate Profit Margins

| Metric | Value |
|--------|-------|
| S&P 500 net margins (2024) | ~9.75% |
| Average corporate net margin | ~6-7% |
| Median corporate margin | ~6.5% |
| Many industries | 3-7% |

**Key insight:** A 10% margin threshold would exclude the **majority of firms** from COLA eligibility. Most firms operate at 5-8% margins, not 10%+.

---

## What This Means (Plain English)

COLA is the raise you get just for inflation — it's supposed to keep your purchasing power from eroding. Social Security does this every year, and many union contracts include it. In our model, every firm tries to give workers a 3.6% annual raise as a baseline, but only if their profit margins are healthy enough (above 10%).

**The problem:** 3.6% is too high. Historical Social Security COLAs average only 2-2.5%, and the Fed tries to keep inflation at 2%. Meanwhile, the 10% margin threshold is also unrealistic — most companies only make 5-8% profit margins, so requiring 10% would mean most workers don't get COLA at all.

**The fix:** Lower the COLA target to 2.4% (closer to historical norms and Fed target) and lower the margin threshold to 5% (so healthy-enough companies can afford it).

---

## Analysis

### Target COLA (0.003 → 0.002)

**Why change:**
1. Historical Social Security COLA averages 2-2.5% — model at 3.6% is 44-80% too high
2. Fed's explicit inflation target is 2% — model should anchor near this
3. Union contracts cap COLA at 3-4%, not use it as a baseline floor
4. The 3.6% creates inflationary pressure inconsistent with modern low-inflation environment

**Risk:** Lowering to 2.4% may reduce wage-driven inflation pressure, but this is desirable given historical norms.

### Margin Threshold (0.10 → 0.05)

**Why change:**
1. Average corporate margins are 6-7%, not 10% — 10% threshold excludes majority
2. Only S&P 500 "elite" firms consistently hit 10%+
3. With 10% threshold, most firms can't afford COLA, undermining its purpose as institutional floor
4. 5% threshold means "marginally profitable" firms can still provide COLA

**Risk:** Lower threshold may strain some firms during downturns, but model has unemployment-responsive scaling (`cola_scaling_threshold`, `cola_severe_slack_rate`) to handle that.

---

## Recommendation

Apply both fixes:
- `target_cola_monthly`: 0.003 → 0.002
- `cola_margin_threshold`: 0.10 → 0.05

This brings the COLA system closer to real-world institutions while maintaining its role as an inflation-anchoring wage floor.

---

## References

1. SSA COLA History: https://www.ssa.gov/oact/cola/colaseries.html
2. BLS CPI Methodology: https://www.bls.gov/cpi/factsheets/escalation.htm
3. NYU Stern Margin Data: https://pages.stern.nyu.edu/~adamodar/New_Home_Page/datafile/margin.html
4. Corporate Profits Data: https://www.stlouisfed.org/on-the-economy/2025/apr/whats-driving-surge-us-corporate-profits
