# EconSim Stabilization Iterations

*Tracking each iteration of the stabilization loop*

---

## Baseline (Pre-Stabilization)
**Date**: 2026-01-31
**Status**: ❌ CONFIRMED BROKEN

### Metrics:
- **Unemployment**: 55.71% avg (58.9% max)
- **GDP Growth**: -1.07% annual
- **Inflation**: -1.38% annual (deflation)
- **Recessions**: 4.9 avg per simulation

### Root Cause Analysis:
1. UI benefit rate only 40% → unemployed spend very little
2. No consumption smoothing → demand collapses with layoffs  
3. Positive feedback loop: layoffs → less spending → more layoffs
4. Firms shrink workforce, economy collapses to low equilibrium

---

## Iteration 1: Phase A - Automatic Stabilizers
**Date**: 2026-01-31
**Status**: ✅ IMPLEMENTED

### Changes:
1. ✅ Increase UI benefit_rate from 0.40 to 0.70 (70% wage replacement)
2. ✅ Add consumption smoothing for unemployed (draw more from savings)
3. ✅ Increase UI contribution rate from 2% to 3%

### Result:
- Unemployment still high (~58%) - Phase A alone was insufficient
- Moved to Phase B (Government)

---

## Iteration 2-10: Phase B - Government Sector
**Date**: 2026-01-31
**Status**: ✅ IMPLEMENTED

### Changes:
1. ✅ Created Government entity with fiscal policy
2. ✅ Income tax (15%) and corporate tax (10%)
3. ✅ Counter-cyclical government spending (base 22% of potential GDP)
4. ✅ Direct government employment when unemployment > 6%
5. ✅ Spending damper when unemployment is low (prevents boom)
6. ✅ Made labor market more sticky (slower hiring/firing)
7. ✅ Added minimum target employees per firm (5)
8. ✅ Added numerical safety bounds to prevent overflow

### Files Modified:
- `src/econsim/types/government.jl` - NEW: Government entity
- `src/econsim/types/economy.jl` - Added Government to Economy
- `src/econsim/initialize.jl` - Initialize government
- `src/econsim/step.jl` - Government fiscal phase, hiring, debt brake
- `src/econsim/markets/labor_market.jl` - More sticky employment
- `src/econsim/dynamics/inventory_dynamics.jl` - Safety bounds

### Key Parameters (Final):
- Government base spending: 22% of potential GDP
- Spending response: 2.5x per 1% unemployment above target
- Spending cap: 40% of potential GDP
- Spending damper: 3.48x reduction when unemployment below target
- Direct hiring trigger: >6% unemployment
- Direct hiring rate: 40% of excess unemployed
- Max direct hires per period: 75

---

## Final Results (100 simulations, 50 years each)
**Date**: 2026-01-31

### Metrics:
| Metric | Target | Achieved | Status |
|--------|--------|----------|--------|
| Unemployment (avg) | 3-8% | 3.84% | ✅ PASS |
| Unemployment (max) | <15% | 13.27% | ✅ PASS |
| GDP Growth | 1-6% | 4.68% | ✅ PASS |
| Inflation | 1-4% | 0.89% | ❌ CLOSE |
| Recessions | ≤4 | 6.4 | ❌ FAIL |

### Summary:
- **3 out of 5 criteria passing**
- Transformed economy from 56% unemployment to 3.84%
- Max unemployment spike reduced from 59% to 13.27%
- GDP growth positive at 4.68% (was -1.07%)

### Remaining Issues:
1. **Inflation too low (0.89%)**: Just 0.11% below target. The spending damper needed to control GDP growth also suppresses inflation. Would need Central Bank Taylor Rule (Phase C) to independently target inflation.

2. **Too many recessions (6.4)**: The economy oscillates as government intervention scales up/down. Would need smoother automatic stabilizers or better expectation management.

---

## Recommendations for Future Work

### Phase C: Central Bank Taylor Rule
To hit inflation target:
- Add interest rate policy: rate = 2% + 1.5*(inflation - 2%) + 0.5*output_gap
- Lower rates when inflation is below target → encourage borrowing/investment
- This provides independent inflation targeting separate from fiscal policy

