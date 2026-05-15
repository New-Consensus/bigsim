# BigSim Architecture Proposals: Parameter System & Simulation Engine

**Date:** 2026-02-28  
**Purpose:** Concrete architecture proposals for BigSim's parameter and simulation system  
**Context:** Agent-based macroeconomic simulator, 376 parameters, goal: 20K → 130M households

---

## Executive Summary

This document proposes three concrete architectures for BigSim's parameter system and simulation engine. Each addresses the core problems identified in the audit:

1. **YAML metadata is dead code** — rich information (schedules, historical ranges, sources) not consumed at runtime
2. **Time-varying parameters are hardcoded** — only one exists (`investment_tax_rate`), no framework
3. **No single source of truth** — drift between YAML docs and Julia defaults
4. **25+ parameter structs as function arguments** — verbose, error-prone
5. **Scaling challenge** — 130M agents requires different memory layout than current design

---

## Design Requirements Recap

| Requirement | Implication |
|-------------|-------------|
| YAML as single source of truth | Code generated from YAML, or YAML parsed at runtime |
| Time-varying parameters | Schedule → runtime lookup framework with interpolation |
| Three data_kind types | Different validation and lifecycle for `range_empirical`, `timeseries`, `calibration` |
| Load-time validation | Range checks, cross-param constraints, structural validation |
| Scale to 130M agents | SoA (Struct of Arrays) or ECS, not AoS |
| AI-friendly code | Clean abstractions, obvious patterns, LLM ergonomics |

---

# Option A: Pure Julia (Optimized)

## Overview

Stay in Julia but fix the architecture. Use `Configurations.jl` for typed config, code generation from YAML, proper time-varying framework, and struct-of-arrays for agent memory.

## Parameter System Architecture

### Single Source of Truth: YAML + Code Generation

```
config/
├── param_metadata/           # 25 YAML files (source of truth)
│   ├── fed_params.yaml
│   ├── stimulus_params.yaml
│   └── ...
├── schemas/                 # Generated JSON Schema
│   └── param_schema.json
├── generated/              # Generated Julia code
│   ├── params_structs.jl   # @option structs
│   ├── validation.jl       # Range/constraint validators
│   └── time_varying.jl     # Schedule lookup functions
└── defaults/
    └── base.yaml           # Sensible defaults (can edit directly)
```

**Key insight:** The YAML files remain the source of truth. A build step generates Julia code:

```python
# build/generate_params.py (example)
import yaml
from jinja2 import Template

# Generate Configurations.jl structs
def generate_structs(yaml_dir, output_file):
    for yaml_file in yaml_dir.glob("*.yaml"):
        data = yaml.safe_load(yaml_file)
        # Generate @option struct
        template = Template("""
@option "{{ key }}" struct {{ struct_name }}
{% for param_name, param in parameters.items() %}
    {{ param_name }}::{{ julia_type(param.type) }} = {{ param.default }}
{% endfor %}
end
""")
```

### Generated Julia Code (Example)

```julia
# src/bigsim/generated/params_fed.jl
@option "fed" struct FedParams
    normal_rate::Float64 = 0.05
    rate_floor::Float64 = 0.0
    rate_ceiling::Float64 = 0.20
    rate_cut_unemployment_trigger::Float64 = 0.065
    taylor_inflation_weight::Float64 = 1.5
    taylor_unemployment_weight::Float64 = 0.5
    mortgage_spread::Float64 = 0.02
end

# src/bigsim/generated/params_stimulus.jl
@option "stimulus" struct StimulusParams
    ui_weeks::Int = 26
    ui_replacement_rate::Float64 = 0.43
    # Time-varying: uses schedule function
    tax_brackets::Vector{Float64} = get_tax_brackets(1986)
    tax_rates::Vector{Float64} = get_tax_rates(1986)
end
```

### Time-Varying Parameters Framework

```julia
# src/bigsim/time_varying.jl

"""
Schedule-based time-varying parameter.
Schedule is a Dict{Int, T} mapping year -> value.
"""
struct ScheduledParam{T}
    schedule::Dict{Int, T}
    interpolation::Symbol  # :step, :linear, :hold
end

# For tax brackets (discrete changes)
function get_tax_brackets(year::Int)
    schedule = Dict(
        1986 => [625.0, 2083.0, 4167.0],
        1993 => [1041.0, 3472.0, 6944.0],
        2001 => [1092.0, 3617.0, 7233.0],
        # ... more years
    )
    # Find most recent breakpoint <= year
    applicable_years = filter(y -> y <= year, keys(schedule))
    isempty(applicable_years) && return schedule[minimum(keys(schedule))]
    return schedule[maximum(applicable_years)]
end

# For Fed rate (interpolated)
struct InterpolatedParam
    schedule::Dict{Int, Float64}
    interpolation::Symbol
end

function (p::InterpolatedParam)(year::Int)
    # Find surrounding years and interpolate
    # ... implementation
end
```

### Validation Layer

