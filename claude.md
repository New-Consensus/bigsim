# claude.md — BigSim Economic Simulator

## Project Overview

Agent-Based Model (ABM) economic simulator in Julia. Simulates ~10,000 households, ~1,000 firms, banking, government, housing, and labor markets at monthly time steps.

## Setup & Running

```bash
export PATH="/home/zack/.juliaup/bin:$PATH"
cd /home/zack/repos/bigsim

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

## Simulation Scale Tiers (2026-02)

- **Firm auto-scaling rule**: when `N_FIRMS` is not explicitly set, scale firms proportionally from the anchor `20000 households -> 920 firms`.
- **Default quick/smoke scale**: `N_HOUSEHOLDS=1000` with auto-scaled firms (about `46`).
- **Interpretation of 1000-household runs**: only rough smoke checks to verify code is working; not macro-calibration quality.
- **Minimum for any dynamics signal**: do not treat runs below `1000` households as meaningful dynamics tests.
- **Real dynamics/calibration scale**: use `N_HOUSEHOLDS=20000`, `N_FIRMS=920` (current diagnostic defaults) when evaluating realism/tuning.
- **10k note**: `10000` households can be useful intermediate scale, but the current target for realistic firm-population dynamics is `20000`.
- **Firm composition code paths**:
  - Sector shares and wage multipliers: `src/econsim/types/economy.jl` (`SectorParams`).
  - Sector-to-firm construction logic: `src/econsim/initialize.jl` (`generate_sector_firms`), including nonprofit, government, religious, contractor, and self-employed establishments.

## Baseline Defaults Workflow (2026-02)

- **Active baseline**: Real US baseline is the default path.
- **Preset policy**: Keep non-active presets archived; avoid introducing new hardcoded preset architectures for routine work.
- **Runtime merge order**:
  `defaults -> preset (if used) -> config/parameters.yaml/profile YAML -> explicit kwargs/API overrides`
- **YAML-first scenario policy**:
  - Static variants: `config/parameter_profiles/*.yaml`
  - Scheduled interventions: `config/regimes/*.yaml`
  - Use regime events for forced interventions (for example post-year-40 AI shocks), not direct macro forcing.
- **Do not brute-force macro outcomes** (especially unemployment). Only tune inputs/policies/rules.

## Docs & Freshness

- **Generated defaults reference**:
  - Source: `docs/parameter-reference.md`
  - Generator: `scripts/generate_parameter_reference.jl`
- **Human tuning guide**: `docs/PARAMETER_CATALOG.md`
- **Logic/function map**: `docs/LOGIC_CATALOG.md`
- **Freshness check** (required for generated parameter docs):
  - `CHECK=1 julia --project=. scripts/generate_parameter_reference.jl`
  - `scripts/ci/check_generated_docs.sh`
- **CI workflow**: `.github/workflows/docs-freshness.yml`

## Verification Commands (Current Required Set)

Run these after relevant changes:

1. `julia --project=. scripts/scenarios/test_phase1_quick.jl`
2. `julia --project=. test/test_runtime_parameters.jl`
3. `julia --project=. test/test_baseline_regression.jl`
4. `CHECK=1 julia --project=. scripts/generate_parameter_reference.jl`


## ⚠️ Production Deployment (Linode)

This project runs on a shared Linode server with many other projects.

### Simulation API
- **PM2 process:** `econsim-api`
- **Tech:** Julia
- **Repo on server:** `/home/zack/repos/bigsim`

### Dashboard
- **Domain:** sim.newconsensus.ai
- **PM2 process:** `econsim-dashboard`
- **Port:** 3876 — do NOT change this
- **Tech:** Next.js
- **Repo on server:** `/home/zack/repos/bigsim/dashboard`

**CRITICAL: This server hosts many other websites and services. Do NOT:**
- Modify nginx configs for other sites
- Change ports used by other PM2 processes
- Install system-level packages without asking
- Touch anything outside this repo's directory

**Other sites on the same server (do not interfere):**
newconsensus.com (:3111), crashlab.org (:3471), news.newconsensus.com (:3050), newconsensus.ai/zmd (:3001), us.newconsensus.ai (:3000), and others.

**To deploy dashboard:** `pm2 restart econsim-dashboard` (after building)
**To deploy API:** `pm2 restart econsim-api`
