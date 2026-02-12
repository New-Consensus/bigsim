# EconSim Success Criteria

Success criteria for evaluating simulation health. These are **evaluation targets**, not hard-coded constraints. The model should achieve these through realistic economic dynamics, not artificial forcing.

---

## Core Principles

1. **No artificial crashes** — A well-calibrated model shouldn't require a massive initial GDP crash. If we see 40%+ drops in year 1, that suggests initial conditions are miscalibrated, not "adjustment."

2. **Government is realistic** — We have unemployment benefits, counter-cyclical spending, and tax revenue. But government can't borrow infinitely. Debt has limits. Same for bank lending.

3. **Stability through mechanism** — The economy should stabilize because the mechanisms work (consumption → production → wages → consumption), not because we clamp values.

---

## Per-Metric Success Criteria

### 1. GDP

**Healthy pattern:**
- Stable from the start, or mild oscillations (±10%) as economy calibrates
- Long-term: stable or slowly growing (1-3% annual)
- No sustained decline > 5 years

**Success range:**
- Quarter-to-quarter variance: < 15%
- Year-over-year change: -5% to +5% (stable growth)
- Never falls below 60% of starting value

**Red flags:**
- ❌ Initial crash > 30% (suggests bad calibration)
- ❌ Continuous decline > 10 years
- ❌ Falls to zero

---

### 2. Unemployment Rate

**Healthy pattern:**
- Should be low with functioning government intervention
- Counter-cyclical spending + unemployment benefits should maintain demand
- Some frictional unemployment is natural (3-5%)

**Success range:**
- Target: 4-8%
- Acceptable: 5-12% average over long run
- Peak during recessions: up to 25%

**Red flags:**
- ❌ Average > 15% sustained (structural unemployment)
- ❌ Peak > 35% (depression-level)
- ❌ 100% (all firms dead)
- ❌ Rising trend without recovery

---

### 3. Inflation

**Healthy pattern:**
- Low and stable
- Some initial adjustment acceptable (first 1-2 years)
- Long-term: 1-3% annual

**Success range:**
- Per period (monthly): -0.5% to +1%
- Annual: 0% to 4%
- Stable variance (not wild swings)

**Red flags:**
- ❌ Deflation > 2% annual sustained (demand collapse)
- ❌ Inflation > 10% annual sustained
- ❌ Increasing volatility over time

---

### 4. Average Wage

**Healthy pattern:**
- Stable or slowly growing
- Should track productivity over time
- Real wage (wage/price) should be stable

**Success range:**
- Real wage stability: ±20% from starting value
- Nominal wage: positive, not collapsing
- Wage growth ≈ productivity growth long-term

**Red flags:**
- ❌ Wages fall > 50% from start
- ❌ Real wages continuously declining
- ❌ Wages → 0

---

### 5. Average Price

**Healthy pattern:**
- Stable or slowly rising (matching inflation target)
- Price-to-wage ratio relatively constant

**Success range:**
- Price/wage ratio: 0.3 to 1.5
- Prices positive
- Price variance (CV) < 30%