```julia
# src/bigsim/validation.jl

# Generated from YAML historical_range and tolerance
const PARAM_RANGES = (
    fed = (
        normal_rate = (0.0, 0.20),
        rate_floor = (0.0, 0.10),
        rate_ceiling = (0.10, 0.50),
    ),
    stimulus = (
        ui_weeks = (26, 99),
        ui_replacement_rate = (0.30, 1.34),
    ),
    # ... all params
)

function validate_params(params::ModelParams)
    errors = String[]
    warnings = String[]
    
    # Range validation (from YAML historical_range)
    for (group_name, group) in pairs(params.groups)
        for (param_name, value) in pairs(group)
            range = get(PARAM_RANGES, group_name, NamedTuple()) |> p -> get(p, param_name, nothing)
            if range !== nothing
                if !in_bounds(value, range)
                    push!(errors, "$group_name.$param_name: $value outside range $range")
                end
                # Tolerance warning
                center = (range[1] + range[2]) / 2
                if abs(value - center) > range[2] - range[1]
                    push!(warnings, "$group_name.$param_name: value at edge of historical range")
                end
            end
        end
    end
    
    # Cross-param constraints
    if params.fed.rate_floor > params.fed.normal_rate
        push!(errors, "fed.rate_floor must be <= fed.normal_rate")
    end
    
    # Structural validation (vector lengths)
    if length(params.stimulus.tax_brackets) != length(params.stimulus.tax_rates)
        push!(errors, "tax_brackets and tax_rates must have same length")
    end
    
    return ValidationResult(errors, warnings)
end
```

### Presets/Scenarios

```yaml
# config/scenarios/us_economy_2020.yaml
name: "US Economy 2020 (COVID Shock)"
base_params: "config/defaults/base.yaml"

overrides:
  economy:
    n_households: 130_000_000
  fed:
    normal_rate: 0.02
  stimulus:
    enhanced_ui_enabled: true
    ui_weeks: 39
    ui_replacement_rate: 1.0

time_varying:
  - param: fed.normal_rate
    schedule:
      2020-03: 0.0
      2020-04: 0.0
      2022-03: 0.0025
      2023-02: 0.045
```

```julia
# Load scenario
scenario = from_dict(Scenario, YAML.load_file("config/scenarios/us_economy_2020.yaml"))
params = merge(default_params(), scenario.overrides)
```

### Adding a New Parameter

**Files touched: 1 (YAML only)**

1. Add to YAML (`config/param_metadata/fed_params.yaml`):
```yaml
new_parameter:
  type: Float64
  default: 0.05
  description: New parameter for something
  historical_range: [0.0, 0.10]
  tolerance: 0.01
  sources: [...]
```

2. Run code generator:
```bash
julia build/generate_params.jl
```

3. New parameter automatically appears in:
   - Generated struct (`FedParams.new_parameter`)
   - Validation rules (from `historical_range`)
   - Documentation (from `description`)

---

## Simulation Engine Architecture

### Agent Memory Layout: Struct of Arrays (SoA)

For 130M agents, AoS (Array of Structs) is memory-inefficient. Use SoA:

```julia
# src/bigsim/agents/household_arrays.jl

"""
Household agent data in Struct-of-Arrays layout.
Each field is a separate array for cache efficiency and SIMD.
"""
struct HouseholdAgents
    # Identity
    id::Vector{Int}
    
    # Employment
    employed::Vector{Bool}
    employer_id::Vector{Int}
    wage::Vector{Float64}
    reservation_wage::Vector{Float64}
    
    # Income & Wealth  
    labor_income::Vector{Float64}
    capital_income::Vector{Float64}
    total_income::Vector{Float64}
    wealth::Vector{Float64}
    
    # Consumption & Budget
    consumption::Vector{Float64}
    savings::Vector{Float64}
    mpc::Vector{Float64}  # marginal propensity to consume
    
    # Demographics
    age::Vector{Int}
    education::Vector{Int8}  # enum: 0=less_hs, 1=hs, 2=some_college, 3=college+
    num_children::Vector{Int8}
    
    # State flags
    is_homeowner::Vector{Bool}
    is_in_foreclosure::Vector{Bool}
    in_labor_force::Vector{Bool}
end

# Constructor creates arrays
function HouseholdAgents(n::Int)
    HouseholdAgents(
        Vector{Int}(1:n),
        falses(n),
        zeros(Int, n),
        zeros(Float64, n),
        zeros(Float64, n),
        zeros(Float64, n),
        zeros(Float64, n),
        zeros(Float64, n),
        zeros(Float64, n),
        zeros(Float64, n),
        zeros(Float64, n),
        zeros(Int, n),
        zeros(Int8, n),
        zeros(Int8, n),
        falses(n),
        falses(n),
        trues(n),  # assume in labor force initially
    )
end
```

### Parameter Flow to Agents

```julia
# src/bigsim/step.jl

"""
Simulation step: one month of economic activity.
"""
function step!(agents::HouseholdAgents, params::ModelParams, sim_year::Int)
    # Get time-varying params for this year
    fed_rate = get_fed_rate(params.fed, sim_year)
    tax_brackets = get_tax_brackets(params.stimulus, sim_year)
    tax_rates = get_tax_rates(params.stimulus, sim_year)
    
    # Process each agent (can be parallelized)
    @batch for i in each_index(agents)
        # Labor market
        labor_income_i = compute_labor_income(
            agents.wage[i],
            agents.employed[i],
            agents.hours_worked[i],
            tax_brackets, tax_rates
        )
        
        # Consumption decision
        agents.consumption[i] = compute_consumption(
            labor_income_i + agents.capital_income[i],
            agents.wealth[i],
            params.consumption.mpc_at_wealth[agents.wealth_quintile[i]]
        )
        
        # Update wealth
        agents.savings[i] = (labor_income_i + agents.capital_income[i]) - agents.consumption[i]
        agents.wealth[i] += agents.savings[i]
    end
end
```

