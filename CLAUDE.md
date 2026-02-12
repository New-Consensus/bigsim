# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## What This Is

CrashLab (aka EconSim / beforeit-sim) — an agent-based macroeconomic simulator modeling AI-driven economic transitions. Written in Julia with a Next.js dashboard. The goal is to demonstrate demand spirals from AI layoffs, test policy interventions (UBI, job guarantee, public ownership), and show why "tax robots for UBI" may fail mathematically.

## Commands

### Running the simulation
```bash
# Quick headless run (50 years)
julia --project=. -e 'push!(LOAD_PATH, "src/econsim"); using EconSim; h = run_simulation(EconomyParams(), 600; seed=42, verbose=true); println(summarize_history(h))'

# Start API server (port 8181)
julia --project=. src/econsim_server.jl

# Start dashboard (port 3434)
cd dashboard && bun run dev

# Install Julia deps
julia --project=. -e 'using Pkg; Pkg.instantiate()'

# Install dashboard deps
cd dashboard && bun install
```

### Running tests
```bash
# Individual test files (each is standalone)
julia --project=. test/test_simulation.jl
julia --project=. test/test_step.jl
julia --project=. test/test_labor_market.jl
julia --project=. test/test_goods_market.jl
julia --project=. test/test_credit.jl
julia --project=. test/test_wage_dynamics.jl
julia --project=. test/test_inventory_dynamics.jl
julia --project=. test/test_types.jl
julia --project=. test/test_initialization.jl
julia --project=. test/test_success.jl          # Success criteria evaluation
julia --project=. test/test_runner.jl            # Experiment runner
julia --project=. test/test_scenarios.jl         # Scenario system
julia --project=. test/test_rule_engine.jl       # Declarative rule engine
julia --project=. test/test_expressions.jl       # Expression parser
julia --project=. test/test_recent_fixes.jl      # Regression tests for BUG 15-35
julia --project=. test/test_accounting.jl        # Accounting identity invariants
julia --project=. test/validation/test_batch_stability.jl  # Multi-run stability
julia --project=. test/validation/test_shocks.jl           # Shock scenarios

# Run all tests
julia --project=. test/runtests.jl
```

Tests use Julia's `Test` stdlib. Each file includes its own `push!(LOAD_PATH, ...)` setup — no shared test harness. Run individually or use `runtests.jl`.

### Parameter sweep (Python)
```bash
cd scripts && uv run python param_sweep.py
```

### Dashboard lint
```bash
cd dashboard && bun run lint
```

## Architecture

### Julia Simulation (`src/econsim/`)

The core is the `EconSim` module (`EconSim.jl`), which includes all sub-files. The module must be loaded with `push!(LOAD_PATH, "src/econsim"); using EconSim`.

**Agent types** (`types/`): `Household`, `Firm`, `CentralBank`, `CommercialBank`, `Government`, `UnemploymentFund`, `HousingSector` — all mutable structs held in the `Economy` container.

**The step function** (`step.jl`) is the heart of the simulation — a single month tick with 27 ordered phases (including sub-phases added during bug fixes):
1. Observation (implicit) → 1b. Reset household income → 2. Banking (deposits, interest) → 3. Credit (loan payments + requests via CommercialBank) → 4. Investment → 5. Production (5a productivity growth, 5b dynamic markup, 5c inventory-aware output, 5d sticky price update) → 5e. Job search → 5f. Wage posting → 6. Wage dynamics → 6b. COLA → 7. Labor market (hiring/firing) → 8. Wage payment → 8b. Government worker wages → 9. Government fiscal (taxes, counter-cyclical spending, debt ceiling) → 9b. Housing (rent, construction) → 10. Consumption → 11. Market clearing (household demand, investment demand, government procurement, housing maintenance) → 12. Inventory management → 13. Profit calculation → 13b. Dividend distribution → 14. Firm dynamics (bankruptcy/entry) → 15. Stabilizer (UI fund) → 15b. Government employment + downsizing → 16. Bank accounting → 16b. Bank health management → 16c. Debt ceiling check → 17. Data collection.

