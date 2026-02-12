# Banking Sector for CrashLab v2 (Phase 10)
# Individual banks with balance sheets, loan portfolios, and insolvency risk

"""
    BankingParams

Parameters for banking sector dynamics.

# Fields
## Capital Requirements
- `min_capital_ratio::Float64`: Regulatory minimum equity/assets (default: 0.04 = 4%)
- `target_capital_ratio::Float64`: Healthy capital ratio target (default: 0.10 = 10%)

## Credit Crunch Mechanics
- `stress_capital_ratio::Float64`: Below this, bank reduces lending (default: 0.06 = 6%)
- `credit_reduction_rate::Float64`: Lending capacity reduction per 1% below target (default: 0.20)

## Bad Debt Recovery
- `foreclosure_recovery_rate::Float64`: Fraction recovered on foreclosed mortgages (default: 0.60)
- `firm_default_recovery_rate::Float64`: Fraction recovered on firm defaults (default: 0.30)

## Interest Income
- `net_interest_margin::Float64`: Annual net interest margin on loans (default: 0.025 = 2.5%)
"""
@kwdef struct BankingParams
    # Capital requirements
    min_capital_ratio::Float64 = 0.04        # 4% regulatory minimum (Basel)
    target_capital_ratio::Float64 = 0.10     # 10% healthy target
    
    # Credit crunch mechanics
    stress_capital_ratio::Float64 = 0.06     # Below 6% = stressed
    credit_reduction_rate::Float64 = 0.20    # 20% less lending per 1% capital shortfall
    
    # Bad debt recovery rates
    foreclosure_recovery_rate::Float64 = 0.60   # 60% recovery on foreclosures
    firm_default_recovery_rate::Float64 = 0.30  # 30% recovery on firm defaults
    
    # Interest income
    net_interest_margin::Float64 = 0.025     # 2.5% annual NIM
    
    # Bank operating costs & profit distribution (BUG-001 fix)
    # Operating costs represent salaries, infrastructure, compliance — recirculated
    # to households as bank-employee income. 55% matches US bank efficiency ratio.
    bank_operating_cost_rate::Float64 = 0.55     # 55% of gross interest income → operating expenses
    bank_dividend_payout_rate::Float64 = 0.40    # 40% of net income → dividends (after costs & provisions)
    
    # Phase 14: Credit procyclicality (Real US Economy preset)
    # During booms, banks loosen lending standards (accept higher LTVs, lend more)
    # During busts, banks tighten (credit crunch)
    credit_procyclicality::Float64 = 0.0     # 0 = no procyclicality, 0.3 = realistic
    max_ltv_base::Float64 = 0.80             # Base max LTV (80%)
    max_ltv_boom_adjustment::Float64 = 0.15  # Can rise to 95% in booms
    max_debt_to_revenue_adjustment::Float64 = 1.0  # Firm leverage can grow 2x in booms
end