### Parallelization Strategy

```julia
# Use Julia's threading with @batch from ThreadsX or manual

# Option 1: Multi-threaded with chunking
function step_parallel!(agents::HouseholdAgents, params, nthreads::Int)
    chunks = partition_indices(length(agents), nthreads)
    
    Threads.@threads for (start_idx, end_idx) in chunks
        @inbounds for i in start_idx:end_idx
            step_agent!(agents, params, i)
        end
    end
end

# Option 2: SIMD-friendly inner loops (use @simd)
function compute_consumption(income, wealth, mpc)
    @inbounds @simd begin
        target = mpc * income + params.consumption.wealth_effect * log1p(wealth)
        return clamp(target, 0, income + wealth)
    end
end

# Option 3: GPU with CUDA.jl (for 130M agents)
function step_gpu!(agents::CuDeviceArray, params::ModelParams)
    # Kernel launched on GPU
    idx = (blockIdx().x - 1) * blockDim().x + threadIdx().x
    @cuda
end
```

### Step Function

```julia
# src/bigsim/simulation.jl

struct SimulationState
    households::HouseholdAgents
    firms::FirmAgents
    banks::BankAgents
    params::ModelParams
    year::Int
    month::Int
end

function step!(state::SimulationState)
    @debug "Step $(state.year)-$(state.month)"
    
    # 1. Get time-varying parameters for current period
    time_params = get_time_varying_params(state.params, state.year, state.month)
    
    # 2. Labor market (households)
    labor_market_step!(state.households, state.firms, time_params)
    
    # 3. Production (firms)
    production_step!(state.firms, state.households, time_params)
    
    # 4. Financial intermediation (banks)
    banking_step!(state.banks, state.households, state.firms, time_params)
    
    # 5. Government (fiscal + monetary)
    government_step!(state, time_params)
    
    # 6. Aggregation for next-period decisions
    update_aggregates!(state)
    
    # Advance time
    state.month += 1
    if state.month > 12
        state.month = 1
        state.year += 1
    end
end
```

---

## Code Generation / Build Pipeline

### Build Steps

```bash
# 1. Validate YAML (before generation)
julia build/validate_yaml.jl

# 2. Generate Julia code from YAML
julia build/generate_params.jl
julia build/generate_validation.jl
julia build/generate_time_varying.jl

# 3. Run tests
julia --project test/runtests.jl

# 4. Build (precompile)
julia --project -O3 -jitmin=1 -e 'using BigSim; BigSim.compile()'

# 5. Run simulation
julia --project -O3 run.jl --scenario config/scenarios/us_economy_2020.yaml
```

### Testing

```julia
# test/param_validation.jl

@testset "Parameter Validation" begin
    # Test range validation
    params = load_params(bad_params_with_out_of_range)
    result = validate_params(params)
    @test !isempty(result.errors)
    @test contains(result.errors[1], "outside range")
    
    # Test cross-param constraints
    params = load_params(fed_floor_gt_normal)
    result = validate_params(params)
    @test contains(result.errors[1], "rate_floor must be <= normal_rate")
    
    # Test time-varying lookup
    brackets_1986 = get_tax_brackets(1986)
    brackets_1993 = get_tax_brackets(1993)
    @test brackets_1986 != brackets_1993
end

@testset "Simulation Invariants" begin
    # Test mass conservation
    state = initialize_simulation(1000)
    initial_wealth = sum(state.households.wealth)
    step!(state)
    # Should be conserved (no new money printed)
    @test sum(state.households.wealth) ≈ initial_wealth + sum(state.households.savings)
end
```

---

## File/Directory Structure

```
bigsim/
├── config/
│   ├── param_metadata/           # SOURCE OF TRUTH
│   │   ├── fed_params.yaml
│   │   ├── stimulus_params.yaml
│   │   └── ... (25 files)
│   ├── defaults/
│   │   └── base.yaml            # Sensible defaults
│   ├── scenarios/
│   │   ├── us_economy_2020.yaml
│   │   └── recession_scenario.yaml
│   └── validation_rules.yaml    # Cross-param constraints
│
├── src/
│   ├── bigsim/
│   │   ├── params/
│   │   │   ├── Mod.jl
│   │   │   └── param_groups.jl  # High-level param access
│   │   ├── agents/
│   │   │   ├── Mod.jl
│   │   │   ├── household_arrays.jl
│   │   │   ├── firm_arrays.jl
│   │   │   └── bank_arrays.jl
│   │   ├── simulation/
│   │   │   ├── Mod.jl
│   │   │   ├── state.jl
│   │   │   └── step.jl
│   │   ├── time_varying/
│   │   │   ├── Mod.jl
│   │   │   └── schedules.jl
│   │   ├── validation/
│   │   │   ├── Mod.jl
│   │   │   ├── ranges.jl
│   │   │   └── constraints.jl
│   │   └── BigSim.jl
│   │
│   └── bigsim_generated/        # AUTO-GENERATED
│       ├── params_structs.jl
│       ├── validation_ranges.jl
│       ├── time_varying_funcs.jl
│       └── docs_parameters.jl
│
├── build/
│   ├── generate_params.jl
│   ├── generate_validation.jl
│   ├── generate_time_varying.jl
│   └── validate_yaml.jl
│
├── test/
│   ├── runtests.jl
│   ├── param_validation.jl
│   ├── simulation_tests.jl
│   └── time_varying_tests.jl
│
├── run.jl
├── Project.toml
└── README.md
```

