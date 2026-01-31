# Gemini 2.5 Pro Brainstorm — AI Economic Simulation

*Response to design questions about modeling the AI/AGI economic transition*

---

## 1. Key Feedback Loops to Get Right

### The Demand Spiral (Keynesian Multiplier)
```
↑AI Adoption → ↓Labor Demand (knowledge sectors) → ↓Household Income → 
↓Aggregate Consumption → ↓Corporate Revenue → ↓Profit & Investment → 
↓Labor Demand (even physical sectors) → (cycle repeats)
```

**Implementation:** Output of one agent group becomes input for next. Challenge is in delays and magnitudes — laid-off agents don't stop consuming instantly.

### The Profit Squeeze (Bertrand Competition)
```
↑AI Adoption → ↓Marginal Costs → Firms lower prices for market share → 
Competitors match/undercut → Price → MC → Profit Margin → 0
```

**Implementation:** Dynamic pricing model: `p_i(t) = mc_i(t) * (1 + μ_i(t))` where markup `μ` adjusts based on market share changes.

### Sectoral Shift & Wage Pressure
```
↑Layoffs in Knowledge → ↑Labor Supply in Physical/Service → 
↓Equilibrium Wage (excess supply) → ↓Income for service workers → 
↓Aggregate Consumption
```

**Implementation:** Agents have `sector` attribute. Unemployed knowledge workers can seek physical sector jobs. Wage-setting sensitive to labor pool size.

### Investment/Deflation Loop (The "Good" Deflation Trap)
```
↑Productivity → ↓Prices (competition) → ↑Real Purchasing Power BUT
↓Expected Future Prices → Delay purchases ("cheaper tomorrow") → 
↓Aggregate Demand → (reinforces demand spiral)
```

**Implementation:** Household agents need `expectations` module. Consumption depends on *expected* price level, not just current.

---

## 2. Common ABM Mistakes to Avoid

1. **Homogeneous Agents** — Introduce distributions for wealth, income, propensity to consume. Prevents synchronized behavior.

2. **Static/Rational Expectations** — Use **adaptive expectations**: `ExpectedInflation(t+1) = α * ActualInflation(t) + (1-α) * ExpectedInflation(t)`

3. **Ignoring Balance Sheets** — Agents need assets (savings) and liabilities (debt). Laid-off agents draw down savings, not instant zero consumption.

4. **Absence of a "Sink"** — If firms can't invest profitably, they accumulate cash, starving circular flow. Model this explicitly.

---

## 3. Demand Modeling (Beyond Simple Income)

**Framework:** Life-Cycle/Permanent Income Hypothesis adapted for ABM

For each household `h`:
```
C_h(t) = c_y * Y_h(t) + c_w * W_h(t)
```

Where `c_y` and `c_w` are **state-dependent**:

- **If unemployed:** `c_y` high (spend any income), `c_w` depends on fear/expectations
- **If employed:** `c_y` lower, `c_w` might be negative (saving)

This enables:
- **Consumption Smoothing** — Newly unemployed use wealth to maintain consumption
- **Precautionary Savings** — Rising unemployment → increased savings even among employed

---

## 4. Modeling Competition → Zero Profits

1. **Firm `marginal_cost(t)`** — Decreasing function of AI_investment for knowledge firms
   
2. **Dynamic Pricing Rule:**
   - Cost-Plus: `p_i(t) = marginal_cost_i(t) * (1 + markup_i(t))`
   - Dynamic Markup adjusts on market share:
     - Market share ↑ → markup ↑ (probe for higher profit)
     - Market share ↓ → markup ↓ (cut price to regain share)

3. **Market Share Allocation** — Use **logit choice model** (probability inversely proportional to relative price)

4. **The Squeeze** — As MC → 0 for all firms, price and profit naturally → 0

---

## 5. Literature & Models

### Core ABM/ACE Theory
- **"Growing Artificial Societies"** — Epstein & Axtell (foundational)
- **Leigh Tesfatsion's ACE website** — Exhaustive resources
- **"The Origin of Wealth"** — Eric Beinhocker (conceptual intro to complexity economics)

### Models of Tech Change & Inequality
- **Dosi, Fagiolo, Roventini (2010)** — "Schumpeter meeting Keynes" — landmark ABM integrating innovation, investment, macro dynamics
- **INET Oxford Complexity Economics group** — J. Doyne Farmer's work on debt-deflation
- **EURACE model** — Large-scale European ABM

### Julia Resources
- **Agents.jl** — Excellent documentation
- **QuantEcon Julia lectures** — Underlying economic/computational methods

---

## 6. Killer Visualization: The Eroding Tax Base

### Stacked Area Chart Over Time

**X-axis:** Time (simulation steps)
**Y-axis:** Total Value ($)

**Stacks:**
1. 🔵 **Labor Income (Wages)** — Large at t=0, dramatically shrinks as AI replaces workers
2. 🟢 **Capital Income (Profits)** — May bulge initially, then shrinks as competition squeezes margins
3. 🔴 **Tax Revenue** — Derivative: `(Wages * tax_rate_w) + (Profits * tax_rate_p)` — semi-transparent overlay

### The Visual Punchline

Add a **static dashed line** = "Required UBI Funding" (`Num_Unemployed * UBI_per_person`)

**The animation:**
- Early: Red tax line far above dashed UBI line ✓
- Middle: Red line crashes through dashed line ⚠️
- End: Ever-widening gap between falling tax revenue and steady/rising UBI need ❌

**The argument:** You cannot fund a constant expense from a tax base being competed away to zero.

---

*This brainstorm will be synthesized with the spec document and Zack's input.*
