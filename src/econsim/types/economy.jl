# Economy container and parameter structs for economic simulation

include("household.jl")
include("firm.jl")
include("bank.jl")
include("commercial_bank.jl")
include("fund.jl")
include("government.jl")
include("housing.jl")

#==============================================================================#
# Sector Types (Phase B — must precede parameter structs that reference them)
#==============================================================================#

"""
    SectorConfig

Defines properties of an economic sector.
"""
@kwdef struct SectorConfig
    name::Symbol = :general                 # :knowledge, :physical, :hybrid, :ai_native
    ai_susceptibility::Float64 = 0.0        # 0.0-1.0, fraction of jobs automatable by AI
    base_productivity_mult::Float64 = 1.0   # Productivity relative to base_productivity
    wage_premium::Float64 = 1.0             # Wage relative to base_wage (knowledge = 1.5, physical = 0.85)
    initial_firm_fraction::Float64 = 1.0    # What fraction of firms start in this sector
    initial_worker_fraction::Float64 = 1.0  # What fraction of workers have skills here
end

"""
    SectorParams

Parameters for sectoral heterogeneity. When enabled=false (default), all firms
are in sector :general and behavior is identical to the pre-sector model.
"""
@kwdef struct SectorParams
    enabled::Bool = false

    sectors::Vector{SectorConfig} = [SectorConfig()]  # Default: single :general sector

    # Cross-sector labor mobility
    cross_sector_search_prob::Float64 = 0.03   # Monthly prob unemployed worker searches outside own sector
    retraining_months::Int = 6                  # Months of unemployment before eligible for cross-sector hiring
    retraining_success_prob::Float64 = 0.10     # Monthly prob of successful cross-sector match

    # New firm entry by sector
    entry_sector_profit_weight::Float64 = 0.7   # How much sector profitability affects entry sector choice
end

"""
    default_ai_sectors() -> Vector{SectorConfig}

Default sector configurations for AI displacement scenarios.
"""
function default_ai_sectors()
    return [
        SectorConfig(name=:knowledge,  ai_susceptibility=0.95, base_productivity_mult=1.3,
                     wage_premium=1.5,  initial_firm_fraction=0.30, initial_worker_fraction=0.30),
        SectorConfig(name=:physical,   ai_susceptibility=0.10, base_productivity_mult=0.85,
                     wage_premium=0.85, initial_firm_fraction=0.35, initial_worker_fraction=0.40),
        SectorConfig(name=:hybrid,     ai_susceptibility=0.50, base_productivity_mult=1.0,
                     wage_premium=1.0,  initial_firm_fraction=0.25, initial_worker_fraction=0.25),
        SectorConfig(name=:ai_native,  ai_susceptibility=0.0,  base_productivity_mult=2.0,
                     wage_premium=1.8,  initial_firm_fraction=0.10, initial_worker_fraction=0.05),
    ]
end

#==============================================================================#
# AI Adoption Types (Phase B2)
#==============================================================================#

"""
    AIAdoptionParams

Parameters for endogenous AI adoption. When enabled=false (default), no AI
adoption occurs and the economy behaves identically to the pre-AI model.
Scenarios activate this by setting enabled=true.
"""
@kwdef struct AIAdoptionParams
    enabled::Bool = false                          # Toggle — false = no AI adoption at all
    start_period::Int = 60                         # Month when AI becomes available (default: year 5)
    base_cost_per_worker::Float64 = 50.0           # Capital cost to automate one worker-equivalent
    profitability_threshold::Float64 = 0.05        # Min profit rate to consider adoption
    competitor_pressure_weight::Float64 = 0.3      # How much sector adoption rate pushes others
    adoption_decision_prob::Float64 = 0.10         # Monthly prob of a non-adopting firm considering it
    learning_curve_months::Int = 12                # Months to reach full AI productivity after starting
    ai_productivity_multiplier::Float64 = 4.0      # Max productivity multiplier at full adoption
    displacement_speed::Float64 = 0.05             # Max fraction of workforce displaced per month
    ai_maintenance_cost_rate::Float64 = 0.02       # Monthly maintenance cost as fraction of AI capital
end

#==============================================================================#
# Public Ownership Types (Phase B3)
#==============================================================================#

