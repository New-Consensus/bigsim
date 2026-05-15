# Parameter Management in Scientific Simulation Frameworks

## Research Report for BigSim Architecture Redesign

**Purpose:** Inform the architecture of BigSim, a Julia-based agent-based macroeconomic simulator with 376+ parameters.

---

## Executive Summary

This report analyzes how major scientific simulation frameworks handle parameter management at scale. We examined four categories: climate models (CESM, WRF, GEOS-Chem), epidemiological models (Epiworld, ABM frameworks), and earth system/physics simulations (Modelica, OpenFOAM). Key findings:

| Framework | Parameter Definition | Defaults | Validation | Documentation Sync |
|-----------|---------------------|----------|------------|-------------------|
| **CESM** | XML + Fortran namelists | CompSets (predefined bundles) | Schema validation (XML), runtime (namelist) | Manual from code comments |
| **WRF** | Registry files (rconfig) | Built-in registry defaults | Runtime parse errors | Generated from registry |
| **GEOS-Chem** | HEMCO_Config.rc | Hierarchy-based overrides | Runtime parsing | Separate manual docs |
| **OpenFOAM** | Dictionary files | Included files | Runtime type checking | Separate docs |
| **Modelica** | Component parameters | `start` values | Type system + min/max | Doxygen from source |
| **EpiworldR** | API functions (`add_param`) | Function defaults | Runtime type checks | R package docs |

---

## 1. Climate Models

### 1.1 CESM (Community Earth System Model)

#### Architecture

```
+-------------------------------------------------------------+
|                    CIME Framework                          |
|  +-------------+  +-------------+  +---------------------+ |
|  | XML Files   |  | Compsets    |  | xmlchange/xmlquery  | |
|  | (env_*.xml) |  | (bundles)   |  | (CLI tools)         | |
|  +------+------+  +------+------+  +----------+----------+ |
|         |                |                     |            |
|         +----------------+---------------------+            |
|                          ▼                                  |
|              +-----------------------+                       |
|              |   Namelist Generation  |                     |
|              |   (user_nl_*)          |                     |
|              +-----------+-----------+                       |
|                          ▼                                   |
|  +-------------------------------------------------------+   |
|  | Component Models (CAM, CLM, POP, CICE, ...)           |   |
|  | - Each has its own namelist                          |   |
|  | - Parameters read at runtime                         |   |
|  +-------------------------------------------------------+   |
+-------------------------------------------------------------+
```

#### Parameter Definition
- **XML files** (`env_run.xml`, `env_build.xml`, etc.): Machine/compiler settings, run duration, processor counts
- **Namelists**: Component-specific settings (physics parameters, grids, nudging)
- **Compsets**: Pre-defined configurations bundling components with default namelists

#### How Defaults Work
```bash
# Create case from compset (includes defaults)
./create_newcase -case my_case -compset FCnudged_GC -res f09_g17

# Query current parameter values
./xmlquery NTASKS --value

# Change parameters via XML (maintains validity)
./xmlchange NTASKS=72
./xmlchange RUN_LENGTH=1day

# Override defaults post-setup (user_nl_* files)
echo "&cam_nl
  fincl1 = 'T'
  nhtfrq = -24
/" > user_nl_cam
```

#### What's Brilliant (Steal This)
1. **Compsets as pre-configured bundles** — One command sets up entire working configuration
2. **XML-driven case management** — Single source of truth for all case configuration
3. **User override pattern** (`user_nl_*`) — Clean separation of defaults vs. customizations
4. **Hierarchical parameter resolution** — Components inherit sensible defaults

#### What's Overcomplicated (Avoid This)
1. **Tool proliferation** — `xmlchange`, `xmlquery`, `cesm_setup`, `case.build` — too many CLI tools
2. **Schema validation gaps** — Older XML files lack formal schemas, causing portability issues
3. **Documentation drift** — Namelist docs often out of sync with code

---

### 1.2 WRF (Weather Research and Forecasting)

#### Architecture

