# Phase 4: Scenario Runner

*Applying shocks and policy interventions during simulation.*

## Goal

Run simulations with scenarios like:
```yaml
scenarios:
  ai_displacement:
    shocks:
      - type: productivity_shock
        start_year: 1
        duration_years: 5
        affected_firms: 0.50
        productivity_multiplier: 3.0
        labor_requirement_multiplier: 0.25
    policies: []
```

## Status

- [x] Design shock application system
- [x] Implement productivity shock
- [x] Implement demand shock
- [x] Implement labor supply shock (stub)
- [x] Implement credit shock
- [x] Design policy system
- [x] Implement UBI policy
- [x] Implement job guarantee
- [x] Implement tax changes
- [x] Implement public ownership
- [x] Scenario runner integration
- [x] Tests (155 passing)

## Completed: 2026-02-02

## Architecture

```
┌─────────────────────────────────────────────────────────────┐
│                      Scenario                                │
│  - name, description                                        │
│  - shocks: Vector{Shock}                                    │
│  - policies: Vector{Policy}                                 │
│  - duration_years                                           │
└─────────────────────────────────────────────────────────────┘
                              │
                              ▼
┌─────────────────────────────────────────────────────────────┐
│                   ScenarioRunner                             │
│  - Tracks active shocks/policies                            │
│  - Called each step to apply modifications                  │
│  - Manages shock timing (start, duration, ramp-up)          │
└─────────────────────────────────────────────────────────────┘
                              │
                              ▼
┌─────────────────────────────────────────────────────────────┐
│                   Shock/Policy Handlers                      │
│  - apply_productivity_shock!(economy, shock, t)             │
│  - apply_ubi_policy!(economy, policy, t)                    │
│  - etc.                                                     │
└─────────────────────────────────────────────────────────────┘
```

## Shock Types

### productivity_shock
AI/automation increases productivity but reduces labor needs.
```julia
# For affected firms:
firm.productivity *= productivity_multiplier
firm.target_employees *= labor_requirement_multiplier
```

### demand_shock
Sudden change in aggregate demand (recession, boom).
```julia
# For all households:
household.mpc *= demand_multiplier  # Temporary
```

### labor_supply_shock  
Change in available workforce (immigration, pandemic).
```julia
# Add/remove households from labor force
```

### credit_shock
Banking crisis, credit crunch.
```julia
bank.lending_capacity *= credit_multiplier
```

## Policy Types

### ubi (Universal Basic Income)
```yaml
type: ubi
start_period: 24
params:
  amount_per_household: 1000
  funding: corporate_tax  # or wealth_tax, deficit
  tax_rate_increase: 0.15
```

### job_guarantee
```yaml
type: job_guarantee
start_period: 24
params:
  wage: 12.0  # Government wage
  max_enrollment: 0.10  # Max 10% of workforce
```

### tax_change
```yaml
type: tax_change
start_period: 12
params:
  income_tax_delta: 0.05  # Increase by 5 points
  corporate_tax_delta: 0.10
```

## Timing Model

Shocks can have:
- `start_period`: When shock begins (months)
- `duration`: How long (0 = permanent)
- `ramp_up`: Periods to reach full intensity
- `ramp_down`: Periods to fade out

```
        ramp_up    full intensity    ramp_down
           ╱▔▔▔▔▔▔▔▔▔▔▔▔▔▔▔▔▔▔▔▔▔▔▔▔▔╲
          ╱                           ╲
─────────╱                             ╲─────────
       start                          end
```

## Integration Point

The scenario runner hooks into the simulation loop:

```julia
function run_scenario(scenario::Scenario, params::EconomyParams)
    runner = ScenarioRunner(scenario)
    economy = initialize_economy(params)
    history = StepMetrics[]
    
    for t in 1:scenario.duration_years * 12
        # Apply shocks and policies for this step
        apply_scenario_step!(runner, economy, t)
        
        # Run normal simulation step
        metrics = step!(economy, params; ...)
        push!(history, metrics)
    end
    
    return history
end
```

## Files

- `src/econsim/config/scenarios.jl` - Scenario runner and handlers
- `test/test_scenarios.jl` - Tests
