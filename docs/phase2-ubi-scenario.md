# Phase 2: UBI Scenario — Design & Success Criteria

*AI disruption + Universal Basic Income response*

---

## Philosophy: Phase 2 Success Criteria Are Different From Phase 1

**Phase 1** success criteria constrain *outcomes*: GDP should grow 2-3%, unemployment should stay 4-5%, inflation near 2%, etc. The goal is to validate that the model produces a realistic US economy.

**Phase 2** success criteria constrain *dynamics*: the causal chains between events must be plausible. We are **not** constraining outcomes. It's perfectly acceptable for:
- Debt to reach thousands of percent of GDP
- Hyperinflation to emerge
- Unemployment to hit 50%+
- The economy to enter a sustained depression
- Social breakdown to occur

**Any physically possible outcome is acceptable.** The whole point of Phase 2 is to explore what different policy paths produce — including catastrophic ones. We *want* to see scenarios where things break down, because that's what we're trying to understand and communicate.

**What we reject:** Unrealistic dynamics. If the model produces an outcome through an implausible causal chain, that's a failure — not of the scenario, but of the simulation mechanics. The acceptance criteria below are designed to catch these implausible dynamics.

---

## Scenario Design: UBI Response to AI Disruption

### Timeline

| Period | Duration | Steps | Description |
|--------|----------|-------|-------------|
| Phase 1 (warm-up) | Years 1-40 | Steps 1-480 | Standard "real US economy" — bubble cycles, existing criteria apply |
| Phase 2, Period A | Years 41-45 | Steps 481-540 | AI disruption begins. **Normal government response only** (same as Phase 1: bailouts, stimulus, UI, Fed intervention). No UBI. |
| Phase 2, Period B | Years 46-60 | Steps 541-720 | UBI activated. Government continues all normal responses AND pays UBI to all citizens. |

**Total simulation: 60 years (720 steps)**

### Phase 2, Period A: Normal Government Response (Years 41-45)

During the first 5 years of AI disruption, the government responds exactly as it does in Phase 1:
- Federal Reserve rate cuts and QE
- Bank bailouts (TBTF)
- Fiscal stimulus (spending, tax cuts, transfers)
- Enhanced unemployment insurance
- Stimulus checks
- PPP-style business support
- All existing automatic stabilizers

**No new policy mechanisms.** This period establishes the baseline: what happens when AI disrupts the economy and the government uses only its existing playbook?

### Phase 2, Period B: UBI Activated (Years 46-60)

At step 541 (start of year 46), UBI payments begin:

#### UBI Parameters

| Parameter | Default | Description |
|-----------|---------|-------------|
| `ubi_enabled` | `true` | Whether UBI is active |
| `ubi_start_step` | `541` | Step when UBI payments begin |
| `ubi_pct_of_lowest_wage` | `0.80` | UBI amount as fraction of lowest working-class full-time monthly salary |
| `ubi_recalculation_interval` | `12` | Months between recalculating UBI amount (to track inflation) |
| `ubi_recipient_filter` | `:all_citizens` | Who receives UBI (default: everyone) |

#### UBI Amount Calculation

Each recalculation period:
1. Find the lowest full-time wage among currently employed working-class households
   - "Working-class" = households employed in production, transport, construction, service sectors (occupation categories: `support_svc`, `construction`, `prod_trans`)
   - "Full-time" = standard monthly wage (not partial/gig)
2. Multiply by `ubi_pct_of_lowest_wage` (default: 0.80)
3. That's the monthly UBI payment per household

**Why recalculate periodically:** Inflation and wage dynamics will change the nominal value of "lowest working-class wage" over 15 years. The UBI amount should reflect current purchasing power, not be frozen at its year-46 value.

**Why 80% of lowest wage:** High enough to provide genuine security. Low enough that working still provides a meaningful income premium. This is a starting default — the parameter is adjustable for sensitivity testing.

#### Funding

UBI is funded through deficit spending (government debt increases). No new taxes are imposed to fund it by default. This is a deliberate design choice: we want to see the debt dynamics play out. The simulation will show whether this is sustainable or leads to fiscal crisis.

*(Future runs can test UBI funded by corporate taxes, wealth taxes, or AI productivity dividends.)*

