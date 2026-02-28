# BigSim Parameter Architecture Audit

**Date:** 2026-02-28  
**Scope:** Parameter flow from YAML metadata → Julia structs → Simulation runtime  
**Audience:** Developer deciding how to redesign the parameter system

---

## Executive Summary

The current parameter system has a **split personality**: rich YAML metadata that documents parameters extensively, but a separate runtime system that largely ignores it. The YAML files in `config/param_metadata/` contain detailed metadata (descriptions, historical ranges, sources, tolerance, schedules for time-varying parameters) but this information is not consumed by the simulation. Instead, the runtime uses:

1. Julia struct defaults (defined in `src/econsim/types/*.jl`)
2. Preset functions (e.g., `real_us_economy_params()` in `src/econsim/presets/real_us_economy.jl`)
3. A flat YAML override file (`config/parameters.yaml`)
4. Runtime validation in `runtime_parameters.jl`

This creates a **drift risk**: YAML metadata can describe parameters that don't exist in code, or code can use parameters not documented in YAML.

---

## 1. Parameter Flow: YAML → Julia → Simulation

### 1.1 YAML Metadata Layer (`config/param_metadata/*.yaml`)

**Location:** 26 YAML files in `config/param_metadata/`

Each YAML file follows this schema:
```yaml
struct: FedParams
source_file: src/econsim/types/federal_reserve.jl
runtime_key: fed_params

parameters:
  normal_rate:
    type: Float64
    default: 0.05
    class: fixed_exogenous  # or time_varying_exogenous
    value: 0.05
    description: >
    historical_range: [0.0, 0.20]
    tolerance: 0.02
    sources: [...]
    # For time-varying params:
    interpolation: step
    schedule:
      "1986-01": [...]
      "1993-01": [...]
```

**Key observation:** The `schedule` field for time-varying parameters (e.g., `tax_brackets`, `tax_rates` in `stimulus_params.yaml`) is **never read by the runtime**. See line 301-362 in `stimulus_params.yaml`:

```yaml
tax_brackets:
  type: Vector{Float64}
  class: time_varying_exogenous
  schedule:
    "1986-01": [625.0, 2083.0, 4167.0]
    "1993-01": [1041.0, 3472.0, 6944.0]
    # ...
```

### 1.2 Julia Struct Definitions (`src/econsim/types/*.jl`)

**Location:** `src/econsim/types/` contains type definitions

**Example: FedParams** (`src/econsim/types/federal_reserve.jl`, lines 24-45):
```julia
@kwdef struct FedParams
    normal_rate::Float64 = 0.05              # 5% normal Fed funds rate
    rate_floor::Float64 = 0.0                # Zero lower bound
    rate_ceiling::Float64 = 0.20             # 20% ceiling
    rate_cut_unemployment_trigger::Float64 = 0.065
    # ...
end
```

**Example: StimulusParams** (`src/econsim/types/fiscal_stimulus.jl`, lines 79-129):
```julia
@kwdef struct StimulusParams
    ui_weeks::Int = 26
    ui_replacement_rate::Float64 = 0.50
    tax_brackets::Vector{Float64} = [2500.0, 8333.0, 16667.0]  # STATIC!
    tax_rates::Vector{Float64} = [0.10, 0.22, 0.32, 0.37]      # STATIC!
    # ...
end
```

**Critical mismatch:** `tax_brackets` and `tax_rates` are defined as static `Vector{Float64}` in Julia, but the YAML declares them as `time_varying_exogeneous` with a `schedule`. The schedule is completely ignored.

### 1.3 Runtime Parameter Loading (`src/econsim/runtime_parameters.jl`)

**Location:** `src/econsim/runtime_parameters.jl`

The runtime defines a mapping between groups and Julia types (lines 10-38):
```julia
const RUNTIME_PARAMETER_SPECS = (
    (group = "economy", key = :params, type = EconomyParams),
    (group = "wage", key = :wage_params, type = WageParams),
    (group = "fed", key = :fed_params, type = FedParams),
    # ... 24 more entries
)
```

**Merge order** (documented at line 5):
```
struct defaults → preset → config/parameters.yaml → explicit script/API kwargs
```

**Validation:** Lines 56-228 contain `RUNTIME_RANGE_CONSTRAINTS` - a dictionary of min/max bounds for runtime validation. This validation happens at load time in `_validate_runtime_param_map!()` (lines 338-346).