"""
    PublicOwnershipParams

Parameters for public ownership scenario. When enabled=false (default),
all firms are private and behavior is identical to the pre-public-ownership model.
"""
@kwdef struct PublicOwnershipParams
    enabled::Bool = false
    nationalization_adoption_threshold::Float64 = 0.5   # AI adoption level to trigger nationalization
    nationalization_profit_threshold::Float64 = 0.20    # Profit margin to trigger nationalization
    public_markup::Float64 = 0.02                       # Public firms' markup (near cost)
    public_wage_floor::Float64 = 1.0                    # Public firm wage as multiple of sector avg (>= 1.0)
    min_hours::Float64 = 0.50                           # Minimum hours per worker (half time)
    hours_reduction_speed::Float64 = 0.05               # Monthly fraction of hours gap closed
    nationalization_rate::Int = 2                        # Max firms nationalized per period
end

"""
    UBIParams

Parameters for Universal Basic Income. When enabled=false (default),
no UBI payments occur. This struct allows UBI to be activated directly
via API params (complementing the scenario-system UBI).
"""
@kwdef struct UBIParams
    enabled::Bool = false
    start_period::Int = 72                     # Month when UBI begins (default: year 6)
    amount_per_household::Float64 = 5.0        # Monthly UBI payment per household
    funding_source::Symbol = :deficit          # :deficit or :corporate_tax
    corporate_tax_increase::Float64 = 0.10     # If funding_source == :corporate_tax
end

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
    n_firms::Int = 80
    base_wage::Float64 = 10.0
    base_productivity::Float64 = 1.0
    base_markup::Float64 = 0.172  # Warm-start: matches steady-state avg markup
    initial_wealth::Float64 = 100.0
    wealth_inequality::Float64 = 0.5
    initial_firm_cash::Float64 = 500.0   # Sweep-optimized: forces firms to use banking system from start
    output_buffer::Float64 = 0.2  # Increased from 0.1 for more production buffer
    # Warm-start initialization knobs (tunable via API)
    init_employment_rate::Float64 = 0.965    # Initial fraction employed
    init_inventory_months::Float64 = 2.9     # Initial inventory in months of demand
    init_debt_multiplier::Float64 = 7.0      # Initial govt debt as multiple of monthly GDP
    init_loan_fraction::Float64 = 0.30       # Fraction of firms with initial loans
    init_loan_months::Float64 = 2.0          # Loan size in months of wage bill
    init_retained_earnings::Float64 = 1.5    # Retained earnings as multiple of firm cash
    init_borrower_cash::Float64 = 1.0        # Cash multiplier for borrowing firms (1.0 = no reduction)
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
    target_months::Float64 = 1.5      # BUG 25 compensation: lower demand → less inventory needed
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
    dividend_rate::Float64 = 0.20           # 20% of profits as dividends (retain more for stability)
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
    min_markup::Float64 = 0.10              # Minimum 10% markup
    max_markup::Float64 = 0.30              # Maximum 30% markup
    target_markup::Float64 = 0.172           # Natural/equilibrium markup (mean-reversion target)
    markup_adjustment_speed::Float64 = 0.005 # 0.5% per period from inventory signal (weak)
    markup_reversion_speed::Float64 = 0.10  # 10% of gap per period toward target (STRONG)
    high_inventory_threshold::Float64 = 3.0 # Cut prices above 3.0 months inventory
    # BUG 24 FIX: With inventory-aware production, firms maintain target inventory.
    # BUG 25 adjustment: target reduced from 2.0 to 1.5 months due to lower
    # goods demand after fixing the consumption budget bug. Neutral zone 0.5-3.0.
    low_inventory_threshold::Float64 = 0.5  # Raise prices below 0.5 months inventory

    # Competition-driven markup erosion (D5 resolution, Phase B4)
    # When sectors+AI enabled, sector-wide AI adoption lowers effective target markup
    competition_markup_floor::Float64 = 0.02           # Absolute minimum markup
    markup_target_competition_sensitivity::Float64 = 0.5  # How much sector AI adoption lowers target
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
    entry_profit_threshold::Float64 = 0.05  # 5% avg profit rate attracts entry (realistic barrier)
    exit_loss_months::Int = 18              # Exit after 18 months of losses (more forgiving)
    min_entry_credit::Float64 = 2000.0      # Need 2000 credit available (realistic startup costs)
    startup_capital::Float64 = 500.0        # New firm capital
    startup_cash::Float64 = 500.0          # Matches initial_firm_cash
    min_unemployment_for_entry::Float64 = 0.08  # Need 8% unemployed — entry at full employment fragments market
    max_firms::Int = 95                    # Population cap (~19% above initial 80)
    entry_rate::Float64 = 0.01              # Max 1% of firms can enter per period (conservative)
    min_firm_employees::Int = 5             # Minimum employees for viability
end

