# Commercial Bank entity for economic simulation
# Implements fractional reserve banking with money creation

"""
    CommercialBank

Represents a commercial bank that intermediates between household savers and firm borrowers.
Implements fractional reserve banking: can lend out a multiple of deposits.

# Balance Sheet Identity
    Assets = Liabilities + Equity
    (reserves + loans_outstanding) = deposits + capital

# Fields
- `deposits::Float64`: Total household deposits (liability)
- `reserves::Float64`: Cash reserves held at central bank (asset)
- `loans_outstanding::Float64`: Business loans (asset)
- `reserve_ratio::Float64`: Required reserves as fraction of deposits (e.g., 0.10 = 10%)
- `deposit_rate::Float64`: Interest rate paid to depositors (annual)
- `lending_rate::Float64`: Interest rate charged on loans (annual)
- `capital::Float64`: Bank equity (retained earnings)
- `loan_loss_provision::Float64`: Reserve for expected bad debt
- `interest_income::Float64`: Interest received from loans this period
- `interest_expense::Float64`: Interest paid to depositors this period
- `profit::Float64`: Net interest margin this period

# Money Creation Mechanism
When a bank makes a loan, it creates a new deposit simultaneously:
1. Firm requests loan of 100
2. Bank creates 100 deposit for firm (liability↑)
3. Bank creates 100 loan asset (asset↑)
4. Money supply increases by 100
5. Must maintain reserves = reserve_ratio * deposits

The effective "money multiplier" = 1 / reserve_ratio (theoretical max).
In practice, it's lower due to:
- Banks holding excess reserves
- Firms repaying loans
- Cash leakage (households holding cash)

# Credit Capacity
    max_new_loans = (deposits - required_reserves - loans_outstanding) * credit_multiplier
    where required_reserves = deposits * reserve_ratio
    
Actually simpler: 
    loanable_funds = deposits * (1 - reserve_ratio) - loans_outstanding
    but can also create loans up to: capital * max_leverage
"""
@kwdef mutable struct CommercialBank
    # Balance sheet: liabilities
    deposits::Float64 = 0.0
    
    # Balance sheet: assets  
    reserves::Float64 = 0.0
    loans_outstanding::Float64 = 0.0
    
    # Balance sheet: equity
    capital::Float64 = 10_000.0  # Initial bank capital
    loan_loss_provision::Float64 = 0.0
    
    # Regulatory parameters
    reserve_ratio::Float64 = 0.10           # 10% required reserves
    capital_requirement::Float64 = 0.08     # 8% capital ratio (Basel-like)
    max_loan_to_value::Float64 = 0.80       # Max 80% LTV on loans
    
    # Interest rates (annual)
    deposit_rate::Float64 = 0.03            # 3% to depositors
    lending_rate::Float64 = 0.07            # 7% on loans (4% spread)
    
    # Period-level accounting
    interest_income::Float64 = 0.0
    interest_expense::Float64 = 0.0
    profit::Float64 = 0.0
    new_loans_this_period::Float64 = 0.0
    loan_repayments_this_period::Float64 = 0.0
    bad_debt_this_period::Float64 = 0.0

    # Phase 6: segmented credit-stock accounting for retention tuning.
    # Segment totals should reconcile to loans_outstanding each step.
    working_capital_loans_outstanding::Float64 = 0.0
    investment_loans_outstanding::Float64 = 0.0
    wc_new_loans_this_period::Float64 = 0.0
    wc_repayments_this_period::Float64 = 0.0
    wc_writeoffs_this_period::Float64 = 0.0
    inv_new_loans_this_period::Float64 = 0.0
    inv_repayments_this_period::Float64 = 0.0
    inv_writeoffs_this_period::Float64 = 0.0
    
    # Cumulative tracking
    total_bad_debt::Float64 = 0.0
    total_loans_made::Float64 = 0.0
end

#==============================================================================#
# Balance Sheet Functions
#==============================================================================#