```
+-------------------------------------------------------------+
|              Registry Files (Registry.EM_COMMON)           |
|  +-------------------------------------------------------+ |
|  | rconfig <type> <name> namelist,<section> <dims>    | |
|  | rconfig integer cu_physics namelist,physics 1         | |
|  | rconfig real radt namelist,domains max_domains        | |
|  +-------------------------------------------------------+ |
+----------------------------+--------------------------------+
                             | (compiled into model)
                             ▼
+-------------------------------------------------------------+
|              namelist.input                                 |
|  +-----------------------------------------------------+   |
|  | &physics                                            |   |
|  |  cu_physics = 1,                                    |   |
|  |  radt = 30., 15.,                                  |   |
|  | &end                                                |   |
|  |                                                     |   |
|  | &domains                                            |   |
|  |  max_dom = 2,                                       |   |
|  |  e_we = 91, 91,                                    |   |
|  | &end                                                |   |
|  +-----------------------------------------------------+   |
+-------------------------------------------------------------+
```

#### Adding New Parameters (Ceremony Cost)
1. Add `rconfig` entry to Registry file
2. Recompile WRF
3. Parameter appears in namelist.input

```fortran
! Example from Registry.EM_COMMON
rconfig   integer   spec_bdy_width   namelist,bdy_control   1   1
```

#### What's Brilliant (Steal This)
1. **Registry-driven parameter definition** — Single source of truth for parameters
2. **Per-domain array syntax** — `max_domains` dimension handles multi-scale nesting cleanly
3. **README.namelist auto-generation** — Documentation extracted from registry

#### What's Overcomplicated (Avoid This)
1. **Recompilation required** — Can't add parameters without rebuild
2. **Registry is Fortran-centric** — Tight coupling to implementation language

---

### 1.3 GEOS-Chem (with HEMCO)

#### Architecture

```
+-------------------------------------------------------------+
|                    HEMCO_Config.rc                        |
|  +--------------+  +--------------+  +------------------+  |
|  | SETTINGS     |  | BASE EMISSIONS|  | SCALE FACTORS    |  |
|  | DataDir      |  | HIERARCHY     |  | Conditional      |  |
|  | DiagnPrefix  |  | 5: global     |  | multipliers     |  |
|  | Verbose      |  | 56: regional |  | e.g., RCP scenarios| |
|  +--------------+  +--------------+  +------------------+  |
|                                                             |
|  +--------------+  +--------------------------------------+|
|  | MASKS        |  | EXTENSIONS                            ||
|  | lon-lat grids|  | Dynamic emissions (dust, lightning)   ||
|  | 0/1/fraction|  |                                      ||
|  +--------------+  +--------------------------------------+|
+-------------------------------------------------------------+
```

#### Hierarchy-Based Parameter Resolution
```bash
# HEMCO_Config.rc syntax
# Base emissions (lower hierarchy)
EMISS|INVENTORY1  ...  HIERARCHY 5

# Regional override (higher hierarchy wins)
EMISS|REGIONAL1   ...  HIERARCHY 56

# Scale factors can be conditional
SCALE|SCALE1  NO2000 1.0  NO2005 1.5
```

#### What's Brilliant (Steal This)
1. **Hierarchy system** — Clean override mechanism without duplication
2. **Conditional scale factors** — Support for scenarios (RCP, SSP)
3. **Separation of concerns** — Emissions configuration separate from physics code
4. **File-based, no recompilation** — Runtime configuration changes

#### What's Overcomplicated (Avoid This)
1. **Custom config format** — Not a standard (INI, YAML, JSON)
2. **Complex conditional syntax** — Hard to validate without running
3. **Limited documentation** — Users struggle with edge cases

---

## 2. Epidemiological Models

### 2.1 EpiworldR (Agent-Based Framework)

#### Parameter API Pattern
```r
library(epiworldR)

# Create model with initial parameters
model <- ModelSIRCONN(
  name = "COVID-like",
  n = 10000,
  contact_rate = 1.5,
  transmission_rate = 0.3,
  recovery_rate = 0.1
)

# Add custom parameters
add_param(model, "vaccination_rate", 0.05)

# Modify during runtime
set_param(model, "contact_rate", 2.0)

# Global events can change parameters over time
globalevent_set_param(model, day = 50, param = "contact_rate", value = 0.5)
```

#### Parameter Uncertainty & Sensitivity