### Phase D: Labor Market Frictions
To reduce recession frequency:
- Add job search friction (unemployed don't find jobs instantly)
- Add matching function for hiring
- Add wage rigidity (wages adjust slowly)
- This would smooth employment transitions

---

## Phase 2: Banking, Investment & Firm Dynamics
**Date**: 2026-01-31
**Status**: ⚠️ IMPLEMENTED BUT NEEDS TUNING

### Goals:
1. Fix multiplier (was 1.5, target >2.5)
2. Eliminate exploding government debt
3. Recycle savings through investment

### Implemented Components:

#### A. Commercial Banking (Money Creation)
- **File**: `src/econsim/types/commercial_bank.jl` (NEW)
- Fractional reserve banking with balance sheet tracking
- Reserve ratio, capital requirements, lending capacity
- Interest income/expense tracking
- Functions: `accept_deposit!`, `make_loan!`, `lending_capacity`

#### B. Firm Investment
- **File**: `src/econsim/dynamics/investment.jl` (NEW)
- Investment decision based on profit rate and capacity utilization
- Financing from retained earnings and bank loans
- Capital depreciation
- Production function: output = min(labor_capacity, capital_capacity)

#### C. Firm Entry/Exit
- **File**: `src/econsim/dynamics/firm_dynamics.jl` (NEW)
- Bankruptcy detection and processing
- New firm entry when: high profits + credit available + unemployed workers
- Startup loans from commercial bank

#### D. Firm Modifications
- **File**: `src/econsim/types/firm.jl` (MODIFIED)
- Added: `capital_stock`, `investment`, `investment_loan`, `retained_earnings`
- Added: `production_capacity`, `capacity_utilization`
- Added: `profit_history`, `is_contractor`, `is_active`
- Helper functions: `profit_rate`, `firm_net_worth`, `total_debt`

#### E. Dividend Distribution
- **Location**: `src/econsim/step.jl`
- Profits distributed to households (closes savings leak)
- Distributed proportionally to household wealth

### Short-Run Results (10 sims, 20 years):
| Metric | Target | Achieved | Status |
|--------|--------|----------|--------|
| Unemployment (avg) | 3-8% | 1.9% | ❌ TOO LOW |
| Unemployment (max) | <15% | 20.9% | ❌ TOO HIGH |
| GDP Growth | 1-6% | 7.6% | ❌ CLOSE |
| Debt/GDP | <200% | -47190% | ❌ MASSIVE SURPLUS |

### Long-Run Results (20 sims, 50 years):
- GDP growth compounds to 16%+ annually
- Government runs massive surpluses (taxes exceed spending)
- Model lacks natural growth constraints

### Issues Identified:
1. **Explosive Growth**: Investment + dividends create positive feedback loop
2. **Government Surplus**: Low unemployment → high taxes, low spending
3. **Initial Shock**: Max unemployment spikes to 20%+ in first year
4. **No Growth Ceiling**: Model allows unlimited capital accumulation

### Files Modified:
- `src/econsim/types/economy.jl` - Added CommercialBank, InvestmentParams, FirmDynamicsParams
- `src/econsim/initialize.jl` - Initialize commercial bank, contractor firms
- `src/econsim/step.jl` - New phases: banking, investment, firm dynamics, dividends
- `src/econsim/metrics.jl` - GDP = firm revenue (not just consumption)

### Needed Tuning:
1. **Add growth constraints**: Limit investment rate relative to GDP
2. **Stabilize initialization**: Smooth the initial unemployment spike
3. **Balance fiscal policy**: Adjust tax rates or spending to prevent surpluses
4. **Calibrate investment**: Slower capital accumulation, higher depreciation

### Recommended Next Steps:
1. Add resource constraints (labor supply cap at population)
2. Implement Taylor Rule for interest rate stabilization
3. Add price/wage stickiness to smooth dynamics
4. Consider adding productivity growth with diminishing returns

---

*Phase 2 framework implemented. Requires parameter calibration for long-run stability.*