"""
    JobSearchParams

Parameters for agent-based job search and wage posting.

# Worker Search Behavior
- `employed_search_prob::Float64`: Probability employed worker searches (default: 0.1 = 10%/month)
- `unemployed_search_prob::Float64`: Probability unemployed worker searches (default: 1.0 = always)
- `search_sample_size::Int`: Number of firms sampled per search (default: 3)
- `quit_threshold::Float64`: Quit if offer > current wage × (1 + threshold) (default: 0.10)
- `min_tenure_to_quit::Int`: Months before worker can quit (default: 3)

# Firm Wage Adjustment
- `wage_posting_adjustment::Float64`: Max posted wage change per period (default: 0.02)
- `target_turnover::Float64`: "Normal" monthly turnover rate (default: 0.02)
- `turnover_ema_alpha::Float64`: Smoothing for turnover rate (default: 0.3)
- `raise_existing_wages::Bool`: Whether to raise wages for existing employees (default: true)
- `existing_wage_catch_up::Float64`: How fast existing wages catch up to posted (default: 0.5)
"""
@kwdef struct JobSearchParams
    # Worker search behavior
    employed_search_prob::Float64 = 0.10    # 10% of employed workers search each month
    unemployed_search_prob::Float64 = 1.0   # All unemployed search
    search_sample_size::Int = 3             # Sample 3 firms when searching
    quit_threshold::Float64 = 0.10          # Quit if offer is 10% better
    min_tenure_to_quit::Int = 3             # Must work 3 months before quitting
    
    # Firm wage adjustment (TUNED DOWN to avoid wage-price spiral)
    wage_posting_adjustment::Float64 = 0.005 # Max 0.5% change per period (~6%/year max)
    target_turnover::Float64 = 0.02          # 2% monthly turnover is "normal"
    turnover_ema_alpha::Float64 = 0.3        # Smoothing factor for turnover rate
    raise_existing_wages::Bool = true        # Raise wages for current employees
    existing_wage_catch_up::Float64 = 0.3    # Existing wages move 30% toward posted (slower)
end

"""
    HousingParams

Parameters for housing sector dynamics.

# Fields
- `rent_to_income_target::Float64`: Target rent as fraction of income (default: 0.30)
- `vacancy_target::Float64`: Target vacancy rate (default: 0.05)
- `construction_rate::Float64`: New units per month as fraction (default: 0.002)
- `operating_cost_rate::Float64`: Landlord operating costs as fraction of rent (default: 0.30)
- `landlord_share::Float64`: Fraction of households who are landlords (default: 0.30)
"""
@kwdef struct HousingParams
    rent_to_income_target::Float64 = 0.30   # 30% of income to rent
    vacancy_target::Float64 = 0.05          # 5% natural vacancy
    construction_rate::Float64 = 0.002      # 0.2% new units per month
    operating_cost_rate::Float64 = 0.30     # 30% of rent is costs
    landlord_share::Float64 = 0.30          # Top 30% are landlords
    max_rent_increase::Float64 = 0.05       # Max 5% rent increase per month
    max_rent_decrease::Float64 = 0.02       # Max 2% rent decrease per month
end

#==============================================================================#
# Fiscal Policy Parameters (extracted from step.jl magic numbers)
#==============================================================================#