---

## Pros/Cons Analysis

| Aspect | Assessment |
|--------|------------|
| **Performance ceiling** | Good: Julia can match C++ for numerical code; SoA layout enables SIMD; potential GPU support |
| **Dev velocity (LLM)** | Good: Julia is LLM-friendly; code gen from YAML reduces boilerplate |
| **Ecosystem** | Excellent: Many scientific libraries (DifferentialEquations, Optim, DataFrames) |
| **Scaling to 130M** | Good with SoA + threading; GPU option for extreme scale |
| **Risk** | Low: Stays in familiar ecosystem; incremental migration from current state |
| **Time-varying framework** | Built into design (not hardcoded) |
| **Validation** | Comprehensive: load-time + structural + cross-param |

---

# Option B: Rust Core + YAML Config

## Overview

Use Rust for the simulation hot loop (memory safety + performance), with YAML configuration files parsed at startup. Code generated from YAML schema for type safety.

## Parameter System Architecture

### YAML as Runtime Configuration

```yaml
# config/simconfig.yaml
version: 1
name: "US Economy 2020"

# All parameters - validated at load
params:
  economy:
    n_households: 130_000_000
    n_firms: 6_000_000
    base_wage: 25.00
    base_productivity: 1.0
    
  fed:
    normal_rate: 0.05
    rate_floor: 0.0
    rate_ceiling: 0.20
    taylor_inflation_weight: 1.5
    taylor_unemployment_weight: 0.5
    
  stimulus:
    ui_weeks: 26
    ui_replacement_rate: 0.43
    tax_brackets: [625.0, 2083.0, 4167.0]
    tax_rates: [0.10, 0.22, 0.32, 0.37]

# Time-varying parameters
time_varying:
  - param: fed.normal_rate
    schedule:
      - year: 2020
        month: 3
        value: 0.0
      - year: 2022
        month: 3
        value: 0.0025
      
  - param: stimulus.tax_brackets
    schedule:
      - year: 1986
        value: [625.0, 2083.0, 4167.0]
      - year: 1993
        value: [1041.0, 3472.0, 6944.0]
```

### Generated Rust Structs

```rust
// src/generated/params.rs (from YAML schema)

// Use serde for deserialization
#[derive(Deserialize, Validate)]
pub struct SimConfig {
    pub version: u32,
    pub name: String,
    
    #[validate]
    pub params: Params,
    
    #[serde(default)]
    pub time_varying: Vec<TimeVaryingConfig>,
}

#[derive(Validate)]
pub struct Params {
    #[validate]
    pub economy: EconomyParams,
    
    #[validate]
    pub fed: FedParams,
    
    #[validate]
    pub stimulus: StimulusParams,
    // ... 22 more groups
}

#[derive(Validate)]
pub struct FedParams {
    #[validate(range(min = 0.0, max = 0.20))]
    pub normal_rate: f64,
    
    #[validate(range(min = 0.0, max = 0.10))]
    pub rate_floor: f64,
    
    #[validate(range(min = 0.10, max = 0.50))]
    pub rate_ceiling: f64,
    
    pub taylor_inflation_weight: f64,
    pub taylor_unemployment_weight: f64,
}

#[derive(Validate)]
pub struct StimulusParams {
    #[validate(range(min = 26, max = 99))]
    pub ui_weeks: u32,
    
    #[validate(range(min = 0.30, max = 1.34))]
    pub ui_replacement_rate: f64,
    
    pub tax_brackets: Vec<f64>,
    pub tax_rates: Vec<f64>,
}

// Cross-param validation via custom validator
impl Validate for FedParams {
    fn validate(&self) -> Result<(), ValidationError> {
        if self.rate_floor > self.normal_rate {
            return Err(ValidationError::new("rate_floor must be <= normal_rate"));
        }
        Ok(())
    }
}
```

### Time-Varying Parameter System

```rust
// src/runtime/time_varying.rs

pub struct TimeVaryingParams {
    schedules: HashMap<String, Vec<ScheduleEntry>>,
    interpolation: HashMap<String, Interpolation>,
}

#[derive(Clone)]
pub struct ScheduleEntry {
    pub year: i32,
    pub month: Option<u32>,  // None = annual
    pub value: serde_json::Value,
}

#[derive(Clone, Copy)]
pub enum Interpolation {
    Step,    // Hold previous value until next entry
    Linear,  // Interpolate between entries
    Hold,    // Use value at start of period
}

impl TimeVaryingParams {
    /// Get value at given year/month
    pub fn get<T: DeserializeOwned>(&self, param_path: &str, year: i32, month: u32) -> Option<T> {
        let schedule = self.schedules.get(param_path)?;
        
        // Find applicable entry (most recent <= target date)
        let entry = schedule.iter()
            .filter(|e| e.year < year || (e.year == year && e.month.unwrap_or(1) <= month))
            .max_by_key(|e| (e.year, e.month.unwrap_or(1)))?;
        
        // Deserialize value
        serde_json::from_value(entry.value.clone()).ok()
    }
}
```