Phase ordering matters critically — moving phases breaks the circular flow. The extensive inline comments document bugs found and fixed (numbered BUG 15-33+). These comments are important context for understanding why specific code exists.

**Markets** (`markets/`): `goods_market.jl` (demand allocation by price), `labor_market.jl` (hiring/firing with EMA demand forecasting), `job_search.jl` (employed workers searching for better offers).

**Dynamics** (`dynamics/`): `wage_dynamics.jl`, `inventory_dynamics.jl`, `investment.jl` (capacity expansion with commercial bank financing), `firm_dynamics.jl` (bankruptcy detection, new firm entry).

**Config system** (`config/`): Declarative YAML-driven scenarios, success criteria, and rule engine. `Config.jl` is the umbrella module containing `ScenarioRunner`, `SuccessEvaluation`, and `ExperimentRunner`.

**Key parameter structs** (all `@kwdef` with defaults, 153 total fields):
- Init/core: `EconomyParams`
- Behavioral: `WageParams`, `InventoryParams`, `MarketParams`, `CreditParams`, `InvestmentParams`, `FirmDynamicsParams`, `ProductivityParams`, `PricingParams`, `JobSearchParams`, `HousingParams`
- Extracted from step.jl: `FiscalPolicyParams` (40 fields — COLA, spending rules, debt management, govt employment, bank health), `ProductionParams` (6 fields), `LaborMarketParams` (24 fields — demand forecasting, hiring friction, separation rates)

### API Server (`src/econsim_server.jl`)

HTTP server (port 8181) with three endpoints:
- `GET /api/health` — health check
- `GET /api/params` — list all parameter structs with field names, types, and defaults
- `POST /api/simulate` — run simulation with JSON params, returns full time series

All 153 parameters are API-accessible. Init params are flat top-level fields; behavioral params are nested objects (e.g., `{"fiscal_params": {"cola_target_annual": 0.002}}`). The `parse_param_struct` helper converts JSON dicts into Julia structs with defaults for unspecified fields.

### Dashboard (`dashboard/`)

Next.js 16 + React 19 + Recharts + Tailwind CSS 4. Multi-page app:
- `/simulate` — main simulation page with controls and ~30 charts
- `/explained` — model methodology documentation
- `/scenarios` — scenario comparison
- `/specification` — full spec rendering
- `/diagram` — system architecture diagrams (Mermaid)

Charts are split across `EconSimCharts.tsx`, `ExpandedCharts.tsx`, and `FullCharts.tsx`. API client in `lib/econsim-api.ts`.

### Config Files (`config/`)

- `scenarios.yaml` — defines shock/policy scenarios (baseline, ai_displacement, ai_with_ubi, etc.)
- `success.yaml` — success criteria with target ranges and hard constraints
- `rules.yaml` — declarative agent behavior rules (used by rule engine)

### Production Deployment

`ecosystem.config.js` configures PM2 for the Linode server (Julia API + Next.js dashboard).

## Key Calibration Context

The model is in active calibration. Current targets from `config/success.yaml`:
- Unemployment: 2-8% (target 4%)
- GDP growth: 0-5% annual (target 2%)
- Inflation: -1% to 4% (target 2%)
- Debt/GDP: 0-150% (target 60%)

When tuning parameters, change ONE thing at a time and validate against these targets. The `step.jl` BUG comments document hard-won lessons about circular flow accounting — read them before modifying economic logic.

## Conventions

- Simulation time unit is **months** (1 step = 1 month). 600 steps = 50 years.
- All monetary values are in abstract units (not dollars). Ratios matter, not levels.
- `employer_id == -1` means government employee. `nothing` means unemployed.
- Firms have `is_active` flag — always filter to active firms before processing.
- "Produced to order" pattern: investment, government procurement, and housing maintenance generate revenue/sales for firms but do NOT deplete retail inventory.