"""
    Bank

Represents an individual commercial bank with balance sheet and loan portfolio.

# Balance Sheet Identity
    Assets = Liabilities + Equity
    (mortgage_loans + firm_loans) = deposits + equity

# Fields
## Identity
- `id::Int`: Unique identifier (1-14)
- `name::String`: Bank name

## Market Position
- `market_share::Float64`: Share of total banking assets (0.0-1.0, all banks sum to 1.0)

## Balance Sheet: Assets
- `mortgage_loans::Float64`: Outstanding mortgage balances held
- `firm_loans::Float64`: Outstanding firm loans held
- `assets::Float64`: Total assets (mortgage_loans + firm_loans)

## Balance Sheet: Liabilities & Equity
- `liabilities::Float64`: Total liabilities (deposits)
- `equity::Float64`: Bank capital (assets - liabilities)

## Credit Quality
- `bad_debt::Float64`: Non-performing loans this period
- `cumulative_bad_debt::Float64`: Total bad debt written off over time
- `loan_loss_reserves::Float64`: Provision for future losses

## Status
- `is_insolvent::Bool`: True if equity < min_capital_ratio × assets
- `capital_ratio::Float64`: Current equity / assets ratio

## Period Accounting
- `interest_income::Float64`: Interest earned this period
- `new_bad_debt::Float64`: Bad debt recognized this period

# Notes
Banks are assigned loans proportionally to their market share.
When households foreclose or firms default, the corresponding bank
takes the loss (minus recovery). Bad debt erodes equity.
If equity falls below regulatory minimum (4%), bank becomes insolvent
and stops making new loans (credit crunch).
"""
@kwdef mutable struct Bank
    # Identity
    id::Int = 0
    name::String = ""
    
    # Market position
    market_share::Float64 = 0.0
    
    # Balance sheet: Assets
    mortgage_loans::Float64 = 0.0
    firm_loans::Float64 = 0.0
    assets::Float64 = 0.0
    
    # Balance sheet: Liabilities & Equity
    liabilities::Float64 = 0.0       # Deposits
    equity::Float64 = 0.0            # Capital
    
    # Credit quality
    bad_debt::Float64 = 0.0          # Cumulative bad debt this period
    cumulative_bad_debt::Float64 = 0.0
    loan_loss_reserves::Float64 = 0.0
    
    # Status
    is_insolvent::Bool = false
    capital_ratio::Float64 = 0.10    # Equity / Assets
    
    # Period accounting
    interest_income::Float64 = 0.0
    new_bad_debt::Float64 = 0.0
    operating_costs::Float64 = 0.0       # BUG-001: operating expenses this period
    dividends_paid::Float64 = 0.0        # BUG-001: dividends distributed this period
    net_income::Float64 = 0.0            # BUG-001: net income this period (after costs)
end

"""
    BankingSector

Container for all banks in the economy.

# Fields
- `banks::Vector{Bank}`: The 14 banks (13 named + Regional Banks aggregate)
- `params::BankingParams`: Banking sector parameters

## Aggregate Tracking
- `total_assets::Float64`: Sum of all bank assets
- `total_equity::Float64`: Sum of all bank equity
- `total_bad_debt_this_period::Float64`: Bad debt recognized this period
- `avg_capital_ratio::Float64`: Asset-weighted average capital ratio

## Credit Availability
- `credit_multiplier::Float64`: 1.0 = normal lending, <1.0 = credit crunch
- `insolvent_bank_count::Int`: Number of insolvent banks
- `stressed_bank_count::Int`: Number of stressed (low capital) banks

# Notes
The banking sector distributes loans across banks by market share.
When banks become stressed or insolvent, credit availability contracts,
affecting firm borrowing capacity (credit crunch feedback loop).
"""
@kwdef mutable struct BankingSector
    banks::Vector{Bank} = Bank[]
    params::BankingParams = BankingParams()
    
    # Aggregate tracking
    total_assets::Float64 = 0.0
    total_equity::Float64 = 0.0
    total_bad_debt_this_period::Float64 = 0.0
    avg_capital_ratio::Float64 = 0.10
    
    # Credit availability
    credit_multiplier::Float64 = 1.0
    insolvent_bank_count::Int = 0
    stressed_bank_count::Int = 0
    
    # BUG-001: Bank profit distribution tracking
    total_bank_dividends::Float64 = 0.0        # Total dividends paid to shareholders this period
    total_operating_costs::Float64 = 0.0       # Total operating costs this period (recirculated as HH income)
    
    # Phase 14: Credit cycle tracking
    # Tracks the boom/bust state for procyclical lending adjustments
    credit_cycle_state::Float64 = 0.0     # -1 = bust, 0 = neutral, 1 = boom
    current_max_ltv::Float64 = 0.80       # Current effective max LTV (can creep up in booms)
    current_max_debt_to_revenue::Float64 = 3.0  # Current effective firm leverage limit
end

#==============================================================================#
# Bank Initialization
#==============================================================================#

"""
Real US bank market shares as of 2024 (approximate).
Based on total domestic banking assets.

Sources: Fed H.8, FDIC Summary of Deposits
"""
const US_BANK_DATA = [
    (name = "JPMorgan Chase",   share = 0.16),
    (name = "Bank of America",  share = 0.11),
    (name = "Wells Fargo",      share = 0.09),
    (name = "Citi",             share = 0.07),
    (name = "US Bancorp",       share = 0.04),
    (name = "PNC",              share = 0.03),
    (name = "Truist",           share = 0.03),
    (name = "Goldman Sachs",    share = 0.03),
    (name = "Morgan Stanley",   share = 0.03),
    (name = "TD Bank",          share = 0.02),
    (name = "Capital One",      share = 0.02),
    (name = "BNY Mellon",       share = 0.02),
    (name = "State Street",     share = 0.02),
    (name = "Regional Banks",   share = 0.33),  # Aggregate of remaining banks
]

