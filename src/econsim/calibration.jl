# Calibration data loading for CrashLab v2
# Loads occupation, industry, and wage distribution data from CSV files

using CSV
using DataFrames
using Random

#==============================================================================#
# Occupation Data Structures
#==============================================================================#

"""
    OccupationData

Holds calibration data for a single SOC major occupation group.
"""
struct OccupationData
    soc_code::Int
    soc_name::String
    employment_share::Float64      # Share of total workforce (sums to 1.0)
    mean_annual_wage::Float64
    median_annual_wage::Float64
    wage_10pct::Float64            # 10th percentile wage
    wage_90pct::Float64            # 90th percentile wage
    ai_exposure::Float64           # AI/automation exposure (0-1)
    collar_type::Symbol            # :white, :blue, :mixed, :special
end

"""
    CalibrationData

Container for all calibration data needed for initialization.
"""
struct CalibrationData
    occupations::Vector{OccupationData}
    occupation_by_code::Dict{Int, OccupationData}
    total_occupations::Int
end

#==============================================================================#
# Data Loading Functions
#==============================================================================#

"""
    load_calibration_data(data_dir::String) -> CalibrationData

Load calibration data from CSV files in the specified directory.

# Arguments
- `data_dir`: Path to data/calibration/processed/ directory

# Returns
CalibrationData struct with occupation distributions and wage data.
"""
function load_calibration_data(data_dir::String)
    occ_path = joinpath(data_dir, "occupations.csv")
    
    if !isfile(occ_path)
        @warn "Calibration data not found at $occ_path, using defaults"
        return default_calibration_data()
    end
    
    # Load occupations CSV
    occ_df = CSV.read(occ_path, DataFrame, comment="#")
    
    occupations = OccupationData[]
    occupation_by_code = Dict{Int, OccupationData}()
    
    for row in eachrow(occ_df)
        collar = Symbol(row.collar_type)
        
        occ = OccupationData(
            row.soc_code,
            row.soc_name,
            row.employment_share,
            row.mean_annual_wage,
            row.median_annual_wage,
            row.wage_10pct,
            row.wage_90pct,
            row.ai_exposure,
            collar
        )
        
        push!(occupations, occ)
        occupation_by_code[row.soc_code] = occ
    end
    
    # Normalize employment shares to sum to 1.0
    total_share = sum(o.employment_share for o in occupations)
    if abs(total_share - 1.0) > 0.01
        @info "Normalizing occupation shares from $total_share to 1.0"
        normalized = [OccupationData(
            o.soc_code, o.soc_name,
            o.employment_share / total_share,
            o.mean_annual_wage, o.median_annual_wage,
            o.wage_10pct, o.wage_90pct,
            o.ai_exposure, o.collar_type
        ) for o in occupations]
        
        occupations = normalized
        occupation_by_code = Dict(o.soc_code => o for o in occupations)
    end
    
    return CalibrationData(occupations, occupation_by_code, length(occupations))
end

"""
    default_calibration_data() -> CalibrationData

Return minimal default calibration data when CSV files aren't available.
"""
function default_calibration_data()
    # Simplified default: 4 broad categories
    defaults = [
        OccupationData(1, "Professional", 0.30, 80000.0, 75000.0, 45000.0, 130000.0, 0.45, :white),
        OccupationData(2, "Service", 0.25, 35000.0, 32000.0, 22000.0, 55000.0, 0.35, :mixed),
        OccupationData(3, "Office", 0.20, 45000.0, 42000.0, 28000.0, 68000.0, 0.70, :white),
        OccupationData(4, "Manual", 0.25, 45000.0, 43000.0, 28000.0, 70000.0, 0.25, :blue),
    ]
    
    by_code = Dict(o.soc_code => o for o in defaults)
    return CalibrationData(defaults, by_code, length(defaults))
end

#==============================================================================#
# Occupation Assignment Functions
#==============================================================================#

"""
    assign_occupation(calibration::CalibrationData, rng::AbstractRNG) -> Int

Randomly assign an occupation based on employment share distribution.

Returns the SOC code of the assigned occupation.
"""
function assign_occupation(calibration::CalibrationData, rng::AbstractRNG)
    r = rand(rng)
    cumulative = 0.0
    
    for occ in calibration.occupations
        cumulative += occ.employment_share
        if r <= cumulative
            return occ.soc_code
        end
    end
    
    # Fallback to last occupation (shouldn't happen with proper normalization)
    return calibration.occupations[end].soc_code
end

"""
    get_occupation_wage(calibration::CalibrationData, soc_code::Int, rng::AbstractRNG; 
                        wage_scale::Float64=1.0) -> Float64

Generate a wage for the given occupation based on wage distribution.

Uses log-normal distribution fitted to 10th/50th/90th percentile data.
Returns monthly wage (annual / 12), scaled by wage_scale.
"""
function get_occupation_wage(calibration::CalibrationData, soc_code::Int, rng::AbstractRNG;
                             wage_scale::Float64=1.0)
    occ = get(calibration.occupation_by_code, soc_code, nothing)
    
    if occ === nothing
        # Default fallback
        return 4000.0 * wage_scale
    end
    
    # Use log-normal distribution fitted to percentiles
    # Approximate: median = exp(μ), and spread from 10th to 90th
    median_annual = occ.median_annual_wage
    
    # Estimate σ from 10th/90th percentile ratio
    # For lognormal: P90/P10 = exp(2 * 1.28 * σ) ≈ exp(2.56σ)
    ratio = occ.wage_90pct / max(occ.wage_10pct, 1.0)
    σ = log(ratio) / 2.56
    σ = clamp(σ, 0.1, 0.8)  # Reasonable bounds
    
    μ = log(median_annual)
    
    # Sample from log-normal
    annual_wage = exp(μ + σ * randn(rng))
    
    # Clamp to reasonable range
    annual_wage = clamp(annual_wage, occ.wage_10pct * 0.8, occ.wage_90pct * 1.2)
    
    # Convert to monthly and apply scale
    monthly_wage = (annual_wage / 12.0) * wage_scale
    
    return monthly_wage
end

"""
    get_ai_exposure(calibration::CalibrationData, soc_code::Int) -> Float64

Get the AI exposure score for the given occupation.
"""
function get_ai_exposure(calibration::CalibrationData, soc_code::Int)
    occ = get(calibration.occupation_by_code, soc_code, nothing)
    
    if occ === nothing
        return 0.3  # Default moderate exposure
    end
    
    return occ.ai_exposure
end

#==============================================================================#
# Module Exports
#==============================================================================#

export OccupationData, CalibrationData
export load_calibration_data, default_calibration_data
export assign_occupation, get_occupation_wage, get_ai_exposure