| Method | Use Case | Implementation |
|--------|----------|----------------|
| **MCMC** | Bayesian inference | Sample posterior distributions |
| **ABC** | Likelihood-free | Approximate Bayesian Computation |
| **Optimization** | Best-fit | Nelder-Mead, Levenberg-Marquardt |
| **Surrogates** | High-dimensional | Neural network emulators |

#### What's Brilliant (Steal This)
1. **Runtime parameter modification** — No recompilation needed
2. **API-first design** — Parameters as first-class objects
3. **Global events for time-varying parameters** — Interventions at specific days

#### What's Overcomplicated (Avoid This)
1. **Limited built-in sensitivity analysis** — Requires external tools
2. **R performance limitations** — Not designed for massive ensembles

---

## 3. Earth System / Physics Simulations

### 3.1 OpenFOAM (CFD Framework)

#### Dictionary System Architecture

```
+-------------------------------------------------------------+
|                    Case Directory                          |
|  +-----------------------------------------------------+   |
|  | 0/ (initial conditions)                             |   |
|  |   +--U (velocity)                                   |   |
|  |   +--p (pressure)                                   |   |
|  +-----------------------------------------------------+   |
|  |  constant/ (mesh, properties)                       |   |
|  |   +--polyMesh/                                     |   |
|  |   +--transportProperties                           |   |
|  +-----------------------------------------------------+   |
|  |  system/ (solver settings)                          |   |
|  |   +--fvSchemes                                     |   |
|  |   +--fvSolution                                    |   |
|  |   +--controlDict                                   |   |
|  +-----------------------------------------------------+   |
+-------------------------------------------------------------+
```

#### Dictionary Syntax & Features
```cpp
// FoamFile header (mandatory)
FoamFile
{
    version     2.0;
    format      ascii;
    class       dictionary;
    object      fvSolution;
}

// Parameter with macro expansion
solvers
{
    p
    {
        solver          PCG;
        preconditioner  DIC;
        tolerance       1e-06;
        relTol          0.01;
    }
}

// Variable substitution
inletValue  10.0;
velocity    $inletValue;    // References above

// Include directives
#includeEtc "caseDicts/setConstraintTypes"
#includeIfPresent "customSettings"
```

#### What's Brilliant (Steal This)
1. **Include system** — Shared configurations across cases (`#include`, `#includeIfPresent`)
2. **Variable substitution** — DRY principle for configuration
3. **Hierarchical dictionary structure** — Logical organization
4. **Type-safe parsing** — Runtime validation catches errors early

#### What's Overcomplicated (Avoid This)
1. **No formal schema** — Validation only at runtime
2. **Custom format** — Not YAML/JSON/TOML
3. **Case directory structure** — Rigid, many required files
4. **Error messages** — Cryptic for beginners

---

### 3.2 Modelica (Multi-Physics Modeling)

#### Parameter Definition Patterns

```modelica
// Direct parameter definition
parameter Real mass = 1.0 "Mass of the component";
parameter Real k = 100.0 "Spring constant";
parameter Real c = 0.5 "Damping coefficient";

// Record-based parameter bundles
record MotorParameters
  parameter Real nominalVoltage = 220;
  parameter Real nominalSpeed = 1500;
  parameter Real resistance = 10.0;
end MotorParameters;

// Replaceable components for flexibility
replaceable model LoadModel = Inertia
  parameter Real J = 0.1;
end LoadModel;

// Parameter with constraints
parameter Real gain(min=0, max=10) = 1.0 "Gain with bounds";
```

#### Parameter Propagation
- Parameters do NOT propagate through connectors
- Must be explicitly defined at each level
- Replaceable packages allow top-level parameterization

#### What's Brilliant (Steal This)
1. **Type system validation** — Compiler enforces types, ranges at compile-time
2. **Replaceable components** — Swappable implementations with parameterization
3. **Records for bundling** — Group related parameters logically
4. **min/max constraints** — Built-in range validation

#### What's Overcomplicated (Avoid This)
1. **Manual propagation** — No auto-propagation through hierarchies
2. **Compiled language** — Long compile times for large models
3. **Tool dependency** — Dymola/OpenModelica required

---

## 4. Cross-Cutting Patterns & Recommendations

### 4.1 Parameter Definition Location

