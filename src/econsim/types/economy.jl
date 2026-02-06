# Economy container and parameter structs for economic simulation

include("household.jl")
include("firm.jl")
include("bank.jl")
include("commercial_bank.jl")
include("banking_sector.jl")
include("fund.jl")
include("government.jl")
include("housing.jl")
include("housing_market.jl")
include("stock_market.jl")
include("federal_reserve.jl")
include("fiscal_stimulus.jl")

#==============================================================================#
# Parameter Structs
#==============================================================================#



"""
    SectorParams

Parameters for multi-sector economy (private, contractor, nonprofit, government, religious, self_employed).
"""
@kwdef struct SectorParams
    # Employment shares (must sum to ~1.0)
    private_employment_share::Float64 = 0.695    # ~660/950
    contractor_employment_share::Float64 = 0.058  # ~55/950
    nonprofit_employment_share::Float64 = 0.080   # ~76/950
    government_employment_share::Float64 = 0.140  # ~133/950
    religious_employment_share::Float64 = 0.014   # ~13/950
    self_employed_share::Float64 = 0.014          # ~13/950

    # Government spending flow allocation (must sum to 1.0)
    govt_direct_payroll_share::Float64 = 0.50   # 50% → government establishments (was 40%, underfunded payroll)
    govt_grants_share::Float64 = 0.20           # 20% (was 25%, reduced to fund payroll)           # 25% → nonprofit grants
    govt_contracts_share::Float64 = 0.20        # 20% → contractor firms
    govt_transfers_share::Float64 = 0.10        # 10% (was 15%, reduced to fund payroll)        # 15% → household transfers

    # Wage multipliers relative to market
    private_wage_mult::Float64 = 1.0
    contractor_wage_mult::Float64 = 1.0
    nonprofit_wage_mult::Float64 = 0.85
    government_wage_mult::Float64 = 0.90
    religious_wage_mult::Float64 = 0.70
    self_employed_wage_mult::Float64 = 0.80

    # Hiring speed multipliers (1.0 = normal)
    private_hiring_speed::Float64 = 1.0
    contractor_hiring_speed::Float64 = 1.0
    nonprofit_hiring_speed::Float64 = 0.5     # 50% slower
    government_hiring_speed::Float64 = 0.7    # 30% slower
    religious_hiring_speed::Float64 = 0.3

    # Firing speed multipliers (1.0 = normal)
    private_firing_speed::Float64 = 1.0
    contractor_firing_speed::Float64 = 1.0
    nonprofit_firing_speed::Float64 = 0.5
    government_firing_speed::Float64 = 0.3    # 70% slower
    religious_firing_speed::Float64 = 0.5

    # Entry/exit rates by sector (annual rates, applied monthly)
    private_entry_rate::Float64 = 0.10        # 10%/year
    private_exit_rate::Float64 = 0.08         # 8%/year
    contractor_entry_rate::Float64 = 0.05
    contractor_exit_rate::Float64 = 0.03
    nonprofit_entry_rate::Float64 = 0.03
    nonprofit_exit_rate::Float64 = 0.02
    # government, religious, self_employed: no entry/exit (handled specially)

    # Enable/disable multi-sector (backward compat)
    enable_sectors::Bool = true
    
    # Nonprofit/Religious operations — extracted from step.jl
    nonprofit_overhead_multiplier::Float64 = 1.3     # NP operating cost multiplier over wages
    nonprofit_grant_coverage_rate::Float64 = 0.60    # Target fraction of NP costs covered by grants
    nonprofit_donation_rate::Float64 = 0.015         # Household donation rate to nonprofits
    max_donation_wealth_rate::Float64 = 0.05         # Max donation as fraction of wealth
    nonprofit_fee_coverage_rate::Float64 = 0.25      # NP fee income as fraction of operating costs
    religious_participation_rate::Float64 = 0.40     # Fraction of households donating to religion (via h.id % 5 <= 1)
    religious_tithe_rate::Float64 = 0.035            # Religious donation rate (tithing)
    
    # Government contract dynamics — extracted from step.jl
    contract_stimulus_threshold::Float64 = 0.06      # Unemployment threshold for contract stimulus
    contract_stimulus_factor::Float64 = 2.0          # Stimulus factor for contracts
    contract_stimulus_cap::Float64 = 1.3             # Maximum contract stimulus multiplier
    contract_revenue_smoothing::Float64 = 0.85       # Previous contract revenue weight (smoothing)
    max_contract_revenue_multiplier::Float64 = 1.5   # Max contract revenue relative to avg private firm
    
    # Government/Nonprofit/Religious labor management — extracted from step.jl
    govt_budget_shortfall_threshold::Float64 = 0.1   # Budget shortfall threshold for govt layoffs
    govt_shortfall_fire_threshold::Float64 = 0.2     # Budget shortfall ratio to trigger firing
    govt_hire_speed_factor::Float64 = 0.1            # Government hiring speed multiplier
    govt_fire_speed_factor::Float64 = 0.1            # Government firing speed multiplier
    nonprofit_shortfall_threshold::Float64 = 0.1     # NP budget shortfall threshold
    nonprofit_shortfall_fire_threshold::Float64 = 0.3  # NP budget shortfall ratio to trigger firing
    nonprofit_hire_speed_factor::Float64 = 0.15      # Nonprofit hiring speed multiplier
    nonprofit_fire_speed_factor::Float64 = 0.05      # Nonprofit firing speed multiplier
    religious_shortfall_fire_threshold::Float64 = 0.5  # Religious org shortfall to trigger firing