### Validation Layer

```rust
// Uses validator crate for declarative validation

// Load and validate
let config: SimConfig = serde_yaml::from_str(&yaml_content)
    .map_err(|e| ConfigError::ParseError(e))?;

config.validate()
    .map_err(|e| ConfigError::ValidationError(e))?;

// Cross-param validation
validate_cross_params(&config.params)?;
```

### Adding a New Parameter

**Files touched: 1 (YAML only)**

1. Add to YAML:
```yaml
params:
  fed:
    new_param: 0.05  # auto-validated against generated range
```

2. Run generator (or use reflection at runtime):
```bash
cargo run --bin gen-schemas  # generates JSON schema for IDE support
```

3. Rust struct auto-generated (or use `serde_json::Value` for fully dynamic)

---

## Simulation Engine Architecture

### Agent Memory: SoA in Rust

```rust
// src/agents/household.rs

// Struct of Arrays for cache efficiency
pub struct HouseholdAgents {
    // Identity
    pub id: Vec<u32>,  // 32-bit for 130M
    
    // Employment (packed as bitvec for cache efficiency)
    pub employed: Vec<bool>,
    pub employer_id: Vec<u32>,
    
    // Income
    pub wage: Vec<f32>,  // f32 sufficient for most
    pub labor_income: Vec<f32>,
    pub capital_income: Vec<f32>,
    pub total_income: Vec<f32>,
    
    // Wealth
    pub wealth: Vec<f64>,  // f64 for precision
    
    // Consumption
    pub consumption: Vec<f64>,
    pub savings: Vec<f64>,
    
    // Demographics
    pub age: Vec<u8>,
    pub education: Vec<u8>,  // 0-3
    pub num_children: Vec<u8>,
    
    // State flags
    pub is_homeowner: Vec<bool>,
    pub in_foreclosure: Vec<bool>,
}

impl HouseholdAgents {
    pub fn new(n: usize) -> Self {
        Self {
            id: (0..n as u32).collect(),
            employed: vec![false; n],
            employer_id: vec![0; n],
            wage: vec![0.0; n],
            labor_income: vec![0.0; n],
            capital_income: vec![0.0; n],
            total_income: vec![0.0; n],
            wealth: vec![0.0; n],
            consumption: vec![0.0; n],
            savings: vec![0.0; n],
            age: vec![0; n],
            education: vec![0; n],
            num_children: vec![0; n],
            is_homeowner: vec![false; n],
            in_foreclosure: vec![false; n],
        }
    }
}
```

### Parallelization: Rayon + SIMD

```rust
// src/simulation/step.rs

use rayon::prelude::*;

pub fn step_households(agents: &mut HouseholdAgents, params: &Params, year: i32) {
    let n = agents.id.len();
    
    // Parallelize with Rayon
    agents.id.par_chunks(CHUNK_SIZE)
        .zip(agents.wage.par_chunks_mut())
        .zip(agents.wealth.par_chunks_mut())
        .for_each(|(id_chunk, (wage_chunk, wealth_chunk))| {
            for i in 0..id_chunk.len() {
                // Process agent - use SIMD where possible
                let income = compute_labor_income(
                    wage_chunk[i],
                    params.tax_brackets,
                    params.tax_rates,
                );
                
                let consumption = compute_consumption(
                    income,
                    wealth_chunk[i],
                    params.mpc,
                );
                
                // Update arrays
                // ... (in-place mutation safe because no aliasing)
            }
        });
}

// SIMD-friendly inner function
#[inline(always)]
fn compute_consumption(income: f64, wealth: f64, mpc: f64) -> f64 {
    let target = mpc * income + MPC_WEALTH_COEFF * wealth.ln_1p();
    target.clamp(0.0, income + wealth)
}
```

### Step Function

```rust
// src/simulation/simstate.rs

pub struct Simulation {
    pub households: HouseholdAgents,
    pub firms: FirmAgents,
    pub banks: BankAgents,
    pub params: Arc<Params>,
    pub time_varying: Arc<TimeVaryingParams>,
    pub year: i32,
    pub month: u32,
}

impl Simulation {
    pub fn step(&mut self) {
        let time_params = self.get_time_varying_params();
        
        // 1. Labor market
        labor_market::step(&mut self.households, &self.firms, &time_params);
        
        // 2. Production
        production::step(&mut self.firms, &self.households, &time_params);
        
        // 3. Banking
        banking::step(&mut self.banks, &self.households, &self.firms, &time_params);
        
        // 4. Government
        government::step(self, &time_params);
        
        // 5. Advance time
        self.month += 1;
        if self.month > 12 {
            self.month = 1;
            self.year += 1;
        }
    }
}
```