| System | Single File | Distributed | Registry |
|--------|-------------|------------|----------|
| CESM | No | XML + namelists | CIME |
| WRF | No | Registry + namelist | Registry |
| GEOS-Chem | HEMCO_Config.rc | No | No |
| OpenFOAM | No | Per-case dictionaries | No |
| Modelica | .mo file | No | No |
| EpiworldR | R script | No | No |

**Recommendation for BigSim:** Consider a **registry-based approach** (like WRF) combined with a **unified configuration file** (like HEMCO). A JSON/Julia-native format with schema validation would provide:
- Single source of truth for parameter definitions
- Easy override mechanism for experiments
- Type-safe validation at load time

### 4.2 Defaults Handling

| System | Approach |
|--------|----------|
| CESM | Compsets (pre-bundled configurations) |
| WRF | Registry default values |
| GEOS-Chem | Hierarchy (lower = default, higher = override) |
| OpenFOAM | Include files + inheritance |
| Modelica | `start` values with warnings |
| EpiworldR | Function argument defaults |

**Recommendation:** Implement a **hierarchical default system** where:
1. Hard-coded Julia struct defaults (sensible production defaults)
2. Config file overrides (experiment-specific)
3. CLI/environment overrides (runtime tweaks)

### 4.3 Validation Strategy

| System | Schema | Type Check | Range Check | When |
|--------|--------|------------|------------|------|
| CESM (XML) | XSD | Yes | No | Load time |
| CESM (namelist) | No | Fortran | No | Runtime |
| WRF | No | Registry | No | Runtime |
| GEOS-Chem | No | Parser | No | Runtime |
| OpenFOAM | No | Parser | No | Runtime |
| Modelica | Compiler | Yes | Yes (min/max) | Compile time |

**Recommendation:** Implement **compile-time validation** using:
1. Julia struct type annotations (built-in)
2. DocStringExtensions for parameter documentation
3. JSON Schema for config files (validate before loading)
4. Runtime consistency checks for parameter dependencies

### 4.4 Time-Varying vs. Fixed Parameters

| System | Approach |
|--------|----------|
| Climate (CESM) | Time-varying forcing = separate input files (NetCDF); Fixed params = namelists |
| GEOS-Chem | HEMCO extensions for dynamic emissions |
| EpiworldR | Global events (`globalevent_set_param`) |
| OpenFOAM | `Time` functions, table lookups |

**Recommendation:** Distinguish in BigSim:
1. **Fixed parameters**: JSON/YAML config (validated at load)
2. **Time-varying**: External data files (CSV, Parquet) or explicit interpolation functions
3. **Scenario parameters**: Conditional overrides (like HEMCO hierarchy)

### 4.5 Documentation Sync

| System | Approach |
|--------|----------|
| CESM | Manual from source comments |
| WRF | Generated from Registry (partial) |
| Modelica | Doxygen from source |
| BRAMS/RAMS | Parsed from Fortran comments -> PDF |

**Recommendation:** Use Julia's **docstrings + Documenter.jl**:
1. Every parameter struct field has a docstring
2. Code generates parameter table from docstrings
3. Separate "physics manual" for conceptual explanations

### 4.6 Adding New Parameters (Ceremony Cost)

| System | Files Modified | Recompile? |
|--------|----------------|------------|
| WRF | Registry file + 1 | Yes |
| CESM | user_nl_* | No |
| GEOS-Chem | HEMCO_Config.rc | No |
| OpenFOAM | Dictionary file | No |
| Modelica | .mo file | Yes |
| EpiworldR | R script | No |

**Recommendation:** Design for **zero recompilation**:
1. Parameters as Julia structs (defaults in code)
2. Override via config files or API
3. Registry (optional): Track parameter metadata in JSON

### 4.7 Parameter Sweeps & Sensitivity Analysis

**Common Approaches:**
1. **Grid search** — Brute force all combinations
2. **Latin Hypercube Sampling** — Efficient coverage
3. **Sobol' indices** — Variance-based sensitivity
4. **MCMC/ABC** — Bayesian uncertainty quantification
5. **Data assimilation** — Iterative ensemble smoothers

**Recommendation for BigSim:**
1. Built-in **parameter study** infrastructure
2. Support for **surrogate models** (neural network emulators)
3. **Ensemble runner** for parallel execution
4. Integration with **Optimization.jl** for calibration