"""
    total_assets(bank::CommercialBank) -> Float64

Calculate total bank assets (reserves + loans).
"""
function total_assets(bank::CommercialBank)
    return bank.reserves + bank.loans_outstanding
end

"""
    total_liabilities(bank::CommercialBank) -> Float64

Calculate total bank liabilities (deposits only in this model).
"""
function total_liabilities(bank::CommercialBank)
    return bank.deposits
end

"""
    bank_equity(bank::CommercialBank) -> Float64

Calculate bank equity = Assets - Liabilities.
Should equal capital + loan_loss_provision (plus retained earnings).
"""
function bank_equity(bank::CommercialBank)
    return total_assets(bank) - total_liabilities(bank)
end

"""
    capital_ratio(bank::CommercialBank) -> Float64

Calculate capital adequacy ratio = capital / risk-weighted assets.
For simplicity, risk weight = 1 for all loans.
"""
function capital_ratio(bank::CommercialBank)
    rwa = bank.loans_outstanding  # Risk-weighted assets
    rwa == 0 && return 1.0
    return bank.capital / rwa
end

"""
    required_reserves(bank::CommercialBank) -> Float64

Calculate required reserves = deposits * reserve_ratio.
"""
function required_reserves(bank::CommercialBank)
    return bank.deposits * bank.reserve_ratio
end

"""
    excess_reserves(bank::CommercialBank) -> Float64

Calculate excess reserves = actual reserves - required reserves.
"""
function excess_reserves(bank::CommercialBank)
    return max(0.0, bank.reserves - required_reserves(bank))
end

#==============================================================================#
# Credit Capacity Functions
#==============================================================================#

"""
    lending_capacity(bank::CommercialBank) -> Float64

Calculate how much new lending the bank can do.

Constrained by:
1. Reserve requirement: can't lend more than would violate reserve ratio
2. Capital requirement: can't lend more than capital / capital_requirement allows

Returns the minimum of these constraints.
"""
function lending_capacity_decomposition(bank::CommercialBank)
    # Reserve constraint: (deposits - reserves_required) - loans_outstanding
    # When we make a loan, we create a deposit, so this is iterative
    # Simplified: available_for_lending = deposits * (1/reserve_ratio - 1) - loans
    # More practically: loanable funds = deposits * (1 - reserve_ratio) - shortfall
    
    required = required_reserves(bank)
    reserve_room = bank.reserves - required  # Can we support more loans?
    
    # With fractional reserve, creating a loan creates a deposit
    # But in practice, firm spends the loan, deposit leaves this bank
    # So we're limited by: excess reserves / reserve_ratio
    reserve_constrained = reserve_room > 0 ? reserve_room / bank.reserve_ratio : 0.0
    
    # Capital constraint: risk-weighted assets must be < capital / capital_requirement
    # max_rwa = capital / capital_requirement
    # since rwa = loans_outstanding, max_loans = max_rwa
    max_loans_by_capital = bank.capital / bank.capital_requirement
    capital_room = max_loans_by_capital - bank.loans_outstanding
    capital_constrained = max(0.0, capital_room)

    # Return the binding constraint
    binding_capacity = min(reserve_constrained, capital_constrained)

    return (
        required_reserves = required,
        reserve_room = reserve_room,
        reserve_constrained = reserve_constrained,
        max_loans_by_capital = max_loans_by_capital,
        capital_room = capital_room,
        capital_constrained = capital_constrained,
        lending_capacity = binding_capacity,
    )
end

function lending_capacity(bank::CommercialBank)
    return lending_capacity_decomposition(bank).lending_capacity
end

"""
    can_make_loan(bank::CommercialBank, amount::Float64) -> Bool

Check if bank can make a loan of the given amount.
"""
function can_make_loan(bank::CommercialBank, amount::Float64)
    return lending_capacity(bank) >= amount
end

