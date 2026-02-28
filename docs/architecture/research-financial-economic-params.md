# Parameter Management in Financial and Economic Simulation Frameworks

**Research for BigSim Architecture Redesign**  
*Julia-based Agent-Based Macroeconomic Simulator (376+ parameters, 25 groups)*

---

## Executive Summary

This document surveys parameter management practices across DSGE frameworks, agent-based modeling (ABM) platforms, and quantitative finance libraries. The findings inform architecture decisions for BigSim, specifically around:
- Separating observed data from calibrated parameters from tuning knobs
- Time-varying parameter handling
- Parameter validation and bounds checking
- Sensitivity analysis and parameter sweeps
- Audit trails and provenance tracking

---

## 1. DSGE Frameworks

### 1.1 Dynare

Dynare is the de facto standard for DSGE modeling, using `.mod` files with a declarative block structure.

#### Parameter Definition Architecture

```
// Standard Dynare .mod file structure
parameters beta, alpha, rho, sigma;
beta = 0.99;           // Direct calibration
alpha = 0.36;
rho = 0.8;             // AR(1) coefficient
sigma = 2.0;           // Risk aversion

// Derived parameters
A = 1 - alpha*beta;    // Computed from calibrated values

model;
  // Equations using parameters
  c = (1 - alpha)*y;
end;
```

**Key Patterns:**
- **Declarative blocks**: `parameters`, `varexo`, `var` define the model structure
- **Direct assignment**: Simple values or expressions from other parameters
- **Estimated params**: Bayesian estimation via `estimated_params` block with priors

#### Prior/Posterior Management

```matlab
estimated_params;
    beta,  beta_pdf, 0.99, 0.01;    // name, prior type, mean, std
    alpha, beta_pdf, 0.35, 0.05;
    rho,   normal_pdf, 0.5, 0.2;
end;

estimation(datafile=data, mh_replic=10000);
```

**Bayesian Workflow:**
1. Specify prior distributions (Beta, Normal, Gamma, etc.)
2. Likelihood computed via Kalman filter on linearized state-space
3. Metropolis-Hastings MCMC samples posterior
4. Output: posterior means, credible intervals, convergence diagnostics

#### Steady-State vs Dynamic Parameters

```
parameters;
  // Steady-state calibration targets
  k_ss = 10.5;    // Capital stock target
  i_y_ss = 0.25;  // Investment-to-GDP ratio
  
  // Dynamic parameters (affect transitions)
  rho_a = 0.9;   // Technology shock persistence
  sigma_a = 0.5; // Technology shock std
end;
```

**Pattern**: Steady-state params calibrated to match long-run moments; dynamic params set based on empirical autocorrelation/standard deviations of shocks.

---

### 1.2 IRIS Toolbox (MATLAB)

IRIS uses an object-oriented approach with @Model objects.

#### Parameter Assignment

```matlab
% Load model from .model file
m = model('my_dsge.model');

% Create parameter struct
P.alpha = 0.36;
P.beta = 0.99;
P.rho = 0.8;

% Assign to model object
m = assign(m, P);

% Solve model (computes steady-state)
m = solve(m);
```

#### Global Configuration

```matlab
% irisuserconfig.m - customize global settings
function c = irisuserconfig(c)
    c.estimation.tolerance = 1e-6;
    c.solver.maxIterations = 500;
    c.solver.algorithm = 'newton';
end
```

**Architecture:**
```
+-------------------------------------+
|     IRIS Model Object (@Model)      |
+-------------------------------------+
|  + Parameters (assigned via struct) |
|  + Variables (endo/exo)             |
|  + Equations                        |
|  + Steady-state (computed)          |
|  + State-space form (solved)        |
+-------------------------------------+
```

---

### 1.3 RISE Toolbox (Regime-Switching DSGE)

RISE handles nonlinear regime-switching models with rational expectations.

#### Regime-Specific Parameters

```matlab
% Model file (.rs) defines regime-specific params
parameters
    rs beta = 0.99 0.95  ;   % Discount factor in regimes 1,2
    rs rho = 0.8 0.6      ;   % Persistence in each regime
end;

% Driver script
rise = rise_model('nk.rs');
rise = set(rise, 'parameters', [0.99, 0.95, 0.8, 0.6]);
rise = solve(rise);
```

