# EconSim

Agent-based macroeconomic simulation for modeling economic transitions, policy interventions, and systemic shocks.

## What This Is

EconSim is a Julia-based agent-based model (ABM) that simulates a complete macroeconomy:

- **1,000 households** that work, consume, save, and adapt to changing conditions
- **100 firms** that hire, produce, price, invest, and occasionally fail
- **Government** with realistic taxation, spending, and debt dynamics
- **Central bank** providing working capital loans
- **Commercial bank** handling investment loans and deposits
- **Housing sector** modeling rent flows and landlord dynamics

Unlike equilibrium models (DSGE), EconSim doesn't assume markets always clear or agents are perfectly rational. Macroeconomic patterns **emerge** from millions of micro-interactions—just like the real economy.

## Why This Exists

We built EconSim to answer questions that equilibrium models struggle with:

- What happens during rapid technological transitions (like AI automation)?
- How do feedback loops between unemployment and demand create spirals?
- Which policy interventions (UBI, job guarantee, etc.) actually stabilize the economy?
- When should we intervene vs. let markets adjust?

See [MISSION.md](MISSION.md) for the full context.

## Quick Start

### Prerequisites

- **Julia 1.10+** — [Download Julia](https://julialang.org/downloads/)

### Installation

```bash
# Clone the repository
git clone https://github.com/exzackley/econsim.git
cd econsim

# Install dependencies
julia --project=. -e 'using Pkg; Pkg.instantiate()'
```

### Run a Simulation

```bash
# Run the stability test (600 months / 50 years)
julia --project=. -e 'include("test_stability.jl")'
```

You'll see output like:
```
Running 600-month simulation...
Month 100: GDP=125.3, Unemployment=4.2%, Inflation=1.8%
Month 200: GDP=128.7, Unemployment=3.9%, Inflation=2.1%
...
✓ Simulation completed successfully
```

### Use as a Library

```julia
using Pkg
Pkg.activate(".")

include("src/econsim/EconSim.jl")
using .EconSim

# Initialize economy with 1000 households and 100 firms
economy = initialize_economy(n_households=1000, n_firms=100)

# Run simulation for 120 months (10 years)
for month in 1:120
    step!(economy)
    println("Month $month: GDP=$(economy.gdp), Unemployment=$(economy.unemployment_rate)")
end
```

### Run Tests

```bash
# Run all tests
julia --project=. -e 'using Pkg; Pkg.test()'

# Or run specific test files
julia --project=. test/test_simulation.jl
```

## Architecture

```
┌─────────────────────────────────────────────────────────────────┐
│                        EconSim Core                             │
├─────────────────────────────────────────────────────────────────┤
│  AGENTS                                                         │
│  • Households — workers, consumers, landlords                   │
│  • Firms — producers, employers                                 │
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
│  • Government Employment — up to 30% workforce cap              │
└─────────────────────────────────────────────────────────────────┘
```

## Project Structure

```
econsim/
├── src/econsim/
│   ├── EconSim.jl           # Main module
│   ├── initialize.jl        # Economy initialization
│   ├── step.jl              # Monthly simulation step (18 phases)
│   ├── credit.jl            # Credit system
│   ├── metrics.jl           # Output metrics
│   ├── types/               # Agent definitions
│   │   ├── household.jl
│   │   ├── firm.jl
│   │   ├── government.jl
│   │   ├── bank.jl
│   │   └── ...
│   ├── dynamics/            # Behavioral dynamics
│   │   ├── wage_dynamics.jl
│   │   ├── firm_dynamics.jl
│   │   └── ...
│   └── markets/             # Market mechanisms
│       ├── labor_market.jl
│       ├── goods_market.jl
│       └── ...
├── test/                    # Unit + validation tests
├── docs/                    # Technical documentation
├── Project.toml             # Julia dependencies
└── SIMULATION_SPEC.md       # Full design specification
```

## Documentation

- [SIMULATION_SPEC.md](SIMULATION_SPEC.md) — Complete technical specification
- [docs/MODEL_DIAGRAM.md](docs/MODEL_DIAGRAM.md) — Visual model architecture
- [docs/PARAMETERS.md](docs/PARAMETERS.md) — All parameters and their meanings
- [docs/SUCCESS_CRITERIA.md](docs/SUCCESS_CRITERIA.md) — Evaluation criteria for simulation health
- [docs/FLOWS.md](docs/FLOWS.md) — Money and goods flow documentation

## Current Capabilities

**Working:**
- ✅ Full multi-agent simulation with realistic agent counts
- ✅ Labor market with hiring, firing, job search, and wage negotiation
- ✅ Goods market with consumption, inventory, and pricing
- ✅ Investment system with capacity-triggered expansion
- ✅ Commercial bank lending with bad debt handling
- ✅ Government with taxes, spending, unemployment benefits
- ✅ 50+ year stable simulations

**Typical Metrics:**
- Unemployment: 2-6%
- GDP growth: 1-3% annual
- Stable price levels
- Realistic firm turnover (5-10% annual)

## Interactive Dashboard

For visualization and interactive exploration, see [CrashLab](https://crashlab.newconsensus.com) — a web dashboard built on top of EconSim.

## Academic References

EconSim builds on established agent-based macroeconomic modeling research:

- Dosi, G., et al. (2010). "Schumpeter meeting Keynes: A policy-friendly model of endogenous growth and business cycles." *Journal of Economic Dynamics and Control*.
- Dawid, H., et al. (2018). "Agent-based macroeconomics." *Handbook of Computational Economics*, Vol. 4.
- Caiani, A., et al. (2016). "Agent-based stock-flow consistent macroeconomics." *Journal of Economic Dynamics and Control*.
- Seppecher, P., & Salle, I. (2015). "Deleveraging crises and deep recessions: A behavioural approach." *Applied Economics*.

The BeforeIT framework (Benedetti et al.) provides the foundational structure for our agent interactions.

## Contributing

Contributions welcome! Areas of interest:

- **Calibration studies** — Match parameters to real economy data
- **New agent behaviors** — More realistic decision rules
- **Policy modules** — UBI, job guarantee, carbon tax, etc.
- **Shock scenarios** — AI displacement, financial crises, pandemics
- **Performance** — Parallelization, GPU acceleration

See [CONTRIBUTING.md](CONTRIBUTING.md) for guidelines.

## License

MIT License — see [LICENSE](LICENSE) for details.

## About

EconSim is a project of [New Consensus](https://newconsensus.com), a think tank working on economic policy for shared prosperity. It powers the [CrashLab](https://crashlab.newconsensus.com) simulation platform.

---

*"The best time to understand our economic future was 20 years ago. The second best time is now."*