### 4.8 Parameter Dependencies

| System | Approach |
|--------|----------|
| General simulation | Dependency graphs |
| Modelica | `min`/`max` constraints (local only) |
| CESM | Namelist groups (documented, not enforced) |

**Recommendation:** Implement **constraint validation**:
```julia
# Example for BigSim
@constraint household_consumption > 0
@constraint marginal_propensity_consumption in (0, 1)
@constraint some_param > other_param  # Dependency
```

---

## 5. Final Recommendations for BigSim

### Architecture Diagram (Proposed)

```
+-------------------------------------------------------------+
|                    BigSim Parameter System                  |
|                                                              |
|  +------------------------------------------------------+   |
|  |              Parameter Registry (JSON)               |   |
|  |  - Metadata (type, range, description, default)      |   |
|  |  - Dependencies (constraints)                       |   |
|  |  - Groups (household, firm, market, etc.)           |   |
|  +-----------------------+------------------------------+   |
|                          |                                 |
|  +-----------------------v------------------------------+   |
|  |              Config File (YAML/TOML)                 |   |
|  |  - User overrides                                   |   |
|  |  - Scenario-specific values                         |   |
|  |  - Time-series parameters                           |   |
|  +-----------------------+------------------------------+   |
|                          |                                 |
|  +-----------------------v------------------------------+   |
|  |           Parameter Loader & Validator              |   |
|  |  - Schema validation (JSON Schema)                  |   |
|  |  - Type checking                                    |   |
|  |  - Constraint validation                           |   |
|  |  - Default resolution (hierarchy)                  |   |
|  +-----------------------+------------------------------+   |
|                          |                                 |
|  +-----------------------v------------------------------+   |
|  |              Julia Parameter Structs                 |   |
|  |  - Type-safe access                                 |   |
|  |  - Docstrings for docs                             |   |
|  |  - Runtime validation hooks                        |   |
|  +------------------------------------------------------+   |
+-------------------------------------------------------------+
```

### Key Principles to Adopt

1. **Registry + Config** — Central registry defines parameters; config files override
2. **Zero recompilation** — Add/change parameters without rebuilding
3. **Validation at load** — Catch errors before simulation starts
4. **Hierarchical defaults** — Sensible defaults -> experiment overrides -> runtime tweaks
5. **Documentation from code** — Docstrings generate parameter tables
6. **Time-varying separate** — Explicit handling of time-series vs. fixed
7. **Built-in sensitivity** — Infrastructure for sweeps, ensembles, calibration
8. **Constraint system** — Express and validate parameter dependencies

### Specific Features to Implement

| Feature | Source Inspiration | Rationale |
|---------|-------------------|-----------|
| Registry JSON | WRF Registry | Single source of truth |
| Hierarchy overrides | GEOS-Chem HEMCO | Flexible experiment config |
| Include system | OpenFOAM | Share configs across scenarios |
| Type + range constraints | Modelica | Catch errors early |
| Global events | EpiworldR | Time-varying interventions |
| Compsets | CESM | One-command default configurations |
| Ensemble runner | CMIP6 | Built-in sensitivity analysis |

---

## References

1. CESM Documentation: https://www.cesm.ucar.edu/models/cesm2
2. WRF Registry: https://www2.mmm.ucar.edu/wrf/users/tutorial/presentation_pdfs/201401/WRF_Registry_1.pdf
3. GEOS-Chem with HEMCO: https://geos-chem.readthedocs.io/en/stable/geos-chem-shared-docs/doc/hemco-config.html
4. OpenFOAM Dictionary System: https://www.openfoam.com/documentation/guides/v2112/doc/openfoam-guide-boundary-conditions.html
5. Modelica Best Practices: https://simulationresearch.lbl.gov/modelica/userGuide/bestPractice.html
6. EpiworldR: https://cran.r-project.org/web/packages/epiworldR/vignettes/getting-started.html
7. CMIP6 Ensembles: https://www.carbonbrief.org/cmip6-the-next-generation-of-climate-models-explained/
8. Parameter Sensitivity Analysis: https://hess.copernicus.org/articles/28/21/2024/

---

*Report generated for BigSim architecture research. Target: Julia-based ABM macroeconomic simulator with 376+ parameters.*