end

"""
    GovtSpendingFlow

Tracks how government spending flows through channels each step.
"""
@kwdef mutable struct GovtSpendingFlow
    total::Float64 = 0.0
    direct_payroll::Float64 = 0.0    # → government establishments
    grants::Float64 = 0.0            # → nonprofit establishments
    contracts::Float64 = 0.0         # → contractor firms (revenue)
    transfers::Float64 = 0.0         # → households directly
end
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
    base_markup::Float64 = 0.35   # 35% base markup: with depreciation, demand slack yields ~8-10% net margin at scale
    initial_wealth::Float64 = 100.0
    wealth_inequality::Float64 = 0.5
    initial_firm_cash::Float64 = 800.0   # Sufficient cash buffer to survive initial demand calibration period
    output_buffer::Float64 = 0.2  # Increased from 0.1 for more production buffer
    # Warm-start initialization knobs (tunable via API)
    init_employment_rate::Float64 = 0.930    # Initial 7% unemployment — slightly above natural rate to prevent init overshoot
    init_inventory_months::Float64 = 2.9     # Initial inventory in months of demand
    init_debt_multiplier::Float64 = 7.0      # Initial govt debt as multiple of monthly GDP
    init_loan_fraction::Float64 = 0.40       # Fraction of firms with initial loans (reduced to lower initial interest burden)
    init_loan_months::Float64 = 3.0          # Loan size in months of wage bill (reduced for healthier starts)
    init_retained_earnings::Float64 = 1.5    # Retained earnings as multiple of firm cash
    init_borrower_cash::Float64 = 1.0        # Cash multiplier for borrowing firms (1.0 = no reduction)
    init_deposit_fraction::Float64 = 0.50    # Fraction of wealth held as bank deposits
    init_stock_fraction::Float64 = 0.30      # Fraction of wealth invested in stocks
    init_warmup_debt_ratio::Float64 = 0.20   # Debt/GDP ratio after warmup reset
    sector_params::SectorParams = SectorParams()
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
    wage_adjustment_speed::Float64 = 0.02   # Moderate adjustment (reduced from 0.03 to prevent wage-price spiral at scale)
    max_wage_increase::Float64 = 0.003      # Max 0.3% monthly = ~3.6% annual cap (sustainable with ~2% inflation + 1.5% productivity)
    max_wage_decrease::Float64 = 0.005      # Max 0.5% monthly decline (asymmetric: wages stickier upward, cut faster when needed)
    downward_stickiness::Float64 = 0.5      # Downward rigidity (realistic)
    reservation_premium::Float64 = 1.05
    reservation_decay_rate::Float64 = 0.02
    # COLA (Cost-of-Living Adjustment) parameters — extracted from step.jl
    cola_base_rate::Float64 = 0.00083       # 1.0%/year — institutional wage floor
    cola_severe_slack_threshold::Float64 = 0.10  # Unemployment threshold for severe COLA dampening
    cola_severe_slack_factor::Float64 = 0.30     # COLA multiplier under severe slack
    cola_mild_slack_threshold::Float64 = 0.06    # Unemployment threshold for mild COLA dampening
    cola_dampening_factor::Float64 = 0.70        # Max COLA dampening in mild slack zone
    cola_dampening_range::Float64 = 0.04         # Unemployment range for COLA dampening (0.06-0.10)
    cola_margin_gate::Float64 = 0.10             # Profit margin threshold for full COLA
    # Wage dynamics extracted from wage_dynamics.jl
    natural_unemployment_rate::Float64 = 0.05    # Natural rate used in wage adjustment
    wage_margin_gate::Float64 = 0.15             # Margin threshold for full wage increase (tight market)
    profit_loss_cut_multiplier::Float64 = 2.0    # Wage cut speed multiplier when firm losing money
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
    # Consumption dynamics — extracted from goods_market.jl
    consumption_floor_rate::Float64 = 0.30       # Min consumption as fraction of avg wage
    mpc_investment_floor::Float64 = 0.30         # Min MPC for investment income
    mpc_investment_discount::Float64 = 0.25      # MPC reduction for investment vs wage income
    wealth_draw_rate::Float64 = 0.08             # Monthly draw rate from non-consumed wealth
    unemployed_consumption_target::Float64 = 0.80  # Target consumption fraction for unemployed
    max_wealth_draw_rate::Float64 = 0.08         # Max monthly wealth draw for unemployed
    max_wealth_draw_fraction::Float64 = 0.50     # Max fraction of wealth drawn at once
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
    
    # Working capital — extracted from credit.jl
    working_capital_buffer_months::Float64 = 3.0  # Target months of operating costs as cash buffer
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
    investment_rate::Float64 = 0.12         # Fill 12% of capacity gap per period (faster recirculation of retained earnings)
    depreciation_rate::Float64 = 0.010      # 1% monthly = ~11% annual depreciation (realistic)
    capital_productivity::Float64 = 0.5     # Output per unit capital
    max_leverage::Float64 = 0.8             # Max debt/equity ratio (more borrowing)
    internal_finance_rate::Float64 = 0.20   # 20% from retained earnings
    investment_loan_rate::Float64 = 0.05    # 5% annual on investment loans
    dividend_rate::Float64 = 0.40           # 40% of profits as dividends (S&P 500 typical; recirculates profit to demand)
    # Depreciation cost factor — extracted from step.jl Phase 13
    depreciation_cost_factor::Float64 = 0.12  # Depreciation cost per unit as fraction of wage_offer
    # Dividend distribution thresholds — extracted from step.jl Phase 13b
    low_margin_dividend_threshold::Float64 = 0.02   # Below 2% margin → reduced dividends
    low_margin_dividend_factor::Float64 = 0.3       # Pay 30% of normal dividends
    moderate_margin_dividend_threshold::Float64 = 0.05  # Below 5% margin → moderately reduced
    moderate_margin_dividend_factor::Float64 = 0.6  # Pay 60% of normal dividends
    no_dividend_cash_months::Float64 = 1.0          # Below 1 month cash → no dividends
    reduced_dividend_cash_months::Float64 = 2.0     # Below 2 months cash → reduced dividends
    reduced_dividend_cash_factor::Float64 = 0.5     # 50% dividend cut for low cash
    # Investment mechanics — extracted from investment.jl
    investment_amortization_rate::Float64 = 0.05    # 5%/month principal amortization
    capital_cost_multiplier::Float64 = 10.0         # Capital cost as multiple of monthly productivity
    max_investment_capital_rate::Float64 = 0.10     # Max investment/period as fraction of capital stock
    max_investment_revenue_rate::Float64 = 0.20     # Max investment/period as fraction of revenue
    maintenance_gap_fill_rate::Float64 = 0.05       # Fraction of capital gap filled for maintenance
    maintenance_min_cash_months::Int = 2             # Min months of wages to keep as cash reserve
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
    min_markup::Float64 = 0.15              # Minimum 15% markup (prevents race to bottom)
    max_markup::Float64 = 0.50              # Maximum 50% markup (room above target for pricing power)
    target_markup::Float64 = 0.35            # 35% target markup: mean-reversion anchor for pricing dynamics
    markup_adjustment_speed::Float64 = 0.002 # 0.2% per period from inventory signal (slower to prevent deflation)
    markup_reversion_speed::Float64 = 0.10  # 10% of gap per period toward target (strong anchor to prevent drift)
    high_inventory_threshold::Float64 = 3.0 # Cut prices above 3.0 months inventory
    # BUG 24 FIX: With inventory-aware production, firms maintain target inventory.
    # BUG 25 adjustment: target reduced from 2.0 to 1.5 months due to lower
    # goods demand after fixing the consumption budget bug. Neutral zone 0.5-3.0.
    low_inventory_threshold::Float64 = 0.5  # Raise prices below 0.5 months inventory
    # Production dynamics — extracted from step.jl
    price_cut_stickiness::Float64 = 0.5     # Downward price adjustment multiplier (firms cut prices reluctantly)
    inventory_replenishment_speed::Float64 = 0.30  # Fraction of inventory gap to replenish per period
    production_demand_buffer::Float64 = 0.05       # Extra production buffer above expected demand
    min_production_rate::Float64 = 0.50            # Min production as fraction of expected demand (keep factory running)
    price_adjustment_speed::Float64 = 0.50         # Price adjustment speed toward cost-based target
    default_capacity_utilization::Float64 = 0.72   # Default capacity utilization for non-producing firms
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
    entry_profit_threshold::Float64 = 0.05  # 5% avg profit rate attracts entry (must be genuinely profitable)
    exit_loss_months::Int = 24              # Exit after 24 months of losses (prevents bankruptcy cascades)
    min_entry_credit::Float64 = 2000.0      # Need 2000 credit available (realistic startup costs)
    startup_capital::Float64 = 500.0        # New firm capital
    startup_cash::Float64 = 500.0          # Matches initial_firm_cash
    min_unemployment_for_entry::Float64 = 0.02  # Need 2% unemployed (frictional level = labor available)
    max_firms::Int = 0                      # Population cap (0 = auto: 1.5× n_firms parameter)
    entry_rate::Float64 = 0.015              # Max 1.5% of firms can enter per period (slower to prevent overshoot)
    min_firm_employees::Int = 5             # Minimum employees for viability
    # Entry probabilities — extracted from firm_dynamics.jl
    normal_entry_probability::Float64 = 0.40     # Entry probability in normal times
    crisis_entry_probability::Float64 = 0.80     # Entry probability in crisis
    recovery_entry_probability::Float64 = 0.50   # Entry probability in recovery
    contractor_entry_chance::Float64 = 0.10      # Chance of new firm being a contractor
    self_employed_success_rate::Float64 = 0.60   # Self-employment venture success rate
    self_employed_max_rate::Float64 = 0.003      # Max self-employed as fraction of population
    # Bankruptcy thresholds — extracted from firm_dynamics.jl
    zero_employee_months::Int = 6                # Months zero-employee private firm can survive
    zero_employee_months_self::Int = 12          # Months zero-employee self-employed can survive
    chronic_small_firm_employees::Int = 2        # Min employees for chronic viability check
    chronic_small_firm_age::Int = 24             # Age threshold for chronic small firm check
    contractor_bankruptcy_months::Int = 9        # Insolvency months for contractor bankruptcy
    contractor_bankruptcy_contract_share::Float64 = 0.4  # Min govt contract share for contractor protection
