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
    cbank::CommercialBank,
    firms::Vector{Firm},
    params::CreditParams
)
    # BUG 29 FIX: Route all working capital lending through CommercialBank.
    # Previously used CentralBank, but metrics tracked CommercialBank, so
    # loans appeared invisible. CentralBank should be monetary policy only.
    
    # Calculate average price for asset valuation
    avg_price = calculate_average_price(firms)
    
    total_loans_granted = 0.0
    num_loans = 0
    rejected_count = 0
    
    for firm in firms
        # Phase 5: Skip non-private firms (nonprofits, government, religious)
        # These sectors are funded by grants/taxes/donations, not credit markets
        if firm.sector ∉ (:private, :contractor, :self_employed)
            continue
        end
        
        # Step 1: Calculate wage bill (operating costs)
        wage_bill = length(firm.employees) * firm.wage_offer
        
        # BUG 30 FIX: Broaden loan triggers. Firms borrow to maintain a 3-month
        # operating buffer, not just when they can't make payroll. This creates
        # ongoing credit demand — standard corporate treasury management.
        operating_costs = wage_bill  # Could include other costs in future
        cash_target = operating_costs * 3.0
        
        # Process if firm needs cash buffer
        if firm.cash < cash_target && wage_bill > 0
            # Step 2: Calculate maximum loan (asset-backed)
            assets = firm.cash + firm.inventory * avg_price
            max_loan = assets * params.max_loan_to_value - firm.loan_balance
            
            # Also constrained by bank's lending capacity
            bank_capacity = lending_capacity(cbank)
            
            # Step 3: Check eligibility
            if firm.expected_demand > 0 && max_loan > 0 && bank_capacity > 0
                # Calculate shortfall to target buffer
                shortfall = cash_target - firm.cash
                
                # Step 4: Grant loan through commercial bank
                loan_amount = min(shortfall, max_loan, params.max_single_loan, bank_capacity)
                loan_amount = max(loan_amount, 0.0)  # Ensure non-negative
                
                if loan_amount > 0
                    # Use CommercialBank's make_loan! for proper accounting
                    actual_loan = make_segmented_loan!(cbank, loan_amount, :working_capital)
                    
                    if actual_loan > 0
                        firm.loan_balance += actual_loan
                        firm.cash += actual_loan
                        
                        total_loans_granted += actual_loan
                        num_loans += 1
                    end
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
function process_loan_payments!(cbank::CommercialBank, firms::Vector{Firm})
    # BUG 29 FIX: Route loan payments through CommercialBank (was CentralBank).
    monthly_rate = cbank.lending_rate / 12
    
    total_interest_collected = 0.0
    total_principal_paid = 0.0
    insolvent_count = 0
    
    for firm in firms
        # Phase 5: Skip non-private firms (no credit market participation)
        if firm.sector ∉ (:private, :contractor, :self_employed)
            firm.interest_due = 0.0
            continue
        end
        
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
            
            # BUG 26 FIX: Do NOT reset months_insolvent here.
            # Insolvency tracking is managed by step.jl Phase 13 based on
            # net worth and profitability. Resetting here prevented zombie
            # firms (negative net worth, chronic losses, but enough cash
            # to pay interest) from ever accumulating past months_insolvent=1,
            # blocking the bankruptcy threshold of 18 months.
            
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
                    # BUG 29 FIX: Use CommercialBank's receive_loan_payment! 
                    receive_segmented_loan_payment!(cbank, principal_payment, 0.0, :working_capital)
                    total_principal_paid += principal_payment
                end
            end
        else
            # Step 4: Can't pay interest - track for metrics
            # NOTE: insolvency tracking moved to step.jl for consolidation
            insolvent_count += 1
        end
    end
    
    # Record interest income on the commercial bank
    # BUG 34 FIX: Only track income, do NOT add to reserves.
    # Interest payments from firms destroy money in the private sector.
    # The bank records income which flows to capital via period profit.
    # Previously, adding to reserves created a money trap: 260K accumulated
    # over 20 years, draining 112% of private sector wealth growth.
    cbank.interest_income += total_interest_collected
    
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
function write_off_bad_debt!(cbank::CommercialBank, bankrupt_firms::Vector{Firm})
    # BUG 29 FIX: Write off bad debt on CommercialBank (was CentralBank).
    total_written_off = 0.0
    
    for firm in bankrupt_firms
        if firm.loan_balance > 0
            total_written_off += firm.loan_balance
            write_off_segmented_loan!(cbank, firm.loan_balance, :working_capital)
            firm.loan_balance = 0.0
        end
    end
    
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
    cbank::CommercialBank, 
    params::CreditParams, 
    avg_price::Float64
)
    # BUG 29 FIX: Changed from CentralBank to CommercialBank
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
function calculate_monthly_interest(firm::Firm, cbank::CommercialBank)
    # BUG 29 FIX: Changed from CentralBank to CommercialBank
    monthly_rate = cbank.lending_rate / 12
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
function firm_can_pay_interest(firm::Firm, cbank::CommercialBank)
    # BUG 29 FIX: Changed from CentralBank to CommercialBank
    interest_due = calculate_monthly_interest(firm, cbank)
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
function credit_statistics(cbank::CommercialBank, firms::Vector{Firm})
    # BUG 29 FIX: Changed from CentralBank to CommercialBank
    if isempty(firms)
        return (
            total_loans = cbank.loans_outstanding,
            avg_loan_balance = 0.0,
            firms_with_debt = 0,
            total_bad_debt = cbank.total_bad_debt,
            insolvent_firms = 0,
            debt_to_assets_ratio = 0.0
        )
    end
    
    avg_price = calculate_average_price(firms)
    total_firm_assets = sum(calculate_firm_assets(f, avg_price) for f in firms)
    firms_with_loans = filter(f -> f.loan_balance > 0, firms)
    n_with_debt = length(firms_with_loans)
    
    avg_balance = if n_with_debt > 0
        sum(f.loan_balance for f in firms_with_loans) / n_with_debt
    else
        0.0
    end
    
    return (
        total_loans = cbank.loans_outstanding,
        avg_loan_balance = avg_balance,
        firms_with_debt = n_with_debt,
        total_bad_debt = cbank.total_bad_debt,
        insolvent_firms = count(f -> f.months_insolvent > 0, firms),
        debt_to_assets_ratio = total_firm_assets > 0 ? cbank.loans_outstanding / total_firm_assets : 0.0
    )
end
