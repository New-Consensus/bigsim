# CrashLab Architecture

## Vocabulary

| Term | What It Is | Example |
|------|-----------|---------|
| **Parameter** | Any numeric value that controls model behavior | `base_markup = 0.35` |
| **Rule** | A behavioral function that uses parameters | "Firms with margin < 10% don't raise wages" |
| **Trigger** | A threshold that causes a state change | `pe_bubble_threshold = 23.0` → bubble mode |
| **Response curve** | How strongly X responds to Y | Taylor rule: `rate = neutral + 0.5 × (inflation - target)` |
| **Structural constant** | Things about the model's architecture | 14 banks, 6 sectors |
| **Preset** | A named bundle of parameter overrides for a scenario | "Real US Economy" |
| **Control** | Umbrella term for anything you can tune (parameter, rule, trigger, curve) | All of the above |
| **Target** | What you're trying to hit (success criteria) | Unemployment 3-7% |

**Controls** are what you change. **Targets** are what you measure.

## Directory Structure

```
src/econsim/
  ├── params/              # All controls live here (Phase 1)
  │   ├── macro.jl         # GDP, inflation, consumption
  │   ├── labor.jl         # Wages, hiring, layoffs, COLA
  │   ├── firms.jl         # Markup, pricing, margins, entry/exit
  │   ├── housing.jl       # Rent, ownership, LTV, recirculation
  │   ├── financial.jl     # Stocks, momentum, bubbles, crashes
  │   ├── banking.jl       # Credit cycle, capital ratios, lending
  │   ├── fed.jl           # Rates, crisis triggers, QE, bailouts
  │   ├── fiscal.jl        # Taxes, spending, stimulus, UI
  │   ├── initialization.jl # Employment rate, firm sizing, demand estimation
  │   └── registry.jl      # Master catalog with metadata
  ├── presets/             # Named bundles of parameter overrides
  │   ├── neolib_utopia.jl
  │   ├── real_us_economy.jl
  │   └── homeowner_bailout.jl
  ├── dynamics/            # Behavioral rules (use params, don't define them)
  ├── markets/             # Market clearing logic
  ├── types/               # Entity definitions (Household, Firm, Bank, etc.)
  ├── step.jl              # Main simulation loop (orchestration only)
  └── EconSim.jl           # Module entry point

docs/
  ├── ARCHITECTURE.md              # This file
  ├── PARAMETER_CATALOG.md         # Every parameter with ID, default, range, description
  └── success-criteria-real-economy.md  # Every target metric with acceptable ranges
```

### Design Principle

**No magic numbers in behavioral code.** Every tunable value lives in a parameter struct. `step.jl` orchestrates — it reads parameters, calls functions, passes values. It doesn't define them.

## Parameter Registry (Phase 2 — Future)

Each parameter will have metadata:

```julia
@parameter begin
    id = "labor.max_layoff_rate"
    name = "Maximum Monthly Layoff Rate"
    domain = :labor
    type = :rate
    default = 0.02
    range = (0.001, 0.10)
    unit = "fraction/month"
    description = "Cap on fraction of workforce a firm can lay off per month"
    sensitivity = :high
    last_changed = "2026-02-06"
    notes = "Reduced from 0.05 to prevent initialization cascade"
end
```

This enables:
- Browsing all parameters by domain
- Range validation (can't accidentally set markup to 350%)
- Sensitivity tracking (which params matter most)
- Change history
- Automated parameter sweep experiments

## Parameter Sweep Framework (Phase 3 — Future)

```
experiments/
  ├── sweeps/              # Automated parameter sweeps
  │   ├── sweep_config.toml
  │   └── results/         # {param_id, value, seed, metrics} records
  ├── sensitivity/         # Which params move which metrics
  └── calibration/         # Targeting specific metric values
```

Run systematic sweeps, record `{parameter_id, value, metric_results}`, build an empirical map of what each parameter does to every metric. This replaces "fiddle and hope" with data-driven calibration.

## Three-Scenario Framework

| Scenario | Purpose | Key Difference |
|----------|---------|----------------|
| **Neolib Utopia** | Stable baseline, no bubbles | Government spending fills demand gap |
| **Real US Economy** | Actual US pattern since ~1985 | Bubbles + bank bailouts + wealth concentration |
| **Homeowner Bailout** | Counterfactual — what if we helped homeowners? | Same bubbles, different intervention |

All three share the same base economy. They differ only in preset parameters (bubble dynamics, Fed response, bailout rules). The base economy must be calibrated first, then bubble dynamics layered on top.

## Key Insight: Bubbles as Money Creation

In the stable model (Neolib Utopia), government deficit spending is the primary source of demand beyond wages. In the bubble model (Real US Economy), asset inflation + credit expansion partially replace government spending as demand stimulus. This is why the stable model needs higher government spending — it lacks the bubble-driven wealth effect.

This is the core thesis of the Mission for America economic argument: the US economy has been running on bubble stimulus since the 1980s, and each crash-bailout cycle concentrates wealth upward.