"""
    FiscalPolicyParams

Parameters for COLA adjustments, government spending rules, debt management,
and government employment. Extracted from hardcoded values in step.jl.

# COLA (Cost-of-Living Adjustment)
Inflation expectations anchored at target rate. Scales with labor market conditions.

# Spending Rules
Counter-cyclical spending with caps, floors, and debt consolidation triggers.

# Government Employment
Employer of last resort with hiring/release thresholds.
"""
@kwdef struct FiscalPolicyParams
    # COLA parameters
    cola_target_annual::Float64 = 0.00145       # 1.75%/year monthly rate (step.jl:389)
    cola_severe_slack_threshold::Float64 = 0.10  # Unemployment above this = severe (step.jl:393)
    cola_severe_slack_multiplier::Float64 = 0.30 # COLA retained in severe slack (step.jl:397)
    cola_moderate_slack_threshold::Float64 = 0.07 # Upper threshold for moderate slack (step.jl:398)
    cola_tight_labor_threshold::Float64 = 0.04   # Below this = tight labor (step.jl:401)
    cola_tight_labor_multiplier::Float64 = 1.5   # COLA multiplier in tight labor (step.jl:403)

    # Government wage
    govt_wage_multiplier::Float64 = 0.80         # Govt wage as fraction of private avg (step.jl:479)

    # Spending multiplier
    spending_multiplier_cap::Float64 = 2.5       # Max counter-cyclical multiplier (step.jl:571)
    boom_surplus_multiplier::Float64 = 5.0       # Spending reduction speed in booms (step.jl:581)
    spending_multiplier_floor::Float64 = 0.70    # Min spending as fraction of base (step.jl:582)
    max_spending_gdp_fraction::Float64 = 0.50    # Max spending as fraction of monthly GDP (step.jl:587)

    # Potential GDP tracking
    potential_gdp_up_speed::Float64 = 0.10       # Adjustment speed when GDP > potential (step.jl:549)
    potential_gdp_down_speed::Float64 = 0.01     # Adjustment speed when GDP < potential (step.jl:553)

    # Debt consolidation
    mild_consolidation_threshold::Float64 = 0.60  # Debt/GDP ratio for mild consolidation (step.jl:610)
    mild_consolidation_rate::Float64 = 0.125      # Rate factor for mild consolidation (step.jl:613)
    mild_consolidation_cap::Float64 = 0.05        # Max spending reduction for mild (step.jl:613)
    moderate_consolidation_threshold::Float64 = 1.0 # Debt/GDP ratio for moderate consolidation (step.jl:605)
    moderate_consolidation_rate::Float64 = 0.10   # Rate factor for moderate consolidation (step.jl:608)
    moderate_consolidation_cap::Float64 = 0.10    # Max spending reduction for moderate (step.jl:608)
    severe_debt_threshold::Float64 = 2.5          # Debt/GDP ratio for severe brake (step.jl:620)
    crisis_debt_threshold::Float64 = 3.0          # Debt/GDP ratio for hard brake (step.jl:618)
    debt_hard_cap::Float64 = 3.0                  # Debt/GDP ratio for debt restructuring (step.jl:1178)
    debt_restructuring_target::Float64 = 2.5      # Target after restructuring (step.jl:1181)

    # Government employment
    max_govt_employment_fraction::Float64 = 0.15  # Max govt employees as % of workforce (step.jl:1024)
    govt_hiring_threshold::Float64 = 0.10         # Unemployment to trigger hiring (step.jl:1026)
    govt_hiring_target_unemp::Float64 = 0.05      # Target unemployment for hiring calc (step.jl:1028)
    govt_hiring_rate::Float64 = 0.15              # Fraction of excess unemployed hired per period (step.jl:1029)
    govt_max_hires_per_period::Int = 30           # Cap on new govt hires per period (step.jl:1030)
    govt_release_threshold::Float64 = 0.07        # Start releasing govt workers below this (step.jl:1054)
    govt_release_rate::Float64 = 0.05             # Monthly release rate (step.jl:1057)
    govt_aggressive_release_threshold::Float64 = 0.05 # More aggressive release below this (step.jl:1060)
    govt_aggressive_release_rate::Float64 = 0.10  # Aggressive monthly release rate (step.jl:1061)

    # Bank health management (monetary policy backstop)
    bank_emergency_min_capital::Float64 = 2000.0  # Min capital after emergency injection (step.jl:1109)
    bank_min_capital_ratio::Float64 = 0.10        # Target capital ratio (step.jl:1126)
    bank_min_target_capital::Float64 = 3000.0     # Absolute minimum target capital (step.jl:1127)
    bank_min_lending_capacity::Float64 = 2000.0   # Minimum lending capacity (step.jl:1128)
    bank_max_injection_per_period::Float64 = 5000.0 # Cap on proactive injection (step.jl:1139)
    bank_reserve_injection_ratio::Float64 = 0.3   # Reserve fraction of injection (step.jl:1143)
    bank_bad_debt_writeoff_rate::Float64 = 0.05   # Monthly writeoff of provisions (step.jl:1153)
    bank_reserve_floor_ratio::Float64 = 0.15      # Min reserve/deposit ratio (step.jl:1158)
end

#==============================================================================#
# Production Parameters (extracted from step.jl magic numbers)
#==============================================================================#

"""
    ProductionParams

Parameters for production targeting, inventory replenishment, and price adjustment.
Extracted from hardcoded values in step.jl Phase 5.
"""
@kwdef struct ProductionParams
    inventory_replenishment_speed::Float64 = 0.30 # Fraction of inventory gap to fill per period (step.jl:270)
    production_buffer::Float64 = 0.05             # Extra production beyond expected demand (step.jl:274)
    min_production_rate::Float64 = 0.50           # Min production as fraction of expected demand (step.jl:277)
    price_adjustment_speed::Float64 = 0.10        # Monthly price adjustment toward cost-based (step.jl:309)
    depreciation_cost_wage_multiplier::Float64 = 10.0 # Capital cost per unit = wage * this (step.jl:811)
    depreciation_cost_floor::Float64 = 10.0       # Min capital cost per unit (step.jl:811)