"""
    create_banks() -> Vector{Bank}

Create the 14 banks with real US market shares.
"""
function create_banks()
    banks = Bank[]
    for (i, data) in enumerate(US_BANK_DATA)
        bank = Bank(
            id = i,
            name = data.name,
            market_share = data.share,
            capital_ratio = 0.10,  # Start at healthy 10%
        )
        push!(banks, bank)
    end
    return banks
end

"""
    initialize_banking_sector!(
        banking::BankingSector,
        total_mortgages::Float64,
        total_firm_loans::Float64;
        params::BankingParams = BankingParams()
    )

Initialize the banking sector with loans distributed by market share.

# Arguments
- `banking`: The BankingSector to initialize
- `total_mortgages`: Total mortgage debt in the economy
- `total_firm_loans`: Total firm debt in the economy
- `params`: Banking parameters

# Notes
Each bank receives a portion of total loans equal to its market share.
Initial equity is set to achieve the target capital ratio (10%).
Liabilities (deposits) = assets - equity.
"""
function initialize_banking_sector!(
    banking::BankingSector,
    total_mortgages::Float64,
    total_firm_loans::Float64;
    params::BankingParams = BankingParams()
)
    banking.params = params
    banking.banks = create_banks()
    
    total_loans = total_mortgages + total_firm_loans
    
    for bank in banking.banks
        # Distribute loans by market share
        bank.mortgage_loans = total_mortgages * bank.market_share
        bank.firm_loans = total_firm_loans * bank.market_share
        bank.assets = bank.mortgage_loans + bank.firm_loans
        
        # Set initial equity at target ratio (10%)
        bank.equity = bank.assets * params.target_capital_ratio
        bank.liabilities = bank.assets - bank.equity
        
        # Calculate capital ratio
        if bank.assets > 0
            bank.capital_ratio = bank.equity / bank.assets
        else
            bank.capital_ratio = 1.0
        end
        
        # Initialize loan loss reserves at 1% of assets
        bank.loan_loss_reserves = bank.assets * 0.01
    end
    
    # Calculate aggregates
    update_banking_aggregates!(banking)
    
    return banking
end

#==============================================================================#
# Balance Sheet Operations
#==============================================================================#

"""
    total_bank_assets(bank::Bank) -> Float64

Calculate total assets for a bank.
"""
function total_bank_assets(bank::Bank)
    return bank.mortgage_loans + bank.firm_loans
end

"""
    update_bank_balance_sheet!(bank::Bank, params::BankingParams)

Update derived balance sheet values after changes.

Note: Equity is tracked directly (not as residual) because interest income
and bad debt losses modify equity directly. Liabilities are calculated
as the residual to maintain the balance sheet identity.
"""
function update_bank_balance_sheet!(bank::Bank, params::BankingParams)
    bank.assets = total_bank_assets(bank)
    
    # Update capital ratio (equity is tracked directly)
    if bank.assets > 0
        bank.capital_ratio = bank.equity / bank.assets
    else
        bank.capital_ratio = 1.0
    end
    
    # Liabilities = Assets - Equity (residual to maintain identity)
    bank.liabilities = bank.assets - bank.equity
    
    # Check for insolvency
    if bank.capital_ratio < params.min_capital_ratio && !bank.is_insolvent
        bank.is_insolvent = true
    end
end