end

"""
    FirmDebtParams

Parameters for firm debt and insolvency dynamics (Phase 8).

# Fields
## Leverage Limits
- `max_debt_to_revenue::Float64`: Maximum debt as multiple of annual revenue (default: 3.0)
  US corporate debt-to-revenue averages 2-3x for investment-grade firms.

## Debt Service
- `principal_repayment_rate::Float64`: Monthly principal repayment as fraction of debt (default: 0.01)
  At 1%/month, debt is fully repaid in ~8 years (with interest, longer).
- `base_interest_rate::Float64`: Base annual interest rate for new borrowing (default: 0.05)
  Individual firms may pay spreads above this based on risk.

## Insolvency Triggers
- `insolvency_months::Int`: Consecutive months of debt distress before insolvency (default: 3)
  Debt distress = unable to cover debt service from operating cash flow.
- `distress_cash_threshold::Float64`: Firm is in distress if cash < this × monthly debt service (default: 1.0)

# Notes
Firm insolvency cascades:
1. Revenue declines → can't cover debt service
2. After `insolvency_months` of distress → firm becomes insolvent
3. Insolvent firms: lay off all workers, default on loans
4. Defaults become bank bad debt (tracked for Phase 10 banking sector)

Debt service = interest + principal repayment, paid before dividends.
This creates financial fragility: leveraged firms are first to fail in downturns.
"""
@kwdef struct FirmDebtParams
    # Leverage limits
    max_debt_to_revenue::Float64 = 3.0        # Max debt = 3x annual revenue
    
    # Debt service
    principal_repayment_rate::Float64 = 0.01  # 1%/month principal paydown (~12%/year)
    base_interest_rate::Float64 = 0.05        # 5% annual base rate
    
    # Insolvency triggers
    insolvency_months::Int = 6                # Months of distress before failure (longer to survive cyclical downturns)
    distress_cash_threshold::Float64 = 0.5    # Distressed if cash < 0.5x monthly debt service (more forgiving)
    
    # Partial payment — extracted from step.jl
    partial_payment_retention::Float64 = 0.8  # Fraction of cash used for partial debt payment (keep 20% for operations)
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
    existing_wage_catch_up::Float64 = 0.3    # Existing wages move 30% toward posted per month
    
    # Sector-specific search behavior — extracted from job_search.jl
    govt_search_multiplier::Float64 = 0.2        # Government workers search at 20% rate
    nonprofit_search_multiplier::Float64 = 0.25  # Nonprofit workers search at 25% rate
    religious_search_multiplier::Float64 = 0.1   # Religious workers search at 10% rate
    
    # Sustainable wage growth — extracted from job_search.jl
    sustainable_wage_growth_rate::Float64 = 0.0015  # Max sustainable monthly wage growth (0.15%/month)
    sustainable_margin_gate::Float64 = 0.10         # Margin threshold for full sustainable wage growth
    min_posted_wage::Float64 = 5.0                  # Floor for posted wages
    max_wage_productivity_fraction::Float64 = 0.9   # Max wage as fraction of price × productivity
    contractor_capacity_multiplier::Float64 = 1.2   # Max contractor employees as multiple of initial
    
    # Layoff rate — extracted from labor_market.jl
    max_layoff_rate::Float64 = 0.02            # Max fraction of workforce laid off per period (prevents cascading spirals)
    
    # Natural separation rates by sector — extracted from labor_market.jl
    private_separation_rate::Float64 = 0.020       # Monthly private sector separation rate
    govt_separation_rate::Float64 = 0.010          # Monthly government sector separation rate
    nonprofit_separation_rate::Float64 = 0.008     # Monthly nonprofit sector separation rate
    religious_separation_rate::Float64 = 0.005     # Monthly religious org separation rate
    self_employed_separation_rate::Float64 = 0.002 # Monthly self-employed separation rate
    
    # Hiring mechanics — extracted from labor_market.jl
    hiring_match_probability::Float64 = 0.50       # Probability of successful hiring match
    vacancy_fill_rate::Float64 = 0.30              # Fraction of vacancies fillable per period
    min_hire_positions::Int = 2                     # Minimum positions a firm can fill per period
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
    max_rent_increase::Float64 = 0.01       # Max 5% rent increase per month
    max_rent_decrease::Float64 = 0.005       # Max 2% rent decrease per month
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
- `banking_sector::BankingSector`: Individual banks with balance sheets (Phase 10)
- `unemployment_fund::UnemploymentFund`: Automatic stabilizer fund
- `government::Government`: Fiscal policy and counter-cyclical spending
- `housing::HousingSector`: Housing/real estate sector (non-tradable, rising prices)
- `step::Int`: Current simulation step (month)

