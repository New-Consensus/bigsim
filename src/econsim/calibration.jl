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

#==============================================================================#
# Industry Data Structures (Phase 3)
#==============================================================================#

"""
    IndustryData

Holds calibration data for a single NAICS industry sector.
"""
struct IndustryData
    naics_code::Int
    naics_name::String
    employment_share::Float64      # Share of total private employment
    firm_share::Float64            # Share of total firms
    avg_firm_size::Float64         # Average employees per firm
    gdp_share::Float64             # Share of GDP
    occupation_mix::Vector{Float64}  # 8 macro occupation categories
end

"""
    CalibrationData

Container for all calibration data needed for initialization.
"""
struct CalibrationData
    # Occupations
    occupations::Vector{OccupationData}
    occupation_by_code::Dict{Int, OccupationData}
    total_occupations::Int
    
    # Industries (Phase 3)
    industries::Vector{IndustryData}
    industry_by_code::Dict{Int, IndustryData}
    total_industries::Int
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
CalibrationData struct with occupation and industry distributions.
"""
function load_calibration_data(data_dir::String)
    occ_path = joinpath(data_dir, "occupations.csv")
    ind_path = joinpath(data_dir, "industries.csv")
    mix_path = joinpath(data_dir, "industry_occupation_mix.csv")
    
    if !isfile(occ_path)
        @warn "Calibration data not found at $occ_path, using defaults"
        return default_calibration_data()
    end
    
    #=== Load Occupations ===#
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
    
    # Normalize occupation shares
    total_occ_share = sum(o.employment_share for o in occupations)
    if abs(total_occ_share - 1.0) > 0.01
        @info "Normalizing occupation shares from $total_occ_share to 1.0"
        occupations = [OccupationData(
            o.soc_code, o.soc_name,
            o.employment_share / total_occ_share,
            o.mean_annual_wage, o.median_annual_wage,
            o.wage_10pct, o.wage_90pct,
            o.ai_exposure, o.collar_type
        ) for o in occupations]
        occupation_by_code = Dict(o.soc_code => o for o in occupations)
    end
    
    #=== Load Industries (Phase 3) ===#
    industries = IndustryData[]
    industry_by_code = Dict{Int, IndustryData}()
    
    if isfile(ind_path) && isfile(mix_path)
        ind_df = CSV.read(ind_path, DataFrame, comment="#")
        mix_df = CSV.read(mix_path, DataFrame, comment="#")
        
        # Create lookup for occupation mix by NAICS code
        mix_by_naics = Dict{Int, Vector{Float64}}()
        occ_mix_cols = [:mgmt_prof, :edu_health, :support_svc, :office_admin, 
                        :sales_svc, :construction, :prod_trans, :other]
        
        for row in eachrow(mix_df)
            mix_vec = Float64[row[col] for col in occ_mix_cols]
            mix_by_naics[row.naics_code] = mix_vec
        end
        
        # Calculate total firms and employment for share calculation
        total_firms = sum(ind_df.firm_count_thousands)
        total_emp = sum(ind_df.employment_thousands)
        
        for row in eachrow(ind_df)
            # Get occupation mix for this industry (or default equal distribution)
            occ_mix = get(mix_by_naics, row.naics_code, fill(0.125, 8))
            
            ind = IndustryData(
                row.naics_code,
                row.naics_name,
                row.employment_thousands / total_emp,  # employment share
                row.firm_count_thousands / max(total_firms, 1.0),  # firm share
                row.avg_firm_size,
                row.gdp_share,
                occ_mix
            )
            
            push!(industries, ind)
            industry_by_code[row.naics_code] = ind
        end
        
        @info "Loaded $(length(industries)) industries with occupation mixes"
    else
        @warn "Industry data not found, using defaults"
        industries, industry_by_code = default_industries()
    end
    
    return CalibrationData(
        occupations, occupation_by_code, length(occupations),
        industries, industry_by_code, length(industries)
    )
end

"""
    default_industries() -> (Vector{IndustryData}, Dict{Int, IndustryData})