### 1.4 Preset System (`src/econsim/presets/real_us_economy.jl`)

**Location:** `src/econsim/presets/real_us_economy.jl`

Presets are functions that return a `NamedTuple` of parameter overrides:
```julia
function real_us_economy_params()
    (
        name = "Real US Economy",
        stock_market_params = StockMarketParams(
            base_pe = 17.0,
            crash_prob_base = 0.02,
            # ...
        ),
        fed_params = FedParams(
            normal_rate = 0.04,
            # ...
        ),
        # ...
    )
end
```

The active preset is `real_us_economy` (defined as `ACTIVE_BASELINE_PRESET` in `runtime_parameters.jl`, line 9).

### 1.5 Parameter Override YAML (`config/parameters.yaml`)

**Location:** `config/parameters.yaml`

A flat YAML file with simple overrides:
```yaml
labor_force:
  employed_to_caregiver: 0.0002
transfer:
  eitc_max_benefit_rate: 0.13
housing_market:
  base_appreciation: 0.0495
```

**Limitation:** This flat structure cannot express time-varying parameters or schedules.

### 1.6 Simulation Entry Point (`src/econsim/step.jl`)

**Location:** `src/econsim/step.jl`, lines 431-490

The `step!` function accepts all 25 parameter structs as keyword arguments with defaults:
```julia
function step!(
    economy::Economy, 
    params::EconomyParams;
    wage_params::WageParams = WageParams(),
    inventory_params::InventoryParams = InventoryParams(),
    # ... 22 more parameter arguments
    fed_params::FedParams = FedParams(),
    stimulus_params::StimulusParams = StimulusParams(),
    # ...
)
```

This means callers must explicitly pass each param struct, or accept defaults.

---

## 2. What's Working Well

### 2.1 Clean Separation: State vs. Parameters

The architecture correctly separates:
- **Mutable state** (e.g., `FederalReserve`, `Economy`) - changes each step
- **Immutable parameters** (e.g., `FedParams`, `StimulusParams`) - fixed during a run

Example: `FederalReserve` is a stateful object with `fed_funds_rate`, `balance_sheet`, while `FedParams` contains configuration like `normal_rate`, `rate_floor`.

### 2.2 Julia Defaults as Self-Documenting Code

The `@kwdef struct` pattern provides inline documentation:
```julia
@kwdef struct FedParams
    normal_rate::Float64 = 0.05  # 5% normal Fed funds rate
    rate_floor::Float64 = 0.0   # Zero lower bound
end
```

This is readable and ties the default value directly to the field definition.

### 2.3 Runtime Validation

`runtime_parameters.jl` provides meaningful validation:
- **Range constraints:** `RUNTIME_RANGE_CONSTRAINTS` dictionary (lines 56-228)
- **Cross-field validation:** `_validate_cross_field_constraints!()` (lines 259-346)
- **Error messages:** Clear bounds checking with actionable errors

Example error:
```
Out-of-range value at 'fed.normal_rate': 1.5 > maximum 1.0
```

### 2.4 Preset System

Presets like `real_us_economy` provide curated parameter combinations that produce realistic behavior. They're well-documented with tuning notes (see `real_us_economy.jl` lines 1-45).

### 2.5 Parameter Groups are Reasonably Coherent

Each param struct groups related settings:
- `FedParams`: Monetary policy
- `StimulusParams`: Fiscal policy
- `LaborForceParams`: Labor market dynamics
- `BankingParams`: Credit system

---

## 3. What's Painful

### 3.1 YAML Metadata is (Mostly) Dead Code

The `config/param_metadata/*.yaml` files contain rich information that is **not consumed at runtime**:

| YAML Feature | Used at Runtime? |
|--------------|------------------|
| `description` | ❌ No |
| `historical_range` | ❌ No |
| `tolerance` | ❌ No |
| `sources` | ❌ No |
| `schedule` (for time-varying) | ❌ No |
| `default` | ❌ No (Julia default used instead) |
| `type` | ❌ No (Julia type used instead) |

The YAML exists as **documentation only**, creating maintenance overhead and drift risk.

### 3.2 Time-Varying Parameters Are Hardcoded, Not Configured

