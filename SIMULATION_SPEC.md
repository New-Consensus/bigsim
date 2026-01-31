# AI Economic Transition Simulator — Full Specification

*A comprehensive spec for modeling the economic impact of AI/AGI on employment, demand, and policy responses.*

**Goal:** Build a simulation that can demonstrate:
1. The demand spiral when AI causes mass layoffs
2. Why "tax workerless companies for UBI" may not work mathematically
3. The absurdity of keeping prices artificially high just to tax them
4. Why nationalization/public AI services might be the logical endpoint

**Audience:** Policymakers, economists, and the public (via visualizations)

---

## What We've Built (Phases 1-5) ✅

### Current Capabilities
- **Firm Exit**: Firms that stay insolvent go bankrupt (workers laid off, bank absorbs losses)
- **Firm Entry**: New firms spawn when economy is profitable and labor available
- **Productivity Dynamics**: 2%/year growth + random shocks
- **AI Revolution**: Firms adopt AI (4x productivity, 75% fewer workers)
- **Dashboard**: Visualizations for all metrics

### Current Limitations
- **Homogeneous firms**: All firms are identical (no sectors)
- **No demand feedback**: Firm entry checks profitability but not aggregate demand explicitly
- **No taxes**: Government is passive
- **No UBI mechanism**: Can't test policy interventions properly
- **No international trade**: Closed economy (no arbitrage escape)

---

## What We Need to Model (Phase 6+)

### 1. Sectoral Heterogeneity

**The insight:** Not all jobs are equally replaceable by AI.

| Sector | AI Impact | Labor Need Post-AGI |
|--------|-----------|---------------------|
| Knowledge work | Full replacement | ~0% |
| Physical services (spa, nursing) | Low replacement | ~80-100% |
| Hybrid (warehouse) | Partial replacement | ~20-50% |
| New AI-native firms | Born automated | ~0-5% |

**Implementation needs:**
- Firms have a `sector` attribute
- Each sector has `ai_replaceability` (0-1)
- AI adoption reduces labor proportionally to replaceability
- New knowledge-work firms spawn with 0 workers (already AI-native)

### 2. Demand Feedback Loop (THE CRITICAL PIECE)

**The spiral:**
```
AI layoffs → Unemployment ↑ → Household income ↓ → 
Consumption ↓ → Firm revenue ↓ → More layoffs → 
(repeat until equilibrium or collapse)
```

**What BeforeIT already has:**
- Household consumption is income-based
- Unemployed workers have lower income (unemployment benefits only)

**What we need to verify/strengthen:**
- Aggregate demand = Σ(household consumption)
- Firm revenue depends on aggregate demand
- Firm hiring/firing responds to revenue
- The feedback loop is strong enough to show the spiral

**What we need to add:**
- Firm entry should check aggregate demand, not just profitability
- Possibly: "demand shock" tracking when unemployment spikes

### 3. Competition → Zero Profits

**The insight:** If AI makes marginal cost ≈ $0, competition drives prices to marginal cost, profits to zero.

**Why this matters for tax policy:**
- You can't tax profits that don't exist
- "Tax the robots" fails if there's nothing to tax

**Implementation needs:**
- Price = f(marginal cost, competition intensity)
- As AI spreads, marginal costs drop
- Competitive pressure drives prices down
- Profit margins compress toward zero
- Track: profit margin over time as AI adoption increases

### 4. Tax & Fiscal System

**Current state:** Government exists in BeforeIT but is passive for our purposes.

**What we need:**
- **Corporate tax**: Tax on firm profits
- **Payroll tax**: Tax on wages (disappears as workers disappear!)
- **Consumption tax**: Tax on purchases
- **Robot/automation tax**: Tax on AI adoption or capital replacing labor
- **Government spending**: Including UBI transfers

**Key dynamics to model:**
- Tax base erosion as workers disappear
- Revenue shortfall when profits compete to zero
- UBI funding gap

### 5. UBI Mechanism

**Scenarios to test:**

| UBI Funding Source | Viability |
|-------------------|-----------|
| Corporate tax on profits | Fails if profits → 0 |
| Wealth tax | Might work but capital flight |
| Payroll tax | Fails as employment → 0 |
| Deficit/money creation | Works but inflation? |
| Price floor tax | "Absurd ritual" — works but why? |

**Implementation:**
- UBI = fixed transfer to all households each period
- Funded by tax revenue (test different sources)
- Track: Can revenue actually fund the UBI?

### 6. The "Absurd Ritual" Demonstration

**Zack's insight:** If we:
1. Tax AI companies to keep prices high
2. Give that tax money to people as UBI
3. They use it to buy the expensive AI goods

...then we're just cycling money through a bureaucracy for no reason. Why not just make the goods free?