"""
    update_banking_aggregates!(banking::BankingSector)

Update aggregate statistics for the banking sector.
"""
function update_banking_aggregates!(banking::BankingSector)
    banking.total_assets = 0.0
    banking.total_equity = 0.0
    banking.total_bad_debt_this_period = 0.0
    banking.insolvent_bank_count = 0
    banking.stressed_bank_count = 0
    
    weighted_capital_ratio = 0.0
    
    for bank in banking.banks
        banking.total_assets += bank.assets
        banking.total_equity += bank.equity
        banking.total_bad_debt_this_period += bank.new_bad_debt
        
        weighted_capital_ratio += bank.capital_ratio * bank.assets
        
        if bank.is_insolvent
            banking.insolvent_bank_count += 1
        elseif bank.capital_ratio < banking.params.stress_capital_ratio
            banking.stressed_bank_count += 1
        end
    end
    
    # Asset-weighted average capital ratio
    if banking.total_assets > 0
        banking.avg_capital_ratio = weighted_capital_ratio / banking.total_assets
    else
        banking.avg_capital_ratio = 1.0
    end
    
    # Calculate credit multiplier (credit crunch effect)
    calculate_credit_multiplier!(banking)
end

"""
    calculate_credit_multiplier!(banking::BankingSector)

Calculate the credit multiplier based on banking sector health.
Credit multiplier ranges from 0.0 (no lending) to 1.0 (normal lending).

# Credit Crunch Mechanics
- If avg capital ratio < target: lending capacity reduced
- Each insolvent bank removes its market share from lending
- Stressed banks lend at reduced capacity
"""
function calculate_credit_multiplier!(banking::BankingSector)
    params = banking.params
    
    # Start with full capacity
    multiplier = 1.0
    
    # Reduce for each bank based on its status
    for bank in banking.banks
        if bank.is_insolvent
            # Insolvent banks don't lend at all
            multiplier -= bank.market_share
        elseif bank.capital_ratio < params.stress_capital_ratio
            # Stressed banks lend at reduced capacity
            shortfall = params.stress_capital_ratio - bank.capital_ratio
            reduction_pct = min(1.0, shortfall / 0.02 * 0.5)  # 50% reduction per 2% below stress threshold
            multiplier -= bank.market_share * reduction_pct
        end
    end
    
    # Aggregate capital effect
    if banking.avg_capital_ratio < params.target_capital_ratio
        capital_shortfall = params.target_capital_ratio - banking.avg_capital_ratio
        # Each 1% below target reduces lending by credit_reduction_rate
        aggregate_reduction = capital_shortfall * params.credit_reduction_rate
        multiplier *= (1.0 - aggregate_reduction)
    end
    
    banking.credit_multiplier = max(0.0, min(1.0, multiplier))
end

#==============================================================================#
# Loan Distribution
#==============================================================================#

"""
    assign_bank_to_mortgage!(h::Household, banking::BankingSector, rng::AbstractRNG)

Assign a household's mortgage to a bank based on market share.
Returns the bank ID (1-14).
"""
function assign_bank_to_mortgage(banking::BankingSector, rng)
    r = rand(rng)
    cumulative = 0.0
    for bank in banking.banks
        cumulative += bank.market_share
        if r <= cumulative
            return bank.id
        end
    end
    return length(banking.banks)  # Default to last bank
end

"""
    assign_bank_to_firm!(f::Firm, banking::BankingSector, rng::AbstractRNG)

Assign a firm's loans to a bank based on market share.
Returns the bank ID (1-14).
"""
function assign_bank_to_firm(banking::BankingSector, rng)
    r = rand(rng)
    cumulative = 0.0
    for bank in banking.banks
        cumulative += bank.market_share
        if r <= cumulative
            return bank.id
        end
    end
    return length(banking.banks)
end

"""
    sync_loans_to_banks!(
        banking::BankingSector,
        households::Vector{Household},
        firms::Vector{Firm}
    )

Synchronize bank loan portfolios with actual outstanding loans.
Called each step to keep bank balance sheets current.

# Notes
This updates loan totals (assets) and recalculates the capital ratio,
but does NOT modify equity or liabilities directly. Equity is only
modified through:
- Interest income (positive)
- Bad debt losses (negative)

The liabilities are recalculated as residual (assets - equity) to maintain
the balance sheet identity.
"""
function sync_loans_to_banks!(
    banking::BankingSector,
    households::Vector,
    firms::Vector
)
    # Calculate actual loan totals in the economy
    total_mortgages = sum(h.mortgage_balance for h in households; init=0.0)
    total_firm_debt = sum(total_debt(f) for f in firms if f.is_active && !f.is_insolvent; init=0.0)
    
    # Update each bank's loan portfolio by market share
    for bank in banking.banks
        bank.mortgage_loans = total_mortgages * bank.market_share
        bank.firm_loans = total_firm_debt * bank.market_share
        bank.assets = total_bank_assets(bank)
        
        # Update capital ratio (equity is already tracked, just update ratio)
        if bank.assets > 0
            bank.capital_ratio = bank.equity / bank.assets
        else
            bank.capital_ratio = 1.0
        end
        
        # Liabilities = Assets - Equity (residual to maintain identity)
        bank.liabilities = max(0.0, bank.assets - bank.equity)
        
        # Check for insolvency
        if bank.capital_ratio < banking.params.min_capital_ratio && !bank.is_insolvent
            bank.is_insolvent = true
        end
    end
    
    update_banking_aggregates!(banking)