The only time-varying parameter actually implemented is `investment_tax_rate`:

**Hardcoded in** `src/econsim/types/government.jl` (lines 99-148):
```julia
const INVESTMENT_TAX_SCHEDULE = [
    (1986, 0.20),
    (1987, 0.28),
    (1997, 0.20),
    (2003, 0.15),
    (2013, 0.238),
]

function get_investment_tax_rate(sim_step::Int)
    # ...
end
```

This is duplicated information - the same data exists in YAML (`stimulus_params.yaml`) but is ignored.

### 3.3 Adding a New Parameter Requires Touching Multiple Files

**Current process to add `new_param` to FedParams:**

1. **Add to Julia struct** (`types/federal_reserve.jl`):
   ```julia
   @kwdef struct FedParams
       # ... existing fields ...
       new_param::Float64 = 0.05
   end
   ```

2. **Add to metadata** (`param_metadata/fed_params.yaml`):
   ```yaml
   new_param:
     type: Float64
     default: 0.05
     description: >
     # ... extensive metadata ...
   ```

3. **Add to validation** (`runtime_parameters.jl`):
   ```julia
   "fed.new_param" => (min = 0.0, max = 1.0),
   ```

4. **Add to presets** (if using presets):
   ```julia
   fed_params = FedParams(
       # ... existing params ...
       new_param = 0.10,
   )
   ```

**Files touched: 3-4 minimum**

### 3.4 No Single Source of Truth

| Aspect | Location | Problem |
|--------|----------|---------|
| Default values | Julia `@kwdef` structs | Can drift from YAML |
| Validation ranges | `runtime_parameters.jl` | Can drift from YAML |
| Time schedules | Hardcoded constants + YAML (ignored) | Duplicated, YAML ignored |
| Documentation | YAML only | Not enforced, can become stale |

### 3.5 25+ Parameter Structs as Function Arguments

The `step!` function signature (lines 431-490 of `step.jl`) requires passing 24 separate parameter structs:

```julia
function step!(
    economy::Economy, 
    params::EconomyParams;
    wage_params::WageParams = WageParams(),
    inventory_params::InventoryParams = InventoryParams(),
    market_params::MarketParams = MarketParams(),
    credit_params::CreditParams = CreditParams(),
    investment_params::InvestmentParams = InvestmentParams(),
    firm_dynamics_params::FirmDynamicsParams = FirmDynamicsParams(),
    productivity_params::ProductivityParams = ProductivityParams(),
    pricing_params::PricingParams = PricingParams(),
    job_search_params::JobSearchParams = JobSearchParams(),
    stock_market_params::StockMarketParams = StockMarketParams(),
    housing_market_params::HousingMarketParams = HousingMarketParams(),
    firm_debt_params::FirmDebtParams = FirmDebtParams(),
    banking_params::BankingParams = BankingParams(),
    fed_params::FedParams = FedParams(),
    qe_params::QEParams = QEParams(),
    bailout_params::BailoutParams = BailoutParams(),
    foreclosure_params::ForeclosureParams = ForeclosureParams(),
    stimulus_params::StimulusParams = StimulusParams(),
    labor_force_params::LaborForceParams = LaborForceParams(),
    fiscal_labor_stabilizer_params::FiscalLaborStabilizerParams = FiscalLaborStabilizerParams(),
    transfer_params::TransferParams = TransferParams(),
    nonprofit_params::NonprofitParams = NonprofitParams(),
    # ...
)
```

This is verbose and error-prone. A developer must explicitly pass all params or accept defaults.

### 3.6 Validation is Incomplete

- **Runtime validation** exists for scalar ranges but not for:
  - Vector length mismatches (e.g., `tax_brackets` and `tax_rates` must have matching lengths)
  - Cross-param dependencies (e.g., `rate_ceiling` > `rate_floor`)
  - Temporal consistency (e.g., schedule dates must be monotonically increasing)

- **No validation at initialization** for:
  - Whether YAML metadata matches Julia struct fields
  - Whether time-varying schedules are well-formed
  - Whether preset values satisfy constraints

### 3.7 Coupling Issues

1. **Preset-to-struct coupling:** Presets directly construct Julia structs, requiring import of all param types.

2. **Function-signature coupling:** Every function using params must accept them as arguments or access globals.

