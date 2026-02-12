# Tests for credit system module
# Updated: All credit operations now route through CommercialBank (BUG 29 FIX).
# CentralBank is monetary policy only; CommercialBank handles lending.

using Test

# Include the EconSim module
include(joinpath(@__DIR__, "..", "src", "econsim", "EconSim.jl"))
using .EconSim

# Include the credit module (not yet exported)
include(joinpath(@__DIR__, "..", "src", "econsim", "credit.jl"))

# Helper: create a CommercialBank with sufficient capacity for testing.
# By default, gives the bank enough reserves and capital to lend freely.
function test_bank(; lending_rate=0.07, loans_outstanding=0.0,
                     deposits=100_000.0, reserves=100_000.0,
                     capital=100_000.0, kwargs...)
    CommercialBank(
        lending_rate = lending_rate,
        loans_outstanding = loans_outstanding,
        deposits = deposits,
        reserves = reserves,
        capital = capital;
        kwargs...
    )
end

@testset "Credit System" begin

    @testset "calculate_average_price" begin
        # Normal case
        firms = [
            Firm(id = 1, price = 10.0),
            Firm(id = 2, price = 12.0),
            Firm(id = 3, price = 8.0)
        ]
        @test calculate_average_price(firms) == 10.0  # (10+12+8)/3

        # Empty firms returns 1.0
        @test calculate_average_price(Firm[]) == 1.0

        # Single firm
        @test calculate_average_price([Firm(id = 1, price = 5.0)]) == 5.0
    end

    @testset "calculate_firm_assets" begin
        firm = Firm(
            id = 1,
            cash = 100.0,
            inventory = 50.0
        )
        avg_price = 2.0

        # Assets = cash + inventory * price = 100 + 50 * 2 = 200
        @test calculate_firm_assets(firm, avg_price) == 200.0

        # Zero inventory
        firm_no_inv = Firm(id = 2, cash = 75.0, inventory = 0.0)
        @test calculate_firm_assets(firm_no_inv, avg_price) == 75.0
    end

    @testset "calculate_max_borrowing" begin
        cbank = test_bank()
        params = CreditParams(max_loan_to_value = 0.8)

        # Firm with assets, no existing loans
        firm = Firm(
            id = 1,
            cash = 100.0,
            inventory = 100.0,
            loan_balance = 0.0
        )
        avg_price = 1.0
        # Assets = 100 + 100*1 = 200, max = 200 * 0.8 - 0 = 160
        @test calculate_max_borrowing(firm, cbank, params, avg_price) == 160.0

        # Firm with existing loans
        firm.loan_balance = 100.0
        # Assets = 200, max = 200 * 0.8 - 100 = 60
        @test calculate_max_borrowing(firm, cbank, params, avg_price) == 60.0

        # Firm fully leveraged (no more borrowing capacity)
        firm.loan_balance = 160.0
        @test calculate_max_borrowing(firm, cbank, params, avg_price) == 0.0

        # Firm over-leveraged (should return 0, not negative)
        firm.loan_balance = 200.0
        @test calculate_max_borrowing(firm, cbank, params, avg_price) == 0.0
    end

    @testset "calculate_monthly_interest" begin
        cbank = test_bank(lending_rate = 0.12)  # 12% annual

        # Firm with loan
        firm = Firm(id = 1, loan_balance = 1000.0)
        # Monthly rate = 0.12 / 12 = 0.01
        # Interest = 1000 * 0.01 = 10
        @test calculate_monthly_interest(firm, cbank) == 10.0

        # Firm with no loan
        firm_no_loan = Firm(id = 2, loan_balance = 0.0)
        @test calculate_monthly_interest(firm_no_loan, cbank) == 0.0
    end

    @testset "firm_needs_loan" begin
        # Firm with enough cash
        firm_ok = Firm(
            id = 1,
            cash = 100.0,
            employees = [1, 2, 3],
            wage_offer = 10.0
        )
        # wage_bill = 3 * 10 = 30, cash = 100 > 30
        @test firm_needs_loan(firm_ok) == false

        # Firm short on cash
        firm_short = Firm(
            id = 2,
            cash = 20.0,
            employees = [1, 2, 3],
            wage_offer = 10.0
        )
        # wage_bill = 30, cash = 20 < 30
        @test firm_needs_loan(firm_short) == true

        # Firm with no employees doesn't need loan
        firm_no_emp = Firm(id = 3, cash = 0.0, employees = Int[])
        @test firm_needs_loan(firm_no_emp) == false
    end

    @testset "firm_can_pay_interest" begin
        cbank = test_bank(lending_rate = 0.12)  # 1% monthly

        # Firm can pay
        firm_can = Firm(id = 1, cash = 100.0, loan_balance = 500.0)
        # Interest = 500 * 0.01 = 5, cash = 100 >= 5
        @test firm_can_pay_interest(firm_can, cbank) == true

        # Firm cannot pay
        firm_cannot = Firm(id = 2, cash = 3.0, loan_balance = 500.0)
        # Interest = 5, cash = 3 < 5
        @test firm_can_pay_interest(firm_cannot, cbank) == false

        # Firm with no loan
        firm_no_loan = Firm(id = 3, cash = 0.0, loan_balance = 0.0)
        @test firm_can_pay_interest(firm_no_loan, cbank) == true
    end

    # NOTE: Loan request logic changed (BUG 30 FIX). Firms now borrow to maintain
    # a 3-month operating cash buffer (cash_target = wage_bill * 3), not just to
    # cover immediate shortfall. The shortfall = cash_target - cash.
    # Also, loans route through CommercialBank.make_loan! which checks bank capacity.

    @testset "process_loan_requests! - Cash-Strapped Firm Gets Loan" begin
        cbank = test_bank()
        params = CreditParams(max_loan_to_value = 0.8, max_single_loan = 10000.0)

        # Firm needs loan for operating buffer
        firm = Firm(
            id = 1,
            cash = 20.0,
            inventory = 100.0,
            price = 1.0,
            employees = [1, 2, 3, 4, 5],  # 5 employees
            wage_offer = 10.0,  # wage_bill = 50
            expected_demand = 100.0,
            loan_balance = 0.0
        )
        firms = [firm]

        initial_cash = firm.cash

        result = process_loan_requests!(cbank, firms, params)

        # wage_bill = 5 * 10 = 50, cash_target = 50 * 3 = 150
        # shortfall = 150 - 20 = 130
        # assets = 20 + 100 * 1.0 = 120, max_loan = 120 * 0.8 - 0 = 96
        # loan = min(130, 96, 10000, bank_capacity) = 96 (asset-limited)

        @test result.num_loans == 1
        @test result.total_loans_granted > 0
        @test result.rejected_count == 0

        @test firm.cash > initial_cash
        @test firm.loan_balance > 0
    end

    @testset "process_loan_requests! - Loan Limited by Assets" begin
        cbank = test_bank()
        params = CreditParams(max_loan_to_value = 0.8, max_single_loan = 10000.0)

        # Firm with little collateral
        firm = Firm(
            id = 1,
            cash = 10.0,
            inventory = 10.0,
            price = 1.0,
            employees = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10],  # 10 employees
            wage_offer = 10.0,  # wage_bill = 100
            expected_demand = 50.0,
            loan_balance = 0.0
        )
        firms = [firm]

        result = process_loan_requests!(cbank, firms, params)

        # cash_target = 100 * 3 = 300, shortfall = 300 - 10 = 290
        # assets = 10 + 10 * 1.0 = 20, max_loan = 20 * 0.8 = 16
        # loan = min(290, 16, 10000, bank_capacity) = 16 (asset-limited)

        @test result.total_loans_granted ≈ 16.0
        @test firm.loan_balance ≈ 16.0
    end

    @testset "process_loan_requests! - Loan Limited by max_single_loan" begin
        cbank = test_bank()
        params = CreditParams(max_loan_to_value = 0.8, max_single_loan = 25.0)

        firm = Firm(
            id = 1,
            cash = 10.0,
            inventory = 1000.0,  # Lots of inventory
            price = 1.0,
            employees = [1, 2, 3, 4, 5],  # 5 employees
            wage_offer = 10.0,  # wage_bill = 50
            expected_demand = 100.0,
            loan_balance = 0.0
        )
        firms = [firm]

        result = process_loan_requests!(cbank, firms, params)

        # cash_target = 50 * 3 = 150, shortfall = 150 - 10 = 140
        # assets = 10 + 1000 * 1.0 = 1010, max_loan = 1010 * 0.8 = 808
        # loan = min(140, 808, 25, bank_capacity) = 25 (max_single_loan limited)

        @test result.total_loans_granted ≈ 25.0
        @test firm.loan_balance ≈ 25.0
    end

    @testset "process_loan_requests! - Rejected: No Expected Demand" begin
        cbank = test_bank()
        params = CreditParams()

        firm = Firm(
            id = 1,
            cash = 10.0,
            inventory = 100.0,
            price = 1.0,
            employees = [1, 2, 3],
            wage_offer = 10.0,
            expected_demand = 0.0,  # No expected demand!
            loan_balance = 0.0
        )
        firms = [firm]

        result = process_loan_requests!(cbank, firms, params)

        @test result.num_loans == 0
        @test result.rejected_count == 1
        @test firm.loan_balance == 0.0
    end

    @testset "process_loan_requests! - Rejected: Already at Max Leverage" begin
        cbank = test_bank(loans_outstanding = 100.0)
        params = CreditParams(max_loan_to_value = 0.8)

        firm = Firm(
            id = 1,
            cash = 10.0,
            inventory = 100.0,
            price = 1.0,
            employees = [1, 2, 3],
            wage_offer = 10.0,
            expected_demand = 50.0,
            loan_balance = 88.0  # Already borrowed near max (assets*0.8 = 88)
        )
        firms = [firm]

        result = process_loan_requests!(cbank, firms, params)

        # assets = 10 + 100 = 110, max = 110*0.8 - 88 = 0
        @test result.num_loans == 0
        @test result.rejected_count == 1
    end

    @testset "process_loan_requests! - Firm Doesn't Need Loan" begin
        cbank = test_bank()
        params = CreditParams()

        firm = Firm(
            id = 1,
            cash = 500.0,  # Plenty of cash
            inventory = 100.0,
            employees = [1, 2, 3],
            wage_offer = 10.0,  # wage_bill = 30, cash_target = 90, cash > target
            expected_demand = 50.0
        )
        firms = [firm]

        result = process_loan_requests!(cbank, firms, params)

        @test result.num_loans == 0
        @test result.rejected_count == 0
        @test firm.loan_balance == 0.0
    end

    @testset "process_loan_requests! - Multiple Firms" begin
        cbank = test_bank()
        params = CreditParams(max_loan_to_value = 0.8, max_single_loan = 1000.0)

        firms = [
            Firm(id = 1, cash = 10.0, inventory = 50.0, price = 2.0,
                 employees = [1,2,3], wage_offer = 10.0, expected_demand = 20.0),
            Firm(id = 2, cash = 100.0, inventory = 50.0, price = 2.0,
                 employees = [4,5,6], wage_offer = 10.0, expected_demand = 20.0),
            Firm(id = 3, cash = 5.0, inventory = 30.0, price = 2.0,
                 employees = [7,8], wage_offer = 20.0, expected_demand = 0.0)  # No demand - rejected
        ]

        result = process_loan_requests!(cbank, firms, params)

        # Firm 1: cash=10 < cash_target=90, needs loan, gets it
        # Firm 2: cash=100 > cash_target=90, doesn't need loan
        # Firm 3: rejected (no expected_demand)

        @test result.num_loans >= 1
        @test firms[1].loan_balance > 0.0
        @test firms[2].loan_balance == 0.0  # Doesn't need (cash > 3x wage_bill)
        @test firms[3].loan_balance == 0.0  # Rejected: no demand
    end

    @testset "process_loan_payments! - Interest Calculated Correctly" begin
        cbank = test_bank(lending_rate = 0.12)  # 12% annual = 1% monthly

        firm = Firm(
            id = 1,
            cash = 100.0,
            loan_balance = 1000.0,
            months_insolvent = 0
        )
        firms = [firm]

        initial_cash = firm.cash

        result = process_loan_payments!(cbank, firms)

        # Interest = 1000 * 0.01 = 10
        @test firm.interest_due ≈ 10.0
        @test result.total_interest_collected ≈ 10.0
        # Cash reduced by interest (and possibly principal paydown)
        @test firm.cash < initial_cash
    end

    @testset "process_loan_payments! - Firm Cannot Pay Interest" begin
        cbank = test_bank(lending_rate = 0.12)  # 1% monthly

        firm = Firm(
            id = 1,
            cash = 5.0,  # Not enough for interest
            loan_balance = 1000.0,  # Interest = 10
            months_insolvent = 0
        )
        firms = [firm]

        initial_cash = firm.cash

        result = process_loan_payments!(cbank, firms)

        @test firm.interest_due ≈ 10.0
        @test result.total_interest_collected == 0.0  # Couldn't collect
        @test result.insolvent_count == 1
        @test firm.cash == initial_cash  # Cash unchanged
        # BUG 26 FIX: months_insolvent is no longer managed here;
        # insolvency tracking moved to step.jl Phase 13.
    end

    @testset "process_loan_payments! - Months Insolvent Not Reset by Credit Module" begin
        # BUG 26 FIX: process_loan_payments! no longer resets months_insolvent.
        # Insolvency tracking is managed by step.jl Phase 13 based on
        # net worth and profitability, not just interest payment ability.
        cbank = test_bank(lending_rate = 0.12)

        firm = Firm(
            id = 1,
            cash = 100.0,  # Can pay interest
            loan_balance = 500.0,  # Interest = ~2.9
            months_insolvent = 3  # Was insolvent (set by step.jl)
        )
        firms = [firm]

        process_loan_payments!(cbank, firms)

        # BUG 26: months_insolvent is NOT reset here anymore.
        # step.jl Phase 13 handles insolvency tracking.
        @test firm.months_insolvent == 3  # Unchanged by credit module
    end

    @testset "process_loan_payments! - Principal Paydown with Excess Cash" begin
        cbank = test_bank(lending_rate = 0.12, loans_outstanding = 1000.0)

        firm = Firm(
            id = 1,
            cash = 500.0,  # Lots of excess
            loan_balance = 1000.0  # Interest = 10
        )
        firms = [firm]

        initial_loan = firm.loan_balance

        result = process_loan_payments!(cbank, firms)

        # After paying interest: cash = 500 - 10 = 490
        # Check if cash > 10% of loan: 490 > 100 -> yes
        # Excess = 490 - 100 = 390
        # Principal payment = 390 * 0.1 = 39

        @test result.total_interest_collected ≈ 10.0
        @test result.total_principal_paid ≈ 39.0
        @test firm.loan_balance ≈ initial_loan - 39.0
    end

    @testset "process_loan_payments! - No Loan, No Payment" begin
        cbank = test_bank(lending_rate = 0.12)

        firm = Firm(id = 1, cash = 100.0, loan_balance = 0.0)
        firms = [firm]

        initial_cash = firm.cash

        result = process_loan_payments!(cbank, firms)

        @test firm.interest_due == 0.0
        @test result.total_interest_collected == 0.0
        @test firm.cash == initial_cash  # Unchanged
    end

    @testset "write_off_bad_debt! - Basic Write-off" begin
        cbank = test_bank(loans_outstanding = 1000.0)

        bankrupt_firm = Firm(id = 1, loan_balance = 200.0)
        bankrupt_firms = [bankrupt_firm]

        amount = write_off_bad_debt!(cbank, bankrupt_firms)

        @test amount ≈ 200.0
        @test bankrupt_firm.loan_balance == 0.0
        @test cbank.total_bad_debt ≈ 200.0
        @test cbank.loans_outstanding ≈ 800.0  # 1000 - 200
    end

    @testset "write_off_bad_debt! - Multiple Bankruptcies" begin
        cbank = test_bank(loans_outstanding = 500.0)

        bankrupt_firms = [
            Firm(id = 1, loan_balance = 100.0),
            Firm(id = 2, loan_balance = 150.0),
            Firm(id = 3, loan_balance = 0.0)  # No loan
        ]

        amount = write_off_bad_debt!(cbank, bankrupt_firms)

        @test amount ≈ 250.0  # 100 + 150 + 0
        @test cbank.total_bad_debt ≈ 250.0
        @test cbank.loans_outstanding ≈ 250.0  # 500 - 250

        # All balances zeroed
        @test all(f.loan_balance == 0.0 for f in bankrupt_firms)
    end

    @testset "write_off_bad_debt! - Empty List" begin
        cbank = test_bank(loans_outstanding = 1000.0)

        amount = write_off_bad_debt!(cbank, Firm[])

        @test amount == 0.0
        @test cbank.loans_outstanding == 1000.0  # Unchanged
    end

    @testset "write_off_bad_debt! - Non-negative Loans Outstanding" begin
        cbank = test_bank(loans_outstanding = 100.0)

        # Write off more than tracked (edge case - shouldn't happen but be safe)
        bankrupt_firms = [Firm(id = 1, loan_balance = 150.0)]

        write_off_bad_debt!(cbank, bankrupt_firms)

        @test cbank.loans_outstanding >= 0.0  # Never negative
    end

    @testset "credit_statistics" begin
        cbank = test_bank(loans_outstanding = 300.0)
        cbank.total_bad_debt = 50.0

        firms = [
            Firm(id = 1, cash = 100.0, inventory = 50.0, price = 2.0,
                 loan_balance = 100.0, months_insolvent = 0),
            Firm(id = 2, cash = 50.0, inventory = 25.0, price = 2.0,
                 loan_balance = 200.0, months_insolvent = 2),
            Firm(id = 3, cash = 75.0, inventory = 30.0, price = 2.0,
                 loan_balance = 0.0, months_insolvent = 0)
        ]

        stats = credit_statistics(cbank, firms)

        @test stats.total_loans == 300.0
        @test stats.firms_with_debt == 2  # Firms 1 and 2
        @test stats.avg_loan_balance ≈ 150.0  # (100 + 200) / 2
        @test stats.total_bad_debt == 50.0
        @test stats.insolvent_firms == 1  # Only firm 2
        @test stats.debt_to_assets_ratio > 0.0
    end

    @testset "credit_statistics - Empty Firms" begin
        cbank = test_bank(loans_outstanding = 100.0)
        cbank.total_bad_debt = 25.0

        stats = credit_statistics(cbank, Firm[])

        @test stats.total_loans == 100.0
        @test stats.firms_with_debt == 0
        @test stats.avg_loan_balance == 0.0
        @test stats.total_bad_debt == 25.0
        @test stats.insolvent_firms == 0
        @test stats.debt_to_assets_ratio == 0.0
    end

    @testset "Integration: Full Credit Cycle" begin
        # Simulate a full credit cycle using CommercialBank
        cbank = test_bank(lending_rate = 0.12)
        params = CreditParams(max_loan_to_value = 0.8, max_single_loan = 500.0)

        # Create a firm that will need a loan
        firm = Firm(
            id = 1,
            cash = 50.0,
            inventory = 100.0,
            price = 1.0,
            employees = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10],  # 10 employees
            wage_offer = 10.0,  # wage_bill = 100, cash_target = 300
            expected_demand = 200.0,
            loan_balance = 0.0,
            months_insolvent = 0
        )
        firms = [firm]

        # Step 1: Firm requests loan
        result1 = process_loan_requests!(cbank, firms, params)

        @test result1.num_loans == 1
        @test firm.loan_balance > 0
        @test cbank.loans_outstanding > 0
        loan_after_request = firm.loan_balance

        # Step 2: Simulate firm earning revenue (add cash)
        firm.cash += 200.0  # Sales revenue

        # Step 3: Process loan payments
        result2 = process_loan_payments!(cbank, firms)

        @test result2.total_interest_collected > 0

        # Firm may have paid down some principal too
        @test firm.loan_balance <= loan_after_request

        # Step 4: Simulate bankruptcy
        firm.cash = 0.0  # Ran out of money

        # Can't pay interest now
        result3 = process_loan_payments!(cbank, firms)
        @test result3.insolvent_count == 1

        # Step 5: Write off bad debt
        loan_before_writeoff = firm.loan_balance
        amount = write_off_bad_debt!(cbank, firms)

        @test amount ≈ loan_before_writeoff
        @test firm.loan_balance == 0.0
        @test cbank.total_bad_debt ≈ loan_before_writeoff
    end

    @testset "Edge Case: Very High Interest Rate" begin
        cbank = test_bank(lending_rate = 1.0)  # 100% annual = 8.33% monthly

        firm = Firm(id = 1, cash = 100.0, loan_balance = 1000.0)
        firms = [firm]

        result = process_loan_payments!(cbank, firms)

        # Monthly interest = 1000 * (1.0/12) = 83.33
        @test firm.interest_due ≈ 1000.0 / 12 atol=0.01
        @test result.total_interest_collected ≈ 1000.0 / 12 atol=0.01
    end

    @testset "Edge Case: Very Small Loan" begin
        cbank = test_bank(lending_rate = 0.12)
        params = CreditParams(max_loan_to_value = 0.8, max_single_loan = 10000.0)

        firm = Firm(
            id = 1,
            cash = 9.0,
            inventory = 1.0,
            price = 1.0,
            employees = [1],
            wage_offer = 10.0,  # wage_bill = 10, cash_target = 30
            expected_demand = 5.0
        )
        firms = [firm]

        result = process_loan_requests!(cbank, firms, params)

        # shortfall = 30 - 9 = 21
        # assets = 9 + 1 = 10, max = 10 * 0.8 = 8
        # loan = min(21, 8, 10000, bank_capacity) = 8 (asset-limited)

        @test result.total_loans_granted ≈ 8.0
        @test firm.loan_balance ≈ 8.0
    end

    @testset "Edge Case: Negative Expected Demand" begin
        cbank = test_bank()
        params = CreditParams()

        firm = Firm(
            id = 1,
            cash = 10.0,
            inventory = 100.0,
            employees = [1, 2, 3],
            wage_offer = 10.0,
            expected_demand = -5.0  # Negative (shouldn't happen, but handle it)
        )
        firms = [firm]

        result = process_loan_requests!(cbank, firms, params)

        @test result.num_loans == 0
        @test result.rejected_count == 1
    end

end

println("\nAll credit system tests completed!")
