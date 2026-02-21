# Codex Briefing: BeforeIT Simulation — Base Wage Migration Issues

## Project Overview

BeforeIT is an Agent-Based Model (ABM) economic simulator written in Julia. It simulates ~10,000 households, ~1,000 firms, a banking sector, government, housing market, and labor market at monthly time steps over 40+ years. The codebase lives in `src/econsim/`.

## The Problem

The simulation was originally built with `base_wage = 10.0` — an arbitrary unit. We recently switched to **`base_wage = 2075.0`** (the 1986 US median monthly household income, $24,900/year). Many parameter values, defaults, and thresholds throughout the codebase were tuned for the wage=10 world and haven't been updated. This causes the economy to **crash catastrophically around Year 6-7** of every simulation run:

- Years 1-5: Economy looks healthy (4-5% unemployment, ~1,000 firms)
- Year 6: Sudden collapse — unemployment spikes to 15-60%
- Year 7: Full crash — unemployment 60-70%, firms drop from ~1,000 to ~300
- Years 8-30: Painfully slow recovery (~25 years to reach 8% unemployment)

The crash pattern is **consistent across multiple random seeds**, which points to systematic parameter issues rather than stochastic bad luck.

## What Was Already Updated

These values have been correctly scaled to the new base_wage:

- `EconomyParams.base_wage = 2075.0` (`src/econsim/types/economy.jl:198`)
- `WageParams.base_wage = 2075.0` and `min_wage = 558.0` (`economy.jl:232-233`)
- `EconomyParams.initial_wealth = 38000.0` and `initial_firm_cash = 40000.0` (`economy.jl:201-203`)
- `FirmDynamicsParams`: `startup_cash = 30000.0`, `startup_capital = 30000.0`, `min_entry_credit = 100000.0` (`economy.jl`)
- `InvestmentParams.capital_cost_base = 2075.0` (`economy.jl:354`)
- Wage scale system in `calibration.jl` — uses `base_wage / 4000.0` ratio correctly
- Firm cash initialization in `initialize.jl` — scales with `wage_offer × employees`
- Fed balance sheet values — already noted as scaled (830,000 = old 4000 × 207.5)

## What Needs Fixing

### CRITICAL — Likely causing the Year 6-7 crash

#### 1. Credit System Parameters (`src/econsim/types/economy.jl`, `CreditParams` struct)

```julia
# Current (BROKEN):
max_single_loan::Float64 = 10_000.0    # Line ~317
initial_bank_capital::Float64 = 10_000.0  # Line ~325
```

At wage=10, `max_single_loan = 10,000` was 1,000× a worker's monthly wage — ample credit. At wage=2075, it's only 4.8× — firms can't borrow enough to survive a single bad month. The credit system (`src/econsim/credit.jl`) has firms try to maintain a 3-month cash buffer via borrowing, but with 10 employees the target buffer is $62,250 and the max loan is $10,000. This credit starvation likely triggers the bankruptcy cascade.

**Fix:** Scale both to ~207.5× their current values (the wage ratio 2075/10). So `max_single_loan ≈ 2_075_000` and `initial_bank_capital ≈ 2_075_000`. Or better yet, derive them from `base_wage` rather than hardcoding.

#### 2. Goods Market Average Wage Fallback (`src/econsim/markets/goods_market.jl:324`)

```julia
avg_wage = _n_employed_gm > 0 ? _sum_wages_gm / _n_employed_gm : 10.0
```

When unemployment is very high and few/no workers are employed, the goods market falls back to `avg_wage = 10.0` for consumption calculations. In a crash scenario with 60%+ unemployment, this poisons demand calculations — consumption appears ~200× lower than it should be, deepening the death spiral.

**Fix:** Use `wage_params.base_wage` or pass `base_wage` as an argument instead of hardcoding `10.0`.

#### 3. Wage Dynamics Average Wage Fallback (`src/econsim/dynamics/wage_dynamics.jl:340`)

```julia
function average_wage(households::Vector{Household}, base_wage::Float64 = 10.0)
```

The function signature defaults `base_wage` to 10.0. Any caller that doesn't explicitly pass the real base_wage gets the wrong fallback.

**Fix:** Change default to `2075.0`, or better yet, require it as a mandatory parameter.

### MEDIUM — Scenario/policy hardcodes

#### 4. Job Guarantee Scenario Hardcodes (`src/econsim/scenario_simulation.jl:370-374`)