---

## Code Generation / Build Pipeline

### Build Steps

```bash
# 1. Generate Rust code from YAML schema
python build/gen_rust.py

# 2. Validate config files
cargo check --config validation

# 3. Build release
cargo build --release --features simd

# 4. Run
cargo run --release -- \
    --config config/simconfig.yaml \
    --output results/
```

### Testing

```rust
// tests/param_validation.rs

#[test]
fn test_fed_rate_range_validation() {
    let yaml = r#"
params:
  fed:
    normal_rate: 1.5  # Too high!
"#;
    let config: SimConfig = serde_yaml::from_str(yaml).unwrap();
    let result = config.validate();
    assert!(result.is_err());
}

#[test]
fn test_cross_param_constraint() {
    let yaml = r#"
params:
  fed:
    rate_floor: 0.05
    normal_rate: 0.03  # Less than floor!
"#;
    let config: SimConfig = serde_yaml::from_str(yaml).unwrap();
    let result = config.validate();
    assert!(result.is_err());
}
```

---

## File/Directory Structure

```
bigsim-rust/
├── Cargo.toml
├── config/
│   ├── simconfig.example.yaml
│   ├── defaults/
│   │   └── base.yaml
│   └── scenarios/
│       ├── us_economy_2020.yaml
│       └── recession.yaml
│
├── src/
│   ├── main.rs
│   ├── lib.rs
│   │
│   ├── config/
│   │   ├── mod.rs
│   │   ├── params.rs          # Generated from YAML
│   │   ├── time_varying.rs
│   │   └── validation.rs
│   │
│   ├── agents/
│   │   ├── mod.rs
│   │   ├── household.rs       # SoA layout
│   │   ├── firm.rs
│   │   └── bank.rs
│   │
│   ├── simulation/
│   │   ├── mod.rs
│   │   ├── state.rs
│   │   ├── step.rs
│   │   ├── labor_market.rs
│   │   ├── production.rs
│   │   ├── banking.rs
│   │   └── government.rs
│   │
│   └── utils/
│       ├── mod.rs
│       └── math.rs
│
├── build/
│   └── gen_rust.py           # YAML → Rust code gen
│
└── tests/
    ├── param_tests.rs
    └── simulation_tests.rs
```

---

## Pros/Cons Analysis

| Aspect | Assessment |
|--------|------------|
| **Performance ceiling** | Excellent: Rust matches C++ performance; memory safety without GC; can target WASM for browser |
| **Dev velocity (LLM)** | Moderate: Rust has steeper learning curve for LLM-generated code; borrow checker can be tricky |
| **Ecosystem** | Good: `rayon` (parallelism), `serde` (serialization), `anyhow` (errors), `validator` (validation) |
| **Scaling to 130M** | Excellent: Zero-cost abstractions, SoA layout, memory efficient |
| **Risk** | Medium-High: New language for team; steeper debugging curve; async/story integration needed |
| **Time-varying framework** | Built in (custom implementation) |
| **Validation** | Excellent: `validator` crate + custom cross-param |

---

# Option C: C++ Core + Python/Julia Orchestration

## Overview

Use C++ for the simulation hot loop (battle-tested performance), with Python for configuration, analysis, and visualization. Julia can optionally be used for the orchestration layer. This is the common pattern in climate models (CESM, WRF).

## Parameter System Architecture

### Python/YAML Configuration

```python
# config/simconfig.yaml
name: "US Economy 2020"
version: 1

# Parameters as YAML (loaded by Python)
params:
  economy:
    n_households: 130_000_000
    n_firms: 6_000_000
    base_wage: 25.0
    
  fed:
    normal_rate: 0.05
    rate_floor: 0.0
    rate_ceiling: 0.20
    
  stimulus:
    ui_weeks: 26
    ui_replacement_rate: 0.43

# Time-varying parameters
time_varying:
  fed_normal_rate:
    schedule:
      - year: 2020
        month: 3
        value: 0.0
      - year: 2022
        month: 3
        value: 0.0025
    interpolation: step
    
  tax_brackets:
    schedule:
      - year: 1986
        value: [625.0, 2083.0, 4167.0]
      - year: 1993
        value: [1041.0, 3472.0, 6944.0]
    interpolation: step
```

### Python Validation & Parameter Management

```python
# bigsim/config/loader.py

import yaml
from pydantic import BaseModel, Field, validator
from typing import List, Optional

class FedParams(BaseModel):
    normal_rate: float = Field(..., ge=0.0, le=0.20)
    rate_floor: float = Field(..., ge=0.0, le=0.10)
    rate_ceiling: float = Field(..., ge=0.10, le=0.50)
    taylor_inflation_weight: float = 1.5
    taylor_unemployment_weight: float = 0.5
    
    @validator('rate_floor')
    def floor_not_greater_than_normal(cls, v, values):
        if 'normal_rate' in values and v > values['normal_rate']:
            raise ValueError('rate_floor must be <= normal_rate')
        return v

class StimulusParams(BaseModel):
    ui_weeks: int = Field(26, ge=26, le=99)
    ui_replacement_rate: float = Field(0.43, ge=0.30, le=1.34)
    tax_brackets: List[float]
    tax_rates: List[float]
    
    @validator('tax_rates')
    def rates_match_brackets(cls, v, values):
        if 'tax_brackets' in values and len(v) != len(values['tax_brackets']):
            raise ValueError('tax_brackets and tax_rates must have same length')
        return v

class SimConfig(BaseModel):
    name: str
    version: int = 1
    params: FedParams  # + all other param groups
    
def load_config(path: str) -> SimConfig:
    with open(path) as f:
        data = yaml.safe_load(f)
    return SimConfig(**data)
```

