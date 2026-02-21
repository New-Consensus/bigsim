# Banking & Credit Expansion Plan

## Goal
Replace massive government deficit spending with a functioning credit system that recycles savings into investment, enabling sustainable growth without fiscal explosion.

## Current State

### What Works
- CentralBank exists with interest rates
- Firms can borrow for working capital (wages)
- Bankruptcy handling (insolvent firms zeroed out)
- Deposit interest paid to households

### The Problem
1. Firms only borrow for survival, not expansion
2. Household savings don't become loanable funds (pure leakage)
3. No firm entry — bankruptcies reduce firm count permanently
4. No productivity growth — economy is static
5. Government must run permanent deficits to maintain demand

## Proposed Changes

### Phase A: Commercial Banking (Recycle Savings)

**New Entity: CommercialBank**
```julia
@kwdef mutable struct CommercialBank
    deposits::Float64 = 0.0          # Household deposits
    loans_outstanding::Float64 = 0.0  # Business loans
    reserves::Float64 = 0.0           # Cash reserves at central bank
    reserve_ratio::Float64 = 0.10     # Required reserve ratio
    loanable_funds::Float64 = 0.0     # deposits * (1 - reserve_ratio)
    deposit_rate::Float64 = 0.02      # Rate paid to depositors
    lending_rate::Float64 = 0.06      # Rate charged on loans
    capital::Float64 = 0.0            # Bank equity (retained earnings)
end
```

**Key Changes:**
1. Household savings → deposits in commercial bank
2. Bank can lend: `loanable_funds = deposits * (1 - reserve_ratio)`
3. Fractional reserve: creates money through lending
4. Bank profit = lending_rate - deposit_rate on intermediated funds
5. Central bank becomes lender of last resort (discount window)

### Phase B: Investment Process

**Firm Investment Decision**
```julia
# Each period, profitable firms consider investing:
if firm.profit > 0 && firm.expected_demand > firm.production_capacity
    # Calculate desired investment
    capacity_gap = firm.expected_demand - firm.production_capacity
    investment_needed = capacity_gap * cost_per_unit_capacity
    
    # Finance from retained earnings + borrowing
    internal_funds = firm.cash * investment_fraction
    external_funds = min(borrowing_capacity, investment_needed - internal_funds)
    
    # Investment increases productivity OR capacity
    firm.productivity += investment * productivity_gain_rate
    firm.target_employees += investment / wage_cost  # OR hire more
end
```

**Investment Creates Demand:**
- Firms buy "capital goods" (could be from other firms or abstract)
- Investment spending = demand injection (like government, but from credit)
- Closes the savings leak: Savings → Bank → Loan → Investment → Spending

### Phase C: Firm Dynamics (Entry/Exit)

**Firm Exit (already partial):**
- Bankrupt firms are removed from active pool
- Workers laid off, debt written off

**Firm Entry (NEW):**
```julia
function maybe_create_firm!(economy, params)
    # Conditions for new firm entry:
    # 1. High profits in economy (opportunity)
    # 2. Available credit (financing)
    # 3. Unemployment pool (labor supply)
    
    avg_profit_rate = mean(f.profit / f.revenue for f in active_firms)
    credit_available = bank.loanable_funds - bank.loans_outstanding
    unemployment = count(!h.employed for h in households) / n_households
    
    if avg_profit_rate > entry_threshold && 
       credit_available > min_startup_loan &&
       unemployment > 0.02
        
        # Create new firm with startup loan
        new_firm = Firm(...)
        new_firm.loan_balance = startup_loan
        bank.loans_outstanding += startup_loan
        push!(economy.firms, new_firm)
    end
end
```

### Phase D: Productivity Growth

**Sources of Productivity Growth:**
1. **Learning by doing**: `productivity *= 1 + (experience_factor * age)`
2. **Investment in R&D**: Firms can allocate profits to R&D
3. **Spillovers**: Industry-wide productivity grows slowly over time

**Why This Matters:**
- Productivity growth → more output per worker
- Creates "room" for wage growth without inflation
- Combined with firm entry, creates new products/markets
- Absorbs labor displaced by efficiency gains

## Expected Outcomes

### Without Banking (Current)
- Savings leak out of circulation
- Government must inject ~2400/year via deficits
- Debt → ∞

### With Banking
- Savings recycled through credit
- Investment creates demand
- Government can run balanced budget (stabilizer role only)
- Sustainable growth from productivity + firm creation

## Success Metrics

1. **Government debt stable**: Debt/GDP ratio stabilizes or declines
2. **Credit intermediation**: Bank loans > 0, deposits recycled
3. **Firm dynamics**: New firms created, bankruptcies balanced
4. **Sustainable employment**: 3-8% unemployment without government as employer of last resort

## Implementation Order

1. **Phase A**: Commercial bank + deposit/lending mechanics
2. **Phase B**: Investment process for firms
3. **Phase C**: Firm entry (dynamic firm count)
4. **Phase D**: Productivity growth

## Questions for Review

1. Should we have multiple commercial banks or one aggregate bank?
2. How should firm investment affect productivity vs. capacity vs. employment?
3. What triggers new firm entry? Profit rates? Unemployment? Random entrepreneurship?
4. Should households make portfolio decisions (deposits vs. equity)?
5. How to handle bank runs / financial instability?

---

*Draft for review with Gemini*