```julia
median_wage = isempty(employed_wages) ? 10.0 : sort(employed_wages)[length(employed_wages) ÷ 2]
context = Dict("median_wage" => median_wage, "min_wage" => 5.0)
wage = parse_param(policy.params, "wage", 12.0; context=context)
```

Three hardcoded values from the old scale:
- `10.0` fallback for median wage (should be ~2075.0)
- `5.0` for min_wage (should be 558.0, matching `WageParams.min_wage`)
- `12.0` default JG wage (was 120% of old base_wage; should be ~2490.0 or `base_wage * 1.2`)

#### 5. Government spending_response Override (`src/econsim/initialize.jl:739`)

```julia
spending_response = 10.0,
```

The `Government` struct default is `8.0` (`src/econsim/types/government.jl:41`), but initialization hardcodes `10.0`. This is a dimensionless multiplier so it's not a scale issue, but it's an inconsistency worth resolving — pick one value.

### LOW — Struct defaults (overridden during init, but fragile)

#### 6. Firm Struct Defaults (`src/econsim/types/firm.jl`)

```julia
wage_offer::Float64 = 10.0      # Line 92
posted_wage::Float64 = 10.0     # Line 99
price::Float64 = 1.0            # Line 93
capital_stock::Float64 = 100.0  # Line 105
```

These defaults are currently overridden by both `initialize.jl` (initial setup) and `firm_dynamics.jl:create_new_firm()` (runtime firm entry). But they're landmines — any future code that creates a `Firm()` without explicitly setting these fields gets a wage=10 firm in a wage=2075 economy.

**Fix:** Update defaults to match the new scale: `wage_offer = 2075.0`, `posted_wage = 2075.0`, `price = 2656.0` (or `base_wage * 1.28`), `capital_stock` proportional.

#### 7. Firm Entry Price Fallback (`src/econsim/dynamics/firm_dynamics.jl:407`)

```julia
avg_price = 1.0  # fallback when no active firms exist
```

If all firms die, new entrants price at $1.0 instead of something proportional to wages. Edge case but could hamper recovery.

## How to Verify Fixes

Run the 40-year simulation and check:

```bash
cd /home/zack/repos/beforeit-sim
export PATH="/home/zack/.juliaup/bin:$PATH"
julia --project=. scripts/scenarios/test_phase1_quick.jl
```

**Success criteria for Year 40:**
- Unemployment: 4-8% (currently crashes to 60%+ before slowly recovering)
- Firm count: Stable around initial count (±20%), no mass extinction
- No Year 6-7 crash — GDP should be relatively stable, not a 50%+ collapse
- Debt/GDP: Under 100% (currently 250-290%)

There are also two other test scripts that ran (`test_phase1_quick.jl` has monthly diagnostics vs annual summaries). Check the `scripts/scenarios/` directory.

## Additional Context

- **Formatting bug:** `test_phase1_quick.jl:58` has a broken printf: `$%,.0f` — the format string isn't interpolating. Minor but fix while you're in there.
- **The wage_scale system** in `calibration.jl` uses `base_wage / 4000.0` as a scaling factor. The `4000.0` represents a rough reference monthly wage in real dollars. This is working correctly — don't change it.
- **The depreciation system** in `step_phases.jl:1761` uses `wage_offer * depreciation_cost_fraction` which is scale-invariant. Comments reference "~$1.2 at base_wage=10" but the math is correct.
- **Approach:** Consider doing a global search for any remaining literal `10.0`, `5.0`, `100.0`, `1000.0`, `10000.0`, `4000.0` values and audit whether each is a hardcoded dollar amount (needs scaling) or a dimensionless parameter (fine as-is).

## File Map

Key source files in `src/econsim/`:
- `types/economy.jl` — All parameter structs (EconomyParams, WageParams, CreditParams, etc.)
- `types/firm.jl` — Firm struct and helpers
- `initialize.jl` — Economy initialization (1200+ lines)
- `step_phases.jl` — Main simulation step (2900+ lines, the core loop)
- `dynamics/wage_dynamics.jl` — Wage adjustment logic
- `dynamics/firm_dynamics.jl` — Firm entry/exit
- `markets/goods_market.jl` — Consumer demand and market clearing
- `markets/labor_market.jl` — Hiring and firing
- `credit.jl` — Lending system
- `calibration.jl` — Real-world data calibration
- `scenario_simulation.jl` — Policy scenario runners
- `types/banking_sector.jl` — Individual bank balance sheets
- `types/government.jl` — Government struct and fiscal policy