3. **Test coupling:** Tests must construct correct parameter combinations.

---

## 4. Architecture Patterns

### 4.1 Preset/Scenario Handling

**Current:** Presets are functions returning `NamedTuple`:
```julia
function real_us_economy_params()
    (
        stock_market_params = StockMarketParams(...),
        fed_params = FedParams(...),
        # ...
    )
end
```

**Location:** `src/econsim/presets/real_us_economy.jl`

**Usage:** Loaded via `runtime_parameters.jl` which merges:
```
struct defaults → preset → parameters.yaml → explicit overrides
```

### 4.2 Parameter Dependencies

**Current:** No automatic dependency resolution. Example from `federal_reserve.jl` (line 281):
```julia
target = params.normal_rate + 
         params.taylor_inflation_weight * inflation_gap +
         params.taylor_unemployment_weight * unemployment_gap
```

If you change `normal_rate`, mortgage rates are affected via `mortgage_spread` (line 413):
```julia
function get_mortgage_rate(fed::FederalReserve, params::FedParams)
    return fed.fed_funds_rate + params.mortgage_spread
end
```

But there's no automatic propagation - each dependent calculation must explicitly use the params.

### 4.3 Time-Varying Parameters

**Current:** Only `investment_tax_rate` uses a schedule. Implementation in `government.jl`:

```julia
const INVESTMENT_TAX_SCHEDULE = [
    (1986, 0.20),
    (1987, 0.28),
    # ...
]

function get_investment_tax_rate(sim_step::Int)
    sim_year = 1986 + (sim_step - 1) ÷ 12
    # Walk schedule in reverse
    # ...
end
```

**What's missing:** The YAML `schedule` field for `tax_brackets`, `tax_rates` is unused. There's no framework for time-varying parameters - each one must be hardcoded.

---

## 5. Pain Points Map

| Pain Point | Details |
|------------|---------|
| **Adding param X** | Requires: (1) Julia struct field, (2) YAML metadata, (3) validation entry, (4) preset update = 3-4 files |
| **Time-varying params** | Handled by: hardcoded `const` schedules in `government.jl`; YAML `schedule` field ignored |
| **Validation** | Happens at: load time via `_validate_runtime_param_map!()`; limited to scalar ranges; no structural validation |
| **Drift risk** | Parameter docs in: YAML; runtime in: Julia structs; they can diverge |
| **Function call boilerplate** | `step!()` requires 24 separate param arguments; verbose and error-prone |
| **No schedule framework** | Each time-varying param needs custom implementation (only 1 exists: investment_tax_rate) |
| **YAML unused** | Rich metadata (descriptions, sources, tolerance, schedules) is documentation only |

---

## 6. Recommendations Summary

### High Priority

1. **Single source of truth:** Generate Julia code from YAML metadata, or use YAML directly at runtime
2. **Implement time-varying framework:** Create a system that reads `schedule` from YAML and interpolates at runtime
3. **Consolidate parameter passing:** Use a single `ParameterBundle` or named tuple instead of 24+ separate arguments

### Medium Priority

4. **Add structural validation:** Vector length matching, schedule consistency, cross-param constraints
5. **Remove drift risk:** Either use YAML at runtime or auto-generate YAML from Julia structs
6. **Simplify preset system:** Consider JSON/YAML presets instead of Julia code

### Lower Priority

7. **Document the override hierarchy** more explicitly in code
8. **Add parameter grouping/namespaces** to reduce flat structure in `parameters.yaml`
9. **Consider schema validation** for YAML files (JSON Schema or similar)

---

## Appendix: Key File References

| File | Purpose |
|------|---------|
| `config/param_metadata/*.yaml` | Parameter metadata (documentation) |
| `src/econsim/types/federal_reserve.jl` | FedParams, Fed runtime state |
| `src/econsim/types/fiscal_stimulus.jl` | StimulusParams, StimulusState |
| `src/econsim/types/economy.jl` | EconomyParams, Economy struct |
| `src/econsim/runtime_parameters.jl` | Merge logic, validation |
| `src/econsim/presets/real_us_economy.jl` | Default preset |
| `config/parameters.yaml` | Runtime overrides |
| `src/econsim/step.jl` | Simulation entry point |
| `src/econsim/types/government.jl` | Investment tax schedule (hardcoded) |