end

#==============================================================================#
# Labor Market Parameters (consolidated from labor_market.jl constants)
#==============================================================================#

"""
    LaborMarketParams

Parameters for labor market dynamics: demand forecasting, workforce adjustment,
hiring friction, and separation rates. Consolidates module-level constants from
labor_market.jl and hiring cap logic.
"""
@kwdef struct LaborMarketParams
    # Demand forecasting
    sales_history_length::Int = 6                 # Periods of sales history to maintain
    ema_alpha::Float64 = 0.3                      # EMA smoothing factor (labor_market.jl:17)
    ema_alpha_rising::Float64 = 0.40              # Faster EMA alpha for rising sales (labor_market.jl:80)

    # Workforce adjustment rates
    max_workforce_change_rate::Float64 = 0.10     # Max workforce change per period (labor_market.jl:23)
    max_layoff_rate::Float64 = 0.05               # Max layoff fraction per period (labor_market.jl:29)

    # Natural separations
    natural_separation_rate::Float64 = 0.016      # Monthly separation rate (labor_market.jl:558)

    # Hiring friction
    match_probability::Float64 = 0.50             # Fraction of eligible matches that hire (labor_market.jl:483)
    min_months_to_hire::Int = 3                   # Months unemployed before hireable (labor_market.jl:478)
    max_vacancy_fill_rate::Float64 = 0.30         # Max fraction of vacancies filled per period (labor_market.jl:457)
    min_hires_per_firm::Int = 2                   # Min positions a firm can fill per period (labor_market.jl:457)
    min_hires_economy::Int = 10                   # Economy-wide minimum hires per period (labor_market.jl:448)

    # Counter-cyclical hiring caps (unemployment-dependent)
    cap_rate_high_unemp::Float64 = 0.020          # Hiring cap rate when unemp > 9% (labor_market.jl:429)
    cap_rate_moderate_unemp::Float64 = 0.015      # Base hiring cap for moderate slack (labor_market.jl:432)
    cap_rate_normal::Float64 = 0.015              # Normal labor market cap (labor_market.jl:446)
    cap_rate_tight::Float64 = 0.010               # Very tight labor cap (labor_market.jl:444)
    cap_rate_very_tight::Float64 = 0.008          # Extremely tight labor cap (labor_market.jl:443)
    cap_rate_frictional::Float64 = 0.005          # Near frictional floor cap (labor_market.jl:437)

    # Hiring cap unemployment thresholds
    high_unemp_threshold::Float64 = 0.09          # Above this = high unemployment (labor_market.jl:427)
    moderate_unemp_threshold::Float64 = 0.07      # Above this = moderate slack (labor_market.jl:430)
    tight_threshold::Float64 = 0.045              # Below this = very tight (labor_market.jl:441)
    very_tight_threshold::Float64 = 0.04          # Below this = extremely tight (labor_market.jl:438)
    frictional_threshold::Float64 = 0.032         # Below this = frictional floor (labor_market.jl:433)

    # Supply-constrained demand adjustment
    capacity_util_threshold::Float64 = 0.90       # Capacity util to trigger demand boost (labor_market.jl:106)
    supply_constrained_demand_boost::Float64 = 1.20 # Demand multiplier when supply-constrained (labor_market.jl:111)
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
- `housing::HousingSector`: Housing/real estate sector (non-tradable, rising prices)
- `step::Int`: Current simulation step (month)

# Notes
The Economy container is the main data structure passed to simulation functions.
It holds mutable references to all entities and tracks the simulation step.

The commercial bank intermediates between household savers and firm borrowers,
implementing fractional reserve banking and enabling the credit multiplier.

The housing sector provides a crucial inflation anchor - unlike manufactured goods
where productivity gains reduce prices, housing prices rise with wages, preventing
the deflation death spiral that would otherwise occur.
"""
@kwdef mutable struct Economy
    households::Vector{Household} = Household[]
    firms::Vector{Firm} = Firm[]
    bank::CentralBank = CentralBank()
    commercial_bank::CommercialBank = CommercialBank()
    unemployment_fund::UnemploymentFund = UnemploymentFund()
    government::Government = Government()
    housing::HousingSector = HousingSector()
    step::Int = 0
end