### Time-Varying Parameters in Python

```python
# bigsim/config/time_varying.py

from dataclasses import dataclass
from typing import Dict, List, Any, Optional

@dataclass
class ScheduleEntry:
    year: int
    month: Optional[int] = None
    value: Any = None

class TimeVaryingParam:
    def __init__(self, schedule: List[ScheduleEntry], interpolation: str = 'step'):
        self.schedule = sorted(schedule, key=lambda e: (e.year, e.month or 0))
        self.interpolation = interpolation
    
    def get(self, year: int, month: int = 1) -> Any:
        # Find most recent entry <= target date
        for entry in reversed(self.schedule):
            if entry.year            if entry.year < year or (entry.year == year and (entry.month or 1) <= month):
                return entry.value
        raise ValueError(f"No schedule entry before {year}-{month}")

# Load time-varying config
def load_time_varying(config_data: dict) -> Dict[str, TimeVaryingParam]:
    result = {}
    for name, config in config_data.get('time_varying', {}).items():
        schedule = [ScheduleEntry(**entry) for entry in config['schedule']]
        result[name] = TimeVaryingParam(schedule, config.get('interpolation', 'step'))
    return result
```

### Serialization to C++

```python
# bigsim/config/export.py

import json
import numpy as np

def export_params_for_cpp(config: SimConfig, output_dir: str):
    """Export validated parameters as JSON for C++ to load."""
    
    # Flatten nested params to dot-notation
    flat_params = {}
    
    # Economy
    flat_params['economy.n_households'] = config.params.economy.n_households
    flat_params['economy.n_firms'] = config.params.economy.n_firms
    flat_params['economy.base_wage'] = config.params.economy.base_wage
    
    # Fed
    flat_params['fed.normal_rate'] = config.params.fed.normal_rate
    flat_params['fed.rate_floor'] = config.params.fed.rate_floor
    
    # ... etc
    
    with open(f"{output_dir}/params.json", 'w') as f:
        json.dump(flat_params, f, indent=2)
    
    # Export time-varying as binary for fast loading
    # ... (optional optimization)
```

---

## Simulation Engine Architecture

### C++ Agent Memory: SoA

```cpp
// include/bigsim/agents/household.h

#pragma once

#include <vector>
#include <cstdint>

namespace bigsim {
namespace agents {

// Struct of Arrays for 130M+ agents
struct HouseholdAgents {
    // Identity
    std::vector<uint32_t> id;
    
    // Employment
    std::vector<bool> employed;
    std::vector<uint32_t> employer_id;
    
    // Income
    std::vector<float> wage;
    std::vector<float> labor_income;
    std::vector<float> capital_income;
    std::vector<float> total_income;
    
    // Wealth (f64 for precision)
    std::vector<double> wealth;
    
    // Consumption
    std::vector<double> consumption;
    std::vector<double> savings;
    
    // Demographics
    std::vector<uint8_t> age;
    std::vector<uint8_t> education;  // 0-3
    std::vector<uint8_t> num_children;
    
    // State flags (packed)
    std::vector<bool> is_homeowner;
    std::vector<bool> in_foreclosure;
    
    HouseholdAgents(size_t n) 
        : id(n)
        , employed(n, false)
        , employer_id(n, 0)
        , wage(n, 0.0f)
        , labor_income(n, 0.0f)
        , capital_income(n, 0.0f)
        , total_income(n, 0.0f)
        , wealth(n, 0.0)
        , consumption(n, 0.0)
        , savings(n, 0.0)
        , age(n, 0)
        , education(n, 0)
        , num_children(n, 0)
        , is_homeowner(n, false)
        , in_foreclosure(n, false)
    {
        // Initialize IDs
        for (size_t i = 0; i < n; i++) id[i] = i;
    }
};

}  // namespace agents
}  // namespace bigsim
```

### C++ Step Function

```cpp
// src/simulation/step.cpp

#include "bigsim/agents/household.h"
#include "bigsim/params.h"
#include <omp.h>

namespace bigsim {
namespace simulation {

void step_households(agents::HouseholdAgents& agents, 
                     const Params& params,
                     int year) {
    #pragma omp parallel for schedule(static)
    for (size_t i = 0; i < agents.id.size(); i++) {
        // Labor income
        float labor_inc = compute_labor_income(
            agents.wage[i],
            agents.employed[i],
            params.tax_brackets,
            params.tax_rates
        );
        
        // Consumption
        double cons = compute_consumption(
            labor_inc + agents.capital_income[i],
            agents.wealth[i],
            params.mpc
        );
        
        // Update state
        agents.consumption[i] = cons;
        agents.savings[i] = (labor_inc + agents.capital_income[i]) - cons;
        agents.wealth[i] += agents.savings[i];
    }
}

}  // namespace simulation
}  // namespace bigsim
```