**What the sim should show:**
- Scenario A: Tax → UBI → Buy at taxed price (complex, inefficient)
- Scenario B: Nationalize/public option → Free at point of use (simple, same outcome)

### 7. International Arbitrage (Simplified)

**The problem:** If you tax domestic AI services heavily, people use foreign ones.

**Simple model:**
- "Rest of World" offers same services at lower price
- Domestic demand "leaks" to foreign when price gap exceeds threshold
- This erodes domestic tax revenue further

---

## Open Questions for Brainstorm

### Economics Questions

1. **Demand floor:** Is there a natural floor to the demand spiral, or can it collapse completely? (Answer: probably stabilizes at subsistence + unemployment benefits, but at massive GDP loss)

2. **New industries:** Historically, tech transitions created new industries that absorbed workers. Will AI be different? If AI can do the new jobs too, the compensation mechanism fails.

3. **Capital share:** As labor share → 0, does capital share → 100%? What does that economy look like? (Answer: whoever owns the AI owns everything)

4. **Price discovery:** In a zero-marginal-cost economy, how are prices even set? Pure competition → 0, but monopoly → infinity. What's the equilibrium?

### Modeling Questions

5. **Granularity:** How many sectors do we need? (Probably 3-5: knowledge, physical services, hybrid, government, new-AI-native)

6. **Time scale:** What's realistic for AI adoption? 5 years? 20 years? (Affects whether adjustment mechanisms can work)

7. **Policy lag:** How long does it take to implement UBI once crisis hits? (Affects how bad the trough gets)

8. **Behavioral realism:** Do households really cut spending linearly with income? Or is there smoothing, debt, etc.?

### Visualization Questions

9. **What story do we tell?** 
   - "Here's why tax-for-UBI doesn't work" (policy audience)
   - "Here's what happens without intervention" (alarm bell)
   - "Here's why public AI services make sense" (solution pitch)

10. **What's the killer chart?** The one image that makes the argument.

---

## Proposed Entity Model

### Households
- `income`: wages + UBI + unemployment_benefit
- `consumption`: f(income, savings_rate)
- `employed`: boolean
- `sector_skills`: which sectors they can work in

### Firms
- `sector`: knowledge | physical | hybrid | ai_native
- `has_ai`: boolean
- `productivity`: output per worker
- `labor_demand`: how many workers needed
- `price`: set by cost + markup (compressed by competition)
- `profit`: revenue - costs - taxes
- `tax_paid`: corporate tax on profit

### Government
- `tax_revenue`: Σ(corporate + payroll + consumption + robot taxes)
- `spending`: UBI + other
- `deficit`: spending - revenue

### Rest of World (simplified)
- `foreign_price`: price of AI services abroad
- `import_demand`: domestic demand that leaks to foreign

---

## Feedback Loops to Validate

### Loop 1: Demand Spiral (must work)
```
Unemployment ↑ → Income ↓ → Consumption ↓ → 
Firm revenue ↓ → Layoffs ↑ → Unemployment ↑
```

### Loop 2: Competition Squeeze (must work)
```
AI adoption ↑ → Marginal cost ↓ → Competitive pressure ↑ → 
Prices ↓ → Profit margins ↓ → Tax revenue ↓
```

### Loop 3: UBI Stabilizer (test if it works)
```
Unemployment ↑ → UBI kicks in → Income floor → 
Consumption stabilizes → Demand stabilizes → 
Layoffs slow → Equilibrium (at what unemployment level?)
```

### Loop 4: Arbitrage Leak (optional but realistic)
```
Domestic tax ↑ → Domestic price ↑ → 
Foreign services more attractive → 
Demand leaks abroad → Domestic revenue ↓
```

---

## Next Steps

1. **Brainstorm with Gemini 3.0 Pro** — Get alternative perspectives on model design
2. **Literature check** — How to build good economic simulations (not AI unemployment specifically)
3. **Review with Zack** — Answer open questions, prioritize features
4. **Entity-relationship diagram** — Visual map of the model
5. **Feedback loop validation** — Make sure dynamics work as expected
6. **Implementation plan** — Possibly rebuild from scratch if current architecture doesn't fit

---

## Success Criteria (Revised)

The simulation succeeds if it can:

1. **Show the demand spiral** — Unemployment spike → consumption crash → visible on charts

2. **Demonstrate tax-for-UBI failure** — Profit competition erodes tax base, revenue < UBI cost

3. **Compare policy scenarios** visually:
   - No intervention: collapse
   - UBI via corporate tax: insufficient
   - UBI via money creation: works but show inflation?
   - Public AI services: works cleanly

4. **Be usable by non-economists** — Dashboard that tells the story

---

*This spec will be refined after brainstorming with Gemini and Zack's input.*