**Key Feature**: Parameters can vary by regime, enabling analysis of policy changes across economic regimes.

---

## 2. Agent-Based Model Frameworks

### 2.1 Mesa (Python)

Mesa provides a BatchRunner for parameter sweeps and dictionary-based configuration.

#### Parameter Definition

```python
from mesa import Model
from mesa.datacollection import DataCollector

class SchellingModel(Model):
    def __init__(self, density=0.8, minor_pct=0.2, width=50, height=50):
        self.density = density
        self.minor_pct = minor_pct
        # Agent creation uses parameters
        self.schedule = RandomActivation(self)
        # ... setup grid, agents
```

#### Parameter Sweeps (BatchRunner)

```python
from mesa.batchrunner import BatchRunner

parameter_ranges = {
    'density': [0.4, 0.5, 0.6, 0.7, 0.8],
    'minor_pct': [0.2, 0.3, 0.4],
    'width': [20, 50],
    'height': [20, 50]
}

batch_run = BatchRunner(
    SchellingModel,
    parameter_ranges,
    iterations=5,
    model_reporters={"happy_agents": lambda m: count_happy(m)}
)

batch_run.run_all()
```

**Architecture:**
```
+------------------------------------------+
|              BatchRunner                  |
+------------------------------------------+
|  + parameter_ranges: dict of lists      |
|  + iterations: N per combination         |
|  + model_reporters: output functions     |
|  + DataCollector per model instance      |
+------------------------------------------+
```

---

### 2.2 AgentPy

AgentPy uses a special parameter dictionary with automatic default selection.

#### Parameter Configuration

```python
import agentpy as ap

parameters = {
    'agents': 100,
    'steps': 100,
    'seed': 42,
    'density': ap.Range(0.3, 0.8),    # Random selection from range
    'network': ap.Values('random', 'small-world'),  # One of values
    'my_param': 42,                    # Custom parameter
}

class MyModel(ap.Model):
    def setup(self):
        self.agents = ap.AgentList(self, self.p.agents, MyAgent)
    
    def step(self):
        pass

# Run
model = MyModel(parameters)
results = model.run()
```

**Special Parameter Types:**
- `ap.Range(min, max)`: Random float in range
- `ap.IntRange(min, max)`: Random integer in range
- `ap.Values(*values)`: Random selection from options

---

### 2.3 Agents.jl (Julia)

Agents.jl provides a StandardABM constructor with explicit properties dict.

#### Parameter Configuration

```julia
using Agents

@agent SchellingAgent GridAgent{2} <: AbstractAgent
    mood::Bool
    group::Int
end

# Model properties (parameters)
properties = Dict(
    :density => 0.8,
    :minor_ratio => 0.2,
    :threshold => 0.5
)

# Create ABM
model = StandardABM(
    SchellingAgent,
    space,
    properties;
    agent_step! = schelling_agent_step,
    model_step! = schelling_model_step
)

# Add agents with parameters
add_agent!((1,1), model, false, 1)  # pos, model, mood, group
```

#### Parameter Access

```julia
function schelling_agent_step!(agent, model)
    # Access model parameters
    threshold = model.properties[:threshold]
    # Agent also has access to model.p in v6+
end
```

---

### 2.4 FLAMEGPU (GPU-Accelerated ABM)

FLAMEGPU uses XML/JSON configuration files and environment descriptions.

#### Configuration Files

```xml
<!-- environment.xml -->
<environment>
    <variable name="STEPS" type="int">1000</variable>
    <variable name="DENSITY" type="double">0.7</variable>
    <constant name="AGENT_COUNT">10000</constant>
</environment>
```

#### Code-Based Configuration

```cpp
// C++ configuration
SimulationConfig config;
config.steps = 1000;
config.inputFile = "initial_states.xml";

CUDAEnvironment env;
env.addVariable<int>("STEPS", config.steps);
env.addVariable<double>("DENSITY", config.density);

CUDAConfig cudaCfg;
cudaCfg.deviceId = 0;
```

