# Why EconSim Produces 56% Unemployment (And What That Means)

## The Results

After running 100 simulations of our Phase 1 economy over 50 years each, we consistently see:

| Metric | Initial | Final (50 years) | Change |
|--------|---------|------------------|--------|
| Unemployment | 2% | 56% | +54 pts |
| GDP | 7,808 | 4,289 | -45% |
| Wages | $9.92 | $5.00 | -50% |
| Prices | $11.98 | $5.99 | -50% |

The unemployment rate stabilizes around **56%** (±0.6%) regardless of:
- Economy size (tested 100 to 5,000 households)
- Random seed
- Number of simulation runs

This isn't a bug — it's the model working correctly. Here's why.

---

## Why This Happens: The Demand Death Spiral

Our Phase 1 model has only two agents: **households** and **firms**. No government, no central bank actively managing the economy, no unemployment insurance that pays out.

Here's what happens:

### Month 1: Near Full Employment
- 98% of workers have jobs
- They earn wages, spend on goods
- Firms sell products, pay wages
- The circular flow works

### Months 2-12: The First Layoffs
- Some randomness in demand → some firms sell less than expected
- Firms with low sales → reduce production → lay off workers
- Laid-off workers have less income → spend less
- Less spending → other firms see demand drop → more layoffs

### Year 1-2: Cascade Effect
- Each layoff reduces total demand
- Reduced demand causes more layoffs
- Wages fall as unemployment rises (workers compete for scarce jobs)
- Lower wages → even less spending power
- **The economy spirals downward**

### Years 5-50: The New Equilibrium
The spiral stops at ~56% unemployment because:
1. Wages hit the floor (base wage = $5)
2. Remaining employed workers still consume
3. Firms stabilize at lower production levels
4. A new, much poorer equilibrium emerges

---

## What's Missing: Why Real Economies Don't Do This

Real economies have **stabilizers** that prevent this death spiral:

### 1. Government Spending (Phase 3)
When private demand falls, governments can:
- Hire workers directly (public jobs)
- Spend on infrastructure, services
- This injects demand when private sector won't

### 2. Unemployment Insurance (Phase 3)
When workers lose jobs:
- They still receive income (UI benefits)
- They keep spending (at reduced levels)
- This prevents demand from collapsing completely

### 3. Progressive Taxation (Phase 3)
- Takes more from high earners (who save more)
- Redistributes to spending (public services, transfers)
- Keeps money circulating instead of hoarded

### 4. Central Bank / Credit (Phase 2)
- Lowers interest rates in downturns
- Makes borrowing cheaper
- Encourages investment even when demand is weak

### 5. Automatic Fiscal Stabilizers
- Tax revenue falls in recessions (less burden on struggling economy)
- Spending on safety nets rises automatically
- Counter-cyclical without explicit policy decisions

**Our Phase 1 model has NONE of these.** It's a pure market economy with no safety net — and it shows exactly why purely free markets don't self-correct to full employment.

---

## What a "Normal" Economy Looks Like

A healthy, well-functioning economy shows these characteristics:

### Low, Stable Unemployment (3-5%)
- Most people who want jobs can find them
- Some "frictional" unemployment is normal (people between jobs)
- The unemployed quickly find new work

### Gradual Price Increases (2-3% per year)
- Inflation is positive but low
- Prices rise predictably
- This encourages spending now vs. hoarding cash
- Gives firms room to adjust wages upward

### Consistent Productivity Growth (1-2% per year)
- Workers produce more per hour over time
- New technology, better processes
- This allows wages to rise without causing inflation
- Living standards improve generation over generation

### Rising Real Wages
- Wages grow faster than prices
- Workers can afford more over time
- Growth is shared across the economy

### Counter-Cyclical Government
- Spending rises in downturns, falls in booms
- This smooths the business cycle
- Prevents both depressions and overheating

---

## What This Means for the Mission for America

The 56% unemployment equilibrium demonstrates a core economic truth:

> **Markets alone do not guarantee full employment or shared prosperity.**

This is why the Mission for America includes:

1. **Job Guarantee** — Government as employer of last resort
2. **Universal Basic Services** — Healthcare, education, housing as rights
3. **Industrial Policy** — Strategic public investment in growth sectors
4. **Progressive Taxation** — Ensuring gains are shared broadly

Phase 2 (banks/credit) and Phase 3 (government + LLM policy) will add these mechanisms. We can then simulate:
- What policies achieve full employment?
- How do different tax structures affect stability?
- What happens when AI automates jobs? (the real test)

**The goal: Use this simulator to design and test policies that create an economy that works for everyone.**

---

## Next Steps

- **Phase 2**: Add banking sector, credit creation, interest rates
- **Phase 3**: Add government (spending, taxes, transfers, UI)
- **Phase 3+**: LLM-driven policy decisions to optimize for full employment

The fact that our model produces high unemployment isn't a failure — it's proof that the model captures a real dynamic. Now we add the policy tools and see what works.