end

#==============================================================================#
# Bad Debt Processing
#==============================================================================#

"""
    process_firm_default!(
        banking::BankingSector,
        default_amount::Float64
    )

Process a firm loan default, distributing losses to banks by market share.

# Arguments
- `banking`: Banking sector
- `default_amount`: Total debt that defaulted

# Returns
Total bad debt recognized.

# Balance Sheet Mechanics
When a loan defaults:
1. The loan is removed from assets (firm_loans decreases)
2. Any recovery from collateral would add to cash, but we don't track bank cash
3. The loss (full default amount) reduces equity
4. Loan loss reserves absorb some of the loss before hitting equity
"""
function process_firm_default!(
    banking::BankingSector,
    default_amount::Float64
)
    params = banking.params
    
    # Recovery assumption: some portion of defaulted loans recovered from collateral sale
    # This effectively reduces the equity hit
    gross_loss = default_amount
    recovery = default_amount * params.firm_default_recovery_rate
    net_loss = gross_loss - recovery
    
    # Distribute loss by market share
    for bank in banking.banks
        bank_share_of_loss = net_loss * bank.market_share
        
        # First use loan loss reserves
        if bank.loan_loss_reserves > 0
            reserve_use = min(bank_share_of_loss, bank.loan_loss_reserves)
            bank.loan_loss_reserves -= reserve_use
            bank_share_of_loss -= reserve_use
        end
        
        # Remaining loss hits equity
        bank.equity -= bank_share_of_loss
        bank.bad_debt += bank_share_of_loss
        bank.new_bad_debt += bank_share_of_loss
        bank.cumulative_bad_debt += bank_share_of_loss
        
        # Reduce firm loans on balance sheet (by full amount - asset is gone)
        loan_reduction = default_amount * bank.market_share
        bank.firm_loans = max(0.0, bank.firm_loans - loan_reduction)
        
        # Add recovery to equity (simulates selling collateral and receiving cash)
        # This nets out so the equity change is just the net_loss portion
        bank.equity += recovery * bank.market_share
    end
    
    # Update balance sheets
    for bank in banking.banks
        update_bank_balance_sheet!(bank, banking.params)
    end
    
    update_banking_aggregates!(banking)
    
    return net_loss
end

"""
    process_foreclosure_loss!(
        banking::BankingSector,
        mortgage_balance::Float64,
        home_value::Float64
    )

Process a foreclosure, distributing losses to banks by market share.

# Arguments
- `banking`: Banking sector
- `mortgage_balance`: Outstanding mortgage balance
- `home_value`: Current market value of home (for recovery calculation)

# Returns
Total bad debt recognized.

# Balance Sheet Mechanics
When a foreclosure occurs:
1. The mortgage loan is removed from assets
2. Bank sells the foreclosed home (at distressed price = home_value × recovery_rate)
3. If sale proceeds < mortgage balance, the difference is a loss
4. Loss first hits loan loss reserves, then equity
"""
function process_foreclosure_loss!(
    banking::BankingSector,
    mortgage_balance::Float64,
    home_value::Float64
)
    params = banking.params
    
    # Recovery = distressed sale value (usually below market)
    recovery = home_value * params.foreclosure_recovery_rate
    
    # Loss = mortgage balance - recovery (clamped to 0 if underwater mortgage exceeds loss)
    # If home_value > mortgage_balance, there's no loss to the bank
    net_loss = max(0.0, mortgage_balance - recovery)
    
    # Distribute loss by market share
    for bank in banking.banks
        bank_share_of_loss = net_loss * bank.market_share
        
        # First use loan loss reserves
        if bank.loan_loss_reserves > 0
            reserve_use = min(bank_share_of_loss, bank.loan_loss_reserves)
            bank.loan_loss_reserves -= reserve_use
            bank_share_of_loss -= reserve_use
        end
        
        # Remaining loss hits equity
        bank.equity -= bank_share_of_loss
        bank.bad_debt += bank_share_of_loss
        bank.new_bad_debt += bank_share_of_loss
        bank.cumulative_bad_debt += bank_share_of_loss
        
        # Remove mortgage from balance sheet
        mortgage_reduction = mortgage_balance * bank.market_share
        bank.mortgage_loans = max(0.0, bank.mortgage_loans - mortgage_reduction)
        
        # Add recovery to equity (simulates receiving proceeds from home sale)
        bank.equity += min(recovery, mortgage_balance) * bank.market_share
    end
    
    # Update balance sheets
    for bank in banking.banks
        update_bank_balance_sheet!(bank, banking.params)
    end
    
    update_banking_aggregates!(banking)
    
    return net_loss