**Priority Order:**
1. Code defaults
2. XML file values (override defaults)
3. Runtime values (override XML)

---

## 3. Quantitative Finance

### 3.1 QuantLib

QuantLib distinguishes **market data** (observed) from **model parameters** (calibrated).

#### Market Data vs Parameters Architecture

```
+-----------------------------------------------------------+
|            QuantLib Calibration Pipeline                 |
+-----------------------------------------------------------+
|  MARKET DATA          CALIBRATION          MODEL        |
|  ++++++++++++++       ++++++++++++++        ++++++++     |
|  + Swaption vols     + Calibration  +----> +Hull-White+ |
|  + Cap/Floor vols    +   Helper    +      +   Model  + |
|  + Swap rates        +             +      +           + |
|  + Forward rates     + + VolQuote  +      + Params:  + |
|                      + + Swaption  +      +  a (mean + |
|                      + + Cap       +      +    rever)+ |
|                      ++++++++++++++      +  sigma    + |
|                                           ++++++++++++  |
+-----------------------------------------------------------+
```

#### Calibration Example (Hull-White)

```python
import QuantLib as ql

# 1. Market Data Setup
market_data = ql.SimpleQuote(0.02)  # Observed rate
vol_handle = ql.QuoteHandle(ql.SimpleQuote(0.005))

# 2. Calibration Helpers (instruments)
helpers = []
for strike, maturity in swaption_specs:
    helper = ql.SwaptionHelper(
        maturity, fixedLegTenor,
        ql.SwaptionVolStructureHandle(vol_handle),
        ql.BlackIborEngine(model)
    )
    helpers.append(helper)

# 3. Calibrate Model
model = ql.HullWhite(term_structure)
model.calibrate(helpers, optimization_method, 
                Closure(QuantLib.CalibrationHelper.CalibrationError))

# 4. Extract calibrated parameters
a = model.params()[0]    # Mean reversion
sigma = model.params()[1]  # Volatility
```

#### Key Distinctions

| Category | Description | Examples |
|----------|-------------|----------|
| **Market Data** | Observed, directly from market | Swaption vols, swap rates |
| **Calibration Helpers** | Instruments used to calibrate | SwaptionHelper, CapHelper |
| **Model Parameters** | Calibrated to match market | a (mean reversion), sigma (vol) |
| **Derived Quantities** | Computed from model | Option prices, Greeks |

---

## 4. Economic Data Pipelines

### 4.1 FRED API Integration

FRED provides the primary data source for US macroeconomic calibration.

#### Basic Pipeline

```python
from fredapi import Fred
import pandas as pd

fred = Fred(api_key='YOUR_API_KEY')

# Define macro series for calibration
series_ids = {
    'GDP': 'GDP',           # Real GDP
    'GDP_DEF': 'GDPDEF',    # GDP Deflator
    'CPI': 'CPIAUCSL',      # CPI
    'UNRATE': 'UNRATE',     # Unemployment
    'FEDFUNDS': 'FEDFUNDS', # Federal Funds Rate
    'PCE': 'PCEPI',         # PCE Inflation
}

# Fetch data
data = pd.DataFrame()
for name, sid in series_ids.items():
    data[name] = fred.get_series(
        sid, 
        observation_start='1950-01-01',
        units='pc1'  # Percent change
    )

data = data.dropna()
data.to_csv('macro_calibration_data.csv')
```

#### Calibration Moments from Data

```python
# Compute moments for calibration
moments = {
    'gdp_growth_mean': data['GDP'].pct_change(4).mean(),
    'gdp_growth_std': data['GDP'].pct_change(4).std(),
    'inflation_mean': data['CPI'].pct_change(12).mean(),
    'inflation_std': data['CPI'].pct_change(12).std(),
    'unemployment_mean': data['UNRATE'].mean(),
    'unemployment_std': data['UNRATE'].std(),
    'fedfunds_mean': data['FEDFUNDS'].mean(),
}
```

---

## 5. Key Architectural Patterns

### 5.1 Parameter Categories

