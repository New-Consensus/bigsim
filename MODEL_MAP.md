# AI Economic Transition — Model Map

## Entity-Relationship Diagram (Text)

```
┌─────────────────────────────────────────────────────────────────────────────┐
│                              ECONOMY                                         │
└─────────────────────────────────────────────────────────────────────────────┘

    ┌──────────────┐         wages          ┌──────────────────┐
    │  HOUSEHOLDS  │◄────────────────────────│      FIRMS       │
    │              │                         │                  │
    │ • income     │    consumption          │ • sector         │
    │ • wealth     │────────────────────────►│ • has_ai         │
    │ • employed   │                         │ • marginal_cost  │
    │ • sector     │    labor supply         │ • price          │
    │ • expects    │────────────────────────►│ • markup         │
    └──────┬───────┘                         │ • profit         │
           │                                 │ • employees      │
           │ taxes                           └────────┬─────────┘
           │                                          │
           ▼                                          │ taxes
    ┌──────────────┐                                  │
    │  GOVERNMENT  │◄─────────────────────────────────┘
    │              │
    │ • tax_rev    │         UBI transfers
    │ • spending   │────────────────────────► (back to Households)
    │ • deficit    │
    └──────────────┘

    ┌──────────────┐         price competition
    │     BANK     │◄────────────────────────► (Firms compete, margins → 0)
    │              │
    │ • loans      │
    │ • deposits   │
    └──────────────┘

    ┌──────────────┐         arbitrage leak
    │ REST OF WORLD│◄────────────────────────► (if domestic price > foreign)
    │              │
    │ • foreign_p  │
    └──────────────┘
```

---

## Sectors & AI Impact

```
┌─────────────────────────────────────────────────────────────────────────────┐
│                            SECTOR BREAKDOWN                                  │
└─────────────────────────────────────────────────────────────────────────────┘

┌─────────────────┐  ┌─────────────────┐  ┌─────────────────┐  ┌─────────────────┐
│   KNOWLEDGE     │  │    PHYSICAL     │  │     HYBRID      │  │   AI-NATIVE     │
│                 │  │    SERVICES     │  │                 │  │   (new firms)   │
│ ai_replace: 1.0 │  │ ai_replace: 0.2 │  │ ai_replace: 0.6 │  │ ai_replace: 1.0 │
│                 │  │                 │  │                 │  │                 │
│ Examples:       │  │ Examples:       │  │ Examples:       │  │ Examples:       │
│ • Law           │  │ • Massage       │  │ • Warehouse     │  │ • AI startups   │
│ • Accounting    │  │ • Nursing       │  │ • Retail        │  │ • SaaS (new)    │
│ • Coding        │  │ • Construction  │  │ • Call centers  │  │ • Services      │
│ • Analysis      │  │ • Restaurants   │  │ • Transport     │  │                 │
│ • Management    │  │ • Healthcare    │  │                 │  │                 │
│                 │  │                 │  │                 │  │                 │
│ Post-AI labor:  │  │ Post-AI labor:  │  │ Post-AI labor:  │  │ Post-AI labor:  │
│     ~0%         │  │    80-100%      │  │    20-50%       │  │     0-5%        │
└─────────────────┘  └─────────────────┘  └─────────────────┘  └─────────────────┘
```

---

## Flow of Money (Circular Flow with AI Disruption)

```
                           BEFORE AI
                           ─────────
                              
     ┌──────────┐    wages    ┌──────────┐
     │Households│◄────────────│  Firms   │
     │          │             │          │
     │  Income  │ consumption │ Revenue  │
     │    ↓     │────────────►│    ↓     │
     │  Spend   │             │  Wages   │
     └──────────┘             └──────────┘
           │                       │
           │        taxes          │
           └───────────┬───────────┘
                       ▼
                 ┌──────────┐
                 │   Govt   │
                 │          │
                 │ Services │
                 └──────────┘


                           AFTER AI
                           ────────
                              
     ┌──────────┐  wages ↓↓↓  ┌──────────┐
     │Households│◄────────────│  Firms   │
     │          │             │          │
     │ Income ↓ │consumption↓ │Revenue ↓ │──► AI does work
     │    ↓     │────────────►│    ↓     │    (no wages)
     │ Spend ↓  │             │Wages → 0 │
     └──────────┘             │Profit → 0│ (competition)
           │                  └──────────┘
           │      taxes ↓↓↓        │
           └───────────┬───────────┘
                       ▼
                 ┌──────────┐
                 │   Govt   │
                 │          │
                 │Revenue ↓↓│──► Can't fund UBI!
                 └──────────┘
```