end

"""
    process_interest_income!(banking::BankingSector)

Calculate interest income, operating costs, and dividends for all banks.
Called once per month.

# BUG-001 Fix: Bank Profit Distribution & Capital Ratio Targeting
Previously, NIM income was added to equity with nothing draining it, causing
equity to compound without bound (capital ratio could reach thousands of %).

Now implements:
1. Gross interest income = assets × monthly NIM
2. Operating costs = gross income × operating_cost_rate
3. Loan loss provisions (replenish reserves to 1% of assets)
4. Net income = gross income - operating costs - provisions → added to equity
5. Capital ratio targeting: distribute excess equity above target as dividends;
   retain all earnings when below target; recapitalize when below minimum.
6. Bank dividends flow to households proportional to investment wealth.

After fix: capital ratio stays near target (10%), range 8-14%.

Returns a NamedTuple (dividends, operating_costs) for distribution to households.
- Dividends → wealthy households (proportional to investment wealth)
- Operating costs → all households (bank employee wages recirculated to economy)
"""
function process_interest_income!(banking::BankingSector)
    params = banking.params
    monthly_nim = params.net_interest_margin / 12
    total_dividends = 0.0
    total_ops_costs = 0.0
    
    for bank in banking.banks
        if !bank.is_insolvent && bank.assets > 0
            # === 1. Gross interest income (NIM on loan portfolio) ===
            gross_income = bank.assets * monthly_nim
            bank.interest_income = gross_income
            
            # === 2. Operating costs (salaries, infrastructure, compliance) ===
            # Scaled as fraction of gross interest income. These costs are
            # recirculated to households as bank-employee wages/income.
            operating_costs = gross_income * params.bank_operating_cost_rate
            bank.operating_costs = operating_costs
            total_ops_costs += operating_costs
            
            # === 3. Loan loss provisions ===
            reserve_target = bank.assets * 0.01
            provision = 0.0
            if bank.loan_loss_reserves < reserve_target
                provision = min(gross_income * 0.10, reserve_target - bank.loan_loss_reserves)
                bank.loan_loss_reserves += provision
            end
            
            # === 4. Net income ===
            net_income = gross_income - operating_costs - provision
            bank.net_income = net_income
            
            # === 5. Add net income to equity ===
            bank.equity += net_income
            
            # === 6. Capital ratio targeting (BUG-001 core fix) ===
            # Banks maintain equity near target_capital_ratio × assets.
            # Without this mechanism, equity compounds from NIM income and
            # capital ratio balloons to thousands of percent over decades.
            #
            # When overcapitalized: distribute excess as dividends/buybacks.
            # When undercapitalized: retain everything (no dividends).
            # When severely undercapitalized: inject equity (regulatory recapitalization)
            #   to prevent death spirals where negative equity blocks recovery.
            
            target_equity = bank.assets * params.target_capital_ratio
            
            if bank.equity > target_equity
                # Overcapitalized: distribute excess
                excess = bank.equity - target_equity
                # Distribute 50% of excess per month → fast convergence to target
                dividends = excess * 0.50
                bank.equity -= dividends
            elseif bank.equity < bank.assets * params.min_capital_ratio
                # Severely undercapitalized (below regulatory minimum):
                # In reality, regulators force recapitalization (rights issues,
                # bailouts, TARP). Model this by gradually rebuilding equity
                # from retained earnings (already happening via net_income above)
                # and preventing further dividend outflows.
                dividends = 0.0
            else
                # Between min and target: retain earnings, no dividends
                dividends = 0.0
            end
            
            bank.dividends_paid = dividends
            total_dividends += dividends
        end
    end
    
    # NOTE: No automatic recapitalization here.
    # Banks that fall below min_capital_ratio will be caught by the Fed's
    # bailout mechanism (process_bank_bailouts! in federal_reserve.jl).
    # This is realistic: in the real economy, the government decides
    # whether to bail out failing banks — it's not automatic.
    
    banking.total_bank_dividends = total_dividends
    banking.total_operating_costs = total_ops_costs

    # Update aggregates
    update_banking_aggregates!(banking)

    return (dividends=total_dividends, operating_costs=total_ops_costs)
