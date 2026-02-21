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
│              localhost:3876 (dashboard) / :8181 (api)           │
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

## Realism Registry

This repo includes a machine-readable **Realism Registry** that keeps model semantics, accounting rules, and evidence links explicit and testable.

Truth model:
- Code is the source of truth for runtime defaults and implemented behavior.
- Registry files are the source of truth for units, plausible bounds, entity-flow accounting, invariants, and evidence links.

Registry object files:

| Object type | Purpose | File |
|---|---|---|
| Parameters | Tunable controls with units, ranges, scaling class, and links | `docs/registry/data/parameters.yaml` |
| Rules | Behavioral logic rows mapped to Julia function paths | `docs/registry/data/rules.yaml` |
| Entities | Economic actors with stocks, constraints, and allowed flows | `docs/registry/data/entities.yaml` |
| Flows | Money/value movements between entities | `docs/registry/data/flows.yaml` |
| Invariants | Executable realism/accounting checks | `docs/registry/data/invariants.yaml` |
| Evidence | Data sources and assumption tags linked to params/rules | `docs/registry/data/evidence.yaml` |

Supporting files:
- Schemas: `docs/registry/schemas/`
- Tooling: `scripts/registry/`
- Generated registry docs:
  - `docs/registry/REGISTRY_REFERENCE.md`
  - `docs/registry/REALISM_AUDIT_DASHBOARD.md`

Common commands:

```bash
# Sync parameter rows from runtime code
julia --project=. scripts/registry/sync_parameters.jl

# Validate schema + cross-links
julia --project=. scripts/registry/validate_registries.jl --strict-data

# Verify 100% runtime parameter coverage
julia --project=. scripts/registry/check_registry_coverage.jl

# Run executable realism checks
julia --project=. test/test_registry_invariants.jl
julia --project=. test/test_registry_directionality.jl

# Generate docs and check freshness
julia --project=. scripts/registry/generate_registry_docs.jl
CHECK=1 julia --project=. scripts/registry/generate_registry_docs.jl
```

## Contributing Realism Changes

Use this flow for any calibration or mechanism change.

1. Update runtime code if behavior or defaults need to change.
2. Sync and edit registry rows linked to your change.
3. Run validation and required tests before opening a PR.
4. Regenerate docs and ensure freshness checks pass.
5. Include a short realism impact note in your PR description:
   - what changed
   - which registry objects changed
   - which invariants/directionality checks protect it
   - which evidence rows support it (or explicit assumption note)

PR checklist:
- [ ] Runtime change is reflected in linked registry rows.
- [ ] `julia --project=. scripts/registry/validate_registries.jl --strict-data` passes.
- [ ] `julia --project=. scripts/registry/check_registry_coverage.jl` passes.
- [ ] `julia --project=. test/test_registry_sync.jl` passes.
- [ ] `julia --project=. test/test_registry_schema.jl` passes.
- [ ] `julia --project=. test/test_registry_invariants.jl` passes.
- [ ] `julia --project=. test/test_registry_directionality.jl` passes.
- [ ] `julia --project=. test/test_runtime_parameters.jl` passes.
- [ ] `julia --project=. test/test_baseline_regression.jl` passes.
- [ ] `julia --project=. scripts/scenarios/test_phase1_quick.jl` passes.
- [ ] `CHECK=1 julia --project=. scripts/generate_parameter_reference.jl` passes.
- [ ] `CHECK=1 julia --project=. scripts/registry/generate_registry_docs.jl` passes.
- [ ] `scripts/ci/check_generated_docs.sh` passes.

## Next Steps

- [ ] Phase 3: AI shocks (productivity jumps, mass layoffs)
- [ ] Phase 4: Policy interventions (UBI, job guarantee)
- [ ] LLM policy agents for autonomous stabilization

## See Also

- [SIMULATION_SPEC.md](SIMULATION_SPEC.md) — Full design specification
- [STABILIZATION_PLAN.md](STABILIZATION_PLAN.md) — Current tuning work
- [docs/](docs/) — Flow diagrams and analysis
