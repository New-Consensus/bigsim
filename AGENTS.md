# AGENTS.md — BeforeIT Economic Simulator

## Project Overview

Agent-Based Model (ABM) economic simulator in Julia. Simulates ~10,000 households, ~1,000 firms, banking, government, housing, and labor markets at monthly time steps.

## Setup & Running

```bash
export PATH="/home/zack/.juliaup/bin:$PATH"
cd /home/zack/repos/beforeit-sim

# Run the main 40-year simulation test
julia --project=. scripts/scenarios/test_phase1_quick.jl

# If dependencies need updating
julia --project=. -e 'using Pkg; Pkg.instantiate()'
```

## Codebase Layout

All simulation source is in `src/econsim/`:

| Path | What it does |
|------|-------------|
| `types/economy.jl` | All parameter structs (EconomyParams, WageParams, CreditParams, etc.) |
| `types/firm.jl` | Firm struct and helper functions |
| `types/government.jl` | Government struct, fiscal policy params |
| `types/banking_sector.jl` | Individual bank balance sheets (Phase 10) |
| `types/household.jl` | Household struct |
| `types/housing.jl`, `housing_market.jl` | Housing sector |
| `types/federal_reserve.jl` | Fed and monetary policy |
| `types/stock_market.jl` | Stock market |
| `initialize.jl` | Economy initialization (~1200 lines) |
| `step_phases.jl` | Main simulation step loop (~2900 lines, the core) |
| `dynamics/wage_dynamics.jl` | Wage adjustment logic |
| `dynamics/firm_dynamics.jl` | Firm entry and exit |
| `dynamics/investment.jl` | Capital investment |
| `dynamics/inventory_dynamics.jl` | Inventory management |
| `markets/goods_market.jl` | Consumer demand and market clearing |
| `markets/labor_market.jl` | Hiring and firing |
| `markets/job_search.jl` | Agent-based job search |
| `credit.jl` | Lending system (central + commercial bank) |
| `calibration.jl` | Real-world data calibration (occupations, industries, wages) |
| `scenario_simulation.jl` | Policy scenario runners |
| `config/` | Runner configs and schemas |

Test/scenario scripts are in `scripts/scenarios/`.

## Current Priority

Read `CODEX-MEMO.md` in the repo root for the active task: fixing hardcoded values left over from a base_wage migration (10 → 2075). That memo has the full issue list with file paths, line numbers, and severity ratings.

## Conventions

- **Julia style**: Use `@kwdef` structs for parameters. snake_case for variables and functions.
- **Comments**: The codebase uses extensive docstrings and inline comments. Maintain that style — explain *why*, not just *what*.
- **Phase system**: Features were added in numbered phases (Phase 1-15). Comments reference these. Don't remove phase references.
- **Parameter changes**: When changing a numeric parameter, update the inline comment explaining its real-world basis (e.g., "1986 US median monthly household income").
- **Testing**: Run `julia --project=. scripts/scenarios/test_phase1_quick.jl` after changes. Check Year 40 stats: target is 4-8% unemployment, stable firm count, no mid-simulation crashes.
- **Don't change** the `wage_scale = base_wage / 4000.0` system in `calibration.jl` — it's working correctly.
- **Scaling principle**: Dollar-denominated parameters should scale with `base_wage`. Dimensionless parameters (rates, ratios, multipliers) should stay as-is.
