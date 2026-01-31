# Central Bank entity for economic simulation (Phase 1 simple version)

"""
    CentralBank

Represents the central bank providing credit to firms.

# Fields
- `reserves::Float64`: Monetary base (central bank money)
- `loans_outstanding::Float64`: Total loans to firms
- `base_interest_rate::Float64`: Policy rate (annual, e.g., 0.05 = 5%)
- `deposit_rate::Float64`: Rate paid on household deposits (annual)
- `lending_rate::Float64`: Rate charged on firm loans (annual)
- `bad_debt::Float64`: Cumulative write-offs from bankruptcies
- `money_supply::Float64`: M1 approximation (reserves + deposits)

# Notes
In Phase 1, the central bank is a simple lender of last resort.
Firms can borrow if they have insufficient cash for wages.
Interest rates are fixed (policy changes come in Phase 3).
"""
@kwdef mutable struct CentralBank
    reserves::Float64 = 100_000.0
    loans_outstanding::Float64 = 0.0
    base_interest_rate::Float64 = 0.05
    deposit_rate::Float64 = 0.04
    lending_rate::Float64 = 0.07
    bad_debt::Float64 = 0.0
    money_supply::Float64 = 100_000.0
end