#==============================================================================#
# Banking Operations
#==============================================================================#

"""
    accept_deposit!(bank::CommercialBank, amount::Float64)

Accept a deposit from a household.
Increases deposits (liability) and reserves (asset).
"""
function accept_deposit!(bank::CommercialBank, amount::Float64)
    amount > 0 || return
    bank.deposits += amount
    bank.reserves += amount
end

"""
    withdraw_deposit!(bank::CommercialBank, amount::Float64) -> Float64

Process a deposit withdrawal.
Returns the actual amount withdrawn (may be less if reserves insufficient).
"""
function withdraw_deposit!(bank::CommercialBank, amount::Float64)
    amount > 0 || return 0.0
    
    # Can only withdraw up to available reserves
    actual_withdrawal = min(amount, bank.reserves, bank.deposits)
    
    bank.deposits -= actual_withdrawal
    bank.reserves -= actual_withdrawal
    
    return actual_withdrawal
end

"""
    make_loan!(bank::CommercialBank, amount::Float64) -> Float64

Create a new loan. 
When a loan is made:
1. Loan asset increases
2. A new deposit is created (liability)
3. Firm will spend the deposit → leaves as reserves

Returns the actual loan amount (may be reduced if capacity insufficient).
"""
function make_loan!(bank::CommercialBank, amount::Float64)
    amount > 0 || return 0.0
    
    # Check capacity
    capacity = lending_capacity(bank)
    actual_loan = min(amount, capacity)
    
    actual_loan > 0 || return 0.0
    
    # Create the loan
    bank.loans_outstanding += actual_loan
    bank.new_loans_this_period += actual_loan
    bank.total_loans_made += actual_loan
    
    # Note: We don't automatically create a deposit here
    # The firm will receive cash (from central bank reserves in this simplified model)
    # In a full model, the loan creates a deposit at this bank
    
    return actual_loan
end

"""
    make_segmented_loan!(bank::CommercialBank, amount::Float64, segment::Symbol)

Create a purpose-tagged loan segment (`:working_capital` or `:investment`) and
update both aggregate and segmented month accounting.
"""
function make_segmented_loan!(bank::CommercialBank, amount::Float64, segment::Symbol)
    actual_loan = make_loan!(bank, amount)
    actual_loan <= 0 && return 0.0

    if segment == :working_capital
        bank.working_capital_loans_outstanding += actual_loan
        bank.wc_new_loans_this_period += actual_loan
    elseif segment == :investment
        bank.investment_loans_outstanding += actual_loan
        bank.inv_new_loans_this_period += actual_loan
    else
        error("unknown credit segment: $segment")
    end

    return actual_loan
end

"""
    receive_loan_payment!(bank::CommercialBank, principal::Float64, interest::Float64)

Process a loan repayment (principal + interest).

BUG 34 FIX: Previously, principal and interest were added to bank.reserves.
Since loan creation (make_loan!) does NOT deduct from reserves, this created
an asymmetric money trap: money created from nothing when lending, then
absorbed into reserves on repayment. Over 20 years, reserves accumulated
260K (112% of private sector wealth growth), permanently draining money
from the circular flow.

In the model, firm cash exists outside the banking system (firms don't have
deposit accounts). Loan creation creates money (firm.cash↑, bank.loans↑).
Loan repayment should DESTROY that money (firm.cash↓, bank.loans↓).
Interest payments transfer from firms to bank income (firm.cash↓,
bank.interest_income↑), which flows to capital via period profit.

Reserves should only change through:
- Household deposit/withdrawal flows
- Central bank monetary policy operations
- Deposit interest payments
"""
function receive_loan_payment!(bank::CommercialBank, principal::Float64, interest::Float64)
    # Principal reduces loans outstanding (money destruction)
    actual_principal = min(principal, bank.loans_outstanding)
    bank.loans_outstanding -= actual_principal
    bank.loan_repayments_this_period += actual_principal
    # BUG 34 FIX: Do NOT add principal to reserves.
    # The money was created from nothing (make_loan!), so repayment destroys it.
    
    # Interest is income (tracked for P&L, flows to capital via period profit)
    bank.interest_income += interest
    # BUG 34 FIX: Do NOT add interest to reserves.
    # Interest payment: firm.cash↓, bank.interest_income↑.
    # The money leaves the private sector. Bank records income which becomes
    # capital via calculate_period_profit! (retained earnings).
