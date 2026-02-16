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
# Wealth Distribution Structures (Phase 4)
#==============================================================================#

"""
    WealthQuintileData

Holds calibration data for a single wealth quintile.
Source: Fed SCF 2022, Fed DFA 2023
"""
struct WealthQuintileData
    quintile::Int                    # 1=bottom 20%, 5=top 20%
    wealth_share::Float64            # Share of total household net worth
    stock_share::Float64             # Share of total stock market wealth
    mpc_wage::Float64                # MPC from wage income
    mpc_investment::Float64          # MPC from investment income
    stock_participation::Float64      # Fraction that own any stocks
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
    
    # Wealth Distribution (Phase 4)
    wealth_quintiles::Vector{WealthQuintileData}
    wealth_by_quintile::Dict{Int, WealthQuintileData}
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
    wealth_path = joinpath(data_dir, "wealth_distribution.csv")
    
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
    
    #=== Load Wealth Distribution (Phase 4) ===#
    wealth_quintiles = WealthQuintileData[]
    wealth_by_quintile = Dict{Int, WealthQuintileData}()
    
    if isfile(wealth_path)
        wealth_df = CSV.read(wealth_path, DataFrame, comment="#")
        
        for row in eachrow(wealth_df)
            wq = WealthQuintileData(
                row.quintile,
                row.wealth_share,
                row.stock_share,
                row.mpc_wage,
                row.mpc_investment,
                row.stock_participation
            )
            push!(wealth_quintiles, wq)
            wealth_by_quintile[row.quintile] = wq
        end
        
        @info "Loaded $(length(wealth_quintiles)) wealth quintiles"
    else
        @warn "Wealth distribution data not found, using defaults"
        wealth_quintiles, wealth_by_quintile = default_wealth_quintiles()
    end
    
    return CalibrationData(
        occupations, occupation_by_code, length(occupations),
        industries, industry_by_code, length(industries),
        wealth_quintiles, wealth_by_quintile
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
    default_wealth_quintiles() -> (Vector{WealthQuintileData}, Dict{Int, WealthQuintileData})

Return default wealth quintile data when CSV file isn't available.
Based on Fed SCF 2022 / DFA 2023 data.
"""
function default_wealth_quintiles()
    defaults = [
        WealthQuintileData(1, 0.02, 0.00, 0.95, 0.90, 0.10),  # Bottom 20%
        WealthQuintileData(2, 0.04, 0.01, 0.90, 0.85, 0.25),
        WealthQuintileData(3, 0.07, 0.02, 0.80, 0.70, 0.45),
        WealthQuintileData(4, 0.14, 0.06, 0.70, 0.50, 0.65),
        WealthQuintileData(5, 0.73, 0.91, 0.55, 0.30, 0.90),  # Top 20%
    ]
    
    by_quintile = Dict(wq.quintile => wq for wq in defaults)
    return defaults, by_quintile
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
    
    # Default wealth quintiles
    wealth_defaults, wealth_by_quintile = default_wealth_quintiles()
    
    return CalibrationData(
        occ_defaults, occ_by_code, length(occ_defaults),
        ind_defaults, ind_by_code, length(ind_defaults),
        wealth_defaults, wealth_by_quintile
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

"""
    get_collar_type(calibration::CalibrationData, soc_code::Int) -> Symbol

Get the collar type for the given occupation.

Returns :white, :blue, :mixed, or :special based on occupation classification.
"""
function get_collar_type(calibration::CalibrationData, soc_code::Int)::Symbol
    occ = get(calibration.occupation_by_code, soc_code, nothing)
    
    if occ === nothing
        return :mixed  # Default to mixed
    end
    
    return occ.collar_type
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
# Wealth Quintile Assignment Functions (Phase 4)
#==============================================================================#

"""
    assign_wealth_quintile(calibration::CalibrationData, wealth_rank::Float64) -> Int

Assign a wealth quintile based on position in wealth distribution.

# Arguments
- `calibration`: Calibration data with wealth quintile info
- `wealth_rank`: Position in wealth distribution (0.0 = poorest, 1.0 = richest)

# Returns
Quintile 1-5 (1=bottom 20%, 5=top 20%)
"""
function assign_wealth_quintile(calibration::CalibrationData, wealth_rank::Float64)
    rank = clamp(wealth_rank, 0.0, 1.0)
    return min(5, max(1, ceil(Int, rank * 5)))
end

"""
    get_investment_wealth(calibration::CalibrationData, quintile::Int, 
                          total_investment_pool::Float64, n_in_quintile::Int,
                          rng::AbstractRNG) -> Float64

Calculate investment wealth for a household in given quintile.

# Arguments
- `calibration`: Calibration data with wealth quintile info
- `quintile`: Wealth quintile (1-5)
- `total_investment_pool`: Total investment wealth in economy
- `n_in_quintile`: Number of households in this quintile
- `rng`: Random number generator

# Returns
Investment wealth for this household (with random variation)
"""
function get_investment_wealth(calibration::CalibrationData, quintile::Int,
                               total_investment_pool::Float64, n_in_quintile::Int,
                               rng::AbstractRNG)
    wq = get(calibration.wealth_by_quintile, quintile, nothing)
    
    if wq === nothing || n_in_quintile <= 0
        return 0.0
    end
    
    # Quintile's share of total investment pool
    quintile_pool = total_investment_pool * wq.stock_share
    
    # Average investment per household in this quintile
    avg_investment = quintile_pool / n_in_quintile
    
    # Not everyone in quintile owns stocks (participation rate)
    if rand(rng) > wq.stock_participation
        return 0.0  # This household doesn't own stocks
    end
    
    # Add log-normal variation (wealth is highly skewed even within quintiles)
    # Higher quintiles have more within-quintile inequality
    σ = 0.3 + 0.2 * (quintile - 1)  # σ ranges from 0.3 (Q1) to 1.1 (Q5)
    multiplier = exp(randn(rng) * σ)
    
    # Adjust mean so expected value equals avg_investment / participation_rate
    # E[exp(σ*Z)] = exp(σ²/2), so multiply by exp(-σ²/2) to correct
    mean_correction = exp(-σ^2 / 2)
    
    investment = avg_investment * multiplier * mean_correction / wq.stock_participation
    
    return max(0.0, investment)
end

"""
    get_wealth_quintile_mpc(calibration::CalibrationData, quintile::Int, 
                            income_type::Symbol) -> Float64

Get MPC for a wealth quintile by income type.

# Arguments
- `calibration`: Calibration data
- `quintile`: Wealth quintile (1-5)
- `income_type`: :wage or :investment

# Returns
Marginal propensity to consume (0.0-1.0)
"""
function get_wealth_quintile_mpc(calibration::CalibrationData, quintile::Int,
                                  income_type::Symbol)
    wq = get(calibration.wealth_by_quintile, quintile, nothing)
    
    if wq === nothing
        return income_type == :investment ? 0.50 : 0.75  # Default
    end
    
    return income_type == :investment ? wq.mpc_investment : wq.mpc_wage
end

"""
    get_wealth_quintile_data(calibration::CalibrationData, quintile::Int) -> WealthQuintileData

Get full wealth quintile data for a given quintile.
"""
function get_wealth_quintile_data(calibration::CalibrationData, quintile::Int)
    return get(calibration.wealth_by_quintile, quintile, 
               WealthQuintileData(3, 0.07, 0.02, 0.80, 0.70, 0.45))  # Default: middle
end

#==============================================================================#
# Module Exports
#==============================================================================#

export OccupationData, IndustryData, CalibrationData, WealthQuintileData
export load_calibration_data, default_calibration_data
export assign_occupation, get_occupation_wage, get_ai_exposure, get_collar_type
export assign_industry, get_industry_occupation_mix, get_industry_avg_firm_size
export assign_wealth_quintile, get_investment_wealth, get_wealth_quintile_mpc, get_wealth_quintile_data