# Notes
The Economy container is the main data structure passed to simulation functions.
It holds mutable references to all entities and tracks the simulation step.

The commercial bank intermediates between household savers and firm borrowers,
implementing fractional reserve banking and enabling the credit multiplier.

The banking_sector (Phase 10) tracks 13 individual banks with real US market shares.
Banks hold mortgage and firm loans, and can become insolvent from bad debt.
Insolvent banks stop lending, creating credit crunch dynamics.

The housing sector provides a crucial inflation anchor - unlike manufactured goods
where productivity gains reduce prices, housing prices rise with wages, preventing
the deflation death spiral that would otherwise occur.
"""
@kwdef mutable struct Economy
    households::Vector{Household} = Household[]
    firms::Vector{Firm} = Firm[]
    bank::CentralBank = CentralBank()
    commercial_bank::CommercialBank = CommercialBank()
    banking_sector::BankingSector = BankingSector()
    unemployment_fund::UnemploymentFund = UnemploymentFund()
    government::Government = Government()
    housing::HousingSector = HousingSector()
    housing_market::HousingMarket = HousingMarket()
    stock_market::StockMarket = StockMarket()
    federal_reserve::FederalReserve = FederalReserve()  # Phase 11: Fed & Crisis Mechanics
    stimulus_state::StimulusState = StimulusState()     # Phase 12: Fiscal Stimulus
    govt_spending_flow::GovtSpendingFlow = GovtSpendingFlow()
    step::Int = 0
end
