# EconSim

Agent-based macroeconomic simulation for modeling AI-driven economic transitions.

## Goal

Simulate what happens when AI causes mass layoffs:
1. The demand spiral when workers lose income
2. Why "tax workerless companies for UBI" may not work mathematically  
3. Policy interventions (UBI, job guarantee, public AI services)
4. Path to a post-scarcity economy

## Architecture

```
┌─────────────────────────────────────────────────────────────────┐
│                        EconSim Core                             │
├─────────────────────────────────────────────────────────────────┤
│  AGENTS                                                         │
│  • Households (1000) — workers, consumers, landlords            │
│  • Firms (100) — producers, employers                           │
│  • Government — taxes, spending, debt, employment               │
│  • Central Bank — working capital loans                         │
│  • Commercial Bank — investment loans, deposits                 │
│  • Housing Sector — rent, construction, landlord profits        │
├─────────────────────────────────────────────────────────────────┤
│  MARKETS                                                        │
│  • Labor — hiring, firing, job search, wage dynamics            │
│  • Goods — consumption, government purchases, investment        │
│  • Credit — working capital, investment loans, bad debt         │
├─────────────────────────────────────────────────────────────────┤
│  STABILIZERS                                                    │
│  • Unemployment Fund — contributions from payroll, benefits     │
│  • Counter-cyclical Spending — rises when GDP falls             │
│  • Bank Recapitalization — govt backstop prevents credit crunch │
│  • Debt Ceiling — tiered brake (80-200%), hard cap @ 300%       │
│  • Government Employment — up to 30% workforce cap              │
└─────────────────────────────────────────────────────────────────┘
                              │
                    Monthly Step Function
                       (18 phases)
                              │
┌─────────────────────────────────────────────────────────────────┐
│                      Dashboard + API                            │
│              localhost:3434 (dashboard) / :8181 (api)           │
└─────────────────────────────────────────────────────────────────┘
```

## Current Status

**Phase 2 Complete:**
- ✅ Multi-agent simulation (households, firms, government, banks)
- ✅ Labor market with wage dynamics and smoothing
- ✅ Investment system with capacity triggers
- ✅ Commercial bank lending
- ✅ 50+ year stable simulations
- ✅ Live dashboard with policy controls

**Metrics (typical run):**
- Unemployment: 2-6%
- GDP growth: 1-3% annual
- Stable price levels

## Quick Start

```bash
# Run simulation
julia --project=. -e 'include("test_stability.jl")'

# Start API server (port 8181)
julia --project=. src/econsim_server.jl

# Start dashboard
cd dashboard && npm run dev
```

## Project Structure

```
src/
  econsim/
    EconSim.jl          # Main module
    types/              # Agent definitions
    dynamics/           # Wage, inventory, investment
    markets/            # Labor, goods, credit
    step.jl             # Monthly simulation step
    initialize.jl       # Economy initialization
  econsim_server.jl     # HTTP API server

dashboard/              # Next.js visualization
test/                   # Unit + validation tests
docs/                   # Diagrams and analysis

.archive/               # Old BeforeIT-based experiments
```

## Next Steps

- [ ] Phase 3: AI shocks (productivity jumps, mass layoffs)
- [ ] Phase 4: Policy interventions (UBI, job guarantee)
- [ ] LLM policy agents for autonomous stabilization

## See Also

- [SIMULATION_SPEC.md](SIMULATION_SPEC.md) — Full design specification
- [STABILIZATION_PLAN.md](STABILIZATION_PLAN.md) — Current tuning work
- [docs/](docs/) — Flow diagrams and analysis