end

"""
    receive_segmented_loan_payment!(
        bank::CommercialBank,
        principal::Float64,
        interest::Float64,
        segment::Symbol
    )

Process a principal/interest payment for a specific credit segment.
"""
function receive_segmented_loan_payment!(
    bank::CommercialBank,
    principal::Float64,
    interest::Float64,
    segment::Symbol
)
    if segment == :working_capital
        actual_principal = min(max(principal, 0.0), bank.working_capital_loans_outstanding)
        receive_loan_payment!(bank, actual_principal, interest)
        bank.working_capital_loans_outstanding -= actual_principal
        bank.wc_repayments_this_period += actual_principal
    elseif segment == :investment
        actual_principal = min(max(principal, 0.0), bank.investment_loans_outstanding)
        receive_loan_payment!(bank, actual_principal, interest)
        bank.investment_loans_outstanding -= actual_principal
        bank.inv_repayments_this_period += actual_principal
    else
        error("unknown credit segment: $segment")
    end
end

"""
    write_off_loan!(bank::CommercialBank, amount::Float64)

Write off a bad loan. 
Reduces loans_outstanding and capital.
"""
function write_off_loan!(bank::CommercialBank, amount::Float64)
    actual_writeoff = min(amount, bank.loans_outstanding)
    
    bank.loans_outstanding -= actual_writeoff
    bank.capital -= actual_writeoff
    bank.loan_loss_provision += actual_writeoff  # Track for reporting
    bank.bad_debt_this_period += actual_writeoff
    bank.total_bad_debt += actual_writeoff
end

"""
    write_off_segmented_loan!(bank::CommercialBank, amount::Float64, segment::Symbol)

Write off bad debt against a specific credit segment and track segment-level
write-off flow for diagnostics.
"""
function write_off_segmented_loan!(bank::CommercialBank, amount::Float64, segment::Symbol)
    if segment == :working_capital
        actual_writeoff = min(max(amount, 0.0), bank.working_capital_loans_outstanding)
        write_off_loan!(bank, actual_writeoff)
        bank.working_capital_loans_outstanding -= actual_writeoff
        bank.wc_writeoffs_this_period += actual_writeoff
    elseif segment == :investment
        actual_writeoff = min(max(amount, 0.0), bank.investment_loans_outstanding)
        write_off_loan!(bank, actual_writeoff)
        bank.investment_loans_outstanding -= actual_writeoff
        bank.inv_writeoffs_this_period += actual_writeoff
    else
        error("unknown credit segment: $segment")
    end
end

"""
    recover_segmented_loan!(
        bank::CommercialBank,
        amount::Float64,
        segment::Symbol
    ) -> Float64

Resolve a portion of defaulted principal via collateral recovery without
recognizing the recovered amount as a capital loss.

# Notes
- This removes recovered principal from loan assets and segment stock.
- Capital impact remains limited to the residual amount later written off.
"""
function recover_segmented_loan!(
    bank::CommercialBank,
    amount::Float64,
    segment::Symbol
)
    if segment == :working_capital
        actual_recovery = min(max(amount, 0.0), bank.working_capital_loans_outstanding)
        bank.loans_outstanding -= actual_recovery
        bank.working_capital_loans_outstanding -= actual_recovery
        return actual_recovery
    elseif segment == :investment
        actual_recovery = min(max(amount, 0.0), bank.investment_loans_outstanding)
        bank.loans_outstanding -= actual_recovery
        bank.investment_loans_outstanding -= actual_recovery
        return actual_recovery
    else
        error("unknown credit segment: $segment")
    end
