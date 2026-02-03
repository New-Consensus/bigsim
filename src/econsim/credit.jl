# Credit System for economic simulation
# Implements central bank lending to firms

#==============================================================================#
# Main Functions
#==============================================================================#

"""
    process_loan_requests!(bank::CentralBank, firms::Vector{Firm}, params::CreditParams)

Process loan requests from firms that need working capital.

# Algorithm

## 1. Identify Cash-Strapped Firms
Firms can request loans if `cash < wage_bill` where:
- `wage_bill = length(employees) * wage_offer`

## 2. Calculate Maximum Loan
For each requesting firm:
- `assets = cash + inventory * average_price`
- `max_loan = assets * max_loan_to_value - existing_loans`

## 3. Eligibility Check
Only lend if:
- `firm.expected_demand > 0` (firm has positive outlook)
- `max_loan > 0` (firm has borrowing capacity)

## 4. Grant Loan
- `loan_amount = min(shortfall, max_loan, max_single_loan)`
- Update `firm.loan_balance`, `firm.cash`, `bank.loans_outstanding`

# Arguments
- `bank::CentralBank`: The central bank providing credit
- `firms::Vector{Firm}`: All firms in the economy
- `params::CreditParams`: Credit parameters

# Modifies
- `firm.loan_balance`: Increased by loan amount
- `firm.cash`: Increased by loan amount
- `bank.loans_outstanding`: Increased by total new loans

# Returns
- `NamedTuple`: (total_loans_granted, num_loans, rejected_count)
"""
function process_loan_requests!(
    bank::CentralBank,
    firms::Vector{Firm},
    params::CreditParams
)
    # Calculate average price for asset valuation
    avg_price = calculate_average_price(firms)
    
    total_loans_granted = 0.0
    num_loans = 0
    rejected_count = 0
    
    for firm in firms
        # Step 1: Calculate wage bill
        wage_bill = length(firm.employees) * firm.wage_offer
        
        # Only process if firm needs cash
        if firm.cash < wage_bill
            # Step 2: Calculate maximum loan
            assets = firm.cash + firm.inventory * avg_price
            max_loan = assets * params.max_loan_to_value - firm.loan_balance
            
            # Step 3: Check eligibility
            if firm.expected_demand > 0 && max_loan > 0
                # Calculate shortfall
                shortfall = wage_bill - firm.cash
                
                # Step 4: Grant loan
                loan_amount = min(shortfall, max_loan, params.max_single_loan)
                loan_amount = max(loan_amount, 0.0)  # Ensure non-negative
                
                if loan_amount > 0
                    firm.loan_balance += loan_amount
                    firm.cash += loan_amount
                    bank.loans_outstanding += loan_amount
                    
                    total_loans_granted += loan_amount
                    num_loans += 1
                end
            else
                rejected_count += 1
            end
        end
    end
    
    return (
        total_loans_granted = total_loans_granted,
        num_loans = num_loans,
        rejected_count = rejected_count
    )
end