### Python Orchestration

```python
# run_simulation.py

import subprocess
import json
from pathlib import Path
from bigsim.config import load_config, export_params_for_cpp

def run_simulation(config_path: str, years: int, output_dir: str):
    # 1. Load and validate config
    config = load_config(config_path)
    print(f"Loaded config: {config.name}")
    
    # 2. Export to C++ format
    export_params_for_cpp(config, output_dir)
    
    # 3. Run C++ simulation
    result = subprocess.run([
        './build/bigsim',
        '--params', f'{output_dir}/params.json',
        '--years', str(years),
        '--output', f'{output_dir}/results.bin',
    ], capture_output=True, text=True)
    
    if result.returncode != 0:
        print(f"Error: {result.stderr}")
        return
    
    # 4. Load and analyze results
    results = np.fromfile(f'{output_dir}/results.bin')
    return analyze_results(results)
```

---

## Code Generation / Build Pipeline

### Build Steps

```bash
# 1. Validate YAML in Python
python -m bigsim.config.validate config/simconfig.yaml

# 2. Export params to JSON
python -m bigsim.config.export config/simconfig.yaml --output build/params.json

# 3. Build C++ (with OpenMP for parallelism)
mkdir -p build && cd build
cmake .. -DCMAKE_BUILD_TYPE=Release -DENABLE_OPENMP=ON
make -j$(nproc)

# 4. Run
./build/bigsim --params build/params.json --years 50 --output output/

# 5. Analyze in Python
python analysis/plots.py output/
```

### Testing

```python
# tests/test_params.py

import pytest
from bigsim.config import load_config

def test_valid_config():
    config = load_config('config/valid.yaml')
    assert config.params.fed.normal_rate == 0.05
    assert config.params.stimulus.ui_weeks == 26

def test_invalid_range():
    with pytest.raises(ValidationError):
        load_config('config/invalid_rate.yaml')

def test_cross_param_constraint():
    with pytest.raises(ValidationError):
        load_config('config/fed_floor_gt_normal.yaml')
```

---

## File/Directory Structure

```
bigsim-cpp/
├── config/
│   ├── simconfig.yaml
│   ├── defaults/
│   │   └── base.yaml
│   └── scenarios/
│       ├── us_economy_2020.yaml
│       └── recession.yaml
│
├── bigsim/                      # Python package
│   ├── __init__.py
│   ├── config/
│   │   ├── __init__.py
│   │   ├── loader.py           # Pydantic validation
│   │   ├── time_varying.py
│   │   └── export.py           # Export to JSON
│   ├── analysis/
│   │   ├── __init__.py
│   │   └── plots.py
│   └── run.py
│
├── include/
│   └── bigsim/
│       ├── agents/
│       │   └── household.h
│       ├── params.h
│       └── simulation.h
│
├── src/
│   ├── main.cpp
│   ├── simulation/
│   │   ├── step.cpp
│   │   ├── labor_market.cpp
│   │   └── ...
│   └── agents/
│       └── household.cpp
│
├── build/
│   ├── params.json
│   └── results.bin
│
├── test/
│   ├── test_params.py
│   └── test_simulation.py
│
├── CMakeLists.txt
└── README.md
```

---

## Pros/Cons Analysis

| Aspect | Assessment |
|--------|------------|
| **Performance ceiling** | Excellent: C++ is battle-tested; direct memory control; OpenMP/SIMD |
| **Dev velocity (LLM)** | Good: Python for orchestration is LLM-friendly; C++ boilerplate is manageable |
| **Ecosystem** | Excellent: Python (pandas, matplotlib), C++ (Eigen, OpenMP), Julia optional |
| **Scaling to 130M** | Excellent: C++ memory efficiency; explicit control over layout |
| **Risk** | Low-Medium: Proven pattern (climate models use this); two-language complexity |
| **Time-varying framework** | Python side handles it; C++ receives current values |
| **Validation** | Excellent: Pydantic + custom validators |

---

# Summary Comparison

| Aspect | Option A: Julia | Option B: Rust | Option C: C++/Python |
|--------|----------------|----------------|---------------------|
| **Performance** | Good | Excellent | Excellent |
| **Dev velocity (LLM)** | Good | Moderate | Good |
| **Risk** | Low | Medium-High | Low-Medium |
| **Ecosystem** | Scientific | Systems | Best of both |
| **Scaling** | Good + GPU option | Excellent | Excellent |
| **Time-varying** | Built-in | Built-in | Python handles |
| **Validation** | Comprehensive | Excellent | Excellent |
| **Learning curve** | Low | High | Medium |

## Recommendation

- **Option A (Julia)**: Best for staying in ecosystem, moderate performance needs, team already knows Julia
- **Option B (Rust)**: Best for maximum performance, memory-constrained scenarios, willingness to invest in new tooling
- **Option C (C++/Python)**: Best for proven scalability, need for best-in-class visualization/analysis, team comfortable with Python

For 130M agent scale with AI-maintained code, **Option A** provides the best balance of developer ergonomics and performance. Option C is the safest bet if maximum performance is critical and the team is comfortable with multi-language workflows.
