# Gemini 2.5 Pro — Plan Review

*Critical review of IMPLEMENTATION_PLAN.md*

---

## Will Phase 1 Achieve Stability?

**Unlikely.** The current specification creates dangerous direct feedback loops without necessary buffers.

### Problems:

1. **Pro-Cyclical Hiring/Firing** — Firms forecast demand only based on last period's revenue. A minor dip causes layoffs → reduces income → guarantees lower consumption → more layoffs. Recipe for death spiral from the start.

2. **No Inventory Buffer** — Firms produce and sell in same step. No inventory to absorb shocks. Production rigidly tied to last period's sales, amplifying volatility.

3. **Fixed Money Supply** — Bank deferred to Phase 2 means total money is fixed. Firms can't get working capital to hire *before* revenue increases. Starves economy of liquidity.

---

## Red Flags and Gaps

1. **CRITICAL: Market Clearing Missing** — Plan has Production (supply) and Consumption (demand) but no step where they meet. How is demand distributed among firms? What if supply > demand? Do firms build inventory? Slash prices?

2. **No Initial State Definition** — How is the world created? Initial wealth distribution? Firms start with cash and employees? Poor starting state can doom simulation.

3. **Wages Are Static** — `wage` field exists but no mechanism for how wages are set or change. Misses key economic dynamic.

4. **Simplistic Labor Market** — Just a FIFO queue. No wage negotiation, skills matching, or search friction.

---

## Recommendations for Stable Phase 1

### 1. Introduce Inventories
Allow firms to hold inventory. Production decision = `expected_demand - current_inventory`. Provides critical buffer.

### 2. Soften Hiring Logic
Use moving average of revenue (last 3-6 months) instead of just last period. Smooths firm behavior, dampens feedback loop.

### 3. Implement Simple Bank (Even in Phase 1)
Single government bank providing basic interest-free working capital loans. Solves liquidity problem without full banking system.

### 4. Define Market Clearing
Simplest method: proportional distribution. Firm A produced 10% of supply → gets 10% of demand. Handle excess/shortfall with inventory changes.

---

## Stability Criteria (What's Missing)

For this model, realistic criteria should include:

- **Macro Stability:** GDP, unemployment, consumption should converge to equilibrium or steady growth, not explode or collapse
- **Realistic Volatility:** Unemployment should fluctuate 3-7%, not swing 0-50% in a few steps
- **Shock Resilience:** Small random shocks should not crash the whole economy

---

## Testing Protocol Needs

1. **Unit Tests** — Agent-level logic (consumption function, etc.)
2. **Integration Tests** — Verify flow of funds (wages paid = wages received)
3. **Sensitivity Analysis** — Parameter sweeps to ensure sensible responses
4. **Shock Testing** — One-time shocks to test resilience

---

*These critiques should be incorporated before executing the plan.*