Across all frameworks, parameters fall into three categories:

```
+----------------------------------------------------------------+
|                 PARAMETER TAXONOMY                              |
+----------------------------------------------------------------+
|                                                                |
|  OBSERVED DATA          CALIBRATED PARAMS        TUNING KNOBS |
|  +++++++++++++++        +++++++++++++++++++      +++++++++++  |
|  + Market quotes        + Fitted to data          + Sensitivity|
|  + Time series          + Match moments           + User prefs|
|  + Initial conditions  + Estimated               + Experimen-|
|                          (Bayesian)                 tal         |
|                                                                |
|  Examples:            Examples:              Examples:        |
|  + Swaption vols      + alpha (capital share) + + Grid size   |
|  + GDP growth         + beta (discount)       + + Max iters   |
|  + Fed funds          + rho (persistence)     + + Seed        |
|                                                                |
|  Source: External     Source: Calibration     Source: Internal|
|  Update: Real-time    Update: Periodic         Update: As needed|
+----------------------------------------------------------------+
```

### 5.2 Time-Varying Parameters

Common patterns for time-varying parameters (e.g., Fed funds rate):

#### Random Walk Parameters (TVP-VAR approach)

```python
# For each time t
params[t] = params[t-1] + innovation
params[t] ~ Normal(params[t-1], sigma)
```

#### Schedule-Based Parameters

```python
# Policy rule coefficients that change at known dates
fedfunds_schedule = {
    '1980-01-01': {'rho': 0.8, 'phi_pi': 0.5, 'phi_y': 0.5},
    '1990-01-01': {'rho': 0.85, 'phi_pi': 1.5, 'phi_y': 0.5},
    '2012-01-01': {'rho': 0.9, 'phi_pi': 2.0, 'phi_y': 0.5},
}

def get_params(date):
    for cutoff in fedfunds_schedule:
        if date >= cutoff:
            current = fedfunds_schedule[cutoff]
    return current
```

### 5.3 Validation Patterns

| Pattern | Description | Implementation |
|---------|-------------|----------------|
| **Bounds checking** | Ensure params in economic plausible range | assert 0 < alpha < 1 |
| **Moment matching** | Simulated moments = data moments | Compare std dev, means |
| **Steady-state validity** | Model has valid equilibrium | Numerical solver check |
| **Identification** | Parameters uniquely determined | Singular value decomposition |

### 5.4 Sensitivity Analysis

#### One-Way Sweep

```python
# Vary one parameter, hold others fixed
base_params = {'alpha': 0.36, 'beta': 0.99, 'rho': 0.8}
alpha_range = [0.30, 0.33, 0.36, 0.39, 0.42]

results = []
for alpha in alpha_range:
    params = {**base_params, 'alpha': alpha}
    output = run_simulation(params)
    results.append({'alpha': alpha, 'output': output})
```

#### Multi-Parameter Sweep (Full Factorial)

```python
from itertools import product

param_ranges = {
    'alpha': [0.30, 0.36, 0.42],
    'beta': [0.95, 0.99],
    'rho': [0.7, 0.8, 0.9],
}

combinations = list(product(*param_ranges.values()))
# 3 x 2 x 3 = 18 runs
```

#### Sobol Variance-Based Sensitivity

```python
# Requires SALib library
from SALib.analyze import sobol

problem = {
    'num_vars': 3,
    'names': ['alpha', 'beta', 'rho'],
    'bounds': [[0.3, 0.45], [0.95, 0.99], [0.7, 0.95]]
}

# Generate Sobol samples
X = sobol_sample(problem, 1024, calc_second_order=True)

# Run model for each sample
Y = [run_model(x) for x in X]

# Analyze sensitivity indices
S = sobol.analyze(problem, Y, print_to_console=True)
# Output: S1 (first-order), ST (total-order) indices
```

### 5.5 Audit Trail and Provenance

