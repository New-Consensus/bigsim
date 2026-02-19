# Scenario Presets Module for CrashLab v2
# Phase 14: Preset registry
#
# Active preset policy (2026-02 migration):
# - "Real US Economy" is the active default baseline path.
# - Historical comparison presets remain in-repo under presets/archived/.
# - Archived presets stay loadable for one compatibility cycle with warnings.

module Presets

# Import parent module types
using ..EconSim: StockMarketParams, HousingMarketParams, BankingParams
using ..EconSim: FedParams, QEParams, BailoutParams, StimulusParams, FirmDebtParams
using ..EconSim: LaborForceParams
using ..EconSim: BankingSector

# Include preset definitions
include("real_us_economy.jl")
include("archived/neolib_utopia.jl")
include("archived/homeowner_bailout.jl")

# Export preset loaders
export load_preset
export load_neolib_utopia, load_real_us_economy, load_homeowner_bailout
export neolib_utopia_params, real_us_economy_params, homeowner_bailout_params
export update_credit_cycle!
export list_presets, describe_presets

# Only active presets are listed in API/UI.
const ACTIVE_PRESET_NAMES = ["real_us_economy"]

# Archived presets remain available via compatibility aliases for one cycle.
const ARCHIVED_PRESET_NAMES = ["neolib_utopia", "homeowner_bailout"]

"""
    load_preset(name::String) -> NamedTuple

Load a scenario preset by name.

# Active preset:
- `"real_us_economy"` - Bubbles every 10-15 years, bank bailouts

# Compatibility aliases (deprecated):
- `"neolib_utopia"` / `"neolib"` / `"baseline"`
- `"homeowner_bailout"` / `"homeowner"` / `"bailout"`

# Returns
A NamedTuple containing all parameter structs for the scenario:
- `name::String`
- `description::String`
- `stock_market_params::StockMarketParams`
- `housing_market_params::HousingMarketParams`
- `banking_params::BankingParams`
- `fed_params::FedParams`
- `qe_params::QEParams`
- `bailout_params::BailoutParams`
- `stimulus_params::StimulusParams`
- `firm_debt_params::FirmDebtParams`

# Example
```julia
using EconSim
preset = load_preset("real_us_economy")
println(preset.description)
# "Bubbles every 10-15 years, crashes, bank bailouts, repeat."

# Use in simulation
metrics = step!(economy, params;
    stock_market_params = preset.stock_market_params,
    housing_market_params = preset.housing_market_params,
    bailout_params = preset.bailout_params,
    # ... other params from preset
)
```
"""
function load_preset(name::String)
    name_lower = lowercase(strip(name))

    if name_lower == "real_us_economy" || name_lower == "real" || name_lower == "real_us"
        return real_us_economy_params()
    elseif name_lower == "neolib_utopia" || name_lower == "neolib" || name_lower == "baseline"
        @warn "Preset '$name' is archived and no longer active. Use 'real_us_economy' for normal runs."
        return neolib_utopia_params()
    elseif name_lower == "homeowner_bailout" || name_lower == "homeowner" || name_lower == "bailout"
        @warn "Preset '$name' is archived and no longer active. Use 'real_us_economy' for normal runs."
        return homeowner_bailout_params()
    else
        error(
            "Unknown preset: '$name'. Active presets: $(join(ACTIVE_PRESET_NAMES, ", ")). " *
            "Archived (deprecated) presets: $(join(ARCHIVED_PRESET_NAMES, ", "))."
        )
    end
end

"""
    list_presets() -> Vector{String}

Return list of available preset names.
"""
list_presets() = copy(ACTIVE_PRESET_NAMES)

"""
    describe_presets()

Print descriptions of all available presets.
"""
function describe_presets()
    println("="^70)
    println("AVAILABLE SCENARIO PRESETS")
    println("="^70)
    
    for name in ACTIVE_PRESET_NAMES
        preset = load_preset(name)
        println()
        println("  $name")
        println("  $(repeat('-', length(name)))")
        println("  $(preset.description)")
    end
    
    println()
    println("Archived (deprecated) presets remain loadable for compatibility:")
    println("  $(join(ARCHIVED_PRESET_NAMES, ", "))")
    println()
    println("="^70)
end

end # module Presets
