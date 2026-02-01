# Economy container and parameter structs for economic simulation

include("household.jl")
include("firm.jl")
include("bank.jl")
include("commercial_bank.jl")
include("fund.jl")
include("government.jl")

#==============================================================================#
# Parameter Structs
#==============================================================================#

"""
    EconomyParams

Core parameters for economy initialization and simulation.

# Fields
- `n_households::Int`: Number of households (default: 1000)
- `n_firms::Int`: Number of firms (default: 100)
- `base_wage::Float64`: Starting wage level (default: 10.0)
- `base_productivity::Float64`: Output per worker (default: 1.0)
- `base_markup::Float64`: Initial firm markup (default: 0.20)
- `initial_wealth::Float64`: Mean household wealth (default: 100.0)
- `wealth_inequality::Float64`: Std dev of log-normal wealth (default: 0.5)
- `initial_firm_cash::Float64`: Starting cash per firm (default: 1000.0)
- `output_buffer::Float64`: Extra production beyond expected demand (default: 0.1)
"""
@kwdef struct EconomyParams
    n_households::Int = 1000
    n_firms::Int = 100
    base_wage::Float64 = 10.0
    base_productivity::Float64 = 1.0
    base_markup::Float64 = 0.20
    initial_wealth::Float64 = 100.0
    wealth_inequality::Float64 = 0.5
    initial_firm_cash::Float64 = 1000.0
    output_buffer::Float64 = 0.1
end

"""
    WageParams

Parameters controlling wage dynamics and labor market adjustment.

# Fields
- `base_wage::Float64`: Reference wage level (default: 10.0)
- `min_wage::Float64`: Minimum allowed wage (default: 5.0)
- `wage_adjustment_speed::Float64`: Max adjustment per period (default: 0.05)
- `max_wage_increase::Float64`: Cap on wage increases (default: 0.10)
- `max_wage_decrease::Float64`: Cap on wage decreases (default: 0.03)
- `downward_stickiness::Float64`: Wages fall this fraction slower (default: 0.3)
- `reservation_premium::Float64`: Workers want this premium over current (default: 1.05)
- `reservation_decay_rate::Float64`: Reservation wage decay per month (default: 0.02)
"""
@kwdef struct WageParams
    base_wage::Float64 = 10.0
    min_wage::Float64 = 5.0
    wage_adjustment_speed::Float64 = 0.03   # Moderate adjustment
    max_wage_increase::Float64 = 0.005      # Max 0.5% monthly = ~6% annual cap (realistic)
    max_wage_decrease::Float64 = 0.005      # Max 0.5% monthly decline (symmetric)
    downward_stickiness::Float64 = 0.5      # Downward rigidity (realistic)
    reservation_premium::Float64 = 1.05
    reservation_decay_rate::Float64 = 0.02
end

"""
    InventoryParams

Parameters for inventory management and production adjustment.

# Fields
- `target_months::Float64`: Desired inventory coverage (default: 2.0)
- `min_months::Float64`: Urgent restocking threshold (default: 0.5)
- `max_months::Float64`: Urgent cutback threshold (default: 4.0)
- `depreciation_rate::Float64`: Monthly spoilage/obsolescence (default: 0.02)
- `production_adjustment_speed::Float64`: Max change per period (default: 0.2)
"""
@kwdef struct InventoryParams
    target_months::Float64 = 2.0
    min_months::Float64 = 0.5
    max_months::Float64 = 4.0
    depreciation_rate::Float64 = 0.02
    production_adjustment_speed::Float64 = 0.2
end

"""
    MarketParams

Parameters for goods market clearing mechanism.

# Fields
- `price_sensitivity::Float64`: β in logit demand model (default: 2.0)
- `rationing_threshold::Float64`: Demand/supply ratio to trigger rationing (default: 1.01)
"""
@kwdef struct MarketParams
    price_sensitivity::Float64 = 2.0
    rationing_threshold::Float64 = 1.01
end

"""
    CreditParams

Parameters for central bank lending and commercial bank operations.

# Fields
## Central Bank (Lender of Last Resort)
- `max_single_loan::Float64`: Maximum loan to one firm (default: 10000.0)
- `max_loan_to_value::Float64`: Max loan as fraction of assets (default: 0.8)
- `spread::Float64`: Lending rate = base + spread (default: 0.02)
- `deposit_spread::Float64`: Deposit rate = base - spread (default: 0.01)

## Commercial Bank
- `reserve_ratio::Float64`: Required reserve ratio (default: 0.10)
- `capital_requirement::Float64`: Basel-like capital ratio (default: 0.08)
- `initial_bank_capital::Float64`: Starting bank capital (default: 10000.0)
"""
@kwdef struct CreditParams
    # Central bank params
    max_single_loan::Float64 = 10_000.0
    max_loan_to_value::Float64 = 0.8
    spread::Float64 = 0.02
    deposit_spread::Float64 = 0.01
    
    # Commercial bank params
    reserve_ratio::Float64 = 0.10
    capital_requirement::Float64 = 0.08
    initial_bank_capital::Float64 = 10_000.0
end