#### Interaction with Existing Programs

UBI **stacks on top of** existing government programs:
- Unemployment insurance continues as normal
- Stimulus programs continue if triggered
- Fed monetary policy continues as normal
- All automatic stabilizers remain active
- UBI is an additional transfer, not a replacement

---

## Phase 2 Success Criteria: Realistic Dynamics

> **Design principle:** We don't constrain what happens. We constrain *how* it happens. Every criterion below tests whether the causal chain is plausible, not whether the outcome is desirable.

### Hard Constraints (Phase 1 criteria still apply through step 480)

All Phase 1 success criteria from `success-criteria-real-economy.md` apply to steps 1-480 exactly as written. Nothing changes about Phase 1 validation.

**Starting at step 481, Phase 1 hard constraints are SUSPENDED.** The following dynamic criteria replace them.

### Criterion 1: Keynesian Multiplier — Layoffs Cause Further Layoffs

**What it tests:** When AI displaces 25% of professional workers, demand should fall, causing layoffs in *other* sectors (retail, services, construction, etc.) that depend on that spending.

**Failure mode it catches:** Professionals are laid off but employment in other sectors is unaffected, as if the laid-off workers' spending didn't matter.

**Test:**
- After AI layoffs begin, track employment in non-AI-exposed sectors (construction, personal services, retail/sales)
- Within 12 months of significant professional layoffs (>5% of workforce displaced), non-AI-exposed sector employment should decline by at least 2% from its pre-disruption level
- The decline should be proportional to the demand shock: if displaced workers represented X% of total consumer spending, non-exposed sectors should eventually lose at least 0.3X% of employment (a conservative multiplier of 0.3)

### Criterion 2: Consumption-Employment Feedback Loop

**What it tests:** Laid-off workers reduce consumption → firms see lower revenue → firms reduce hiring/investment → more workers are laid off or not hired.

**Failure mode it catches:** Workers are laid off but aggregate consumption doesn't decline proportionally, or firms don't adjust hiring in response to falling demand.