"""
    process_loan_payments!(bank::CentralBank, firms::Vector{Firm})

Process monthly interest and principal payments on outstanding loans.

# Algorithm

## 1. Calculate Monthly Interest
For each firm with loans:
- `monthly_rate = (base_interest_rate + spread) / 12`
- `interest_due = loan_balance * monthly_rate`

## 2. Pay Interest
If `firm.cash >= interest_due`:
- Deduct interest from cash
- Check for optional principal paydown

## 3. Optional Principal Paydown
If after paying interest, firm has excess cash:
- `excess = cash - (wage_bill * buffer_months)` (use 1 month as buffer)
- Pay down `min(excess * 0.1, loan_balance)` as principal

## 4. Handle Insolvency
If firm cannot pay interest:
- Increment `months_insolvent`
- Interest accrues (not collected)

# Arguments
- `bank::CentralBank`: The central bank
- `firms::Vector{Firm}`: All firms with potential loans

# Modifies
- `firm.cash`: Reduced by interest + principal payments
- `firm.interest_due`: Updated with this period's interest
- `firm.months_insolvent`: Incremented if can't pay
- `firm.loan_balance`: Reduced by principal payments
- `bank.loans_outstanding`: Reduced by principal payments

# Returns
- `NamedTuple`: (total_interest_collected, total_principal_paid, insolvent_count)
"""
function process_loan_payments!(bank::CentralBank, firms::Vector{Firm})
    # Calculate spread from lending_rate - base_interest_rate
    # Or use the stored rates directly
    monthly_rate = bank.lending_rate / 12
    
    total_interest_collected = 0.0
    total_principal_paid = 0.0
    insolvent_count = 0
    
    for firm in firms
        # Skip firms without loans
        if firm.loan_balance <= 0
            firm.interest_due = 0.0
            continue
        end
        
        # Step 1: Calculate interest due
        interest_due = firm.loan_balance * monthly_rate
        firm.interest_due = interest_due
        
        # Step 2: Try to pay interest
        if firm.cash >= interest_due
            # Pay interest
            firm.cash -= interest_due
            total_interest_collected += interest_due
            
            # Reset insolvency counter since payment was made
            firm.months_insolvent = 0
            
            # Step 3: Optional principal paydown if excess cash
            # Consider a firm has "excess" if cash > 10% of loan balance
            if firm.cash > firm.loan_balance * 0.1 && firm.loan_balance > 0
                # Pay down 10% of excess cash toward principal
                excess_cash = firm.cash - firm.loan_balance * 0.1
                principal_payment = min(excess_cash * 0.1, firm.loan_balance)
                principal_payment = max(principal_payment, 0.0)
                
                if principal_payment > 0
                    firm.loan_balance -= principal_payment
                    firm.cash -= principal_payment
                    bank.loans_outstanding -= principal_payment
                    total_principal_paid += principal_payment
                end
            end
        else
            # Step 4: Can't pay interest - track for metrics
            # NOTE: insolvency tracking moved to step.jl for consolidation
            insolvent_count += 1
        end
    end
    
    return (
        total_interest_collected = total_interest_collected,
        total_principal_paid = total_principal_paid,
        insolvent_count = insolvent_count
    )
end

"""
    write_off_bad_debt!(bank::CentralBank, bankrupt_firms::Vector{Firm})

Write off loans from bankrupt firms as bad debt.

# Algorithm
For each bankrupt firm:
1. Add `loan_balance` to `bank.bad_debt`
2. Reduce `bank.loans_outstanding` by `loan_balance`
3. Zero out `firm.loan_balance`

# Arguments
- `bank::CentralBank`: The central bank
- `bankrupt_firms::Vector{Firm}`: Firms that have gone bankrupt

# Modifies
- `bank.bad_debt`: Increased by total written-off loans
- `bank.loans_outstanding`: Decreased by written-off loans
- `firm.loan_balance`: Set to 0.0 for all bankrupt firms

# Returns
- `Float64`: Total amount of bad debt written off
"""
function write_off_bad_debt!(bank::CentralBank, bankrupt_firms::Vector{Firm})
    total_written_off = 0.0
    
    for firm in bankrupt_firms
        if firm.loan_balance > 0
            total_written_off += firm.loan_balance
            bank.bad_debt += firm.loan_balance
            bank.loans_outstanding -= firm.loan_balance
            firm.loan_balance = 0.0
        end
    end
    
    # Ensure loans_outstanding doesn't go negative (floating point safety)
    bank.loans_outstanding = max(0.0, bank.loans_outstanding)
    
    return total_written_off
end

#==============================================================================#
# Helper Functions
#==============================================================================#

"""
    calculate_average_price(firms::Vector{Firm}) -> Float64

Calculate the average price across all firms.

Used for valuing inventory as collateral.

# Returns
- `Float64`: Mean price, or 1.0 if no firms
"""
function calculate_average_price(firms::Vector{Firm})
    if isempty(firms)
        return 1.0
    end
    
    total_price = sum(f.price for f in firms)
    return total_price / length(firms)