**Red flags:**
- ❌ Prices → 0
- ❌ Prices → infinity
- ❌ Price/wage ratio > 3 (workers can't afford goods)

---

### 6. Firm Ecosystem Health (REVISED)

**Philosophy:**
Firm turnover is healthy and natural. The goal is NOT to preserve individual firms, but to maintain
a vibrant ecosystem where failing firms exit and new entrants replace them. The US economy sees
~8-10% of firms born and ~7-9% die each year — this dynamism is a feature, not a bug.

**Healthy pattern:**
- Firm births roughly balance firm deaths (net count stable or growing)
- Size distribution follows power law (many small firms, few large ones)
- Entry occurs when profits are attractive
- Exit occurs when firms are unviable (creative destruction)
- Annual turnover rate: 5-15% (births + deaths)

**Success range:**
- Net firm count: stable ±20% over long run
- Annual entry rate: 3-10%
- Annual exit rate: 3-10%
- Turnover is counter-cyclical (more exits in recessions, more entry in booms)
- New firm 5-year survival rate: 40-60%

**Red flags:**
- ❌ Net firm count declines >30% from peak (ecosystem collapse)
- ❌ Entry rate → 0 sustained (no dynamism, barriers to entry)
- ❌ Exit rate > 20% in single year (mass bankruptcy event)
- ❌ All firms in economy die (complete collapse)
- ❌ Zero turnover (no creative destruction, stagnation)

---

### 7. Bank Loans Outstanding

**Healthy pattern:**
- Proportional to GDP
- Stable loan-to-GDP ratio
- Credit growing with economy, not faster

**Success range:**
- Loan-to-GDP ratio: 50-150%
- Stable or slowly growing
- Credit growth ≤ GDP growth + 2%

**Red flags:**
- ❌ Loans → 0 (credit crunch)
- ❌ Loan growth >> GDP growth (credit bubble)
- ❌ Loans > 200% of GDP (over-leveraged)

---

### 8. Bad Debt

**Healthy pattern:**
- Low after initial stabilization
- Occasional spikes during stress (< 10% of loans)
- Not cumulating indefinitely

**Success range:**
- Annual bad debt: < 3% of outstanding loans
- Stress period: < 10% spike acceptable
- Cumulative bad debt: < 20% of peak loans over full run

**Red flags:**
- ❌ Annual bad debt > 5% sustained
- ❌ Cumulative bad debt > 30% of loans
- ❌ Accelerating bad debt rate

---

### 9. Inventory

**Healthy pattern:**
- 1-3 months of sales is healthy buffer
- Stable inventory-to-sales ratio
- Responds to demand (builds in boom, draws in bust)

**Success range:**
- Inventory months: 1-6 months
- Elevated: 6-9 months (demand weakness)
- Critical: > 9 months (serious demand collapse)

**Red flags:**
- ❌ Inventory months > 12 (severe demand failure)
- ❌ Persistent inventory accumulation (years)
- ❌ Zero inventory with positive demand (supply failure)

---

### 10. Capacity Utilization

**Healthy pattern:**
- 70-85% is optimal
- Room for growth but not idle capacity

**Success range:**
- Normal: 70-85%
- Boom: 85-92%
- Recession: 55-70%

**Red flags:**
- ❌ Sustained < 50% (depression)
- ❌ Sustained 100% (capacity constraint, may limit growth)
- ❌ Declining trend without recovery

---

### 11. Productivity

**Healthy pattern:**
- Stable or slowly growing
- Low variance

**Success range:**
- CV < 15%
- Growth: 0-2% annual
- Never negative

**Red flags:**
- ❌ CV > 30% (unstable)
- ❌ Declining productivity trend
- ❌ Wild period-to-period swings (> 20%)

---

### 12. Household Wealth (Total)

**Healthy pattern:**
- Grows with GDP
- Wealth-to-income ratio stable
- Not concentrating (if tracking distribution)

**Success range:**
- Wealth-to-annual-income ratio: 4-7x (US average ~6x)
- Wealth growth ≈ GDP growth
- Positive real wealth (adjusted for prices)

**Red flags:**
- ❌ Total wealth declining while GDP stable
- ❌ Wealth → 0 (households destitute)
- ❌ Wealth-to-income > 10x sustained (asset bubble)
- ❌ Wealth-to-income < 2x (households depleted)

---

### 13. Firm Cash (Total)

**Healthy pattern:**
- Grows proportionally with GDP
- Firms maintain working capital buffer
- Not hoarding excessively

**Success range:**
- Firm cash-to-GDP ratio: 10-40%
- Growth tracks GDP growth
- Stable variance

**Red flags:**
- ❌ Firm cash → 0 (liquidity crisis)
- ❌ Firm cash >> GDP and growing (hoarding, not investing)
- ❌ All cash concentrated in few firms

---

### 14. Consumption Rate

**Healthy pattern:**
- Aggregate: 75-90%
- Stable over time

**Success range:**
- 70-95% of income consumed
- Variance < 10%

**Red flags:**
- ❌ < 60% sustained (under-consumption, demand shortfall)
- ❌ > 100% sustained economy-wide (aggregate dissaving unsustainable)

---

### 15. Markup (Price over Cost)

**Healthy pattern:**
- Positive but moderate
- Competition keeps markups reasonable
- Stable across sectors

**Success range:**
- Average markup: 10-30%
- Variance: CV < 40%
- Stable or slowly adjusting

**Red flags:**
- ❌ Negative markup (selling below cost)
- ❌ Markup > 100% sustained (monopoly pricing)
- ❌ Markup variance > mean (unstable)

---

### 16. Dividends

**Healthy pattern:**
- Positive when firms profitable
- Payout ratio reasonable (not 100%)
- Grows with profits

**Success range:**
- Dividend payout ratio: 20-60% of profits
- Positive dividends when profits positive
- Dividends ≤ profits (not borrowing to pay dividends)

**Red flags:**
- ❌ Dividends while losing money
- ❌ Dividends > profits sustained
- ❌ Zero dividends with high profits (hoarding)

---

### 17. Government Spending

**Healthy pattern:**
- Counter-cyclical: rises when GDP falls, moderates when GDP grows
- Proportional to economy size
- Realistic as % of GDP

**Success range:**
- Government spending: 15-35% of GDP
- Counter-cyclical correlation: negative with GDP growth
- Stable long-term ratio

**Red flags:**
- ❌ Pro-cyclical spending (amplifies cycles)
- ❌ Spending → 0 (no stabilization)
- ❌ Spending > 50% of GDP sustained (crowding out)

---

### 18. Government Revenue

**Healthy pattern:**
- Pro-cyclical: rises with GDP, falls in recession
- Roughly matches spending long-term
- Tax rate effective and reasonable

**Success range:**
- Revenue: 15-35% of GDP
- Revenue/spending ratio: 0.7-1.3 over business cycle
- Stable effective tax rate

**Red flags:**
- ❌ Revenue → 0 (tax system failure)
- ❌ Revenue << spending persistently (unsustainable deficits)

---

### 19. Government Debt

**Critical constraint — debt sustainability matters but strict ratios vary by country:**

**Success range:**
- Debt-to-GDP ratio: < 100% ideal (like pre-2008 US)
- Acceptable: up to 200% (like Japan, Italy)
- Hard ceiling: 300% (beyond this = crisis mode)

**Healthy pattern:**
- Counter-cyclical: rises in recession, falls in expansion
- Should stabilize over full business cycles
- Interest payments sustainable relative to revenue

**Red flags:**
- ❌ Debt-to-GDP > 300% (sovereign debt crisis territory)
- ❌ Debt growing faster than GDP for 20+ years
- ❌ Interest payments > 20% of revenue

---

## Summary Scorecard

| Metric | Target | Acceptable | Red Flag |
|--------|--------|------------|----------|
| GDP stability (CV) | < 20% | < 30% | > 40% |
| Unemployment (avg) | 4-8% | 5-12% | > 15% |
| Inflation (annual) | 1-3% | 0-5% | > 10% or < -2% |
| Net firm count stability | ±10% | ±20% | > -30% decline |
| Annual turnover (entry+exit) | 5-10% | 3-15% | < 2% or > 25% |
| Bad debt (annual) | < 1% | < 3% | > 5% |
| Inventory months | 1-3 | < 6 | > 9 |
| Capacity utilization | 75-85% | 60-90% | < 50% |
| Markup | 15-25% | 10-40% | < 0% or > 100% |
| Gov debt-to-GDP | < 100% | < 200% | > 300% |
| Bank loans-to-GDP | 80-120% | 50-150% | > 200% |

---

## What These Criteria Test

1. **Does the circular flow work?** — Money flows from wages to consumption to firm revenue to wages.

2. **Does government stabilize?** — Counter-cyclical spending prevents crashes, unemployment benefits maintain demand.

3. **Are credit dynamics healthy?** — Banks lend, get repaid, bad debt is contained.

4. **Is growth sustainable?** — No bubbles, no death spirals, no infinite debt.

5. **Are constraints realistic?** — Government can't borrow infinitely, banks can't lend infinitely, resources are finite.

---

## Phase B: Scenario Comparison Criteria

These criteria evaluate the three AI displacement scenarios. Targets are for 240-month (20-year) simulations with sectors + AI enabled (start_period=60).

### Baseline (AI Displacement, No Policy)

| Metric | Target | Notes |
|--------|--------|-------|
| Peak unemployment | > 25% | Knowledge workers displaced, demand spiral |
| GDP decline from peak | > 30% | Aggregate demand destruction |
| Knowledge sector unemployment | > 50% | First and hardest hit |
| Physical sector unemployment (initial) | < 10% | Not directly affected by AI |
| Physical sector unemployment (late) | > 15% | Demand spiral spreads |

### AI + UBI

| Metric | Target | Notes |
|--------|--------|-------|
| UBI funding gap opens | By month 84 | Tax base erosion visible |
| Required corp tax rate | > 100% by month 120 | Impossible to fund from profits |
| Debt/GDP | > 200% by month 180 | Unsustainable trajectory |
| Unemployment (initial) | Lower than baseline | UBI maintains demand temporarily |
| Income tax revenue decline | > 50% | Structural tax base problem |

### AI + Public Ownership

| Metric | Target | Notes |
|--------|--------|-------|
| Peak unemployment | < 10% | Nationalized firms keep workers |
| GDP decline from peak | < 15% | Demand maintained |
| Average hours per worker | Decreasing | Hours shared across workforce |
| Public firm count | Increasing | Progressive nationalization |
| Leisure index | Increasing | Workers get more free time |

### Narrative Coherence

The three scenarios should tell a clear story:
1. **Without intervention**: AI creates a demand spiral (knowledge workers fired -> less consumption -> all sectors contract)
2. **UBI**: Temporarily stabilizes demand, but the tax base that funds it erodes as corporate profits fall to near-zero (D5 markup competition), creating an unsustainable debt trajectory
3. **Public ownership**: Prevents the spiral by keeping workers employed at reduced hours, running AI-automated firms at cost, and sharing productivity gains as leisure

---

## Model Status (as of 2026-02-11)

### Baseline Economy (no AI, 5 random seeds, 240 months)
- Unemployment: 4-6% average (target: 4-8%) -- PASS
- GDP growth: 1-3% annual (target: 0-5%) -- PASS
- Inflation: 1-3% annual (target: -1% to 4%) -- PASS
- Debt/GDP: 40-80% (target: < 150%) -- PASS
- Firm count: stable within 10% -- PASS

### With Sectors + AI Enabled
- Differential sector impact visible -- PASS
- Knowledge sector unemployment rises first -- PASS
- Demand spiral spreads to other sectors -- PASS
- Tax decomposition shows structural erosion -- PASS

---

## Usage

Run simulations and evaluate against these criteria. If metrics consistently hit red flags:
1. Check model mechanisms (is the circular flow working?)
2. Check calibration (are initial conditions reasonable?)
3. Check policy parameters (is government intervention strong enough but not unrealistic?)

The goal: a stable, realistic economy that demonstrates how policy (unemployment insurance, counter-cyclical spending, job guarantee) prevents market failures — and how AI displacement challenges each policy approach differently.