end

"""
    pay_deposit_interest!(bank::CommercialBank, total_deposits::Float64)

Pay interest on deposits. Called once per period.
Returns total interest paid.
"""
function pay_deposit_interest!(bank::CommercialBank)
    monthly_rate = bank.deposit_rate / 12
    interest_due = bank.deposits * monthly_rate
    
    bank.interest_expense += interest_due
    # Interest is added to deposits (compound)
    bank.deposits += interest_due
    
    return interest_due
end

"""
    calculate_period_profit!(bank::CommercialBank)

Calculate and record bank profit for the period.
Profit = interest_income - interest_expense - bad_debt_provisions
"""
function calculate_period_profit!(bank::CommercialBank)
    bank.profit = bank.interest_income - bank.interest_expense - bank.bad_debt_this_period
    
    # Retain earnings (add to capital if positive)
    if bank.profit > 0
        bank.capital += bank.profit * 0.8  # 80% retention, 20% dividend
    end
end

"""
    reset_period_accounting!(bank::CommercialBank)

Reset period-level accounting variables for new period.
"""
function reset_period_accounting!(bank::CommercialBank)
    bank.interest_income = 0.0
    bank.interest_expense = 0.0
    bank.profit = 0.0
    bank.new_loans_this_period = 0.0
    bank.loan_repayments_this_period = 0.0
    bank.bad_debt_this_period = 0.0
    bank.wc_new_loans_this_period = 0.0
    bank.wc_repayments_this_period = 0.0
    bank.wc_writeoffs_this_period = 0.0
    bank.inv_new_loans_this_period = 0.0
    bank.inv_repayments_this_period = 0.0
    bank.inv_writeoffs_this_period = 0.0
end

"""
    reconcile_credit_segments!(bank::CommercialBank, firms::Vector{Firm}) -> NamedTuple

Recompute working-capital and investment credit stocks from firm ledgers and
reconcile segment totals to aggregate bank loans.
"""
function reconcile_credit_segments!(bank::CommercialBank, firms::Vector{Firm})
    wc_stock = sum(max(0.0, f.loan_balance) for f in firms if f.is_active; init=0.0)
    inv_stock = sum(max(0.0, f.investment_loan) for f in firms if f.is_active; init=0.0)
    segment_total = wc_stock + inv_stock
    residual_before_sync = bank.loans_outstanding - segment_total

    bank.working_capital_loans_outstanding = wc_stock
    bank.investment_loans_outstanding = inv_stock
    bank.loans_outstanding = segment_total

    return (
        working_capital_loans = wc_stock,
        investment_loans = inv_stock,
        segment_total = segment_total,
        residual_before_sync = residual_before_sync,
    )
end

#==============================================================================#
# Statistics & Reporting
#==============================================================================#

"""
    bank_statistics(bank::CommercialBank) -> NamedTuple

Get summary statistics for the commercial bank.
"""
function bank_statistics(bank::CommercialBank)
    cap = lending_capacity_decomposition(bank)
    return (
        deposits = bank.deposits,
        loans_outstanding = bank.loans_outstanding,
        working_capital_loans_outstanding = bank.working_capital_loans_outstanding,
        investment_loans_outstanding = bank.investment_loans_outstanding,
        reserves = bank.reserves,
        capital = bank.capital,
        capital_ratio = capital_ratio(bank),
        lending_capacity = cap.lending_capacity,
        lending_capacity_reserve_room = cap.reserve_room,
        lending_capacity_capital_room = cap.capital_room,
        excess_reserves = excess_reserves(bank),
        loan_to_deposit_ratio = bank.deposits > 0 ? bank.loans_outstanding / bank.deposits : 0.0,
        total_bad_debt = bank.total_bad_debt,
        profit = bank.profit
    )
end