---

## Feedback Loops (Validated)

### LOOP 1: Demand Spiral ⚠️ CRITICAL
```
┌─────────────────────────────────────────────────────────────────┐
│                                                                 │
│    ┌──────────┐      ┌──────────┐      ┌──────────┐            │
│    │AI Layoffs│─────►│Unemploy ↑│─────►│ Income ↓ │            │
│    └──────────┘      └──────────┘      └──────────┘            │
│                                              │                  │
│                                              ▼                  │
│    ┌──────────┐      ┌──────────┐      ┌──────────┐            │
│    │More      │◄─────│Revenue ↓ │◄─────│Consumpt ↓│            │
│    │Layoffs   │      │          │      │          │            │
│    └──────────┘      └──────────┘      └──────────┘            │
│         │                                                       │
│         └───────────────────► (cycle continues)                │
│                                                                 │
│  STABILIZERS: UBI, savings buffer, unemployment benefits        │
│  ACCELERATORS: Precautionary savings, deflation expectations   │
└─────────────────────────────────────────────────────────────────┘
```

### LOOP 2: Profit Squeeze ⚠️ CRITICAL  
```
┌─────────────────────────────────────────────────────────────────┐
│                                                                 │
│    ┌──────────┐      ┌──────────┐      ┌──────────┐            │
│    │AI Adopt ↑│─────►│  MC ↓    │─────►│ Price ↓  │            │
│    └──────────┘      └──────────┘      └──────────┘            │
│                                              │                  │
│                           (competitors       │                  │
│                            must match)       ▼                  │
│    ┌──────────┐      ┌──────────┐      ┌──────────┐            │
│    │Tax Rev ↓ │◄─────│Profit ↓  │◄─────│Markup ↓  │            │
│    └──────────┘      └──────────┘      └──────────┘            │
│         │                                                       │
│         └───────────────────► Can't fund UBI from profits!     │
│                                                                 │
│  END STATE: P → MC → ~0, Profit → 0, Tax base → 0              │
└─────────────────────────────────────────────────────────────────┘
```

### LOOP 3: Sectoral Wage Pressure
```
┌─────────────────────────────────────────────────────────────────┐
│                                                                 │
│    ┌──────────┐      ┌──────────┐      ┌──────────┐            │
│    │Knowledge │─────►│Workers   │─────►│Physical  │            │
│    │Layoffs   │      │Seek Jobs │      │Labor ↑↑  │            │
│    └──────────┘      └──────────┘      └──────────┘            │
│                                              │                  │
│                        (excess supply)       ▼                  │
│                                         ┌──────────┐            │
│                                         │ Wages ↓  │            │
│                                         │(physical)│            │
│                                         └──────────┘            │
│                                              │                  │
│                                              ▼                  │
│                                         ┌──────────┐            │
│                                         │ Income ↓ │            │
│                                         │ (even    │            │
│                                         │employed) │            │
│                                         └──────────┘            │
│                                                                 │
│  INSIGHT: Even "safe" jobs see wage pressure from displaced    │
└─────────────────────────────────────────────────────────────────┘
```