Return minimal default industry data when CSV files aren't available.
"""
function default_industries()
    # Simplified default: 4 broad sectors
    defaults = [
        IndustryData(54, "Professional Services", 0.25, 0.30, 10.0, 0.20, 
                     [0.50, 0.05, 0.05, 0.25, 0.05, 0.02, 0.03, 0.05]),
        IndustryData(44, "Retail Trade", 0.20, 0.25, 15.0, 0.15,
                     [0.08, 0.01, 0.02, 0.12, 0.60, 0.02, 0.10, 0.05]),
        IndustryData(62, "Healthcare", 0.25, 0.20, 25.0, 0.20,
                     [0.10, 0.55, 0.20, 0.10, 0.02, 0.01, 0.01, 0.01]),
        IndustryData(23, "Construction", 0.15, 0.15, 10.0, 0.10,
                     [0.08, 0.01, 0.01, 0.08, 0.02, 0.70, 0.06, 0.04]),
        IndustryData(31, "Manufacturing", 0.15, 0.10, 50.0, 0.15,
                     [0.18, 0.01, 0.02, 0.12, 0.04, 0.05, 0.52, 0.06]),
    ]
    
    by_code = Dict(i.naics_code => i for i in defaults)
    return defaults, by_code
end

"""
    default_calibration_data() -> CalibrationData

Return minimal default calibration data when CSV files aren't available.
"""
function default_calibration_data()
    # Simplified default occupations
    occ_defaults = [
        OccupationData(1, "Professional", 0.30, 80000.0, 75000.0, 45000.0, 130000.0, 0.45, :white),
        OccupationData(2, "Service", 0.25, 35000.0, 32000.0, 22000.0, 55000.0, 0.35, :mixed),
        OccupationData(3, "Office", 0.20, 45000.0, 42000.0, 28000.0, 68000.0, 0.70, :white),
        OccupationData(4, "Manual", 0.25, 45000.0, 43000.0, 28000.0, 70000.0, 0.25, :blue),
    ]
    
    occ_by_code = Dict(o.soc_code => o for o in occ_defaults)
    
    # Default industries
    ind_defaults, ind_by_code = default_industries()
    
    return CalibrationData(
        occ_defaults, occ_by_code, length(occ_defaults),
        ind_defaults, ind_by_code, length(ind_defaults)
    )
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
# Industry Assignment Functions (Phase 3)
#==============================================================================#

"""
    assign_industry(calibration::CalibrationData, rng::AbstractRNG) -> Int

Randomly assign an industry based on firm share distribution.

Returns the NAICS code of the assigned industry.
"""
function assign_industry(calibration::CalibrationData, rng::AbstractRNG)
    if isempty(calibration.industries)
        return 0  # Unassigned
    end
    
    r = rand(rng)
    cumulative = 0.0
    
    for ind in calibration.industries
        cumulative += ind.firm_share
        if r <= cumulative
            return ind.naics_code
        end
    end
    
    # Fallback to last industry
    return calibration.industries[end].naics_code
end

"""
    get_industry_occupation_mix(calibration::CalibrationData, naics_code::Int) -> Vector{Float64}

Get the occupation mix for the given industry.

Returns 8-element vector representing distribution across macro occupation categories:
[mgmt_prof, edu_health, support_svc, office_admin, sales_svc, construction, prod_trans, other]
"""
function get_industry_occupation_mix(calibration::CalibrationData, naics_code::Int)
    ind = get(calibration.industry_by_code, naics_code, nothing)
    
    if ind === nothing
        # Default: equal distribution
        return fill(0.125, 8)
    end
    
    return ind.occupation_mix
end

"""
    get_industry_avg_firm_size(calibration::CalibrationData, naics_code::Int) -> Float64

Get the average firm size for the given industry.
"""
function get_industry_avg_firm_size(calibration::CalibrationData, naics_code::Int)
    ind = get(calibration.industry_by_code, naics_code, nothing)
    
    if ind === nothing
        return 15.0  # Default average
    end
    
    return ind.avg_firm_size
end

#==============================================================================#
# Module Exports
#==============================================================================#

export OccupationData, IndustryData, CalibrationData
export load_calibration_data, default_calibration_data
export assign_occupation, get_occupation_wage, get_ai_exposure
export assign_industry, get_industry_occupation_mix, get_industry_avg_firm_size
