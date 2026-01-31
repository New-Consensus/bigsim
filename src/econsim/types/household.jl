# Household entity for economic simulation

"""
    Household

Represents a household (consumer/worker) in the economy.

# Fields
- `id::Int`: Unique identifier
- `wealth::Float64`: Total savings (liquid assets)
- `deposits::Float64`: Bank deposits (earns interest)
- `income::Float64`: Income this step (wages + interest + benefits)
- `consumption::Float64`: Consumption this step
- `employed::Bool`: Currently employed
- `employer_id::Union{Int, Nothing}`: ID of employing firm, or nothing if unemployed
- `wage::Float64`: Current wage if employed
- `reservation_wage::Float64`: Minimum acceptable wage
- `mpc::Float64`: Marginal propensity to consume (0.5-0.95)
- `sector_skills::Vector{Symbol}`: Sectors this worker can work in (Phase 5+)
- `months_unemployed::Int`: Consecutive months without work

# Notes
Households earn income from wages, deposit interest, and unemployment benefits.
They consume based on their MPC and save the rest. MPC is typically inversely
correlated with wealth (poor households spend more of their income).
"""
@kwdef mutable struct Household
    id::Int = 0
    wealth::Float64 = 100.0
    deposits::Float64 = 50.0
    income::Float64 = 0.0
    consumption::Float64 = 0.0
    employed::Bool = false
    employer_id::Union{Int, Nothing} = nothing
    wage::Float64 = 0.0
    reservation_wage::Float64 = 8.0
    mpc::Float64 = 0.75
    sector_skills::Vector{Symbol} = [:general]
    months_unemployed::Int = 0
end
