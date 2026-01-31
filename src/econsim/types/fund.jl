# Unemployment Fund entity for economic simulation

"""
    UnemploymentFund

Automatic stabilizer that collects payroll taxes and pays unemployment benefits.

# Fields
- `balance::Float64`: Current fund reserves
- `benefit_rate::Float64`: Benefit as fraction of average wage (e.g., 0.4 = 40%)
- `contribution_rate::Float64`: Payroll tax rate (e.g., 0.02 = 2%)

# Notes
The unemployment fund provides automatic stabilization:
- In good times: contributions > benefits → fund grows
- In bad times: benefits > contributions → fund depletes
If the fund runs out, the central bank provides a backstop.
"""
@kwdef mutable struct UnemploymentFund
    balance::Float64 = 10_000.0
    benefit_rate::Float64 = 0.70       # Increased from 0.40 - more realistic
    contribution_rate::Float64 = 0.03   # Increased to fund higher benefits
end