```python
@dataclass
class ParameterSnapshot:
    timestamp: datetime
    user: str
    param_name: str
    old_value: float
    new_value: float
    reason: str
    commit_hash: str

# Usage logging
def update_param(name, value, reason):
    old = params.get(name)
    snapshot = ParameterSnapshot(
        timestamp=datetime.now(),
        user=getpass.getuser(),
        param_name=name,
        old_value=old,
        new_value=value,
        reason=reason,
        commit_hash=git_sha()
    )
    audit_log.append(snapshot)
    params[name] = value
```

---

## 6. Recommendations for BigSim

Based on this research, here are architectural recommendations for BigSim:

### 6.1 Parameter Taxonomy Implementation

```julia
# Proposed BigSim parameter structure
abstract type AbstractParameter end

struct ObservedData <: AbstractParameter
    name::Symbol
    source::String          # e.g., "FRED:GDP"
    value::Vector{Float64}  # Time series
    last_updated::DateTime
end

struct CalibratedParam <: AbstractParameter
    name::Symbol
    value::Float64
    bounds::Tuple{Float64, Float64}
    calibration_method::Symbol  # :moment_matching, :bayesian, :fixed
    source_moments::Vector{Symbol}  # What data it matches
end

struct TuningKnob <: AbstractParameter
    name::Symbol
    value::Any               # Can be Int, Float, Symbol
    description::String
    default::Any
end
```

### 6.2 Configuration System

```julia
# Parameter groups (25 groups for 376+ params)
struct ParameterGroup
    name::Symbol
    description::String
    params::Dict{Symbol, AbstractParameter}
end

# Global parameter container
struct ModelParameters
    groups::Vector{ParameterGroup}
    metadata::Dict{Symbol, Any}
    
    function ModelParameters(config_path::String)
        # Load from YAML/JSON
        # Validate bounds
        # Initialize audit trail
    end
end
```

### 6.3 Time-Varying Parameters

```julia
struct TimeVaryingParameter
    name::Symbol
    schedule::Dict{Date, Float64}  # Or interpolation
    interpolation::Symbol  # :linear, :step, :spline
    
    function (tp::TimeVaryingParameter)(date::Date)
        # Return parameter value at date
    end
end
```

### 6.4 Validation Layer

```julia
function validate_params(params::ModelParameters)
    errors = []
    warnings = []
    
    for group in params.groups
        for (name, param) in group.params
            if param isa CalibratedParam
                if !in_bounds(param.value, param.bounds)
                    push!(errors, "$name outside bounds $(param.bounds)")
                end
            end
        end
    end
    
    # Check model solvability
    if !check_steady_state(params)
        push!(errors, "Model has no valid steady state")
    end
    
    return ValidationResult(errors, warnings)
end
```

### 6.5 Sensitivity Analysis Integration

```julia
function parameter_sweep(params::ModelParameters, 
                          sweep_params::Vector{Symbol};
                          method::Symbol=:one_way)
    if method == :one_way
        # Vary one at a time
    elseif method == :full_factorial
        # All combinations
    elseif method == :sobol
        # Variance-based sensitivity
    end
end
```

---

## 7. Sources

### DSGE Frameworks
- Dynare Manual: https://www.dynare.org/manual/
- IRIS Toolbox Documentation: https://iris-solutions-team.github.io/iris-reference/
- RISE Toolbox: https://github.com/jmaih/RISE_toolbox

### Agent-Based Models
- Mesa Documentation: https://mesa.readthedocs.io/
- AgentPy Documentation: https://agentpy.readthedocs.io/
- Agents.jl Documentation: https://juliadynamics.github.io/Agents.jl/
- FLAMEGPU Documentation: https://docs.flamegpu.com/

### Quantitative Finance
- QuantLib Documentation: https://www.quantlib.org/
- Implementing QuantLib: https://www.implementingquantlib.com/

### Economic Data
- FRED API: https://fred.stlouisfed.org/docs/api/fred/
- fredapi Python library: https://github.com/mortada/fredapi

### Sensitivity Analysis
- Pannell, D.J. (1997). "Sensitivity Analysis of Normative Economic Models"
- Saltelli, A. et al. (2008). "Global Sensitivity Analysis"

---

*Generated for BigSim Architecture Phase 2B*  
*Research Date: 2026-02-28*