end

"""
    calculate_firm_assets(firm::Firm, avg_price::Float64) -> Float64

Calculate total firm assets for credit evaluation.

Assets = cash + inventory * average_price

# Arguments
- `firm::Firm`: The firm
- `avg_price::Float64`: Average market price for valuation

# Returns
- `Float64`: Total asset value
"""
function calculate_firm_assets(firm::Firm, avg_price::Float64)
    return firm.cash + firm.inventory * avg_price
end

"""
    calculate_max_borrowing(firm::Firm, bank::CentralBank, params::CreditParams, avg_price::Float64) -> Float64

Calculate maximum borrowing capacity for a firm.

# Returns
max_loan = assets * max_loan_to_value - existing_loans
"""
function calculate_max_borrowing(
    firm::Firm, 
    bank::CentralBank, 
    params::CreditParams, 
    avg_price::Float64
)
    assets = calculate_firm_assets(firm, avg_price)
    max_loan = assets * params.max_loan_to_value - firm.loan_balance
    return max(0.0, max_loan)
end

"""
    calculate_monthly_interest(firm::Firm, bank::CentralBank) -> Float64

Calculate monthly interest due on a firm's loans.

# Returns
- `Float64`: Interest amount = loan_balance * (lending_rate / 12)
"""
function calculate_monthly_interest(firm::Firm, bank::CentralBank)
    monthly_rate = bank.lending_rate / 12
    return firm.loan_balance * monthly_rate
end

"""
    firm_needs_loan(firm::Firm) -> Bool

Check if a firm needs a loan to cover wage bill.

# Returns
- `Bool`: True if cash < wage_bill
"""
function firm_needs_loan(firm::Firm)
    wage_bill = length(firm.employees) * firm.wage_offer
    return firm.cash < wage_bill
end

"""
    firm_can_pay_interest(firm::Firm, bank::CentralBank) -> Bool

Check if a firm can pay its interest this period.

# Returns
- `Bool`: True if cash >= interest_due
"""
function firm_can_pay_interest(firm::Firm, bank::CentralBank)
    interest_due = calculate_monthly_interest(firm, bank)
    return firm.cash >= interest_due
end

#==============================================================================#
# Analytics Functions
#==============================================================================#

"""
    credit_statistics(bank::CentralBank, firms::Vector{Firm}) -> NamedTuple

Calculate summary statistics for credit in the economy.

# Returns NamedTuple with:
- `total_loans::Float64`: Total loans outstanding
- `avg_loan_balance::Float64`: Mean loan per firm with debt
- `firms_with_debt::Int`: Number of firms with loans
- `total_bad_debt::Float64`: Cumulative write-offs
- `insolvent_firms::Int`: Firms with months_insolvent > 0
- `debt_to_assets_ratio::Float64`: System-wide leverage
"""
function credit_statistics(bank::CentralBank, firms::Vector{Firm})
    if isempty(firms)
        return (
            total_loans = bank.loans_outstanding,
            avg_loan_balance = 0.0,
            firms_with_debt = 0,
            total_bad_debt = bank.bad_debt,
            insolvent_firms = 0,
            debt_to_assets_ratio = 0.0
        )
    end
    
    avg_price = calculate_average_price(firms)
    total_assets = sum(calculate_firm_assets(f, avg_price) for f in firms)
    firms_with_loans = filter(f -> f.loan_balance > 0, firms)
    n_with_debt = length(firms_with_loans)
    
    avg_balance = if n_with_debt > 0
        sum(f.loan_balance for f in firms_with_loans) / n_with_debt
    else
        0.0
    end
    
    return (
        total_loans = bank.loans_outstanding,
        avg_loan_balance = avg_balance,
        firms_with_debt = n_with_debt,
        total_bad_debt = bank.bad_debt,
        insolvent_firms = count(f -> f.months_insolvent > 0, firms),
        debt_to_assets_ratio = total_assets > 0 ? bank.loans_outstanding / total_assets : 0.0
    )
end