"""
    InvestmentParams

Parameters for firm investment decisions.

# Fields
- `profit_threshold::Float64`: Min profit rate to trigger investment
- `capacity_gap_threshold::Float64`: Min capacity utilization to trigger
- `investment_rate::Float64`: Fraction of gap to invest per period
- `depreciation_rate::Float64`: Capital depreciation per period
- `capital_productivity::Float64`: Output per unit of capital
- `max_leverage::Float64`: Max debt/equity for investment loans
- `internal_finance_rate::Float64`: Fraction of investment from retained earnings
- `dividend_rate::Float64`: Fraction of profits paid as dividends
"""
@kwdef struct InvestmentParams
    profit_threshold::Float64 = 0.02        # 2% profit rate to consider investing (easy trigger)
    capacity_gap_threshold::Float64 = 0.75  # Invest when capacity util > 75% (lower bar)
    investment_rate::Float64 = 0.08         # Fill 8% of capacity gap per period (faster)
    depreciation_rate::Float64 = 0.010      # 1% monthly = ~11% annual depreciation (realistic)
    capital_productivity::Float64 = 0.5     # Output per unit capital
    max_leverage::Float64 = 0.8             # Max debt/equity ratio (more borrowing)
    internal_finance_rate::Float64 = 0.20   # 20% from retained earnings
    investment_loan_rate::Float64 = 0.05    # 5% annual on investment loans
    dividend_rate::Float64 = 0.50           # 50% of profits as dividends (stable config)
end

"""
    ProductivityParams

Parameters for productivity growth dynamics.

# Fields
- `base_growth_rate::Float64`: Monthly TFP growth (default: 0.0005 = 0.05%/month ≈ 0.6%/year)
- `investment_boost::Float64`: Extra productivity per unit investment/capital (default: 0.001)
- `max_productivity::Float64`: Cap to prevent runaway growth (default: 10.0)
"""
@kwdef struct ProductivityParams
    base_growth_rate::Float64 = 0.0005      # 0.05%/month ≈ 0.6%/year baseline TFP growth
    investment_boost::Float64 = 0.001       # Productivity gain from investment (learning by doing)
    max_productivity::Float64 = 10.0        # Cap to prevent runaway
end

"""
    PricingParams

Parameters for dynamic markup/pricing behavior.

# Fields
- `min_markup::Float64`: Floor for markup (default: 0.05 = 5%)
- `max_markup::Float64`: Ceiling for markup (default: 0.40 = 40%)
- `markup_adjustment_speed::Float64`: How fast markup adjusts (default: 0.01 = 1%/period)
- `high_inventory_threshold::Float64`: Months of inventory to trigger price cuts (default: 3.0)
- `low_inventory_threshold::Float64`: Months of inventory to trigger price hikes (default: 1.0)
"""
@kwdef struct PricingParams
    min_markup::Float64 = 0.05              # Minimum 5% markup
    max_markup::Float64 = 0.40              # Maximum 40% markup
    markup_adjustment_speed::Float64 = 0.01 # 1% adjustment per period
    high_inventory_threshold::Float64 = 3.0 # Cut prices above 3 months inventory
    low_inventory_threshold::Float64 = 1.0  # Raise prices below 1 month inventory
end

"""
    FirmDynamicsParams

Parameters for firm entry and exit dynamics.

# Fields
- `entry_profit_threshold::Float64`: Industry profit rate to attract entry (default: 0.08)
- `exit_loss_months::Float64`: Months of losses before exit (default: 6)
- `min_entry_credit::Float64`: Minimum available credit for new firm (default: 5000.0)
- `startup_capital::Float64`: Initial capital for new firm (default: 500.0)
- `startup_cash::Float64`: Initial cash for new firm (default: 1000.0)
- `min_unemployment_for_entry::Float64`: Unemployment needed for labor (default: 0.03)
- `max_firms::Int`: Maximum number of firms allowed (default: 200)
- `entry_rate::Float64`: Max firms to create per period as % of current (default: 0.02)
"""
@kwdef struct FirmDynamicsParams
    entry_profit_threshold::Float64 = 0.10  # 10% avg profit rate attracts entry (higher bar)
    exit_loss_months::Int = 6               # Exit after 6 months of losses
    min_entry_credit::Float64 = 8000.0      # Need 8k credit available (higher)
    startup_capital::Float64 = 500.0        # New firm capital
    startup_cash::Float64 = 1000.0          # New firm cash
    min_unemployment_for_entry::Float64 = 0.04  # Need 4% unemployed for labor (more slack)
    max_firms::Int = 150                    # Population cap (lower)
    entry_rate::Float64 = 0.01              # Max 1% of firms can enter per period (slower)
    min_firm_employees::Int = 5             # Minimum employees for viability
end

#==============================================================================#
# Economy Container
#==============================================================================#

"""
    Economy

Container struct holding all economic entities.

# Fields
- `households::Vector{Household}`: All households in the economy
- `firms::Vector{Firm}`: All firms in the economy
- `bank::CentralBank`: The central bank (lender of last resort)
- `commercial_bank::CommercialBank`: Commercial bank (credit intermediation)
- `unemployment_fund::UnemploymentFund`: Automatic stabilizer fund
- `government::Government`: Fiscal policy and counter-cyclical spending
- `step::Int`: Current simulation step (month)

# Notes
The Economy container is the main data structure passed to simulation functions.
It holds mutable references to all entities and tracks the simulation step.

The commercial bank intermediates between household savers and firm borrowers,
implementing fractional reserve banking and enabling the credit multiplier.
"""
@kwdef mutable struct Economy
    households::Vector{Household} = Household[]
    firms::Vector{Firm} = Firm[]
    bank::CentralBank = CentralBank()
    commercial_bank::CommercialBank = CommercialBank()
    unemployment_fund::UnemploymentFund = UnemploymentFund()
    government::Government = Government()
    step::Int = 0
end
