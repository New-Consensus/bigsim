# Scenario Presets Module for CrashLab v2
# Phase 14: Three main scenarios that tell the Mission for America story
#
# Presets:
# 1. "Neolib Utopia" - The fantasy of stable, self-correcting markets
# 2. "Real US Economy" - Bubbles, crashes, bank bailouts, repeat
# 3. "Homeowner Bailout" - Counterfactual: what if we bailed out homeowners?

module Presets

# Import parent module types
using ..EconSim: StockMarketParams, HousingMarketParams, BankingParams
using ..EconSim: FedParams, QEParams, BailoutParams, StimulusParams, FirmDebtParams
using ..EconSim: LaborForceParams
using ..EconSim: BankingSector

# Include preset definitions
include("neolib_utopia.jl")
include("real_us_economy.jl")
include("homeowner_bailout.jl")

# Export preset loaders
export load_preset
export load_neolib_utopia, load_real_us_economy, load_homeowner_bailout
export neolib_utopia_params, real_us_economy_params, homeowner_bailout_params
export update_credit_cycle!

# Available preset names
const PRESET_NAMES = ["neolib_utopia", "real_us_economy", "homeowner_bailout"]

"""
    load_preset(name::String) -> NamedTuple

Load a scenario preset by name.

# Available presets:
- `"neolib_utopia"` - Stable, self-correcting markets (baseline)
- `"real_us_economy"` - Bubbles every 10-15 years, bank bailouts
- `"homeowner_bailout"` - Same as real_us_economy but with homeowner bailouts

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
    name_lower = lowercase(name)
    
    if name_lower == "neolib_utopia" || name_lower == "neolib" || name_lower == "baseline"
        return neolib_utopia_params()
    elseif name_lower == "real_us_economy" || name_lower == "real" || name_lower == "real_us"
        return real_us_economy_params()
    elseif name_lower == "homeowner_bailout" || name_lower == "homeowner" || name_lower == "bailout"
        return homeowner_bailout_params()
    else
        error("Unknown preset: '$name'. Available: $(join(PRESET_NAMES, ", "))")
    end
end

"""
    list_presets() -> Vector{String}

Return list of available preset names.
"""
list_presets() = copy(PRESET_NAMES)

"""
    describe_presets()

Print descriptions of all available presets.
"""
function describe_presets()
    println("="^70)
    println("AVAILABLE SCENARIO PRESETS")
    println("="^70)
    
    for name in PRESET_NAMES
        preset = load_preset(name)
        println()
        println("  $name")
        println("  $(repeat('-', length(name)))")
        println("  $(preset.description)")
    end
    
    println()
    println("="^70)
end

end # module Presets