### LOOP 4: Deflation Trap (from Gemini)
```
┌─────────────────────────────────────────────────────────────────┐
│                                                                 │
│    ┌──────────┐      ┌──────────┐      ┌──────────┐            │
│    │AI Prod ↑ │─────►│ Prices ↓ │─────►│"Wait for │            │
│    └──────────┘      └──────────┘      │ cheaper" │            │
│                                        └──────────┘            │
│                                              │                  │
│                     (delay purchases)        ▼                  │
│    ┌──────────┐                        ┌──────────┐            │
│    │Prices ↓  │◄───────────────────────│Demand ↓  │            │
│    │(more)    │                        │          │            │
│    └──────────┘                        └──────────┘            │
│         │                                                       │
│         └───────────────────► (deflationary spiral)            │
│                                                                 │
│  "Good" deflation becomes bad when it suppresses demand        │
└─────────────────────────────────────────────────────────────────┘
```

### LOOP 5: UBI Stabilizer (Policy Intervention)
```
┌─────────────────────────────────────────────────────────────────┐
│                                                                 │
│    ┌──────────┐      ┌──────────┐      ┌──────────┐            │
│    │Unemploy ↑│─────►│UBI Kicks │─────►│Income    │            │
│    │          │      │In        │      │Floor     │            │
│    └──────────┘      └──────────┘      └──────────┘            │
│                                              │                  │
│                                              ▼                  │
│    ┌──────────┐      ┌──────────┐      ┌──────────┐            │
│    │Layoffs   │◄─────│Demand    │◄─────│Consumpt  │            │
│    │Slow      │      │Stabilizes│      │Continues │            │
│    └──────────┘      └──────────┘      └──────────┘            │
│                                                                 │
│  QUESTION: Where does UBI funding come from?                   │
│  IF tax-funded AND tax base eroding → Loop breaks!             │
└─────────────────────────────────────────────────────────────────┘
```

### LOOP 6: Tax-UBI Doom Loop (The Core Argument)
```
┌─────────────────────────────────────────────────────────────────┐
│                                                                 │
│    ┌──────────┐      ┌──────────┐      ┌──────────┐            │
│    │AI Adopt ↑│─────►│Wages ↓   │─────►│Payroll   │            │
│    │          │      │Profits ↓ │      │Tax ↓     │            │
│    └──────────┘      └──────────┘      │Corp Tax ↓│            │
│                                        └──────────┘            │
│                                              │                  │
│                                              ▼                  │
│                      ┌─────────────────────────────┐            │
│                      │     FUNDING GAP GROWS       │            │
│                      │                             │            │
│                      │  Tax Revenue < UBI Cost     │            │
│                      │                             │            │
│                      └─────────────────────────────┘            │
│                                              │                  │
│  OPTIONS:                                    │                  │
│  1. Print money → Inflation                  │                  │
│  2. Raise tax rates → Accelerates Loop 2     │                  │
│  3. Cut UBI → Demand collapses (Loop 1)      │                  │
│  4. Nationalize AI → Remove profit motive    │ ◄─ THE ANSWER?  │
│                                                                 │
└─────────────────────────────────────────────────────────────────┘
```

---

## Key Metrics to Track

| Metric | Why It Matters |
|--------|----------------|
| Unemployment Rate | Primary outcome variable |
| Aggregate Consumption | Demand-side health |
| Average Profit Margin | Shows competition squeeze |
| Tax Revenue | Shows fiscal sustainability |
| UBI Funding Gap | Tax Rev - UBI Cost |
| Wage Share of GDP | Labor vs capital distribution |
| Gini Coefficient | Inequality |
| AI Adoption % | Progress of transition |
| Firm Births/Deaths | Economic dynamism |
| Household Savings Rate | Precautionary behavior |

---

## Next: Implementation Plan

Based on this map, we need to decide:

1. **Build on BeforeIT or start fresh?**
   - BeforeIT has good macro foundations
   - But adding sectors, taxes, UBI might require significant changes
   - Alternative: Agents.jl from scratch with cleaner architecture

2. **What's the MVP?**
   - Minimum: Demand spiral + profit squeeze + basic viz
   - Could skip: International arbitrage, deflation expectations
   
3. **Phased approach?**
   - Phase 6a: Add sectors to existing model
   - Phase 6b: Add tax system
   - Phase 6c: Add UBI mechanism
   - Phase 6d: Add competition/pricing dynamics
   - Phase 7: Killer visualizations

---

*Ready for Step 7: Build the implementation plan*