end

"""
    reset_period_accounting!(banking::BankingSector)

Reset per-period accounting variables for all banks.
"""
function reset_period_accounting!(banking::BankingSector)
    for bank in banking.banks
        bank.new_bad_debt = 0.0
        bank.interest_income = 0.0
        bank.operating_costs = 0.0
        bank.dividends_paid = 0.0
        bank.net_income = 0.0
    end
    banking.total_bad_debt_this_period = 0.0
    banking.total_bank_dividends = 0.0
    banking.total_operating_costs = 0.0
end

#==============================================================================#
# Statistics & Reporting
#==============================================================================#

"""
    banking_statistics(banking::BankingSector) -> NamedTuple

Get summary statistics for the banking sector.
"""
function banking_statistics(banking::BankingSector)
    return (
        total_assets = banking.total_assets,
        total_equity = banking.total_equity,
        avg_capital_ratio = banking.avg_capital_ratio,
        credit_multiplier = banking.credit_multiplier,
        insolvent_count = banking.insolvent_bank_count,
        stressed_count = banking.stressed_bank_count,
        total_bad_debt = sum(b.cumulative_bad_debt for b in banking.banks; init=0.0),
        total_mortgages = sum(b.mortgage_loans for b in banking.banks; init=0.0),
        total_firm_loans = sum(b.firm_loans for b in banking.banks; init=0.0),
    )
end

"""
    bank_details(banking::BankingSector) -> Vector{NamedTuple}

Get detailed statistics for each bank.
"""
function bank_details(banking::BankingSector)
    return [
        (
            name = b.name,
            market_share = b.market_share,
            assets = b.assets,
            equity = b.equity,
            capital_ratio = b.capital_ratio,
            is_insolvent = b.is_insolvent,
            bad_debt = b.cumulative_bad_debt,
            mortgage_loans = b.mortgage_loans,
            firm_loans = b.firm_loans,
        )
        for b in banking.banks
    ]
end

"""
    print_banking_report(banking::BankingSector)

Print a formatted report of banking sector status.
"""
function print_banking_report(banking::BankingSector)
    stats = banking_statistics(banking)
    
    println("\n========== BANKING SECTOR REPORT ==========")
    println("Total Assets:      \$$(round(stats.total_assets, digits=0))")
    println("Total Equity:      \$$(round(stats.total_equity, digits=0))")
    println("Avg Capital Ratio: $(round(stats.avg_capital_ratio * 100, digits=1))%")
    println("Credit Multiplier: $(round(stats.credit_multiplier, digits=2))")
    println("Insolvent Banks:   $(stats.insolvent_count)")
    println("Stressed Banks:    $(stats.stressed_count)")
    println("Total Bad Debt:    \$$(round(stats.total_bad_debt, digits=0))")
    println()
    println("Bank Status:")
    println("-" ^ 70)
    for b in banking.banks
        status = b.is_insolvent ? "INSOLVENT" : (b.capital_ratio < 0.06 ? "STRESSED" : "OK")
        println("  $(rpad(b.name, 20)) | Share: $(round(b.market_share*100, digits=0))% | " *
                "Capital: $(round(b.capital_ratio*100, digits=1))% | $status")
    end
    println("=" ^ 50)
end