**Test:**
- Track total household consumption monthly
- When the unemployment rate rises by N percentage points, total real consumption should decline by at least 0.5 * N percentage points within 6 months (allowing for UI and savings buffers)
- Firm hiring rates (new hires / month) should decline when firm revenue has been falling for 3+ consecutive months
- Firms should NOT be expanding headcount while their revenue is declining (unless they're in a sector experiencing increased demand)

### Criterion 3: Skill Mismatch and Search Friction

**What it tests:** Displaced professionals can't instantly find equivalent jobs. There should be extended unemployment reflecting job search, geographic mismatch, and possible need for retraining.

**Failure mode it catches:** 25% of professionals are laid off, but unemployment quickly returns to pre-shock levels because they all found new jobs immediately.

**Test:**
- After a mass layoff event (>3% of workforce displaced in a 12-month period), the unemployment rate should remain elevated above its pre-shock level for at least 18 months
- The average duration of unemployment for AI-displaced workers should be at least 6 months (reflecting the `professional_pride_months` parameter and genuine search friction)
- The unemployment recovery trajectory should be gradual (no more than 1 percentage point decline per quarter from peak), not a sudden snap-back

### Criterion 4: Downward Wage Stickiness

**What it tests:** When there's a large labor surplus (many unemployed competing for few jobs), wages should NOT drop instantly to a new market-clearing level. Nominal wages are sticky downward.

**Failure mode it catches:** Wages crash 30% overnight when unemployment spikes, instantly restoring labor market equilibrium through price adjustment.

**Test:**
- Average nominal wages should never decline more than 2% in any single month, even during severe unemployment
- Over a 12-month period, nominal wage decline should not exceed 8% (real wages can fall more through inflation)
- Wage adjustment to a labor surplus should take at least 12-24 months to play out, not happen in a single step

### Criterion 5: Hysteresis and Scarring Effects

**What it tests:** Extended unemployment makes workers less employable (skills atrophy, employer stigma). A deep recession shouldn't be followed by an instant V-shaped recovery.

**Failure mode it catches:** Unemployment hits 20%, then snaps back to 5% within a year, as if extended joblessness had no lasting effects.

**Test:**
- If the unemployment rate exceeds 15% for more than 12 consecutive months, labor force participation should decline (some workers give up)
- Recovery from peak unemployment should take at least as long as the downturn: if it took 24 months to go from 5% to 20%, it should take at least 24 months to go from 20% back to 10%
- Workers who have been unemployed for 12+ months should have a lower re-employment probability than recently displaced workers

### Criterion 6: Bankruptcy Cascades

**What it tests:** Firms that lose customers should eventually fail, and those failures should eliminate jobs and reduce demand further, threatening more firms.

**Failure mode it catches:** Demand drops 30% but no firms go bankrupt — they all just operate at a loss indefinitely.

**Test:**
- When aggregate demand (total consumption) falls by more than 10% from peak, firm insolvency rates should rise above their Phase 1 baseline within 12 months
- Firm failures should peak with a lag (6-18 months after the demand trough), not instantly
- Each wave of firm failures should produce a measurable secondary decline in employment and consumption (the cascade effect)
- Firms should not operate at negative profit margins for more than 6 consecutive months without either failing or receiving external support (bailout, credit line)

### Criterion 7: Inventory Adjustment Lags

**What it tests:** Firms don't instantly match production to demand. They should build up excess inventory first, then cut production and lay off workers.

**Failure mode it catches:** Production instantly tracks demand, with no inventory buildup or adjustment period.

**Test:**
- After a negative demand shock, inventory-to-sales ratios should spike before employment falls
- The sequence should be: demand falls → inventories rise → firms cut production → firms lay off workers
- There should be a lag of at least 2-4 months between demand decline and employment decline (the inventory buffer period)

### Criterion 8: Credit Contraction Feedback

**What it tests:** Rising unemployment and firm failures cause banks to tighten lending, which makes it harder for surviving firms to invest and consumers to borrow, amplifying the downturn.

**Failure mode it catches:** Banks keep lending freely during a deep recession as if nothing is happening, or credit conditions are completely disconnected from the real economy.

**Test:**
- When firm insolvency rates rise above 2x their Phase 1 average, the banking `credit_multiplier` should decline below 1.0 within 6 months
- Bank lending standards (max LTV, debt-to-revenue limits) should tighten during recessions
- Investment spending should decline during credit crunches, even for firms that are profitable and want to expand
- Credit tightening should amplify the downturn (not be offset by other factors)

### Criterion 9: Asset Price and Balance Sheet Effects

**What it tests:** Mass unemployment should produce mortgage defaults, housing price declines, and household wealth destruction, which feeds back into consumption.

**Failure mode it catches:** Unemployment hits 25% but housing prices are stable and nobody defaults on their mortgage.

**Test:**
- When unemployment exceeds 12% for 6+ months, foreclosure rates should rise above their Phase 1 average
- Sustained high unemployment (>15% for 12+ months) should produce measurable declines in the home price index
- Household net worth should decline when both stock and housing markets decline
- The wealth effect should operate: declining household wealth should reduce consumption beyond the income loss from unemployment

### Criterion 10: Government Revenue Feedback

**What it tests:** Mass unemployment means lower tax revenue. The government should face a real budget constraint.

**Failure mode it catches:** Government revenue stays constant even though GDP has collapsed and millions are unemployed.

**Test:**
- Government revenue should decline roughly proportionally with GDP declines (elasticity of 0.8-1.2)
- When GDP falls 10%, government revenue should fall at least 8% within 12 months
- The government deficit should widen during recessions (automatic stabilizers + falling revenue)
- If the government is running large deficits AND paying UBI, the debt-to-GDP ratio should reflect this realistically (not be hidden or absorbed)

### Criterion 11: Debt Sustainability Dynamics

**What it tests:** If government debt reaches extreme levels, the consequences should materialize — rising interest costs, potential inflation from monetization, crowding out.

**Failure mode it catches:** Debt-to-GDP reaches 500% but nothing happens — no rising interest burden, no inflation, no fiscal stress.

**Test:**
- Government interest payments should grow proportionally with debt
- When debt-to-GDP exceeds 200%, interest costs should become a visible share of government spending (>10%)
- If the central bank monetizes the debt (buys government bonds), this should produce inflationary pressure
- Extreme debt levels (>300% GDP) should produce at least ONE of: rising inflation, rising interest rates, forced austerity, or currency effects
- It's fine for debt to be extreme — but the economy must *react* to it

### Criterion 12: Precautionary Saving Spike (Paradox of Thrift)

**What it tests:** When uncertainty rises (mass layoffs, recession), households that still have jobs should increase their saving rate, which amplifies the demand shortfall.

**Failure mode it catches:** Employed workers maintain exactly the same consumption patterns during a deep recession as during a boom.

**Test:**
- The aggregate household saving rate should rise by at least 2 percentage points within 12 months of unemployment exceeding 10%
- Employed households in sectors adjacent to AI-disrupted sectors should save more than those in unaffected sectors
- The saving rate spike should precede or coincide with the consumption decline, not lag it
- This precautionary saving should measurably amplify the demand shortfall beyond the direct income loss from unemployment

### Criterion 13: Investment Collapse Under Uncertainty

**What it tests:** Firms facing uncertain demand should defer or cancel investment, even if they have the cash. Investment should be more volatile than GDP.

**Failure mode it catches:** Firms keep investing at normal rates during a deep recession, or investment tracks GDP 1:1 instead of amplifying the cycle.

**Test:**
- When GDP declines by X%, total firm investment should decline by at least 1.5X% (investment is more volatile than output)
- Firms should reduce investment when `business_sentiment` is below 0.7, even if they have available cash and credit
- Investment should recover with a lag behind GDP (firms wait for confirmed recovery before committing capital)
- The investment decline should precede the trough in employment (firms cut capex before cutting headcount)

---

## UBI-Specific Dynamic Criteria

These criteria test whether the UBI mechanism itself behaves realistically:

### Criterion U1: UBI Supports Consumption Floor

**What it tests:** UBI payments should prevent consumption from falling below a certain floor, but should NOT fully replace lost wage income.

**Test:**
- After UBI activation, no household should have zero consumption (UBI provides a floor)
- Aggregate consumption should be measurably higher with UBI than it would be without (compare to a counterfactual)
- However, consumption should still be below pre-disruption levels if many workers are unemployed (UBI at 80% of lowest wage doesn't fully replace professional salaries)

### Criterion U2: UBI Fiscal Impact Is Realistic

**What it tests:** UBI payments should show up clearly in government finances — increased spending, increased debt, growing interest burden.

**Test:**
- Government spending-to-GDP should increase by a visible amount when UBI activates (reflecting payments to all citizens)
- The annual UBI cost should be calculable: n_households × monthly_ubi_amount × 12
- Government debt should grow faster with UBI than without (all else equal)
- If UBI cost exceeds government revenue, the deficit should reflect this

### Criterion U3: UBI Does Not Eliminate Labor Supply

**What it tests:** At 80% of the lowest working-class wage, UBI alone is not enough to live comfortably. Most people who CAN work should still seek employment (though some may choose not to).

**Test:**
- Labor force participation should decline modestly (5-15% reduction) after UBI activation, not collapse entirely
- Workers whose wages significantly exceed UBI should continue working
- Workers whose potential wages are close to UBI may choose not to work — this is acceptable and realistic
- The labor supply response should vary by income level: high earners barely affected, low earners more affected

### Criterion U4: UBI Inflation Pass-Through

**What it tests:** If UBI increases the money supply without a corresponding increase in production, prices should rise. The inflation response depends on the state of the economy.

**Test:**
- If UBI is activated during a period of high unemployment and idle capacity, inflation should be modest (demand is filling slack)
- If UBI is activated during a period of low unemployment and full capacity, inflation should be higher (demand exceeds supply)
- Over 15 years, the nominal UBI amount should need periodic recalculation to maintain purchasing power
- Prices for necessities (housing/rent) may rise more than the general price level if UBI disproportionately increases demand for housing

---

## What We're Watching For (Not Criteria, But Key Dynamics)

These aren't pass/fail criteria — they're the interesting dynamics we want to observe and analyze across runs:

1. **Does UBI prevent the Keynesian death spiral?** Or does it just slow it down?
2. **What happens to inequality?** Does UBI reduce it, or does inflation erode UBI's purchasing power while asset holders benefit?
3. **What's the equilibrium unemployment rate?** Does the economy find a new stable point, or does it keep deteriorating?
4. **Does debt become self-reinforcing?** Rising debt → rising interest → more borrowing → more debt?
5. **Do firms invest in AI faster or slower with UBI?** Does consumer spending stability encourage or discourage automation?
6. **What happens to different household quintiles?** Do they diverge or converge?
7. **Is there a wage-price spiral?** UBI → spending → inflation → UBI recalculated higher → more spending → more inflation?
8. **What's the fiscal crossover point?** When (if ever) does UBI cost exceed the economy's ability to sustain it?

---

## Running the Scenario

### Default Configuration

```yaml
scenario:
  name: "ai_disruption_ubi"
  description: "AI displaces 25% of workers; UBI response after 5 years"
  
  # Phase 1: Normal economy (40 years warm-up)
  phase1:
    duration_years: 40
    success_criteria: "success-criteria-real-economy.md"  # All Phase 1 criteria
    
  # Phase 2: AI disruption + policy response (20 years)
  phase2:
    duration_years: 20
    
    # Period A: Normal government response (years 41-45)
    period_a:
      duration_years: 5
      ai_disruption:
        enabled: true
        start_step: 481  # Year 41, month 1
        layoff_rate: 0.25
        layoff_ramp_years: 5
        # All other AIDisruptionParams at defaults
      policy: "phase1_normal"  # Same bailout/stimulus/Fed response as Phase 1
      
    # Period B: UBI activated (years 46-60)
    period_b:
      duration_years: 15
      ai_disruption:
        enabled: true  # AI disruption continues
      ubi:
        enabled: true
        start_step: 541  # Year 46, month 1
        pct_of_lowest_wage: 0.80
        recalculation_interval_months: 12
        funding: "deficit"
      policy: "phase1_normal + ubi"  # All normal responses continue, plus UBI
      
  success_criteria: "phase2-ubi-scenario.md"  # This document
  
  total_duration_years: 60
  total_steps: 720
```

### Sensitivity Parameters to Vary

| Parameter | Default | Range to Test | Why |
|-----------|---------|---------------|-----|
| `ubi_pct_of_lowest_wage` | 0.80 | 0.50 - 1.50 | How generous is UBI? |
| `ubi_start_step` | 541 | 493 - 601 | Earlier or later UBI activation |
| `layoff_rate` | 0.25 | 0.10 - 0.50 | How severe is AI displacement? |
| `layoff_ramp_years` | 5 | 2 - 10 | How fast do layoffs happen? |
| `ubi_funding` | "deficit" | "deficit", "corporate_tax", "wealth_tax" | How is UBI paid for? |

---

---

## Fiscal Mechanics: What We Have and What We Need to Build

### Current Tax System (What We Have)

Our tax model is straightforward:

| Tax | Rate | Applied To | Mechanism |
|-----|------|-----------|-----------|
| Income tax | 22% flat | Employed household wages | `h.wage * govt.income_tax_rate` — deducted from wealth and income |
| Corporate tax | 12-15% | Firm profits (when positive) | `f.profit * govt.corporate_tax_rate` — deducted from firm cash |
| Investment tax | 10% | Dividends and capital gains | Applied in Phase 16d after dividend distribution |
| Payroll tax (UI) | 0.6% | Wages (FUTA-style) | Funds unemployment insurance pool |

**What works correctly for Phase 2:**
- ✅ When workers are laid off, they stop paying income tax (less wage income → less tax revenue). This is automatic because `income_tax = total_wages_paid * rate`.
- ✅ Corporate tax tracks profits, so if profits fall, tax revenue falls.
- ✅ Government deficit = spending - revenue, and debt accumulates deficits.

**What's missing or broken for Phase 2:**

### GAP 1: No Government Debt Interest Payments ⚠️ CRITICAL

**The biggest gap.** The government accumulates debt but **never pays interest on it**. Debt is tracked as a number but has zero cost. This means:
- There's no debt service burden eating into the budget
- There's no interest-rate/debt spiral feedback loop
- High debt has no fiscal consequence except austerity triggers at threshold ratios

**What we need:**
```
monthly_interest = govt.debt * govt_borrowing_rate / 12
govt.spending += monthly_interest  # Interest is mandatory spending
```

Where `govt_borrowing_rate` is a function of:
- The Fed funds rate (base)
- A risk premium that increases with debt-to-GDP ratio
- Market confidence (which can collapse suddenly — the "bond vigilante" dynamic)

**Research-backed dynamics:**
- At low debt/GDP (<60%): borrowing rate ≈ Fed rate + 0.5-1%
- At moderate debt/GDP (60-100%): borrowing rate ≈ Fed rate + 1-2%
- At high debt/GDP (100-150%): borrowing rate ≈ Fed rate + 2-5% (risk premium rises nonlinearly)
- At crisis debt/GDP (>150%): borrowing rate can spike 5-15% above Fed rate (sovereign debt crisis, like Greece 2010-12 where 10yr yields hit 30%+)
- The transition from "manageable" to "crisis" can happen suddenly (confidence collapse)

### GAP 2: No Money Printing / Monetization Channel ⚠️ CRITICAL

When the government can't borrow (rates too high, no buyers), it has three options:
1. **Print money** (central bank buys government bonds) → inflation
2. **Raise taxes** → contractionary
3. **Cut spending** (including UBI) → contractionary

Currently the model has a hard debt cap at 300% GDP that triggers "restructuring" (a silent writedown). This is unrealistic — in reality the path TO 300% would cause massive inflation/crisis well before getting there.

**What we need: Three UBI funding modes** (configurable per scenario)

#### Mode 1: Deficit / Borrowing (Default)
- UBI paid from government borrowing
- Borrowing costs rise with debt ratio
- If borrowing costs spiral, government faces a real constraint
- At some point, bond markets may demand unsustainable rates → triggers Mode 3

#### Mode 2: Money Printing (Monetization)
- Central bank directly finances UBI by creating money
- Each dollar of monetization adds to the money supply
- **Inflation mechanism:** `inflation_pressure += (monetized_amount / nominal_GDP) * monetization_inflation_factor`
- Where `monetization_inflation_factor` ≈ 0.5-1.0 (not instant 1:1, but significant)
- Historical precedent: Weimar Germany (1921-23), Zimbabwe (2000s), Venezuela (2010s) all show this dynamic
- Money printing → currency devaluation → import prices rise → domestic prices rise → need more money → spiral

#### Mode 3: Tax Increases
- Government raises income tax and/or corporate tax to fund UBI
- **Key constraint:** Can't collect taxes from people who don't have money
- If employment is low and firm profits are compressed (from AI price competition), the tax base shrinks
- Raising rates on a shrinking base has diminishing returns and accelerating economic damage
- Laffer curve dynamics: at some tax rate, further increases reduce revenue

### GAP 3: No Currency / Exchange Rate Model ⚠️ MODERATE

Currently the model is a closed economy — no imports, exports, or exchange rate. For Phase 2 this matters because:

**Currency devaluation from money printing:**
- If the government monetizes debt, the dollar should lose value
- A weaker dollar makes imports more expensive → inflation (imported inflation)
- A weaker dollar makes exports cheaper → export demand rises → export income

**Export dynamics in an AI world:**
- Devalued currency → more competitive exports → this provides a FLOOR to how far the currency can fall (because at some exchange rate, your goods become irresistibly cheap for foreigners)
- BUT: if all countries are automating simultaneously, the export boost is muted (everyone can produce cheaply)
- This should be a configurable parameter: `global_automation_level` (0.0 = only us automating, very competitive; 1.0 = everyone automating, no competitive advantage from cheap currency)

**What we need (simplified model):**

| Parameter | Default | Description |
|-----------|---------|-------------|
| `exchange_rate_index` | 1.0 | Dollar value relative to baseline (1.0 = no change) |
| `export_demand_base` | Configurable | Base demand for exports as % of GDP |
| `export_price_elasticity` | 1.2 | How much exports respond to exchange rate changes (J-curve) |
| `import_share_of_consumption` | 0.15 | ~15% of US consumption is imports |
| `global_automation_level` | 0.3 | How much other countries have automated (reduces export advantage) |
| `exchange_rate_debt_sensitivity` | 0.1 | How much debt/GDP ratio affects exchange rate |
| `exchange_rate_monetization_sensitivity` | 0.5 | How much money printing affects exchange rate |

**Simplified exchange rate dynamics:**
```
# Exchange rate weakens with debt and monetization
depreciation_pressure = (debt_ratio - 1.0) * debt_sensitivity 
                      + (monthly_monetization / gdp) * monetization_sensitivity
exchange_rate *= (1 - depreciation_pressure)

# Export boost from weak currency (J-curve: takes 6-12 months)
export_competitiveness = (1.0 / exchange_rate) * (1.0 - global_automation_level)
export_revenue = export_demand_base * export_competitiveness * gdp  # lagged 6-12 months

# Import cost increase from weak currency
import_cost_multiplier = 1.0 / exchange_rate
imported_inflation = import_share * (import_cost_multiplier - 1.0)
```

### GAP 4: AI Price Competition → Tax Base Erosion ⚠️ MODERATE

Zack raises a key insight: when firms have no labor costs (fully AI-automated), they can compete aggressively on price. This affects the tax base:

1. **Prices fall** → revenues fall → profits can get compressed even though productivity is sky-high
2. **Lower profits** → lower corporate tax revenue
3. **No employees** → zero income tax from that firm's operations
4. **Net effect:** Government loses both income AND corporate tax revenue simultaneously

Our existing model does handle some of this (firms adjust prices, firms with fewer employees generate less income tax), but we should verify:
- [ ] When firms adopt AI and shed workers, does price competition intensify sufficiently?
- [ ] Does the model allow near-zero prices when labor costs approach zero?
- [ ] Is corporate profit defined correctly when capital/AI costs replace labor costs?
- [ ] What happens to corporate tax when profits are high (low cost) vs. when prices crash (from competition)?

### GAP 5: Borrowing Cost Spiral Dynamics ⚠️ CRITICAL

What the research shows happens when government debt spirals:

1. **Debt-to-GDP rises above ~100%**: Bond markets start demanding higher yields (risk premium)
2. **Higher interest costs**: Each 1% increase in borrowing rate on $30T debt = $300B/year more in interest
3. **Crowding out**: Government borrowing at high rates makes private borrowing more expensive → investment falls
4. **Self-reinforcing spiral**: Higher rates → higher deficit → more borrowing → higher rates
5. **Tipping point**: When interest rate on debt > nominal GDP growth, debt ratio accelerates mathematically (the "r > g" problem)
6. **Loss of market access**: At some point, investors refuse to lend at any reasonable rate → government can only monetize or default
7. **If monetization**: Inflation → currency devaluation → imported inflation → more inflation (Weimar/Zimbabwe/Venezuela path)
8. **If default**: Sovereign debt crisis → banking crisis → deep recession (Greece path)

**Key parameter:** The tipping point where `bond_yield > nominal_GDP_growth` is where debt dynamics become unstable. For the US currently (2026): yields ~4%, nominal GDP growth ~4%. We're right at the edge.

---

## Implementation Priority for Today

To get the UBI scenario running well today, here's what we need in priority order:

### Must Have (Today)
1. **Government debt interest payments** — add `govt_borrowing_rate` and monthly interest as mandatory spending
2. **Borrowing cost that rises with debt/GDP** — nonlinear risk premium
3. **UBI payment mechanism** — monthly payment to all households, calculated as 80% of lowest working-class wage
4. **UBI funding mode selector** — at minimum: deficit-funded (default) and monetization

### Should Have (Tomorrow)
5. **Money printing → inflation channel** — monetization increases inflation pressure
6. **Three funding modes fully working** — deficit, monetization, tax increase
7. **Debt spiral dynamics** — interest rate > GDP growth triggers instability

### Nice to Have (Later)
8. **Simplified exchange rate / trade model** — currency devaluation, exports, imports
9. **AI price competition verification** — ensure firms compete on price when labor costs drop
10. **Global automation parameter** — affects export competitiveness

---

## Comparison Scenarios (Next Steps)

This UBI scenario is one of three Phase 2 scenarios:

1. **UBI Response** ← this document
2. **Public Ownership Response** — AI profits nationalized and distributed as citizen dividends (next)
3. **No Policy Response (No UBI)** — AI disruption with only Phase 1 normal government responses, no new programs (next)

Comparing these three scenarios side-by-side is the core deliverable.
